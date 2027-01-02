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

/// A family with a list of bases that spans another app runs only in the shapes that are measured. Eight tests pass, six as
/// IxMultiExtendsCrossApp.al has them: a root of the other app in a local list, a list of the other app called through it and
/// through its base, a local interface that extends that list (called, assigned to a base), and a root of the other app with a
/// default member. Two more are as the open probe of `interface-list-of-other-app` has them: a one-base interface of the
/// other app, and a root under a local one-base interface, in a local list. The others are not run: a List builtin, a default
/// member of a local root, and an omitted default called through the list. The result is the same with the
/// other app passed as a dependency (`--dep`) and as a second workspace app (both as APP).
/// Five passes are flagged: each ran after a refused test (`ran-after-refused-step`), and the two of the open probe carry its
/// assumption as well.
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
            t.contains("Tests: 14 total, 8 passed (5 flagged: rely on unprobed assumptions), 0 failed, 6 not run"),
            "{layout:?}: {t}"
        );
        assert!(
            t.contains("     1  interface <name> is in a family with a list of bases that spans another app beyond the measured shapes"),
            "{layout:?}: {t}"
        );
    }
}
