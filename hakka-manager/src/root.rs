use crate::apk::{self, Identity, Outcome};
use crate::screen::{self, Screen};
use crate::rejoin::{self, Watch};
use crate::{device, executor, report, status};
use jni::objects::{GlobalRef, JValue};
use jni::{sys, JNIEnv, JavaVM};
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use std::collections::{BTreeMap, HashMap};
use std::ffi::c_void;
use std::io::{stdin, stdout, Write};
use std::path::Path;
use std::sync::mpsc::{channel, Sender, TryRecvError};
use std::sync::{Arc, Mutex, MutexGuard};
use std::{fs, panic, thread, time::Instant};

#[derive(Clone, Serialize, Deserialize)]
#[serde(default)]
struct Settings {
    prefix: String,
    added: Vec<String>,
    clones: Vec<String>,
    headless: bool,
    landscape: bool,
    scripts: BTreeMap<String, String>,
    webhook: String,
    minutes: u64,
    rejoin: bool,
    link: String,
    restart: bool,
    hours: u64,
    rest: bool,
    rest_minutes: u64,
}

impl Default for Settings {
    fn default() -> Self {
        let prefix = "com.roblox.client".to_string();
        Self {
            prefix,
            added: Vec::new(),
            clones: Vec::new(),
            headless: false,
            landscape: false,
            scripts: BTreeMap::new(),
            webhook: String::new(),
            minutes: 5,
            rejoin: false,
            link: String::new(),
            restart: false,
            hours: 6,
            rest: false,
            rest_minutes: 30,
        }
    }
}

#[derive(Default)]
struct Job {
    active: bool,
    text: String,
    done: usize,
    total: usize,
    error: String,
}

struct App {
    settings: Settings,
    job: Job,
    executors: Vec<executor::Executor>,
    ticks: HashMap<String, u64>,
    polled: Instant,
    opened: Option<(String, String)>,
    report: String,
    watched: BTreeMap<String, Watch>,
    cycle: Instant,
    resting: Option<Instant>,
}

struct Screens {
    context: GlobalRef,
    level: u32,
    open: HashMap<String, Screen>,
}

type Shared = Arc<Mutex<App>>;

fn folder() -> &'static Path {
    Path::new("/data/adb/hakka")
}

fn lock(app: &Shared) -> MutexGuard<'_, App> {
    app.lock().unwrap_or_else(|error| error.into_inner())
}

fn save(settings: &Settings) -> Outcome<()> {
    let target = folder().join("settings.json");
    let draft = folder().join("settings.new");
    fs::write(&draft, serde_json::to_vec(settings)?)?;
    fs::rename(draft, target)?;
    Ok(())
}

fn valid(name: &str) -> bool {
    let part_valid = |part: &str| {
        part.starts_with(|first: char| first.is_ascii_alphabetic())
            && part.chars().all(|item| item.is_ascii_alphanumeric() || item == '_')
    };
    name.len() < 200 && name.contains('.') && name.split('.').all(part_valid)
}

fn listed(settings: &Settings) -> Outcome<Vec<(String, u64)>> {
    let mut found = device::packages()?;
    let roblox = device::roblox();
    found.retain(|(name, _)| {
        name == "com.roblox.client"
            || roblox.contains(name)
            || name.starts_with(&settings.prefix)
            || settings.added.contains(name)
            || settings.clones.contains(name)
    });
    found.sort_by_key(|(name, _)| (name.len(), name.clone()));
    Ok(found)
}

fn sync(app: &Shared) -> Outcome<()> {
    let settings = lock(app).settings.clone();
    let names: Vec<String> = listed(&settings)?.into_iter().map(|(name, _)| name).collect();
    let mut executors = executor::find(&names);
    let scripts = executor::scripts(settings.headless, &settings.scripts);
    executors.iter_mut().for_each(|item| item.apply(&scripts));
    lock(app).executors = executors;
    Ok(())
}

