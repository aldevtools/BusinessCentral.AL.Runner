//! Which source files of a crate are test code: the one rule of the source scans that skip test code
//! (`os_access_ratchet.rs`, `outside_session_state.rs`, `suite/readable_messages.rs`, and al-version's
//! `no_version_literals.rs`, which includes this file by path). Only std, so a scan of any crate can include it.
//!
//! A file is test code when it says `#![cfg(test)]`, or when every module declaration of it stands under
//! `#[cfg(test)]` or sits in a file that is test code. A file name alone never decides (issue 8565: a production file
//! named `tests.rs` would escape the scan), and a file no module declares is not test code.

use std::collections::{BTreeMap, BTreeSet};
use std::path::{Path, PathBuf};

/// The `mod <name>;` declarations of a module file, each with whether `#[cfg(test)]` stands on it and its `#[path]`.
/// Inline modules (`mod m { .. }`) declare no file here.
fn declarations(text: &str) -> Vec<(String, bool, Option<String>)> {
    let mut out = Vec::new();
    let (mut cfg_test, mut path) = (false, None);
    for line in text.lines().map(str::trim) {
        if line == "#[cfg(test)]" {
            cfg_test = true;
        } else if let Some(p) = line.strip_prefix("#[path = \"").and_then(|r| r.strip_suffix("\"]")) {
            path = Some(p.to_string());
        } else if line.starts_with("#[") || line.starts_with("//") {
        } else {
            let rest = line
                .strip_prefix("pub ")
                .or_else(|| line.split_once(") ").filter(|_| line.starts_with("pub(")).map(|x| x.1));
            if let Some(name) = rest
                .unwrap_or(line)
                .strip_prefix("mod ")
                .and_then(|r| r.strip_suffix(';'))
            {
                out.push((name.trim().to_string(), cfg_test, path.take()));
            }
            (cfg_test, path) = (false, None);
        }
    }
    out
}

/// The files of `files` (the sources under the crate folder `src`, keyed by path) that are test code.
pub fn test_code_files(src: &Path, files: &BTreeMap<PathBuf, String>) -> BTreeSet<PathBuf> {
    // child file -> each (declared under cfg(test), declaring file)
    let mut parents: BTreeMap<PathBuf, Vec<(bool, PathBuf)>> = BTreeMap::new();
    for (f, text) in files {
        let dir = f.parent().unwrap_or(src);
        let stem = f.file_stem().and_then(|s| s.to_str()).unwrap_or_default();
        let owns_dir = stem == "mod" || (dir == src && (stem == "lib" || stem == "main"));
        let child_dir = if owns_dir { dir.to_path_buf() } else { dir.join(stem) };
        for (name, cfg_test, path) in declarations(text) {
            let child = match path {
                Some(p) => dir.join(p),
                None if files.contains_key(&child_dir.join(format!("{name}.rs"))) => {
                    child_dir.join(format!("{name}.rs"))
                }
                None => child_dir.join(&name).join("mod.rs"),
            };
            parents.entry(child).or_default().push((cfg_test, f.clone()));
        }
    }
    files
        .keys()
        .filter(|f| is_test(f, files.len(), files, &parents))
        .cloned()
        .collect()
}

/// Whether `f` is test code. `depth` bounds the walk: a declaration cycle cannot compile, the bound only keeps a broken
/// tree from looping.
fn is_test(
    f: &Path,
    depth: usize,
    files: &BTreeMap<PathBuf, String>,
    parents: &BTreeMap<PathBuf, Vec<(bool, PathBuf)>>,
) -> bool {
    if files[f].lines().any(|l| l.trim() == "#![cfg(test)]") {
        return true;
    }
    match parents.get(f) {
        Some(ps) if depth > 0 => ps
            .iter()
            .all(|(cfg_test, p)| *cfg_test || is_test(p, depth - 1, files, parents)),
        _ => false,
    }
}
