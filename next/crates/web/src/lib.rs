//! `fittin-web`: the core inside a browser worker (`js/worker.js`).
//!
//! The database lives in the browser's private file system, which only a dedicated worker
//! may open, and only one tab at a time (`next/spikes/web-store/README.md`).
#![cfg(target_family = "wasm")]

use std::cell::RefCell;

use fittin_api::{Core, Failure, Response, wire};
use sqlite_wasm_rs::WasmOsCallback;
use sqlite_wasm_vfs::sahpool::{OpfsSAHPoolCfg, install};
use wasm_bindgen::prelude::*;

thread_local! {
    static CORE: RefCell<Option<Core>> = const { RefCell::new(None) };
}

fn now() -> f64 {
    js_sys::Date::now()
}

/// Opens the database. Fails when the browser has no private file system for workers, or
/// another tab of the app holds the files.
#[wasm_bindgen]
pub async fn start() -> Result<(), JsError> {
    console_error_panic_hook::set_once();
    install::<WasmOsCallback>(&OpfsSAHPoolCfg::default(), true)
        .await
        .map_err(|error| JsError::new(&format!("storage: {error}")))?;
    let core =
        Core::open("fittin.db", now).map_err(|failure| JsError::new(&format!("{failure:?}")))?;
    CORE.with_borrow_mut(|slot| *slot = Some(core));
    Ok(())
}

/// A core in memory for `?demo=1`: it never touches the database of the site, and it is
/// gone when the page is.
#[cfg(feature = "demo")]
#[wasm_bindgen(js_name = startDemo)]
pub fn start_demo() -> Result<(), JsError> {
    console_error_panic_hook::set_once();
    let core = Core::in_memory(now).map_err(|failure| JsError::new(&format!("{failure:?}")))?;
    CORE.with_borrow_mut(|slot| *slot = Some(core));
    Ok(())
}

/// One encoded request in, one encoded response out.
#[wasm_bindgen]
pub fn handle(request: &[u8]) -> Vec<u8> {
    CORE.with_borrow_mut(|core| match core {
        Some(core) => core.handle(request),
        None => wire::encode(&Response::Failed(Failure::Bug {
            detail: "handle was called before start finished".to_string(),
        })),
    })
}
