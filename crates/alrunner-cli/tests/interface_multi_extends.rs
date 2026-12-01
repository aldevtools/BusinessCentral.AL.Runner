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

/// Review rounds 4 and 6 of runner pull request 9874: of another app, only the shape of cell `BaseFromAnotherApp` of corpus
/// pull request 1786 runs (a root without bases or default members, a direct base of a local list), with a codeunit added to
/// a List of a local list family. A list or a chain declared in the other app, a local interface extending that list, a root
/// of the other app under a local interface with one base, a root of the other app with a default member, and the two shapes
/// of review round 3 (a base default called through the base beside a base of another app, a List of a base whose sibling
/// base has a default) are not run. "Another app" is another app id: the result is the same with the other app passed as a
/// dependency (`--dep`) and as a second workspace app (both as APP). Main fails the parse of these apps, so they cannot sit
/// in a neighbor app.
#[test]
fn of_another_app_only_the_measured_root_base_runs() {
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
            t.contains("Tests: 14 total, 2 passed (2 flagged: rely on unprobed assumptions), 0 failed, 12 not run"),
            "{layout:?}: {t}"
        );
        assert!(
            t.contains("    11  interface <name> is in a family with a list of bases and an interface of another app"),
            "{layout:?}: {t}"
        );
    }
}
