//! Puts the commit into `al-runner --version`: `ALRUNNER_COMMIT` is the short hash, with `-dirty` when a tracked file
//! differs from it, or "unknown" when the source has no git history (a source archive); `build/commit.rs` makes the
//! label and names the files that make this script run again. CI may set `ALRUNNER_COMMIT` itself.
//! `ALRUNNER_VERSION` is the Cargo version plus the optional `ALRUNNER_VERSION_SUFFIX` (an edge
//! build sets `+edge.YYYYMMDD`). A suffix that is not empty and does not start with `+` is ignored.

#[path = "build/commit.rs"]
mod commit;

fn main() {
    println!("cargo:rerun-if-env-changed=ALRUNNER_COMMIT");
    println!("cargo:rerun-if-env-changed=ALRUNNER_VERSION_SUFFIX");
    let given = std::env::var("ALRUNNER_COMMIT")
        .ok()
        .filter(|s| !s.trim().is_empty())
        .map(|s| s.trim().chars().take(9).collect::<String>());
    let commit = given.unwrap_or_else(|| {
        let dir = std::path::Path::new(env!("CARGO_MANIFEST_DIR"));
        for p in commit::watched(dir) {
            println!("cargo:rerun-if-changed={}", p.display());
        }
        commit::label(dir).unwrap_or_else(|| "unknown".to_string())
    });
    println!("cargo:rustc-env=ALRUNNER_COMMIT={commit}");
    let suffix = std::env::var("ALRUNNER_VERSION_SUFFIX").unwrap_or_default();
    let suffix = suffix.trim();
    let suffix = if suffix.starts_with('+') && suffix.len() > 1 {
        suffix
    } else {
        ""
    };
    let version = std::env::var("CARGO_PKG_VERSION").expect("cargo sets CARGO_PKG_VERSION");
    println!("cargo:rustc-env=ALRUNNER_VERSION={version}{suffix}");
}
