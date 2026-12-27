//! `al-runner test --profile PATH [--profile-mode instrumentation|sampling] [--profile-interval US]
//! [--profile-filter-values]` and the serve
//! field `profile` (`{"path": ..., "mode": ..., "intervalUs": ...}`): starts al-testrun's profiler before the run,
//! then writes the `.alcpuprofile` files and the summary, with `file://` links to the sources of the APPs given as
//! folders. Manual: `docs/manual/profiling.md`.
//!
//! `--profile PATH`, `--profile-mode`, `--profile-interval` (`Flags`, `Request`) and serve `profile`
//! (`from_json`); `begin`/`end` around a run (`run.rs` `profiled`, from `test` and `test_with`), the
//! `file://` links for the APPs given as folders (by app id from `app.json`), the files written for
//! the serve summary (`take_written`). Entry points: `Flags`, `begin`, `end`.

use al_testrun::profiling::{self, Mode, Node, Options};
use std::cell::RefCell;
use std::path::{Path, PathBuf};

/// What a run asks of the profiler.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Request {
    /// A folder (one file per test codeunit and `summary.txt`) or a file ending in `.alcpuprofile` (one merged file).
    pub path: PathBuf,
    pub mode: Mode,
    pub interval_us: u64,
    /// The filter values are part of each record operation.
    pub filter_values: bool,
}

/// What the parser collects before it can build a [`Request`] (`--profile-mode` may come before `--profile`).
#[derive(Debug, Default, Clone, PartialEq, Eq)]
pub struct Flags {
    pub path: Option<PathBuf>,
    pub mode: Option<String>,
    pub interval: Option<String>,
    pub filter_values: bool,
}

impl Flags {
    /// Takes `flag` with its value when it is a profile flag; `false` otherwise.
    pub fn take(&mut self, flag: &str, value: impl FnOnce() -> Result<String, String>) -> Result<bool, String> {
        match flag {
            "--profile" => self.path = Some(value()?.into()),
            "--profile-mode" => self.mode = Some(value()?),
            "--profile-interval" => self.interval = Some(value()?),
            "--profile-filter-values" => self.filter_values = true,
            _ => return Ok(false),
        }
        Ok(true)
    }

    /// The request, or why the flags do not make one.
    pub fn request(&self) -> Result<Option<Request>, String> {
        let Some(path) = &self.path else {
            if self.mode.is_some() {
                return Err("--profile-mode needs --profile PATH".into());
            }
            if self.interval.is_some() {
                return Err("--profile-interval needs --profile PATH".into());
            }
            if self.filter_values {
                return Err("--profile-filter-values needs --profile PATH".into());
            }
            return Ok(None);
        };
        let mode = match &self.mode {
            Some(m) => Mode::parse(m).map_err(|e| format!("--profile-mode: {e}"))?,
            None => Mode::Instrumentation,
        };
        let interval_us = match &self.interval {
            Some(v) => v
                .parse::<u64>()
                .ok()
                .filter(|&n| n >= 50)
                .ok_or_else(|| format!("--profile-interval needs microseconds (50 or more), got `{v}`"))?,
            None => 1000,
        };
        Ok(Some(Request {
            path: path.clone(),
            mode,
            interval_us,
            filter_values: self.filter_values,
        }))
    }
}

/// The serve field `profile`.
pub fn from_json(v: &serde_json::Value) -> Result<Option<Request>, String> {
    if v.is_null() {
        return Ok(None);
    }
    let s = |k: &str| v.get(k).and_then(serde_json::Value::as_str).map(str::to_string);
    let path = s("path").ok_or("`profile` needs `path` (a folder, or a file ending in .alcpuprofile)")?;
    Flags {
        path: Some(path.into()),
        mode: s("mode"),
        interval: v.get("intervalUs").map(|n| n.to_string().trim_matches('"').to_string()),
        filter_values: match v.get("filterValues") {
            None | Some(serde_json::Value::Null) => false,
            Some(f) => f.as_bool().ok_or("`profile.filterValues` needs true or false")?,
        },
    }
    .request()
    .map_err(|e| {
        e.replace("--profile-mode", "`profile.mode`")
            .replace("--profile-interval", "`profile.intervalUs`")
    })
}

thread_local! {
    static WRITTEN: RefCell<Option<Vec<PathBuf>>> = const { RefCell::new(None) };
}

/// Starts the profiler for a run.
pub fn begin(r: &Request) {
    profiling::start(Options {
        mode: r.mode,
        interval_us: r.interval_us,
        statement_times: true,
        filter_values: r.filter_values,
    });
}

/// Writes the profile of the run that [`begin`] started; `apps` are the APPs of the command line (their folders give
/// the source links). Prints where the files went. The write is streamed (al-runner issue 6924) and held to the run's
/// hard memory limit (`--max-memory`, or the cgroup's `memory.max`; ADR-066 amendment 10, decision 6): it stops before
/// the resident memory passes the limit, keeps the files it completed and says what it left out.
pub fn end(r: &Request, apps: &[PathBuf], max_memory: Option<u64>) {
    let Some(mut c) = profiling::finish() else { return };
    let roots = app_roots(apps);
    profiling::record_ops::set_absolute(&mut c, &|app, file| {
        let dir = roots
            .iter()
            .find(|(id, _)| id.eq_ignore_ascii_case(&app.id))?
            .1
            .as_path();
        Some(dir.join(file.replace('\\', "/")).to_string_lossy().replace('\\', "/"))
    });
    let url_of = |n: &Node| -> Option<String> {
        let dir = roots
            .iter()
            .find(|(id, _)| id.eq_ignore_ascii_case(&n.app.id))?
            .1
            .as_path();
        let file = n.file.as_ref()?;
        Some(file_url(&dir.join(file.replace('\\', "/"))))
    };
    let limit = crate::memory_budget::hard_limit(max_memory);
    let stop = || limit.as_ref().is_some_and(|l| l.reached());
    match profiling::write::write(&r.path, &c, &url_of, &stop) {
        Ok(w) => {
            eprintln!(
                "profile ({}): {} file(s) in {}",
                r.mode.name(),
                w.files.len(),
                r.path.display()
            );
            if let (Some(l), true) = (&limit, w.left_out > 0) {
                eprintln!(
                    "al-runner: profile: {} test codeunit(s) not written: the process reached its memory limit ({} MB, \
                     {}) while it wrote the profile",
                    w.left_out,
                    l.limit >> 20,
                    l.source
                );
            }
            WRITTEN.with(|x| *x.borrow_mut() = Some(w.files));
        }
        Err(e) => eprintln!("al-runner: profile not written: {e}"),
    }
}

