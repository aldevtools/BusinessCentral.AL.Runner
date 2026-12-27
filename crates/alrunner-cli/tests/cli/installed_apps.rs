//! `--installed-app NAME` end to end (ADR-076, step 1) on a fake artifact. Nothing here is Microsoft's code.

use super::*;

const BUILD: &str = "28.5.54151.58194";
const NAME: &str = "Fake Installed";

/// The package "Fake Installed" at `version`, with codeunit 50300.
fn package(version: &str) -> Vec<u8> {
    let app_json = format!(
        r#"{{"id":"22222222-0000-0000-0000-000000000031","name":"{NAME}","publisher":"Microsoft","version":"{version}","dependencies":[]}}"#
    );
    super::dependencies::zip(&[
        ("app.json", &app_json),
        (
            "src/Lib.Codeunit.al",
            "codeunit 50300 \"Fake Installed Lib\" { trigger OnRun() begin end; }",
        ),
    ])
}

/// Where the machine holds "Fake Installed": the version in the artifact of `BUILD`, and the folders of the test's
/// root (`dep`, `cache`, `app/.alpackages`) with the version in each.
struct Machine {
    artifact: Option<&'static str>,
    folders: &'static [(&'static str, &'static str)],
}

const IN_THE_ARTIFACT: Machine = Machine {
    artifact: Some(BUILD),
    folders: &[],
};

/// The output of a run of a test app that depends on nothing and runs codeunit 50300 by its id, with `extra`.
/// `--dep` and `--package-cache` folders of `machine` are passed to the run.
fn run_on(machine: &Machine, extra: &[&str]) -> Output {
    run_in(tempfile::tempdir().unwrap().path(), machine, extra)
}

/// [`run_on`] in the folder `d`, which keeps what a run stores for the next one.
fn run_in(root: &Path, machine: &Machine, extra: &[&str]) -> Output {
    let apps = root.join(format!(
        "home/.bcartifacts.cache/sandbox/{BUILD}/platform/Applications/Fake/Test"
    ));
    std::fs::create_dir_all(&apps).unwrap();
    if let Some(version) = machine.artifact {
        std::fs::write(apps.join("Fake Installed.Source.zip"), package(version)).unwrap();
    }
    let app = one_file_app(
        root,
        "app",
        "22222222-0000-0000-0000-000000000032",
        "By Id",
        "T.Codeunit.al",
        "codeunit 50321 \"By Id Tests\" { Subtype = Test; [Test] procedure RunsById() begin Codeunit.Run(50300); end; }",
    );
    let home = root.join("home");
    let cache = root.join("cache");
    let mut args: Vec<String> = [
        "test",
        app.to_str().unwrap(),
        "--bc-version",
        BUILD,
        "--no-download",
        "--no-test-data",
        "--cache-dir",
        cache.to_str().unwrap(),
    ]
    .map(String::from)
    .to_vec();
    for (folder, version) in machine.folders {
        let dir = root.join(folder);
        std::fs::create_dir_all(&dir).unwrap();
        std::fs::write(dir.join("Fake Installed.app"), package(version)).unwrap();
        let option = match *folder {
            "dep" => Some("--dep"),
            "packages" => Some("--package-cache"),
            _ => None,
        };
        if let Some(option) = option {
            args.extend([option.to_string(), dir.display().to_string()]);
        }
    }
    args.extend(extra.iter().map(|a| a.to_string()));
    let args: Vec<&str> = args.iter().map(String::as_str).collect();
    alrunner_with(
        &args,
        &[
            ("HOME", home.to_str().unwrap()),
            ("USERPROFILE", home.to_str().unwrap()),
        ],
    )
}

fn run_with(extra: &[&str]) -> Output {
    run_on(&IN_THE_ARTIFACT, extra)
}

