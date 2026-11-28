//! The commit label of a build (`ALRUNNER_COMMIT`, shown by `al-runner --version` and the run header) and the files
//! whose change must make cargo run `build.rs` again. Used by `build.rs`; `src/version.rs` compiles it for its tests.
//!
//! The label is the short hash of HEAD, plus `-dirty` when a tracked file differs from HEAD (issue 8984: binaries
//! built from several trees on one commit all showed that commit). Untracked files and submodules are not part of it.
//! The watched files are the ones that label reads: HEAD and the index of this worktree (a worktree keeps both under
//! `.git/worktrees/<name>/`, issue 8529), the branch refs, and every tracked file. Each watched path exists when the
//! script runs: cargo runs a script on every build while one of its watched paths is missing. Git runs with
//! `--no-optional-locks`, so it never rewrites the index it is watched through (which would make the next build run the
//! script again).

use std::path::{Path, PathBuf};
use std::process::Command;

/// `git --no-optional-locks -C dir <args>`.
fn git_command(dir: &Path, args: &[&str]) -> Command {
    let mut c = Command::new("git");
    c.arg("--no-optional-locks").arg("-C").arg(dir).args(args);
    c
}

/// The trimmed output of `git -C dir <args>`, `None` when git fails or prints nothing.
fn git(dir: &Path, args: &[&str]) -> Option<String> {
    let out = git_command(dir, args).output().ok()?;
    out.status
        .success()
        .then(|| String::from_utf8_lossy(&out.stdout).trim().to_string())
        .filter(|s| !s.is_empty())
}

/// The commit label of the tree at `dir`: `<short hash>` or `<short hash>-dirty`. `None` without git history (a source
/// archive). When git cannot say whether the tree is clean, the label says dirty: it never claims a clean tree it did
/// not see.
pub fn label(dir: &Path) -> Option<String> {
    let hash = git(dir, &["rev-parse", "--short=9", "HEAD"])?;
    let clean = git_command(dir, &["diff", "--quiet", "--ignore-submodules=all", "HEAD", "--"])
        .status()
        .is_ok_and(|s| s.success());
    Some(if clean { hash } else { format!("{hash}-dirty") })
}