/// The files the last [`end`] of this thread wrote (the serve response lists them).
pub fn take_written() -> Option<Vec<PathBuf>> {
    WRITTEN.with(|w| w.borrow_mut().take())
}

/// (app id, folder) of each APP given as a folder with an `app.json`.
fn app_roots(apps: &[PathBuf]) -> Vec<(String, PathBuf)> {
    apps.iter()
        .filter(|p| p.is_dir())
        .filter_map(|p| {
            let text = std::fs::read_to_string(p.join("app.json")).ok()?;
            let v: serde_json::Value = serde_json::from_str(text.trim_start_matches('\u{feff}')).ok()?;
            let id = v.get("id")?.as_str()?.to_string();
            Some((
                id,
                std::fs::canonicalize(p).map_or_else(|_| p.clone(), without_verbatim),
            ))
        })
        .collect()
}

/// `canonicalize` gives a `\\?\` path on Windows, which no editor takes: `\\?\C:\a` is `C:\a` and `\\?\UNC\s\h` is
/// `\\s\h`.
fn without_verbatim(p: PathBuf) -> PathBuf {
    let Some(s) = p.to_str() else { return p };
    if let Some(share) = s.strip_prefix(r"\\?\UNC\") {
        PathBuf::from(format!(r"\\{share}"))
    } else if let Some(rest) = s.strip_prefix(r"\\?\") {
        PathBuf::from(rest)
    } else {
        p
    }
}

/// `file:///abs/path` with forward slashes; spaces and `#`/`%`/`?` encoded.
fn file_url(p: &Path) -> String {
    let s = p.to_string_lossy().replace('\\', "/");
    let mut out = String::from("file://");
    if !s.starts_with('/') {
        out.push('/');
    }
    for c in s.chars() {
        match c {
            ' ' => out.push_str("%20"),
            '#' => out.push_str("%23"),
            '%' => out.push_str("%25"),
            '?' => out.push_str("%3F"),
            c => out.push(c),
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_windows_verbatim_prefix_is_dropped() {
        for (given, want) in [
            (r"\\?\C:\a\b", r"C:\a\b"),
            (r"\\?\UNC\server\share\a", r"\\server\share\a"),
            ("/home/a", "/home/a"),
        ] {
            assert_eq!(without_verbatim(given.into()), PathBuf::from(want));
        }
    }

    #[test]
    fn filter_values_are_asked_for_by_flag_or_field() {
        let mut f = Flags::default();
        assert!(f.take("--profile-filter-values", || unreachable!()).unwrap());
        assert!(f.request().unwrap_err().contains("needs --profile PATH"));
        let ask = |v: serde_json::Value| from_json(&serde_json::json!({"path": "p", "filterValues": v}));
        assert!(ask(true.into()).unwrap().unwrap().filter_values);
        assert!(!ask(serde_json::Value::Null).unwrap().unwrap().filter_values);
        assert!(ask("yes".into()).unwrap_err().contains("`profile.filterValues`"));
    }

    #[test]
    fn flags_make_a_request() {
        let mut f = Flags::default();
        assert!(f.take("--profile-mode", || Ok("sampling".into())).unwrap());
        assert!(f.take("--profile", || Ok("out".into())).unwrap());
        assert!(!f.take("--coverage", || unreachable!()).unwrap());
        let r = f.request().unwrap().unwrap();
        assert_eq!(r.mode, Mode::Sampling);
        assert_eq!(r.interval_us, 1000);
        assert_eq!(Flags::default().request(), Ok(None));
        let bad = Flags {
            path: Some("x".into()),
            interval: Some("10".into()),
            ..Flags::default()
        };
        assert!(bad.request().unwrap_err().contains("50 or more"));
    }

    #[test]
    fn serve_field() {
        let r = from_json(&serde_json::json!({"path": "p.alcpuprofile", "mode": "sampling", "intervalUs": 200}))
            .unwrap()
            .unwrap();
        assert_eq!((r.mode, r.interval_us), (Mode::Sampling, 200));
        assert!(from_json(&serde_json::json!({"mode": "sampling"})).is_err());
        assert!(
            from_json(&serde_json::json!({"path": "p", "mode": "x"}))
                .unwrap_err()
                .contains("`profile.mode`")
        );
        assert_eq!(from_json(&serde_json::Value::Null), Ok(None));
    }

    #[test]
    fn file_urls() {
        assert_eq!(file_url(Path::new("/a b/c#.al")), "file:///a%20b/c%23.al");
        assert_eq!(file_url(Path::new("C:\\x\\y.al")), "file:///C:/x/y.al");
    }
}
