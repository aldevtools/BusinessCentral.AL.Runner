//! `corpus_app` as a list of main apps (`oracle/oracle.toml`): each runs as its own app, `main_apps.rs`.

use al_test_cli::main_apps::MainApps;
use std::path::Path;
use std::process::Command;

#[path = "../../../al-sema/tests/support/main_apps.rs"]
mod sema_reader;

/// A fixture root with two main apps (`corpus_app` is a list): each depends on the shared app `al-language-support`,
/// which holds no test, and not on the other. `second` is the AL of the second main app. The oracle lists `cases`.
fn root_with_two_main_apps(first: &str, second: &str, cases: &[(u32, &str)]) -> tempfile::TempDir {
    root_with_second_manifest(first, second, cases, |json| json)
}

/// [`root_with_two_main_apps`], with the second app's app.json passed through `edit`.
fn root_with_second_manifest(
    first: &str,
    second: &str,
    cases: &[(u32, &str)],
    edit: impl Fn(String) -> String,
) -> tempfile::TempDir {
    let support = "0a1b2c3d-0000-4000-8000-00000000005a";
    let app_json = |id: &str, name: &str, deps: &str, from: u32, to: u32| {
        format!(
            r#"{{"id":"{id}","name":"{name}","publisher":"Test","version":"1.0.0.0","platform":"27.0.0.0",
                "dependencies":[{deps}],"idRanges":[{{"from":{from},"to":{to}}}],"runtime":"16.0","target":"Cloud"}}"#
        )
    };
    let on_support = format!(r#"{{"id":"{support}","name":"Harness Support","publisher":"Test","version":"1.0.0.0"}}"#);
    let root = tempfile::tempdir().unwrap();
    let put = |file: &str, text: &str| {
        let path = root.path().join("fixture/tests").join(file);
        std::fs::create_dir_all(path.parent().unwrap()).unwrap();
        std::fs::write(path, text).unwrap();
    };
    put(
        "al-language-support/app.json",
        &app_json(support, "Harness Support", "", 61900, 61909),
    );
    put(
        "al-language-support/Shared.al",
        "codeunit 61900 \"Harness Shared\" { procedure Value(): Integer begin exit(7); end; }",
    );
    // The corpus always publishes the internals fixture next to a main app: an empty one.
    let fixture = "0a1b2c3d-0000-4000-8000-000000000002";
    put(
        "al-language-internals-fixture/app.json",
        &app_json(fixture, "Harness Internals Fixture", "", 61910, 61919),
    );
    let main = "0a1b2c3d-0000-4000-8000-000000000001";
    put(
        "app/app.json",
        &app_json(main, "Harness Fixture", &on_support, 60900, 60949),
    );
    put("app/area/Fixture.al", first);
    let other = "0a1b2c3d-0000-4000-8000-000000000003";
    put(
        "app-two/app.json",
        &edit(app_json(other, "Harness Second", &on_support, 60950, 60999)),
    );
    put("app-two/area/Second.al", second);
    // The corpus pin is the head of the "corpus" repository. Signing is off: the machine's own git may ask for a key.
    let git = |args: &[&str]| {
        let out = Command::new("git")
            .arg("-C")
            .arg(root.path().join("fixture"))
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
    };
    git(&["init", "-q"]);
    git(&["add", "."]);
    git(&["commit", "-q", "-m", "fixture"]);
    let commit = git(&["rev-parse", "HEAD"]);
    std::fs::create_dir_all(root.path().join("oracle/27")).unwrap();
    std::fs::write(
        root.path().join("oracle/oracle.toml"),
        format!(
            "corpus_repo = \"fixture\"\ncorpus_app = [\"fixture/tests/app\", \"fixture/tests/app-two\"]\n\
             corpus_commit = \"{commit}\"\n\n[[version]]\nmajor = 27\nbc_version = \"27.5\"\njunit = \"27/junit.xml\"\n\
             baseline = \"not-passing.txt\"\n"
        ),
    )
    .unwrap();
    let suites: String = cases
        .iter()
        .map(|(cu, name)| {
            format!("<testsuite name='Codeunit {cu}'><testcase classname='Codeunit {cu}' name='{name}'/></testsuite>")
        })
        .collect();
    std::fs::write(
        root.path().join("oracle/27/junit.xml"),
        format!("<testsuites>{suites}</testsuites>"),
    )
    .unwrap();
    root
}

/// A test codeunit with one test `name` that asks `codeunit` for 7.
fn asks_for_seven(id: u32, object: &str, name: &str, codeunit: &str) -> String {
    format!(
        "codeunit {id} \"{object}\"\n{{\n    Subtype = Test;\n\n    [Test]\n    procedure {name}()\n    var\n        \
         Other: Codeunit \"{codeunit}\";\n    begin\n        if Other.Value() <> 7 then\n            \
         Error('wrong');\n    end;\n}}\n"
    )
}