fn state(app: &Shared) -> Outcome<Value> {
    let settings = lock(app).settings.clone();
    let found = listed(&settings)?;
    let usage = device::usage();
    let (total, free) = device::memory();
    let mut app = lock(app);
    let polled = app.polled;
    let packages: Vec<Value> = found
        .iter()
        .map(|(name, _)| {
            let current = usage.get(name);
            let ticks = current.map_or(0, |item| item.ticks);
            let before = app.ticks.get(name).copied().unwrap_or(ticks);
            json!({
                "name": name,
                "clone": settings.clones.contains(name),
                "account": report::account(name),
                "running": current.is_some(),
                "memory": current.map_or(0, |item| item.memory),
                "cpu": device::percent(before, ticks, polled),
            })
        })
        .collect();
    app.ticks = usage.into_iter().map(|(name, item)| (name, item.ticks)).collect();
    app.polled = Instant::now();
    let left = |start: Instant, seconds: u64| seconds.saturating_sub(start.elapsed().as_secs());
    let resting = app.resting.map(|start| left(start, settings.rest_minutes * 60));
    let planned = settings.restart && resting.is_none() && !app.watched.is_empty();
    let next = planned.then(|| left(app.cycle, settings.hours * 3600));
    let job = &app.job;
    Ok(json!({
        "packages": packages,
        "settings": settings,
        "executors": app.executors,
        "opened": app.opened.is_some(),
        "report": app.report,
        "resting": resting,
        "next": next,
        "memory": { "total": total, "free": free },
        "job": { "active": job.active, "text": job.text, "done": job.done, "total": job.total, "error": job.error },
    }))
}

fn begin(app: &Shared, total: usize, work: impl FnOnce(&Shared) -> Outcome<()> + Send + 'static) -> Outcome<()> {
    let mut current = lock(app);
    if current.job.active {
        return Err("Wait for the current task to finish".into());
    }
    current.job = Job { active: true, total, ..Job::default() };
    let app = app.clone();
    thread::spawn(move || {
        let result = panic::catch_unwind(panic::AssertUnwindSafe(|| work(&app)));
        let error = match result {
            Ok(Ok(())) => String::new(),
            Ok(Err(error)) => error.to_string(),
            Err(_) => "This apk could not be read".to_string(),
        };
        let mut current = lock(&app);
        current.job.active = false;
        current.job.error = error;
    });
    Ok(())
}

fn step(app: &Shared, text: String) {
    let mut app = lock(app);
    app.job.text = text;
}

fn clone(app: &Shared, source: &str, count: usize) -> Outcome<()> {
    let settings = lock(app).settings.clone();
    let installed: HashMap<String, u64> = device::packages()?.into_iter().collect();
    let version = installed.get(source).ok_or("Source app is not installed")?;
    let identity = Identity::load(folder())?;
    let paths = device::paths(source)?;
    let mut parts = Vec::new();
    for path in paths.lines().filter_map(|line| line.strip_prefix("package:")) {
        let data = fs::read(path)?;
        let manifest = apk::extract(&data, "AndroidManifest.xml")?;
        parts.push((data, manifest));
    }
    for number in 1..=count {
        let name = format!("{}{number}", settings.prefix);
        step(app, format!("Clone {number} of {count}"));
        let owned = settings.clones.contains(&name);
        let current = *version != 0 && installed.get(&name) == Some(version);
        if !(owned && current && device::usage().contains_key(&name)) {
            if installed.contains_key(&name) && !owned {
                return Err(format!("{name} already exists and was not made here").into());
            }
            let mut files = Vec::new();
            for (index, (data, manifest)) in parts.iter().enumerate() {
                let renamed = apk::rename(manifest, &name, &format!("Roblox {number}"))?;
                let added = [("AndroidManifest.xml".to_string(), renamed)];
                files.push((format!("{index}.apk"), apk::rebuild(data, &added, &identity)?));
            }
            device::install(&files)?;
            let mut app = lock(app);
            if !owned {
                app.settings.clones.push(name);
                save(&app.settings)?;
            }
        }
        lock(app).job.done = number;
    }
    sync(app)
}

fn send_report(env: &mut JNIEnv, app: &Shared, level: u32) -> Outcome<()> {
    let settings = lock(app).settings.clone();
    let title = |name: &str| match name.strip_prefix(&settings.prefix) {
        Some(number) if settings.clones.iter().any(|item| item == name) => format!("Clone {number}"),
        _ => name.to_string(),
    };
    let found = listed(&settings)?.into_iter().map(|(name, _)| (name.clone(), title(&name)));
    let result = report::send(env, &settings.webhook, &found.collect::<Vec<_>>(), level);
    lock(app).report = match &result {
        Ok(()) => "Last report was sent".to_string(),
        Err(error) => error.to_string(),
    };
    result
}

