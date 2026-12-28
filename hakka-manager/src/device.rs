use crate::{apk::Outcome, screen::Shape, stacks};
use std::collections::HashMap;
use std::io::Write;
use std::os::fd::AsRawFd;
use std::process::{Command, Stdio};
use std::{fs, thread, time::Duration, time::Instant};

pub struct Usage {
    pub memory: u64,
    pub ticks: u64,
}

fn call(program: &str, args: &[&str], input: &[u8]) -> Outcome<String> {
    let mut child = Command::new(program)
        .args(args)
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()?;
    let sent = child.stdin.take().map(|mut pipe| pipe.write_all(input));
    let output = child.wait_with_output()?;
    let text = String::from_utf8_lossy(&output.stdout).trim().to_string();
    if output.status.success() && !text.starts_with("Failure") && !text.starts_with("Error") {
        sent.transpose()?;
        return Ok(text);
    }
    let error = String::from_utf8_lossy(&output.stderr).trim().to_string();
    let message = if error.is_empty() { text } else { error };
    let line = message.lines().find(|line| !line.is_empty() && !line.contains("Exception occurred"));
    Err(line.unwrap_or("command failed").to_string().into())
}

pub fn join_global_mounts() {
    extern "C" {
        fn setns(file: i32, kind: i32) -> i32;
    }
    if let Ok(space) = fs::File::open("/proc/1/ns/mnt") {
        unsafe { setns(space.as_raw_fd(), 0x20000) };
    }
}

pub fn paths(package: &str) -> Outcome<String> {
    call("/system/bin/sh", &["/system/bin/pm", "path", package], &[])
}

pub fn run(args: &[&str]) -> Outcome<String> {
    call("/system/bin/cmd", args, &[])
}

pub fn sdk() -> u32 {
    let level = call("/system/bin/getprop", &["ro.build.version.sdk"], &[]);
    level.ok().and_then(|text| text.parse().ok()).unwrap_or(26)
}

pub fn packages() -> Outcome<Vec<(String, u64)>> {
    let list = ["package", "list", "packages", "--user", "0", "--show-versioncode"];
    let text = run(&list).or_else(|_| run(&list[..5]))?;
    let mut found = Vec::new();
    for line in text.lines() {
        let mut parts = line.trim_start_matches("package:").split_whitespace();
        let name = parts.next().unwrap_or_default().to_string();
        let version = parts.find_map(|part| part.strip_prefix("versionCode:")?.parse().ok());
        found.push((name, version.unwrap_or(0)));
    }
    Ok(found)
}

pub fn roblox() -> Vec<String> {
    let list = ["package", "query-activities", "--brief", "--user", "0"];
    let filter = ["-a", "android.intent.action.MAIN", "-c", "android.intent.category.LAUNCHER"];
    let text = run(&[&list[..], &filter[..]].concat()).unwrap_or_default();
    let parts = text.lines().filter_map(|line| line.trim().split_once('/'));
    parts.filter(|(_, screen)| screen.starts_with("com.roblox.")).map(|(name, _)| name.to_string()).collect()
}

pub fn usage() -> HashMap<String, Usage> {
    let mut found: HashMap<String, Usage> = HashMap::new();
    for entry in fs::read_dir("/proc").into_iter().flatten().flatten() {
        let folder = entry.path();
        let command = fs::read(folder.join("cmdline")).unwrap_or_default();
        let title = command.split(|byte| *byte == 0).next().unwrap_or_default();
        let title = String::from_utf8_lossy(title);
        let name = title.split(':').next().unwrap_or_default();
        if name.is_empty() || name.contains('/') || !name.contains('.') {
            continue;
        }
        let stat = fs::read_to_string(folder.join("stat")).unwrap_or_default();
        let fields: Vec<&str> = stat.rsplit(") ").next().unwrap_or_default().split(' ').collect();
        let number = |index: usize| fields.get(index).and_then(|field| field.parse::<u64>().ok()).unwrap_or(0);
        let item = found.entry(name.to_string()).or_insert(Usage { memory: 0, ticks: 0 });
        item.memory += number(21) * page_size();
        item.ticks += number(11) + number(12);
    }
    found
}

fn page_size() -> u64 {
    extern "C" {
        fn getpagesize() -> i32;
    }
    unsafe { getpagesize() as u64 }
}

pub fn memory() -> (u64, u64) {
    let text = fs::read_to_string("/proc/meminfo").unwrap_or_default();
    let field = |name: &str| {
        let line = text.lines().find(|line| line.starts_with(name));
        line.and_then(|line| line.split_whitespace().nth(1)?.parse::<u64>().ok()).unwrap_or(0) * 1024
    };
    (field("MemTotal:"), field("MemAvailable:"))
}

fn component(package: &str) -> Outcome<String> {
    let main = ["-a", "android.intent.action.MAIN", "-c", "android.intent.category.LAUNCHER", package];
    let text = run(&[&["package", "resolve-activity", "--brief"], &main[..]].concat())?;
    let found = text.lines().last().filter(|line| line.contains('/')).ok_or("no screen to open")?;
    Ok(found.to_string())
}

pub fn allow_storage(package: &str) {
    for name in ["READ", "WRITE"] {
        let _ = run(&["package", "grant", package, &format!("android.permission.{name}_EXTERNAL_STORAGE")]);
    }
}

