use std::fs;
use std::path::PathBuf;
use std::sync::atomic::{AtomicUsize, Ordering};
use zvukey_panels::Panels;

struct Fixture(PathBuf);

impl Fixture {
    fn new() -> Self {
        static NEXT: AtomicUsize = AtomicUsize::new(0);
        let root = std::env::temp_dir().join(format!(
            "zk-panel-{}-{}",
            std::process::id(),
            NEXT.fetch_add(1, Ordering::Relaxed)
        ));
        fs::create_dir(&root).unwrap();
        Self(root)
    }
    fn file(&self) -> PathBuf {
        self.0.join("test.zkpanels")
    }
    fn write(&self) {
        let mut writer = Panels::create(&self.file(), 1).unwrap();
        assert_eq!(&*writer.store(vec![1_u8; 4].into()).unwrap(), &[1; 4]);
        assert!(
            writer
                .store(vec![-1.0_f32, 2.0].into())
                .unwrap()
                .into_owned()
                .is_some()
        );
        writer.finish().unwrap();
    }
    fn open(&self, layout: u32) -> Result<Panels, &'static str> {
        // SAFETY: each test owns its directory. Replacement and removal only unlink files.
        unsafe { Panels::open(&self.file(), layout) }
    }
    fn read(&self) -> Result<(), &'static str> {
        let mut input = self.open(1)?;
        input.store(vec![1_u8; 4].into())?;
        input.store(vec![-1.0_f32, 2.0].into())?;
        input.finish()
    }
}

impl Drop for Fixture {
    fn drop(&mut self) {
        fs::remove_dir_all(&self.0).unwrap();
    }
}

#[test]
fn mapped_panels_survive_replacement_and_removal() {
    let fixture = Fixture::new();
    fixture.write();
    assert!(Panels::create(&fixture.file(), 1).is_err());
    let mut input = fixture.open(1).unwrap();
    let weights = input.store(vec![1_u8; 4].into()).unwrap();
    let scales = input.store(vec![-1.0_f32, 2.0].into()).unwrap();
    input.finish().unwrap();
    fs::remove_file(fixture.file()).unwrap();
    fixture.write();
    fixture.read().unwrap();
    std::thread::spawn(move || {
        assert_eq!(&*weights, &[1; 4]);
        assert_eq!(&*scales, &[-1.0, 2.0]);
        assert!(scales.into_owned().is_none());
    })
    .join()
    .unwrap();
}

#[test]
fn rejects_every_truncation_mutation_and_extra_byte() {
    let fixture = Fixture::new();
    assert!(fixture.open(1).is_err());
    fixture.write();
    assert!(fixture.open(2).is_err());
    let mut bytes = fs::read(fixture.file()).unwrap();
    for i in 0..bytes.len() {
        fs::write(fixture.file(), &bytes[..i]).unwrap();
        assert!(fixture.read().is_err());
        bytes[i] ^= 1;
        fs::write(fixture.file(), &bytes).unwrap();
        assert!(fixture.read().is_err());
        bytes[i] ^= 1;
    }
    bytes.push(1);
    fs::write(fixture.file(), &bytes).unwrap();
    assert!(fixture.read().is_err());
}

#[test]
fn rejects_invalid_and_incomplete_packs() {
    let fixture = Fixture::new();
    let mut writer = Panels::create(&fixture.file(), 4).unwrap();
    assert!(writer.store(Vec::<f32>::new().into()).is_err());
    assert!(writer.store(vec![0_u8; 3].into()).is_err());
    assert!(writer.finish().is_err());
    fs::remove_file(fixture.file()).unwrap();
    fixture.write();
    assert!(fixture.open(1).unwrap().finish().is_err());
    let mut reader = fixture.open(1).unwrap();
    assert!(reader.store(vec![2_u8; 4].into()).is_err());
    drop(reader);
    fs::File::options()
        .write(true)
        .open(fixture.file())
        .unwrap()
        .set_len(40 * 1024 * 1024 + 1)
        .unwrap();
    assert!(fixture.open(1).is_err());
}

#[test]
fn heap_storage_preserves_reusable_scratch() {
    let mut scratch = Panels::default();
    let panel = scratch.store(vec![3.0_f32].into()).unwrap();
    scratch.finish().unwrap();
    assert_eq!(panel.into_owned(), Some(vec![3.0]));
}
