pub fn valid(address: &str) -> bool {
    let hosts = ["discord.com", "discordapp.com", "ptb.discord.com", "canary.discord.com"];
    hosts.iter().any(|host| {
        let rest = address.strip_prefix(&format!("https://{host}/api/webhooks/"));
        rest.and_then(|rest| rest.split_once('/')).is_some_and(|(id, key)| {
            let key_valid = key.chars().all(|item| item.is_ascii_alphanumeric() || "_-.".contains(item));
            !id.is_empty() && id.chars().all(|item| item.is_ascii_digit()) && !key.is_empty() && key_valid
        })
    })
}

fn latest(journal: &str, marks: &[&str]) -> Option<usize> {
    marks.iter().filter_map(|mark| journal.rfind(mark)).max()
}

pub fn change(journal: &str) -> Option<bool> {
    let entered = latest(journal, &["setStage: (stage:UGCGame)", "! Joining game '"]);
    let left = latest(journal, &[
        "setStage: (stage:LuaApp)",
        "returnToLuaApp: (stage:",
        "Time to disconnect replication data",
        "Sending disconnect with reason",
        "[FLog::Network] Connection lost",
    ]);
    entered.or(left).map(|_| entered > left)
}

pub fn playing(journal: &str) -> bool {
    change(journal).unwrap_or(false)
}

fn refused(journal: &str) -> bool {
    let start = latest(journal, &["returnToLuaApp: (stage:"]).unwrap_or(0);
    let mut lines = journal[start..].lines();
    lines.any(|line| line.contains("status:403") && line.contains("https://gamejoin."))
}

pub fn words(windows: &str, package: &str) -> String {
    let owner = format!(" package=\"{package}\"");
    let nodes = windows.split("<node").filter(|node| node.contains(&owner));
    let mut found = String::new();
    for node in nodes {
        for name in [" text=\"", " content-desc=\""] {
            let value = node.split_once(name).and_then(|(_, rest)| rest.split('"').next());
            found.push_str(&value.unwrap_or_default().to_lowercase());
            found.push(' ');
        }
    }
    found
}

pub fn status(journal: &str, screen: &str, words: &str, level: u32) -> &'static str {
    let shows = |list: &[&str]| list.iter().any(|item| words.contains(item));
    let refused = refused(journal);
    if playing(journal) {
        "In game"
    } else if screen.contains("com.withpersona.") || shows(&["selfie", "unlock your account"]) {
        "Face Locked"
    } else if words.contains("press") && words.contains("hold") {
        "Captcha V2"
    } else if screen.contains(".ActivityFunCaptcha") || shows(&["captcha", "real person", "puzzle", "human"]) {
        if refused { "Captcha V1" } else { "Captcha Locked" }
    } else if refused && level < 30 {
        "Captcha V1 or V2"
    } else {
        "Online"
    }
}

#[test]
fn status_follows_the_journal_and_the_screen() {
    let home = "x setStage: (stage:LuaApp)\n";
    let game = format!("{home}x ! Joining game 'a' place 1 at b\nx setStage: (stage:UGCGame)\n");
    let left = format!("{game}x returnToLuaApp: (stage:UGCGame).\n{home}");
    let barred = format!("{home}HttpResponse status:403 url:{{ \"https://gamejoin.roblox.com/v1/join-game\" }}\n");
    assert_eq!(status(&game, "", "", 34), "In game");
    assert_eq!(status(&left, "", "", 34), "Online");
    assert_eq!(status(home, "a/com.withpersona.sdk2.inquiry.internal.InquiryActivity", "", 28), "Face Locked");
    assert_eq!(status(home, "a/com.roblox.client.captcha.ActivityFunCaptcha", "", 28), "Captcha Locked");
    assert_eq!(status(&barred, "a/com.roblox.client.captcha.ActivityFunCaptcha", "", 28), "Captcha V1");
    assert_eq!(status(&barred, "", "", 28), "Captcha V1 or V2");
    let windows = "<node text=\"Press &amp; Hold\" package=\"a.b\" /><node text=\"captcha\" package=\"a.b1\" />";
    assert_eq!(status(&barred, "", &words(windows, "a.b"), 34), "Captcha V2");
    assert_eq!(status(&barred, "", &words(windows, "a.b1"), 34), "Captcha V1");
}

#[test]
fn only_discord_webhooks_are_valid() {
    assert!(valid("https://discord.com/api/webhooks/123/abc_D-e"));
    assert!(!valid("https://discord.com.example.com/api/webhooks/123/abc"));
    assert!(!valid("https://discord.com/api/webhooks/123/abc?wait=true"));
    assert!(!valid("https://discord.com/api/webhooks/123/"));
}
