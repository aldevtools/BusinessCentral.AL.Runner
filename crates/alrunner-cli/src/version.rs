//! The one version line, shared by `--version` and the run header.

/// The version: the Cargo version, plus the build suffix (`+edge.YYYYMMDD`) on an edge build.
pub const VERSION: &str = env!("ALRUNNER_VERSION");
/// The commit the binary was built from (`build/commit.rs`).
pub const COMMIT: &str = env!("ALRUNNER_COMMIT");

/// `al-runner <version> (<commit>)`.
pub fn line() -> String {
    format!("al-runner {VERSION} ({COMMIT})")
}

/// The commit label logic of `build.rs`, compiled here too so its tests run with the crate's.
#[cfg(test)]
#[path = "../build/commit.rs"]
mod commit;

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn line_starts_with_the_cargo_version_and_has_the_commit() {
        let l = line();
        assert!(
            l.starts_with(&format!("al-runner {}", env!("CARGO_PKG_VERSION"))),
            "{l}"
        );
        assert!(l.ends_with(&format!(" ({})", env!("ALRUNNER_COMMIT"))), "{l}");
    }

    #[test]
    fn the_version_is_the_cargo_version_plus_an_optional_build_suffix() {
        let v = env!("ALRUNNER_VERSION");
        let rest = v.strip_prefix(env!("CARGO_PKG_VERSION")).expect(v);
        assert!(rest.is_empty() || rest.starts_with('+'), "{v}");
    }
}
