use shell::apk::{extract, package_name, rebuild, rename, Identity};

#[test]
fn clone_gets_its_own_identity() {
    let source = include_bytes!("sample.apk");
    let manifest = extract(source, "AndroidManifest.xml").unwrap();
    let renamed = rename(&manifest, "com.sample.game7", "Sample 7").unwrap();
    assert_eq!(package_name(&renamed).unwrap(), "com.sample.game7");

    let wide: Vec<u8> = renamed.iter().copied().filter(|byte| *byte != 0).collect();
    let text = String::from_utf8_lossy(&wide);
    for expected in [
        "com.sample.game7.PUSH",
        "com.sample.game7.com.other.SHARED",
        "com.sample.game7.task",
        "com.sample.game7.files;com.sample.game7.com.other.files",
        "com.sample.game.Main",
        "Sample 7",
    ] {
        assert!(text.contains(expected), "{expected}");
    }

    let folder = std::env::temp_dir().join(format!("hakka-{}", std::process::id()));
    let identity = Identity::load(&folder).unwrap();
    let files = [("AndroidManifest.xml".to_string(), renamed.clone())];
    let first = rebuild(source, &files, &identity).unwrap();
    let second = rebuild(&first, &files, &Identity::load(&folder).unwrap()).unwrap();
    std::fs::remove_dir_all(folder).unwrap();
    assert_eq!(extract(&second, "AndroidManifest.xml").unwrap(), renamed);
    assert_eq!(extract(&second, "resources.arsc").ok(), extract(source, "resources.arsc").ok());
}

#[test]
fn damaged_files_are_rejected() {
    let source = include_bytes!("sample.apk");
    assert!(extract(&source[..source.len() / 2], "AndroidManifest.xml").is_err());
    let manifest = extract(source, "AndroidManifest.xml").unwrap();
    assert!(package_name(&manifest[..40]).is_err());
}
