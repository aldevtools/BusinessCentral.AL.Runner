//! A suite test reads a pinned corpus file by a citation token of an object the file holds, not by its path
//! (corpus-detach step 4): the corpus may move and rename its files, and the bump rewrites a token whose object is
//! renamed (`citation::rewrite`). Entry point: `corpus_file`.

use al_test_cli::citation::{self, Corpus};
use std::path::{Path, PathBuf};
use std::sync::OnceLock;

fn repo() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join("../..")
}

/// The text of the pinned corpus file that holds the object `token` names (`citation::Corpus::file_of`).
pub fn corpus_file(token: &str) -> &'static str {
    static CORPUS: OnceLock<Corpus> = OnceLock::new();
    let corpus = CORPUS.get_or_init(|| {
        al_test_cli::citation_scan::corpus_at_checkout(&repo().join("corpus")).expect("the pinned corpus loads")
    });
    let found = citation::find(token);
    let [found] = found.as_slice() else {
        panic!("`{token}` is not one citation token: {found:?}");
    };
    let c = found.citation.as_ref().unwrap_or_else(|e| panic!("`{token}`: {e}"));
    corpus.file_of(c).unwrap_or_else(|e| panic!("`{token}`: {e}"))
}

/// The corpus's Probe Observer file (codeunits 69160 and 69163, table 69162).
pub fn probe_observer() -> &'static str {
    corpus_file(r#"corpus:"Probe Observer""#)
}

#[test]
fn no_rust_file_includes_a_corpus_file_by_path() {
    // Built, so this file holds no match itself.
    let path = format!("/{}/tests/", "corpus");
    let mut files = Vec::new();
    al_test_cli::citation_scan::walk(&repo().join("crates"), &mut files).unwrap();
    let mut hits = Vec::new();
    for f in files.iter().filter(|f| f.extension().is_some_and(|x| x == "rs")) {
        let text = std::fs::read_to_string(f).unwrap();
        for m in ["include_str!(", "include_bytes!("] {
            for (at, _) in text.match_indices(m) {
                let arg = &text[at..text[at..].find(')').map_or(text.len(), |e| at + e)];
                if arg.contains(&path) {
                    let line = text[..at].lines().count().max(1);
                    hits.push(format!(
                        "{}:{line}: {}",
                        f.display(),
                        arg.split_whitespace().collect::<String>()
                    ));
                }
            }
        }
    }
    assert!(
        hits.is_empty(),
        "read the file with corpus_file(token) instead:\n{}",
        hits.join("\n")
    );
}
