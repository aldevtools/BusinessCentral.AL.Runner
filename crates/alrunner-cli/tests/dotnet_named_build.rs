//! The build of a run whose Microsoft packages are all on disk (al-runner issue 10235): the service tier of the DotNet
//! helper is the named build's. No DLL and no helper: offline, the run says at its start which build's runtime it asks.

mod support;

use std::path::Path;
use std::process::Command;

const SYSTEM_APP_ID: &str = "8874ed3a-0643-4247-9ced-7a7002f7135d";
const NAMED: &str = "29.1.57326.59368";

fn write(dir: &Path, rel: &str, text: &str) {
    let path = dir.join(rel);
    std::fs::create_dir_all(path.parent().unwrap()).unwrap();
    std::fs::write(path, text).unwrap();
}

/// An invented platform `System.app`: a manifest and one AL file.
fn system_app(dir: &Path) {
    std::fs::create_dir_all(dir).unwrap();
    let manifest = format!(
        r#"<Package xmlns="http://schemas.microsoft.com/navx/2015/manifest">
  <App Id="{SYSTEM_APP_ID}" Name="System" Publisher="Microsoft" Version="29.0.55782.0" Runtime="18.0" />
</Package>"#
    );
    let entries = [
        ("NavxManifest.xml", manifest),
        ("src/X.al", "codeunit 1900 \"X\" { }".to_string()),
    ];
    std::fs::write(dir.join("System.app"), support::zip(&entries)).unwrap();
}

/// Runs a test app over `--package-cache <System.app>`, offline, with an empty cache and no extracted artifact but the
/// ones `extracted` names.
fn run(root: &Path, extra: &[&str]) -> String {
    let app = root.join("app");
    write(
        &app,
        "app.json",
        r#"{"id":"5d0c1f3a-7b2e-4c1d-9a8e-2f6b3c4d5e61","name":"Probe","publisher":"Repro","version":"1.0.0.0","platform":"29.0.0.0","runtime":"18.0","target":"OnPrem"}"#,
    );
    write(
        &app,
        "src/T.al",
        "codeunit 50100 \"T\" { Subtype = Test; [Test] procedure P() begin end; }",
    );
    system_app(&root.join("packages"));
    let out = Command::new(env!("CARGO_BIN_EXE_al-runner"))
        .env("HOME", root.join("home"))
        .env("ALRUNNER_NO_PATH_NOTE", "1")
        .arg("test")
        .arg(&app)
        .arg("--package-cache")
        .arg(root.join("packages"))
        .arg("--cache-dir")
        .arg(root.join("cache"))
        .args(["--no-download", "--no-test-data", "--verbose"])
        .args(extra)
        .output()
        .unwrap();
    format!(
        "{}{}",
        String::from_utf8_lossy(&out.stdout),
        String::from_utf8_lossy(&out.stderr)
    )
}

#[test]
fn a_named_build_is_the_service_tier_of_a_run_with_every_package_on_disk() {
    let root = tempfile::tempdir().unwrap();
    let out = run(root.path(), &["--bc-version", NAMED]);
    assert!(
        out.contains(&format!(
            "the .NET runtime of BC build {NAMED}'s service tier is not known"
        )),
        "{out}"
    );
}

#[test]
fn a_named_build_is_not_replaced_by_another_extracted_build() {
    let root = tempfile::tempdir().unwrap();
    let svc = root.path().join(
        "home/.bcartifacts.cache/sandbox/29.2.9.9/platform/ServiceTier/PFiles64/Microsoft Dynamics NAV/290/Service",
    );
    write(
        &svc,
        "Microsoft.Dynamics.Nav.Server.runtimeconfig.json",
        r#"{"runtimeOptions":{"frameworks":[{"name":"Microsoft.NETCore.App","version":"8.0.0"}]}}"#,
    );
    let out = run(root.path(), &["--bc-version", NAMED]);
    assert!(
        out.contains(&format!(
            "the .NET runtime of BC build {NAMED}'s service tier is not known"
        )),
        "{out}"
    );
}
