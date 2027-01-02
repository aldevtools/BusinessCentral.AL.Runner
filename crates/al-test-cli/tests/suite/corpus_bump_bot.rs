//! The corpus bump bot (`.github/workflows/corpus-bump-bot.yml`, `tools/corpus_bump_bot.sh`,
//! `tools/corpus_bump_report.py`): on a schedule it looks for a green corpus CI run newer than the pin, makes
//! the mechanical part of the bump (pin, oracle, harness counts, not-passing lists) on a branch `corpus-bump/<commit>` and opens a
//! pull request whose body lists what is left for a person. Its safety properties:
//!
//! - it never merges, never turns on auto-merge and never force-pushes; it pushes only its own branches;
//! - under `metrics/` it writes only the not-passing lists (ADR-065), and there only lines for cases the base oracle
//!   lacks and deletions: a line for a case the base oracle had is a regression, the owner's decision (CLAUDE.md
//!   hard rule 2);
//! - no workflow token gets `contents: write`: the push uses a deploy key (secret `REGEN_BOT_DEPLOY_KEY`);
//! - what needs judgment (a regression, a new failure, a landed awaiting assumption, a corpus guard
//!   without a gate, a harness count) is listed in the pull request, never decided by the bot.

use std::path::{Path, PathBuf};
use std::process::{Command, Output};

fn root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("../..")
        .canonicalize()
        .unwrap()
}

fn read(rel: &str) -> String {
    std::fs::read_to_string(root().join(rel)).unwrap()
}

fn git(dir: &Path, args: &[&str]) -> String {
    let o = Command::new("git")
        .arg("-C")
        .arg(dir)
        .args([
            "-c",
            "user.name=t",
            "-c",
            "user.email=t@t",
            "-c",
            "commit.gpgsign=false",
            "-c",
            "protocol.file.allow=always",
        ])
        .args(args)
        .output()
        .unwrap();
    assert!(
        o.status.success(),
        "git {args:?}: {}",
        String::from_utf8_lossy(&o.stderr)
    );
    String::from_utf8_lossy(&o.stdout).trim().to_string()
}

fn put(dir: &Path, name: &str, text: &str) {
    let p = dir.join(name);
    std::fs::create_dir_all(p.parent().unwrap()).unwrap();
    std::fs::write(p, text).unwrap();
}

fn text(o: &Output) -> String {
    format!(
        "{}{}",
        String::from_utf8_lossy(&o.stdout),
        String::from_utf8_lossy(&o.stderr)
    )
}

/// Runs a script; a fake `gh` written by another test thread can make the exec fail with ETXTBSY for a moment
/// (see `corpus_bump_script.rs`), so that one error is retried.
fn run(cmd: impl Fn() -> Command) -> Output {
    for _ in 0..20 {
        let o = cmd().output().unwrap();
        if !text(&o).contains("Text file busy") {
            return o;
        }
        std::thread::sleep(std::time::Duration::from_millis(50));
    }
    panic!("stayed busy");
}

// ---------------------------------------------------------------------------------------------------
// The workflow.

fn workflow() -> String {
    read(".github/workflows/corpus-bump-bot.yml")
}

/// The lines that are not YAML comments, so that the header may name what the bot does not do.
fn code(text: &str) -> String {
    text.lines()
        .filter(|l| !l.trim_start().starts_with('#'))
        .collect::<Vec<_>>()
        .join("\n")
}

#[test]
fn the_workflow_never_merges_and_never_force_pushes() {
    let w = code(&workflow());
    for bad in [
        "gh pr merge",
        "--auto",
        "--force",
        "push -f",
        "--admin",
        "gh pr review",
        "enablePullRequestAutoMerge",
        "refs/heads/main",
    ] {
        assert!(!w.contains(bad), "the bot must not use `{bad}`:\n{w}");
    }
    let pushes: Vec<&str> = w.lines().filter(|l| l.contains("git push")).collect();
    assert!(!pushes.is_empty(), "the bot pushes its branch");
    for p in pushes {
        assert!(
            p.contains("HEAD:refs/heads/corpus-bump/"),
            "the bot pushes only its own corpus-bump/ branch: {p}"
        );
    }
    assert!(w.contains("gh pr create"), "the bot opens a pull request");
    assert!(w.contains("--base main"), "{w}");
}

/// Least privilege: nothing is granted at the top, the job reads contents and writes only pull requests, and the
/// branch is pushed over SSH with a deploy key (still named after the retired regen bot). No other secret is used.
/// ADR-081 decision 2: the area issues move only for a bump that committed and opened its pull request, after
/// `gh pr create`, with the new pin; the bump itself (tools/corpus_bump_bot.sh) writes no issue.
#[test]
fn the_area_issues_follow_only_an_opened_bump_pull_request() {
    let w = code(&workflow());
    let at = |needle: &str| w.find(needle).unwrap_or_else(|| panic!("missing: {needle}\n{w}"));
    let issues = at(
        r#"python3 -I tools/corpus_bump_area_issues.py --link metrics/awaiting-pending.txt --pin "$SHA" "$RUNNER_TEMP/bump/awaiting.txt""#,
    );
    assert!(at("gh pr create") < issues, "{w}");
    assert!(at("the bump made no commit; nothing pushed") < issues, "{w}");
    // The issue numbers are linked in the removal list and committed to the branch after the pull request opened.
    assert!(
        issues < at("Link the area issues of the pending removals (ADR-081)"),
        "{w}"
    );
    let bot = read("tools/corpus_bump_bot.sh");
    assert!(
        !bot.contains("corpus_bump_area_issues.py"),
        "the bump writes no issue before it commits"
    );
}

