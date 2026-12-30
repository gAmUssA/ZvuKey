//! ZvuKey additions to the TinyASR C API. The app supplies digest-verified files.
use crate::kernels::{self, Path as Kernel};
use crate::{Models, Vad, model::Model};
use std::ffi::{c_char, c_int};
use std::path::Path;
use zvukey_panels::Panels;

#[unsafe(no_mangle)]
pub extern "C" fn zk_tiny_layout() -> u32 {
    match kernels::path() {
        Kernel::Dot => 2,
        Kernel::Neon | Kernel::Mmla => 1,
        _ => 3,
    }
}

/// # Safety
/// The caller passes a NUL-terminated UTF-8 path to the verified recognizer in a new directory.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn zk_tiny_prepare(asr: *const c_char) -> c_int {
    // SAFETY: C strings are borrowed only during this call.
    let path = Path::new(unsafe { super::text(asr) });
    let output = path.with_extension("zkpanels");
    let result = Panels::create(&output, zk_tiny_layout())
        .and_then(|panels| Model::from_panels(path, panels));
    result.is_ok().into()
}

/// # Safety
/// Supply NUL-terminated UTF-8 paths. Published inodes must stay immutable until tinyasr_free.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn zk_tiny_load(asr: *const c_char, vad: *const c_char) -> *mut Models {
    // SAFETY: C strings are borrowed only during this call.
    let (path, vad) = unsafe { (Path::new(super::text(asr)), Path::new(super::text(vad))) };
    let load = || -> Result<Models, &'static str> {
        // SAFETY: ZvuKey publishes immutable directories and never writes into installed files.
        let panels = unsafe { Panels::open(&path.with_extension("zkpanels"), zk_tiny_layout())? };
        let asr = Model::from_panels(path, panels)?;
        let bytes = std::fs::read(vad).map_err(|_| "VAD unavailable")?;
        Ok(Models {
            asr,
            vad: Vad::from_onnx(&bytes)?,
            para: None,
            exec: None,
        })
    };
    match load() {
        Ok(model) => Box::into_raw(Box::new(model)),
        Err(_) => std::ptr::null_mut(),
    }
}
