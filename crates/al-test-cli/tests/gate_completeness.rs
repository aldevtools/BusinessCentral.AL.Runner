//! The corpus tells us when a gate is missing (ADR-015 3.4 point 4): every corpus file with a
//! `#if BCnnPLUS` guard above BC 27 must be cited by a gate, and every gate's evidence must
//! really contain a guard at or below the gate's major. A guard on a minor symbol (`BC29_1PLUS`,
//! ADR-078 point 3) must be cited by a gate of exactly that minor. A gate cites its evidence by
//! citation token (`al_version::Evidence`); the guard is read from the file of the named object.

use al_test_cli::main_apps::MainApps;
use al_test_cli::citation::{self, Corpus};
use al_version::{Gate, MIN_BC_MAJOR};
use std::collections::{BTreeMap, BTreeSet};
use std::path::{Path, PathBuf};
use std::sync::OnceLock;

fn corpus_root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join("../../corpus")
}

/// The text of the corpus file that holds the object `token` names, after the token resolves at the pin (its member
/// too, when it names one).
fn evidence_file<'c>(corpus: &'c Corpus, g: Gate, token: &str) -> &'c str {
    let found = citation::find(token);
    let [found] = found.as_slice() else {
        panic!("{g:?}: `{token}` is not one citation token");
    };
    let c = found
        .citation
        .as_ref()
        .unwrap_or_else(|e| panic!("{g:?}: `{token}`: {e}"));
    citation::resolve(c, corpus, &BTreeSet::new()).unwrap_or_else(|e| panic!("{g:?}: `{token}`: {e}"));
    let object = citation::Citation {
        member: None,
        cell: None,
        ..c.clone()
    };
    corpus
        .file_of(&object)
        .unwrap_or_else(|e| panic!("{g:?}: `{token}`: {e}"))
}

fn pinned_corpus() -> &'static Corpus {
    static CORPUS: OnceLock<Corpus> = OnceLock::new();
    CORPUS.get_or_init(|| {
        al_test_cli::citation_scan::corpus_at_checkout(&corpus_root()).expect("the pinned corpus loads")
    })
}

/// A guard symbol: `BC<n>PLUS` is `(n, None)`, `BC<n>_<m>PLUS` is `(n, Some(m))`.
type Guard = (u16, Option<u16>);

/// The guards named by `BC<n>PLUS` and `BC<n>_<m>PLUS` symbols on preprocessor lines (`#if`, `#elif`) of `text`.
/// Comments that mention a symbol do not count.
fn guards(text: &str) -> Vec<Guard> {
    let digits = |s: &str| s.bytes().take_while(u8::is_ascii_digit).count();
    let mut out = Vec::new();
    for line in text.lines().map(str::trim_start) {
        if !(line.starts_with("#if") || line.starts_with("#elif")) {
            continue;
        }
        let mut rest = line;
        while let Some(at) = rest.find("BC") {
            rest = &rest[at + 2..];
            let d = digits(rest);
            let Ok(n) = rest[..d].parse() else { continue };
            let after = &rest[d..];
            if after.starts_with("PLUS") {
                out.push((n, None));
            } else if let Some(minor) = after.strip_prefix('_') {
                let m = digits(minor);
                if m > 0 && minor[m..].starts_with("PLUS") {
                    if let Ok(m) = minor[..m].parse() {
                        out.push((n, Some(m)));
                    }
                }
            }
        }
    }
    out
}

/// The version a gate keys on. Gates key on a major only today (`Gate::since_bc`); a gate of a minor needs ADR-078's
/// `(major, minor)` gates first, so a minor guard has no gate yet and is reported.
fn gate_version(g: Gate) -> (u16, u16) {
    (g.since_bc(), 0)
}

/// The files of `files` (path, text) whose guard needs a gate that `cited` (path to the versions of the gates citing it)
/// lacks: a major guard above the floor needs any gate, a minor guard `BC<n>_<m>PLUS` a gate of version `(n, m)`.
fn missing(files: &[(String, String)], cited: &BTreeMap<String, Vec<(u16, u16)>>) -> Vec<String> {
    let mut out = Vec::new();
    for (rel, text) in files {
        let gates = cited.get(rel).map(Vec::as_slice).unwrap_or_default();
        // A guard above the floor, other than a symbol that is not a BC major (BC143PLUS).
        for (n, minor) in guards(text).into_iter().filter(|(n, _)| *n < 100) {
            let lacks = match minor {
                None => n > MIN_BC_MAJOR && gates.is_empty(),
                Some(m) => n >= MIN_BC_MAJOR && !gates.contains(&(n, m)),
            };
            if lacks {
                let name = minor.map_or(format!("BC{n}PLUS"), |m| format!("BC{n}_{m}PLUS"));
                out.push(format!("{rel} ({name})"));
                break;
            }
        }
    }
    out
}