/// The close pass reads the registry of main: the binary built from the main checkout, before the bump runs (the
/// bump edits the tree), and it is the only closer of area issues.
#[test]
fn the_area_issues_are_closed_only_by_the_registry_of_main() {
    let w = code(&workflow());
    let at = |needle: &str| w.find(needle).unwrap_or_else(|| panic!("missing: {needle}\n{w}"));
    let close = at(r#"python3 -I tools/corpus_bump_area_issues.py --close-served "$RUNNER_TEMP/registry.txt""#);
    assert!(
        at("cargo build --release -p al-test-cli") < at("--list-assumptions > "),
        "{w}"
    );
    assert!(
        at("--list-assumptions > ") < close && close < at("tools/corpus_bump_bot.sh bump"),
        "{w}"
    );
    assert_eq!(w.matches("--close-served").count(), 1, "{w}");
}

#[test]
fn no_workflow_token_gets_contents_write() {
    let w = workflow();
    assert!(w.contains("\npermissions: {}\n"), "no workflow-wide grant:\n{w}");
    let grants: Vec<&str> = w
        .lines()
        .map(str::trim)
        .filter(|l| l.ends_with(": write") || l.ends_with(": read"))
        .collect();
    // `issues: write` only for the area issues of ADR-081 decision 2 (tools/corpus_bump_area_issues.py).
    assert_eq!(
        grants,
        ["contents: read", "pull-requests: write", "issues: write"],
        "{w}"
    );
    assert!(
        w.contains("ssh-key: ${{ secrets.REGEN_BOT_DEPLOY_KEY }}"),
        "the push uses the deploy key:\n{w}"
    );
    assert_eq!(w.matches("secrets.").count(), 1, "no other secret:\n{w}");
}

#[test]
fn the_workflow_runs_on_a_schedule_one_at_a_time_and_leaves_existing_work_alone() {
    let w = workflow();
    assert!(w.contains("schedule:") && w.contains("cron:"), "{w}");
    assert!(w.contains("workflow_dispatch:"), "{w}");
    assert!(w.contains("cancel-in-progress: false"), "one bot run at a time");
    assert!(w.contains("tools/corpus_bump_bot.sh find"), "{w}");
    assert!(w.contains("tools/corpus_bump_bot.sh bump"), "{w}");
    // One open bot pull request at a time, and a branch that exists is never pushed again.
    assert!(w.contains("gh pr list") && w.contains("corpus-bump/"), "{w}");
    assert!(w.contains("git ls-remote"), "{w}");
}

/// A pull request opened with the workflow token starts no `pull_request` workflow, so CI runs on the push of
/// the bot's branch. The required checks of the ruleset `main` match by name, which a push run satisfies.
#[test]
fn ci_runs_on_the_bot_branches() {
    let ci = read(".github/workflows/ci.yml");
    let on = &ci[ci.find("\non:\n").unwrap()..ci.find("\npermissions:").unwrap()];
    assert!(on.contains("'corpus-bump/**'"), "{on}");
}

// ---------------------------------------------------------------------------------------------------
// `tools/corpus_bump_bot.sh find`.

/// A corpus repository: `master` has the pin and two later commits, `side` a commit master lacks.
struct Corpus {
    dir: tempfile::TempDir,
    pin: String,
    b: String,
    c: String,
    side: String,
}

fn corpus() -> Corpus {
    let dir = tempfile::tempdir().unwrap();
    let r = dir.path().join("corpus");
    std::fs::create_dir_all(r.join("tests")).unwrap();
    git(&r, &["init", "-q", "-b", "master"]);
    let commit = |name: &str| {
        std::fs::write(r.join("tests").join(name), name).unwrap();
        git(&r, &["add", "."]);
        git(&r, &["commit", "-qm", name]);
        git(&r, &["rev-parse", "HEAD"])
    };
    let pin = commit("a.al");
    let b = commit("b.al");
    let c = commit("c.al");
    git(&r, &["checkout", "-qb", "side"]);
    std::fs::write(r.join("tests/s.al"), "s").unwrap();
    git(&r, &["add", "."]);
    git(&r, &["commit", "-qm", "s"]);
    let side = git(&r, &["rev-parse", "HEAD"]);
    git(&r, &["checkout", "-q", "master"]);
    Corpus { dir, pin, b, c, side }
}

/// Artifacts of a complete run: the oracle and the OnPrem file per leg.
fn full_artifacts() -> String {
    let mut a = Vec::new();
    let mut id = 100;
    for leg in ["27.5", "28.5", "29.0"] {
        for size in [1000, 2000] {
            id += 1;
            a.push(format!(
                r#"{{"id":{id},"name":"junit-test-results-{leg}","size_in_bytes":{size}}}"#
            ));
        }
    }
    format!(r#"{{"artifacts":[{}]}}"#, a.join(","))
}

/// A zip holding one JUnit file without provenance properties (a corpus run from before ADR-077), written to
/// `dir/plain.zip`: the fake `gh` serves it for every artifact download, since a dry run reads the files.
fn plain_zip(dir: &Path) {
    let src = dir.join("plain");
    std::fs::create_dir_all(&src).unwrap();
    std::fs::write(src.join("junit-al-language.xml"), "<testsuites/>").unwrap();
    let st = Command::new("zip")
        .current_dir(&src)
        .args(["-q", &format!("{}/plain.zip", dir.display()), "junit-al-language.xml"])
        .status()
        .unwrap();
    assert!(st.success());
}

/// A fake `gh` whose green runs are push runs only.
fn fake_gh(dir: &Path, runs: &[(u64, &str, bool)]) -> PathBuf {
    fake_gh_by_event(dir, runs, &[])
}

/// A fake `gh`: `run list --event push` answers the green push runs and `run list --event schedule` the green
/// nightly runs (each newest first; a run's `createdAt` grows with its id), `run view ID` and
/// `api .../runs/ID/artifacts` answer per run, every artifact download `plain.zip`. Each `run list` call is
/// appended to `list-args`.
fn fake_gh_by_event(dir: &Path, push: &[(u64, &str, bool)], schedule: &[(u64, &str, bool)]) -> PathBuf {
    for (event, runs) in [("push", push), ("schedule", schedule)] {
        let list: Vec<String> = runs
            .iter()
            .map(|(id, sha, _)| {
                format!(
                    r#"{{"databaseId":{id},"headSha":"{sha}","createdAt":"2026-11-18T{:02}:00:00Z"}}"#,
                    id % 24
                )
            })
            .collect();
        std::fs::write(dir.join(format!("list-{event}.json")), format!("[{}]", list.join(","))).unwrap();
    }
    for (id, sha, complete) in push.iter().chain(schedule) {
        std::fs::write(
            dir.join(format!("view-{id}.json")),
            format!(r#"{{"status":"completed","conclusion":"success","headSha":"{sha}"}}"#),
        )
        .unwrap();
        let arts = if *complete {
            full_artifacts()
        } else {
            r#"{"artifacts":[]}"#.to_string()
        };
        std::fs::write(dir.join(format!("arts-{id}.json")), arts).unwrap();
    }
    plain_zip(dir);
    let d = dir.display();
    let gh = dir.join("gh");
    std::fs::write(
        &gh,
        format!(
            r#"#!/bin/bash
case "$*" in
  *"run list"*"--event push"*) echo "$*" >> {d}/list-args; cat {d}/list-push.json ;;
  *"run list"*"--event schedule"*) echo "$*" >> {d}/list-args; cat {d}/list-schedule.json ;;
  *"run list"*"--event workflow_dispatch"*) echo "$*" >> {d}/list-args; echo '[]' ;;
  *"run view"*) cat {d}/view-$3.json ;;
  */zip*) cat {d}/plain.zip ;;
  *"/artifacts?"*) id=${{2#*runs/}}; cat {d}/arts-${{id%%/*}}.json ;;
  *) echo "unexpected gh $*" >&2; exit 9 ;;
esac
"#
        ),
    )
    .unwrap();
    Command::new("chmod").arg("+x").arg(&gh).status().unwrap();
    gh
}

fn find(c: &Corpus, gh: &Path) -> Output {
    run(|| {
        let mut cmd = Command::new("bash");
        cmd.arg(root().join("tools/corpus_bump_bot.sh"))
            .arg("find")
            .env("CORPUS_BUMP_GH", gh)
            .env("CORPUS_BUMP_CORPUS", c.dir.path().join("corpus"))
            .env("CORPUS_BUMP_NO_FETCH", "1")
            .env("CORPUS_BUMP_BOT_PIN", &c.pin);
        cmd
    })
}

#[test]
fn find_picks_the_newest_green_run_after_the_pin() {
    let c = corpus();
    let g = tempfile::tempdir().unwrap();
    let gh = fake_gh(g.path(), &[(3, &c.c, true), (2, &c.b, true), (1, &c.pin, true)]);
    let o = find(&c, &gh);
    assert!(o.status.success(), "{}", text(&o));
    let out = String::from_utf8_lossy(&o.stdout);
    assert_eq!(out, format!("run=3\nsha={}\n", c.c), "{}", text(&o));
}

