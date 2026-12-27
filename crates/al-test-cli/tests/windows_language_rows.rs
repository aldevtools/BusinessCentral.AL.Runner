//! `crates/al-vm/src/platform/windows_language_rows.rs`: the rows of Windows Language the corpus pins
//! (`al_test_cli::windows_language`), derived from the corpus so that the table cannot drift.
//! Regenerate with `UPDATE_GOLDEN=1` on this test.

use std::collections::BTreeSet;
use std::path::{Path, PathBuf};

fn root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join("../..")
}

/// The oracle legs of `oracle/oracle.toml`, each with its corpus preprocessor symbols (ADR-078 point 3).
fn legs() -> Vec<(u16, BTreeSet<String>)> {
    let text = std::fs::read_to_string(root().join("oracle/oracle.toml")).unwrap();
    let oracle = al_test_cli::config::OracleFile::parse(&text).unwrap();
    oracle.legs_symbols().into_iter().collect()
}

/// Every `.al` file under `dir` (path from the corpus root, source): the table finds its source by object name.
fn al_files(corpus: &Path, dir: &Path, out: &mut Vec<(String, String)>) {
    for entry in std::fs::read_dir(dir).unwrap() {
        let p = entry.unwrap().path();
        if p.is_dir() {
            al_files(corpus, &p, out);
        } else if p.extension().is_some_and(|e| e == "al") {
            let name = p.strip_prefix(corpus).unwrap().to_str().unwrap().to_string();
            out.push((name, std::fs::read_to_string(&p).unwrap()));
        }
    }
}

#[test]
fn windows_language_rows_are_current() {
    let corpus = root().join("corpus");
    let mut files = Vec::new();
    al_files(&corpus, &corpus.join("tests"), &mut files);
    let text = al_test_cli::windows_language::generate(&files, &legs()).unwrap();
    let path = root().join("crates/al-vm/src/platform/windows_language_rows.rs");
    if std::env::var_os("UPDATE_GOLDEN").is_some() {
        std::fs::write(&path, &text).unwrap();
    }
    let committed = std::fs::read_to_string(&path).unwrap_or_default();
    assert!(
        committed == text,
        "crates/al-vm/src/platform/windows_language_rows.rs is stale: run UPDATE_GOLDEN=1 cargo test -p al-test-cli --test windows_language_rows"
    );
}