fn repeat_reports(machine: &JavaVM, app: &Shared, level: u32) -> Outcome<()> {
    let mut env = machine.attach_current_thread()?;
    let mut sent = Instant::now();
    loop {
        device::pause(5);
        let settings = lock(app).settings.clone();
        if !settings.webhook.is_empty() && sent.elapsed().as_secs() >= settings.minutes * 60 {
            sent = Instant::now();
            let _ = env.with_local_frame(64, |env| send_report(env, app, level));
        }
    }
}

fn settle(name: &str, display: &str, level: u32) -> Outcome<()> {
    for second in 0..30 {
        device::pause(1);
        let loading = device::place(name, display)?;
        if second > 2 && (level > 28 || !loading) {
            break;
        }
    }
    Ok(())
}

fn launch(app: &Shared, targets: Vec<(String, String)>, level: u32) -> Outcome<()> {
    sync(app)?;
    let settings = lock(app).settings.clone();
    let kept = |name: &str| lock(app).watched.contains_key(name);
    for (name, _) in &targets {
        if let Some(watch) = lock(app).watched.get_mut(name) {
            watch.restart(&rejoin::folder(name));
        }
    }
    let mut waiting = targets.clone();
    let mut result = Ok(());
    for _ in 0..3 {
        result = Ok(());
        for (name, display) in waiting.iter().filter(|(name, _)| kept(name)) {
            step(app, format!("Starting {name}"));
            device::allow_storage(name);
            let started = device::start(name, display).and_then(|_| settle(name, display, level));
            if kept(name) {
                result = result.and(started);
            }
            let mut app = lock(app);
            app.job.done = (app.job.done + 1).min(targets.len());
        }
        step(app, "Checking that everything stays open".to_string());
        device::pause(6);
        let usage = device::usage();
        waiting.retain(|(name, _)| !usage.contains_key(name) && kept(name));
        if waiting.is_empty() {
            break;
        }
        lock(app).job.done = targets.len() - waiting.len();
    }
    let link = rejoin::link(&settings.link).filter(|_| settings.rejoin || settings.restart);
    for (name, display) in &targets {
        let Some(link) = link.as_ref().filter(|_| kept(name) && !waiting.iter().any(|(item, _)| item == name)) else {
            continue;
        };
        step(app, format!("Joining with {name}"));
        let joined = device::join(name, display, link).and_then(|_| settle(name, display, level));
        if let Some(watch) = lock(app).watched.get_mut(name) {
            result = result.and(joined);
            watch.joined();
        }
    }
    for (name, _) in targets.iter().filter(|(name, _)| !kept(name)) {
        device::stop(name)?;
    }
    if settings.headless {
        targets.iter().for_each(|(name, _)| device::trim(name));
    }
    match waiting.first() {
        Some((name, _)) => Err(format!("{name} keeps closing while it opens").into()),
        None => result,
    }
}

fn relaunch(app: &Shared, names: Vec<String>, level: u32) -> Outcome<()> {
    let current = lock(app);
    let opened = current.opened.as_ref().map(|(name, _)| name.clone());
    let display = |name: &String, watch: &Watch| match opened.as_ref() == Some(name) {
        true => "0".to_string(),
        false => watch.display.clone(),
    };
    let found = names.into_iter().filter_map(|name| Some((name.clone(), display(&name, current.watched.get(&name)?))));
    let targets: Vec<(String, String)> = found.collect();
    drop(current);
    begin(app, targets.len(), move |app| {
        for (name, _) in &targets {
            step(app, format!("Restarting {name}"));
            device::stop(name)?;
        }
        launch(app, targets, level)
    })
}

