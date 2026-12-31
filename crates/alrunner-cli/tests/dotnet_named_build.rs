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
        r#"{"id":"5d0c1f3a-7b2e-4c1d-9a8e-2f6b3c4d5e61","name":"Probe","publisher":"Repro","version":"1.0.0.0","platform":"29.0.0.0","runtime":"17.0","target":"OnPrem"}"#,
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

/// The one warning of a named build whose runtime configuration cannot be read (al-runner issue 12727): it names the
/// build and the known build whose .NET version the run takes, and no DotNet call is refused for it.
fn assert_falls_back(out: &str, named: &str, from: &str, net: u32) {
    let want =
        format!("warning: the .NET version of BC build {named} is not known, using .NET {net} of BC build {from}");
    assert_eq!(out.matches(&want).count(), 1, "{want}\n{out}");
    assert!(!out.contains("every DotNet call of this run will be refused"), "{out}");
}

/// Writes a runtime configuration naming `netcore` into `dir`.
fn runtime_config(dir: &Path, netcore: &str) {
    write(
        dir,
        "Microsoft.Dynamics.Nav.Server.runtimeconfig.json",
        &format!(r#"{{"runtimeOptions":{{"frameworks":[{{"name":"Microsoft.NETCore.App","version":"{netcore}"}}]}}}}"#),
    );
}

fn extracted(root: &Path, build: &str, netcore: &str) {
    let svc = root.join(format!(
        "home/.bcartifacts.cache/sandbox/{build}/platform/ServiceTier/PFiles64/Microsoft Dynamics NAV/290/Service"
    ));
    runtime_config(&svc, netcore);
}

/// No build of the named 29.1 is known: the newest known build of the major below it, a measured one.
#[test]
fn a_named_build_without_its_runtime_configuration_takes_the_nearest_measured_build() {
    let root = tempfile::tempdir().unwrap();
    let out = run(root.path(), &["--bc-version", NAMED]);
    assert_falls_back(&out, NAMED, "29.0.54011.58356", 10);
    assert!(out.contains("downloading is off"), "{out}");
}

/// The repro of issue 12727: a withdrawn 28.0 build, older than every measured build of its major.
#[test]
fn the_reported_build_takes_the_oldest_measured_build_of_its_major() {
    let root = tempfile::tempdir().unwrap();
    let out = run(root.path(), &["--bc-version", "28.0.46665.47126"]);
    assert_falls_back(&out, "28.0.46665.47126", "28.0.46665.55698", 8);
}

/// A build of the same line (third number), extracted or cached, is nearer than any build of another line.
#[test]
fn a_known_build_of_the_same_line_is_taken_first() {
    for cached in [false, true] {
        let root = tempfile::tempdir().unwrap();
        if cached {
            runtime_config(&root.path().join("cache/artifacts/29.1.57326.1/service"), "8.0.0");
        } else {
            extracted(root.path(), "29.1.57326.1", "8.0.0");
        }
        extracted(root.path(), "29.1.100.1", "10.0.0");
        let out = run(root.path(), &["--bc-version", NAMED]);
        assert_falls_back(&out, NAMED, "29.1.57326.1", 8);
    }
}

/// `--dotnet-assembly-dir` is searched for assemblies only: a runtime configuration in it decides nothing.
#[test]
fn a_dotnet_assembly_dir_does_not_name_the_dotnet_version() {
    let root = tempfile::tempdir().unwrap();
    let dir = root.path().join("dlls");
    runtime_config(&dir, "8.0.0");
    let out = run(
        root.path(),
        &["--bc-version", NAMED, "--dotnet-assembly-dir", dir.to_str().unwrap()],
    );
    assert_falls_back(&out, NAMED, "29.0.54011.58356", 10);
}