/// The run on `machine` stops with exit code 2, and the message names the app and holds every part of `says`.
fn assert_not_admitted(machine: &Machine, says: &[&str]) {
    let o = run_on(machine, &["--installed-app", NAME]);
    let out = text(&o).replace('\\', "/");
    assert_eq!(code(&o), 2, "{out}");
    assert!(!out.contains("1 passed"), "{out}");
    let supported = "only Microsoft's apps from the artifact of the run's build are supported so far";
    for part in [NAME, supported].iter().chain(says) {
        assert!(out.contains(part), "no `{part}` in: {out}");
    }
    assert!(!out.contains("ADR-"), "{out}");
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
fn an_app_found_only_in_a_search_folder_is_not_admitted() {
    for folders in [&[("dep", BUILD)], &[("packages", BUILD)], &[("app/.alpackages", BUILD)]] {
        let machine = Machine {
            artifact: None,
            folders,
        };
        assert_not_admitted(
            &machine,
            &[
                folders[0].0,
                "not read from the artifact of the run's build",
                "To run, remove the package from its folder",
            ],
        );
    }
}

#[test]
fn an_app_of_another_minor_than_the_build_is_not_admitted() {
    let machine = Machine {
        artifact: Some("28.4.1.0"),
        folders: &[],
    };
    assert_not_admitted(
        &machine,
        &[
            "Fake Installed.Source.zip",
            "28.4.1.0 is not of the build's version 28.5",
        ],
    );
}

#[test]
fn a_name_in_the_artifact_and_in_a_search_folder_stops_and_names_both_places() {
    for folders in [&[("dep", BUILD)], &[("app/.alpackages", "28.4.1.0")]] {
        let machine = Machine {
            artifact: Some(BUILD),
            folders,
        };
        assert_not_admitted(
            &machine,
            &[
                folders[0].0,
                "Fake Installed.Source.zip",
                "the run does not choose between them",
                "To run, remove the package from the search folder",
            ],
        );
    }
}

#[test]
fn an_installed_app_that_the_artifact_does_not_have_stops_the_run() {
    let o = run_with(&["--installed-app", "Fake Gone", "--allow-missing-dependencies"]);
    assert_eq!(code(&o), 2, "{}", text(&o));
    assert!(text(&o).contains("`Fake Gone`"), "{}", text(&o));
}

#[test]
fn the_run_names_each_installed_app_and_each_name_that_added_nothing() {
    let o = run_with(&[
        "--installed-app",
        NAME,
        "--installed-app",
        "fake installed",
        "--verbose",
    ]);
    let out = text(&o);
    assert_eq!(code(&o), 0, "{out}");
    let line = out.lines().find(|l| l.starts_with("installed app: "));
    let line = line.unwrap_or_else(|| panic!("no installed app line: {out}"));
    assert!(line.contains(&format!("{NAME} {BUILD} from ")), "{line}");
    assert!(line.ends_with("Fake Installed.Source.zip"), "{line}");
    assert!(out.contains("--installed-app fake installed: named twice"), "{out}");
}

/// The option changes what a test sees, so `--affected` does not keep results across it (ADR-076 section 6).
#[test]
fn the_option_makes_an_affected_run_a_full_run() {
    let d = tempfile::tempdir().unwrap();
    let selection = |extra: &[&str]| {
        let mut args = vec!["--affected", "--output-json"];
        args.extend_from_slice(extra);
        let o = run_in(d.path(), &IN_THE_ARTIFACT, &args);
        let doc: serde_json::Value = serde_json::from_slice(&o.stdout).unwrap_or_else(|_| panic!("{}", text(&o)));
        doc["selection"].clone()
    };
    let with = ["--installed-app", NAME];
    assert_eq!(selection(&with)["ran"], 1);
    let again = selection(&with);
    assert_eq!(again["ran"], 0, "{again}");
    let without = selection(&[]);
    assert_eq!(without["forcedFull"], true, "{without}");
    assert_eq!(without["ran"], 1, "{without}");
}

#[test]
fn the_json_report_lists_the_installed_apps() {
    let o = run_with(&["--installed-app", NAME, "--output-json"]);
    assert_eq!(code(&o), 0, "{}", text(&o));
    let doc: serde_json::Value = serde_json::from_slice(&o.stdout).unwrap();
    let apps = doc["installedApps"].as_array().unwrap_or_else(|| panic!("{doc}"));
    assert_eq!(apps.len(), 1, "{doc}");
    assert_eq!(apps[0]["id"], "22222222-0000-0000-0000-000000000031");
    assert_eq!(apps[0]["name"], NAME);
    assert_eq!(apps[0]["publisher"], "Microsoft");
    assert_eq!(apps[0]["version"], BUILD);
    let origin = apps[0]["origin"].as_str().unwrap();
    assert!(origin.ends_with("Fake Installed.Source.zip"), "{doc}");
    assert!(apps[0].get("pulledInBy").is_none(), "{doc}");
}

#[test]
fn an_id_or_a_path_stops_the_run() {
    for v in ["22222222-0000-0000-0000-000000000031", "libs/Fake Installed.app"] {
        let o = run_with(&["--installed-app", v]);
        assert_eq!(code(&o), 2, "{}", text(&o));
        assert!(text(&o).contains(v), "{}", text(&o));
    }
}
