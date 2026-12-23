//! The compile cache of the dependency apps (ADR-022): which key a run has, where the entry file
//! lives, how it is read, built and written. The format is `al-cache`; this is the OS side.
//!
//! The OS side of the compile cache (ADR-022): the key of a run (hash of the executable and of each
//! app's source), reading, writing (temporary file, rename) and building the entry file. Entry
//! points: `CompileCache`, `key_for`, `read_entry`, `write_entry`, `open_or_build`.

use al_cache::{AppKey, Entry, Key};
use al_sema::provided::{DepLayer, DepSource, LayerSource, Stack};
use al_sema::workspace::AppSource;
use rayon::prelude::*;
use sha2::{Digest, Sha256};
use std::path::{Path, PathBuf};
use std::sync::OnceLock;
use std::time::Duration;

/// How a run uses the compile cache.
#[derive(Debug, Clone)]
pub struct CompileCache {
    /// The folder of the entry files: `<cache root>/compile/`.
    pub dir: PathBuf,
    /// A miss is an error (CI: the measured run must be a hit).
    pub require: bool,
    /// `--rebuild-compile-cache`: no entry is read, every one this run needs is built and written anew (the
    /// layers, the source index and the install baseline). Other entries in the folder stay.
    pub rebuild: bool,
    /// The country of the run (`w1` or empty: the default). A country other than `w1` is part of every layer's key, so
    /// layers made for one country are never read for another, whatever the source hashes say (ADR-020 amendment).
    pub country: String,
}

impl CompileCache {
    /// The folder under the cache root the download cache already uses.
    pub fn under(root: &Path) -> PathBuf {
        root.join("compile")
    }
}

/// What the cache did for a run (`--timings`, the job summary).
#[derive(Debug, Clone, Default)]
pub struct CacheReport {
    /// The entry file of the top layer.
    pub file: PathBuf,
    /// Every layer of the dependency set, lowest (the Microsoft apps) first.
    pub layers: Vec<LayerReport>,
    /// Every layer was found and used as it was.
    pub hit: bool,
    /// At least one layer was built by this run (a miss, or a file that was refused).
    pub built: bool,
    /// Making the key and reading and opening the file.
    pub open: Duration,
    /// Building and writing the entry (zero on a hit).
    pub build: Duration,
    pub bytes: usize,
    /// Dependency objects lowered again because the workspace changes what they embed.
    pub relowered: usize,
    /// The dependency objects in the entry.
    pub objects: usize,
    /// Why a file was not used, or why the cache was not used at all.
    pub notes: Vec<String>,
    /// Dependency files that did not parse when the entry was built: (path, why).
    pub parse_problems: Vec<(String, String)>,
    /// With lazily read dependency apps: where the scan of their sources came from, `read` (the index
    /// in the cache folder) or `built` (scanned now, index saved).
    pub source_index: Option<&'static str>,
    /// Source files read and scanned to build the layers above the first: each file once when they are built in
    /// one load, the files of every layer below again per layer with `ALRUNNER_LAYER_BY_LAYER=1`.
    pub layer_files_loaded: usize,
}

/// What the cache did for one layer.
#[derive(Debug, Clone, Default)]
pub struct LayerReport {
    pub file: PathBuf,
    /// The names of the layer's apps.
    pub apps: Vec<String>,
    pub hit: bool,
    pub built: bool,
    pub bytes: usize,
    /// Building and writing the layer (zero on a hit).
    pub build: Duration,
}

/// The layers of a dependency set, opened, lowest first.
pub struct Layers {
    entries: Vec<std::sync::Arc<Entry>>,
}

impl Layers {
    /// The layers as one source of lowered dependency objects. An error says they do not fit.
    pub fn stack(&self) -> Result<Stack<'_>, String> {
        Stack::new(self.entries.iter().map(|e| &**e as &dyn LayerSource).collect())
    }

    /// [`Layers::stack`] that shares the layers, for a program that decodes the objects on first touch (ADR-054).
    pub fn shared_stack(&self) -> Result<std::sync::Arc<dyn al_sema::provided::DepSource + Send>, String> {
        let stack = Stack::from_shared(
            self.entries
                .iter()
                .map(|e| e.clone() as std::sync::Arc<dyn LayerSource + Send>)
                .collect(),
        )?;
        Ok(std::sync::Arc::new(stack))
    }

    /// The number of dependency objects in all layers.
    pub fn len(&self) -> usize {
        self.stack().map_or(0, |s| s.len())
    }

    pub fn is_empty(&self) -> bool {
        self.len() == 0
    }

    /// Reads every block of every layer (CI, `--build-compile-cache`).
    pub fn verify(&self) -> Result<(), al_cache::CacheError> {
        self.entries.iter().try_for_each(|e| e.verify())
    }

    /// The digest of the top layer's key (what the workspace layer stands on), `None` without a layer.
    pub fn top_digest(&self) -> Option<[u8; 32]> {
        self.entries.last().map(|e| e.digest())
    }

    /// The zstd dictionary of the base layer, which the layers above it share.
    pub fn base_dictionary(&self) -> Option<&[u8]> {
        self.entries.first().map(|e| e.dictionary())
    }

    /// The dependency files that did not parse when the layers were built.
    pub fn parse_problems(&self) -> Vec<(String, String)> {
        self.entries
            .iter()
            .flat_map(|e| e.parse_problems().iter().cloned())
            .collect()
    }
}

/// A hash of the running executable: it changes with every change of the compiler or of the
/// builtins catalog. It cannot miss a crate, which a hash of source files can.
pub fn runtime_build() -> [u8; 32] {
    static HASH: OnceLock<[u8; 32]> = OnceLock::new();
    *HASH.get_or_init(|| build_identity(hash_pinned(pin_running_executable()), process_nonce()))
}

/// The open file of the executable this process started from, kept from [`pin_running_executable`]. The hash of
/// [`runtime_build`] is made later (on first use), and a handle opened at start still reads the build that runs when
/// the file at the path was replaced since (an upgrade, a rebuild): on macOS and Windows the path alone would give the
/// key the new build's identity (issue 8691).
static PINNED_EXECUTABLE: OnceLock<std::io::Result<PinnedFile>> = OnceLock::new();

