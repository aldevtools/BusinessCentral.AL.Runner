//! The install baseline as an entry of the compile cache (ADR-022). Running the install code of the dependency
//! apps and `Company-Initialize` takes longer than reading what they leave, and it is the same for the same program
//! and the same world around it. The entry lives in the compile cache's folder (`<cache>/compile/`, file extension
//! `albr`), is tied to the same build of the runtime, is pruned with the other entries, and goes with
//! `al-runner cache clear` and is replaced by `--rebuild-compile-cache`. There is no second cache.
//!
//! The file is the [`BaselineRun`]: the data the install code left, the notes about roots that did not run to their
//! end, the instant the run began, and the recorded runs of the login code over the baseline
//! (`install::login_work_date`, added by the first run that records one, [`keep_login`]), and whether the install code read
//! a resource file (`BaselineRun::read_resources`). The file is written to a name
//! of its own and renamed, so a reader never sees half a file; a file that cannot be read is removed and the install code runs.

use crate::baseline::BaselineRun;
use al_builtins::value_codec::{Reader, put_i64, put_str, put_u8, put_u32, put_u64};
use sha2::{Digest, Sha256};
use std::path::{Path, PathBuf};

/// The first bytes of a file: what it is and which layout it has. Layout 8: a Text or Code with half of a surrogate
/// pair has a form of its own (al-builtins `value_codec`, issue 9202). Layout 9: a login record's assumption marks
/// take one word per 64 registry entries (`HitBits`), so a file from a binary with another registry size is not read.
const MAGIC: &[u8; 8] = b"ALBRUN\0\x0a";

/// The extension of the entry files (the layers have `alcc`, the source index `alci`).
pub const EXTENSION: &str = "albr";

/// What the key is made of, one part after the other; a part that is not given changes the key as well as one that
/// differs. Beside the key it makes the *frame*: the same parts without the source of the workspace apps
/// ([`KeyBuilder::source`]). A warm server keeps a baseline in memory across an edit of the workspace source that the
/// install code cannot reach, as long as the frame stays the same ([`carry`]).
pub struct KeyBuilder(Sha256, Sha256);

impl KeyBuilder {
    pub fn new() -> KeyBuilder {
        let mut h = Sha256::new();
        h.update(MAGIC);
        KeyBuilder(h.clone(), h)
    }
    pub fn text(&mut self, name: &str, value: &str) -> &mut Self {
        self.bytes(name, value.as_bytes())
    }
    pub fn bytes(&mut self, name: &str, value: &[u8]) -> &mut Self {
        part(&mut self.0, name, value);
        part(&mut self.1, name, value);
        self
    }
    /// A part of the key that the frame leaves out: the source of a workspace app.
    pub fn source(&mut self, name: &str, value: &[u8]) -> &mut Self {
        part(&mut self.0, name, value);
        self
    }
    pub fn finish(&self) -> String {
        hex(&self.0)
    }
    /// The frame: every part but the sources.
    pub fn finish_frame(&self) -> String {
        hex(&self.1)
    }
}

fn part(h: &mut Sha256, name: &str, value: &[u8]) {
    h.update((name.len() as u64).to_le_bytes());
    h.update(name.as_bytes());
    h.update((value.len() as u64).to_le_bytes());
    h.update(value);
}

fn hex(h: &Sha256) -> String {
    h.clone().finalize().iter().map(|b| format!("{b:02x}")).collect()
}

impl Default for KeyBuilder {
    fn default() -> Self {
        Self::new()
    }
}