/// A pull request run of the corpus tests only the changed files (run 41182315237: 27 cases where the oracle
/// has 19831), and its commit can be on master with the files of the merge. The bot lists the green push runs and
/// the green nightly (schedule) runs on master (owner, 2026-11-18) and the green full runs started by hand on master
/// (workflow_dispatch, owner 2026-12-02), nothing else.
#[test]
fn find_asks_only_for_push_schedule_and_by_hand_runs_on_master() {
    let c = corpus();
    let g = tempfile::tempdir().unwrap();
    let gh = fake_gh(g.path(), &[(2, &c.b, true)]);
    let o = find(&c, &gh);
    assert!(o.status.success(), "{}", text(&o));
    let args = std::fs::read_to_string(g.path().join("list-args")).unwrap();
    let calls: Vec<&str> = args.lines().collect();
    assert_eq!(calls.len(), 3, "{args}");
    for call in &calls {
        assert!(call.contains("--branch master"), "{args}");
        assert!(call.contains("--status success"), "{args}");
    }
    assert!(calls.iter().any(|l| l.contains("--event push")), "{args}");
    assert!(calls.iter().any(|l| l.contains("--event schedule")), "{args}");
    assert!(calls.iter().any(|l| l.contains("--event workflow_dispatch")), "{args}");
}

/// When master does not move after a run the bump checks refuse, the nightly on master is the only run left to bump
/// from: the bot takes a green nightly that is newer than every green push run.
#[test]
fn find_picks_a_green_nightly_newer_than_the_push_runs() {
    let c = corpus();
    let g = tempfile::tempdir().unwrap();
    let gh = fake_gh_by_event(g.path(), &[(2, &c.b, true)], &[(3, &c.c, true), (1, &c.pin, true)]);
    let o = find(&c, &gh);
    assert!(o.status.success(), "{}", text(&o));
    assert_eq!(
        String::from_utf8_lossy(&o.stdout),
        format!("run=3\nsha={}\n", c.c),
        "{}",
        text(&o)
    );
}

/// Push and nightly runs are tried newest first, whatever their event: a newer push run wins over an older nightly,
/// and a nightly the bump checks refuse falls back to the next older run.
#[test]
fn find_tries_push_and_nightly_runs_newest_first() {
    let c = corpus();
    let g = tempfile::tempdir().unwrap();
    let gh = fake_gh_by_event(g.path(), &[(4, &c.c, true)], &[(3, &c.b, true)]);
    let o = find(&c, &gh);
    assert!(o.status.success(), "{}", text(&o));
    assert_eq!(
        String::from_utf8_lossy(&o.stdout),
        format!("run=4\nsha={}\n", c.c),
        "{}",
        text(&o)
    );

    let g = tempfile::tempdir().unwrap();
    // Nightly 5 lacks its artifacts; push run 4 is the newest acceptable one.
    let gh = fake_gh_by_event(g.path(), &[(4, &c.c, true)], &[(5, &c.c, false), (3, &c.b, true)]);
    let o = find(&c, &gh);
    assert!(o.status.success(), "{}", text(&o));
    assert_eq!(
        String::from_utf8_lossy(&o.stdout),
        format!("run=4\nsha={}\n", c.c),
        "{}",
        text(&o)
    );
    assert!(text(&o).contains("run 5: refused by the bump checks"), "{}", text(&o));
}

/// A nightly whose commit master lacks is skipped like such a push run.
#[test]
fn find_skips_a_nightly_off_master() {
    let c = corpus();
    let g = tempfile::tempdir().unwrap();
    let gh = fake_gh_by_event(g.path(), &[(2, &c.b, true)], &[(3, &c.side, true)]);
    let o = find(&c, &gh);
    assert!(o.status.success(), "{}", text(&o));
    assert_eq!(
        String::from_utf8_lossy(&o.stdout),
        format!("run=2\nsha={}\n", c.b),
        "{}",
        text(&o)
    );
}

#[test]
fn find_skips_a_run_that_fails_the_bump_checks_and_one_off_master() {
    let c = corpus();
    let g = tempfile::tempdir().unwrap();
    // Run 4 tested a commit master lacks; run 3 lacks its artifacts.
    let gh = fake_gh(g.path(), &[(4, &c.side, true), (3, &c.c, false), (2, &c.b, true)]);
    let o = find(&c, &gh);
    assert!(o.status.success(), "{}", text(&o));
    assert_eq!(
        String::from_utf8_lossy(&o.stdout),
        format!("run=2\nsha={}\n", c.b),
        "{}",
        text(&o)
    );
}

#[test]
fn find_prints_nothing_when_no_green_run_is_newer_than_the_pin() {
    let c = corpus();
    let g = tempfile::tempdir().unwrap();
    let gh = fake_gh(g.path(), &[(1, &c.pin, true)]);
    let o = find(&c, &gh);
    assert!(o.status.success(), "{}", text(&o));
    assert_eq!(String::from_utf8_lossy(&o.stdout), "", "{}", text(&o));
}

// ---------------------------------------------------------------------------------------------------
// `tools/corpus_bump_bot.sh commit REPO SHA RUN`.

/// A runner repository with a corpus submodule at the old commit, an oracle, a not-passing list, the harness and code.
struct Runner {
    dir: tempfile::TempDir,
    corpus: Corpus,
}

const BASE: &str = "# header\n100 A\n100 B\n";

fn runner() -> Runner {
    let c = corpus();
    let dir = tempfile::tempdir().unwrap();
    let r = dir.path();
    git(r, &["init", "-q", "-b", "main"]);
    let src = c.dir.path().join("corpus");
    git(r, &["submodule", "add", "-q", src.to_str().unwrap(), "corpus"]);
    git(&r.join("corpus"), &["checkout", "-q", &c.pin]);
    put(r, "oracle/oracle.toml", &format!("corpus_commit = \"{}\"\n", c.pin));
    put(r, "oracle/29/junit.xml", "<testsuites/>\n");
    put(r, "metrics/29/not-passing.txt", BASE);
    put(r, "metrics/29/work.json", "{}\n");
    put(r, "crates/al-test-cli/tests/corpus_harness.rs", "// 10\n");
    put(r, "src/main.rs", "fn main() {}\n");
    git(r, &["add", "-A"]);
    git(r, &["commit", "-qm", "start"]);
    Runner { dir, corpus: c }
}

/// The mechanical bump to commit `c`: the submodule, the oracle and the harness counts.
fn bump_files(r: &Runner) {
    let p = r.dir.path();
    git(&p.join("corpus"), &["checkout", "-q", &r.corpus.c]);
    put(
        p,
        "oracle/oracle.toml",
        &format!("corpus_commit = \"{}\"\n", r.corpus.c),
    );
    put(p, "oracle/29/junit.xml", "<testsuites tests=\"1\"/>\n");
    put(p, "crates/al-test-cli/tests/corpus_harness.rs", "// 11\n");
}

fn commit(r: &Runner, sha: &str) -> Output {
    commit_with(r, sha, 0)
}

/// `commit`, with a stand-in for `al-test-cli --list-changes HEAD` that exits with `cli_code` (1: a list gained a
/// line for a case the base oracle had).
fn commit_with(r: &Runner, sha: &str, cli_code: i32) -> Output {
    commit_in(r, sha, cli_code, None)
}

/// `commit_with`, run as the end of `bump` runs it: `out` is the bump's output folder (the script reads `$out`).
fn commit_in(r: &Runner, sha: &str, cli_code: i32, out: Option<&Path>) -> Output {
    // Inside .git, so the status of the repository does not see it.
    let cli = r.dir.path().join(".git/fake-cli.sh");
    std::fs::write(&cli, format!("#!/bin/sh\necho \"list changes $*\"\nexit {cli_code}\n")).unwrap();
    // A stand-in for the generator test of a corpus table (`tools/corpus_tables.sh check`): it passes only when
    // the Windows language table holds what the "generator" writes.
    let cargo = r.dir.path().join(".git/fake-cargo.sh");
    std::fs::write(
        &cargo,
        "#!/bin/sh\ncase \"$*\" in *\"--test windows_language_rows\"*) grep -qx generated crates/al-vm/src/platform/windows_language_rows.rs ;; *) exit 1 ;; esac\n",
    )
    .unwrap();
    Command::new("chmod").arg("+x").arg(&cli).arg(&cargo).status().unwrap();
    run(|| {
        let mut cmd = Command::new("bash");
        cmd.arg(root().join("tools/corpus_bump_bot.sh"))
            .args(["commit"])
            .arg(r.dir.path())
            .args([sha, "77"])
            .env("CORPUS_BUMP_BOT_CLI", &cli)
            .env("CORPUS_TABLES_CARGO", &cargo)
            .envs(out.map(|o| ("out", o)))
            .env("CORPUS_BUMP_BOT_NAME", "t")
            .env("CORPUS_BUMP_BOT_EMAIL", "t@t")
            .env("GIT_CONFIG_COUNT", "1")
            .env("GIT_CONFIG_KEY_0", "commit.gpgsign")
            .env("GIT_CONFIG_VALUE_0", "false");
        cmd
    })
}