/// Opens the running executable and keeps the handle. Call it first thing in `main`; later calls do nothing.
pub fn pin_running_executable() -> &'static std::io::Result<PinnedFile> {
    PINNED_EXECUTABLE.get_or_init(open_running_executable)
}

fn open_running_executable() -> std::io::Result<PinnedFile> {
    // On Linux `/proc/self/exe` opens the file the process runs from even when its path was deleted or replaced.
    #[cfg(target_os = "linux")]
    if let Ok(f) = std::fs::File::open("/proc/self/exe") {
        return PinnedFile::new(f);
    }
    PinnedFile::new(std::fs::File::open(std::env::current_exe()?)?)
}

/// An open file with its [`FileStamp`] at pin time. A rename over the path leaves the handle on the old file; an
/// overwrite in place (`cp` onto it) changes the file itself, which the stamp shows: the hash then refuses to read it,
/// and the key takes the process's own value (a cache miss, never a wrong hit).
pub struct PinnedFile {
    file: std::fs::File,
    stamp: FileStamp,
}

impl PinnedFile {
    fn new(file: std::fs::File) -> std::io::Result<PinnedFile> {
        let stamp = FileStamp::of(&file)?;
        Ok(PinnedFile { file, stamp })
    }
}

/// What changes when a file is written in place: its size, its modification time and, on Unix, its status change time.
/// The status change time moves with every write and cannot be set back, so an overwrite with the same size that
/// keeps the modification time (`cp -p`) shows too (issue 8811). A rename over the path or a delete also moves it, by
/// changing the link count: the bytes stay, so a changed link count leaves the size and the modification time to
/// decide (issue 8691). Windows does not let a process write the file of a running executable, so the size and the
/// modification time are all it has.
struct FileStamp {
    len: u64,
    modified: Option<std::time::SystemTime>,
    /// The link count and the status change time.
    #[cfg(unix)]
    nlink_ctime: (u64, (i64, i64)),
}

impl FileStamp {
    fn of(file: &std::fs::File) -> std::io::Result<FileStamp> {
        let m = file.metadata()?;
        Ok(FileStamp {
            len: m.len(),
            modified: m.modified().ok(),
            #[cfg(unix)]
            nlink_ctime: {
                use std::os::unix::fs::MetadataExt;
                (m.nlink(), (m.ctime(), m.ctime_nsec()))
            },
        })
    }

    /// Whether `now` shows a write since `self` was taken.
    fn written_since(&self, now: &FileStamp) -> bool {
        if (self.len, self.modified) != (now.len, now.modified) {
            return true;
        }
        #[cfg(unix)]
        if self.nlink_ctime.0 == now.nlink_ctime.0 && self.nlink_ctime.1 != now.nlink_ctime.1 {
            return true;
        }
        false
    }
}

/// The build hash of the pinned file ([`hash_build_bytes`] of its bytes), read from the handle (the file at its old
/// path is not looked at). An error when the file changed in place since the pin, before or while it was read. The
/// chunks are read and hashed one at a time per thread: the executable is never held in memory as a whole (al-runner
/// issue 9761: a debug build of 200 MB read into one `Vec` left that much freed memory resident after the compile, and
/// the memory check counted it).
fn hash_pinned(pinned: &std::io::Result<PinnedFile>) -> std::io::Result<[u8; 32]> {
    let p = match pinned {
        Ok(p) => p,
        Err(e) => return Err(std::io::Error::new(e.kind(), e.to_string())),
    };
    let unchanged = || match p.stamp.written_since(&FileStamp::of(&p.file)?) {
        true => Err(std::io::Error::other(
            "the executable changed in place since the process started",
        )),
        false => Ok(()),
    };
    unchanged()?;
    let len = p.stamp.len;
    let per_chunk = (0..len.div_ceil(BUILD_HASH_CHUNK as u64))
        .into_par_iter()
        .map_init(Vec::new, |buf, i| {
            let start = i * BUILD_HASH_CHUNK as u64;
            buf.resize((len - start).min(BUILD_HASH_CHUNK as u64) as usize, 0);
            read_exact_at(&p.file, buf, start)?;
            Ok(Sha256::digest(&buf[..]).into())
        })
        .collect::<std::io::Result<Vec<[u8; 32]>>>()?;
    unchanged()?;
    Ok(combine_chunk_hashes(len, &per_chunk))
}

/// Fills `buf` from `file` at `offset`, an explicit offset per read. The handle of [`PINNED_EXECUTABLE`] is shared by
/// every thread, and a seek followed by a read through its one cursor lets another thread's read move the cursor in
/// between: the first read then got no bytes (issue 9575).
fn read_exact_at(file: &std::fs::File, buf: &mut [u8], offset: u64) -> std::io::Result<()> {
    #[cfg(unix)]
    return std::os::unix::fs::FileExt::read_exact_at(file, buf, offset);
    #[cfg(windows)]
    {
        let mut done = 0;
        while done < buf.len() {
            match std::os::windows::fs::FileExt::seek_read(file, &mut buf[done..], offset + done as u64)? {
                0 => return Err(std::io::ErrorKind::UnexpectedEof.into()),
                n => done += n,
            }
        }
        Ok(())
    }
}

/// A value of this process alone ([`build_identity`] without the executable): the time and the process id.
fn process_nonce() -> u128 {
    let now = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map_or(0, |d| d.as_nanos());
    now ^ (u128::from(std::process::id()) << 96)
}

/// The build hash: `hash`, the hash of the running executable ([`hash_pinned`]). Without it the key cannot say which
/// build made an entry, and one value for every such build would let two builds read each other's entries (a program
/// another build lowered): the value is then this process's own (`nonce`), so its entries are never read by another
/// process. A miss, never a wrong program.
fn build_identity(hash: std::io::Result<[u8; 32]>, nonce: u128) -> [u8; 32] {
    match hash {
        Ok(h) => h,
        Err(e) => Sha256::digest(format!("no executable ({e}), process {nonce:032x}").as_bytes()).into(),
    }
}