/// The bytes of a run, or `None` when it cannot be kept: its baseline has no bytes (a row holds a value that is not
/// plain). `started_at` is the instant the run began (Unix milliseconds): the rows of the baseline
/// carry it, so a run takes the file only when its own clock starts there (`RunClock`).
pub fn encode(run: &BaselineRun, started_at: i64) -> Option<Vec<u8>> {
    let mut out = MAGIC.to_vec();
    put_i64(&mut out, started_at);
    put_u32(&mut out, run.unseeded.len() as u32);
    for (t, cause) in &run.unseeded {
        put_u32(&mut out, *t);
        put_str(&mut out, cause);
    }
    put_u32(&mut out, run.filled as u32);
    put_u32(&mut out, run.ran as u32);
    put_u32(&mut out, run.total as u32);
    put_u32(&mut out, run.notes.len() as u32);
    for n in &run.notes {
        put_str(&mut out, n);
    }
    put_u32(&mut out, run.restored.len() as u32);
    for c in &run.restored {
        put_str(&mut out, &c.table);
        put_u8(&mut out, op_code(c.op));
        put_u8(&mut out, c.same as u8);
        put_u32(&mut out, c.fields.len() as u32);
        for f in &c.fields {
            put_str(&mut out, f);
        }
    }
    put_u32(&mut out, run.login.len() as u32);
    for l in &run.login {
        put_str(&mut out, &l.company);
        put_i64(&mut out, i64::from(l.work_date));
        put_i64(&mut out, i64::from(l.day));
        put_u32(&mut out, l.globals.len() as u32);
        for &(g, d, f) in &l.globals {
            put_u32(&mut out, g as u32);
            put_i64(&mut out, i64::from(d));
            put_u8(&mut out, f as u8);
        }
        for w in l.hits.0 {
            put_u64(&mut out, w);
        }
    }
    match &run.company_triggers_marks {
        None => put_u8(&mut out, 0),
        Some(marks) => {
            put_u8(&mut out, 1);
            put_u32(&mut out, marks.len() as u32);
            marks.iter().for_each(|&t| put_u32(&mut out, t));
        }
    }
    put_u8(&mut out, u8::from(run.read_resources));
    put_u8(&mut out, 1);
    let baseline = run.baseline.to_bytes()?;
    out.extend_from_slice(&baseline);
    Some(out)
}

/// The run [`encode`] wrote and the instant it began, or `None` for anything else.
pub fn decode(bytes: &[u8]) -> Option<(BaselineRun, i64)> {
    let mut r = Reader::new(bytes.strip_prefix(&MAGIC[..])?);
    let started_at = r.i64()?;
    let mut unseeded = std::collections::BTreeMap::new();
    for _ in 0..r.u32()? {
        let t = r.u32()?;
        unseeded.insert(t, r.str()?);
    }
    let filled = r.u32()? as usize;
    let ran = r.u32()? as usize;
    let total = r.u32()? as usize;
    let mut notes = Vec::new();
    for _ in 0..r.u32()? {
        notes.push(r.str()?);
    }
    let mut restored = Vec::new();
    for _ in 0..r.u32()? {
        let table = r.str()?;
        let op = op_name(r.u8()?)?;
        let same = r.u8()? != 0;
        let mut fields = Vec::new();
        for _ in 0..r.u32()? {
            fields.push(r.str()?);
        }
        restored.push(al_data::memory::RestoredChange {
            table,
            op,
            same,
            fields,
        });
    }
    let mut login = Vec::new();
    for _ in 0..r.u32()? {
        let company = r.str()?;
        let work_date = i32::try_from(r.i64()?).ok()?;
        let day = i32::try_from(r.i64()?).ok()?;
        let mut globals = Vec::new();
        for _ in 0..r.u32()? {
            let g = r.u32()? as usize;
            let d = i32::try_from(r.i64()?).ok()?;
            let f = r.u8()? != 0;
            globals.push((g, d, f));
        }
        let mut hits = al_builtins::assumptions::HitBits::EMPTY;
        for w in &mut hits.0 {
            *w = r.u64()?;
        }
        login.push(crate::baseline::LoginRecord {
            company,
            work_date,
            day,
            globals,
            hits,
        });
    }
    let company_triggers_marks = match r.u8()? {
        0 => None,
        1 => Some((0..r.u32()?).map(|_| r.u32()).collect::<Option<_>>()?),
        _ => return None,
    };
    let read_resources = r.u8()? != 0;
    if r.u8()? != 1 {
        return None;
    }
    let baseline = al_vm::Baseline::from_bytes(r.rest())?;
    Some((
        BaselineRun {
            baseline,
            unseeded,
            filled,
            notes,
            ran,
            total,
            restored,
            trace: None,
            entered: Vec::new(),
            login,
            company_triggers_marks,
            read_resources,
        },
        started_at,
    ))
}

const OPS: [&str; 4] = ["Modify", "Delete", "Rename", "DeleteAll"];

