#[derive(Debug, PartialEq)]
pub struct Place<'a> {
    pub stack: &'a str,
    pub display: &'a str,
    pub top: &'a str,
}

pub fn locate<'a>(list: &'a str, package: &str) -> Option<Place<'a>> {
    let mut stack = "";
    let mut display = "";
    for line in list.lines() {
        if let Some((_, rest)) = line.split_once("displayId=") {
            display = rest.split_whitespace().next()?;
            stack = line.split_once(" id=")?.1.split_whitespace().next()?;
        } else if line.contains("taskId=") && line.contains(&format!(" {package}/")) {
            let top = line.split_once("topActivity=ComponentInfo{").map_or("", |(_, rest)| rest);
            return Some(Place { stack, display, top: top.split('}').next()? });
        }
    }
    None
}

#[test]
fn locate_matches_the_exact_package() {
    let list = "Stack id=4 bounds=[0,0][9,9] displayId=0 userId=0\n  taskId=12: com.roblox.client1/com.roblox.Main topActivity=ComponentInfo{com.roblox.client1/com.roblox.Game}\n\nRootTask id=8 bounds=[0,0][9,9] displayId=3 userId=0\n  taskId=7: com.roblox.client/com.roblox.Main";
    assert_eq!(locate(list, "com.roblox.client"), Some(Place { stack: "8", display: "3", top: "" }));
    let top = "com.roblox.client1/com.roblox.Game";
    assert_eq!(locate(list, "com.roblox.client1"), Some(Place { stack: "4", display: "0", top }));
    assert_eq!(locate(list, "com.roblox"), None);
}