/// The AL files of every main app as (path below `base`, text).
fn guard_files(base: &Path, main: &MainApps) -> Vec<(String, String)> {
    let mut paths = Vec::new();
    for dir in &main.dirs()[..1] {
        assert!(dir.join("app.json").exists(), "corpus submodule not checked out");
        al_test_cli::citation_scan::walk(dir, &mut paths).unwrap();
    }
    paths
        .iter()
        .filter(|f| f.extension().is_some_and(|x| x == "al"))
        .map(|f| {
            let rel = f.strip_prefix(base).unwrap().to_string_lossy().replace('\\', "/");
            (rel, std::fs::read_to_string(f).unwrap())
        })
        .collect()
}

#[test]
fn a_guard_in_a_further_main_app_needs_its_gate() {
    let root = tempfile::tempdir().unwrap();
    for (app, text) in [("one", "codeunit 1 A {}"), ("two", "#if BC99PLUS\n#endif")] {
        std::fs::create_dir_all(root.path().join(app)).unwrap();
        std::fs::write(root.path().join(app).join("app.json"), "{}").unwrap();
        std::fs::write(root.path().join(app).join("A.al"), text).unwrap();
    }
    let oracle = "corpus_repo = \"c\"\ncorpus_app = [\"one\", \"two\"]\ncorpus_commit = \"0\"\n\n[[version]]\n\
                  major = 27\nbc_version = \"27.5\"\njunit = \"j\"\nbaseline = \"b\"\n";
    let main = MainApps::of(root.path(), &al_test_cli::config::OracleFile::parse(oracle).unwrap());
    let files = guard_files(root.path(), &main);
    assert_eq!(missing(&files, &BTreeMap::new()), ["two/A.al (BC99PLUS)"]);
}

#[test]
fn every_corpus_guard_above_the_floor_is_cited_by_a_gate() {
    let repo = corpus_root().join("..");
    let files = guard_files(&repo, &MainApps::pinned(&repo).unwrap());
    let corpus = pinned_corpus();
    let mut by_text = BTreeMap::<&str, Vec<(u16, u16)>>::new();
    for g in Gate::ALL {
        for e in g.evidence() {
            by_text
                .entry(evidence_file(corpus, *g, e.0))
                .or_default()
                .push(gate_version(*g));
        }
    }
    let cited = files
        .iter()
        .filter_map(|(rel, text)| by_text.get(text.as_str()).map(|v| (rel.clone(), v.clone())))
        .collect();
    let missing = missing(&files, &cited);
    assert!(
        missing.is_empty(),
        "corpus guards with no gate in al-version/src/gates.rs:\n{}",
        missing.join("\n")
    );
}

#[test]
fn every_gate_evidence_file_has_a_guard_for_the_gate_major() {
    let corpus = pinned_corpus();
    for g in Gate::ALL {
        for e in g.evidence() {
            let text = evidence_file(corpus, *g, e.0);
            assert!(
                guards(text).contains(&(g.since_bc(), None)),
                "{g:?}: the file of {} has no BC{}PLUS guard",
                e.0,
                g.since_bc()
            );
        }
    }
}

#[test]
fn the_guard_scanner_reads_major_and_minor_symbols() {
    let text = "#if BC29_1PLUS and not BC29_2PLUS\n#elif BC28PLUS\n// #if BC30PLUS\n#if BC2_91PLUS or BC143PLUS\n";
    assert_eq!(
        guards(text),
        [(29, Some(1)), (29, Some(2)), (28, None), (2, Some(91)), (143, None)]
    );
}

/// ADR-078 conformance: a guard on `BC29_1PLUS` needs a gate of 29.1; a gate of 29.0 does not cover it.
#[test]
fn a_minor_guard_needs_a_gate_of_that_minor() {
    let files = vec![("x/A.al".to_string(), "#if BC29_1PLUS\n#endif\n".to_string())];
    let cited = |v: (u16, u16)| BTreeMap::from([("x/A.al".to_string(), vec![v])]);
    assert_eq!(missing(&files, &BTreeMap::new()), ["x/A.al (BC29_1PLUS)"]);
    assert_eq!(missing(&files, &cited((29, 0))), ["x/A.al (BC29_1PLUS)"]);
    assert!(missing(&files, &cited((29, 1))).is_empty());
    // A major guard needs any gate, as before.
    let major = vec![("x/B.al".to_string(), "#if BC28PLUS\n#endif\n".to_string())];
    assert_eq!(missing(&major, &BTreeMap::new()), ["x/B.al (BC28PLUS)"]);
    assert!(missing(&major, &BTreeMap::from([("x/B.al".to_string(), vec![(28, 0)])])).is_empty());
}
