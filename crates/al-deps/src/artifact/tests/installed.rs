//! Installed apps (ADR-076) against the feed in miniature: the name rule of section 4, with a cold and with a warm cache.

// Test code: the source scans cannot see that its declaration stands inside `artifact.rs`'s test module.
#![cfg(test)]

use super::*;

const BUILD: &str = "27.5.46862.56249";
const TOOL: &str = "11111111-1111-4111-8111-111111111111";
const OTHER: &str = "22222222-2222-4222-8222-222222222222";
const TOOL_ENTRY: &str = "Applications/Tools/Source/Test Tool.Source.zip";
const OTHER_ENTRY: &str = "Applications/More/Source/Test Tool.Source.zip";

/// An installed app the user names: no id.
fn named(name: &str) -> DepDecl {
    DepDecl {
        min: Version::default(),
        ..dep("", name)
    }
}

/// A project that declares nothing.
fn bare_project() -> AppJson {
    AppJson {
        platform: None,
        dependencies: Vec::new(),
        ..project()
    }
}

fn app(id: &str, name: &str) -> Vec<u8> {
    source_zip(&app_json(id, name, &[]), &[("T.Codeunit.al", "codeunit 1 T { }")])
}

/// An archive with `entries`, and `System.app` when it is the platform's.
fn archive(path: &Path, entries: &[(&str, Vec<u8>)]) {
    let mut b = Builder::new().add(SYSTEM_APP_ENTRY, &system_app(), false);
    for (name, bytes) in entries {
        b = b.add(name, bytes, false);
    }
    std::fs::write(path, b.finish()).unwrap();
}

/// A feed whose platform artifact holds `entries`.
fn feed(dir: &Path, entries: &[(&str, Vec<u8>)]) -> FixtureCdn {
    let cdn = FixtureCdn::new(dir, &[BUILD]);
    archive(&cdn.platform[BUILD], entries);
    cdn
}

struct Run {
    dir: tempfile::TempDir,
    cdn: FixtureCdn,
    country: &'static str,
}

impl Run {
    fn new(entries: &[(&str, Vec<u8>)]) -> Run {
        let dir = tempfile::tempdir().unwrap();
        let cdn = feed(dir.path(), entries);
        std::fs::create_dir_all(dir.path().join(".alpackages")).unwrap();
        Run { dir, cdn, country: "" }
    }

    fn fetch(&self, download: bool) -> Fetch {
        with_country(
            fetch(&self.dir.path().join("cache"), download, Some("27.5")),
            self.country,
        )
    }

    fn install_with(&self, f: &Fetch, installed: &[DepDecl]) -> Result<Provisioned, String> {
        let alpkg = self.dir.path().join(".alpackages");
        // `Skip` is what every caller passes; an installed app that is missing stops the run all the same.
        run_installing(&alpkg, f, &self.cdn, MissingPolicy::Skip, &bare_project(), installed)
    }

    fn install(&self, installed: &[DepDecl]) -> Result<Provisioned, String> {
        self.install_with(&self.fetch(true), installed)
    }

    /// The packages the dependency pool can see in the cache.
    fn cached_apps(&self) -> Vec<String> {
        let store = Store::new(&self.dir.path().join("cache"));
        let build = BuildId::parse(BUILD).unwrap();
        let (kept, _) = store.build(&build).verify();
        kept.into_iter().map(|r| r.entry).collect()
    }
}

fn outside(p: &Provisioned) -> Vec<(&str, Option<&str>, bool)> {
    p.loaded
        .outside
        .iter()
        .map(|o| (o.name.as_str(), o.pulled_in_by.as_deref(), o.from_artifact))
        .collect()
}