/// The chunk size of [`hash_build_bytes`].
pub const BUILD_HASH_CHUNK: usize = 1 << 20;

/// A hash of the bytes of an executable: SHA-256 over the length and the SHA-256 of each chunk, in
/// order. The chunks are hashed in parallel (one SHA-256 over the whole executable runs on a single core while the
/// others wait). It only has to change with every byte, the length and the
/// chunk order; it is a cache key, not a published digest.
pub fn hash_build_bytes(bytes: &[u8]) -> [u8; 32] {
    let per_chunk: Vec<[u8; 32]> = bytes
        .par_chunks(BUILD_HASH_CHUNK)
        .map(|c| Sha256::digest(c).into())
        .collect();
    combine_chunk_hashes(bytes.len() as u64, &per_chunk)
}

/// The SHA-256 over the length and the chunk hashes, in order: the last step of [`hash_build_bytes`].
fn combine_chunk_hashes(len: u64, per_chunk: &[[u8; 32]]) -> [u8; 32] {
    let mut h = Sha256::new();
    h.update(len.to_le_bytes());
    for c in per_chunk {
        h.update(c);
    }
    h.finalize().into()
}

/// A hash of the source of an app: every path and every byte.
pub fn source_hash(app: &AppSource) -> [u8; 32] {
    let per_file: Vec<[u8; 32]> = app
        .files
        .par_iter()
        .map(|(path, text)| {
            let mut h = Sha256::new();
            h.update((path.len() as u64).to_le_bytes());
            h.update(path.as_bytes());
            h.update((text.len() as u64).to_le_bytes());
            h.update(text.as_bytes());
            h.finalize().into()
        })
        .collect();
    let mut h = Sha256::new();
    h.update((per_file.len() as u64).to_le_bytes());
    for f in &per_file {
        h.update(f);
    }
    h.finalize().into()
}

/// The target as the key holds it. Compiling the dependency apps reads the target only through the
/// builtins catalog, which depends on the runtime version (`Catalog::for_target`); the BC version and
/// build do not change a compile (the build is in the apps' own versions and source hashes). Keeping
/// them out lets projects on one BC build whose app.json names another BC minor share a layer.
/// `dependency_runtimes` gates the overloads a dependency app has, so a listed one is part of the key.
fn target_text(t: &al_version::Target) -> String {
    // Destructured without `..`: a field added to the target must be decided here to compile.
    // `app_runtimes` lists apps under test only; the cache holds dependency apps, which it never gates.
    let al_version::Target {
        bc: _,
        runtime,
        app_runtimes: _,
        dependency_runtimes,
    } = t;
    let al_version::Runtime {
        major: rt_major,
        minor: rt_minor,
    } = runtime;
    let mut older: Vec<String> = dependency_runtimes.iter().map(|(id, r)| format!(" {id}={r}")).collect();
    older.sort();
    format!("runtime {rt_major}.{rt_minor}{}", older.concat())
}

/// The key of the entry for the dependency `apps` (program order), their manifests, the
/// preprocessor symbols and the target.
pub fn key_for(
    apps: &[&AppSource],
    manifests: &[crate::runtime::Manifest],
    target: Option<&al_version::Target>,
) -> Key {
    key_with(apps, manifests, target, &[])
}

/// [`key_for`] where `identities[i]`, when set, stands for the source of app `i`: the hash of the zip
/// directory of a package read lazily, which needs no read of the files (and is the hash the app has
/// whether or not its files were read since). An app without one is hashed over every path and byte.
pub fn key_with(
    apps: &[&AppSource],
    manifests: &[crate::runtime::Manifest],
    target: Option<&al_version::Target>,
    identities: &[Option<[u8; 32]>],
) -> Key {
    key_layer(apps, manifests, target, identities, [0; 32])
}

/// [`key_with`] for a layer above another: `below` is the digest of the key of the layer below.
pub fn key_layer(
    apps: &[&AppSource],
    manifests: &[crate::runtime::Manifest],
    target: Option<&al_version::Target>,
    identities: &[Option<[u8; 32]>],
    below: [u8; 32],
) -> Key {
    let apps = apps
        .iter()
        .zip(manifests)
        .enumerate()
        .map(|(i, (a, m))| AppKey {
            id: a.id.clone(),
            name: a.name.clone(),
            dependencies: a.dependencies.clone(),
            publisher: m.publisher.clone(),
            version: m.version.clone(),
            symbols: m
                .symbols
                .iter()
                .cloned()
                .collect::<std::collections::BTreeSet<_>>()
                .into_iter()
                .collect(),
            source: identities.get(i).copied().flatten().unwrap_or_else(|| source_hash(a)),
        })
        .collect();
    Key::layered(
        runtime_build(),
        // `AL_UNPINNED_BASE_ACCESS` changes what the lowering produces (ADR-023), so it is an input.
        format!(
            "{}{}",
            target.map(target_text).unwrap_or_default(),
            std::env::var("AL_UNPINNED_BASE_ACCESS").map_or(String::new(), |v| format!(" base-access {v}")),
        )
        // Positions in the dependency IR change what the entry holds (ADR-041).
        + if al_sema::lower::dependency_positions() { "" } else { " no-dep-positions" },
        apps,
        below,
    )
}

/// The preprocessor symbols each dependency app is compiled with: those of its own app.json, none
/// for the project's. (A dependency is compiled by its publisher, not by the project.)
pub fn app_symbols(manifests: &[crate::runtime::Manifest]) -> Vec<Option<std::collections::BTreeSet<String>>> {
    manifests
        .iter()
        .map(|m| Some(m.symbols.iter().cloned().collect()))
        .collect()
}

/// The publisher whose apps make the first layer (the platform and Microsoft's apps).
pub const MICROSOFT: &str = "Microsoft";