fn op_code(op: &str) -> u8 {
    OPS.iter().position(|o| *o == op).unwrap_or(0) as u8
}

fn op_name(code: u8) -> Option<&'static str> {
    OPS.get(code as usize).copied()
}

fn file(dir: &Path, key: &str) -> PathBuf {
    // The build tag first: a cleanup tells the builds apart by the name (ADR-022, "Cleanup of old builds").
    let tag = al_cache::build_tag(&crate::compile_cache::runtime_build());
    dir.join(format!("{tag}-{key}.{EXTENSION}"))
}

/// The run kept under `key` and the instant it began. A file that cannot be read is removed. A hit marks the file
/// as used now, so that the cleanup of the compile cache keeps what runs still use.
pub fn read(dir: &Path, key: &str) -> Option<(BaselineRun, i64)> {
    let path = file(dir, key);
    let bytes = std::fs::read(&path).ok()?;
    match decode(&bytes) {
        Some(run) => {
            crate::compile_cache::touch(&path);
            Some(run)
        }
        None => {
            let _ = std::fs::remove_file(&path);
            None
        }
    }
}

/// The last baseline [`read_kept`] gave on this thread.
struct Kept {
    /// Its file (the file may not exist: a carried baseline has none under its new key).
    path: PathBuf,
    /// What `prepare` was given.
    prepared: String,
    /// What came of it.
    run: BaselineRun,
    at: i64,
    /// The frame of its key ([`KeyBuilder::finish_frame`]).
    frame: String,
    /// The run as the file holds it, before `prepare`: what an edit carries over ([`carry`]).
    raw: BaselineRun,
}

/// A baseline kept across an incremental compile the install code cannot see (`Compiled::update_files`): it is the
/// baseline of the new program too, for a run whose key has the same frame.
pub struct Carried {
    frame: String,
    raw: BaselineRun,
    at: i64,
}

thread_local! {
    static KEPT: std::cell::RefCell<Option<Kept>> = const { std::cell::RefCell::new(None) };
    static CARRIED: std::cell::RefCell<Option<Carried>> = const { std::cell::RefCell::new(None) };
}

/// [`read`] for a warm server, whose requests run on one thread (al-runner issue 5856): the file of `key` is read and
/// decoded once and given to `prepare` (which puts the test data under it), and a later read of the same file with the
/// same `prepared` (what `prepare` depends on) answers what came of it, as a copy: the rows are persistent maps, so the
/// copy shares them, and the rows read from the test data stay read. The file's content follows from its key, so it
/// cannot differ from what was read. A baseline [`carry`] kept across an edit answers instead of the file when the key
/// has its frame (`frame`). The flag says that the answer is the kept one.
pub fn read_kept(
    dir: &Path,
    key: &str,
    frame: &str,
    prepared: &str,
    prepare: impl FnOnce(BaselineRun) -> BaselineRun,
) -> Option<(BaselineRun, i64, bool)> {
    let path = file(dir, key);
    let hit = KEPT.with(|k| {
        k.borrow()
            .as_ref()
            .filter(|k| k.path == path && k.prepared == prepared)
            .map(|k| (k.run.clone(), k.at, true))
    });
    if hit.is_some() {
        return hit;
    }
    let carried = CARRIED.with(|c| c.borrow_mut().take()).filter(|c| c.frame == frame);
    // What is kept goes first: two baselines are not kept together.
    forget_kept();
    let kept = carried.is_some();
    let (raw, at) = match carried {
        Some(c) => (c.raw, c.at),
        None => read(dir, key)?,
    };
    let run = prepare(raw.clone());
    KEPT.with(|k| {
        *k.borrow_mut() = Some(Kept {
            path,
            prepared: prepared.to_string(),
            run: run.clone(),
            at,
            frame: frame.to_string(),
            raw,
        })
    });
    Some((run, at, kept))
}

/// Drops what [`read_kept`] keeps on this thread and what [`carry`] carries (the program it was prepared for is about
/// to change).
pub fn forget_kept() {
    let old = KEPT.with(|k| k.borrow_mut().take());
    let carried = CARRIED.with(|c| c.borrow_mut().take());
    drop((old, carried));
}

