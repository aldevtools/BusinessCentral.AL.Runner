//! The artifact cache (ADR-013 decision 3): downloaded entries of Microsoft's artifacts, outside the
//! repository.
//!
//! ```text
//! <root>/artifacts/<build>/platform.tail        last bytes of the artifact: central directory + end record
//!                         /platform.tail.json   {build, url, total, length, crc}
//!                         /apps/<file>          one entry exactly as Microsoft ships it
//!                         /apps/<file>.json     {build, entry, url, size, crc}  (what was downloaded)
//!                         /service/<file>       a service-tier file read from the platform artifact (`service_tier`)
//!                         /packages/<file>      a RapidStart package of the platform artifact (`test_apps`)
//!                         /country-<cc>/platform.tail(.json)   the same, of the artifact of country <cc>
//!                         /country-<cc>/apps/<file>(.json)     a Microsoft app of country <cc>
//! <root>/artifacts/render-extras/<package>.<version>/<file>   a nuget piece of the render process (`render_set`)
//! ```
//!
//! A cached build of a run of country `w1` has `platform.tail` and a recorded app in `apps/`; of another country `cc`,
//! `country-<cc>/platform.tail` and a recorded app in `country-<cc>/apps/` or `apps/` (`Store::list_builds`). The
//! central directory alone, `service/` and `packages/` do not make a cached build (issue 8977): no app of the build was
//! used, and offline it has none to give.
//!
//! A cached entry is trusted only when its sidecar exists and the file still has the recorded size
//! and CRC-32. The sidecar also keeps the file's size and modification time at its last check
//! (`checked`); while both are unchanged the file is not read again. Writes go to a temporary name
//! and are renamed, so two processes filling the same cache never see a half-written file.
//!
//! Entry points: `cache_root`, `cache_root_from_env`, `Store`, `BuildDir`.

use crate::build::BuildId;
use std::path::{Path, PathBuf};

/// Where the cache lives, first match wins: `--cache-dir`, `ALRUNNER_CACHE` (ADR-016),
/// `AL_RUNTIME_CACHE` (the name ADR-013 first drafted), `AL_RUNNER_CACHE_ROOT` plus `v3`
/// (AL Runner v2's variable; v3 keeps its data in a subfolder, ADR-016), and `~/.cache/al-runtime`. Always
/// absolute ([`from_start_dir`]).
pub fn cache_root(flag: Option<&Path>, env: &dyn Fn(&str) -> Option<String>) -> PathBuf {
    chosen_cache_root(flag, env)
        .or_else(|| default_cache_root(env))
        .unwrap_or_else(|| from_start_dir(PathBuf::from(".cache").join("al-runtime")))
}

/// A path the user or the environment gave, read against the folder the runner was started in (issue 10190). A child
/// process that starts in a working folder of its own (the .NET helper) would read a relative one against that folder.
/// An empty path stays as it is.
pub fn from_start_dir(path: PathBuf) -> PathBuf {
    std::path::absolute(&path).unwrap_or(path)
}

/// The cache root the user chose: `--cache-dir` or one of the cache variables of [`cache_root`]; `None` when
/// neither is given. Absolute, as [`cache_root`].
pub fn chosen_cache_root(flag: Option<&Path>, env: &dyn Fn(&str) -> Option<String>) -> Option<PathBuf> {
    let var = |k: &str| env(k).filter(|v| !v.trim().is_empty());
    flag.map(Path::to_path_buf)
        .or_else(|| {
            var("ALRUNNER_CACHE")
                .or_else(|| var("AL_RUNTIME_CACHE"))
                .map(PathBuf::from)
        })
        .or_else(|| var("AL_RUNNER_CACHE_ROOT").map(|v| PathBuf::from(v).join("v3")))
        .map(from_start_dir)
}

/// The default cache root of [`cache_root`]: `$XDG_CACHE_HOME/al-runtime`, else `.cache/al-runtime` under `HOME`
/// or, on Windows, which sets no `HOME`, `USERPROFILE`. `None` when none of the three is set.
pub fn default_cache_root(env: &dyn Fn(&str) -> Option<String>) -> Option<PathBuf> {
    let var = |k: &str| env(k).filter(|v| !v.trim().is_empty());
    let base = var("XDG_CACHE_HOME").map(PathBuf::from).or_else(|| {
        var("HOME")
            .or_else(|| var("USERPROFILE"))
            .map(|h| PathBuf::from(h).join(".cache"))
    })?;
    Some(from_start_dir(base.join("al-runtime")))
}

/// `cache_root` over the process environment.
pub fn cache_root_from_env(flag: Option<&Path>) -> PathBuf {
    cache_root(flag, &|k| std::env::var(k).ok())
}