/// The files whose change can change [`label`], each one that exists. Empty without git history.
pub fn watched(dir: &Path) -> Vec<PathBuf> {
    // One call: the top folder, then HEAD, the index, the packed refs and the branch refs of this worktree.
    let paths = git(
        dir,
        &[
            "rev-parse",
            "--show-toplevel",
            "--path-format=absolute",
            "--git-path",
            "HEAD",
            "--git-path",
            "index",
            "--git-path",
            "packed-refs",
            "--git-path",
            "refs/heads",
        ],
    )
    .unwrap_or_default();
    let mut lines = paths.lines().map(PathBuf::from);
    let Some(top) = lines.next() else {
        return Vec::new();
    };
    let mut out: Vec<PathBuf> = lines.collect();
    // `-s` gives the mode: a submodule (160000) is a folder of its own repository, not a file of this one.
    let files = git(&top, &["ls-files", "-s", "-z"]).unwrap_or_default();
    out.extend(files.split('\0').filter_map(|l| {
        let (meta, path) = l.split_once('\t')?;
        (!meta.starts_with("160000")).then(|| top.join(path))
    }));
    out.retain(|p| p.exists());
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    fn git(dir: &Path, args: &[&str]) -> String {
        let out = Command::new("git")
            .arg("-C")
            .arg(dir)
            .args([
                "-c",
                "user.name=t",
                "-c",
                "user.email=t@example.com",
                "-c",
                "commit.gpgsign=false",
            ])
            .args(args)
            .output()
            .unwrap();
        assert!(
            out.status.success(),
            "git {args:?}: {}",
            String::from_utf8_lossy(&out.stderr)
        );
        String::from_utf8_lossy(&out.stdout).trim().to_string()
    }

    /// A repository with one commit of `crates/a/src/lib.rs`, and a worktree of it on branch `b`; the package folder
    /// of the build script is `crates/a` in each.
    fn repo_and_worktree() -> (tempfile::TempDir, PathBuf, PathBuf) {
        let tmp = tempfile::tempdir().unwrap();
        let main = tmp.path().join("main");
        std::fs::create_dir_all(main.join("crates/a/src")).unwrap();
        git(&main, &["init", "-q", "-b", "main"]);
        std::fs::write(main.join("crates/a/src/lib.rs"), "// one\n").unwrap();
        git(&main, &["add", "."]);
        git(&main, &["commit", "-q", "-m", "one"]);
        let wt = tmp.path().join("wt");
        git(&main, &["worktree", "add", "-q", wt.to_str().unwrap(), "-b", "b"]);
        (tmp, main, wt)
    }

    // Issue 8529: in a worktree, HEAD lives under `.git/worktrees/<name>/HEAD`. Every watched path exists (a missing one
    // makes cargo run the script on every build), and the worktree's own HEAD is one of them.
    #[test]
    fn a_worktree_watches_its_own_head_and_every_watched_path_exists() {
        let (_tmp, main, wt) = repo_and_worktree();
        let pkg = wt.join("crates/a");
        let w = watched(&pkg);
        for p in &w {
            assert!(p.exists(), "{} does not exist: {w:?}", p.display());
        }
        let own_head = std::fs::canonicalize(main.join(".git/worktrees/wt/HEAD")).unwrap();
        let canon: Vec<PathBuf> = w.iter().map(|p| std::fs::canonicalize(p).unwrap()).collect();
        assert!(canon.contains(&own_head), "{canon:?}");
    }

    // Issue 8984: a build from a tree with an uncommitted change says so; a build from a clean tree does not. The label
    // follows a new commit.
    #[test]
    fn the_label_is_the_commit_and_says_dirty_for_a_changed_tracked_file() {
        let (_tmp, _main, wt) = repo_and_worktree();
        let pkg = wt.join("crates/a");
        let head = git(&wt, &["rev-parse", "--short=9", "HEAD"]);
        assert_eq!(label(&pkg).as_deref(), Some(head.as_str()));
        std::fs::write(wt.join("crates/a/src/lib.rs"), "// two\n").unwrap();
        assert_eq!(label(&pkg), Some(format!("{head}-dirty")));
        git(&wt, &["commit", "-q", "-am", "two"]);
        let next = git(&wt, &["rev-parse", "--short=9", "HEAD"]);
        assert_ne!(next, head);
        assert_eq!(label(&pkg).as_deref(), Some(next.as_str()));
    }

    // An edit of a tracked file must make cargo run the script again (its label turns dirty): every tracked file is
    // watched. An untracked file is not part of the label, so it is not watched.
    #[test]
    fn every_tracked_file_is_watched_and_an_untracked_one_is_not() {
        let (_tmp, _main, wt) = repo_and_worktree();
        std::fs::write(wt.join("crates/a/src/untracked.rs"), "").unwrap();
        let canon: Vec<PathBuf> = watched(&wt.join("crates/a"))
            .iter()
            .map(|p| std::fs::canonicalize(p).unwrap())
            .collect();
        let tracked = std::fs::canonicalize(wt.join("crates/a/src/lib.rs")).unwrap();
        let untracked = std::fs::canonicalize(wt.join("crates/a/src/untracked.rs")).unwrap();
        assert!(canon.contains(&tracked), "{canon:?}");
        assert!(!canon.contains(&untracked), "{canon:?}");
    }

    #[test]
    fn a_folder_without_git_history_has_no_label_and_watches_nothing() {
        let tmp = tempfile::tempdir().unwrap();
        assert_eq!(label(tmp.path()), None);
        assert!(watched(tmp.path()).is_empty());
    }
}
