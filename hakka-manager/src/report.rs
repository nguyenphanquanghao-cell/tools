use crate::apk::Outcome;
use crate::status::{playing, status, words};
use crate::{device, rejoin, stacks};
use jni::objects::{JObject, JValue};
use jni::JNIEnv;
use serde_json::{json, Value};
use std::{fs, time::Instant};

const TEXT: &str = "Ljava/lang/String;";
const BOUNDARY: &str = "hakka-manager-report";

pub fn account(package: &str) -> String {
    let file = format!("/data/data/{package}/files/appData/LocalStorage/appStorage.json");
    let saved = fs::read(file).ok().and_then(|data| serde_json::from_slice::<Value>(&data).ok());
    saved.and_then(|value| Some(value["Username"].as_str()?.to_string())).unwrap_or_default()
}

fn journal(package: &str) -> String {
    let newest = rejoin::newest(&rejoin::folder(package));
    let data = newest.and_then(|path| fs::read(path).ok()).unwrap_or_default();
    String::from_utf8_lossy(&data).into_owned()
}

fn plain(text: &str) -> String {
    text.chars().flat_map(|item| "\\`*_~|<>".contains(item).then_some('\\').into_iter().chain([item])).collect()
}

fn describe(packages: &[(String, String)], level: u32) -> String {
    let (before, busy, since) = (device::usage(), device::processor(), Instant::now());
    device::pause(2);
    let (after, now) = (device::usage(), device::processor());
    let journals: Vec<String> = packages.iter().map(|(name, _)| journal(name)).collect();
    let idle = packages.iter().zip(&journals).any(|((name, _), text)| after.contains_key(name) && !playing(text));
    let windows = if idle && level > 29 { device::windows() } else { String::new() };
    let list = device::stacks().unwrap_or_default();
    let (total, free) = device::memory();
    let megabytes = |bytes: u64| bytes / 1048576;
    let load = 100 * (now.0 - busy.0) / (now.1 - busy.1).max(1);
    let mut lines = vec![format!("CPU {load}%, RAM {} of {} MB", megabytes(total - free), megabytes(total))];
    for ((name, title), journal) in packages.iter().zip(&journals) {
        let account = account(name);
        let label = plain(if account.is_empty() { title } else { &account });
        let Some(item) = after.get(name) else {
            lines.push(format!("\n**{label}**\nOffline"));
            continue;
        };
        let screen = stacks::locate(&list, name).map_or("", |place| place.top);
        let status = status(journal, screen, &words(&windows, name), level);
        let ticks = before.get(name).map_or(item.ticks, |item| item.ticks);
        let cpu = device::percent(ticks, item.ticks, since);
        lines.push(format!("\n**{label}**\n{status}, RAM {} MB, CPU {cpu}%", megabytes(item.memory)));
    }
    lines.join("\n").chars().take(4000).collect()
}

fn body(text: &str, picture: Option<&[u8]>) -> Vec<u8> {
    let mut embed = json!({ "title": "Hakka Manager", "description": text, "color": 0xd1442f });
    if picture.is_some() {
        embed["image"] = json!({ "url": "attachment://screen.png" });
    }
    let payload = json!({ "embeds": [embed], "allowed_mentions": { "parse": [] } });
    let start = format!("--{BOUNDARY}\r\nContent-Disposition: form-data; name=");
    let mut data = format!("{start}\"payload_json\"\r\nContent-Type: application/json\r\n\r\n{payload}\r\n").into_bytes();
    if let Some(picture) = picture {
        let head = format!("{start}\"files[0]\"; filename=\"screen.png\"\r\nContent-Type: image/png\r\n\r\n");
        data.extend([head.as_bytes(), picture, b"\r\n"].concat());
    }
    data.extend(format!("--{BOUNDARY}--\r\n").bytes());
    data
}

pub fn send(env: &mut JNIEnv, address: &str, packages: &[(String, String)], level: u32) -> Outcome<()> {
    let picture = device::capture();
    let data = body(&describe(packages, level), picture.as_deref());
    let code = post(env, address, &data);
    if env.exception_check()? {
        env.exception_clear()?;
        return Err("Discord could not be reached".into());
    }
    match code? {
        200..=299 => Ok(()),
        401 | 404 => Err("Discord does not know this webhook".into()),
        code => Err(format!("Discord refused the report ({code})").into()),
    }
}

fn post(env: &mut JNIEnv, address: &str, data: &[u8]) -> Outcome<i32> {
    let address = JObject::from(env.new_string(address)?);
    let target = env.new_object("java/net/URL", format!("({TEXT})V"), &[JValue::Object(&address)])?;
    let link = env.call_method(target, "openConnection", "()Ljava/net/URLConnection;", &[])?.l()?;
    env.call_method(&link, "setConnectTimeout", "(I)V", &[JValue::Int(15000)])?;
    env.call_method(&link, "setReadTimeout", "(I)V", &[JValue::Int(30000)])?;
    env.call_method(&link, "setDoOutput", "(Z)V", &[JValue::Bool(1)])?;
    let kind = format!("multipart/form-data; boundary={BOUNDARY}");
    for (name, value) in [("Content-Type", kind.as_str()), ("User-Agent", "hakka-manager")] {
        let name = JObject::from(env.new_string(name)?);
        let value = JObject::from(env.new_string(value)?);
        let pair = [JValue::Object(&name), JValue::Object(&value)];
        env.call_method(&link, "setRequestProperty", format!("({TEXT}{TEXT})V"), &pair)?;
    }
    let output = env.call_method(&link, "getOutputStream", "()Ljava/io/OutputStream;", &[])?.l()?;
    let bytes = JObject::from(env.byte_array_from_slice(data)?);
    env.call_method(&output, "write", "([B)V", &[JValue::Object(&bytes)])?;
    env.call_method(&output, "close", "()V", &[])?;
    let code = env.call_method(&link, "getResponseCode", "()I", &[])?.i()?;
    env.call_method(&link, "disconnect", "()V", &[])?;
    Ok(code)
}
