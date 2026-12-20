// AppKit owns the event loop. Use core for the shipping binary to keep
// the Rust standard runtime and allocator out of the app.
#![cfg_attr(not(test), no_main)]
#![cfg_attr(not(any(test, debug_assertions)), no_std)]
mod player;
mod source;

use core::ffi::{CStr, c_char};
use player::{Command, Rect};
use source::Source;

// Native calls run synchronously on AppKit's main thread. App.m copies
// UTF-8 strings to NSString before returning, including on async loads.
unsafe extern "C" {
    #[cfg(not(test))]
    fn mac_run(arg: *const c_char);
    fn mac_open(value: *const u8, length: usize, kind: i32, start: u32) -> bool;
    fn mac_link_error(reason: *const u8, length: usize);
    fn mac_toggle();
    fn mac_mute();
    fn mac_volume() -> f32;
    fn mac_set_volume(volume: f32);
    fn mac_time() -> f64;
    fn mac_duration() -> f64;
    fn mac_seek(position: f64);
    fn mac_float();
    fn mac_fullscreen();
    fn mac_leave();
}

#[unsafe(no_mangle)]
extern "C" fn open_source(input: *const c_char, local: bool) -> bool {
    if input.is_null() {
        return false;
    }
    let Ok(raw) = unsafe { CStr::from_ptr(input) }.to_str() else {
        return false;
    };
    let source = if local {
        Ok(Source::File(raw))
    } else {
        source::link(raw)
    };
    let (value, kind, start) = match source {
        Ok(Source::File(path)) => (path, 0, 0),
        Ok(Source::Stream(url)) => (url, 1, 0),
        Ok(Source::Youtube { id, start }) => (id, 2, start),
        Err(reason) => {
            unsafe { mac_link_error(reason.as_ptr(), reason.len()) };
            return false;
        }
    };
    unsafe { mac_open(value.as_ptr(), value.len(), kind, start) }
}

#[unsafe(no_mangle)]
extern "C" fn key_command(key: u16, shift: bool, native: bool) -> bool {
    let Some(command) = player::shortcut(key, shift) else {
        return false;
    };
    unsafe {
        match command {
            Command::Float => mac_float(),
            Command::Leave => mac_leave(),
            Command::Fullscreen => mac_fullscreen(),
            _ if !native => return false, // Leave YouTube's own shortcuts intact.
            Command::Mute => mac_mute(),
            Command::Toggle => mac_toggle(),
            Command::Seek(delta) => {
                if let Some(position) = player::seek(mac_time(), mac_duration(), delta) {
                    mac_seek(position)
                }
            }
            Command::Volume(delta) => mac_set_volume((mac_volume() + delta as f32).clamp(0., 1.)),
        }
    }
    true
}

#[unsafe(no_mangle)]
extern "C" fn floating_frame(
    display: Rect,
    previous: Rect,
    step: i32,
    youtube: bool,
    aspect: f64,
) -> Rect {
    display.floating(previous, step, youtube, aspect)
}

#[cfg(not(any(test, debug_assertions)))]
#[panic_handler]
fn panic(_: &core::panic::PanicInfo<'_>) -> ! {
    unsafe extern "C" {
        fn abort() -> !;
    }
    unsafe { abort() }
}

#[cfg(not(test))]
#[unsafe(no_mangle)]
extern "C" fn main(argc: i32, argv: *const *const c_char) -> i32 {
    let arg = if argc > 1 {
        unsafe { *argv.add(1) }
    } else {
        core::ptr::null()
    };
    unsafe { mac_run(arg) }
    0
}
