//! Immutable, file-backed integer weights for the pinned TinyASR runtime.
use std::ffi::c_void;
use std::fs::File;
use std::io::Write;
use std::ops::Deref;
use std::os::fd::AsRawFd;
use std::path::Path;
use std::ptr::NonNull;
use std::sync::Arc;

type Result<T> = std::result::Result<T, &'static str>;
const MAX_BYTES: usize = 40 * 1024 * 1024;
const MAGIC: &[u8; 12] = b"ZK-TINY-0001";

unsafe extern "C" {
    fn mmap(p: *mut c_void, n: usize, prot: i32, flags: i32, fd: i32, offset: i64) -> *mut c_void;
    fn munmap(p: *mut c_void, n: usize) -> i32;
}

struct Mapping {
    base: NonNull<u8>,
    len: usize,
}

// SAFETY: workers share only immutable slices. The last Arc releases the mapping.
unsafe impl Sync for Mapping {}
// SAFETY: the mapping is read-only and has no thread affinity.
unsafe impl Send for Mapping {}

impl Mapping {
    fn bytes(&self) -> &[u8] {
        // SAFETY: open() mapped exactly len bytes and the file remains immutable.
        unsafe { std::slice::from_raw_parts(self.base.as_ptr(), self.len) }
    }
}

impl Drop for Mapping {
    fn drop(&mut self) {
        // SAFETY: this is the original, still live mapping and its last owner.
        let result = unsafe { munmap(self.base.as_ptr().cast(), self.len) };
        debug_assert_eq!(result, 0);
    }
}

mod sealed {
    pub trait Sample: Copy {}
    impl Sample for u8 {}
    impl Sample for f32 {}
}

enum Backing<T> {
    Owned(Vec<T>),
    Mapped(Arc<Mapping>, usize, usize),
}

/// A typed panel. Only packed model weights become mapped. Scratch buffers stay owned.
pub struct Panel<T>(Backing<T>);

impl<T> From<Vec<T>> for Panel<T> {
    fn from(value: Vec<T>) -> Self {
        Self(Backing::Owned(value))
    }
}

impl<T> Panel<T> {
    /// The attention pool recycles only its own allocation.
    pub fn into_owned(self) -> Option<Vec<T>> {
        match self.0 {
            Backing::Owned(value) => Some(value),
            Backing::Mapped(..) => None,
        }
    }
}

impl<T: sealed::Sample> Deref for Panel<T> {
    type Target = [T];

    fn deref(&self) -> &Self::Target {
        match &self.0 {
            Backing::Owned(value) => value,
            Backing::Mapped(map, start, count) => {
                let raw = &map.bytes()[*start..*start + count * size_of::<T>()];
                // SAFETY: store() checked length and alignment against a u8 or f32 slice.
                unsafe { std::slice::from_raw_parts(raw.as_ptr().cast(), *count) }
            }
        }
    }
}

#[derive(Default)]
enum Mode {
    #[default]
    Heap,
    Write(File),
    Read(Arc<Mapping>),
}

/// One sequential pass through the tensors, owned by the parser for that model.
#[derive(Default)]
pub struct Panels {
    mode: Mode,
    offset: usize,
}

impl Panels {
    /// The containing app writes only to a fresh file in an unpublished directory.
    pub fn create(file: &Path, layout: u32) -> Result<Self> {
        let mut output = File::create_new(file).map_err(|_| "cannot create panels")?;
        output
            .write_all(MAGIC)
            .and_then(|()| output.write_all(&layout.to_le_bytes()))
            .map_err(|_| "cannot write panel header")?;
        Ok(Self {
            mode: Mode::Write(output),
            offset: 16,
        })
    }

    /// # Safety
    /// Never change the mapped inode while any panel lives. Replacing or unlinking it is safe.
    pub unsafe fn open(file: &Path, layout: u32) -> Result<Self> {
        let input = File::open(file).map_err(|_| "missing panels")?;
        let info = input.metadata().map_err(|_| "cannot inspect panels")?;
        let len = usize::try_from(info.len()).map_err(|_| "unsupported panel length")?;
        if !info.is_file() || !(17..=MAX_BYTES).contains(&len) {
            return Err("invalid panel file");
        }
        // SAFETY: the file covers len bytes and is immutable. Darwin PROT_READ and MAP_PRIVATE.
        let p = unsafe { mmap(std::ptr::null_mut(), len, 1, 2, input.as_raw_fd(), 0) };
        if p as isize == -1 {
            return Err("cannot map panels");
        }
        let map = Arc::new(Mapping {
            base: NonNull::new(p.cast()).ok_or("null mapping")?,
            len,
        });
        if &map.bytes()[..12] != MAGIC || map.bytes()[12..16] != layout.to_le_bytes() {
            return Err("incompatible panels");
        }
        Ok(Self {
            mode: Mode::Read(map),
            offset: 16,
        })
    }

    /// Derive the bounds from the verified model, never from lengths in the cache.
    pub fn store<T: sealed::Sample>(&mut self, panel: Panel<T>) -> Result<Panel<T>> {
        if matches!(self.mode, Mode::Heap) {
            return Ok(panel);
        }
        let n = size_of_val(&*panel);
        if n == 0 || !n.is_multiple_of(4) || n > (MAX_BYTES - self.offset).saturating_sub(8) {
            return Err("invalid panel size");
        }
        // SAFETY: sealed::Sample admits only initialized u8 and f32, both without padding.
        let data = unsafe { std::slice::from_raw_parts(panel.as_ptr().cast::<u8>(), n) };
        let size = (n as u64).to_le_bytes();
        let start = self.offset + size.len();
        let end = start + n;
        let result = match &mut self.mode {
            Mode::Write(file) => {
                file.write_all(&size)
                    .and_then(|()| file.write_all(data))
                    .map_err(|_| "cannot write panel")?;
                panel
            }
            Mode::Read(map) => {
                let bytes = map.bytes();
                if !start.is_multiple_of(align_of::<T>())
                    || bytes.get(self.offset..start) != Some(size.as_slice())
                    || bytes.get(start..end) != Some(data)
                {
                    return Err("panel mismatch");
                }
                Panel(Backing::Mapped(Arc::clone(map), start, panel.len()))
            }
            Mode::Heap => return Ok(panel),
        };
        self.offset = end;
        Ok(result)
    }

    /// Reject empty or incomplete passes and trailing data before returning the model.
    pub fn finish(self) -> Result<()> {
        match self.mode {
            Mode::Heap => Ok(()),
            _ if self.offset <= 16 => Err("empty panels"),
            Mode::Write(file) => file.sync_all().map_err(|_| "cannot flush panels"),
            Mode::Read(map) if self.offset != map.len => Err("trailing panels"),
            Mode::Read(_) => Ok(()),
        }
    }
}