/// BcContainerHelper's artifact folder, when one exists: the first of [`bcartifacts_candidates`] that is a folder
/// (`~/.bcartifacts.cache/sandbox`, then on Windows `C:\bcartifacts.cache\sandbox`). The artifacts there are
/// extracted: `<build>/platform/Applications/**` holds the same files as the platform archive the feed serves.
pub fn bcartifacts_sandbox(env: &dyn Fn(&str) -> Option<String>) -> Option<PathBuf> {
    bcartifacts_candidates(env, cfg!(windows))
        .into_iter()
        .find(|d| d.is_dir())
}

/// The folders BcContainerHelper keeps extracted artifacts in, in the order al-runner looks: `~/.bcartifacts.cache/
/// sandbox` (HOME, else USERPROFILE), then, on Windows, `C:\bcartifacts.cache\sandbox`, BcContainerHelper's default
/// `bcartifactsCacheFolder` there (al-runner issue 5590).
pub fn bcartifacts_candidates(env: &dyn Fn(&str) -> Option<String>, windows: bool) -> Vec<PathBuf> {
    let mut v = Vec::new();
    if let Some(home) = env("HOME")
        .or_else(|| env("USERPROFILE"))
        .filter(|v| !v.trim().is_empty())
    {
        v.push(PathBuf::from(home).join(".bcartifacts.cache").join("sandbox"));
    }
    if windows {
        v.push(PathBuf::from(r"C:\bcartifacts.cache").join("sandbox"));
    }
    v
}

/// [`bcartifacts_sandbox`] over the process environment.
pub fn bcartifacts_sandbox_from_env() -> Option<PathBuf> {
    bcartifacts_sandbox(&|k| std::env::var(k).ok())
}

/// The builds of a folder of extracted artifacts (`<root>/<build>/platform`).
pub fn local_builds(root: &Path) -> Vec<BuildId> {
    local_builds_for(root, "w1")
}

/// [`local_builds`] that also have the folder of `country` (`<root>/<build>/<country>`), unless the
/// country is `w1`: the platform artifact serves that one.
pub fn local_builds_for(root: &Path, country: &str) -> Vec<BuildId> {
    let Ok(rd) = std::fs::read_dir(root) else {
        return Vec::new();
    };
    let w1 = crate::artifact::is_w1(country);
    let mut out: Vec<BuildId> = rd
        .filter_map(|e| e.ok())
        .filter(|e| e.path().join("platform").is_dir())
        .filter(|e| w1 || e.path().join(country.to_ascii_lowercase()).is_dir())
        .filter_map(|e| BuildId::parse(&e.file_name().to_string_lossy()).ok())
        .collect();
    out.sort();
    out
}

/// The files of an extracted platform artifact that can hold a Microsoft app: everything under
/// `Applications` and `ModernDev` (the platform's `System.app`), as (entry name as the archive
/// would spell it, path). The rest of the artifact (service tier, web client) is not walked.
pub fn local_platform_files(root: &Path, build: &BuildId) -> Vec<(String, PathBuf)> {
    let platform = root.join(build.as_str()).join("platform");
    let mut out = Vec::new();
    for top in ["Applications", "ModernDev"] {
        let mut stack = vec![platform.join(top)];
        while let Some(d) = stack.pop() {
            let Ok(rd) = std::fs::read_dir(&d) else { continue };
            for e in rd.filter_map(|e| e.ok()) {
                let p = e.path();
                if p.is_dir() {
                    stack.push(p);
                } else if let Ok(rel) = p.strip_prefix(&platform) {
                    out.push((rel.to_string_lossy().replace('\\', "/"), p));
                }
            }
        }
    }
    out.sort();
    out
}

/// The files of an extracted country artifact that hold that country's Microsoft apps:
/// `<root>/<build>/<country>/Applications.<COUNTRY>/*`, as (entry name as the archive would spell it,
/// path). Empty when the folder is not there.
pub fn local_country_files(root: &Path, build: &BuildId, country: &str) -> Vec<(String, PathBuf)> {
    let folder = crate::artifact::applications_folder(country);
    let dir = root
        .join(build.as_str())
        .join(country.to_ascii_lowercase())
        .join(&folder);
    let Ok(rd) = std::fs::read_dir(&dir) else {
        return Vec::new();
    };
    let mut out: Vec<(String, PathBuf)> = rd
        .filter_map(|e| e.ok().map(|e| e.path()))
        .filter(|p| p.is_file())
        .filter_map(|p| Some((format!("{folder}/{}", p.file_name()?.to_string_lossy()), p)))
        .collect();
    out.sort();
    out
}

