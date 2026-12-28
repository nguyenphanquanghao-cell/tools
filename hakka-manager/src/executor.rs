use serde::Serialize;
use std::collections::BTreeMap;
use std::io::Write;
use std::os::unix::fs::{chown, fchown, MetadataExt};
use std::path::{Path, PathBuf};
use std::{fs, io};

const HEADLESS: &str = "gamemanager.lua";
const SCRIPT: &str = include_str!("../ui/gamemanager.lua");

#[derive(Serialize)]
pub struct Executor {
    name: String,
    path: PathBuf,
    active: bool,
}

impl Executor {
    pub fn apply(&mut self, scripts: &BTreeMap<String, String>) {
        self.active = self.write(scripts).is_ok() && !scripts.is_empty();
    }

    fn write(&self, scripts: &BTreeMap<String, String>) -> io::Result<()> {
        for entry in fs::read_dir(&self.path)?.flatten() {
            let name = entry.file_name().to_string_lossy().into_owned();
            let ours = name.starts_with("hakka_manager_") && name.ends_with(".lua");
            let headless = name == HEADLESS && fs::read_to_string(entry.path()).is_ok_and(|text| text == SCRIPT);
            if (ours || headless) && !scripts.contains_key(&name) {
                fs::remove_file(entry.path())?;
            }
        }
        let owner = fs::metadata(&self.path)?;
        for (name, text) in scripts {
            let file = self.path.join(name);
            let _ = fs::remove_file(&file);
            let mut output = fs::File::create_new(&file)?;
            output.write_all(text.as_bytes())?;
            fchown(&output, Some(owner.uid()), Some(owner.gid()))?;
        }
        Ok(())
    }
}

pub fn scripts(headless: bool, saved: &BTreeMap<String, String>) -> BTreeMap<String, String> {
    let mut files = BTreeMap::new();
    if headless {
        files.insert(HEADLESS.to_string(), SCRIPT.to_string());
    }
    for (account, text) in saved {
        if account.is_empty() {
            files.insert("hakka_manager_all.lua".to_string(), text.clone());
        } else {
            let account = account.to_lowercase();
            let text = include_str!("../ui/account.lua").replace("account_name", &account) + text;
            files.insert(format!("hakka_manager_user_{account}.lua"), text);
        }
    }
    files
}

pub fn find(packages: &[String]) -> Vec<Executor> {
    let mut found = Vec::new();
    let storage = Path::new("/data/media/0");
    for (name, folder) in [("Arceus X", "autoexec"), ("Delta", "Autoexecute")] {
        let home = storage.join(name);
        let mut present = Vec::new();
        walk(&home, 1, &mut present);
        let Ok(owner) = fs::metadata(&home) else { continue };
        let folder = home.join(folder);
        if present.is_empty() && fs::create_dir(&folder).is_ok() {
            let _ = chown(&folder, Some(owner.uid()), Some(owner.gid()));
            let _ = fs::set_permissions(&folder, owner.permissions());
        }
    }
    walk(storage, 4, &mut found);
    for package in packages {
        walk(&storage.join("Android/data").join(package), 5, &mut found);
        walk(&Path::new("/data/data").join(package), 5, &mut found);
    }
    found
}

fn walk(folder: &Path, depth: usize, found: &mut Vec<Executor>) {
    for entry in fs::read_dir(folder).into_iter().flatten().flatten() {
        if !entry.file_type().is_ok_and(|kind| kind.is_dir()) {
            continue;
        }
        let path = entry.path();
        let title = entry.file_name().to_string_lossy().to_lowercase();
        let plain: String = title.chars().filter(|item| item.is_alphanumeric()).collect();
        if plain == "autoexec" || plain == "autoexecute" {
            let parent = folder.file_name().unwrap_or_default().to_string_lossy();
            found.push(Executor { name: parent.into_owned(), path, active: false });
        } else if depth > 1 && path != Path::new("/data/media/0/Android") {
            walk(&path, depth - 1, found);
        }
    }
}