fn commits(r: &Runner) -> usize {
    git(r.dir.path(), &["rev-list", "--count", "HEAD"]).parse().unwrap()
}

#[test]
fn commit_makes_one_commit_of_the_pin_oracle_and_harness() {
    let r = runner();
    bump_files(&r);
    let sha = r.corpus.c.clone();
    let o = commit(&r, &sha);
    assert!(o.status.success(), "{}", text(&o));
    assert_eq!(commits(&r), 2);
    let msg = git(r.dir.path(), &["log", "-1", "--format=%B"]);
    assert!(msg.contains(&sha[..12]), "{msg}");
    assert!(!msg.contains("[skip ci]"), "CI must run on the bump: {msg}");
    let files = git(r.dir.path(), &["show", "--name-only", "--format=", "HEAD"]);
    let mut files: Vec<&str> = files.lines().collect();
    files.sort();
    assert_eq!(
        files,
        [
            "corpus",
            "crates/al-test-cli/tests/corpus_harness.rs",
            "oracle/29/junit.xml",
            "oracle/oracle.toml"
        ]
    );
    assert!(git(r.dir.path(), &["status", "--porcelain"]).is_empty());
}

/// ADR-065: the bump's list changes (lines for new cases, deleted stale lines) are committed with it, once
/// `al-test-cli --list-changes HEAD` finds no line for a case the base oracle had.
#[test]
fn commit_takes_the_list_changes_of_the_bump() {
    let r = runner();
    bump_files(&r);
    put(
        r.dir.path(),
        "metrics/29/not-passing.txt",
        "# header\n100 A\n200 NewCase\n",
    );
    let o = commit(&r, &r.corpus.c.clone());
    assert!(o.status.success(), "{}", text(&o));
    let files = git(r.dir.path(), &["show", "--name-only", "--format=", "HEAD"]);
    assert!(files.lines().any(|l| l == "metrics/29/not-passing.txt"), "{files}");
}

/// A list line for a case the base oracle had hides a regression: the bot never commits one.
#[test]
fn commit_refuses_a_list_line_for_a_case_the_base_oracle_had() {
    let r = runner();
    bump_files(&r);
    put(
        r.dir.path(),
        "metrics/29/not-passing.txt",
        "# header\n100 A\n100 B\n100 C\n",
    );
    let o = commit_with(&r, &r.corpus.c.clone(), 1);
    assert!(!o.status.success());
    let t = text(&o);
    assert!(t.contains("regression") && t.contains("list changes --root"), "{t}");
    assert_eq!(commits(&r), 1, "nothing committed");
}

/// ADR-065 amendment 1: a bump moves a strict-order list line of a renamed case to its new key, and the bot commits it
/// once `al-test-cli --list-changes HEAD` passes (it exits 3 when that list gained a line).
#[test]
fn commit_takes_a_moved_strict_list_line_and_refuses_one_list_changes_rejects() {
    let r = runner();
    bump_files(&r);
    put(
        r.dir.path(),
        "metrics/29/strict-order-not-run.txt",
        "# header\n100 NewKey\n",
    );
    let o = commit(&r, &r.corpus.c.clone());
    assert!(o.status.success(), "{}", text(&o));
    let files = git(r.dir.path(), &["show", "--name-only", "--format=", "HEAD"]);
    assert!(
        files.lines().any(|l| l == "metrics/29/strict-order-not-run.txt"),
        "{files}"
    );
    let r = runner();
    bump_files(&r);
    put(
        r.dir.path(),
        "metrics/29/strict-order-not-run.txt",
        "# header\n100 Added\n",
    );
    let o = commit_with(&r, &r.corpus.c.clone(), 3);
    assert!(!o.status.success(), "{}", text(&o));
    assert_eq!(commits(&r), 1, "nothing committed");
}

/// ADR-065 amendment 1, item 2: a passing case the rename map sends to no oracle changes no list, so the bot runs
/// `al-test-cli --list-changes HEAD` on every bump; its exit 4 stops the commit.
#[test]
fn commit_refuses_a_bump_list_changes_rejects_with_no_list_changed() {
    let r = runner();
    bump_files(&r);
    let o = commit_with(&r, &r.corpus.c.clone(), 4);
    assert!(!o.status.success(), "{}", text(&o));
    assert!(text(&o).contains("list changes --root"), "{}", text(&o));
    assert_eq!(commits(&r), 1, "nothing committed");
}

/// Under `metrics/` a bump writes the not-passing and strict-order lists only.
#[test]
fn commit_refuses_any_other_metrics_change() {
    let r = runner();
    bump_files(&r);
    put(r.dir.path(), "metrics/29/work.json", "{\"more\": 1}\n");
    let o = commit(&r, &r.corpus.c.clone());
    assert!(!o.status.success());
    assert!(text(&o).contains("metrics/29/work.json"), "{}", text(&o));
    assert_eq!(commits(&r), 1);
}

#[test]
fn commit_refuses_a_path_outside_the_bump() {
    let r = runner();
    bump_files(&r);
    put(r.dir.path(), "src/main.rs", "fn main() { evil() }\n");
    let o = commit(&r, &r.corpus.c.clone());
    assert!(!o.status.success());
    assert!(text(&o).contains("src/main.rs"), "{}", text(&o));
    assert_eq!(commits(&r), 1);
}

/// Never weaken an oracle (CLAUDE.md hard rule 2): a JUnit file with fewer cases than before is refused.
#[test]
fn commit_refuses_an_oracle_that_shrinks() {
    let r = runner();
    let two = "<testsuites><testcase classname=\"C\" name=\"a\"/><testcase classname=\"C\" name=\"b\"/></testsuites>\n";
    put(r.dir.path(), "oracle/29/junit.xml", two);
    git(r.dir.path(), &["commit", "-qam", "two cases"]);
    let before = commits(&r);
    bump_files(&r);
    put(
        r.dir.path(),
        "oracle/29/junit.xml",
        "<testsuites><testcase classname=\"C\" name=\"a\"/></testsuites>\n",
    );
    let o = commit(&r, &r.corpus.c.clone());
    assert!(!o.status.success(), "{}", text(&o));
    assert!(text(&o).contains("oracle/29/junit.xml"), "{}", text(&o));
    assert_eq!(commits(&r), before, "nothing committed");
}

#[test]
fn commit_refuses_a_pin_that_is_not_the_target() {
    let r = runner();
    bump_files(&r);
    let o = commit(&r, &r.corpus.b.clone());
    assert!(!o.status.success());
    assert!(text(&o).contains("corpus"), "{}", text(&o));
    assert_eq!(commits(&r), 1);
}