#[test]
fn a_name_is_matched_without_case_and_the_app_is_marked_as_one_of_the_artifact() {
    let lib = source_zip(
        &app_json(OTHER, "Test Tool", &[(ANY, "Any")]),
        &[("T.al", "codeunit 1 T { }")],
    );
    let run = Run::new(&[
        (TOOL_ENTRY, lib),
        (
            "Applications/TestFramework/TestLibraries/Any/Any.Source.zip",
            app(ANY, "Any"),
        ),
    ]);
    // Cold, then warm.
    for _ in 0..2 {
        let p = run.install(&[named("TEST tool")]).unwrap();
        assert_eq!(
            outside(&p),
            [("Any", Some("Test Tool"), true), ("Test Tool", None, true)]
        );
        assert!(names(&p).contains(&"System"), "{}", names(&p).join(", "));
    }
    // A warm cache needs no feed.
    std::fs::remove_file(&run.cdn.platform[BUILD]).unwrap();
    let p = run.install_with(&run.fetch(false), &[named("Test Tool")]).unwrap();
    assert_eq!(p.loaded.outside.len(), 2);
}

#[test]
fn two_apps_of_one_name_stop_the_run_and_nothing_is_stored() {
    let run = Run::new(&[
        (TOOL_ENTRY, app(TOOL, "Test Tool")),
        (OTHER_ENTRY, app(OTHER, "Test Tool")),
    ]);
    let e = run.install(&[named("Test Tool")]).unwrap_err();
    assert!(e.contains(TOOL) && e.contains(OTHER), "{e}");
    assert_eq!(run.cached_apps(), [""; 0]);
}

#[test]
fn a_cache_that_holds_one_of_two_apps_of_one_name_does_not_decide() {
    let run = Run::new(&[
        (TOOL_ENTRY, app(TOOL, "Test Tool")),
        (OTHER_ENTRY, app(OTHER, "Test Tool")),
    ]);
    // Another run took the first app by its id.
    let p = run.install(&[dep(TOOL, "Test Tool")]).unwrap();
    assert_eq!(outside(&p), [("Test Tool", None, true)]);
    for download in [true, false] {
        let e = run
            .install_with(&run.fetch(download), &[named("Test Tool")])
            .unwrap_err();
        assert!(e.contains(TOOL) && e.contains(OTHER), "{e}");
    }
}

#[test]
fn two_apps_of_one_name_split_between_the_country_and_the_platform_stop_the_run() {
    let mut run = Run::new(&[(TOOL_ENTRY, app(TOOL, "Test Tool"))]);
    run.country = "de";
    let country = run.dir.path().join("country-de.zip");
    let entry = format!("{}/Test Tool.Source.zip", applications_folder("de"));
    archive(&country, &[(&entry, app(OTHER, "Test Tool"))]);
    run.cdn.countries.insert("de".into(), country.clone());
    let e = run.install(&[named("Test Tool")]).unwrap_err();
    assert!(e.contains(TOOL) && e.contains(OTHER), "{e}");
    assert_eq!(run.cached_apps(), [""; 0]);
    // The same app in both is one app: the country's.
    archive(&country, &[(&entry, app(TOOL, "Test Tool"))]);
    std::fs::remove_dir_all(run.dir.path().join("cache")).unwrap();
    let p = run.install(&[named("Test Tool")]).unwrap();
    assert_eq!(outside(&p), [("Test Tool", None, true)]);
    let path = p.loaded.outside[0].path.display().to_string();
    assert!(path.contains("de"), "{path}");
}

#[test]
fn an_entry_whose_manifest_has_another_name_is_not_the_app_with_any_cache() {
    let run = Run::new(&[(TOOL_ENTRY, app(TOOL, "Real Name"))]);
    let not_found = |name: &str| {
        let e = run.install(&[named(name)]).unwrap_err();
        assert!(e.contains(&format!("`{name}`")) && e.contains("was not found"), "{e}");
    };
    not_found("Test Tool");
    // The file name is the only hint of the feed, so the manifest name alone does not find it.
    not_found("Real Name");
    // Another run stored the package by its id: the answers stay.
    run.install(&[dep(TOOL, "Test Tool")]).unwrap();
    not_found("Test Tool");
    not_found("Real Name");
}

#[test]
fn an_installed_app_that_misses_a_dependency_stops_the_run() {
    let lib = source_zip(&app_json(TOOL, "Test Tool", &[(OTHER, "Gone")]), &[]);
    let run = Run::new(&[(TOOL_ENTRY, lib)]);
    let e = run.install(&[named("Test Tool")]).unwrap_err();
    assert!(e.contains("`Gone`") && e.contains("installed app"), "{e}");
}

