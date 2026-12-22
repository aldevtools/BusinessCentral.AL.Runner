//! ADR-013 amendment of 2026-11-10: Microsoft's apps come only from the pinned builds in the artifact cache, so every
//! CI job that runs the corpus or a Rust test that reads a Microsoft file fills the cache first, through one
//! composite action (`.github/actions/bc-artifacts`). The tests never download: without the step they fail.

use std::path::{Path, PathBuf};

fn root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("../..")
        .canonicalize()
        .unwrap()
}

pub(crate) fn read(rel: &str) -> String {
    std::fs::read_to_string(root().join(rel)).unwrap_or_else(|e| panic!("{rel}: {e}"))
}

const USES: &str = "uses: ./.github/actions/bc-artifacts";

/// The text of job `name` of ci.yml: from its header to the next job's.
pub(crate) fn job(ci: &str, name: &str) -> String {
    let start = ci
        .find(&format!("\n  {name}:\n"))
        .unwrap_or_else(|| panic!("ci.yml has no job `{name}`"));
    let rest = &ci[start + 1..];
    let end = rest
        .match_indices("\n  ")
        .map(|(i, _)| i)
        .find(|&i| {
            let line = rest[i + 1..].lines().next().unwrap_or("");
            i > 0
                && line.starts_with("  ")
                && !line.starts_with("   ")
                && !line.trim_start().starts_with('#')
                && line.trim_end().ends_with(':')
        })
        .unwrap_or(rest.len());
    rest[..end].to_string()
}

pub(crate) fn before(text: &str, first: &str, then: &str) {
    let a = text.find(first).unwrap_or_else(|| panic!("missing `{first}`"));
    let b = text.find(then).unwrap_or_else(|| panic!("missing `{then}`"));
    assert!(a < b, "`{first}` must come before `{then}`");
}

#[test]
fn the_action_names_the_builds_restores_the_cache_and_fetches() {
    let action = read(".github/actions/bc-artifacts/action.yml");
    before(&action, "--print-builds", "actions/cache/restore@v4");
    before(
        &action,
        "actions/cache/restore@v4",
        "--fetch-deps --fetch-render-pieces",
    );
    before(&action, "--fetch-deps --fetch-render-pieces", "actions/cache/save@v4");
    assert!(action.contains("path: ~/.cache/al-runtime/artifacts"));
    // The key names the builds of the selection the job fetches, and other caches can use it.
    assert!(action.contains("key: bc-artifacts-v3-${{ steps.bc.outputs.key }}"));
    assert!(action.contains("value: ${{ steps.bc.outputs.key }}"));
}

/// The save runs whatever the job does later, but only after a fetch that succeeded and only on a miss, under the
/// key the restore step tried.
#[test]
fn the_action_saves_the_cache_only_after_a_successful_fetch_on_a_miss() {
    let action = read(".github/actions/bc-artifacts/action.yml");
    let save = &action[action
        .find("actions/cache/save@v4")
        .expect("missing `actions/cache/save@v4`")..];
    let step_start = action[..action.find("actions/cache/save@v4").unwrap()]
        .rfind("- name:")
        .expect("the save step has no name");
    let condition = action[step_start..]
        .lines()
        .find(|l| l.trim_start().starts_with("if:"))
        .expect("the save step has no `if:`");
    assert!(condition.contains("steps.fetch.outcome == 'success'"), "{condition}");
    assert!(
        condition.contains("steps.restore.outputs.cache-hit != 'true'"),
        "{condition}"
    );
    assert!(action.contains("id: fetch"));
    assert!(action.contains("id: restore"));
    assert!(save.contains("key: ${{ steps.restore.outputs.cache-primary-key }}"));
}

/// The debug tests read the build of every pinned major: a `--no-deps` run loads the `System.app` of the major it runs
/// (ADR-084), and the suite runs BC 29 as well as BC 27. The step comes before the tests.
#[test]
fn the_test_job_fetches_every_pinned_build_before_the_tests() {
    let job = job(&read(".github/workflows/ci.yml"), "test");
    before(
        &job,
        "cargo build --workspace --no-default-features --bin al-test-cli",
        USES,
    );
    before(&job, USES, "name: Tests (debug, binaries side by side)");
    assert!(job.contains("binary: ./target/debug/al-test-cli"));
    assert!(job.contains("versions: --all-versions"));
}

