//! The check over the real registry: no assumption may outlive the corpus pin that replaces it. One run of
//! `al-test-cli --awaiting-assumptions` over every configured BC version, against the pinned corpus and oracle, with the
//! Microsoft apps of each version (without them a corpus app does not compile and the check compares no test). Its cost
//! is the landed entries' test codeunits per version (about 2.5 minutes per version in the release binary at a
//! corpus bump, hours in the debug one), so this file is gated behind `cli-e2e` like `dev_tooling` and runs in the
//! `cli-end-to-end` job of `ci.yml` with the release binary. The mechanics of the check (waiting, partly landed, pending, a
//! pin outliving its entry) are `tests/suite/awaiting_assumptions.rs`, on injected entries, fast at any pin.
//! `AL_AWAITING_ROOT` points the run at another checkout (the root of `--root`), for example a corpus bump's.
//! `AL_AWAITING_OUT` names a file for the output of the run, which `tools/contradicted_assumptions.py` reads in the
//! next step of the job.

use std::path::{Path, PathBuf};
use std::process::Command;

fn root() -> PathBuf {
    std::env::var_os("AL_AWAITING_ROOT").map_or_else(
        || {
            Path::new(env!("CARGO_MANIFEST_DIR"))
                .join("../..")
                .canonicalize()
                .unwrap()
        },
        PathBuf::from,
    )
}

#[test]
fn no_assumption_outlives_its_corpus_pin() {
    assert!(
        root().join("corpus/tests/al-language/app.json").exists(),
        "corpus submodule not checked out: run `git submodule update --init`"
    );
    let run = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
        .arg("--root")
        .arg(root())
        .arg("--awaiting-assumptions")
        .env_remove("AL_AWAITING_EXTRA")
        .env_remove("AL_AWAITING_PENDING_FILE")
        .output()
        .unwrap();
    let code = run.status.code();
    let (out, err) = (
        String::from_utf8_lossy(&run.stdout),
        String::from_utf8_lossy(&run.stderr),
    );
    if let Some(file) = std::env::var_os("AL_AWAITING_OUT") {
        std::fs::write(file, &*out).unwrap();
    }
    assert_eq!(code, Some(0), "{out}{err}");
}