fn supervise(app: &Shared, level: u32) -> Outcome<()> {
    let usage = device::usage();
    let mut current = lock(app);
    let App { settings, job, opened, watched, cycle, resting, .. } = &mut *current;
    if job.active || watched.is_empty() {
        return Ok(());
    }
    let names: Vec<String> = if let Some(start) = *resting {
        let planned = settings.restart && settings.rest;
        if planned && start.elapsed().as_secs() < settings.rest_minutes * 60 {
            return Ok(());
        }
        *resting = None;
        *cycle = Instant::now();
        watched.keys().filter(|name| !usage.contains_key(*name)).cloned().collect()
    } else if settings.restart && cycle.elapsed().as_secs() >= settings.hours * 3600 {
        *cycle = Instant::now();
        let names: Vec<String> = watched.keys().cloned().collect();
        if settings.rest && settings.rest_minutes > 0 {
            *resting = Some(Instant::now());
            drop(current);
            return names.iter().try_for_each(|name| device::stop(name));
        }
        names
    } else if settings.rejoin {
        let opened = opened.as_ref().map(|(name, _)| name);
        let hidden = watched.iter_mut().filter(|(name, _)| opened != Some(*name));
        let lost = hidden.filter_map(|(name, watch)| {
            watch.lost(&rejoin::folder(name), usage.contains_key(name)).then(|| name.clone())
        });
        lost.collect()
    } else {
        return Ok(());
    };
    drop(current);
    if names.is_empty() { Ok(()) } else { relaunch(app, names, level) }
}

fn prepare(env: &mut JNIEnv, screens: &mut Screens, names: &[String], landscape: bool) -> Outcome<Vec<(String, String)>> {
    let shape = device::shape(landscape)?;
    let mut targets = Vec::new();
    for name in names {
        if !screens.open.contains_key(name) {
            let screen = Screen::new(env, &screens.context, screens.level, name, shape)?;
            screens.open.insert(name.clone(), screen);
        }
        targets.push((name.clone(), screens.open[name].id.clone()));
    }
    Ok(targets)
}

fn pictures(env: &mut JNIEnv, screens: &Screens) -> Outcome<Value> {
    let mut found = serde_json::Map::new();
    for (name, screen) in &screens.open {
        let picture = env.with_local_frame(32, |env| screen.picture(env));
        match picture {
            Ok(Some(picture)) => drop(found.insert(name.clone(), picture.into())),
            Ok(None) => {}
            Err(_) => env.exception_clear()?,
        }
    }
    Ok(json!({ "pictures": found }))
}

fn hide(app: &Shared, screens: &Screens) -> Outcome<()> {
    let Some((name, rotation)) = lock(app).opened.take() else { return Ok(()) };
    device::restore_rotation(&rotation)?;
    match screens.open.get(&name) {
        Some(screen) if device::usage().contains_key(&name) => device::place(&name, &screen.id).map(drop),
        _ => Ok(()),
    }
}