/// The Microsoft apps every Business Central app stands on. They and what they need in the set
/// are the base layer, which projects on one BC build share whatever test libraries or other
/// Microsoft apps they add.
const CORE: [&str; 4] = [
    "System",
    "System Application",
    "Business Foundation",
    "Base Application",
];

/// The indexes of the apps in the base layer: the [`CORE`] apps of Microsoft in the set and, by
/// their `dependencies` (app ids), every app of the set they need. Empty when the set has none
/// of the core apps (a small fixture, or a project that does not stand on Business Central).
fn core_set(apps: &[&AppSource], manifests: &[crate::runtime::Manifest]) -> Vec<bool> {
    let by_id: std::collections::HashMap<&str, usize> =
        apps.iter().enumerate().map(|(i, a)| (a.id.as_str(), i)).collect();
    let mut core = vec![false; apps.len()];
    let mut queue: Vec<usize> = (0..apps.len())
        .filter(|&i| {
            manifests.get(i).is_some_and(|m| m.publisher == MICROSOFT)
                && CORE.iter().any(|c| c.eq_ignore_ascii_case(&apps[i].name))
        })
        .collect();
    for &i in &queue {
        core[i] = true;
    }
    while let Some(i) = queue.pop() {
        for d in &apps[i].dependencies {
            if let Some(&j) = by_id.get(d.as_str()) {
                if !core[j] {
                    core[j] = true;
                    queue.push(j);
                }
            }
        }
    }
    core
}

/// The order the dependency apps are compiled in, the same for any order they came in: a
/// topological order (every app after the apps it depends on) that takes the base layer's apps
/// first, then the other Microsoft apps, then the rest, each group by app name and id as soon as
/// its dependencies are placed. Two projects on one BC build therefore start with the same base
/// layer, and apps they have in common come in the same relative order. With a cycle or a repeated
/// app id the order stays as it came. `apps` and `manifests` are the dependency apps only.
/// Returns the new order as indexes of the old.
pub fn dependency_order(apps: &[&AppSource], manifests: &[crate::runtime::Manifest]) -> Vec<usize> {
    let mut by_id: std::collections::HashMap<&str, usize> = std::collections::HashMap::new();
    for (i, a) in apps.iter().enumerate() {
        if by_id.insert(a.id.as_str(), i).is_some() {
            return (0..apps.len()).collect();
        }
    }
    let core = core_set(apps, manifests);
    let class = |i: usize| -> u8 {
        if core[i] {
            0
        } else if manifests.get(i).is_some_and(|m| m.publisher == MICROSOFT) {
            1
        } else {
            2
        }
    };
    let needs: Vec<Vec<usize>> = apps
        .iter()
        .enumerate()
        .map(|(i, a)| {
            a.dependencies
                .iter()
                .filter_map(|d| by_id.get(d.as_str()).copied())
                .filter(|&d| d != i)
                .collect()
        })
        .collect();
    let mut placed = vec![false; apps.len()];
    let mut order = Vec::with_capacity(apps.len());
    while order.len() < apps.len() {
        let next = (0..apps.len())
            .filter(|&i| !placed[i] && needs[i].iter().all(|&d| placed[d]))
            .min_by_key(|&i| (class(i), apps[i].name.to_lowercase(), apps[i].id.as_str()));
        let Some(i) = next else {
            return (0..apps.len()).collect();
        };
        placed[i] = true;
        order.push(i);
    }
    order
}

/// The layers of the dependency `apps` (in [`dependency_order`]): the leading base apps are the
/// first layer (without any, the leading Microsoft apps), every other app is a layer of its own
/// (a change in it rebuilds it and the layers above, never the layers below). As ranges of `apps`.
pub fn layer_ranges(apps: &[&AppSource], manifests: &[crate::runtime::Manifest]) -> Vec<std::ops::Range<usize>> {
    let core = core_set(apps, manifests);
    let base = if core.iter().any(|c| *c) {
        core.iter().take_while(|c| **c).count()
    } else {
        (0..apps.len())
            .take_while(|&i| manifests.get(i).is_some_and(|m| m.publisher == MICROSOFT))
            .count()
    };
    let mut out = Vec::new();
    if base > 0 {
        out.push(0..base);
    }
    out.extend((base..apps.len()).map(|i| i..i + 1));
    out
}

/// What the lowest layer's key starts from: nothing for `w1` (so the keys of w1 runs are the same as before the
/// country flag), else a digest of the country code.
pub fn country_seed(country: &str) -> [u8; 32] {
    if country.is_empty() || country.eq_ignore_ascii_case("w1") {
        [0; 32]
    } else {
        Sha256::digest(format!("country {}", country.to_ascii_lowercase()).as_bytes()).into()
    }
}

/// The key of each layer, lowest first: a layer's key holds its own apps and the key of the layer
/// below, so a change in any app changes its layer and every layer above it.
pub fn layer_keys(
    apps: &[&AppSource],
    manifests: &[crate::runtime::Manifest],
    target: Option<&al_version::Target>,
    identities: &[Option<[u8; 32]>],
    country: &str,
) -> Vec<(std::ops::Range<usize>, Key)> {
    let mut below = country_seed(country);
    layer_ranges(apps, manifests)
        .into_iter()
        .map(|r| {
            let ids: Vec<Option<[u8; 32]>> = r.clone().map(|i| identities.get(i).copied().flatten()).collect();
            let key = key_layer(&apps[r.clone()], &manifests[r.clone()], target, &ids, below);
            below = key.digest();
            (r, key)
        })
        .collect()
}

/// Reads the entry for `key` from `dir`. `Ok(None)`: there is no file. A file that cannot be used
/// (damaged, truncated, made for other inputs) is removed and reported in `Err`; the caller builds
/// a new one. Nothing in a refused file is used.
pub fn read_entry(dir: &Path, key: &Key) -> Result<Option<(Entry, PathBuf)>, String> {
    let path = dir.join(key.file_name());
    let bytes = match std::fs::read(&path) {
        Ok(b) => b,
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => return Ok(None),
        Err(e) => return Err(format!("{}: {e}", path.display())),
    };
    match Entry::open(bytes, key) {
        Ok(e) => Ok(Some((e, path))),
        Err(e) => {
            let _ = std::fs::remove_file(&path);
            Err(format!("{} ignored and removed: {e}", path.display()))
        }
    }
}