/// Takes the baseline kept on this thread (or carried over an earlier edit) out, before an incremental compile
/// changes the program. [`carry`] puts it back when the change cannot reach the install code.
pub fn take_for_edit() -> Option<Carried> {
    let kept = KEPT.with(|k| k.borrow_mut().take());
    let carried = CARRIED.with(|c| c.borrow_mut().take());
    kept.map(|k| Carried {
        frame: k.frame,
        raw: k.raw,
        at: k.at,
    })
    .or(carried)
}

/// Keeps `c` for the next [`read_kept`] of a key with its frame: the edit the program just took in cannot change what
/// the install code does (`install_reach`).
pub fn carry(c: Carried) {
    CARRIED.with(|k| *k.borrow_mut() = Some(c));
}

/// Keeps `run` under `key`, with the instant it began. Best effort: a folder that cannot be written costs the next
/// run its install code, nothing else. The cleanup is the compile cache's (`compile_cache::prune`).
pub fn write(dir: &Path, key: &str, run: &BaselineRun, started_at: i64) {
    let Some(bytes) = encode(run, started_at) else {
        return;
    };
    if std::fs::create_dir_all(dir).is_err() {
        return;
    }
    let target = file(dir, key);
    // A name of its own per writer: two runs that write at once do not mix their bytes.
    let temp = dir.join(format!(".{key}.tmp-{}", std::process::id()));
    if std::fs::write(&temp, &bytes).is_err() || std::fs::rename(&temp, &target).is_err() {
        let _ = std::fs::remove_file(&temp);
        return;
    }
    crate::compile_cache::prune(dir, &[target]);
}

/// Adds the login runs `login` to the file kept under `key` when it does not hold them yet (`install::login_work_date`
/// recorded them over the baseline the file holds). Best effort, like [`write`].
pub fn keep_login(dir: &Path, key: &str, login: &[crate::baseline::LoginRecord]) {
    let path = file(dir, key);
    let Ok(bytes) = std::fs::read(&path) else { return };
    let Some((mut run, at)) = decode(&bytes) else { return };
    if login.iter().all(|l| run.login.contains(l)) {
        return;
    }
    run.login = login.to_vec();
    write(dir, key, &run, at);
}

#[cfg(test)]
mod tests {
    use super::*;

    fn run() -> BaselineRun {
        let engine = al_vm::Engine::new(al_ir::Program::default(), Vec::new());
        let mut session = al_vm::Session::new(engine);
        BaselineRun {
            baseline: session.capture_baseline(),
            unseeded: [
                (7u32, "A.OnRun stopped: x".to_string()),
                (9, "B.OnRun was not run: y".into()),
            ]
            .into_iter()
            .collect(),
            filled: 3,
            notes: vec!["Company-Initialize.OnRun did not run to its end: why".into()],
            ran: 17,
            total: 18,
            restored: Vec::new(),
            trace: None,
            entered: Vec::new(),
            login: vec![crate::baseline::LoginRecord {
                company: "CRONUS".into(),
                work_date: 739_000,
                day: 739_100,
                globals: vec![(3, 739_100, false), (5, 0, true)],
                hits: al_builtins::assumptions::HitBits::EMPTY
                    .with(al_builtins::assumptions::Assumption::ALL[0])
                    .with(
                        al_builtins::assumptions::Assumption::ALL[al_builtins::assumptions::Assumption::ALL.len() - 1],
                    ),
            }],
            company_triggers_marks: Some([4u32, 9].into_iter().collect()),
            read_resources: true,
        }
    }

    fn same(a: &BaselineRun, b: &BaselineRun) -> bool {
        (
            &a.unseeded,
            a.filled,
            &a.notes,
            a.ran,
            a.total,
            &a.login,
            &a.company_triggers_marks,
            a.read_resources,
            a.baseline.to_bytes(),
        ) == (
            &b.unseeded,
            b.filled,
            &b.notes,
            b.ran,
            b.total,
            &b.login,
            &b.company_triggers_marks,
            b.read_resources,
            b.baseline.to_bytes(),
        )
    }