/// ADR-065 amendment 2, step 3: the bump rewrites the citations by name of `crates/` and `docs/` (`al-test-cli
/// --rewrite-citations`), and the bot commits a file there only when every changed line holds a citation token.
#[test]
fn commit_takes_rewritten_citation_lines_and_refuses_other_code_changes() {
    let token = |name: &str| format!("{}:\"{name}\"/A", "corpus");
    let r = runner();
    let p = r.dir.path();
    let shapes = format!("{}:table:\"S\", {}:\"LT Old\"/A#'x'", "corpus", "corpus");
    put(
        p,
        "crates/x/src/a.rs",
        &format!("fn a() {{}}\n// pinned ({}) and {shapes}\n", token("LT Old")),
    );
    git(p, &["add", "-A"]);
    git(p, &["commit", "-qm", "cite"]);
    bump_files(&r);
    // Every shape of the token: a kind, a quoted member, a cell with a doubled quote.
    let shapes = format!("{}:table:\"T\", {}:\"LT New\"/\"A B\"#'it''s'", "corpus", "corpus");
    put(
        p,
        "crates/x/src/a.rs",
        &format!("fn a() {{}}\n// pinned ({}) and {shapes}\n", token("LT New")),
    );
    let o = commit(&r, &r.corpus.c.clone());
    assert!(o.status.success(), "{}", text(&o));
    let files = git(p, &["show", "--name-only", "--format=", "HEAD"]);
    assert!(files.lines().any(|l| l == "crates/x/src/a.rs"), "{files}");
    // Code changed on a line that holds a token is no rewrite either: refused (review r1 of PR 9454, L2). So is a token
    // line added or removed, not rewritten.
    for (before, after) in [("let x = 1; // ", "let x = 2; // "), ("", "fn evil() {}\n// ")] {
        let r = runner();
        let p = r.dir.path();
        put(p, "crates/x/src/c.rs", &format!("{before}{}\n", token("LT Old")));
        git(p, &["add", "-A"]);
        git(p, &["commit", "-qm", "cite"]);
        bump_files(&r);
        put(p, "crates/x/src/c.rs", &format!("{after}{}\n", token("LT New")));
        let o = commit(&r, &r.corpus.c.clone());
        assert!(!o.status.success(), "{after}: {}", text(&o));
        assert!(text(&o).contains("crates/x/src/c.rs"), "{}", text(&o));
    }
    // A change of a line without a token is no rewrite: refused.
    let r = runner();
    let p = r.dir.path();
    bump_files(&r);
    put(p, "crates/x/src/b.rs", "fn b() {}\n");
    let o = commit(&r, &r.corpus.c.clone());
    assert!(!o.status.success());
    assert!(text(&o).contains("crates/x/src/b.rs"), "{}", text(&o));
}

/// Corpus-detach step 4: the strict-order list names codeunits by token (`al_test_cli::strict_order`), so the bump
/// rewrites it too; the bot commits it when every changed line holds a token, and refuses any other change of it.
#[test]
fn commit_takes_a_rewritten_strict_order_list_and_refuses_other_changes() {
    let list = al_test_cli::strict_order::LIST;
    let token = |name: &str| format!("{}:\"{name}\"", "corpus");
    for (after, takes) in [
        (token("LT New"), true),
        (format!("{}\n{}", token("LT Old"), token("LT Added")), false),
    ] {
        let r = runner();
        let p = r.dir.path();
        put(p, list, &format!("# order probes\n{}\n", token("LT Old")));
        git(p, &["add", "-A"]);
        git(p, &["commit", "-qm", "list"]);
        bump_files(&r);
        put(p, list, &format!("# order probes\n{after}\n"));
        let o = commit(&r, &r.corpus.c.clone());
        assert_eq!(o.status.success(), takes, "{after}: {}", text(&o));
        if takes {
            let files = git(p, &["show", "--name-only", "--format=", "HEAD"]);
            assert!(files.lines().any(|l| l == list), "{files}");
        } else {
            assert!(text(&o).contains(list), "{}", text(&o));
        }
    }
}

/// Corpus-detach step 4c: a neighbor folder's `differences.tsv` names its PINNED cases by token, so the bump rewrites
/// it too (review r1 of PR 9588, MED 2); the bot commits it when every changed line holds a token, and refuses any
/// other change of it.
#[test]
fn commit_takes_a_rewritten_neighbor_entry_and_refuses_other_changes() {
    let tsv = "tests/neighbors/topic/differences.tsv";
    let token = |name: &str| format!("{}:\"{name}\"/T", "corpus");
    for (after, takes) in [
        (format!("P::A\tPINNED {}\n", token("LT New")), true),
        (format!("P::A\tPINNED {}\nP::B\tREFUSED x\n", token("LT Old")), false),
    ] {
        let r = runner();
        let p = r.dir.path();
        put(p, tsv, &format!("P::A\tPINNED {}\n", token("LT Old")));
        git(p, &["add", "-A"]);
        git(p, &["commit", "-qm", "neighbor"]);
        bump_files(&r);
        put(p, tsv, &after);
        let o = commit(&r, &r.corpus.c.clone());
        assert_eq!(o.status.success(), takes, "{after}: {}", text(&o));
        if takes {
            let files = git(p, &["show", "--name-only", "--format=", "HEAD"]);
            assert!(files.lines().any(|l| l == tsv), "{files}");
        } else {
            assert!(text(&o).contains(tsv), "{}", text(&o));
        }
    }
    // Any other file of a neighbor folder is no rewrite: refused.
    let r = runner();
    let p = r.dir.path();
    bump_files(&r);
    put(p, "tests/neighbors/topic/src/a.al", "codeunit 50100 X { }\n");
    let o = commit(&r, &r.corpus.c.clone());
    assert!(!o.status.success(), "{}", text(&o));
}

/// The citation guard reads the whole change against HEAD, as the bot commits the whole file: a staged code change
/// under an unstaged citation rewrite is refused, and a fully staged citation rewrite is taken (review of PR 9614).
#[test]
fn the_citation_guard_reads_staged_changes_too() {
    let token = |name: &str| format!("{}:\"{name}\"/A", "corpus");
    let setup = || {
        let r = runner();
        let p = r.dir.path().to_path_buf();
        put(
            &p,
            "crates/x/src/c.rs",
            &format!("fn c() {{}}\n// {}\n", token("LT Old")),
        );
        git(&p, &["add", "-A"]);
        git(&p, &["commit", "-qm", "cite"]);
        bump_files(&r);
        (r, p)
    };
    let (r, p) = setup();
    put(
        &p,
        "crates/x/src/c.rs",
        &format!("fn evil() {{}}\n// {}\n", token("LT Old")),
    );
    git(&p, &["add", "--", "crates/x/src/c.rs"]);
    put(
        &p,
        "crates/x/src/c.rs",
        &format!("fn evil() {{}}\n// {}\n", token("LT New")),
    );
    let o = commit(&r, &r.corpus.c.clone());
    assert!(!o.status.success(), "{}", text(&o));
    assert!(text(&o).contains("crates/x/src/c.rs"), "{}", text(&o));
    let (r, p) = setup();
    put(
        &p,
        "crates/x/src/c.rs",
        &format!("fn c() {{}}\n// {}\n", token("LT New")),
    );
    git(&p, &["add", "--", "crates/x/src/c.rs"]);
    let o = commit(&r, &r.corpus.c.clone());
    assert!(o.status.success(), "{}", text(&o));
    let files = git(&p, &["show", "--name-only", "--format=", "HEAD"]);
    assert!(files.lines().any(|l| l == "crates/x/src/c.rs"), "{files}");
}

#[test]
fn the_bump_rewrites_the_citations_from_the_old_pin() {
    let script = read("tools/corpus_bump.sh");
    assert!(script.contains("--rewrite-citations \"$old\""), "tools/corpus_bump.sh");
}

