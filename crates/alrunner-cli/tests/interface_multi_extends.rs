//! An interface that extends a list of interfaces (al-runner issue 9865). The fixture app is a list of shapes
//! (two and three bases, a diamond, overloaded members of two bases, a list that mixes an interface with a derived one)
//! that main refuses at the parse; the run is a clean pass, the corpus pins it (corpus pull request 1786). The shapes main compiles are the neighbor app `interface-multi-extends` of runner PR 9874.

mod support;

use std::process::Command;
use support::text;

#[test]
fn the_list_shapes_run_and_every_pass_is_clean() {
    let app = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/fixtures/interface-multi-extends");
    let o = Command::new(env!("CARGO_BIN_EXE_al-runner"))
        .env("ALRUNNER_NO_PATH_NOTE", "1")
        .args(["test", app.to_str().unwrap(), "--no-download"])
        .output()
        .expect("run al-runner");
    let t = text(&o);
    assert!(t.contains("Tests: 7 total, 7 passed, 0 failed, 0 not run"), "{t}");
    assert_eq!(o.status.code(), Some(0), "{t}");
}

/// A family with a list of bases that spans another app runs only in the shapes IxMultiExtendsCrossApp.al measures (corpus
/// pull request 1786: the other app's interfaces are roots; cells TwoRootsOfOtherApp, OneRootUnderTwoLists): the XTop cell passes (a root of the other app as a direct base of a local list).
/// The others are not run (a root under a local interface with one base, a base of another app that has bases itself, a List
/// builtin: not measured). The result is the same
/// with the other app passed as a dependency (`--dep`) and as a second workspace app (both as APP). Main fails the parse of
/// these apps, so they cannot sit in a neighbor app.
#[test]
fn a_list_family_that_spans_another_app_runs_only_the_measured_shapes() {
    let dir = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/fixtures/interface-multi-extends-deps");
    let (app, dep) = (dir.join("app"), dir.join("dep"));
    for layout in [
        vec![app.to_str().unwrap(), "--dep", dep.to_str().unwrap()],
        vec![app.to_str().unwrap(), dep.to_str().unwrap()],
    ] {
        let o = Command::new(env!("CARGO_BIN_EXE_al-runner"))
            .env("ALRUNNER_NO_PATH_NOTE", "1")
            .arg("test")
            .args(&layout)
            .arg("--no-download")
            .output()
            .expect("run al-runner");
        let t = text(&o);
        assert!(
            t.contains("Tests: 14 total, 1 passed, 0 failed, 13 not run"),
            "{layout:?}: {t}"
        );
        assert!(
            t.contains("    10  interface <name> is in a family with a list of bases that spans another app beyond a root interface of it"),
            "{layout:?}: {t}"
        );
    }
}
