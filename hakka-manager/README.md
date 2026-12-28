# Hakka Manager

Roblox instance manager for rooted Android 8 and newer, written in Rust.

## What it does

- Finds Roblox by package prefix. You can change the prefix or add any package by name.
- Clones one installed Roblox app 1 to 20 times. Each clone has its own login and data.
- Runs every instance on its own hidden screen and shows them all in one live grid, in portrait or landscape. Tap a tile to use that instance full screen.
- Headless: writes `gamemanager.lua` to the auto execute folder of every executor it finds. The script draws the 3D view about once a second and leaves the game's FPS alone.
- Scripts: saves your own scripts to the same folders, for every account or for one username only.
- Rejoin: opens your game or private server in every instance, and joins again when an instance closes, disconnects or leaves the game.
- Scheduled restart: closes every instance, opens it and joins again every 1 to 24 hours. On or off.
- Rest time: keeps every instance closed for 0 to 720 minutes at each scheduled restart, then opens and joins again. On or off.
- Discord report: posts a screenshot of the device, CPU and RAM use, and the status of every instance to your webhook, every 1 to 60 minutes or on demand.

## Install

1. Install `hakka-manager.apk` from Releases.
2. Open it and allow root.

## Status in the report

| Status | How it is found |
| --- | --- |
| Offline | The app is not running |
| Online | The app is running and is not in a game |
| In game | Roblox's own log says it joined a game and has not left |
| Face Locked | The face check screen is open, or a web prompt asks for a selfie or to unlock the account |
| Captcha Locked | A captcha is open and no game join was refused |
| Captcha V1 | A captcha is open after a game join was refused |
| Captcha V2 | A web prompt asks to press and hold |

The last four come from the screens inside the Roblox app. They have not been checked on a locked account yet. Android 10 and older cannot read web prompts on hidden screens, so a refused join is reported there as `Captcha V1 or V2`.

## How rejoin works

- It watches only the instances you started in Hakka Manager. Stop ends the watch and the rest.
- Roblox's own log tells it whether an instance is in a game. Three failed checks in a row, 10 seconds apart, count as lost.
- An instance gets 2 minutes to join before it is restarted. After 4 tries without joining it waits 10 minutes between tries.
- It does nothing for the instance you have open full screen, except at a scheduled restart.

## Good to know

- This is a test build. Headless, rejoin and the In game status have not been checked inside a real game yet.
- Clones are signed with a key made on your phone, not with the original developer's key. An app that checks its own signature can refuse to run as a clone.
- Scripts and headless need an executor that runs files from a folder named `autoexec` or `autoexecute`, in any spelling. For Arceus X and Delta the folder is made if it is missing. Changes apply the next time an instance joins a game.
- Hakka Manager only changes `gamemanager.lua` and files named `hakka_manager_*.lua` in those folders.
- Reports, rejoin and scheduled restarts work only while Hakka Manager is running. The webhook link is stored in root-only storage on the phone.
- Android 9 and older keep only one instance active at a time. The others stay open but pause.
- Android 8 needs a phone that supports apps on secondary displays. Hakka Manager tells you if yours does not.
- Starting an instance gives it storage access, so its executor can find its folder.
- Opening an instance full screen changes the phone's rotation until you go back.

## Build on Windows

You need Rust, the Android NDK r28c, build tools 35 and platform 35.

```powershell
rustup target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android i686-linux-android
$env:ANDROID_NDK_HOME = "C:\path\to\android-ndk-r28c"
$env:ANDROID_BUILD_TOOLS = "C:\path\to\build-tools\35.0.0"
$env:ANDROID_JAR = "C:\path\to\platforms\android-35\android.jar"
.\build.ps1
```

The app is written to `dist\hakka-manager.apk`. The signing key is made in `key` on the first build. Keep it private, and keep a copy: updates must use the same key.

Run the tests with `cargo test`.