/// The tables the runtime derives from corpus files (`tools/corpus_tables.sh`) change in a bump: the bot commits
/// one only when its generator test passes without `UPDATE_GOLDEN` (the file is what the new pin generates), and
/// refuses a hand edit of it, even one that holds a citation token.
#[test]
fn commit_takes_a_regenerated_corpus_table_and_refuses_a_hand_edit_of_it() {
    const TABLE: &str = "crates/al-vm/src/platform/windows_language_rows.rs";
    for (now, takes) in [
        ("generated\n", true),
        ("hand edit\n", false),
        (&*format!("// {}:\"LT New\"/A\n", "corpus"), false),
    ] {
        let r = runner();
        let p = r.dir.path();
        put(p, TABLE, &format!("// {}:\"LT Old\"/A\n", "corpus"));
        git(p, &["add", "-A"]);
        git(p, &["commit", "-qm", "table"]);
        bump_files(&r);
        put(p, TABLE, now);
        let o = commit(&r, &r.corpus.c.clone());
        assert_eq!(o.status.success(), takes, "{now}: {}", text(&o));
        if takes {
            let files = git(p, &["show", "--name-only", "--format=", "HEAD"]);
            assert!(files.lines().any(|l| l == TABLE), "{files}");
        } else {
            assert!(text(&o).contains(TABLE), "{}", text(&o));
            assert_eq!(commits(&r), 2, "nothing committed");
        }
    }
}

/// The bot's diff run measures with the tables of the new pin: `tools/corpus_bump.sh` regenerates them in its
/// step 6 for both callers (outside the `CORPUS_BUMP_LISTS` block the bot turns off), and the bot runs it before
/// its diff run.
#[test]
fn the_bot_regenerates_the_corpus_tables_before_its_diff_run() {
    let bot = read("tools/corpus_bump_bot.sh");
    let bump = bot
        .find("bash \"$here/corpus_bump.sh\" \"$run\"")
        .expect("the bot runs the bump script");
    let diff = bot.find("keep diff ").expect("the diff run");
    assert!(bump < diff);
    let script = read("tools/corpus_bump.sh");
    let finish = script.find("finish() {").unwrap();
    let regen = script
        .find("bash \"$here/corpus_tables.sh\" regenerate \"$root\"")
        .expect("step 6 regenerates");
    let guard = script
        .find("if [ \"${CORPUS_BUMP_LISTS:-1}\" != 0 ]; then\n  # Microsoft")
        .unwrap();
    assert!(
        finish < regen && regen < guard,
        "regenerated in finish, before the lists block"
    );
}

// ---------------------------------------------------------------------------------------------------
// `tools/corpus_tables.sh`: the one list of the tables derived from corpus files.

/// A stand-in cargo that logs its arguments and `UPDATE_GOLDEN`, in a git repository.
fn tables_repo() -> (tempfile::TempDir, PathBuf) {
    let dir = tempfile::tempdir().unwrap();
    git(dir.path(), &["init", "-q", "-b", "main"]);
    let cargo = dir.path().join(".git/fake-cargo.sh");
    std::fs::write(
        &cargo,
        "#!/bin/sh\necho \"${UPDATE_GOLDEN:-check} $*\" >> \"$(git rev-parse --git-dir)/cargo.log\"\n",
    )
    .unwrap();
    Command::new("chmod").arg("+x").arg(&cargo).status().unwrap();
    (dir, cargo)
}

fn tables(args: &[&str], cargo: &Path) -> Output {
    run(|| {
        let mut cmd = Command::new("bash");
        cmd.arg(root().join("tools/corpus_tables.sh"))
            .args(args)
            .env("CORPUS_TABLES_CARGO", cargo);
        cmd
    })
}

/// Every table generated from a corpus file, in the order they depend on each other: the builtin catalog
/// (`corpus/scripts/al-surface.json`) before the builtin ids made from it, then the Windows language rows and
/// the conversion matrix.
#[test]
fn the_corpus_tables_regenerate_every_corpus_derived_file_in_order() {
    let (dir, cargo) = tables_repo();
    let o = tables(&["files"], &cargo);
    assert!(o.status.success(), "{}", text(&o));
    let files = String::from_utf8_lossy(&o.stdout).to_string();
    let files: Vec<&str> = files.lines().collect();
    assert_eq!(
        files,
        [
            "crates/al-builtins/catalog/signatures.txt",
            "crates/al-builtins/src/builtin_ids.rs",
            "crates/al-vm/src/platform/windows_language_rows.rs",
            "crates/al-builtins/src/conv/rows.rs",
        ]
    );
    for f in &files {
        assert!(root().join(f).is_file(), "{f}");
    }
    let o = tables(&["regenerate", dir.path().to_str().unwrap()], &cargo);
    assert!(o.status.success(), "{}", text(&o));
    let log = std::fs::read_to_string(dir.path().join(".git/cargo.log")).unwrap();
    let log: Vec<&str> = log.lines().collect();
    assert_eq!(
        log,
        [
            "1 test --release -q -p al-builtins --test catalog_generated -- --exact signatures_file_is_up_to_date_with_the_pinned_corpus",
            "check run --release -q -p al-builtins --example gen_builtin_ids",
            "1 test --release -q -p al-test-cli --test windows_language_rows",
            "1 test --release -q -p al-builtins --test conv_matrix_rows",
        ]
    );
    assert!(
        text(&o).contains("add to the bump commit: crates/al-builtins/catalog/signatures.txt"),
        "{}",
        text(&o)
    );
}

/// `check REPO PATH` runs the generator test of PATH without `UPDATE_GOLDEN`, in REPO; a path that is no table
/// exits 2, so the bot's other rules decide it.
#[test]
fn the_corpus_tables_check_runs_the_generator_test_without_update_golden() {
    let (dir, cargo) = tables_repo();
    let repo = dir.path().to_str().unwrap();
    let o = tables(&["check", repo, "crates/al-builtins/src/builtin_ids.rs"], &cargo);
    assert!(o.status.success(), "{}", text(&o));
    let log = std::fs::read_to_string(dir.path().join(".git/cargo.log")).unwrap();
    assert_eq!(
        log.trim(),
        "check test --release -q -p al-builtins --test builtin_ids_current -- --exact the_checked_in_table_is_what_the_generator_writes"
    );
    let o = tables(&["check", repo, "crates/x/src/a.rs"], &cargo);
    assert_eq!(o.status.code(), Some(2), "{}", text(&o));
}

// ---------------------------------------------------------------------------------------------------
// `tools/corpus_bump_report.py DIR`: the pull request body.

fn junit(cases: &[(&str, &str, &str)]) -> String {
    let mut s = String::from("<testsuites>\n");
    for (cls, name, outcome) in cases {
        let inner = match *outcome {
            "fail" => "<failure message=\"boom\"/>",
            "skip" => "<skipped message=\"refused\"/>",
            _ => "",
        };
        s.push_str(&format!(
            "<testsuite name=\"{cls}\"><testcase classname=\"{cls}\" name=\"{name}\">{inner}</testcase></testsuite>\n"
        ));
    }
    s.push_str("</testsuites>\n");
    s
}