/// The compiled packages of an extracted country artifact: `<root>/<build>/<country>/Extensions/*.app`, as (entry
/// name as the archive would spell it, path). Empty when the folder is not there.
pub fn local_country_extensions(root: &Path, build: &BuildId, country: &str) -> Vec<(String, PathBuf)> {
    let dir = root
        .join(build.as_str())
        .join(country.to_ascii_lowercase())
        .join("Extensions");
    let Ok(rd) = std::fs::read_dir(&dir) else {
        return Vec::new();
    };
    let mut out: Vec<(String, PathBuf)> = rd
        .filter_map(|e| e.ok().map(|e| e.path()))
        .filter(|p| p.is_file())
        .filter_map(|p| Some((format!("Extensions/{}", p.file_name()?.to_string_lossy()), p)))
        .filter(|(n, _)| n.to_ascii_lowercase().ends_with(".app"))
        .collect();
    out.sort();
    out
}

pub struct Store {
    artifacts: PathBuf,
}

impl Store {
    pub fn new(root: &Path) -> Store {
        Store {
            artifacts: root.join("artifacts"),
        }
    }

    pub fn dir(&self) -> &Path {
        &self.artifacts
    }

    /// The cached builds of a run of `country`, the builds its Microsoft apps are taken from first (the rule is stated in
    /// the module header): for `w1`, a saved central directory of the platform artifact and a recorded app in `apps/`;
    /// for another country, a saved central directory of that country's artifact and a recorded app in
    /// `country-<country>/apps/` or `apps/`. Directories that are not named like a build are not listed.
    pub fn list_builds(&self, country: &str) -> Vec<BuildId> {
        let Ok(rd) = std::fs::read_dir(&self.artifacts) else {
            return Vec::new();
        };
        let mut out: Vec<BuildId> = rd
            .filter_map(|e| BuildId::parse(&e.ok()?.file_name().to_string_lossy()).ok())
            .filter(|b| self.is_cached_build(b, country))
            .collect();
        out.sort();
        out
    }

    /// Whether `b` is a cached build of a run of `country` ([`Store::list_builds`]). Issue 8977: the central directory
    /// alone (what the service tier or a listing of test apps saves) is not one, and neither is a folder whose apps a run
    /// of that country does not read.
    fn is_cached_build(&self, b: &BuildId, country: &str) -> bool {
        let platform = self.build(b);
        if crate::artifact::is_w1(country) {
            return platform.has_tail() && platform.records_an_app();
        }
        let own = self.country_build(b, country);
        own.has_tail() && (own.records_an_app() || platform.records_an_app())
    }

    pub fn build(&self, b: &BuildId) -> BuildDir {
        BuildDir {
            dir: self.artifacts.join(b.as_str()),
            build: b.clone(),
        }
    }

    /// Where the Microsoft apps of a country other than `w1` are cached: a folder of their own
    /// (`<build>/country-<country>/`), because they have the file names of the platform's apps
    /// (`Base Application.Source.zip`) and other contents. It keeps the country artifact's central
    /// directory under the same file names a build folder uses for the platform's.
    pub fn country_build(&self, b: &BuildId, country: &str) -> BuildDir {
        BuildDir {
            dir: self
                .artifacts
                .join(b.as_str())
                .join(format!("country-{}", country.to_ascii_lowercase())),
            build: b.clone(),
        }
    }
}

pub struct BuildDir {
    dir: PathBuf,
    build: BuildId,
}

/// What the sidecar of a cached entry records.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Recorded {
    pub entry: String,
    pub size: u64,
    pub crc: u32,
}

/// Writes `bytes` to `path` under a temporary name and renames it, so no reader sees a half-written file.
pub(crate) fn write_atomic(path: &Path, bytes: &[u8]) -> Result<(), String> {
    let parent = path.parent().ok_or("no parent directory")?;
    std::fs::create_dir_all(parent).map_err(|e| format!("{}: {e}", parent.display()))?;
    let tmp = path.with_extension(format!("tmp{}", std::process::id()));
    std::fs::write(&tmp, bytes).map_err(|e| format!("{}: {e}", tmp.display()))?;
    std::fs::rename(&tmp, path).map_err(|e| format!("{}: {e}", path.display()))
}

/// A file name for an archive entry: its last path segment, made safe. `Applications/X/Y.Source.zip`
/// is stored as `Y.Source.zip`.
fn file_name_of(entry: &str) -> String {
    let base = entry.rsplit('/').next().unwrap_or(entry);
    let safe: String = base
        .chars()
        .map(|c| {
            if c.is_control() || matches!(c, '\\' | ':' | '*' | '?' | '"' | '<' | '>' | '|') {
                '_'
            } else {
                c
            }
        })
        .collect();
    if safe.is_empty() || safe == "." || safe == ".." {
        "entry".to_string()
    } else {
        safe
    }
}