fn run_two_main_apps(root: &Path, select: &[&str]) -> (serde_json::Value, String) {
    let report = root.join("r.json");
    let o = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
        .arg("--root")
        .arg(root)
        .args(["--no-deps", "--no-ratchet", "--bc-version", "27", "--json"])
        .arg(&report)
        .args(select)
        .output()
        .unwrap();
    let err = String::from_utf8_lossy(&o.stderr).to_string() + &String::from_utf8_lossy(&o.stdout);
    let text = std::fs::read_to_string(&report).unwrap_or_else(|_| panic!("no report written:\n{err}"));
    (serde_json::from_str(&text).unwrap(), err)
}

/// The cases of both main apps run; each app reaches the shared app; neither sees the other's objects.
#[test]
fn two_main_apps_run_their_cases_apart() {
    let first = asks_for_seven(60900, "Harness First", "FirstUsesShared", "Harness Shared")
        + "codeunit 60901 \"Harness First Lib\" { procedure Value(): Integer begin exit(7); end; }\n"
        + &asks_for_seven(60902, "Harness First Peeks", "FirstSeesSecond", "Harness Second Lib");
    let second = asks_for_seven(60950, "Harness Second", "SecondUsesShared", "Harness Shared")
        + "codeunit 60951 \"Harness Second Lib\" { procedure Value(): Integer begin exit(7); end; }\n"
        + &asks_for_seven(60952, "Harness Second Peeks", "SecondSeesFirst", "Harness First Lib");
    let root = root_with_two_main_apps(
        &first,
        &second,
        &[
            (60900, "FirstUsesShared"),
            (60902, "FirstSeesSecond"),
            (60950, "SecondUsesShared"),
            (60952, "SecondSeesFirst"),
        ],
    );
    let (report, err) = run_two_main_apps(root.path(), &[]);
    let overall = &report["overall"];
    assert_eq!(overall["total"], 4, "{overall}\n{err}");
    assert_eq!(overall["pass"], 2, "{overall}\n{err}");
    for (select, what) in [
        (["--codeunit", "60900"], "the first app's codeunit"),
        (["--codeunit", "60950"], "the second app's codeunit"),
        (["--file", "Fixture.al"], "the first app's file"),
        (["--file", "Second.al"], "the second app's file"),
    ] {
        let (report, err) = run_two_main_apps(root.path(), &select);
        assert_eq!(report["overall"]["pass"], 1, "{what}: {}\n{err}", report["overall"]);
    }
}

/// A case key holds no app, so one codeunit name in two main apps is refused.
#[test]
fn a_codeunit_name_in_two_main_apps_is_an_error() {
    let shared = |id: u32| asks_for_seven(id, "Harness Twice", "Passes", "Harness Shared");
    let root = root_with_two_main_apps(&shared(60900), &shared(60950), &[(60900, "Passes")]);
    let o = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
        .arg("--root")
        .arg(root.path())
        .args(["--no-deps", "--no-ratchet", "--bc-version", "27"])
        .output()
        .unwrap();
    let err = String::from_utf8_lossy(&o.stderr);
    assert!(
        !o.status.success() && err.contains("codeunit \"Harness Twice\" is in two main corpus apps"),
        "{err}"
    );
}

/// One run compiles all main apps for one `runtime`, `platform` and `application`, so they must say the same.
#[test]
fn main_apps_that_differ_in_their_app_versions_are_an_error() {
    let test = |id: u32, object: &str| asks_for_seven(id, object, "Passes", "Harness Shared");
    for (from, to) in [
        (r#""runtime":"16.0""#, r#""runtime":"15.0""#),
        (r#""platform":"27.0.0.0""#, r#""platform":"26.0.0.0""#),
        (r#""platform""#, r#""application":"27.0.0.0","platform""#),
    ] {
        let root = root_with_second_manifest(
            &test(60900, "Harness First"),
            &test(60950, "Harness Second"),
            &[(60900, "Passes"), (60950, "Passes")],
            |json| {
                assert!(json.contains(from));
                json.replace(from, to)
            },
        );
        let o = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
            .arg("--root")
            .arg(root.path())
            .args(["--no-deps", "--no-ratchet", "--bc-version", "27"])
            .output()
            .unwrap();
        let err = String::from_utf8_lossy(&o.stderr);
        assert!(!o.status.success() && err.contains("differ in app.json"), "{to}: {err}");
    }
}

/// What a compile of the main apps reads, and the reader of the crates below this one, against the owner of the list.
#[test]
fn every_reader_of_the_main_apps_sees_the_same_list() {
    let test = |id: u32, object: &str| asks_for_seven(id, object, "Passes", "Harness Shared");
    let fixture = root_with_two_main_apps(&test(60900, "Harness First"), &test(60950, "Harness Second"), &[]);
    let repo = Path::new(env!("CARGO_MANIFEST_DIR")).join("../..");
    for root in [fixture.path(), repo.as_path()] {
        let main = MainApps::pinned(root).unwrap();
        assert_eq!(sema_reader::main_app_folders(root), main.dirs());
        assert!(main.compile_dirs().unwrap().ends_with(main.dirs()));
    }
}