/// Writes `bytes` as the entry for `key`: to a temporary file in the same folder, then renamed, so
/// a reader sees the whole old file or the whole new one.
pub fn write_entry(dir: &Path, key: &Key, bytes: &[u8]) -> std::io::Result<PathBuf> {
    write_named(dir, &key.file_name(), bytes)
}

/// [`write_entry`] for the file `name` of `dir`.
pub fn write_named(dir: &Path, name: &str, bytes: &[u8]) -> std::io::Result<PathBuf> {
    std::fs::create_dir_all(dir)?;
    let path = dir.join(name);
    static COUNTER: std::sync::atomic::AtomicU64 = std::sync::atomic::AtomicU64::new(0);
    let tmp = dir.join(format!(
        ".{}.tmp-{}-{}",
        name,
        std::process::id(),
        COUNTER.fetch_add(1, std::sync::atomic::Ordering::Relaxed)
    ));
    let written = std::fs::write(&tmp, bytes).and_then(|()| std::fs::rename(&tmp, &path));
    if written.is_err() {
        let _ = std::fs::remove_file(&tmp);
    }
    written?;
    Ok(path)
}

/// Builds the entry for `apps` (dependency apps in program order) and encodes it.
pub fn build_entry(
    apps: Vec<AppSource>,
    manifests: &[crate::runtime::Manifest],
    target: Option<&al_version::Target>,
    key: &Key,
) -> Vec<u8> {
    let set = al_sema::lower::lower_for_cache_with(apps, &app_symbols(manifests), &Default::default(), target);
    al_cache::build(&set, key)
}

/// How long an entry that nothing used stays in the folder.
pub const KEEP_DAYS: u64 = 30;

/// Marks the entry as used now, so that [`prune`] keeps what runs still use. Best effort.
pub fn touch(path: &Path) {
    let _ = std::fs::File::options()
        .write(true)
        .open(path)
        .and_then(|f| f.set_modified(std::time::SystemTime::now()));
}

/// Removes the entries in `dir`, except `keep`, that nothing used for `KEEP_DAYS` days: an app
/// that changes with every run would otherwise leave 13 MB behind each time. Best effort.
pub fn prune(dir: &Path, keep: &[PathBuf]) -> Vec<PathBuf> {
    let limit = std::time::Duration::from_secs(KEEP_DAYS * 24 * 3600);
    let mut removed = Vec::new();
    let indexes = std::fs::read_dir(dir)
        .into_iter()
        .flatten()
        .filter_map(|e| e.ok())
        .map(|e| e.path())
        .filter(|p| {
            p.extension()
                .is_some_and(|x| x == "alci" || x == crate::baseline_cache::EXTENSION)
        });
    for path in list(dir).into_iter().map(|(p, _)| p).chain(indexes) {
        if keep.contains(&path) {
            continue;
        }
        let old = std::fs::metadata(&path)
            .and_then(|m| m.modified())
            .ok()
            .and_then(|t| t.elapsed().ok())
            .is_some_and(|age| age > limit);
        if old && std::fs::remove_file(&path).is_ok() {
            removed.push(path);
        }
    }
    removed
}

/// Removes every entry of the compile cache in `dir`: the layers (`alcc`), the workspace layers (`alcw`), the source
/// indexes (`alci`), the install
/// baselines (`albr`) and the temporary files of a write that did not finish. Returns how many files went and
/// how many bytes they held. Other files in the folder stay.
pub fn clear(dir: &Path) -> (usize, u64) {
    let (mut files, mut bytes) = (0, 0);
    for e in std::fs::read_dir(dir).into_iter().flatten().filter_map(|e| e.ok()) {
        let path = e.path();
        let ours = path.extension().is_some_and(|x| {
            x == "alcc"
                || x == "alci"
                || x == WORKSPACE_EXTENSION
                || x == crate::baseline_cache::EXTENSION
                || x.to_string_lossy().starts_with("tmp")
        }) || path
            .file_name()
            .is_some_and(|n| n.to_string_lossy().starts_with('.') && n.to_string_lossy().contains(".tmp-"));
        if ours {
            let len = e.metadata().map(|m| m.len()).unwrap_or(0);
            if std::fs::remove_file(&path).is_ok() {
                files += 1;
                bytes += len;
            }
        }
    }
    (files, bytes)
}

/// The entry files in `dir` and their sizes.
pub fn list(dir: &Path) -> Vec<(PathBuf, u64)> {
    let Ok(entries) = std::fs::read_dir(dir) else {
        return Vec::new();
    };
    let mut out: Vec<(PathBuf, u64)> = entries
        .filter_map(|e| e.ok())
        .filter(|e| e.path().extension().is_some_and(|x| x == "alcc"))
        .map(|e| (e.path(), e.metadata().map(|m| m.len()).unwrap_or(0)))
        .collect();
    out.sort();
    out
}

/// The layers for the dependency `apps` (in [`dependency_order`]): the files in the cache folder,
/// or built now and saved. A file that cannot be used is reported in the notes and replaced. With
/// `cc.require` a missing or unusable file is an error.
pub fn open_or_build(
    cc: &CompileCache,
    apps: &[AppSource],
    manifests: &[crate::runtime::Manifest],
    target: Option<&al_version::Target>,
) -> Result<(Layers, CacheReport), String> {
    let refs: Vec<&AppSource> = apps.iter().collect();
    let order = dependency_order(&refs, manifests);
    let mut apps: Vec<AppSource> = order.iter().map(|&i| apps[i].clone()).collect();
    let manifests: Vec<crate::runtime::Manifest> = order
        .iter()
        .map(|&i| manifests.get(i).cloned().unwrap_or_default())
        .collect();
    open_or_build_with(cc, &mut apps, &manifests, target, &[], &mut |_| {})
}