impl BuildDir {
    pub fn path(&self) -> &Path {
        &self.dir
    }

    /// The directory of cached entries; a search directory for the dependency pool.
    pub fn apps_dir(&self) -> PathBuf {
        self.dir.join("apps")
    }

    /// Whether `apps/` holds a file with its record (what [`BuildDir::put_entry`] writes). Whether the file is intact is
    /// checked when the apps are read ([`BuildDir::verify`]).
    fn records_an_app(&self) -> bool {
        std::fs::read_dir(self.apps_dir()).is_ok_and(|rd| {
            rd.flatten()
                .map(|e| e.path())
                .any(|p| is_entry_file(&p) && sidecar(&p).is_file())
        })
    }

    /// Whether the artifact's central directory is saved ([`BuildDir::save_tail`]).
    pub fn has_tail(&self) -> bool {
        self.tail_path().is_file()
    }

    fn tail_path(&self) -> PathBuf {
        self.dir.join("platform.tail")
    }

    pub fn save_tail(&self, url: &str, total: u64, tail: &[u8]) -> Result<(), String> {
        let meta = serde_json::json!({
            "build": self.build.as_str(), "url": url, "total": total,
            "length": tail.len(), "crc": crc32fast::hash(tail),
        });
        write_atomic(&self.tail_path(), tail)?;
        write_atomic(&self.dir.join("platform.tail.json"), meta.to_string().as_bytes())
    }

    /// The saved central directory, or `None` when absent or damaged (it is fetched again then).
    pub fn load_tail(&self) -> Option<(u64, Vec<u8>)> {
        let meta: serde_json::Value =
            serde_json::from_slice(&std::fs::read(self.dir.join("platform.tail.json")).ok()?).ok()?;
        let tail = std::fs::read(self.tail_path()).ok()?;
        let ok =
            meta["length"].as_u64()? == tail.len() as u64 && meta["crc"].as_u64()? == crc32fast::hash(&tail) as u64;
        ok.then(|| (meta["total"].as_u64().unwrap_or(0), tail))
    }

    /// Saves one entry's bytes (already inflated and CRC-checked by the caller) and records them.
    pub fn put_entry(&self, entry: &str, url: &str, bytes: &[u8]) -> Result<PathBuf, String> {
        self.put_entry_in("apps", entry, url, bytes)
    }

    /// [`BuildDir::put_entry`] into another folder of the build: a file that is not an app (the RapidStart package)
    /// stays out of the folder the dependency pool searches.
    pub fn put_entry_in(&self, folder: &str, entry: &str, url: &str, bytes: &[u8]) -> Result<PathBuf, String> {
        let name = file_name_of(entry);
        let path = self.dir.join(folder).join(&name);
        let crc = crc32fast::hash(bytes);
        let meta = serde_json::json!({
            "build": self.build.as_str(), "entry": entry, "url": url, "size": bytes.len(), "crc": crc,
        });
        // The file first, then its sidecar: a crash in between leaves a file nobody trusts.
        write_atomic(&path, bytes)?;
        let mut meta = meta;
        if let Some(stamp) = stamp_of(&path) {
            meta["checked"] = stamp;
        }
        write_atomic(&sidecar(&path), meta.to_string().as_bytes())?;
        Ok(path)
    }

    /// The cached copy of one archive entry, when it is there, intact and recorded as that entry.
    pub fn cached(&self, entry: &str) -> Option<PathBuf> {
        self.cached_in("apps", entry)
    }

    /// [`BuildDir::cached`] in another folder of the build (`packages` for the RapidStart package).
    pub fn cached_in(&self, folder: &str, entry: &str) -> Option<PathBuf> {
        let path = self.dir.join(folder).join(file_name_of(entry));
        let r = self.check(&path).ok()?;
        (r.entry == entry).then_some(path)
    }

    /// The entries that are cached and intact. Files that are damaged, or have no sidecar, are
    /// removed and named in the returned notes: the cache is ours, and a bad file would only be
    /// read as a package and fail later.
    pub fn verify(&self) -> (Vec<Recorded>, Vec<String>) {
        let mut ok = Vec::new();
        let mut notes = Vec::new();
        let Ok(rd) = std::fs::read_dir(self.apps_dir()) else {
            return (ok, notes);
        };
        let mut files: Vec<PathBuf> = rd
            .filter_map(|e| e.ok().map(|e| e.path()))
            .filter(|p| is_entry_file(p))
            .collect();
        files.sort();
        for f in files {
            match self.check(&f) {
                Ok(r) => ok.push(r),
                Err(why) => {
                    notes.push(format!("cache: removed {} ({why}); it is fetched again", f.display()));
                    let _ = std::fs::remove_file(&f);
                    let _ = std::fs::remove_file(sidecar(&f));
                }
            }
        }
        (ok, notes)
    }