/// The inputs of a bump with nothing left for a person.
fn clean_inputs() -> tempfile::TempDir {
    let d = tempfile::tempdir().unwrap();
    let p = d.path();
    put(
        p,
        "meta.json",
        r#"{"sha":"1111111111111111111111111111111111111111","old":"2222222222222222222222222222222222222222","run":"77","repo":"o/corpus"}"#,
    );
    put(
        p,
        "bump.log",
        "oracle cases per leg, before -> after (OnPrem in brackets):\n  29.0: 10 -> 12 (2 more) [1 -> 1]\n",
    );
    put(p, "corpus-log.txt", "abc1234 Merge pull request #5 from o/staging\n");
    put(
        p,
        "diff.txt",
        "Baseline diff, BC 29: 0 regressions, 2 stale lines to delete, 1 cases still listed, 0 cases without an outcome\n",
    );
    put(p, "diff.code", "0\n");
    put(
        p,
        "awaiting.txt",
        "awaiting assumptions: 3, none with its corpus pin landed\n",
    );
    put(p, "awaiting.code", "0\n");
    put(p, "gates.txt", "test result: ok.\n");
    put(p, "gates.code", "0\n");
    put(p, "harness.txt", "test result: ok.\n");
    put(p, "harness.code", "0\n");
    put(p, "golden.txt", "test result: ok.\n");
    put(p, "golden.code", "0\n");
    put(
        p,
        "before/runtime-junit-29.xml",
        &junit(&[("Codeunit 100", "Old", "fail"), ("Codeunit 100", "A", "pass")]),
    );
    put(
        p,
        "after/runtime-junit-29.xml",
        &junit(&[("Codeunit 100", "Old", "fail"), ("Codeunit 100", "A", "pass")]),
    );
    d
}

fn report(dir: &Path) -> String {
    report_in(dir, None)
}

/// `report` over a repository whose `metrics/measured-server.txt` holds `measured`.
fn report_in(dir: &Path, measured: Option<&str>) -> String {
    // A repository with its own full history: the pending-removal count refuses a shallow checkout (CI's).
    let repo = tempfile::tempdir().unwrap();
    git(repo.path(), &["init", "-q", "-b", "main"]);
    put(repo.path(), "metrics/awaiting-pending.txt", "");
    if let Some(line) = measured {
        put(repo.path(), "metrics/measured-server.txt", line);
    }
    git(repo.path(), &["add", "."]);
    git(repo.path(), &["commit", "-qm", "start"]);
    let o = run(|| {
        let mut cmd = Command::new("python3");
        cmd.arg("-I")
            .arg(root().join("tools/corpus_bump_report.py"))
            .arg(dir)
            .env("CORPUS_BUMP_REPORT_REPO", repo.path());
        cmd
    });
    assert!(o.status.success(), "{}", text(&o));
    String::from_utf8_lossy(&o.stdout).into_owned()
}

#[test]
fn report_with_nothing_left_says_so_and_that_the_bot_does_not_merge() {
    let d = clean_inputs();
    let body = report(d.path());
    assert!(body.contains("Nothing is left for a person"), "{body}");
    assert!(body.contains("does not merge"), "{body}");
    assert!(body.contains("111111111111"), "names the target: {body}");
    assert!(
        body.contains("Merge pull request #5"),
        "names the corpus changes: {body}"
    );
    assert!(body.contains("29.0: 10 -> 12"), "oracle counts: {body}");
    assert!(
        !body.contains("Codeunit 100 Old"),
        "a failure on the old pin too is not new: {body}"
    );
}

/// The bot does not write `metrics/measured-server.txt`: a moved pin leaves the al-test-cli test of that line red, and
/// the body names the test, the file, the new pin and what to check.
#[test]
fn report_names_the_measured_server_line_a_moved_pin_left_behind() {
    let d = clean_inputs();
    let old = format!("# c\n{} NAV\n", "2".repeat(40));
    let body = report_in(d.path(), Some(&old));
    for want in [
        "the_measured_identifier_belongs_to_the_corpus_pin",
        "metrics/measured-server.txt",
        &format!("`{} <identifier>`", "1".repeat(40)),
        "27.5, 28.5, 29.0",
    ] {
        assert!(body.contains(want), "{want}: {body}");
    }
    assert!(!body.contains("Nothing is left"), "{body}");

    let stated = format!("{} FIN\n", "1".repeat(40));
    let body = report_in(d.path(), Some(&stated));
    assert!(body.contains("Nothing is left for a person"), "{body}");
}

#[test]
fn report_lists_each_judgment_item_left_for_a_person() {
    let d = clean_inputs();
    let p = d.path();
    put(
        p,
        "diff.txt",
        "Baseline diff, BC 29: 1 regressions, 0 stale lines to delete, 0 cases still listed, 0 cases without an outcome\n\nRegressions: not listed and not passing (1):\n  record (1):\n    100 B  [fail: boom]\n",
    );
    put(p, "diff.code", "1\n");
    put(
        p,
        "after/runtime-junit-29.xml",
        &junit(&[
            ("Codeunit 100", "Old", "fail"),
            ("Codeunit 100", "A", "pass"),
            ("Codeunit 200", "NewOne", "fail"),
        ]),
    );
    put(
        p,
        "awaiting.txt",
        "assumption some-id: its corpus pin landed (tests/x.al); remove it\n",
    );
    put(p, "awaiting.code", "1\n");
    put(
        p,
        "gates.txt",
        "corpus guards with no gate in al-version/src/gates.rs:\n  tests/y.al BC29PLUS\n",
    );
    put(p, "gates.code", "101\n");
    put(
        p,
        "harness.txt",
        "assertion `left == right` failed\n  left: 5\n right: 6\n",
    );
    put(p, "harness.code", "101\n");
    put(
        p,
        "golden.txt",
        "pinned_columns.rs is stale; rerun with UPDATE_GOLDEN=1\n",
    );
    put(p, "golden.code", "101\n");
    let body = report(p);
    assert!(!body.contains("Nothing is left"), "{body}");
    assert!(body.contains("Left for a person"), "{body}");
    assert!(body.contains("100 B"), "the regression: {body}");
    assert!(body.contains("Codeunit 200 NewOne"), "the new failure: {body}");
    assert!(body.contains("some-id"), "the landed assumption: {body}");
    assert!(body.contains("tests/y.al BC29PLUS"), "the guard without a gate: {body}");
    let harness = "The corpus harness command failed (`cargo test --release -p al-test-cli --test corpus_harness`)";
    assert!(
        body.contains(harness) && body.contains("left: 5"),
        "the harness command and its output: {body}"
    );
    assert!(body.contains("pinned_columns.rs is stale"), "the golden files: {body}");
    assert!(
        body.contains("never adds a line for a case the old oracle had"),
        "says the bot added no regression line: {body}"
    );
}

/// ADR-065 amendment 1: the error lines of a renamed case that lost its pass, or of a passing case the rename map sends
/// to no oracle, are quoted in the body; the generic regression item alone does not name them.
#[test]
fn report_quotes_the_rename_map_error_lines() {
    let d = clean_inputs();
    let p = d.path();
    put(
        p,
        "diff.txt",
        "error: BC 29.1: the rename map sends the passing case 100 A to 100 Nowhere, which no oracle of this version \
         has (ADR-065 amendment 1)\nerror: BC 29.1: real BC skips the case 100 B in the new oracle, and the old case \
         100 B passed (ADR-081 amendment 2)\nBaseline diff, BC 29: 0 regressions, 0 stale lines to delete, 0 cases \
         still listed, 0 cases without an outcome\n",
    );
    put(p, "diff.code", "1\n");
    let body = report(p);
    for lost in [
        "the rename map sends the passing case 100 A to 100 Nowhere",
        "real BC skips the case 100 B",
    ] {
        assert!(body.contains(lost), "{body}");
    }
}

