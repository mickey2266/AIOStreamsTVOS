//! AIOStreams' engine host for the Apple TV app: torrents and usenet releases the page opens,
//! served on loopback to the player, with what happens to them sent back as JSON messages.
//! The same calls the Android app makes through JNI (AIOStreams'
//! packages/android/natives/rust/src/engine_host.rs), as C functions for Swift
//! (include/aio_engine.h, Packages/AIOEngine).
//!
//! Strings passed in are NUL-terminated UTF-8, only read during the call. Strings handed out
//! as `*mut c_char` belong to the caller, who frees them with `aio_engine_free`.

use std::ffi::{CStr, CString, c_char, c_void};
use std::ptr;
use std::sync::OnceLock;
use std::time::Duration;

use host::{Held, Host, Profile};

static HOST: OnceLock<Host> = OnceLock::new();

/// Gets a NUL-terminated string, valid only during the call, on one of the engine's threads.
pub type Callback = extern "C" fn(context: *mut c_void, text: *const c_char);

#[derive(Clone, Copy)]
struct Sink {
    call: Callback,
    context: *mut c_void,
}

// The app keeps `context` alive for the process and takes calls on any thread.
unsafe impl Send for Sink {}
unsafe impl Sync for Sink {}

impl Sink {
    fn say(&self, text: &str) {
        // A NUL can't cross into C; JSON has none unescaped, so only a log line loses one.
        let text = CString::new(text.replace('\0', "")).unwrap_or_default();
        (self.call)(self.context, text.as_ptr());
    }
}

/// # Safety
/// `text` is null or a NUL-terminated string.
unsafe fn read(text: *const c_char) -> Option<String> {
    if text.is_null() {
        return None;
    }
    unsafe { CStr::from_ptr(text) }
        .to_str()
        .ok()
        .map(str::to_owned)
}

fn handed_out(text: String) -> *mut c_char {
    CString::new(text.replace('\0', ""))
        .map(CString::into_raw)
        .unwrap_or(ptr::null_mut())
}

/// The engine's release, such as "1.2.2"; static, not to be freed.
#[unsafe(no_mangle)]
pub extern "C" fn aio_engine_version() -> *const c_char {
    static VERSION: OnceLock<CString> = OnceLock::new();
    VERSION
        .get_or_init(|| CString::new(host::VERSION).unwrap_or_default())
        .as_ptr()
}

/// Sends the engine's log lines at Info and above to `on_line`, as "LEVEL target: message".
/// Once per process; false when a logger was already set.
#[unsafe(no_mangle)]
pub extern "C" fn aio_engine_set_logger(on_line: Callback, context: *mut c_void) -> bool {
    struct Logger(Sink);
    impl log::Log for Logger {
        fn enabled(&self, metadata: &log::Metadata) -> bool {
            metadata.level() <= log::Level::Info
        }
        fn log(&self, record: &log::Record) {
            if self.enabled(record.metadata()) {
                self.0
                    .say(&format!("{} {}: {}", record.level(), record.target(), record.args()));
            }
        }
        fn flush(&self) {}
    }
    let sink = Sink {
        call: on_line,
        context,
    };
    let set = log::set_boxed_logger(Box::new(Logger(sink))).is_ok();
    if set {
        log::set_max_level(log::LevelFilter::Info);
    }
    set
}

/// Starts the host, which keeps the engine's state and disk cache in `dir` and calls
/// `on_message` with each message for the page, as JSON. `profile` sizes its memory, peers and
/// upload: "tv" (the default), "lite", "phone" or "desktop". Once per process; later calls do
/// nothing. Null once started, else why not, for `aio_engine_free`.
///
/// # Safety
/// `dir` and `profile` are null or NUL-terminated strings.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn aio_engine_start(
    dir: *const c_char,
    profile: *const c_char,
    on_message: Callback,
    context: *mut c_void,
) -> *mut c_char {
    if HOST.get().is_some() {
        return ptr::null_mut();
    }
    let Some(dir) = (unsafe { read(dir) }) else {
        return handed_out("the engine host needs a directory".into());
    };
    let profile = match unsafe { read(profile) }.as_deref() {
        Some("lite") => Profile::Lite,
        Some("phone") => Profile::Phone,
        Some("desktop") => Profile::Desktop,
        _ => Profile::Tv,
    };
    let sink = Sink {
        call: on_message,
        context,
    };
    match Host::start(dir.into(), profile, move |message| sink.say(&message.to_json())) {
        Ok(host) => {
            let _ = HOST.set(host);
            ptr::null_mut()
        }
        Err(e) => handed_out(format!("the engine host didn't start: {e}")),
    }
}

/// A page message as JSON (`stream-open`, `engine-settings` and the rest); false when the host
/// isn't running or it is none of the host's.
///
/// # Safety
/// `json` is null or a NUL-terminated string.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn aio_engine_send(json: *const c_char) -> bool {
    match (HOST.get(), unsafe { read(json) }) {
        (Some(host), Some(json)) => host.send_json(&json),
        _ => false,
    }
}

/// A loopback address a torrent's or usenet release's file can be read from, held open until
/// `aio_engine_release(key)` whatever the page sends; a torrent's only as verified. `held` is
/// JSON with `torrent` or `usenet`, and `choose`. Blocks up to `timeout_ms`, so never on the main
/// thread. Null on failure, with why in `*error` where `error` isn't null; both for
/// `aio_engine_free`.
///
/// # Safety
/// `key` and `held` are null or NUL-terminated strings; `error` is null or writable.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn aio_engine_hold(
    key: *const c_char,
    held: *const c_char,
    timeout_ms: u64,
    error: *mut *mut c_char,
) -> *mut c_char {
    let result = (|| -> Result<String, String> {
        let host = HOST.get().ok_or("the engine host isn't running")?;
        let key = unsafe { read(key) }.ok_or("no key")?;
        let held = unsafe { read(held) }.ok_or("nothing to hold")?;
        let held: Held = serde_json::from_str(&held).map_err(|e| e.to_string())?;
        host.hold(&key, held, Duration::from_millis(timeout_ms))
    })();
    match result {
        Ok(url) => handed_out(url),
        Err(reason) => {
            if !error.is_null() {
                unsafe { *error = handed_out(reason) };
            }
            ptr::null_mut()
        }
    }
}

/// Ends a hold.
///
/// # Safety
/// `key` is null or a NUL-terminated string.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn aio_engine_release(key: *const c_char) {
    if let (Some(host), Some(key)) = (HOST.get(), unsafe { read(key) }) {
        host.release(&key);
    }
}

/// Frees a string this library handed out; null is fine.
///
/// # Safety
/// `text` is null or came from this library, and is freed once.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn aio_engine_free(text: *mut c_char) {
    if !text.is_null() {
        drop(unsafe { CString::from_raw(text) });
    }
}