/// [`open_or_build`] with the identities of [`key_with`], for apps that are already in
/// [`dependency_order`]. `prepare` is called with the apps just before a layer is built, which
/// needs their text: a caller that left it unread reads it then. A hit never calls it.
pub fn open_or_build_with(
    cc: &CompileCache,
    apps: &mut [AppSource],
    manifests: &[crate::runtime::Manifest],
    target: Option<&al_version::Target>,
    identities: &[Option<[u8; 32]>],
    prepare: &mut dyn FnMut(&mut [AppSource]),
) -> Result<(Layers, CacheReport), String> {
    open_or_build_mode(
        cc,
        apps,
        manifests,
        target,
        identities,
        prepare,
        std::env::var_os(LAYER_BY_LAYER).is_some_and(|v| v == "1"),
    )
}

/// The off switch of the one-load build (ADR-022 amendment 2026-10-27, owner decision 3): `=1` builds each missing
/// layer above the first on a workspace of its own, loading the apps of the layers below again.
pub const LAYER_BY_LAYER: &str = "ALRUNNER_LAYER_BY_LAYER";

/// [`open_or_build_with`] with the way the layers above the first are built given: `layer_by_layer` loads the apps
/// below each layer again (the build before the amendment of 2026-10-27), otherwise all missing layers of the run
/// are built on one workspace that grows by each layer's apps. Both give the same files, byte for byte.
#[allow(clippy::too_many_arguments)]
pub fn open_or_build_mode(
    cc: &CompileCache,
    apps: &mut [AppSource],
    manifests: &[crate::runtime::Manifest],
    target: Option<&al_version::Target>,
    identities: &[Option<[u8; 32]>],
    prepare: &mut dyn FnMut(&mut [AppSource]),
    layer_by_layer: bool,
) -> Result<(Layers, CacheReport), String> {
    let opened = std::time::Instant::now();
    // Every app here is a dependency app; the key and the compile of each layer take their runtimes.
    let target = target.map(|t| crate::runtime::with_dependency_runtimes(t, apps.iter().zip(manifests)));
    let target = target.as_ref();
    let planned = {
        let dep_refs: Vec<&AppSource> = apps.iter().collect();
        layer_keys(&dep_refs, manifests, target, identities, &cc.country)
    };
    let mut report = CacheReport::default();
    let mut entries: Vec<Option<Entry>> = Vec::new();
    for (range, key) in &planned {
        let file = cc.dir.join(key.file_name());
        // `--rebuild-compile-cache`: nothing is read; the layers are built and written again.
        let found = match if cc.rebuild { Ok(None) } else { read_entry(&cc.dir, key) } {
            Ok(Some((e, _))) => Some(e),
            Ok(None) => None,
            Err(note) => {
                eprintln!("compile cache: {note}");
                report.notes.push(note);
                None
            }
        };
        report.layers.push(LayerReport {
            file,
            apps: apps[range.clone()].iter().map(|a| a.name.clone()).collect(),
            hit: found.is_some(),
            bytes: found.as_ref().map_or(0, Entry::size),
            ..Default::default()
        });
        entries.push(found);
    }
    report.open = opened.elapsed();
    report.hit = entries.iter().all(Option::is_some);
    if !report.hit {
        if cc.require {
            let missing: Vec<String> = report
                .layers
                .iter()
                .filter(|l| !l.hit)
                .map(|l| l.file.display().to_string())
                .collect();
            return Err(format!(
                "--require-compile-cache: there is no usable entry {}{}",
                missing.join(", "),
                report.notes.iter().map(|n| format!(" ({n})")).collect::<String>()
            ));
        }
        eprintln!(
            "compile cache: building {} of {} layers of the {} dependency apps once ({})",
            report.layers.iter().filter(|l| !l.hit).count(),
            report.layers.len(),
            apps.len(),
            report
                .layers
                .iter()
                .filter(|l| !l.hit)
                .map(|l| l.apps.join(" + "))
                .collect::<Vec<_>>()
                .join("; ")
        );
        prepare(apps);
        // The workspace the layers above the first are built on, once one is (ADR-022 amendment 2026-10-27).
        let mut builder: Option<al_sema::lower::LayerBuilder> = None;
        for (li, (range, key)) in planned.iter().enumerate() {
            if entries[li].is_some() {
                continue;
            }
            al_sema::halt::check(); // A hard memory limit stops the build between layers too (`al_sema::halt`).
            let started = std::time::Instant::now();
            let layer = {
                let below: Vec<&dyn LayerSource> = entries[..li]
                    .iter()
                    .map(|e| e.as_ref().expect("the layers below are built") as &dyn LayerSource)
                    .collect();
                let stack = Stack::new(below).map_err(|e| format!("the layers below do not fit: {e}"))?;
                if range.start == 0 || layer_by_layer {
                    if range.start > 0 {
                        report.layer_files_loaded += apps[..range.end].iter().map(|a| a.files.len()).sum::<usize>();
                    }
                    lower_one_layer(apps, manifests, range, target, &stack)?
                } else {
                    let grown = builder.as_mut().is_some_and(|b| {
                        let from = b.apps();
                        b.append(
                            apps[from..range.end].to_vec(),
                            &app_symbols(&manifests[from..range.end]),
                            &Default::default(),
                        )
                        .is_ok()
                    });
                    if !grown {
                        // No workspace yet, or one that cannot grow to equal a fresh load: load the apps up to this
                        // layer.
                        report.layer_files_loaded += builder.as_ref().map_or(0, |b| b.loaded_files());
                        builder = Some(al_sema::lower::LayerBuilder::new(
                            apps[..range.end].to_vec(),
                            &app_symbols(&manifests[..range.end]),
                            &Default::default(),
                            target,
                        ));
                    }
                    let b = builder.as_ref().expect("a workspace was loaded");
                    b.lower(range.start, &stack)?
                }
            };
            al_sema::halt::check();
            // The layers above the first compress with its dictionary: training one takes most of
            // the time of a small layer, and the blocks are the same kind of data.
            let bytes = match entries.first().and_then(Option::as_ref).filter(|_| li > 0) {
                Some(first) => al_cache::build_layer_with_dictionary(&layer, key, first.dictionary()),
                None => al_cache::build_layer(&layer, key),
            };
            if let Err(e) = write_entry(&cc.dir, key, &bytes) {
                let note = format!("the entry was not saved: {e}");
                eprintln!("compile cache: {note}");
                report.notes.push(note);
            }
            let l = &mut report.layers[li];
            l.bytes = bytes.len();
            l.built = true;
            entries[li] =
                Some(Entry::open(bytes, key).map_err(|e| format!("a fresh compile cache entry does not open: {e}"))?);
            report.layers[li].build = started.elapsed();
        }
        report.layer_files_loaded += builder.as_ref().map_or(0, |b| b.loaded_files());
        report.built = true;
        report.build = report.layers.iter().map(|l| l.build).sum();
    }
    let keep: Vec<PathBuf> = report.layers.iter().map(|l| l.file.clone()).collect();
    for f in &keep {
        if report.layers.iter().any(|l| &l.file == f && l.hit) {
            touch(f);
        }
    }
    if report.built {
        prune(&cc.dir, &keep);
    }
    report.bytes = report.layers.iter().map(|l| l.bytes).sum();
    report.file = keep.last().cloned().unwrap_or_default();
    let layers = Layers {
        entries: entries
            .into_iter()
            .map(|e| std::sync::Arc::new(e.expect("every layer is open")))
            .collect(),
    };
    if let Err(why) = layers.stack() {
        // Layers made for each other by their keys always fit; this is a defect. Drop the files so
        // that the next run builds them again.
        for f in &keep {
            let _ = std::fs::remove_file(f);
        }
        return Err(format!(
            "the compile cache layers do not fit each other ({why}); the files are removed"
        ));
    }
    Ok((layers, report))
}

