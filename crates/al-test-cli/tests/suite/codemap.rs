//! `docs/codemap.md` and `docs/codemap/<crate>.md` are the map agents read before opening a source
//! file. It must not rot silently: every module file it lists has to exist, and a crate has its
//! section in one file only. Line numbers may drift; files may not.

use std::path::{Path, PathBuf};

fn root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("../..")
        .canonicalize()
        .unwrap()
}

/// The size cap of `docs/codemap.md` in bytes. It is an index, one line per module; detail goes in
/// the module's `//!` header. A cap only goes down: shorten a line or move a crate section to
/// `docs/codemap/`, never raise this.
const MAX_BYTES: usize = 32_000;

/// The size cap of each file in `docs/codemap/` in bytes.
const MAX_CRATE_BYTES: usize = 5_000;

/// The `(path, text)` of `docs/codemap.md`, then of every `docs/codemap/*.md`.
fn maps() -> Vec<(String, String)> {
    let mut names: Vec<String> = std::fs::read_dir(root().join("docs/codemap"))
        .expect("docs/codemap")
        .map(|e| e.expect("docs/codemap").file_name().into_string().unwrap())
        .filter(|n| n.ends_with(".md"))
        .map(|n| format!("docs/codemap/{n}"))
        .collect();
    names.sort();
    names.insert(0, "docs/codemap.md".to_string());
    names
        .into_iter()
        .map(|n| {
            let text = std::fs::read_to_string(root().join(&n)).expect(&n);
            (n, text)
        })
        .collect()
}

/// The crate of a "### al-..." heading line.
fn crate_heading(line: &str) -> Option<&str> {
    let h = line.strip_prefix("### ")?.trim();
    (h.starts_with("al-") || h.starts_with("alrunner-")).then_some(h)
}

/// One message per crate section that a second file (or place) has as well.
fn repeated_sections(maps: &[(String, String)]) -> Vec<String> {
    let mut first = std::collections::BTreeMap::new();
    let mut out = Vec::new();
    for (name, text) in maps {
        for k in text.lines().filter_map(crate_heading) {
            if let Some(other) = first.insert(k, name) {
                out.push(format!("{k}: {other} and {name}"));
            }
        }
    }
    out
}

/// The `(crate, path)` pairs under each "### al-..." heading: the path of each "- `path`" bullet
/// (a file, or a directory ending in `/`), and, for a directory bullet, each `.rs` file named after
/// its "Files:" marker, as `dir/file`.
fn listed(text: &str) -> Vec<(String, String)> {
    let mut krate: Option<&str> = None;
    let mut out = Vec::new();
    for line in text.lines() {
        if line.starts_with("### ") {
            krate = crate_heading(line);
        } else if let (Some(k), Some(rest)) = (krate, line.strip_prefix("- `")) {
            let Some(path) = rest.split('`').next() else { continue };
            if !(path.ends_with(".rs") || path.ends_with('/')) {
                continue;
            }
            out.push((k.to_string(), path.to_string()));
            if let (true, Some((_, files))) = (path.ends_with('/'), line.split_once("Files:")) {
                for f in files.split('`').skip(1).step_by(2).filter(|f| f.ends_with(".rs")) {
                    out.push((k.to_string(), format!("{path}{f}")));
                }
            }
        }
    }
    out
}

#[test]
fn every_module_the_codemap_lists_exists() {
    let mut count = 0;
    let mut missing = Vec::new();
    for (name, text) in maps() {
        for (k, f) in listed(&text) {
            count += 1;
            if !root().join("crates").join(&k).join("src").join(&f).exists() {
                missing.push(format!("{name}: crates/{k}/src/{f}"));
            }
        }
    }
    assert!(count > 100, "the codemap lists {count} paths; its format changed?");
    assert!(
        missing.is_empty(),
        "the codemap lists paths that no longer exist; update the map (a line of a crate with its own \
         file belongs in docs/codemap/<crate>.md):\n  {}",
        missing.join("\n  ")
    );
}

#[test]
fn no_crate_has_two_codemap_sections() {
    let repeated = repeated_sections(&maps());
    assert!(
        repeated.is_empty(),
        "a crate has one codemap section; merge these:\n  {}",
        repeated.join("\n  ")
    );
}

#[test]
fn the_codemap_stays_an_index() {
    for (name, text) in maps() {
        let cap = if name == "docs/codemap.md" {
            MAX_BYTES
        } else {
            MAX_CRATE_BYTES
        };
        let len = text.len();
        assert!(
            len <= cap,
            "{name} is {len} bytes, cap {cap}. It is one line per module: shorten the line and \
             put the detail in the module's `//!` header. Never raise the cap."
        );
    }
}

#[test]
fn the_parser_reads_crate_headings_file_bullets_and_directory_file_lists() {
    let text = "### al-vm\n- `lib.rs`: x\n- `pages/` (2 files): y. Files: `areas.rs`, `state/close.rs`\n- `pages.rs`: z\n### Corpus run\n- `not_a_crate.rs`\n";
    let want = |k: &str, f: &str| (k.to_string(), f.to_string());
    assert_eq!(
        listed(text),
        [
            want("al-vm", "lib.rs"),
            want("al-vm", "pages/"),
            want("al-vm", "pages/areas.rs"),
            want("al-vm", "pages/state/close.rs"),
            want("al-vm", "pages.rs")
        ]
    );
}
