//! `tools/corpus_bump.sh` (issue 44): the refusal paths, against a fixture (a fake `gh` and a throwaway corpus
//! repository), with no network. The script must refuse before it changes anything when the run is not green,
//! when its head commit is not on the corpus branch `master`, or when a leg does not have exactly the two
//! artifacts (the oracle and the OnPrem file).

use std::path::{Path, PathBuf};
use std::process::Command;

fn root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("../..")
        .canonicalize()
        .unwrap()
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

/// A corpus repository with a commit on `master` and one on a side branch only.
struct Fixture {
    dir: tempfile::TempDir,
    on_branch: String,
    off_branch: String,
}

fn fixture() -> Fixture {
    let dir = tempfile::tempdir().unwrap();
    let corpus = dir.path().join("corpus");
    std::fs::create_dir_all(corpus.join("tests")).unwrap();
    git(&corpus, &["init", "-q", "-b", "master"]);
    std::fs::write(corpus.join("tests/a.al"), "x").unwrap();
    git(&corpus, &["add", "."]);
    git(&corpus, &["commit", "-qm", "a"]);
    let on_branch = git(&corpus, &["rev-parse", "HEAD"]);
    git(&corpus, &["checkout", "-qb", "side"]);
    std::fs::write(corpus.join("tests/b.al"), "y").unwrap();
    git(&corpus, &["add", "."]);
    git(&corpus, &["commit", "-qm", "b"]);
    let off_branch = git(&corpus, &["rev-parse", "HEAD"]);
    git(&corpus, &["checkout", "-q", "master"]);
    Fixture {
        dir,
        on_branch,
        off_branch,
    }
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

/// A fake `gh` that answers `run view` with `run`, `api .../artifacts` with `artifacts` and every artifact
/// download with `plain.zip`.
fn fake_gh(dir: &Path, run: &str, artifacts: &str) -> PathBuf {
    let gh = dir.join("gh");
    std::fs::write(dir.join("run.json"), run).unwrap();
    std::fs::write(dir.join("artifacts.json"), artifacts).unwrap();
    plain_zip(dir);
    let d = dir.display();
    std::fs::write(
        &gh,
        format!(
            "#!/bin/sh\ncase \"$*\" in\n  *\"run view\"*) cat {d}/run.json;;\n  */zip*) cat {d}/plain.zip;;\n  *artifacts*) cat {d}/artifacts.json;;\n  *) echo \"unexpected gh $*\" >&2; exit 9;;\nesac\n"
        ),
    )
    .unwrap();
    Command::new("chmod").arg("+x").arg(&gh).status().unwrap();
    gh
}

fn bump(f: &Fixture, gh: &Path, args: &[&str]) -> (i32, String) {
    // A child forked by another test thread while `fake_gh` had the script open for writing keeps that descriptor until it
    // execs, and running the script meanwhile fails with ETXTBSY ("Text file busy"). That is the test harness, not the
    // script under test: run it again.
    for _ in 0..20 {
        let o = Command::new("bash")
            .arg(root().join("tools/corpus_bump.sh"))
            .args(args)
            .env("CORPUS_BUMP_GH", gh)
            .env("CORPUS_BUMP_CORPUS", f.dir.path().join("corpus"))
            .env("CORPUS_BUMP_NO_FETCH", "1")
            .output()
            .unwrap();
        let all = format!(
            "{}{}",
            String::from_utf8_lossy(&o.stdout),
            String::from_utf8_lossy(&o.stderr)
        );
        if !all.contains("Text file busy") {
            return (o.status.code().unwrap_or(-1), all);
        }
        std::thread::sleep(std::time::Duration::from_millis(50));
    }
    panic!("{} stayed busy", gh.display());
}

fn run_json(conclusion: &str, sha: &str) -> String {
    format!(r#"{{"status":"completed","conclusion":"{conclusion}","headSha":"{sha}"}}"#)
}

fn artifacts(legs: &[&str], per_leg: usize) -> String {
    let mut a = Vec::new();
    let mut id = 100;
    for leg in legs {
        for k in 0..per_leg {
            id += 1;
            a.push(format!(
                r#"{{"id":{id},"name":"junit-test-results-{leg}","size_in_bytes":{}}}"#,
                1000 * (k + 1)
            ));
        }
    }
    format!(r#"{{"artifacts":[{}]}}"#, a.join(","))
}

#[test]
fn a_run_that_is_not_green_is_refused() {
    let f = fixture();
    let gh = fake_gh(
        f.dir.path(),
        &run_json("failure", &f.on_branch),
        &artifacts(&["27.5", "28.5", "29.0"], 2),
    );
    let (code, out) = bump(&f, &gh, &["--dry-run", "123"]);
    assert_ne!(code, 0, "{out}");
    assert!(out.contains("not green"), "{out}");
}

#[test]
fn a_run_whose_commit_is_not_on_the_corpus_branch_is_refused() {
    let f = fixture();
    let gh = fake_gh(
        f.dir.path(),
        &run_json("success", &f.off_branch),
        &artifacts(&["27.5", "28.5", "29.0"], 2),
    );
    let (code, out) = bump(&f, &gh, &["--dry-run", "123"]);
    assert_ne!(code, 0, "{out}");
    assert!(out.contains("not on the corpus branch master"), "{out}");
}

#[test]
fn a_leg_without_its_two_artifacts_is_refused() {
    let f = fixture();
    let gh = fake_gh(
        f.dir.path(),
        &run_json("success", &f.on_branch),
        &artifacts(&["27.5", "28.5", "29.0"], 1),
    );
    let (code, out) = bump(&f, &gh, &["--dry-run", "123"]);
    assert_ne!(code, 0, "{out}");
    assert!(
        out.contains("junit-test-results-27.5") && out.contains("expected 2"),
        "{out}"
    );
}

#[test]
fn a_green_run_on_the_branch_passes_the_checks_in_a_dry_run() {
    let f = fixture();
    let gh = fake_gh(
        f.dir.path(),
        &run_json("success", &f.on_branch),
        &artifacts(&["27.5", "28.5", "29.0"], 2),
    );
    let (code, out) = bump(&f, &gh, &["--dry-run", "123"]);
    assert_eq!(code, 0, "{out}");
    // The oracle is the larger artifact of a leg, the OnPrem file the smaller.
    assert!(out.contains("27.5: oracle artifact 102, onprem artifact 101"), "{out}");
    assert!(out.contains("dry run: nothing changed"), "{out}");
}

/// `--windows-run N` records the BC 28 isolation oracle (tools/record_windows_oracle.sh) inside the bump, right after
/// the pin moved: the old pin's pass-rate report needs the old isolation oracle and the list passes need the new one
/// (the bump to corpus 245ca3a4 changed the isolation probe app). A dry run runs the recording as a dry run against
/// the run's commit.
#[test]
fn a_windows_run_is_recorded_for_the_new_pin_and_dry_run_in_a_dry_run() {
    let f = fixture();
    let gh = fake_gh(
        f.dir.path(),
        &run_json("success", &f.on_branch),
        &artifacts(&["27.5", "28.5", "29.0"], 2),
    );
    let rec = f.dir.path().join("record.sh");
    let log = f.dir.path().join("record.log");
    std::fs::write(&rec, format!("#!/bin/sh\necho \"$*\" >> {}\n", log.display())).unwrap();
    let o = Command::new("bash")
        .arg(root().join("tools/corpus_bump.sh"))
        .args(["--dry-run", "--windows-run", "77", "123"])
        .env("CORPUS_BUMP_GH", &gh)
        .env("CORPUS_BUMP_CORPUS", f.dir.path().join("corpus"))
        .env("CORPUS_BUMP_NO_FETCH", "1")
        .env("CORPUS_BUMP_RECORD_WINDOWS", &rec)
        .output()
        .unwrap();
    let out = format!(
        "{}{}",
        String::from_utf8_lossy(&o.stdout),
        String::from_utf8_lossy(&o.stderr)
    );
    assert_eq!(o.status.code(), Some(0), "{out}");
    assert_eq!(
        std::fs::read_to_string(&log).unwrap_or_default().trim(),
        format!("--dry-run --pin {} 77", f.on_branch),
        "{out}"
    );
    // Not with --from-pr, and not without a number.
    let (code, _) = bump(&f, &gh, &["--windows-run", "77", "--from-pr", "5"]);
    assert_eq!(code, 2);
    let (code, _) = bump(&f, &gh, &["--windows-run", "x", "123"]);
    assert_eq!(code, 2);
}

/// A staging commit merged into `master` with a merge commit, the way a bump pull request lands
/// (ruleset of the corpus repo: master takes pull requests only). With `outside`, master first gets a
/// commit staging does not have (an outside contributor's merge), so the merge commit's files differ
/// from the staging commit. Returns the staging commit.
fn merged_by_pull_request(f: &Fixture, outside: bool) -> String {
    let corpus = f.dir.path().join("corpus");
    git(&corpus, &["checkout", "-qb", "staging", "master"]);
    std::fs::write(corpus.join("tests/c.al"), "z").unwrap();
    git(&corpus, &["add", "."]);
    git(&corpus, &["commit", "-qm", "c"]);
    let staging = git(&corpus, &["rev-parse", "HEAD"]);
    git(&corpus, &["checkout", "-q", "master"]);
    if outside {
        std::fs::write(corpus.join("tests/d.al"), "w").unwrap();
        git(&corpus, &["add", "."]);
        git(&corpus, &["commit", "-qm", "d"]);
    }
    git(&corpus, &["merge", "-q", "--no-ff", "-m", "bump", "staging"]);
    staging
}

#[test]
fn a_staging_commit_merged_into_master_by_pull_request_passes_the_checks_in_a_dry_run() {
    let f = fixture();
    let staging = merged_by_pull_request(&f, false);
    let gh = fake_gh(
        f.dir.path(),
        &run_json("success", &staging),
        &artifacts(&["27.5", "28.5", "29.0"], 2),
    );
    let (code, out) = bump(&f, &gh, &["--dry-run", "123"]);
    assert_eq!(code, 0, "{out}");
    assert!(out.contains("dry run: nothing changed"), "{out}");
}

#[test]
fn a_staging_commit_whose_merge_brought_other_master_changes_is_refused() {
    // The pull request run tests staging merged with master. When master had commits staging did not
    // have, the run's JUnit covers files the pinned staging commit does not hold.
    let f = fixture();
    let staging = merged_by_pull_request(&f, true);
    let gh = fake_gh(
        f.dir.path(),
        &run_json("success", &staging),
        &artifacts(&["27.5", "28.5", "29.0"], 2),
    );
    let (code, out) = bump(&f, &gh, &["--dry-run", "123"]);
    assert_ne!(code, 0, "{out}");
    assert!(out.contains("merge origin/master into"), "{out}");
}

/// A fake `gh` for a run whose artifacts each hold one named JUnit file: per leg the `(file, size, created_at)` that
/// `roles` gives, with ids from 201 in that order. Each download serves the artifact's own zip.
fn named_artifacts(f: &Fixture, roles: impl Fn(&str) -> Vec<(&'static str, u64, &'static str)>) -> PathBuf {
    let d = f.dir.path();
    let mut a = Vec::new();
    let mut id = 200;
    for leg in ["27.5", "28.5", "29.0"] {
        for (xml, size, at) in roles(leg) {
            id += 1;
            let src = d.join(format!("z{id}"));
            std::fs::create_dir_all(&src).unwrap();
            std::fs::write(src.join(xml), "<testsuites/>").unwrap();
            let st = Command::new("zip")
                .current_dir(&src)
                .args(["-q", &format!("{}/{id}.zip", d.display()), xml])
                .status()
                .unwrap();
            assert!(st.success());
            a.push(format!(
                r#"{{"id":{id},"name":"junit-test-results-{leg}","size_in_bytes":{size},"created_at":"{at}"}}"#
            ));
        }
    }
    let gh = fake_gh(
        d,
        &run_json("success", &f.on_branch),
        &format!(r#"{{"artifacts":[{}]}}"#, a.join(",")),
    );
    // Serve each artifact's zip: `api repos/.../actions/artifacts/ID/zip`.
    let dd = d.display();
    std::fs::write(
        &gh,
        format!(
            "#!/bin/sh\ncase \"$*\" in\n  *\"run view\"*) cat {dd}/run.json;;\n  */zip*) id=$(echo \"$*\" | sed 's#.*/artifacts/\\([0-9]*\\)/zip.*#\\1#'); cat {dd}/$id.zip;;\n  *artifacts*) cat {dd}/artifacts.json;;\n  *) echo \"unexpected gh $*\" >&2; exit 9;;\nesac\n"
        ),
    )
    .unwrap();
    gh
}

/// The three roles every leg has had since the OnPrem DotNet app runs in CI.
fn main_roles() -> Vec<(&'static str, u64, &'static str)> {
    vec![
        ("junit-al-language.xml", 250_000, "2026-10-19T19:00:00Z"),
        ("junit-al-language-onprem.xml", 6_000, "2026-10-19T18:40:00Z"),
        ("junit-al-language-onprem-dotnet.xml", 3_000, "2026-10-19T18:41:00Z"),
    ]
}

/// A job rerun of the bump pull request (corpus run 39303760055, attempt 2: BC 27.5 and OnPrem DotNet 29.0
/// re-ran) leaves the first attempt's artifact next to the new one under the same name. The role of each
/// artifact is the XML file it holds; per role the newest artifact is the one of the green attempt.
#[test]
fn a_rerun_job_leaves_two_artifacts_of_a_role_and_the_newest_wins() {
    let f = fixture();
    let gh = named_artifacts(&f, |leg| {
        let mut roles = main_roles();
        if leg == "27.5" {
            // The rerun oracle: smaller than the first attempt's, created later.
            roles.push(("junit-al-language.xml", 249_000, "2026-10-19T20:08:00Z"));
        }
        roles
    });
    let (code, out) = bump(&f, &gh, &["--dry-run", "123"]);
    assert_eq!(code, 0, "{out}");
    assert!(
        out.contains("27.5: oracle artifact 204, onprem artifact 202, onprem-dotnet artifact 203"),
        "{out}"
    );
    assert!(
        out.contains("28.5: oracle artifact 205, onprem artifact 206, onprem-dotnet artifact 207"),
        "{out}"
    );
}

/// A leg has five artifacts since the corpus added the Isolation Disabled job; a fourth since the corpus added the TestLibraries job: it is not part of the oracle.
#[test]
fn the_test_libraries_artifact_of_a_leg_is_the_oracle_of_the_testlibraries_suite() {
    let f = fixture();
    let gh = named_artifacts(&f, |_| {
        let mut roles = main_roles();
        // The TestLibraries job (corpus tests/al-language-testlibraries) runs with Microsoft's Tests-TestLibraries
        // installed: its file is the oracle of the suite testlibraries, which runs in an environment of its own.
        roles.push(("junit-al-language-testlibraries.xml", 900, "2026-10-19T18:42:00Z"));
        // The Isolation Disabled job (corpus tests/al-language-isolation-disabled, runner 130451): a fifth artifact.
        roles.push(("junit-al-language-isolation-disabled.xml", 400, "2026-10-19T18:43:00Z"));
        // The TryWrites job (corpus tests/al-language-trywrite-allowed, server setting DisableWriteInsideTryFunctions=false):
        // a sixth artifact.
        roles.push(("junit-al-language-trywrite-allowed.xml", 300, "2026-10-19T18:44:00Z"));
        roles
    });
    let (code, out) = bump(&f, &gh, &["--dry-run", "123"]);
    assert_eq!(code, 0, "{out}");
    assert!(
        out.contains("27.5: oracle artifact 201, onprem artifact 202, onprem-dotnet artifact 203, testlibraries artifact 204, isolation-disabled artifact 205, trywrite-allowed artifact 206"),
        "{out}"
    );
    assert!(
        out.contains("28.5: oracle artifact 207, onprem artifact 208, onprem-dotnet artifact 209, testlibraries artifact 210, isolation-disabled artifact 211, trywrite-allowed artifact 212"),
        "{out}"
    );
}

/// Since corpus PR 1704 (corpus ci.yml job test-install-session, "BC Install Session <ver>") a leg also has the file of
/// the app tests/al-language-install-session (corpus run 46806920695 of 8ab37f6d: six artifacts per leg, no Isolation
/// Disabled file). It is the oracle of the suite install-session (issue 9979).
#[test]
fn the_install_session_artifact_of_a_leg_is_the_oracle_of_the_install_session_suite() {
    let f = fixture();
    let gh = named_artifacts(&f, |_| {
        let mut roles = main_roles();
        roles.push(("junit-al-language-testlibraries.xml", 900, "2026-10-19T18:42:00Z"));
        roles.push(("junit-al-language-trywrite-allowed.xml", 300, "2026-10-19T18:44:00Z"));
        roles.push(("junit-al-language-install-session.xml", 600, "2026-10-19T18:45:00Z"));
        roles
    });
    let (code, out) = bump(&f, &gh, &["--dry-run", "123"]);
    assert_eq!(code, 0, "{out}");
    assert!(
        out.contains("27.5: oracle artifact 201, onprem artifact 202, onprem-dotnet artifact 203, testlibraries artifact 204, trywrite-allowed artifact 205, install-session artifact 206"),
        "{out}"
    );
    // What the bump hands to corpus_bump_edit.py (a_new_pin_adds_the_install_session_suite_and_moves_it_afterwards).
    assert!(
        out.contains("suite artifacts for oracle.toml: onprem-dotnet:27=203 testlibraries:27=204 trywrite-allowed:27=205 install-session:27=206 onprem-dotnet:28=209"),
        "{out}"
    );
    assert!(out.contains("dry run: nothing changed"), "{out}");
}

/// Corpus run 48482457409 of 245ca3a4 has eight artifacts per leg: the files of the jobs "BC Login Session <ver>"
/// (corpus ci.yml job test-login-session, tests/al-language-login-session) and "BC Implied App <ver>" (job
/// test-implied-app, tests/al-language-implied-app) are the oracles of the suites login-session and implied-app.
#[test]
fn the_login_session_and_implied_app_artifacts_of_a_leg_are_the_oracles_of_their_suites() {
    let f = fixture();
    let gh = named_artifacts(&f, |_| {
        let mut roles = main_roles();
        roles.push(("junit-al-language-login-session.xml", 700, "2026-10-19T18:45:00Z"));
        roles.push(("junit-al-language-implied-app.xml", 650, "2026-10-19T18:46:00Z"));
        roles
    });
    let (code, out) = bump(&f, &gh, &["--dry-run", "123"]);
    assert_eq!(code, 0, "{out}");
    assert!(
        out.contains("27.5: oracle artifact 201, onprem artifact 202, onprem-dotnet artifact 203, login-session artifact 204, implied-app artifact 205"),
        "{out}"
    );
    assert!(out.contains("login-session:27=204 implied-app:27=205"), "{out}");
    assert!(out.contains("dry run: nothing changed"), "{out}");
}

/// A JUnit file no row of tools/corpus_bump_suites.py names is refused before anything changes: a new corpus CI job
/// needs its row (and its suite) first.
#[test]
fn an_artifact_with_an_unknown_junit_file_is_refused() {
    let f = fixture();
    let gh = named_artifacts(&f, |_| {
        let mut roles = main_roles();
        roles.push(("junit-al-language-some-new-job.xml", 600, "2026-10-19T18:45:00Z"));
        roles
    });
    let (code, out) = bump(&f, &gh, &["--dry-run", "123"]);
    assert_eq!(code, 1, "{out}");
    assert!(
        out.contains("artifact 204 of junit-test-results-27.5 holds no known JUnit file"),
        "{out}"
    );
}

/// The GetUrl jobs of the corpus (corpus ci.yml jobs test-https-geturl, test-geturl-shapes-a, -b, -c, test-geturl-bounds
/// and test-geturl-service-objects): one JUnit file each, a suite each.
const GETURL_JOBS: [&str; 6] = [
    "https-geturl",
    "https-geturl-shapes-a",
    "https-geturl-shapes-b",
    "https-geturl-shapes-c",
    "https-geturl-bounds",
    "geturl-service-objects",
];

#[test]
fn the_artifacts_of_the_geturl_jobs_are_the_oracles_of_their_suites() {
    let f = fixture();
    let gh = named_artifacts(&f, |_| {
        let mut roles = main_roles();
        roles.extend([
            ("junit-al-language-https-geturl.xml", 700, "2026-12-20T22:45:00Z"),
            (
                "junit-al-language-https-geturl-shapes-a.xml",
                701,
                "2026-12-20T22:46:00Z",
            ),
            (
                "junit-al-language-https-geturl-shapes-b.xml",
                702,
                "2026-12-20T22:47:00Z",
            ),
            (
                "junit-al-language-https-geturl-shapes-c.xml",
                703,
                "2026-12-20T22:48:00Z",
            ),
            ("junit-al-language-https-geturl-bounds.xml", 704, "2026-12-20T22:49:00Z"),
            (
                "junit-al-language-geturl-service-objects.xml",
                705,
                "2026-12-20T22:50:00Z",
            ),
        ]);
        roles
    });
    let (code, out) = bump(&f, &gh, &["--dry-run", "123"]);
    assert_eq!(code, 0, "{out}");
    for (n, suite) in GETURL_JOBS.iter().enumerate() {
        assert!(out.contains(&format!("{suite}:27={}", 204 + n)), "{out}");
    }
}

/// Each GetUrl suite runs with the service-tier settings of its job, as the job writes them. The shapes b and c jobs
/// give BC 27 another OData address (its test runner does not start with an empty host label in it).
#[test]
fn a_new_pin_adds_the_geturl_suites_with_the_server_settings_of_their_jobs() {
    let sha = "0123456789abcdef0123456789abcdef01234567";
    let legs = [
        ["27", "1", "2", "5600", "72"],
        ["28", "3", "4", "5598", "72"],
        ["29", "5", "6", "5598", "72"],
    ];
    let ids: Vec<String> = GETURL_JOBS
        .iter()
        .enumerate()
        .flat_map(|(n, s)| [27, 28, 29].map(|m| format!("{s}:{m}={}", n * 100 + m)))
        .collect();
    let (_d, toml, _) = edit_copy_with(sha, "999", &legs, &[("SUITE_IDS", &ids.join(" "))]);
    let v: toml::Value = toml::from_str(&toml).unwrap();
    let long = |n: usize| format!("https://{}/", "a".repeat(n));
    let settings = |web: &str, win: &str, soap: &str, odata: &str| {
        vec![
            format!("PublicWebBaseUrl={web}"),
            format!("PublicWinBaseUrl={win}"),
            format!("PublicSOAPBaseUrl={soap}"),
            format!("PublicODataBaseUrl={odata}"),
        ]
    };
    for ver in v["version"].as_array().unwrap() {
        let major = ver["major"].as_integer().unwrap();
        let expected = [
            settings(
                "https://web.example.com/BC/",
                "https://win.example.com:8443/BC/",
                "https://soap.example.com:7047/BC/WS/",
                "https://odata.example.com:7048/BC/OData/",
            ),
            settings(
                "https://s-web.test:1/",
                "https://s-win.test:79/BC/",
                "https://s-soap.test:9/BC",
                "https://s-odata.test:43/BC",
            ),
            settings(
                "https://b..web.test/",
                "https://win./BC/",
                "https://.soap.test/BC",
                if major == 27 {
                    "https://odata.test/BC"
                } else {
                    "https://odata.test../BC"
                },
            ),
            settings(
                "https://c-web.test./",
                "https://c..win.test/BC/",
                "https://soap.test../BC",
                if major == 27 {
                    "https://c-odata.test/BC"
                } else {
                    "https://.odata.test/BC"
                },
            ),
            settings(&long(256), &long(257), "https://1.2.3.256/", "https://127.1/"),
            Vec::new(),
        ];
        for (n, (name, expected)) in GETURL_JOBS.iter().zip(expected).enumerate() {
            let s: Vec<_> = ver["suite"]
                .as_array()
                .unwrap()
                .iter()
                .filter(|s| s["name"].as_str() == Some(name))
                .collect();
            assert_eq!(s.len(), 1, "{name}: {toml}");
            let s = s[0];
            assert_eq!(s["artifact_id"].as_integer(), Some(n as i64 * 100 + major), "{name}");
            assert_eq!(
                s["app"].as_str(),
                Some(format!("corpus/tests/al-language-{name}").as_str())
            );
            assert_eq!(s["oracle"].as_str(), Some(format!("{major}/junit-{name}.xml").as_str()));
            let got: Vec<String> = s
                .get("server_settings")
                .and_then(|v| v.as_array())
                .map(|a| a.iter().map(|v| v.as_str().unwrap().to_string()).collect())
                .unwrap_or_default();
            assert_eq!(got, expected, "{name} BC {major}");
        }
    }
}

#[test]
fn usage_without_a_run_id() {
    let f = fixture();
    let gh = fake_gh(f.dir.path(), "{}", "{}");
    let (code, out) = bump(&f, &gh, &[]);
    assert_eq!(code, 2, "{out}");
    assert!(out.contains("usage"), "{out}");
}

/// Runs the oracle edit of the bump on a copy of the real `oracle/` with the given legs.
fn edit_copy(sha: &str, run: &str, legs: &[[&str; 5]]) -> (tempfile::TempDir, String, String) {
    edit_copy_with(sha, run, legs, &[])
}

/// [`edit_copy`] with environment variables (`SUITE_IDS`).
fn edit_copy_with(
    sha: &str,
    run: &str,
    legs: &[[&str; 5]],
    env: &[(&str, &str)],
) -> (tempfile::TempDir, String, String) {
    let dir = tempfile::tempdir().unwrap();
    std::fs::create_dir_all(dir.path().join("oracle")).unwrap();
    for f in ["oracle.toml", "README.md"] {
        std::fs::copy(root().join("oracle").join(f), dir.path().join("oracle").join(f)).unwrap();
    }
    let mut c = Command::new("python3");
    c.envs(env.iter().copied())
        .arg(root().join("tools/corpus_bump_edit.py"))
        .arg(dir.path())
        .arg(sha)
        .arg(run);
    for l in legs {
        c.args(l);
    }
    let o = c.output().unwrap();
    assert!(o.status.success(), "{}", String::from_utf8_lossy(&o.stderr));
    let toml = std::fs::read_to_string(dir.path().join("oracle/oracle.toml")).unwrap();
    let readme = std::fs::read_to_string(dir.path().join("oracle/README.md")).unwrap();
    (dir, toml, readme)
}

/// The values of the current pin, read from the real oracle.toml.
fn current() -> (String, String, Vec<[String; 5]>) {
    let t = std::fs::read_to_string(root().join("oracle/oracle.toml")).unwrap();
    let v: toml::Value = toml::from_str(&t).unwrap();
    let sha = v["corpus_commit"].as_str().unwrap().to_string();
    let mut run = String::new();
    let mut legs = Vec::new();
    for ver in v["version"].as_array().unwrap() {
        run = ver["workflow_run"].as_integer().unwrap().to_string();
        let onprem = ver["suite"]
            .as_array()
            .unwrap()
            .iter()
            .find(|s| s["name"].as_str() == Some("onprem"))
            .unwrap()["artifact_id"]
            .as_integer()
            .unwrap();
        legs.push([
            ver["major"].as_integer().unwrap().to_string(),
            ver["artifact_id"].as_integer().unwrap().to_string(),
            onprem.to_string(),
            "0".into(),
            "0".into(),
        ]);
    }
    (sha, run, legs)
}

#[test]
fn re_applying_the_current_pin_changes_neither_oracle_toml_nor_the_pin_and_ids_of_the_readme() {
    let (sha, run, legs) = current();
    let legs: Vec<[&str; 5]> = legs
        .iter()
        .map(|l| {
            [
                l[0].as_str(),
                l[1].as_str(),
                l[2].as_str(),
                l[3].as_str(),
                l[4].as_str(),
            ]
        })
        .collect();
    let (_d, toml, _readme) = edit_copy(&sha, &run, &legs);
    assert_eq!(
        toml,
        std::fs::read_to_string(root().join("oracle/oracle.toml")).unwrap()
    );
}

#[test]
fn a_new_pin_moves_the_legs_and_leaves_suites_of_other_runs_alone() {
    let (old_sha, _, _) = current();
    let sha = "0123456789abcdef0123456789abcdef01234567";
    let legs = [
        ["27", "1", "2", "5600", "72"],
        ["28", "3", "4", "5598", "72"],
        ["29", "5", "6", "5598", "72"],
    ];
    let (_d, toml, readme) = edit_copy(sha, "999", &legs);
    let v: toml::Value = toml::from_str(&toml).unwrap();
    assert_eq!(v["corpus_commit"].as_str(), Some(sha));
    for (ver, l) in v["version"].as_array().unwrap().iter().zip(&legs) {
        assert_eq!(ver["workflow_run"].as_integer(), Some(999));
        assert_eq!(ver["artifact_id"].as_integer().unwrap().to_string(), l[1]);
        for s in ver["suite"].as_array().unwrap() {
            if s["name"].as_str() == Some("onprem") {
                assert_eq!(s["artifact_id"].as_integer().unwrap().to_string(), l[2]);
                assert_eq!(s["workflow_run"].as_integer(), Some(999));
            } else {
                // The isolation probe comes from another run and keeps its own commit and run.
                assert_ne!(s["workflow_run"].as_integer(), Some(999), "{s:?}");
                assert_ne!(s.get("corpus_commit").and_then(|c| c.as_str()), Some(sha), "{s:?}");
            }
        }
    }
    assert!(readme.contains(&format!("| Corpus pin | `{sha}`")), "{readme}");
    assert!(!readme.contains(&format!("| Corpus pin | `{old_sha}`")));
    assert!(
        readme.contains("| 27 | 27.5 | `0123456` (the pin) | 999 | `junit-test-results-27.5` | 1 | 5600 |"),
        "{readme}"
    );
}

// SUITE_IDS names the artifact of each leg's TestLibraries file: the suite testlibraries moves to the run with it.
#[test]
fn a_new_pin_moves_the_testlibraries_suite_with_its_artifact() {
    let sha = "0123456789abcdef0123456789abcdef01234567";
    let legs = [
        ["27", "1", "2", "5600", "72"],
        ["28", "3", "4", "5598", "72"],
        ["29", "5", "6", "5598", "72"],
    ];
    let (_d, toml, _) = edit_copy_with(
        sha,
        "999",
        &legs,
        &[(
            "SUITE_IDS",
            "testlibraries:27=71 testlibraries:28=72 testlibraries:29=73",
        )],
    );
    let v: toml::Value = toml::from_str(&toml).unwrap();
    let mut seen = 0;
    for ver in v["version"].as_array().unwrap() {
        let major = ver["major"].as_integer().unwrap();
        for s in ver["suite"].as_array().unwrap() {
            if s["name"].as_str() == Some("testlibraries") {
                assert_eq!(s["artifact_id"].as_integer(), Some(44 + major), "{s:?}");
                assert_eq!(s["workflow_run"].as_integer(), Some(999), "{s:?}");
                seen += 1;
            }
        }
    }
    assert_eq!(seen, 3, "{toml}");
}

/// ADR-065: the bump updates the not-passing lists against HEAD, the commit before the bump, so it adds lines only for
/// cases the base oracle lacks (al-test-cli `--list-new-cases`; corpus_harness.rs
/// `list_new_cases_adds_only_cases_the_base_oracle_lacks`) and deletes stale lines. It never rewrites a list whole.
#[test]
fn the_bump_adds_lines_only_for_cases_the_base_oracle_lacks() {
    let script = std::fs::read_to_string(root().join("tools/corpus_bump.sh")).unwrap();
    let step = script
        .lines()
        .find(|l| l.trim_start().starts_with("list_pass --list-new-cases"))
        .expect("the list step");
    assert!(
        step.contains("--list-new-cases HEAD") && step.contains("--prune-not-passing"),
        "{step}"
    );
    assert!(!script.contains("--update-baseline"), "retired by ADR-065");
    let bot = std::fs::read_to_string(root().join("tools/corpus_bump_bot.sh")).unwrap();
    assert!(
        bot.contains("--list-new-cases HEAD --prune-not-passing"),
        "the bump bot's run"
    );
    assert!(bot.contains("--list-changes HEAD"), "the bump bot's commit gate");
}

/// ADR-081 decision 1: the bump runs the awaiting check (`al-test-cli --awaiting-assumptions`) before the list passes,
/// so their pass-loss tables know the assumptions the new pin contradicts. With `CORPUS_BUMP_LISTS=0` the script does
/// not run it: the bot runs it once and keeps its log (a manual REMOVE verdict must not abort the bot before its
/// report, and an automatic removal's `applied:` paths must reach the bot's commit check). A nonzero answer of that
/// check does not stop the bump.
#[test]
fn the_bump_runs_the_awaiting_check_before_the_list_passes() {
    let script = std::fs::read_to_string(root().join("tools/corpus_bump.sh")).unwrap();
    let at = |needle: &str| script.find(needle).unwrap_or_else(|| panic!("missing: {needle}"));
    let check = at("./target/release/al-test-cli --root . --awaiting-assumptions");
    let line = script[check..].lines().next().unwrap();
    assert!(line.contains("||"), "a landed pin must not stop the bump: {line}");
    let defined = at("awaiting_check() {");
    assert!(defined < check);
    let lists = at("list_pass --list-new-cases HEAD --prune-not-passing");
    assert!(defined < at("  awaiting_check\n") && at("  awaiting_check\n") < lists);
    assert_eq!(
        script.matches("awaiting_check\n").count(),
        1,
        "only the list step calls it"
    );
    assert!(
        !script.contains("|| awaiting_check"),
        "bot mode (CORPUS_BUMP_LISTS=0) leaves the check to the bot"
    );
}

/// ADR-081: the bump writes the old pin's pass-rate report before either mode moves the pin, gives it to every list
/// pass for the pass-loss table (a blocking loss is a to-do), checks the list lines as the bot does, and rewrites `metrics/awaiting-pending.txt` with the
/// awaiting check, whose per-area pending lines it prints and writes into the pull request body.
#[test]
fn the_bump_reports_the_old_pin_first_and_prints_the_pass_loss_and_pending_lists() {
    let script = std::fs::read_to_string(root().join("tools/corpus_bump.sh")).unwrap();
    let at = |needle: &str| script.find(needle).unwrap_or_else(|| panic!("missing: {needle}"));
    let report = at("--all-versions --no-ratchet --json \"$dir/pass-rate.json\"");
    assert!(report < at("[ \"$dry\" = 1 ] || old_pin_report\n  python3 -I \"$here/corpus_bump_pr.py\""));
    assert!(at("old_pin_report\ngit -C \"$corpus\" checkout -q \"$sha\"") > report);
    assert!(
        script.contains(r#"loss=(--pass-loss-before "$before" --pass-loss-awaiting "$pending_file")"#)
            && script.contains(r#"--baseline-diff "${loss[@]}""#)
    );
    assert!(at("pass loss: a pass the pin does not show wrong became failed") < at("TO DO before the pull request"));
    // The same check of the hand-added list lines as the bot's commit gate (ADR-081 decision 1b).
    let changes = at(r#"--list-changes HEAD "${loss[@]}""#);
    assert!(at("list_pass --prune-not-passing\n") < changes && changes < at("TO DO before the pull request"));
    assert!(script.contains("--awaiting-assumptions --update-awaiting-pending"));
    assert!(script.contains(r#"grep -E "^pending-serve " "$pending_file""#));
    assert!(script.contains("## Serving pending, per area (ADR-081)") && script.contains("## Pass loss (ADR-081)"));
    // The area issues move only after the bump commits (ADR-081 decision 2): the hand path keeps the awaiting output
    // and prints the command, it calls no `gh` itself.
    assert!(
        !script.contains(r#"python3 -I "$here/corpus_bump_area_issues.py""#),
        "the hand bump writes no issue"
    );
    assert!(
        script.contains(r#"tools/corpus_bump_area_issues.py --link metrics/awaiting-pending.txt --pin $sha $kept"#)
    );
    // ADR-081 decision 3 (owner, 2026-12-13): the count of the pending removals and its trend are printed, listed in the
    // pull request body, and a count that grew at two bumps in a row is a to-do.
    assert!(
        script.contains(r#""$here/pending_removal_step.sh" "$root""#)
            && script.contains("## Pending removal (ADR-081)")
    );
    assert!(script.contains("ask the owner before landing: the pending-removal count grew"));
}

/// The bump finishes itself: golden files regenerated and named for the commit, the lists pruned again after them,
/// the version gates checked (never edited), and what is left printed as a to-do list before the exit 1.
#[test]
fn the_bump_regenerates_golden_prunes_again_checks_gates_and_prints_a_todo_list() {
    let script = std::fs::read_to_string(root().join("tools/corpus_bump.sh")).unwrap();
    let at = |needle: &str| script.find(needle).unwrap_or_else(|| panic!("missing: {needle}"));
    let first = at("list_pass --list-new-cases HEAD --prune-not-passing");
    let golden = at("UPDATE_GOLDEN=1 cargo test --release -q -p al-test-cli --test corpus_resolve_deps -- --ignored");
    let second = at("list_pass --prune-not-passing");
    let gates = at("cargo test -q -p al-version");
    let todo = at("TO DO before the pull request");
    assert!(first < golden && golden < second && second < gates && gates < todo);
    assert!(script.contains("pinned_columns.rs") && script.contains("expected-unresolved.txt"));
    // A pass that exits 1 prints its cases and goes on; only an exit above 1 stops the bump.
    assert!(script.contains(r#"[ "$rc" -gt 1 ]"#) && script.contains("--baseline-diff"));
    assert!(!script.contains("gates.rs\" "), "gates are never edited by the script");
    assert!(!script.contains("sed -i") || !script.contains("gates.rs"));
}

/// The tables the runtime derives from corpus files (`tools/corpus_tables.sh`) are regenerated against the new pin
/// after the citation rewrite and before the build of the first list pass: a stale table gives the old pin's values
/// (the bump to fbf82892: Windows Language 1067 failed on BC 28 because `windows_language_rows.rs` still held the
/// older `65001`). The citation rewrite runs first, so it cannot change a generated file after its generator.
#[test]
fn the_bump_regenerates_the_tables_derived_from_the_corpus_before_the_first_list_pass() {
    let script = std::fs::read_to_string(root().join("tools/corpus_bump.sh")).unwrap();
    let at = |needle: &str| script.find(needle).unwrap_or_else(|| panic!("missing: {needle}"));
    let rewrite = at("--rewrite-citations \"$old\"");
    let regen = at("bash \"$here/corpus_tables.sh\" regenerate \"$root\"");
    let build = regen
        + script[regen..]
            .find("cargo build --release -q")
            .expect("a build after the tables");
    let first = at("list_pass --list-new-cases HEAD --prune-not-passing");
    assert!(rewrite < regen && regen < build && build < first);
    // One owner of the list: the script names no generator test of a table itself.
    assert!(!script.contains("--test windows_language_rows") && !script.contains("--test conv_matrix_rows"));
}

/// The citations by name move to the new pin before the first list pass: the strict-order list
/// (`metrics/strict-order-codeunits.txt`) holds citation tokens, and a list pass reads it.
#[test]
fn the_bump_rewrites_the_citations_before_the_first_list_pass() {
    let script = std::fs::read_to_string(root().join("tools/corpus_bump.sh")).unwrap();
    let at = |needle: &str| script.find(needle).unwrap_or_else(|| panic!("missing: {needle}"));
    let rewrite = at("--rewrite-citations \"$old\"");
    let first = at("list_pass --list-new-cases HEAD --prune-not-passing");
    let build = at("cargo build --release -q");
    assert!(
        build < rewrite && rewrite < first,
        "the rewrite runs after the release build and before the first list pass"
    );
}

/// ADR-013 amendment of 2026-11-10: Microsoft's apps come only from the pinned builds in the artifact cache. The bump
/// fills the cache after the build and before the first list pass and the golden files, and a fetch that fails stops
/// it there: a list pass without the apps would record every case that needs one, and the golden files would be
/// written without them (the tests refuse that too, `corpus_resolve_deps`).
#[test]
fn the_bump_fetches_microsofts_apps_before_the_lists_and_the_golden_files() {
    let script = std::fs::read_to_string(root().join("tools/corpus_bump.sh")).unwrap();
    let at = |needle: &str| script.find(needle).unwrap_or_else(|| panic!("missing: {needle}"));
    let finish = at("finish() {");
    let build = finish
        + script[finish..]
            .find("cargo build --release -q")
            .expect("finish builds");
    // The fetch's output is kept so a stale suite oracle can be explained (explain_setup_error); a failure still stops.
    let fetch =
        at("./target/release/al-test-cli --root . --all-versions --fetch-deps 2>&1 | tee \"$fetch_log\" \\\n    || { ");
    let stop = &script[fetch..fetch + script[fetch..].find('\n').unwrap() + 400];
    assert!(stop.contains("die \""), "{stop}");
    let lists = at("list_pass --list-new-cases HEAD --prune-not-passing");
    let golden = at("UPDATE_GOLDEN=1 cargo test --release -q -p al-test-cli --test corpus_resolve_deps -- --ignored");
    assert!(build < fetch && fetch < lists && lists < golden);
    // The build the golden files were made against is printed.
    assert!(script[golden..].contains("golden files generated against BC build $golden_build"));
}

// SUITE_IDS names the artifact of each leg's Isolation Disabled file. A version without the suite gets it (the suite
// cannot be in oracle.toml before the pinned corpus holds its app); a version with it moves it to the run.
#[test]
fn a_new_pin_adds_the_isolation_disabled_suite_and_moves_it_afterwards() {
    let sha = "0123456789abcdef0123456789abcdef01234567";
    let legs = [
        ["27", "1", "2", "5600", "72"],
        ["28", "3", "4", "5598", "72"],
        ["29", "5", "6", "5598", "72"],
    ];
    let (d, toml, _) = edit_copy_with(
        sha,
        "999",
        &legs,
        &[(
            "SUITE_IDS",
            "isolation-disabled:27=81 isolation-disabled:28=82 isolation-disabled:29=83",
        )],
    );
    let v: toml::Value = toml::from_str(&toml).unwrap();
    for ver in v["version"].as_array().unwrap() {
        let major = ver["major"].as_integer().unwrap();
        let s = ver["suite"]
            .as_array()
            .unwrap()
            .iter()
            .filter(|s| s["name"].as_str() == Some("isolation-disabled"))
            .collect::<Vec<_>>();
        assert_eq!(s.len(), 1, "{toml}");
        assert_eq!(s[0]["artifact_id"].as_integer(), Some(54 + major), "{toml}");
        assert_eq!(s[0]["workflow_run"].as_integer(), Some(999), "{toml}");
        assert_eq!(s[0]["runner"].as_integer(), Some(130451), "{toml}");
        assert_eq!(
            s[0]["app"].as_str(),
            Some("corpus/tests/al-language-isolation-disabled")
        );
        // Another suite is left as it was (the isolation probe keeps its own run).
        assert!(
            ver["suite"]
                .as_array()
                .unwrap()
                .iter()
                .any(|s| s["name"].as_str() == Some("onprem"))
        );
    }
    // A second bump moves the suite instead of adding another.
    let again = Command::new("python3")
        .env(
            "SUITE_IDS",
            "isolation-disabled:27=91 isolation-disabled:28=92 isolation-disabled:29=93",
        )
        .arg(root().join("tools/corpus_bump_edit.py"))
        .arg(d.path())
        .arg(sha)
        .arg("1000")
        .args(legs.iter().flatten())
        .output()
        .unwrap();
    assert!(again.status.success(), "{}", String::from_utf8_lossy(&again.stderr));
    let v: toml::Value =
        toml::from_str(&std::fs::read_to_string(d.path().join("oracle/oracle.toml")).unwrap()).unwrap();
    for ver in v["version"].as_array().unwrap() {
        let s: Vec<_> = ver["suite"]
            .as_array()
            .unwrap()
            .iter()
            .filter(|s| s["name"].as_str() == Some("isolation-disabled"))
            .collect();
        assert_eq!(s.len(), 1);
        assert_eq!(s[0]["workflow_run"].as_integer(), Some(1000));
    }
}

// SUITE_IDS names the artifact of each leg's TryWrites file (corpus job "BC TryWrites", server setting
// DisableWriteInsideTryFunctions=false). A version without the suite gets it with the job's setting; a later bump moves it.
#[test]
fn a_new_pin_adds_the_trywrite_allowed_suite_with_its_server_setting() {
    let sha = "0123456789abcdef0123456789abcdef01234567";
    let legs = [
        ["27", "1", "2", "5600", "72"],
        ["28", "3", "4", "5598", "72"],
        ["29", "5", "6", "5598", "72"],
    ];
    let (d, toml, _) = edit_copy_with(
        sha,
        "999",
        &legs,
        &[(
            "SUITE_IDS",
            "trywrite-allowed:27=61 trywrite-allowed:28=62 trywrite-allowed:29=63",
        )],
    );
    let v: toml::Value = toml::from_str(&toml).unwrap();
    for ver in v["version"].as_array().unwrap() {
        let major = ver["major"].as_integer().unwrap();
        let s: Vec<_> = ver["suite"]
            .as_array()
            .unwrap()
            .iter()
            .filter(|s| s["name"].as_str() == Some("trywrite-allowed"))
            .collect();
        assert_eq!(s.len(), 1, "{toml}");
        assert_eq!(s[0]["artifact_id"].as_integer(), Some(34 + major), "{toml}");
        assert_eq!(s[0]["workflow_run"].as_integer(), Some(999), "{toml}");
        assert_eq!(s[0]["app"].as_str(), Some("corpus/tests/al-language-trywrite-allowed"));
        assert_eq!(
            s[0]["oracle"].as_str().map(str::to_string),
            Some(format!("{major}/junit-trywrite-allowed.xml"))
        );
        assert_eq!(
            s[0]["server_settings"].as_array().unwrap()[0].as_str(),
            Some("DisableWriteInsideTryFunctions=false")
        );
    }
    let again = Command::new("python3")
        .env(
            "SUITE_IDS",
            "trywrite-allowed:27=71 trywrite-allowed:28=72 trywrite-allowed:29=73",
        )
        .arg(root().join("tools/corpus_bump_edit.py"))
        .arg(d.path())
        .arg(sha)
        .arg("1000")
        .args(legs.iter().flatten())
        .output()
        .unwrap();
    assert!(again.status.success(), "{}", String::from_utf8_lossy(&again.stderr));
    let v: toml::Value =
        toml::from_str(&std::fs::read_to_string(d.path().join("oracle/oracle.toml")).unwrap()).unwrap();
    for ver in v["version"].as_array().unwrap() {
        let s: Vec<_> = ver["suite"]
            .as_array()
            .unwrap()
            .iter()
            .filter(|s| s["name"].as_str() == Some("trywrite-allowed"))
            .collect();
        assert_eq!(s.len(), 1);
        assert_eq!(s[0]["workflow_run"].as_integer(), Some(1000));
    }
}

// SUITE_IDS names the artifact of each leg's Install Session file (corpus job "BC Install Session", issue 9979). A version
// without the suite gets it: a plain suite of the main environment (no runner, extra apps or settings: the job publishes
// the main job's apps, then the test app); a later bump moves it.
#[test]
fn a_new_pin_adds_the_install_session_suite_and_moves_it_afterwards() {
    let sha = "0123456789abcdef0123456789abcdef01234567";
    let legs = [
        ["27", "1", "2", "5600", "72"],
        ["28", "3", "4", "5598", "72"],
        ["29", "5", "6", "5598", "72"],
    ];
    let ids = "install-session:27=41 install-session:28=42 install-session:29=43";
    let (d, toml, _) = edit_copy_with(sha, "999", &legs, &[("SUITE_IDS", ids)]);
    let v: toml::Value = toml::from_str(&toml).unwrap();
    for ver in v["version"].as_array().unwrap() {
        let major = ver["major"].as_integer().unwrap();
        let s: Vec<_> = ver["suite"]
            .as_array()
            .unwrap()
            .iter()
            .filter(|s| s["name"].as_str() == Some("install-session"))
            .collect();
        assert_eq!(s.len(), 1, "{toml}");
        let s = s[0].as_table().unwrap();
        assert_eq!(s["artifact_id"].as_integer(), Some(14 + major), "{toml}");
        assert_eq!(s["workflow_run"].as_integer(), Some(999), "{toml}");
        assert_eq!(s["app"].as_str(), Some("corpus/tests/al-language-install-session"));
        assert_eq!(
            s["oracle"].as_str().map(str::to_string),
            Some(format!("{major}/junit-install-session.xml"))
        );
        assert_eq!(
            s["baseline"].as_str().map(str::to_string),
            Some(format!("metrics/{major}/not-passing-install-session.txt"))
        );
        let mut keys: Vec<&str> = s.keys().map(String::as_str).collect();
        keys.sort();
        assert_eq!(
            keys,
            [
                "app",
                "artifact_id",
                "baseline",
                "name",
                "oracle",
                "own_environment",
                "workflow_run"
            ],
            "{toml}"
        );
        // The job "BC Install Session" alone installs the app, whose subscribers reach every session of its environment.
        assert_eq!(s["own_environment"].as_bool(), Some(true), "{toml}");
        assert!(
            root()
                .join(format!("metrics/{major}/not-passing-install-session.txt"))
                .is_file()
        );
    }
    let again = Command::new("python3")
        .env(
            "SUITE_IDS",
            "install-session:27=51 install-session:28=52 install-session:29=53",
        )
        .arg(root().join("tools/corpus_bump_edit.py"))
        .arg(d.path())
        .arg(sha)
        .arg("1000")
        .args(legs.iter().flatten())
        .output()
        .unwrap();
    assert!(again.status.success(), "{}", String::from_utf8_lossy(&again.stderr));
    let v: toml::Value =
        toml::from_str(&std::fs::read_to_string(d.path().join("oracle/oracle.toml")).unwrap()).unwrap();
    for ver in v["version"].as_array().unwrap() {
        let s: Vec<_> = ver["suite"]
            .as_array()
            .unwrap()
            .iter()
            .filter(|s| s["name"].as_str() == Some("install-session"))
            .collect();
        assert_eq!(s.len(), 1);
        assert_eq!(s[0]["workflow_run"].as_integer(), Some(1000));
        assert_eq!(
            s[0]["artifact_id"].as_integer(),
            Some(24 + ver["major"].as_integer().unwrap())
        );
    }
}

// A version without the suites login-session and implied-app gets them. Each names the fixture apps only its corpus CI
// job publishes (corpus .github/workflows/ci.yml, `app_dirs` of the jobs test-login-session and test-implied-app), in
// the job's order, as `extra_dirs`: no other pass publishes them.
#[test]
fn a_new_pin_adds_the_login_session_and_implied_app_suites_with_their_fixture_folders() {
    let sha = "0123456789abcdef0123456789abcdef01234567";
    let legs = [
        ["27", "1", "2", "5600", "72"],
        ["28", "3", "4", "5598", "72"],
        ["29", "5", "6", "5598", "72"],
    ];
    let ids = "login-session:27=41 login-session:28=42 login-session:29=43 implied-app:27=51 implied-app:28=52 implied-app:29=53";
    let (_d, toml, _) = edit_copy_with(sha, "999", &legs, &[("SUITE_IDS", ids)]);
    let v: toml::Value = toml::from_str(&toml).unwrap();
    let login = ["a", "b", "c", "d", "e", "f"];
    let implied = [
        "a", "b", "d", "e", "e4", "c", "e5", "p", "e5p", "h", "e6", "e8", "e2a", "e2b", "h4", "p4",
    ];
    for ver in v["version"].as_array().unwrap() {
        let major = ver["major"].as_integer().unwrap();
        for (name, first, fixture, dirs) in [
            ("login-session", 14, "login", &login[..]),
            ("implied-app", 24, "implied", &implied[..]),
        ] {
            let s: Vec<_> = ver["suite"]
                .as_array()
                .unwrap()
                .iter()
                .filter(|s| s["name"].as_str() == Some(name))
                .collect();
            assert_eq!(s.len(), 1, "{toml}");
            let s = s[0].as_table().unwrap();
            assert_eq!(s["artifact_id"].as_integer(), Some(first + major), "{toml}");
            assert_eq!(s["workflow_run"].as_integer(), Some(999), "{toml}");
            assert_eq!(
                s["app"].as_str().map(str::to_string),
                Some(format!("corpus/tests/al-language-{name}"))
            );
            assert_eq!(
                s["oracle"].as_str().map(str::to_string),
                Some(format!("{major}/junit-{name}.xml"))
            );
            let got: Vec<&str> = s["extra_dirs"]
                .as_array()
                .unwrap()
                .iter()
                .map(|d| d.as_str().unwrap())
                .collect();
            let want: Vec<String> = dirs
                .iter()
                .map(|d| format!("corpus/tests/al-language-{fixture}-{d}"))
                .collect();
            assert_eq!(got, want, "{toml}");
            let mut keys: Vec<&str> = s.keys().map(String::as_str).collect();
            keys.sort();
            assert_eq!(
                keys,
                [
                    "app",
                    "artifact_id",
                    "baseline",
                    "extra_dirs",
                    "name",
                    "oracle",
                    "workflow_run"
                ],
                "{toml}"
            );
            assert!(root().join(format!("metrics/{major}/not-passing-{name}.txt")).is_file());
        }
    }
}

/// A failed artifact download (GitHub answered HTTP 502 on 2026-11-11) is reported as a download error with gh's
/// message, not as an artifact that "holds no known JUnit file".
#[test]
fn a_failed_artifact_download_is_reported_as_a_download_error() {
    let f = fixture();
    let d = f.dir.path();
    let gh = fake_gh(
        d,
        &run_json("success", &f.on_branch),
        &artifacts(&["27.5", "28.5", "29.0"], 4),
    );
    std::fs::write(
        &gh,
        format!(
            "#!/bin/sh\ncase \"$*\" in\n  *\"run view\"*) cat {dd}/run.json;;\n  */zip*) echo 'gh: Server Error (HTTP 502)' >&2; exit 1;;\n  *artifacts*) cat {dd}/artifacts.json;;\n  *) echo \"unexpected gh $*\" >&2; exit 9;;\nesac\n",
            dd = d.display()
        ),
    )
    .unwrap();
    let (code, out) = bump(&f, &gh, &["--dry-run", "123"]);
    assert_eq!(code, 1, "{out}");
    assert!(out.contains("HTTP 502"), "{out}");
    assert!(out.contains("downloading artifact"), "{out}");
    assert!(!out.contains("holds no known JUnit file"), "{out}");
}

/// The CLI refuses a suite oracle recorded for an older corpus commit whose app the pin changed (src/pin.rs). For the
/// isolation probe (Windows nightly only) the bump points to tools/record_windows_oracle.sh instead of blaming the
/// artifact feed, on both paths that run the CLI: the fetch of Microsoft's apps and a list pass.
#[test]
fn a_stale_suite_oracle_points_to_record_windows_oracle() {
    let script = std::fs::read_to_string(root().join("tools/corpus_bump.sh")).unwrap();
    let helper = script
        .find("explain_setup_error() {")
        .expect("the helper that explains a setup error");
    let body = &script[helper..helper + script[helper..].find("\n}\n").unwrap()];
    assert!(body.contains("the oracle is recorded for corpus commit"), "{body}");
    assert!(body.contains("tools/record_windows_oracle.sh"), "{body}");
    let fetch = script.find("--all-versions --fetch-deps").unwrap();
    let after_fetch = &script[fetch..fetch + 600];
    assert!(after_fetch.contains("explain_setup_error"), "{after_fetch}");
    let list = script.find("list_pass() {").unwrap();
    let list_body = &script[list..list + script[list..].find("\n}\n").unwrap()];
    assert!(list_body.contains("explain_setup_error"), "{list_body}");
}

/// The five jobs of the corpus since corpus PR 2510 (corpus ci.yml jobs test-geturl-bounds-b, test-login-narrowed,
/// test-subscriber-order, test-subscriber-cells and test-de-de): one JUnit file each, a suite each.
const LATER_JOBS: [&str; 5] = [
    "https-geturl-bounds-b",
    "login-narrowed",
    "subord-app",
    "subcell-test",
    "de-de",
];

#[test]
fn the_artifacts_of_the_later_jobs_are_the_oracles_of_their_suites() {
    let f = fixture();
    let gh = named_artifacts(&f, |_| {
        let mut roles = main_roles();
        roles.extend([
            (
                "junit-al-language-https-geturl-bounds-b.xml",
                700,
                "2026-12-24T08:45:00Z",
            ),
            ("junit-al-language-login-narrowed.xml", 701, "2026-12-24T08:46:00Z"),
            ("junit-al-language-subord-app.xml", 702, "2026-12-24T08:47:00Z"),
            ("junit-al-language-subcell-test.xml", 703, "2026-12-24T08:48:00Z"),
            ("junit-al-language-de-de.xml", 704, "2026-12-24T08:49:00Z"),
        ]);
        roles
    });
    let (code, out) = bump(&f, &gh, &["--dry-run", "123"]);
    assert_eq!(code, 0, "{out}");
    for (n, suite) in LATER_JOBS.iter().enumerate() {
        assert!(out.contains(&format!("{suite}:27={}", 204 + n)), "{out}");
    }
}

/// Each later suite gets the environment of its job: the settings of GetUrl Bounds B, the fixture apps of the two
/// subscriber jobs in `app_dirs` order, and an environment of its own for the narrowed-login and de-DE apps.
#[test]
fn a_new_pin_adds_the_later_suites_with_the_environment_of_their_jobs() {
    let sha = "0123456789abcdef0123456789abcdef01234567";
    let legs = [
        ["27", "1", "2", "5600", "72"],
        ["28", "3", "4", "5598", "72"],
        ["29", "5", "6", "5598", "72"],
    ];
    let ids: Vec<String> = LATER_JOBS
        .iter()
        .enumerate()
        .flat_map(|(n, s)| [27, 28, 29].map(|m| format!("{s}:{m}={}", n * 100 + m)))
        .collect();
    let (_d, toml, _) = edit_copy_with(sha, "999", &legs, &[("SUITE_IDS", &ids.join(" "))]);
    let v: toml::Value = toml::from_str(&toml).unwrap();
    let fixtures = |prefix: &str, names: &str| -> Vec<String> {
        names
            .split(' ')
            .map(|n| format!("corpus/tests/al-language-{prefix}-{n}"))
            .collect()
    };
    let subord = fixtures("subord", "lg e0 f0 h0 s0 b0 e1 nz na e2 e3 e4 e5 f5 h5 s5 b5");
    let subcell = fixtures("subcell", "anchor z1 p1 ma z2 e1 mb z3 mc p2 z4 md");
    let bounds_b = vec![
        format!("PublicWebBaseUrl=https://{}.{}/", "a".repeat(64), "a".repeat(192)),
        "PublicWinBaseUrl=https://loopback/".to_string(),
        "PublicSOAPBaseUrl=https://0377.1/".to_string(),
        "PublicODataBaseUrl=https://1.2.65535/".to_string(),
    ];
    let strings = |s: &toml::Value, key: &str| -> Vec<String> {
        s.get(key)
            .and_then(|v| v.as_array())
            .map(|a| a.iter().map(|v| v.as_str().unwrap().to_string()).collect())
            .unwrap_or_default()
    };
    for ver in v["version"].as_array().unwrap() {
        let major = ver["major"].as_integer().unwrap();
        for (n, name) in LATER_JOBS.iter().enumerate() {
            let s: Vec<_> = ver["suite"]
                .as_array()
                .unwrap()
                .iter()
                .filter(|s| s["name"].as_str() == Some(name))
                .collect();
            assert_eq!(s.len(), 1, "{name}: {toml}");
            let s = s[0];
            assert_eq!(s["artifact_id"].as_integer(), Some(n as i64 * 100 + major), "{name}");
            assert_eq!(
                s["app"].as_str(),
                Some(format!("corpus/tests/al-language-{name}").as_str())
            );
            assert_eq!(s["oracle"].as_str(), Some(format!("{major}/junit-{name}.xml").as_str()));
            let extra_dirs = match *name {
                "subord-app" => subord.clone(),
                "subcell-test" => subcell.clone(),
                _ => Vec::new(),
            };
            assert_eq!(strings(s, "extra_dirs"), extra_dirs, "{name} BC {major}");
            let settings = if *name == "https-geturl-bounds-b" {
                bounds_b.clone()
            } else {
                Vec::new()
            };
            assert_eq!(strings(s, "server_settings"), settings, "{name} BC {major}");
            let own = matches!(*name, "login-narrowed" | "de-de");
            assert_eq!(
                s.get("own_environment").and_then(|v| v.as_bool()).unwrap_or(false),
                own,
                "{name} BC {major}"
            );
        }
    }
}