    fn check(&self, file: &Path) -> Result<Recorded, String> {
        let meta: serde_json::Value = std::fs::read(sidecar(file))
            .map_err(|_| "no record of what was downloaded".to_string())
            .and_then(|b| serde_json::from_slice(&b).map_err(|e| format!("unreadable record: {e}")))?;
        let size = meta["size"].as_u64().ok_or("record has no size")?;
        let crc = meta["crc"].as_u64().ok_or("record has no CRC-32")?;
        // The CRC-32 runs when the file is new to the record or its size or modification time changed since the
        // last check (owner, 2026-10-27); an unchanged stamp is trusted without reading the file. The lazy package
        // reader still checks the CRC of each zip entry it reads.
        let stamp = stamp_of(file);
        let unchanged = stamp.is_some() && meta.get("checked") == stamp.as_ref() && stamp_size(&meta) == Some(size);
        if !unchanged {
            let bytes = std::fs::read(file).map_err(|e| e.to_string())?;
            if bytes.len() as u64 != size || crc32fast::hash(&bytes) as u64 != crc {
                return Err(format!(
                    "it no longer matches its recorded size {size} and CRC-32 {crc:08x}"
                ));
            }
            // Best effort: a record that cannot be written costs the next run one more CRC-32.
            if let Some(stamp) = stamp {
                let mut meta = meta.clone();
                meta["checked"] = stamp;
                let _ = write_atomic(&sidecar(file), meta.to_string().as_bytes());
            }
        }
        Ok(Recorded {
            entry: meta["entry"].as_str().unwrap_or_default().to_string(),
            size,
            crc: crc as u32,
        })
    }
}

/// The size and modification time of a file as a record keeps them (`{"len", "mtime_ns"}`); `None` when the file
/// system does not give a modification time after 1970.
fn stamp_of(file: &Path) -> Option<serde_json::Value> {
    let md = std::fs::metadata(file).ok()?;
    let ns = md
        .modified()
        .ok()?
        .duration_since(std::time::UNIX_EPOCH)
        .ok()?
        .as_nanos();
    Some(serde_json::json!({ "len": md.len(), "mtime_ns": u64::try_from(ns).ok()? }))
}

/// The size in a record's stamp.
fn stamp_size(meta: &serde_json::Value) -> Option<u64> {
    meta["checked"]["len"].as_u64()
}

/// A file of an entry folder that may be an entry: neither a record (`.json`) nor a file still being written.
fn is_entry_file(p: &Path) -> bool {
    p.extension().is_some_and(|x| x != "json") && !is_temp(p)
}

fn is_temp(p: &Path) -> bool {
    p.extension().is_some_and(|x| x.to_string_lossy().starts_with("tmp"))
}

