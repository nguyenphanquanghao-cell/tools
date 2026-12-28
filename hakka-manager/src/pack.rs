use sha1::{Digest, Sha1};
use shell::apk::{rebuild, Identity, Outcome};
use std::{env, fs, path::Path};

fn boot() -> Vec<u8> {
    let strings = [
        "LBoot;",
        "Ljava/lang/Object;",
        "Ljava/lang/String;",
        "Ljava/lang/System;",
        "V",
        "VL",
        "[Ljava/lang/String;",
        "load",
        "main",
    ];
    let (string_ids, type_ids, proto_ids, method_ids, class_defs) = (112, 148, 172, 196, 212);
    let (lists, code) = (244u32, 260u32);
    let class_data = code + 32;
    let mut text = Vec::new();
    let mut offsets = Vec::new();
    for string in strings {
        offsets.push(class_data + 8 + text.len() as u32);
        text.push(string.len() as u8);
        text.extend(string.bytes());
        text.push(0);
    }
    text.resize(text.len().next_multiple_of(4), 0);
    let map = class_data + 8 + text.len() as u32;

    let mut words = vec![0x70, 0x12345678, 0, 0, map, 9, string_ids, 6, type_ids, 2, proto_ids, 0, 0, 2, method_ids];
    words.extend([1, class_defs, map + 136 - lists, lists]);
    words.extend(offsets);
    words.extend([0, 1, 2, 3, 4, 6]);
    words.extend([5, 4, lists, 5, 4, lists + 8]);
    words.extend([1 << 16, 8, 3, 7]);
    words.extend([0, 1, 1, 0, u32::MAX, 0, class_data, 0]);
    words.extend([1, 2, 1, 5]);
    words.extend([0x0001_0002, 0x0000_0001, 0, 7, 0x0046_0012, 0x1071_0001, 0x0000_0001, 0x0000_000e]);
    let mut body: Vec<u8> = words.iter().flat_map(|word: &u32| word.to_le_bytes()).collect();
    body.extend([0, 0, 1, 0, 0, 9, code as u8 | 0x80, (code >> 7) as u8]);
    body.extend(text);
    let sections = [
        (0u32, 1u32, 0u32),
        (1, 9, string_ids),
        (2, 6, type_ids),
        (3, 2, proto_ids),
        (5, 2, method_ids),
        (6, 1, class_defs),
        (0x1001, 2, lists),
        (0x2001, 1, code),
        (0x2000, 1, class_data),
        (0x2002, 9, class_data + 8),
        (0x1000, 1, map),
    ];
    body.extend((sections.len() as u32).to_le_bytes());
    for (kind, count, offset) in sections {
        [kind, count, offset].iter().for_each(|word| body.extend(word.to_le_bytes()));
    }
    let mut file = b"dex\n035\0".to_vec();
    let size = (36 + body.len() as u32).to_le_bytes();
    let hash = Sha1::new().chain_update(size).chain_update(&body).finalize();
    let (mut low, mut high) = (1u32, 0u32);
    for byte in hash.iter().chain(&size).chain(&body) {
        low = (low + *byte as u32) % 65521;
        high = (high + low) % 65521;
    }
    file.extend((high << 16 | low).to_le_bytes());
    file.extend(hash);
    file.extend(size);
    file.extend(body);
    file
}

fn main() -> Outcome<()> {
    let args: Vec<String> = env::args().skip(1).collect();
    let [base, libs, key, out] = args.as_slice() else {
        return Err("usage: pack <base apk> <libs folder> <key folder> <output apk>".into());
    };
    let mut files = vec![("classes.dex".to_string(), boot())];
    for folder in fs::read_dir(libs)? {
        let folder = folder?;
        for file in fs::read_dir(folder.path())? {
            let file = file?;
            let name = format!("lib/{}/{}", folder.file_name().to_string_lossy(), file.file_name().to_string_lossy());
            files.push((name, fs::read(file.path())?));
        }
    }
    fs::write(out, rebuild(&fs::read(base)?, &files, &Identity::load(Path::new(key))?)?)?;
    Ok(())
}