#[test]
fn without_downloads_an_installed_app_that_is_not_cached_stops_the_run_and_says_why() {
    let run = Run::new(&[
        (TOOL_ENTRY, app(TOOL, "Test Tool")),
        (OTHER_ENTRY, app(OTHER, "Test Tool")),
    ]);
    let offline = run.fetch(false);
    // No build is cached at all.
    let e = run.install_with(&offline, &[named("Test Tool")]).unwrap_err();
    assert!(e.contains("`Test Tool`") && e.contains("--no-download"), "{e}");
    // The build is cached, but not every package that could be the app.
    run.install(&[dep(TOOL, "Test Tool")]).unwrap();
    let e = run.install_with(&offline, &[named("Test Tool")]).unwrap_err();
    assert!(e.contains("Test Tool") && e.contains("--no-download"), "{e}");
}

#[test]
fn a_search_folder_with_another_app_of_the_name_counts() {
    let run = Run::new(&[(TOOL_ENTRY, app(TOOL, "Test Tool"))]);
    let folder = run.dir.path().join(".alpackages");
    std::fs::write(folder.join("Mine.Source.zip"), app(OTHER, "Test Tool")).unwrap();
    // The build is asked although the folder has the name: two apps, whatever else the run needs.
    let e = run.install(&[named("Test Tool")]).unwrap_err();
    assert!(e.contains(TOOL) && e.contains(OTHER), "{e}");
}

#[test]
fn a_search_folder_with_the_app_of_the_build_is_listed_beside_the_artifact() {
    // The build has the app twice, as its source archive and as its package: one place.
    let run = Run::new(&[
        (TOOL_ENTRY, app(TOOL, "Test Tool")),
        ("Applications/Tools/Microsoft_Test Tool.app", app(TOOL, "Test Tool")),
    ]);
    let folder = run.dir.path().join(".alpackages");
    std::fs::write(folder.join("Mine.Source.zip"), app(TOOL, "Test Tool")).unwrap();
    let p = run.install(&[named("Test Tool")]).unwrap();
    let places = &p.loaded.outside[0].also_at;
    let listed = places.join("; ");
    assert_eq!(places.len(), 2, "{listed}");
    assert!(places[0].ends_with("Mine.Source.zip"), "{listed}");
    assert!(places[1].contains(TOOL_ENTRY), "{listed}");
}

#[test]
fn local_artifacts_follow_the_same_name_rule() {
    let run = Run::new(&[]);
    let sandbox = run.dir.path().join("sandbox");
    let platform = sandbox.join(BUILD).join("platform");
    let put = |entry: &str, bytes: Vec<u8>| {
        let p = platform.join(entry);
        std::fs::create_dir_all(p.parent().unwrap()).unwrap();
        std::fs::write(p, bytes).unwrap();
    };
    put(TOOL_ENTRY, app(TOOL, "Test Tool"));
    let mut f = run.fetch(false);
    f.local_artifacts = Some(sandbox.clone());
    let p = run.install_with(&f, &[named("test tool")]).unwrap();
    assert_eq!(outside(&p), [("Test Tool", None, true)]);
    put(OTHER_ENTRY, app(OTHER, "Test Tool"));
    let e = run.install_with(&f, &[named("test tool")]).unwrap_err();
    assert!(e.contains(TOOL) && e.contains(OTHER), "{e}");
}

/// What the closure misses is recorded as before; only the installed apps stop the run.
#[test]
fn a_dependency_the_project_misses_does_not_stop_a_run_that_installs_an_app() {
    let run = Run::new(&[(TOOL_ENTRY, app(TOOL, "Test Tool"))]);
    let mut project = bare_project();
    project.dependencies.push(dep(OTHER, "Gone"));
    let alpkg = run.dir.path().join(".alpackages");
    let installed = [named("Test Tool")];
    let go = |missing| run_installing(&alpkg, &run.fetch(true), &run.cdn, missing, &project, &installed);
    let p = go(MissingPolicy::Skip).unwrap();
    assert_eq!((p.loaded.skipped.len(), p.loaded.closure_skipped), (1, 1));
    assert_eq!(outside(&p), [("Test Tool", None, true)]);
    assert!(go(MissingPolicy::Error).unwrap_err().contains("`Gone`"));
}
