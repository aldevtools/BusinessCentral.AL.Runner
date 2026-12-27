//! Tests of how `passes` groups the suites of a version into passes (corpus PR 2034 `alone`, `own_environment`).

use super::*;

/// A suite entry of the corpus config with `key = value` set.
fn suite_with(name: &str, key: &str, value: bool) -> config::SuiteEntry {
    let t = format!(
        "[[version.suite]]\nname = \"{name}\"\napp = \"corpus/tests/x\"\noracle = \"o.xml\"\nbaseline = \"b.txt\"\n{key} = {value}\n"
    );
    toml::from_str::<toml::Value>(&t).unwrap()["version"]["suite"][0]
        .clone()
        .try_into()
        .unwrap()
}

fn version_of(suites: Vec<config::SuiteEntry>) -> config::VersionEntry {
    let mut version: config::VersionEntry =
        toml::from_str("major = 28\nbc_version = \"28.4\"\njunit = \"j.xml\"\nbaseline = \"b.txt\"").unwrap();
    version.suites = suites;
    version
}

// Corpus PR 2034: two `alone` suites form one pass that is not main, with no extra apps; a suite without the key
// stays in the main pass.
#[test]
fn alone_suites_share_one_pass_of_their_own() {
    let version = version_of(vec![
        suite_with("a", "alone", true),
        suite_with("plain", "alone", false),
        suite_with("b", "alone", true),
    ]);
    let all = passes(&version);
    let shape: Vec<(bool, bool, Vec<&str>)> = all
        .iter()
        .map(|(v, p)| (p.main, p.alone, v.suites.iter().map(|s| s.name.as_str()).collect()))
        .collect();
    assert_eq!(shape, [(true, false, vec!["plain"]), (false, true, vec!["a", "b"])]);
}

// The install-session suite's app subscribes to Company Triggers OnCompanyOpen of every session of its environment
// (corpus tests/al-language-install-session/IsInstallSession.al:82); the corpus CI installs it in the job
// "BC Install Session" only (corpus ci.yml, job test-install-session). A suite that says `own_environment` runs in a
// pass of its own, so its subscribers do not reach the main app's tests.
#[test]
fn an_own_environment_suite_runs_in_a_pass_of_its_own() {
    let version = version_of(vec![
        suite_with("install", "own_environment", true),
        suite_with("plain", "own_environment", false),
    ]);
    let all = passes(&version);
    let shape: Vec<(bool, Vec<&str>)> = all
        .iter()
        .map(|(v, p)| (p.main, v.suites.iter().map(|s| s.name.as_str()).collect()))
        .collect();
    assert_eq!(shape, [(true, vec!["plain"]), (false, vec!["install"])]);
}

// The corpus CI runs each of these suites in a job of its own (corpus ci.yml, jobs test-install-session and
// test-login-narrowed), each on a fresh service tier: the login code of one app never runs in the other's sessions. Two
// suites that say `own_environment` get two passes, and each pass counts its work under a name of its own.
#[test]
fn two_own_environment_suites_run_in_two_passes_with_two_names() {
    let version = version_of(vec![
        suite_with("install", "own_environment", true),
        suite_with("plain", "own_environment", false),
        suite_with("narrowed", "own_environment", true),
        suite_with("isolation", "alone", true),
    ]);
    let all = passes(&version);
    let shape: Vec<(String, Vec<&str>)> = all
        .iter()
        .map(|(v, p)| (p.work_name(), v.suites.iter().map(|s| s.name.as_str()).collect()))
        .collect();
    let expected = [
        ("main", vec!["plain"]),
        ("suite: install", vec!["install"]),
        ("suite: narrowed", vec!["narrowed"]),
        ("extra apps: ", vec!["isolation"]),
    ];
    assert_eq!(shape, expected.map(|(name, suites)| (name.to_string(), suites)));
}
