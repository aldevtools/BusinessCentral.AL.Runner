//! An interface that extends a list of interfaces (al-runner issue 9865). The fixture app is a list of shapes
//! (two and three bases, a diamond, overloaded members of two bases, a list that mixes an interface with a derived one)
//! that main refuses at the parse; the run is a flagged pass of the assumption `interface-multi-extends`
//! until the corpus cases pin it. The shapes main compiles are the neighbor app `tests/neighbors/interface-multi-extends`.

mod support;

use std::process::Command;
use support::text;

#[test]
fn the_list_shapes_run_and_every_pass_is_flagged() {
    let app = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/fixtures/interface-multi-extends");
    let o = Command::new(env!("CARGO_BIN_EXE_al-runner"))
        .env("ALRUNNER_NO_PATH_NOTE", "1")
        .args(["test", app.to_str().unwrap(), "--no-download"])
        .output()
        .expect("run al-runner");
    let t = text(&o);
    assert!(
        t.contains("Tests: 7 total, 7 passed (7 flagged: rely on unprobed assumptions), 0 failed, 0 not run"),
        "{t}"
    );
    assert_eq!(o.status.code(), Some(0), "{t}");
}

/// A family with a list of bases that spans another app is not run, also in the shape of cell `BaseFromAnotherApp` of corpus
/// pull request 1786: no pinned corpus cell measures it yet (runner follow-up issue "Serve cross-app interface lists once the
/// corpus measures them"). The result is the same with the other app passed as a dependency (`--dep`) and as a second
/// workspace app (both as APP). Main fails the parse of these apps, so they cannot sit in a neighbor app. The one test that
/// is not run for another reason is a List of a local base whose sibling base has a default member.
#[test]
fn a_list_family_that_spans_another_app_is_not_run() {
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
            t.contains("Tests: 14 total, 0 passed, 0 failed, 14 not run"),
            "{layout:?}: {t}"
        );
        assert!(
            t.contains("    13  interface <name> is in a family with a list of bases that spans another app"),
            "{layout:?}: {t}"
        );
    }
}
