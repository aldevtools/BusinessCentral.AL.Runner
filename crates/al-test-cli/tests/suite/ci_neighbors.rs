//! Owner decision 2026-11-21 (ci.yml header): the job `neighbors` runs `tools/neighbor-diff.sh` on every pull request,
//! drafts and fork pull requests included, checks the rule before it builds anything, and compares with the main
//! binary the BC 29 leg of `corpus-run` uploads on a push to main.

use super::ci_bc_artifacts::{before, job, read};

#[test]
fn the_neighbor_job_runs_on_drafts_with_a_read_only_token_and_checks_the_rule_first() {
    let neighbors = job(&read(".github/workflows/ci.yml"), "neighbors");
    assert!(!neighbors.contains("draft"), "{neighbors}");
    assert!(!neighbors.contains(": write"), "{neighbors}");
    assert!(!neighbors.contains("secrets."), "{neighbors}");
    before(
        &neighbors,
        "run: tools/neighbor-diff.sh --base HEAD^1 --plan",
        "uses: ./.github/actions/setup",
    );
    before(
        &neighbors,
        "uses: ./.github/actions/setup",
        "run: tools/neighbor-diff.sh --base HEAD^1 --changed",
    );
}

/// The corpus is checked out only when the rule step lists apps, and each run attempt names its own artifact.
#[test]
fn the_neighbor_job_checks_out_the_corpus_only_for_apps() {
    let neighbors = job(&read(".github/workflows/ci.yml"), "neighbors");
    assert!(!neighbors.contains("submodules: true"), "{neighbors}");
    before(
        &neighbors,
        "run: tools/neighbor-diff.sh --base HEAD^1 --plan",
        "git submodule update --init --depth 1 corpus",
    );
    let fetch = &neighbors[..neighbors.find("git submodule update --init --depth 1 corpus").unwrap()];
    let condition = fetch.lines().rev().find(|l| l.trim_start().starts_with("if:")).unwrap();
    assert!(condition.contains("steps.plan.outputs.apps == 'true'"), "{condition}");
    assert!(
        neighbors.contains("name: neighbors-${{ github.run_id }}-${{ github.run_attempt }}"),
        "{neighbors}"
    );
}

#[test]
fn a_push_to_main_uploads_the_main_binary_the_neighbor_job_fetches() {
    let corpus = job(&read(".github/workflows/ci.yml"), "corpus-run");
    before(
        &corpus,
        "cargo build --release -p alrunner-cli",
        "name: al-runner-main-${{ github.sha }}",
    );
    let upload = &corpus[corpus.find("name: al-runner-main-").unwrap()..];
    let step = &corpus[..corpus.find("name: al-runner-main-").unwrap()];
    let condition = step.lines().rev().find(|l| l.trim_start().starts_with("if:")).unwrap();
    assert!(
        condition.contains("github.event_name == 'push' && github.ref == 'refs/heads/main' && matrix.v == 29"),
        "{condition}"
    );
    assert!(upload.contains("path: target/release/al-runner"));
    assert!(read("tools/neighbor-diff.sh").contains("artifacts?name=al-runner-main-$1"));
}

/// The head binary the job builds for the neighbor apps is uploaded as `al-runner-<commit>`, the commit being the merge
/// commit the pull request run checks out (`github.sha`), with a file naming that commit, its tree and its parents (main
/// first, the pull request head second). The local edge gate downloads it instead of building the same tree again
/// (owner decision 2026-12-01). The build is its own step before the neighbor runs, so the artifact exists while they run.
#[test]
fn the_neighbor_job_uploads_the_head_binary_it_builds() {
    let neighbors = job(&read(".github/workflows/ci.yml"), "neighbors");
    let build = "run: cargo build --release -p alrunner-cli";
    let upload = "name: al-runner-${{ github.sha }}";
    before(&neighbors, "uses: ./.github/actions/setup", build);
    before(&neighbors, build, "git log -1 --format='%H %T %P'");
    before(&neighbors, "git log -1 --format='%H %T %P'", upload);
    before(
        &neighbors,
        upload,
        "run: tools/neighbor-diff.sh --base HEAD^1 --changed",
    );
    let stage = "cp target/release/al-runner \"$RUNNER_TEMP/al-runner-bin/\"";
    before(&neighbors, build, stage);
    before(&neighbors, stage, upload);
    for step in [build, stage, upload] {
        let head = &neighbors[..neighbors.find(step).unwrap()];
        let condition = head.lines().rev().find(|l| l.trim_start().starts_with("if:")).unwrap();
        assert!(
            condition.contains("steps.plan.outputs.apps == 'true'"),
            "{step}: {condition}"
        );
    }
    let rest = &neighbors[neighbors.find(upload).unwrap()..];
    let step = &rest[..rest.find("\n      - ").unwrap_or(rest.len())];
    assert!(step.contains("retention-days: 3"), "{step}");
    assert!(step.contains("compression-level: 6"), "{step}");
    assert!(step.contains("path: ${{ runner.temp }}/al-runner-bin/"), "{step}");
    // A re-run of the job uploads the same name again; upload-artifact v4 refuses that without overwrite.
    assert!(step.contains("overwrite: true"), "{step}");
    // The same build as `build_head` of neighbor-diff.sh (`-q` aside), so the neighbor run finds it up to date.
    let script = read("tools/neighbor-diff.sh");
    let head = &script[script.find("build_head() {").unwrap()..];
    let line = head.lines().find(|l| l.contains(" build --release")).unwrap();
    let args = |l: &str| -> Vec<String> {
        let at = l.find(" build ").unwrap();
        l[at..]
            .split(')')
            .next()
            .unwrap()
            .split_whitespace()
            .filter(|w| *w != "-q")
            .map(str::to_string)
            .collect()
    };
    assert_eq!(args(line), args(build), "{line}");
}

/// Issue 10692: the first run of a neighbor app on a binary that depends on the Base Application builds the compile cache
/// of the dependency layers cold, and that build peaked at 2.9 to 3.3 GB resident (measured on 4 CPUs and on 32, builds of
/// 2026-12-09 and 2026-12-10), over the 7/8 stop line of a 3 GB scope (`al_testrun::runtime::memory::compile_stop`).
/// Every later run reads the cache and holds about 0.45 GB. The cap of an app run is the room for that cold build, so it
/// stays at 6 GB. It is a ceiling on one run, not a ratchet; the other `cap` calls of the script keep their sizes.
#[test]
fn a_neighbor_app_run_has_room_for_the_cold_dependency_compile() {
    let script = read("tools/neighbor-diff.sh");
    assert!(script.contains("app_run_cap=6G"), "tools/neighbor-diff.sh");
    assert!(
        script.contains("cap \"$app_run_cap\" env \"${side_env[@]}\""),
        "tools/neighbor-diff.sh"
    );
}
