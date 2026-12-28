use crate::apk::Outcome;
use jni::objects::{GlobalRef, JObject, JString, JValue};
use jni::{sys, JNIEnv, JavaVM};
use std::ffi::c_void;
use std::io::{BufRead, BufReader, Read, Write};
use std::process::{ChildStdin, ChildStdout, Command, Stdio};
use std::sync::{Mutex, MutexGuard, OnceLock};
use std::{fs::File, thread};
use tiny_http::{Header, Method, Request, Response, Server};

type Root = (ChildStdin, BufReader<ChildStdout>);

#[repr(C)]
pub struct Activity {
    callbacks: *mut c_void,
    machine: *mut c_void,
    env: *mut sys::JNIEnv,
    object: sys::jobject,
}

#[no_mangle]
pub unsafe extern "C" fn ANativeActivity_onCreate(activity: *mut Activity, _: *mut c_void, _: usize) {
    let Ok(mut env) = JNIEnv::from_raw((*activity).env) else { return };
    let object = JObject::from_raw((*activity).object);
    if show(&mut env, &object).is_err() {
        let _ = env.exception_clear();
    }
}

fn show(env: &mut JNIEnv, activity: &JObject) -> Outcome<()> {
    static ADDRESS: OnceLock<String> = OnceLock::new();
    if ADDRESS.get().is_none() {
        let info = env.call_method(activity, "getApplicationInfo", "()Landroid/content/pm/ApplicationInfo;", &[])?.l()?;
        let mut field = |name| -> Outcome<String> {
            let value = JString::from(env.get_field(&info, name, "Ljava/lang/String;")?.l()?);
            let text = env.get_string(&value)?.into();
            Ok(text)
        };
        let (source, folder) = (field("sourceDir")?, field("nativeLibraryDir")?);
        let boot = format!("CLASSPATH='{source}' exec app_process /system/bin Boot '{folder}/libshell.so'");
        let _ = ADDRESS.set(serve(boot)?);
    }
    *current() = Some((env.get_java_vm()?, env.new_global_ref(activity)?));
    let null = JObject::null();
    let window = env.call_method(activity, "getWindow", "()Landroid/view/Window;", &[])?.l()?;
    env.call_method(&window, "takeSurface", "(Landroid/view/SurfaceHolder$Callback2;)V", &[JValue::Object(&null)])?;
    env.call_method(&window, "takeInputQueue", "(Landroid/view/InputQueue$Callback;)V", &[JValue::Object(&null)])?;
    env.call_method(&window, "setFormat", "(I)V", &[JValue::Int(1)])?;
    let color = JValue::Int(0xff141312u32 as i32);
    env.call_method(&window, "setStatusBarColor", "(I)V", &[color])?;
    env.call_method(&window, "setNavigationBarColor", "(I)V", &[color])?;

    let view = env.new_object("android/webkit/WebView", "(Landroid/content/Context;)V", &[JValue::Object(activity)])?;
    let settings = env.call_method(&view, "getSettings", "()Landroid/webkit/WebSettings;", &[])?.l()?;
    env.call_method(settings, "setJavaScriptEnabled", "(Z)V", &[JValue::Bool(1)])?;
    env.call_method(&view, "setBackgroundColor", "(I)V", &[color])?;
    env.call_method(&view, "setOverScrollMode", "(I)V", &[JValue::Int(2)])?;
    env.call_method(activity, "setContentView", "(Landroid/view/View;)V", &[JValue::Object(&view)])?;
    let address = env.new_string(ADDRESS.get().ok_or("server is missing")?)?;
    env.call_method(&view, "loadUrl", "(Ljava/lang/String;)V", &[JValue::Object(&address)])?;
    Ok(())
}

fn current() -> MutexGuard<'static, Option<(JavaVM, GlobalRef)>> {
    static CURRENT: Mutex<Option<(JavaVM, GlobalRef)>> = Mutex::new(None);
    CURRENT.lock().unwrap_or_else(|error| error.into_inner())
}

fn turn(landscape: bool) -> Outcome<()> {
    let current = current();
    let Some((machine, activity)) = current.as_ref() else { return Ok(()) };
    let mut env = machine.attach_current_thread()?;
    let kind = JValue::Int(if landscape { 6 } else { 7 });
    if env.call_method(activity, "setRequestedOrientation", "(I)V", &[kind]).is_err() {
        env.exception_clear()?;
    }
    Ok(())
}

fn serve(program: String) -> Outcome<String> {
    let mut seed = [0u8; 16];
    File::open("/dev/urandom")?.read_exact(&mut seed)?;
    let token: String = seed.iter().map(|byte| format!("{byte:02x}")).collect();
    let server = Server::http("127.0.0.1:0")?;
    let address = format!("http://{}/#{token}", server.server_addr());
    thread::spawn(move || {
        let mut root = None;
        for request in server.incoming_requests() {
            let _ = answer(request, &token, &program, &mut root);
        }
    });
    Ok(address)
}

fn answer(mut request: Request, token: &str, program: &str, root: &mut Option<Root>) -> Outcome<()> {
    if *request.method() == Method::Get {
        let kind = Header::from_bytes("Content-Type", "text/html; charset=utf-8").map_err(|_| "bad header")?;
        request.respond(Response::from_string(include_str!("../ui/index.html")).with_header(kind))?;
        return Ok(());
    }
    let allowed = request.headers().iter().any(|item| item.field.equiv("token") && item.value.as_str() == token);
    if !allowed {
        request.respond(Response::empty(403))?;
        return Ok(());
    }
    let mut line = String::new();
    request.as_reader().read_to_string(&mut line)?;
    let reply = ask(&line, program, root).unwrap_or_else(|_| {
        *root = None;
        r#"{"root":false}"#.to_string()
    });
    if let Some((_, value)) = reply.split_once("\"landscape\":") {
        turn(value.starts_with("true"))?;
    }
    request.respond(Response::from_string(reply))?;
    Ok(())
}

fn ask(line: &str, program: &str, root: &mut Option<Root>) -> Outcome<String> {
    if root.is_none() {
        let command = Command::new("su").args(["-c", program]).stdin(Stdio::piped()).stdout(Stdio::piped()).spawn();
        let mut child = command?;
        let input = child.stdin.take().ok_or("no input")?;
        let output = child.stdout.take().ok_or("no output")?;
        thread::spawn(move || child.wait());
        *root = Some((input, BufReader::new(output)));
    }
    let (input, output) = root.as_mut().ok_or("no root")?;
    writeln!(input, "{}", line.replace('\n', " "))?;
    let mut reply = String::new();
    while output.read_line(&mut reply)? > 0 && !reply.starts_with('{') {
        reply.clear();
    }
    if reply.is_empty() {
        return Err("root was denied".into());
    }
    Ok(reply)
}