fn handle(env: &mut JNIEnv, screens: &mut Screens, app: &Shared, line: &str) -> Outcome<Value> {
    let request: Value = serde_json::from_str(line)?;
    let name = request["name"].as_str().unwrap_or_default().to_string();
    let known = |names: &[String]| -> Outcome<()> {
        let found = listed(&lock(app).settings.clone())?;
        let all = names.iter().all(|name| found.iter().any(|(item, _)| item == name));
        all.then_some(()).ok_or_else(|| "Package is not in the list".into())
    };
    match request["action"].as_str().unwrap_or_default() {
        "state" => {}
        "sync" => sync(app)?,
        "pictures" => return pictures(env, screens),
        "headless" => {
            let value = request["value"].as_bool().ok_or("Value is missing")?;
            let mut current = lock(app);
            current.settings.headless = value;
            save(&current.settings)?;
            drop(current);
            sync(app)?;
        }
        "landscape" => {
            let value = request["value"].as_bool().ok_or("Value is missing")?;
            let shape = device::shape(value)?;
            for screen in screens.open.values_mut().filter(|screen| screen.shape != shape) {
                screen.reshape(env, shape)?;
            }
            let mut current = lock(app);
            current.settings.landscape = value;
            save(&current.settings)?;
            drop(current);
            let usage = device::usage();
            for (name, screen) in screens.open.iter().filter(|(name, _)| usage.contains_key(*name)) {
                device::place(name, &screen.id)?;
            }
        }
        "open" => {
            if !screens.open.contains_key(&name) {
                return Err("Start this one first".into());
            }
            hide(app, screens)?;
            device::place(&name, "0")?;
            let rotation = device::rotate(lock(app).settings.landscape)?;
            lock(app).opened = Some((name.clone(), rotation));
            device::start(&name, "0")?;
        }
        "hide" => hide(app, screens)?,
        "prefix" | "add" => {
            if !valid(&name) {
                return Err("Use a package name such as com.roblox.client".into());
            }
            let mut current = lock(app);
            match request["action"].as_str() {
                Some("prefix") => current.settings.prefix = name,
                _ if !current.settings.added.contains(&name) => current.settings.added.push(name),
                _ => {}
            }
            save(&current.settings)?;
        }
        "forget" => {
            let mut current = lock(app);
            current.settings.added.retain(|item| *item != name);
            save(&current.settings)?;
        }
        "clone" => {
            known(std::slice::from_ref(&name))?;
            let count = request["count"].as_u64().unwrap_or(0) as usize;
            if !(1..=20).contains(&count) {
                return Err("Choose between 1 and 20 clones".into());
            }
            begin(app, count, move |app| clone(app, &name, count))?;
        }
        "remove" => {
            if !lock(app).settings.clones.contains(&name) {
                return Err("Only clones made here can be removed".into());
            }
            device::run(&["package", "uninstall", &name])?;
            let mut current = lock(app);
            current.watched.remove(&name);
            current.settings.clones.retain(|item| *item != name);
            save(&current.settings)?;
        }
        "script" => {
            let text = request["text"].as_str().unwrap_or_default().to_string();
            let known = name.chars().all(|item| item.is_ascii_alphanumeric() || item == '_');
            if !known || name.len() > 20 {
                return Err("Use the account's exact username".into());
            }
            let mut current = lock(app);
            current.settings.scripts.retain(|account, _| !account.eq_ignore_ascii_case(&name));
            if !text.trim().is_empty() {
                current.settings.scripts.insert(name, text);
            }
            save(&current.settings)?;
            drop(current);
            sync(app)?;
        }
        "webhook" => {
            let minutes = request["minutes"].as_u64().filter(|value| (1..=60).contains(value));
            if !name.is_empty() && !status::valid(&name) {
                return Err("Use a link such as https://discord.com/api/webhooks/...".into());
            }
            let mut current = lock(app);
            current.settings.webhook = name;
            current.settings.minutes = minutes.ok_or("Choose between 1 and 60 minutes")?;
            current.report.clear();
            save(&current.settings)?;
        }
        "rejoin" => {
            let flag = |key: &str| request[key].as_bool().ok_or("Value is missing");
            let number = |key: &str, least: u64, most: u64| {
                let value = request[key].as_u64().filter(|value| (least..=most).contains(value));
                value.ok_or_else(|| format!("Choose between {least} and {most}"))
            };
            let (rejoin, restart, rest) = (flag("rejoin")?, flag("restart")?, flag("rest")?);
            let (hours, rest_minutes) = (number("hours", 1, 24)?, number("rest_minutes", 0, 720)?);
            if (rejoin || restart || !name.is_empty()) && rejoin::link(&name).is_none() {
                return Err("Add a game ID or a Roblox game link first".into());
            }
            let mut current = lock(app);
            if (restart, hours) != (current.settings.restart, current.settings.hours) {
                current.cycle = Instant::now();
            }
            let saved = current.settings.clone();
            current.settings = Settings { rejoin, link: name, restart, hours, rest, rest_minutes, ..saved };
            save(&current.settings)?;
        }
        "report" => {
            if lock(app).settings.webhook.is_empty() {
                return Err("Save a webhook link first".into());
            }
            let (machine, level) = (env.get_java_vm()?, screens.level);
            begin(app, 1, move |app| {
                step(app, "Sending the report".to_string());
                let mut env = machine.attach_current_thread()?;
                send_report(&mut env, app, level)
            })?;
        }
        "start" => {
            if !device::hidden_screens(screens.level) {
                return Err("This Android version cannot run apps on hidden screens".into());
            }
            let names: Vec<String> = serde_json::from_value(request["names"].clone())?;
            known(&names)?;
            let landscape = lock(app).settings.landscape;
            let level = screens.level;
            let targets = prepare(env, screens, &names, landscape)?;
            if lock(app).job.active {
                return Err("Wait for the current task to finish".into());
            }
            let mut current = lock(app);
            if current.watched.is_empty() {
                current.cycle = Instant::now();
            }
            for (name, display) in &targets {
                current.watched.insert(name.clone(), Watch::new(display));
            }
            drop(current);
            begin(app, targets.len(), move |app| launch(app, targets, level))?;
        }
        "stop" => {
            let names: Vec<String> = serde_json::from_value(request["names"].clone())?;
            known(&names)?;
            let mut current = lock(app);
            current.watched.retain(|name, _| !names.contains(name));
            if current.watched.is_empty() {
                current.resting = None;
            }
            drop(current);
            for name in names {
                device::stop(&name)?;
                if let Some(screen) = screens.open.remove(&name) {
                    screen.close(env)?;
                }
            }
        }
        _ => return Err("Unknown action".into()),
    }
    state(app)
}