fn sidecar(file: &Path) -> PathBuf {
    let mut n = file.as_os_str().to_owned();
    n.push(".json");
    PathBuf::from(n)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn bcartifacts_is_looked_for_under_home_then_on_windows_under_c() {
        // al-runner issue 5590: BcContainerHelper's default cache on Windows is C:\bcartifacts.cache.
        let env = |k: &str| (k == "USERPROFILE").then(|| r"C:\Users\me".to_string());
        let win = bcartifacts_candidates(&env, true);
        assert_eq!(
            win,
            vec![
                PathBuf::from(r"C:\Users\me").join(".bcartifacts.cache").join("sandbox"),
                PathBuf::from(r"C:\bcartifacts.cache").join("sandbox"),
            ]
        );
        let unix = bcartifacts_candidates(&|k| (k == "HOME").then(|| "/home/me".to_string()), false);
        assert_eq!(unix, vec![PathBuf::from("/home/me/.bcartifacts.cache/sandbox")]);
        assert_eq!(
            bcartifacts_candidates(&|_| None, true),
            vec![PathBuf::from(r"C:\bcartifacts.cache").join("sandbox")]
        );
    }

    fn env<'a>(pairs: &'a [(&'a str, &'a str)]) -> impl Fn(&str) -> Option<String> + 'a {
        move |k| pairs.iter().find(|(n, _)| *n == k).map(|(_, v)| v.to_string())
    }

    #[test]
    fn the_cache_root_follows_flag_then_alrunner_cache_then_the_older_names_then_home() {
        let e = env(&[
            ("ALRUNNER_CACHE", "/a"),
            ("AL_RUNTIME_CACHE", "/b"),
            ("AL_RUNNER_CACHE_ROOT", "/c"),
            ("HOME", "/h"),
        ]);
        assert_eq!(cache_root(Some(Path::new("/flag")), &e), PathBuf::from("/flag"));
        assert_eq!(cache_root(None, &e), PathBuf::from("/a"));
        let e = env(&[
            ("AL_RUNTIME_CACHE", "/b"),
            ("AL_RUNNER_CACHE_ROOT", "/c"),
            ("HOME", "/h"),
        ]);
        assert_eq!(cache_root(None, &e), PathBuf::from("/b"));
        // v2's variable: v3 writes in a subfolder, never into v2's own folders.
        let e = env(&[("AL_RUNNER_CACHE_ROOT", "/c"), ("HOME", "/h")]);
        assert_eq!(cache_root(None, &e), PathBuf::from("/c/v3"));
        let e = env(&[("HOME", "/h")]);
        assert_eq!(cache_root(None, &e), PathBuf::from("/h/.cache/al-runtime"));
        let e = env(&[("XDG_CACHE_HOME", "/x"), ("HOME", "/h")]);
        assert_eq!(cache_root(None, &e), PathBuf::from("/x/al-runtime"));
        // An empty variable is unset.
        let e = env(&[("ALRUNNER_CACHE", " "), ("HOME", "/h")]);
        assert_eq!(cache_root(None, &e), PathBuf::from("/h/.cache/al-runtime"));
    }

    /// Issue 10190: a cache root reaches child processes that start in another working folder (the .NET helper), so a
    /// relative one is read against the folder the runner was started in, here and nowhere later.
    #[test]
    fn a_relative_cache_root_is_read_against_the_start_folder() {
        let here = std::env::current_dir().unwrap();
        let none = env(&[]);
        assert_eq!(cache_root(Some(Path::new("c")), &none), here.join("c"));
        assert_eq!(cache_root(None, &none), here.join(".cache/al-runtime"));
        for var in [
            "ALRUNNER_CACHE",
            "AL_RUNTIME_CACHE",
            "XDG_CACHE_HOME",
            "HOME",
            "USERPROFILE",
        ] {
            let pairs = [(var, "rel")];
            let root = cache_root(None, &env(&pairs));
            assert!(root.starts_with(here.join("rel")), "{var}: {}", root.display());
        }
        let v2 = env(&[("AL_RUNNER_CACHE_ROOT", "c")]);
        assert_eq!(cache_root(None, &v2), here.join("c/v3"));
    }

    fn b(s: &str) -> BuildId {
        BuildId::parse(s).unwrap()
    }

    /// The cached builds of a country run (issue 8977, review round 1): the country artifact's central directory and a
    /// recorded app in the country's folder or the platform's. Each fact is flipped once.
    #[test]
    fn a_country_run_lists_a_build_with_its_country_directory_and_a_recorded_app_of_either_folder() {
        let root = tempfile::tempdir().unwrap();
        let store = Store::new(root.path());
        let id = b("27.5.46862.56249");
        let (platform, us) = (store.build(&id), store.country_build(&id, "US"));
        // A recorded country app without the country's central directory: no.
        us.put_entry("Applications.US/Base Application.Source.zip", "u", b"base")
            .unwrap();
        assert!(store.list_builds("us").is_empty());
        // With the platform's central directory instead: still no, that is not the country's.
        platform.save_tail("u", 100, b"tail").unwrap();
        assert!(store.list_builds("us").is_empty());
        // The country's central directory and its recorded app: yes, for that country only.
        us.save_tail("u", 100, b"tail").unwrap();
        assert_eq!(store.list_builds("us"), std::slice::from_ref(&id));
        assert_eq!(store.list_builds("US"), std::slice::from_ref(&id));
        assert!(store.list_builds("gb").is_empty());
        // A w1 run reads only `apps/`, which is empty.
        assert!(store.list_builds("w1").is_empty());
        assert!(store.list_builds("").is_empty());
        // The country's central directory and a recorded app in `apps/` only: yes.
        let other = b("27.5.46862.56250");
        let (p2, us2) = (store.build(&other), store.country_build(&other, "us"));
        us2.save_tail("u", 100, b"tail").unwrap();
        assert!(store.list_builds("us").iter().all(|x| x != &other));
        p2.put_entry("ModernDev/System.app", "u", b"sys").unwrap();
        assert_eq!(store.list_builds("us"), [id, other]);
    }

    #[test]
    fn only_builds_with_a_saved_directory_and_a_recorded_app_are_listed_and_the_layout_is_stable() {
        let root = tempfile::tempdir().unwrap();
        let store = Store::new(root.path());
        assert!(store.list_builds("w1").is_empty());
        let bd = store.build(&b("27.5.46862.56249"));
        bd.save_tail("https://x/27.5.46862.56249/platform", 100, b"tail-bytes")
            .unwrap();
        std::fs::create_dir_all(store.dir().join("not-a-build")).unwrap();
        std::fs::create_dir_all(store.dir().join("28.1.1.1")).unwrap(); // nothing saved in it
        // Issue 8977: a central directory without an app (what the service tier keeps) is no cached build.
        assert!(store.list_builds("w1").is_empty());
        bd.put_entry_in("service", "ServiceTier/x/Service/a.json", "u", b"{}")
            .unwrap();
        bd.put_entry_in("packages", "ConfigurationPackages/p.rapidstart", "u", b"p")
            .unwrap();
        assert!(store.list_builds("w1").is_empty());
        // A file without its record is no app either.
        std::fs::create_dir_all(bd.apps_dir()).unwrap();
        std::fs::write(bd.apps_dir().join("Loose.Source.zip"), b"x").unwrap();
        assert!(store.list_builds("w1").is_empty());
        bd.put_entry("Applications/A/Any.Source.zip", "u", b"app").unwrap();
        assert_eq!(store.list_builds("w1"), [b("27.5.46862.56249")]);
        // An app without the central directory is no cached build.
        store
            .build(&b("28.1.1.1"))
            .put_entry("Applications/A/Any.Source.zip", "u", b"app")
            .unwrap();
        assert_eq!(store.list_builds("w1"), [b("27.5.46862.56249")]);
        assert!(root.path().join("artifacts/27.5.46862.56249/platform.tail").is_file());
        assert!(
            root.path()
                .join("artifacts/27.5.46862.56249/platform.tail.json")
                .is_file()
        );
        assert_eq!(bd.load_tail(), Some((100, b"tail-bytes".to_vec())));
    }

    #[test]
    fn a_damaged_tail_is_not_trusted() {
        let root = tempfile::tempdir().unwrap();
        let bd = Store::new(root.path()).build(&b("27.5.1.1"));
        bd.save_tail("u", 10, b"abcdef").unwrap();
        std::fs::write(bd.path().join("platform.tail"), b"abcdeX").unwrap();
        assert_eq!(bd.load_tail(), None);
    }

    #[test]
    fn an_entry_is_stored_under_its_last_segment_with_a_record_of_size_and_crc() {
        let root = tempfile::tempdir().unwrap();
        let bd = Store::new(root.path()).build(&b("27.5.1.1"));
        let p = bd
            .put_entry("Applications/Lib/Any.Source.zip", "https://x/platform", b"zipbytes")
            .unwrap();
        assert_eq!(p, bd.apps_dir().join("Any.Source.zip"));
        let record: serde_json::Value =
            serde_json::from_slice(&std::fs::read(bd.apps_dir().join("Any.Source.zip.json")).unwrap()).unwrap();
        assert_eq!(record["build"], "27.5.1.1");
        assert_eq!(record["entry"], "Applications/Lib/Any.Source.zip");
        assert_eq!(record["size"], 8);
        assert_eq!(record["crc"], crc32fast::hash(b"zipbytes"));
        let (ok, notes) = bd.verify();
        assert_eq!(ok.len(), 1);
        assert_eq!(ok[0].entry, "Applications/Lib/Any.Source.zip");
        assert!(notes.is_empty());
    }

    #[test]
    fn a_changed_or_unrecorded_file_is_removed_and_reported() {
        let root = tempfile::tempdir().unwrap();
        let bd = Store::new(root.path()).build(&b("27.5.1.1"));
        let p = bd.put_entry("A/Good.Source.zip", "u", b"good").unwrap();
        let bad = bd.put_entry("A/Bad.Source.zip", "u", b"original").unwrap();
        std::fs::write(&bad, b"tampered").unwrap();
        std::fs::write(bd.apps_dir().join("Orphan.Source.zip"), b"no record").unwrap();
        let (ok, notes) = bd.verify();
        assert_eq!(ok.len(), 1);
        assert!(p.exists() && !bad.exists());
        assert!(!bd.apps_dir().join("Orphan.Source.zip").exists());
        assert_eq!(notes.len(), 2, "{notes:?}");
        assert!(
            notes
                .iter()
                .any(|n| n.contains("Bad.Source.zip") && n.contains("CRC-32"))
        );
    }

    /// Overwrites `path` with `bytes` and gives it back the modification time it had.
    fn rewrite_keeping_mtime(path: &Path, bytes: &[u8]) {
        let mtime = std::fs::metadata(path).unwrap().modified().unwrap();
        std::fs::write(path, bytes).unwrap();
        std::fs::File::options()
            .write(true)
            .open(path)
            .unwrap()
            .set_modified(mtime)
            .unwrap();
    }

    #[test]
    fn an_unchanged_size_and_modification_time_is_trusted_without_reading_the_file() {
        let root = tempfile::tempdir().unwrap();
        let bd = Store::new(root.path()).build(&b("27.5.1.1"));
        let p = bd.put_entry("A/Same.Source.zip", "u", b"original").unwrap();
        // Same size, same modification time: the CRC-32 is not run, so the changed bytes are not seen.
        rewrite_keeping_mtime(&p, b"tampered");
        let (ok, notes) = bd.verify();
        assert_eq!(ok.len(), 1, "{notes:?}");
        assert!(notes.is_empty(), "{notes:?}");
        assert!(bd.cached("A/Same.Source.zip").is_some());
    }

    #[test]
    fn a_changed_modification_time_runs_the_crc_and_catches_a_damaged_file() {
        let root = tempfile::tempdir().unwrap();
        let bd = Store::new(root.path()).build(&b("27.5.1.1"));
        let p = bd.put_entry("A/Late.Source.zip", "u", b"original").unwrap();
        rewrite_keeping_mtime(&p, b"tampered");
        let later = std::fs::metadata(&p).unwrap().modified().unwrap() + std::time::Duration::from_secs(5);
        std::fs::File::options()
            .write(true)
            .open(&p)
            .unwrap()
            .set_modified(later)
            .unwrap();
        let (ok, notes) = bd.verify();
        assert!(ok.is_empty() && !p.exists(), "{notes:?}");
        assert!(notes.iter().any(|n| n.contains("CRC-32")), "{notes:?}");
    }

    #[test]
    fn a_changed_size_runs_the_crc_and_catches_a_damaged_file() {
        let root = tempfile::tempdir().unwrap();
        let bd = Store::new(root.path()).build(&b("27.5.1.1"));
        let p = bd.put_entry("A/Long.Source.zip", "u", b"original").unwrap();
        rewrite_keeping_mtime(&p, b"original plus more");
        let (ok, notes) = bd.verify();
        assert!(ok.is_empty() && !p.exists(), "{notes:?}");
        assert_eq!(notes.len(), 1, "{notes:?}");
    }

    #[test]
    fn a_changed_file_that_is_intact_is_checked_once_and_then_trusted() {
        let root = tempfile::tempdir().unwrap();
        let bd = Store::new(root.path()).build(&b("27.5.1.1"));
        let p = bd.put_entry("A/Touched.Source.zip", "u", b"original").unwrap();
        // Same bytes, new modification time (a copy, a backup restore): the CRC-32 runs and passes, and the new stamp
        // is recorded, so a later same-size change with that stamp kept is trusted.
        let later = std::fs::metadata(&p).unwrap().modified().unwrap() + std::time::Duration::from_secs(5);
        std::fs::File::options()
            .write(true)
            .open(&p)
            .unwrap()
            .set_modified(later)
            .unwrap();
        assert_eq!(bd.verify().0.len(), 1);
        rewrite_keeping_mtime(&p, b"tampered");
        assert_eq!(bd.verify().0.len(), 1);
    }

    #[test]
    fn a_record_without_a_stamp_is_checked_by_crc_once() {
        let root = tempfile::tempdir().unwrap();
        let bd = Store::new(root.path()).build(&b("27.5.1.1"));
        let p = bd.put_entry("A/Old.Source.zip", "u", b"original").unwrap();
        // A record written before the stamp existed: its file is checked by CRC-32.
        let side = sidecar(&p);
        let mut meta: serde_json::Value = serde_json::from_slice(&std::fs::read(&side).unwrap()).unwrap();
        meta.as_object_mut().unwrap().remove("checked");
        std::fs::write(&side, meta.to_string()).unwrap();
        rewrite_keeping_mtime(&p, b"tampered");
        let (ok, notes) = bd.verify();
        assert!(ok.is_empty() && !p.exists(), "{notes:?}");
    }

    #[test]
    fn entry_names_cannot_escape_the_cache_directory() {
        assert_eq!(file_name_of("a/b/../c.zip"), "c.zip");
        assert_eq!(file_name_of("x/.."), "entry");
        assert_eq!(file_name_of("dir/we:ird*name.zip"), "we_ird_name.zip");
        assert_eq!(file_name_of(""), "entry");
    }
}