/// Compiles the layer of `apps[range]` on top of `below` (the layers under it), whose apps are
/// `apps[..range.start]`.
fn lower_one_layer(
    apps: &[AppSource],
    manifests: &[crate::runtime::Manifest],
    range: &std::ops::Range<usize>,
    target: Option<&al_version::Target>,
    below: &Stack<'_>,
) -> Result<DepLayer, String> {
    if range.start == 0 {
        let set = al_sema::lower::lower_for_cache_with(
            apps[range.clone()].to_vec(),
            &app_symbols(&manifests[range.clone()]),
            &Default::default(),
            target,
        );
        return Ok(DepLayer::whole(set));
    }
    al_sema::lower::lower_layer_with(
        apps[..range.end].to_vec(),
        range.start,
        &app_symbols(&manifests[..range.end]),
        &Default::default(),
        target,
        below,
    )
}

/// The index entry of the dependency apps: what the scan of their sources found (`al_cache::index`).
/// Its key is the key of the apps without a target: the scan depends on the sources, the preprocessor
/// symbols and the compiler, not on the BC version.
pub fn index_key(apps: &[&AppSource], manifests: &[crate::runtime::Manifest], identities: &[Option<[u8; 32]>]) -> Key {
    key_with(apps, manifests, None, identities)
}

/// Reads the index for `key` from `dir`: `None` when there is no file or it cannot be used (damaged,
/// cut, made for other inputs; such a file is removed). The run scans the sources instead.
pub fn read_index(dir: &Path, key: &Key) -> Option<Vec<Vec<al_sema::FileIndex>>> {
    let path = dir.join(al_cache::index_file_name(key));
    let bytes = std::fs::read(&path).ok()?;
    match al_cache::open_index(&bytes, key) {
        Ok(index) => {
            touch(&path);
            Some(index)
        }
        Err(e) => {
            eprintln!("compile cache: {} ignored and removed: {e}", path.display());
            let _ = std::fs::remove_file(&path);
            None
        }
    }
}

/// Writes the index for `key` (a temporary file, then a rename). Best effort: a run that cannot
/// save it is not worse off than before.
pub fn write_index(dir: &Path, key: &Key, index: &[Vec<al_sema::FileIndex>]) {
    let bytes = al_cache::build_index(key, index);
    let _ = std::fs::create_dir_all(dir);
    let path = dir.join(al_cache::index_file_name(key));
    static COUNTER: std::sync::atomic::AtomicU64 = std::sync::atomic::AtomicU64::new(0);
    let tmp = dir.join(format!(
        ".{}.tmp-{}-{}",
        al_cache::index_file_name(key),
        std::process::id(),
        COUNTER.fetch_add(1, std::sync::atomic::Ordering::Relaxed)
    ));
    if std::fs::write(&tmp, bytes)
        .and_then(|()| std::fs::rename(&tmp, &path))
        .is_err()
    {
        let _ = std::fs::remove_file(&tmp);
    } else {
        prune(dir, &[path]);
    }
}

/// The extension of a workspace layer entry (ADR-022 amendment 2026-11-15, decision 8).
pub const WORKSPACE_EXTENSION: &str = "alcw";

/// The bytes of the workspace layer entry `name` in `dir`, touched as used (decision 8). `Ok(None)`: there is none.
pub fn read_workspace_entry(dir: &Path, name: &str) -> Result<Option<(Vec<u8>, PathBuf)>, String> {
    let path = dir.join(name);
    match std::fs::read(&path) {
        Ok(b) => {
            touch(&path);
            Ok(Some((b, path)))
        }
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => Ok(None),
        Err(e) => Err(format!("{}: {e}", path.display())),
    }
}

/// Removes an entry that cannot be used. Best effort: a reader that finds it gone treats it as a miss.
pub fn remove_entry(path: &Path) {
    let _ = std::fs::remove_file(path);
}