pub fn start(package: &str, display: &str) -> Outcome<()> {
    let main = ["-a", "android.intent.action.MAIN", "-c", "android.intent.category.LAUNCHER"];
    let target = ["--display", display, "-n", &component(package)?];
    run(&[&["activity", "start"], &main[..], &target[..]].concat()).map(drop)
}

pub fn join(package: &str, display: &str, link: &str) -> Outcome<()> {
    let view = ["-a", "android.intent.action.VIEW", "-c", "android.intent.category.BROWSABLE", "-d", link];
    let target = ["--display", display, "-p", package];
    run(&[&["activity", "start"], &view[..], &target[..]].concat()).map(drop)
}

pub fn stacks() -> Outcome<String> {
    call("/system/bin/sh", &["/system/bin/am", "stack", "list"], &[])
}

pub fn windows() -> String {
    let file = "/data/local/tmp/hakka_windows.xml";
    let _ = call("/system/bin/sh", &["/system/bin/uiautomator", "dump", "--windows", file], &[]);
    let text = fs::read_to_string(file).unwrap_or_default();
    let _ = fs::remove_file(file);
    text
}

pub fn capture() -> Option<Vec<u8>> {
    let data = Command::new("/system/bin/screencap").arg("-p").output().ok()?.stdout;
    let start = data.windows(8).position(|part| part == b"\x89PNG\r\n\x1a\n")?;
    Some(data[start..].to_vec())
}

pub fn processor() -> (u64, u64) {
    let text = fs::read_to_string("/proc/stat").unwrap_or_default();
    let line = text.lines().next().unwrap_or_default();
    let fields: Vec<u64> = line.split_whitespace().skip(1).take(8).filter_map(|item| item.parse().ok()).collect();
    let total: u64 = fields.iter().sum();
    (total - fields.iter().skip(3).take(2).sum::<u64>(), total)
}

pub fn hidden_screens(level: u32) -> bool {
    let feature = "feature:android.software.activities_on_secondary_displays";
    level > 27 || run(&["package", "list", "features"]).is_ok_and(|text| text.lines().any(|line| line == feature))
}

pub fn place(package: &str, display: &str) -> Outcome<bool> {
    let list = stacks()?;
    let found = stacks::locate(&list, package).ok_or("The app closed while it was opening")?;
    if found.display != display {
        if found.stack == "1" && sdk() < 28 {
            return Err("Stop this one and start it again".into());
        }
        call("/system/bin/sh", &["/system/bin/am", "display", "move-stack", found.stack, display], &[])?;
    }
    Ok(["/com.roblox.client.startup.", "/.startup."].iter().any(|part| found.top.contains(part)))
}

pub fn stop(package: &str) -> Outcome<()> {
    run(&["activity", "force-stop", package]).map(drop)
}

pub fn trim(package: &str) {
    let _ = run(&["activity", "send-trim-memory", package, "RUNNING_CRITICAL"]);
}

fn main_shape() -> Outcome<Shape> {
    let read = |topic| -> Outcome<String> {
        let text = call("/system/bin/sh", &["/system/bin/wm", topic], &[])?;
        Ok(text.rsplit(": ").next().unwrap_or_default().trim().to_string())
    };
    let size = read("size")?;
    let (width, height) = size.split_once('x').ok_or("screen size unknown")?;
    Ok(Shape { width: width.parse()?, height: height.parse()?, density: read("density")?.parse()? })
}

pub fn shape(landscape: bool) -> Outcome<Shape> {
    let Shape { width, height, density } = main_shape()?;
    let (long, short) = (width.max(height), width.min(height));
    let (width, height) = if landscape { (long, short) } else { (short, long) };
    Ok(Shape { width, height, density })
}

pub fn rotate(landscape: bool) -> Outcome<String> {
    let shape = main_shape()?;
    let turned = landscape != (shape.width > shape.height);
    let before = run(&["settings", "get", "system", "accelerometer_rotation"])?;
    run(&["settings", "put", "system", "accelerometer_rotation", "0"])?;
    run(&["settings", "put", "system", "user_rotation", if turned { "1" } else { "0" }])?;
    Ok(before)
}

pub fn restore_rotation(before: &str) -> Outcome<()> {
    run(&["settings", "put", "system", "accelerometer_rotation", before]).map(drop)
}

pub fn install(files: &[(String, Vec<u8>)]) -> Outcome<()> {
    let text = run(&["package", "install-create", "-r", "--user", "0"])?;
    let session = text.split(['[', ']']).nth(1).ok_or("install session was not created")?;
    let result = files.iter().try_for_each(|(name, data)| {
        let size = data.len().to_string();
        let args = ["package", "install-write", "-S", &size, session, name, "-"];
        call("/system/bin/cmd", &args, data).map(drop)
    });
    if let Err(error) = result.and_then(|_| run(&["package", "install-commit", session]).map(drop)) {
        let _ = run(&["package", "install-abandon", session]);
        return Err(error);
    }
    Ok(())
}

pub fn pause(seconds: u64) {
    thread::sleep(Duration::from_secs(seconds));
}

pub fn percent(before: u64, after: u64, since: Instant) -> u64 {
    let cores = std::thread::available_parallelism().map_or(1, |count| count.get());
    let seconds = since.elapsed().as_secs_f64().max(0.1) * cores as f64;
    (after.saturating_sub(before) as f64 / seconds).round() as u64
}
