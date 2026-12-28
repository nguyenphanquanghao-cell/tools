pub mod apk;
pub mod stacks;
pub mod status;
pub mod rejoin;

#[cfg(target_os = "android")]
mod device;
#[cfg(target_os = "android")]
mod executor;
#[cfg(target_os = "android")]
mod report;
#[cfg(target_os = "android")]
mod root;
#[cfg(target_os = "android")]
mod screen;
#[cfg(target_os = "android")]
mod shell;