/// The workspace layer entries in `dir` and their sizes.
pub fn list_workspace(dir: &Path) -> Vec<(PathBuf, u64)> {
    let Ok(entries) = std::fs::read_dir(dir) else {
        return Vec::new();
    };
    let mut out: Vec<(PathBuf, u64)> = entries
        .filter_map(|e| e.ok())
        .filter(|e| e.path().extension().is_some_and(|x| x == WORKSPACE_EXTENSION))
        .map(|e| (e.path(), e.metadata().map(|m| m.len()).unwrap_or(0)))
        .collect();
    out.sort();
    out
}

#[cfg(test)]
mod build_identity_tests {
    use super::*;

    fn unreadable() -> std::io::Result<[u8; 32]> {
        Err(std::io::Error::new(
            std::io::ErrorKind::NotFound,
            "No such file or directory",
        ))
    }

    // Two builds that cannot read their executable never share a value: each process has its own, so neither reads
    // what the other wrote.
    #[test]
    fn without_the_executable_two_processes_never_share_a_build_hash() {
        assert_ne!(build_identity(unreadable(), 1), build_identity(unreadable(), 2));
    }

    #[test]
    fn with_the_executable_the_build_hash_is_the_hash_of_its_bytes() {
        let bytes = b"an executable".to_vec();
        assert_eq!(
            build_identity(Ok(hash_build_bytes(&bytes)), 1),
            hash_build_bytes(&bytes)
        );
        assert_eq!(
            build_identity(Ok(hash_build_bytes(&bytes)), 2),
            hash_build_bytes(&bytes)
        );
    }

    // Issue 8691: the file at the path is replaced after the process started (an upgrade); the identity stays the
    // one of the file that was opened at start.
    #[test]
    fn a_pinned_executable_keeps_its_identity_when_the_file_at_its_path_is_replaced() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("alrunner");
        std::fs::write(&path, b"old build").unwrap();
        let pinned = std::fs::File::open(&path).and_then(PinnedFile::new);
        let new = dir.path().join("alrunner.new");
        std::fs::write(&new, b"new build, longer").unwrap();
        std::fs::rename(&new, &path).unwrap();
        assert_eq!(build_identity(hash_pinned(&pinned), 1), hash_build_bytes(b"old build"));
    }

    // An overwrite in place (cp onto the file) changes the file the handle holds: no hash of the new bytes.
    #[test]
    fn a_pinned_executable_overwritten_in_place_gives_no_build_bytes() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("alrunner");
        std::fs::write(&path, b"old build").unwrap();
        let pinned = std::fs::File::open(&path).and_then(PinnedFile::new);
        std::fs::write(&path, b"new build, longer").unwrap();
        let hash = hash_pinned(&pinned);
        assert!(hash.is_err());
        let a = build_identity(hash, 1);
        assert_ne!(a, hash_build_bytes(b"new build, longer"));
        assert_ne!(a, build_identity(hash_pinned(&pinned), 2));
    }

    // Issue 8811: an overwrite in place with the same size that keeps the modification time (`cp -p` of a build of the
    // same length) still changes the file the handle holds: no hash of the new bytes. Unix only: the stamp has no status
    // change time elsewhere, by design.
    #[cfg(unix)]
    #[test]
    fn a_same_size_overwrite_in_place_that_keeps_the_mtime_gives_no_build_bytes() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("alrunner");
        std::fs::write(&path, b"old build").unwrap();
        let before = std::fs::metadata(&path).unwrap().modified().unwrap();
        let pinned = std::fs::File::open(&path).and_then(PinnedFile::new);
        std::thread::sleep(Duration::from_millis(20));
        std::fs::write(&path, b"new build").unwrap();
        std::fs::File::options()
            .write(true)
            .open(&path)
            .unwrap()
            .set_modified(before)
            .unwrap();
        assert_eq!(std::fs::metadata(&path).unwrap().modified().unwrap(), before);
        assert!(hash_pinned(&pinned).is_err());
    }

    // The same size and a new modification time: no hash of the new bytes.
    #[test]
    fn a_same_size_overwrite_in_place_with_a_new_mtime_gives_no_build_bytes() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("alrunner");
        std::fs::write(&path, b"old build").unwrap();
        let pinned = std::fs::File::open(&path).and_then(PinnedFile::new);
        std::thread::sleep(Duration::from_millis(20));
        std::fs::write(&path, b"new build").unwrap();
        assert!(hash_pinned(&pinned).is_err());
    }

    // Issue 9575: the pinned handle is one `File` that every caller shares, and the test threads read it at the same
    // time (`runtime_build` in other tests). Each hash reads all bytes, whatever the other threads do meanwhile.
    #[test]
    fn concurrent_reads_of_one_pinned_file_each_get_all_bytes() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("alrunner");
        // Three chunks, the last one short.
        let build: Vec<u8> = (0..(2 * BUILD_HASH_CHUNK + 1000) as u32).map(|i| i as u8).collect();
        std::fs::write(&path, &build).unwrap();
        let want = hash_build_bytes(&build);
        let pinned = std::fs::File::open(&path).and_then(PinnedFile::new);
        std::thread::scope(|s| {
            for _ in 0..8 {
                s.spawn(|| {
                    for _ in 0..50 {
                        assert_eq!(hash_pinned(&pinned).unwrap(), want, "a read lost bytes");
                    }
                });
            }
        });
    }

    // A file of no bytes has no chunks: the hash of the length alone, as for the bytes in memory.
    #[test]
    fn an_empty_pinned_file_hashes_like_no_bytes() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("alrunner");
        std::fs::write(&path, b"").unwrap();
        let pinned = std::fs::File::open(&path).and_then(PinnedFile::new);
        assert_eq!(hash_pinned(&pinned).unwrap(), hash_build_bytes(&[]));
    }

    #[test]
    fn the_pinned_running_executable_reads_the_test_binary() {
        let hash = hash_pinned(pin_running_executable()).expect("the test binary reads itself");
        assert_eq!(
            hash,
            hash_build_bytes(&std::fs::read(std::env::current_exe().unwrap()).unwrap())
        );
    }
}