    #[test]
    fn a_run_survives_the_file() {
        let dir = tempfile::tempdir().unwrap();
        let r = run();
        write(dir.path(), "k1", &r, 1_792_000_000_123);
        let (back, at) = read(dir.path(), "k1").expect("written and read");
        assert_eq!(at, 1_792_000_000_123, "the instant the run began comes back");
        assert!(same(&r, &back));
        assert!(back.restored.is_empty());
    }

    #[test]
    fn a_key_with_no_file_reads_nothing() {
        let dir = tempfile::tempdir().unwrap();
        assert!(read(dir.path(), "none").is_none());
        write(dir.path(), "k1", &run(), 0);
        assert!(read(dir.path(), "other").is_none());
    }

    #[test]
    fn a_file_that_cannot_be_read_is_removed() {
        let dir = tempfile::tempdir().unwrap();
        write(dir.path(), "k1", &run(), 0);
        let path = file(dir.path(), "k1");
        let mut bytes = std::fs::read(&path).unwrap();
        bytes.truncate(bytes.len() - 3);
        std::fs::write(&path, bytes).unwrap();
        assert!(read(dir.path(), "k1").is_none());
        assert!(!path.exists(), "the damaged file is gone");
        std::fs::write(&path, b"nonsense").unwrap();
        assert!(read(dir.path(), "k1").is_none());
        assert!(!path.exists());
    }

    #[test]
    fn the_changes_the_install_code_made_to_restored_rows_survive_the_file() {
        let dir = tempfile::tempdir().unwrap();
        let mut r = run();
        r.restored.push(al_data::memory::RestoredChange {
            table: "T".into(),
            op: "Rename",
            same: false,
            fields: vec!["A".into(), "B".into()],
        });
        r.restored.push(al_data::memory::RestoredChange {
            table: "U".into(),
            op: "DeleteAll",
            same: false,
            fields: Vec::new(),
        });
        write(dir.path(), "k1", &r, 0);
        let (back, _) = read(dir.path(), "k1").expect("kept");
        assert_eq!(back.restored, r.restored);
    }

    #[test]
    fn the_entry_sits_in_the_compile_cache_folder_and_goes_with_its_cleanup() {
        let dir = tempfile::tempdir().unwrap();
        write(dir.path(), "old", &run(), 0);
        write(dir.path(), "new", &run(), 0);
        assert!(
            file(dir.path(), "old").exists(),
            "next to the layer files, not in a folder of its own"
        );
        // An entry nothing used for more than the cleanup limit goes when another is written; a used one stays.
        let long_ago = std::time::SystemTime::now()
            - std::time::Duration::from_secs((crate::compile_cache::KEEP_DAYS + 1) * 24 * 3600);
        std::fs::File::options()
            .write(true)
            .open(file(dir.path(), "old"))
            .unwrap()
            .set_modified(long_ago)
            .unwrap();
        write(dir.path(), "newer", &run(), 0);
        assert!(!file(dir.path(), "old").exists(), "unused for too long");
        assert!(file(dir.path(), "new").exists());
        assert!(file(dir.path(), "newer").exists());
        // A read marks the file as used.
        std::fs::File::options()
            .write(true)
            .open(file(dir.path(), "new"))
            .unwrap()
            .set_modified(long_ago)
            .unwrap();
        assert!(read(dir.path(), "new").is_some());
        write(dir.path(), "newest", &run(), 0);
        assert!(file(dir.path(), "new").exists(), "a read renewed it");
    }

    #[test]
    fn the_key_depends_on_every_part_and_on_its_name() {
        let k = |f: &dyn Fn(&mut KeyBuilder)| {
            let mut b = KeyBuilder::new();
            f(&mut b);
            b.finish()
        };
        let a = k(&|b| {
            b.text("build", "x").text("day", "1");
        });
        assert_eq!(
            a,
            k(&|b| {
                b.text("build", "x").text("day", "1");
            })
        );
        assert_ne!(
            a,
            k(&|b| {
                b.text("build", "y").text("day", "1");
            })
        );
        assert_ne!(
            a,
            k(&|b| {
                b.text("build", "x").text("day", "2");
            })
        );
        // The same bytes under another name, and the same text cut elsewhere, are other keys.
        assert_ne!(
            a,
            k(&|b| {
                b.text("build", "x").text("night", "1");
            })
        );
        assert_ne!(
            k(&|b| {
                b.text("a", "bc").text("d", "e");
            }),
            k(&|b| {
                b.text("a", "b").text("cd", "e");
            })
        );
        assert_eq!(a.len(), 64);
    }

