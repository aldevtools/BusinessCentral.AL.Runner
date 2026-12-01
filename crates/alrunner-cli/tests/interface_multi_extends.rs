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

/// Review round 4 of runner pull request 9874: of another app, only the shape of cell `BaseFromAnotherApp` of corpus pull
/// request 1786 runs (a root without bases or default members, a direct base of a local list), with a codeunit added to a
/// List of a local list family. A list or a chain declared in the dependency, a local interface extending the dependency's
/// list, a dependency root under a local interface with one base, and the two shapes of review round 3 (a base default
/// called through the base beside a dependency base, a List of a base whose sibling base has a default) are not run. Main fails the parse of these apps, so
/// they cannot sit in a neighbor app.
#[test]
fn of_another_app_only_the_measured_root_base_runs() {
    let dir = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/fixtures/interface-multi-extends-deps");
    let o = Command::new(env!("CARGO_BIN_EXE_al-runner"))
        .env("ALRUNNER_NO_PATH_NOTE", "1")
        .args([
            "test",
            dir.join("app").to_str().unwrap(),
            "--dep",
            dir.join("dep").to_str().unwrap(),
            "--no-download",
        ])
        .output()
        .expect("run al-runner");
    let t = text(&o);
    assert!(
        t.contains("Tests: 12 total, 2 passed (2 flagged: rely on unprobed assumptions), 0 failed, 10 not run"),
        "{t}"
    );
    assert!(
        t.contains("     9  interface <name> is in a family with a list of bases and an interface of another app"),
        "{t}"
    );
}
