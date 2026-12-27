//! `--installed-app NAME` end to end (ADR-076, step 1) on a fake artifact. Nothing here is Microsoft's code.

use super::*;

const BUILD: &str = "28.5.54151.58194";

/// A test app that depends on nothing and runs codeunit 50300 by its id, and a machine whose artifact of `BUILD` holds
/// the app "Fake Installed" with that codeunit. Runs the tests with `extra`.
fn run_with(extra: &[&str]) -> Output {
    let d = tempfile::tempdir().unwrap();
    let apps = d.path().join(format!(
        "home/.bcartifacts.cache/sandbox/{BUILD}/platform/Applications/Fake/Test"
    ));
    std::fs::create_dir_all(&apps).unwrap();
    std::fs::write(
        apps.join("Fake Installed.Source.zip"),
        super::dependencies::zip(&[
            (
                "app.json",
                r#"{"id":"22222222-0000-0000-0000-000000000031","name":"Fake Installed","publisher":"Microsoft","version":"28.5.54151.58194","dependencies":[]}"#,
            ),
            (
                "src/Lib.Codeunit.al",
                "codeunit 50300 \"Fake Installed Lib\" { trigger OnRun() begin end; }",
            ),
        ]),
    )
    .unwrap();
    let app = one_file_app(
        d.path(),
        "app",
        "22222222-0000-0000-0000-000000000032",
        "By Id",
        "T.Codeunit.al",
        "codeunit 50321 \"By Id Tests\" { Subtype = Test; [Test] procedure RunsById() begin Codeunit.Run(50300); end; }",
    );
    let home = d.path().join("home");
    let cache = d.path().join("cache");
    let mut args = vec![
        "test",
        app.to_str().unwrap(),
        "--bc-version",
        BUILD,
        "--no-download",
        "--no-test-data",
        "--cache-dir",
        cache.to_str().unwrap(),
    ];
    args.extend_from_slice(extra);
    alrunner_with(
        &args,
        &[
            ("HOME", home.to_str().unwrap()),
            ("USERPROFILE", home.to_str().unwrap()),
        ],
    )
}

#[test]
fn a_call_by_id_finds_the_object_of_an_installed_app_only_with_the_option() {
    let without = run_with(&[]);
    assert_ne!(code(&without), 0, "{}", text(&without));
    assert!(!text(&without).contains("1 passed"), "{}", text(&without));
    let with = run_with(&["--installed-app", "fake installed"]);
    assert_eq!(code(&with), 0, "{}", text(&with));
    assert!(text(&with).contains("Tests: 1 total, 1 passed"), "{}", text(&with));
}

#[test]
fn an_installed_app_that_the_artifact_does_not_have_stops_the_run() {
    let o = run_with(&["--installed-app", "Fake Gone", "--allow-missing-dependencies"]);
    assert_eq!(code(&o), 2, "{}", text(&o));
    assert!(text(&o).contains("`Fake Gone`"), "{}", text(&o));
}

#[test]
fn an_id_or_a_path_stops_the_run() {
    for v in ["22222222-0000-0000-0000-000000000031", "libs/Fake Installed.app"] {
        let o = run_with(&["--installed-app", v]);
        assert_eq!(code(&o), 2, "{}", text(&o));
        assert!(text(&o).contains(v), "{}", text(&o));
    }
}