    #[test]
    fn the_frame_leaves_out_the_sources_and_the_key_does_not() {
        let k = |src: &[u8], day: &str| {
            let mut b = KeyBuilder::new();
            b.text("day", day).source("source", src);
            (b.finish(), b.finish_frame())
        };
        let (key, frame) = k(b"one", "1");
        let (key2, frame2) = k(b"two", "1");
        assert_ne!(key, key2);
        assert_eq!(frame, frame2);
        assert_ne!(frame, k(b"one", "2").1);
        // The key is the one a builder without a frame made: the files on disk keep their names.
        let mut h = Sha256::new();
        h.update(MAGIC);
        part(&mut h, "day", b"1");
        part(&mut h, "source", b"one");
        assert_eq!(key, hex(&h));
    }

    /// Issue 9202 changed the byte form of a Text or Code that holds half of a surrogate pair (al-builtins
    /// `value_codec`): a file written in the layout before it held such a text as U+FFFD. It is a miss, under its key
    /// (MAGIC is part of the key) and when read as a file, never a run read wrong.
    #[test]
    fn a_file_of_the_layout_before_the_exact_lone_halves_is_a_miss() {
        const BEFORE: &[u8; 8] = b"ALBRUN\0\x07";
        assert_ne!(MAGIC, BEFORE);
        let dir = tempfile::tempdir().unwrap();
        write(dir.path(), "k1", &run(), 0);
        let path = file(dir.path(), "k1");
        let mut bytes = std::fs::read(&path).unwrap();
        bytes[..8].copy_from_slice(BEFORE);
        std::fs::write(&path, bytes).unwrap();
        assert!(read(dir.path(), "k1").is_none());
        assert!(!path.exists(), "the file of the earlier layout is gone");
        let mut h = Sha256::new();
        h.update(BEFORE);
        part(&mut h, "day", b"1");
        let mut b = KeyBuilder::new();
        b.text("day", "1");
        assert_ne!(b.finish(), hex(&h), "the key of the earlier layout is another key");
    }

    /// Issue 9233: the install baseline's bytes before layout 11 (al-vm `Baseline::to_bytes`) held no companies the
    /// install code deleted, so a baseline read from them served the test data's rows of such a company again. A file
    /// whose baseline has that layout is a miss, and the install code runs again.
    #[test]
    fn a_file_whose_baseline_has_the_layout_before_the_deleted_companies_is_a_miss() {
        const BEFORE: &[u8; 8] = b"ALBASE\0\x0a";
        let dir = tempfile::tempdir().unwrap();
        write(dir.path(), "k1", &run(), 0);
        let path = file(dir.path(), "k1");
        let mut bytes = std::fs::read(&path).unwrap();
        let at = (bytes.windows(7))
            .position(|w| w == &BEFORE[..7])
            .expect("the baseline's magic");
        bytes[at..at + 8].copy_from_slice(BEFORE);
        std::fs::write(&path, bytes).unwrap();
        assert!(read(dir.path(), "k1").is_none());
        assert!(!path.exists(), "the file of the earlier layout is gone");
    }

    /// Layout 14 of the baseline held no window of install code's clock (al-vm `Baseline::to_bytes`): read as the layout
    /// with one, its bytes after the last stamp would shift. A file whose baseline has that layout is a miss.
    #[test]
    fn a_file_whose_baseline_has_the_layout_before_the_install_clock_is_a_miss() {
        const BEFORE: &[u8; 8] = b"ALBASE\0\x0e";
        let dir = tempfile::tempdir().unwrap();
        write(dir.path(), "k1", &run(), 0);
        let path = file(dir.path(), "k1");
        let mut bytes = std::fs::read(&path).unwrap();
        let at = (bytes.windows(7))
            .position(|w| w == &BEFORE[..7])
            .expect("the baseline's magic");
        bytes[at..at + 8].copy_from_slice(BEFORE);
        std::fs::write(&path, bytes).unwrap();
        assert!(read(dir.path(), "k1").is_none());
        assert!(!path.exists(), "the file of the earlier layout is gone");
    }
}