/// ADR-065 section 3: the passing cases the corpus removed are information, with their number, and no work for a person.
#[test]
fn report_names_the_removed_passing_cases_as_information() {
    let d = clean_inputs();
    let p = d.path();
    let before = report(p);
    let diff = std::fs::read_to_string(p.join("diff.txt")).unwrap();
    let note =
        "note: BC 29.1: 2 passing case(s) removed from the corpus (ADR-065 section 3)\n  1 Gone\n  9 T (suite iso)\n";
    put(p, "diff.txt", &format!("{note}{diff}"));
    let body = report(p);
    assert!(
        body.contains("the corpus removed, 2 over the BC versions")
            && body.contains("\n- BC 29.1: 1 Gone\n- BC 29.1: 9 T (suite iso)\n"),
        "{body}"
    );
    assert_eq!(body.matches("- [ ]").count(), before.matches("- [ ]").count(), "{body}");
}

/// The citations the bump could not rewrite (a split or removed test) are left for a person.
#[test]
fn report_lists_the_citations_the_bump_did_not_rewrite() {
    let d = clean_inputs();
    let p = d.path();
    put(
        p,
        "bump.log",
        "citations by name:\n  rewrote crates/x/src/a.rs\n  not rewritten: crates/x/src/b.rs: the test was removed at the new pin\n",
    );
    let body = report(p);
    assert!(body.contains("crates/x/src/b.rs: the test was removed"), "{body}");
    assert!(body.contains("crates/x/src/a.rs"), "names the rewritten files: {body}");
}

#[test]
fn report_stays_under_the_pull_request_body_limit() {
    let d = clean_inputs();
    let p = d.path();
    let many: Vec<(String, String, String)> = (0..5000)
        .map(|i| {
            (
                "Codeunit 300".to_string(),
                format!("Fails_{i:05}_with_a_long_name"),
                "fail".into(),
            )
        })
        .collect();
    let refs: Vec<(&str, &str, &str)> = many
        .iter()
        .map(|(a, b, c)| (a.as_str(), b.as_str(), c.as_str()))
        .collect();
    put(p, "after/runtime-junit-29.xml", &junit(&refs));
    let body = report(p);
    assert!(body.len() < 60_000, "{}", body.len());
    assert!(
        body.contains("5000"),
        "says how many there are: {}",
        &body[..2000.min(body.len())]
    );
}

/// The bump's output folder: the old pin's report of BC 27 (`--all-versions` names it pass-rate-<major>.json) and the
/// diff run's text and exit code, which `keep` stores whatever it was.
fn bump_out(table: &str, diff_code: i32, before: bool) -> tempfile::TempDir {
    let d = tempfile::tempdir().unwrap();
    std::fs::create_dir_all(d.path().join("before")).unwrap();
    if before {
        std::fs::write(d.path().join("before/pass-rate-27.json"), "{}").unwrap();
    }
    std::fs::write(d.path().join("diff.txt"), table).unwrap();
    std::fs::write(d.path().join("diff.code"), format!("{diff_code}\n")).unwrap();
    d
}

/// The table line of version `v` as `pass_loss::table` prints it, with `n` blocking losses.
fn loss_table(v: &str, n: u32) -> String {
    let rows = if n > 0 {
        "| case | area | before | after |\n| --- | --- | --- | --- |\n| 100 A | x | true pass | not run: r |\n"
    } else {
        ""
    };
    format!(
        "BC {v}: 1 regression\nPass loss, BC {v}: {n} blocking ({n} true pass(es), 0 flagged pass(es); must be 0)\n{rows}\n"
    )
}

/// The diff run's output of a bump of BC 27, 28 and 29, `n29` blocking losses in the 29 table.
fn loss_text(n29: u32) -> String {
    [loss_table("27.5", 0), loss_table("28.3", 0), loss_table("29.1", n29)].concat()
}

/// Owner rule: a true pass never becomes not run in a bump. A blocking loss changes no list line, so `--list-changes`
/// cannot see it; the diff run's table (exit 1, which `keep` swallows) stops the commit.
#[test]
fn commit_refuses_a_blocking_pass_loss_of_the_diff_run_with_no_list_change() {
    let r = runner();
    bump_files(&r);
    let out = bump_out(&loss_text(1), 1, true);
    let o = commit_in(&r, &r.corpus.c.clone(), 0, Some(out.path()));
    assert!(!o.status.success(), "{}", text(&o));
    assert!(text(&o).contains("Pass loss, BC 29.1: 1 blocking"), "{}", text(&o));
    assert_eq!(commits(&r), 1, "nothing committed");
}

/// A suite's table is headed `Pass loss, BC <version> <suite>: ...` (the target label is the version and the suite
/// name): its blocking loss stops the commit like the main app's.
#[test]
fn commit_refuses_a_blocking_pass_loss_of_a_suite_table() {
    let r = runner();
    bump_files(&r);
    let text_in = [loss_text(0), loss_table("29.1 onprem", 1)].concat();
    let out = bump_out(&text_in, 1, true);
    let o = commit_in(&r, &r.corpus.c.clone(), 0, Some(out.path()));
    assert!(!o.status.success(), "{}", text(&o));
    assert!(
        text(&o).contains("Pass loss, BC 29.1 onprem: 1 blocking"),
        "{}",
        text(&o)
    );
    assert_eq!(commits(&r), 1, "nothing committed");
}

#[test]
fn commit_takes_a_bump_whose_diff_run_has_no_blocking_loss() {
    let r = runner();
    bump_files(&r);
    let out = bump_out(&loss_text(0), 1, true);
    let o = commit_in(&r, &r.corpus.c.clone(), 0, Some(out.path()));
    assert!(o.status.success(), "{}", text(&o));
    assert_eq!(commits(&r), 2);
}

/// Without the old pin's report the pass-loss check would silently not run: the commit stops.
#[test]
fn commit_refuses_a_bump_without_the_old_pin_report_or_with_a_setup_error_diff() {
    for (code, before) in [(1, false), (2, true)] {
        let r = runner();
        bump_files(&r);
        let out = bump_out(&loss_text(0), code, before);
        let o = commit_in(&r, &r.corpus.c.clone(), 0, Some(out.path()));
        assert!(!o.status.success(), "{}", text(&o));
        assert_eq!(commits(&r), 1, "nothing committed");
    }
}

/// The check needs a table line for each of BC 27, 28 and 29 (the pattern is tools/pass-loss-line.ere): a diff output
/// with one version missing, or none (the table's wording changed), cannot show that nothing is lost.
#[test]
fn commit_refuses_a_diff_run_without_a_pass_loss_line_for_each_version() {
    for text_in in [
        loss_table("29.1", 0),
        [loss_table("27.5", 0), loss_table("29.1", 0)].concat(),
        "BC 29.1: 1 regression\n".to_string(),
    ] {
        let r = runner();
        bump_files(&r);
        let out = bump_out(&text_in, 1, true);
        let o = commit_in(&r, &r.corpus.c.clone(), 0, Some(out.path()));
        assert!(!o.status.success(), "{}", text(&o));
        assert!(text(&o).contains("Pass loss"), "{}", text(&o));
        assert_eq!(commits(&r), 1, "nothing committed");
    }
}

/// `keep` always writes diff.txt and diff.code: one missing is a broken run, not a clean one.
#[test]
fn commit_refuses_a_bump_with_a_missing_diff_code_or_diff_text() {
    for gone in ["diff.code", "diff.txt"] {
        let r = runner();
        bump_files(&r);
        let out = bump_out(&loss_text(0), 1, true);
        std::fs::remove_file(out.path().join(gone)).unwrap();
        let o = commit_in(&r, &r.corpus.c.clone(), 0, Some(out.path()));
        assert!(!o.status.success(), "{gone}: {}", text(&o));
        assert_eq!(commits(&r), 1, "{gone}: nothing committed");
    }
}
