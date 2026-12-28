use crate::status;
use std::io::{Read, Seek, SeekFrom};
use std::path::{Path, PathBuf};
use std::{fs, time::Instant};

pub struct Watch {
    pub display: String,
    launched: Instant,
    attempts: u32,
    misses: u32,
    old: Option<PathBuf>,
    file: Option<PathBuf>,
    offset: u64,
    playing: bool,
}

impl Watch {
    pub fn new(display: &str) -> Self {
        Self {
            display: display.to_string(),
            launched: Instant::now(),
            attempts: 0,
            misses: 0,
            old: None,
            file: None,
            offset: 0,
            playing: false,
        }
    }

    pub fn restart(&mut self, folder: &Path) {
        let attempts = self.attempts + 1;
        *self = Self { attempts, old: newest(folder), ..Self::new(&self.display) };
    }

    pub fn joined(&mut self) {
        self.launched = Instant::now();
    }

    pub fn lost(&mut self, folder: &Path, running: bool) -> bool {
        self.follow(folder);
        if running && self.playing {
            self.attempts = 0;
            self.misses = 0;
            return false;
        }
        self.misses += 1;
        overdue(self.misses, self.attempts, self.launched.elapsed().as_secs())
    }

    fn follow(&mut self, folder: &Path) {
        let found = newest(folder).filter(|path| self.old.as_ref() != Some(path));
        let Some(path) = found else { return };
        if self.file.as_ref() != Some(&path) {
            self.file = Some(path.clone());
            self.offset = 0;
            self.playing = false;
        }
        let mut data = Vec::new();
        let read = fs::File::open(path).and_then(|mut file| {
            file.seek(SeekFrom::Start(self.offset))?;
            file.read_to_end(&mut data)
        });
        let end = data.iter().rposition(|byte| *byte == b'\n').map_or(0, |index| index + 1);
        if read.is_ok() {
            self.offset += end as u64;
            self.playing = status::change(&String::from_utf8_lossy(&data[..end])).unwrap_or(self.playing);
        }
    }
}

fn overdue(misses: u32, attempts: u32, seconds: u64) -> bool {
    let wait = if attempts < 4 { 120 } else { 600 };
    misses >= 3 && seconds >= wait
}

pub fn folder(package: &str) -> PathBuf {
    format!("/data/data/{package}/files/appData/logs").into()
}

pub fn newest(folder: &Path) -> Option<PathBuf> {
    let files = fs::read_dir(folder).into_iter().flatten().flatten();
    let dated = files.filter_map(|entry| Some((entry.metadata().ok()?.modified().ok()?, entry.path())));
    dated.max().map(|(_, path)| path)
}

pub fn link(text: &str) -> Option<String> {
    let digits = |text: &str| !text.is_empty() && text.bytes().all(|byte| byte.is_ascii_digit());
    let start = |place: &str| format!("roblox://experiences/start?placeId={place}");
    let text = text.trim();
    if digits(text) {
        return Some(start(text));
    }
    let (kind, rest) = text.split_once("://")?;
    let (address, query) = rest.split_once('?').unwrap_or((rest, ""));
    let query = query.split('#').next()?;
    let (host, path) = address.split_once('/').unwrap_or((address, ""));
    let host = host.to_ascii_lowercase();
    let direct = kind.eq_ignore_ascii_case("roblox");
    let web = ["http", "https"].iter().any(|item| kind.eq_ignore_ascii_case(item));
    if !direct && !(web && (host == "roblox.com" || host.ends_with(".roblox.com"))) {
        return None;
    }
    let value = |key: &str| {
        let pairs = query.split('&').filter_map(|pair| pair.split_once('='));
        let safe = |text: &str| text.bytes().all(|byte| byte.is_ascii_alphanumeric() || b"-_.~%+".contains(&byte));
        let mut found = pairs.filter(|(name, text)| name.eq_ignore_ascii_case(key) && !text.is_empty() && safe(text));
        found.next().map(|(_, text)| text)
    };
    if ["share", "share-links", "share_links"].contains(&path.trim_end_matches('/')) {
        let kind = value("type").unwrap_or("Server");
        return Some(format!("roblox://navigation/share_links?code={}&type={kind}", value("code")?));
    }
    let parts: Vec<&str> = path.split('/').collect();
    let place = parts.windows(2).find(|pair| pair[0] == "games" && digits(pair[1])).map(|pair| pair[1]);
    let place = place.or(value("placeId")).filter(|place| digits(place))?;
    let code = value("privateServerLinkCode").or(value("linkCode"));
    Some(start(place) + &code.map(|code| format!("&linkCode={code}")).unwrap_or_default())
}

#[test]
fn links_become_join_addresses() {
    let place = "roblox://experiences/start?placeId=123";
    let private = "roblox://experiences/start?placeId=123&linkCode=a%2Bb";
    let share = "roblox://navigation/share_links?code=abc&type=Server";
    assert_eq!(link(" 123 ").as_deref(), Some(place));
    assert_eq!(link("https://www.roblox.com/games/123/Some-Name").as_deref(), Some(place));
    assert_eq!(link("https://www.roblox.com/vi/games/123?privateServerLinkCode=a%2Bb").as_deref(), Some(private));
    assert_eq!(link("https://www.roblox.com/share?code=abc&type=Server").as_deref(), Some(share));
    assert_eq!(link(private).as_deref(), Some(private));
    assert_eq!(link(share).as_deref(), Some(share));
    for bad in ["", "abc", "https://roblox.com.example.com/games/123", "https://www.roblox.com/share?code=", "https://www.roblox.com/games/a"] {
        assert_eq!(link(bad), None);
    }
}

#[test]
fn only_a_new_journal_counts_and_joins_slow_down() {
    let folder = std::env::temp_dir().join(format!("hakka_rejoin_{}", std::process::id()));
    fs::create_dir_all(&folder).unwrap();
    let game = "setStage: (stage:LuaApp)\n! Joining game 'a' place 1 at b\n";
    fs::write(folder.join("1.log"), game).unwrap();
    let mut watch = Watch::new("0");
    watch.restart(&folder);
    watch.lost(&folder, true);
    assert_eq!(watch.misses, 1);
    std::thread::sleep(std::time::Duration::from_millis(50));
    fs::write(folder.join("2.log"), game).unwrap();
    watch.lost(&folder, true);
    assert_eq!((watch.misses, watch.attempts), (0, 0));
    fs::write(folder.join("2.log"), format!("{game}[FLog::Network] Sending disconnect with reason: 277\n")).unwrap();
    watch.lost(&folder, true);
    assert_eq!(watch.misses, 1);
    fs::remove_dir_all(&folder).unwrap();
    assert!(!overdue(2, 0, 9999) && !overdue(3, 1, 119) && overdue(3, 1, 120));
    assert!(!overdue(9, 4, 599) && overdue(9, 4, 600));
}