#[test]
fn the_release_tests_jobs_fetch_before_their_tests() {
    let ci = read(".github/workflows/ci.yml");
    let harness = job(&ci, "release-tests-harness");
    before(&harness, "cargo build --release -p al-test-cli", USES);
    before(&harness, USES, "name: Release tests");
    let misc = job(&ci, "release-tests-threads-and-misc");
    before(&misc, "cargo build --release -p al-test-cli", USES);
    before(&misc, USES, "name: Perf budgets");
    before(&misc, USES, "name: Release tests");
    let cli = job(&ci, "cli-end-to-end");
    before(&cli, "cargo build --release -p al-test-cli", USES);
    before(&cli, USES, "name: CLI end-to-end tests (dev_tooling");
}

/// The action runs a built binary (its `binary` input or the default), so every job that uses it builds that binary in
/// an earlier step.
#[test]
fn every_job_that_uses_the_action_builds_its_binary_first() {
    let action = read(".github/actions/bc-artifacts/action.yml");
    let default = action
        .lines()
        .find_map(|l| l.trim().strip_prefix("default: ./"))
        .expect("the `binary` input has no default");
    let mut users = 0;
    let mut missing = Vec::new();
    for entry in std::fs::read_dir(root().join(".github/workflows")).unwrap() {
        let file = entry.unwrap().file_name().into_string().unwrap();
        let text = read(&format!(".github/workflows/{file}"));
        let Some((_, jobs)) = text.split_once("\njobs:\n") else {
            continue;
        };
        let names = jobs
            .lines()
            .filter_map(|l| l.strip_prefix("  ")?.strip_suffix(':'))
            .filter(|n| !n.starts_with([' ', '#']));
        for name in names {
            let lines: Vec<String> = job(&text, name)
                .lines()
                .map(str::trim)
                .filter(|l| !l.starts_with('#'))
                .map(String::from)
                .collect();
            for (at, _) in lines.iter().enumerate().filter(|(_, l)| l.ends_with(USES)) {
                users += 1;
                // The step's own lines: up to the next step.
                let binary = lines[at + 1..]
                    .iter()
                    .take_while(|l| !l.starts_with("- "))
                    .find_map(|l| l.strip_prefix("binary: ./"))
                    .unwrap_or(default);
                let release = binary.starts_with("target/release/");
                let built = lines[..at].iter().any(|l| {
                    l.contains("cargo build ")
                        && (l.contains("-p al-test-cli") || l.contains("--bin al-test-cli"))
                        && l.contains("--release") == release
                });
                if !built {
                    missing.push(format!("{file}: job `{name}` does not build {binary}"));
                }
            }
        }
    }
    assert!(users >= 6, "only {users} uses of the action were found");
    assert!(missing.is_empty(), "{}", missing.join("\n"));
}

#[test]
fn the_corpus_job_and_the_bump_bot_fetch_through_the_same_action() {
    let corpus = job(&read(".github/workflows/ci.yml"), "corpus-run");
    before(&corpus, USES, "name: Corpus pass rate");
    // A leg fetches the build of its own version only.
    assert!(corpus.contains("versions: --bc-version ${{ matrix.v }}"), "{corpus}");
    let bot = read(".github/workflows/corpus-bump-bot.yml");
    before(&bot, USES, "name: Bump");
    // The three steps are in the action only: no workflow carries its own copy.
    for (name, text) in [
        ("ci.yml", read(".github/workflows/ci.yml")),
        ("corpus-bump-bot.yml", bot),
    ] {
        assert!(
            !text.contains("--print-builds |"),
            "{name} has its own copy of the build list step"
        );
        assert!(
            !text.contains("path: ~/.cache/al-runtime/artifacts"),
            "{name} has its own artifact cache step"
        );
    }
}
