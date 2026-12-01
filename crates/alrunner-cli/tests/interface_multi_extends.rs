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