#[no_mangle]
pub extern "system" fn JNI_OnLoad(machine: *mut sys::JavaVM, _: *mut c_void) -> sys::jint {
    panic::set_hook(Box::new(|_| {}));
    let result = panic::catch_unwind(|| -> Outcome<()> {
        let machine = unsafe { JavaVM::from_raw(machine) }?;
        serve(&mut machine.get_env()?)
    });
    std::process::exit(!matches!(result, Ok(Ok(()))) as i32)
}

fn listen(machine: &JavaVM, runtime: &GlobalRef, lines: &Sender<String>) -> Outcome<()> {
    let mut env = machine.attach_current_thread()?;
    for line in stdin().lines() {
        lines.send(line?)?;
        let _held = env.lock_obj(runtime)?;
        env.call_method(runtime, "notifyAll", "()V", &[])?;
    }
    Ok(())
}

fn rest(env: &mut JNIEnv, runtime: &GlobalRef) -> Outcome<()> {
    env.call_method(runtime, "wait", "(J)V", &[JValue::Long(1000)])?;
    Ok(())
}

fn serve(env: &mut JNIEnv) -> Outcome<()> {
    let level = device::sdk();
    let mut screens = Screens { context: screen::context(env)?, level, open: HashMap::new() };
    device::join_global_mounts();
    fs::create_dir_all(folder())?;
    let saved = fs::read(folder().join("settings.json")).ok();
    let settings = saved.and_then(|data| serde_json::from_slice(&data).ok()).unwrap_or_default();
    let app = Arc::new(Mutex::new(App {
        settings,
        job: Job::default(),
        executors: Vec::new(),
        ticks: HashMap::new(),
        polled: Instant::now(),
        opened: None,
        report: String::new(),
        watched: BTreeMap::new(),
        cycle: Instant::now(),
        resting: None,
    }));
    let (machine, shared) = (env.get_java_vm()?, app.clone());
    thread::spawn(move || repeat_reports(&machine, &shared, level).is_ok());
    let shared = app.clone();
    thread::spawn(move || loop {
        device::pause(10);
        let _ = supervise(&shared, level);
    });
    let kind = "java/lang/Runtime";
    let runtime = env.call_static_method(kind, "getRuntime", format!("()L{kind};"), &[])?.l()?;
    let _held = env.lock_obj(&runtime)?;
    let runtime = env.new_global_ref(&runtime)?;
    let (sender, lines) = channel();
    let (machine, shared) = (env.get_java_vm()?, runtime.clone());
    thread::spawn(move || listen(&machine, &shared, &sender).is_ok());
    loop {
        let line = match lines.try_recv() {
            Ok(line) => line,
            Err(TryRecvError::Empty) => {
                rest(env, &runtime)?;
                continue;
            }
            Err(TryRecvError::Disconnected) => break,
        };
        let reply = env.with_local_frame(64, |env| handle(env, &mut screens, &app, &line));
        let reply = reply.unwrap_or_else(|error| {
            let _ = env.exception_clear();
            json!({ "error": error.to_string() })
        });
        writeln!(stdout(), "{reply}")?;
    }
    while lock(&app).job.active {
        rest(env, &runtime)?;
    }
    Ok(())
}
