//! Reading the APPs given on the command line: a folder, a source archive or an `.app`.
//!
//! Reads the APPs given on the command line (folder, `*.Source.zip`, `.app`) and builds the project
//! the dependency resolution works for. Entry points: `load`, `combined_project`.

use al_deps::load::{AppJson, read_package_at_with};
use al_deps::select::{APPLICATION_APP_ID, DepDecl, SYSTEM_APP_ID};
use al_sema::workspace::AppSource;
use al_testrun::runtime::Manifest;
use al_version::AppVersions;
use std::collections::BTreeSet;
use std::path::{Path, PathBuf};

/// One app whose tests run.
#[derive(Debug, Clone)]
pub struct AppInput {
    pub path: PathBuf,
    pub source: AppSource,
    pub json: AppJson,
    pub manifest: Manifest,
    pub versions: AppVersions,
    /// `preprocessorSymbols` of the app's app.json (an app folder only).
    pub symbols: Vec<String>,
    /// The files and folders outside an app folder that its load read or looked for (resource folders and the logo,
    /// `al_testrun::runtime::load_manifest_reading`; a layout file outside the folder is never read): a warm server reads
    /// the app again when one changes (`kept_apps.rs`).
    pub outside_reads: Vec<PathBuf>,
    /// [`AppInput::test_codeunits`], found once per read.
    test_codeunits: std::sync::OnceLock<Vec<(u32, Vec<String>)>>,
    /// [`AppInput::manifest_digest`], made once per read.
    manifest_digest: std::sync::OnceLock<[u8; 32]>,
}

impl AppInput {
    /// The test codeunits of the app's sources and their test methods (`al_testrun::discover::test_codeunits`), found once
    /// per read of the app: a warm server keeps them with the app (`kept_apps.rs`; al-runner issue 8205).
    pub fn test_codeunits(&self) -> &[(u32, Vec<String>)] {
        self.test_codeunits.get_or_init(|| {
            (self.source.files.iter())
                .flat_map(|(_, text)| al_testrun::discover::test_codeunits(text))
                .collect()
        })
    }

    /// The digest of the app's manifest as the key of serve's kept compile holds it
    /// (`al_testrun::workspace_cache::manifest_digest`), made once per read of the app: that key is made on every request
    /// (`workspace_layer::warm_key`), and the digest formats and hashes every translation unit of the app. A warm server
    /// keeps it with the app (`kept_apps.rs`), as it keeps the manifest it was made from.
    pub fn manifest_digest(&self) -> [u8; 32] {
        *self.manifest_digest.get_or_init(|| {
            #[cfg(test)]
            MANIFEST_DIGESTS.with(|n| n.set(n.get() + 1));
            al_testrun::workspace_cache::manifest_digest(&self.manifest)
        })
    }
}

#[cfg(test)]
thread_local! {
    /// How many manifest digests [`AppInput::manifest_digest`] made on this thread (tests).
    pub(crate) static MANIFEST_DIGESTS: std::cell::Cell<usize> = const { std::cell::Cell::new(0) };
}

/// Reads `path`. `build` is an exact build that fills Microsoft's build variables in a source
/// archive that names none itself.
pub fn load(path: &Path, build: Option<&str>) -> Result<AppInput, String> {
    if !path.exists() {
        return Err(format!("{}: no such file or folder", path.display()));
    }
    if path.is_dir() && !path.join("app.json").is_file() {
        return Err(format!(
            "{}: an app folder needs an app.json (to run a folder of packages, name each package)",
            path.display()
        ));
    }
    let (m, files) = read_package_at_with(path, build)?;
    let mut manifest = Manifest {
        publisher: m.publisher.clone(),
        version: m.version.to_string(),
        // A package file's own resources, for NavApp.GetResource of the test app (session-system/TestNavAppGetResource.al:26-69);
        // a folder's are read with its app.json below.
        resources: if path.is_file() {
            al_deps::load::package_resources_at(path, build)?
        } else {
            Vec::new()
        },
        include_source: false,
        // Not read here: a RecordRef.Open that depends on the target refuses.
        target: String::new(),
        // A folder's app.json replaces this below.
        logo: if path.is_file() {
            al_deps::load::package_logo_at(path, build)
        } else {
            None
        },
        description: Some(m.description.clone()),
        layout_files: Vec::new(),
        id_ranges: Vec::new(),
        symbols: Vec::new(),
        translations: al_deps::load::ships_translations(path),
        package_data: al_deps::load::ships_package_data(path),
        package_data_files: al_deps::load::package_data_files(path).map_err(|e| e.to_string())?,
        web_services: al_deps::load::web_services_xml(path),
        // al-runner keeps its own rule for an app with floors and names no implied dependencies (al-runner issue 10028).
        implied_dependencies: Vec::new(),
        // A package's manifest value is not read; a folder's app.json replaces this below.
        propagate_dependencies: None,
        listed_dependencies: Some(m.listed_dependencies()),
        translation_files: Vec::new(),
        // A package's translation files are read on demand; a folder's are read with its app.json below.
        translation_source: (path.is_file() && al_deps::load::ships_translations(path)).then(|| {
            al_ir::TranslationSourceRef(std::sync::Arc::new(al_deps::lazy::PackageTranslations::new(
                path.to_path_buf(),
            )))
        }),
        runtime: None,
        app_json_keys: Vec::new(),
        // A workspace app; only the platform package's grants are applied (issue 7853).
        platform_internals_visible_to: Vec::new(),
    };
    let mut versions = AppVersions::parse(
        None,
        m.platform.map(|v| v.to_string()).as_deref(),
        m.application.map(|v| v.to_string()).as_deref(),
    )
    .map_err(|e| format!("{}: {e}", path.display()))?;
    let mut symbols = Vec::new();
    let mut outside_reads = Vec::new();
    if path.is_dir() {
        // The folder's own app.json: it can say more than the package manifest does.
        (manifest, outside_reads) = al_testrun::runtime::load_manifest_reading(path)?;
        versions = al_testrun::target::read_app_versions(path)?;
        let text = al_deps::load::read_text(&path.join("app.json"))?;
        let json: serde_json::Value = serde_json::from_str(&text).map_err(|e| format!("app.json: {e}"))?;
        symbols = json["preprocessorSymbols"]
            .as_array()
            .into_iter()
            .flatten()
            .filter_map(|s| s.as_str().map(String::from))
            .collect();
    }
    let source = AppSource {
        id: m.id.clone(),
        name: m.name.clone(),
        dependencies: m.dependencies.iter().map(|d| d.id.clone()).collect(),
        files,
    };
    let json = AppJson {
        id: m.id,
        name: m.name,
        publisher: m.publisher,
        version: m.version,
        platform: m.platform,
        application: m.application,
        dependencies: m.dependencies,
    };
    Ok(AppInput {
        path: path.to_path_buf(),
        source,
        json,
        manifest,
        versions,
        symbols,
        outside_reads,
        test_codeunits: Default::default(),
        manifest_digest: Default::default(),
    })
}

/// Refuses two APPs with one app id (an app and a copy of it kept in another folder): their objects share their keys, so
/// the run could not tell them apart. Both paths and the id are named.
pub fn distinct_ids(apps: &[AppInput]) -> Result<(), String> {
    for (i, a) in apps.iter().enumerate() {
        if let Some(b) = apps[..i].iter().find(|b| b.json.id.eq_ignore_ascii_case(&a.json.id)) {
            return Err(format!(
                "{} and {} have the same app id {}: an app can be given once (leave the copy out)",
                b.path.display(),
                a.path.display(),
                a.json.id
            ));
        }
    }
    Ok(())
}

/// The project the dependency resolution works for: all APPs together. Its dependencies are
/// those of the APPs, minus the APPs themselves (they are in the workspace).
pub fn combined_project(apps: &[AppInput]) -> AppJson {
    let own: BTreeSet<&str> = apps.iter().map(|a| a.json.id.as_str()).collect();
    let mut dependencies: Vec<DepDecl> = Vec::new();
    for a in apps {
        for d in &a.json.dependencies {
            if own.contains(d.id.as_str()) {
                continue;
            }
            match dependencies.iter_mut().find(|x| x.id == d.id) {
                Some(x) => x.min = x.min.max(d.min),
                None => dependencies.push(d.clone()),
            }
        }
    }
    let max = |f: fn(&AppJson) -> Option<al_deps::version::Version>| apps.iter().filter_map(|a| f(&a.json)).max();
    // `platform` and `application` in app.json are dependencies on the Microsoft apps `System` and
    // `Application` (which pulls in Base Application and the rest). The resolver treats them as
    // optional roots; declaring them lets the artifact feed supply them when nothing else does.
    for (id, name, floor) in [
        (SYSTEM_APP_ID, "System", max(|j| j.platform)),
        (APPLICATION_APP_ID, "Application", max(|j| j.application)),
    ] {
        if let Some(min) = floor.filter(|_| !dependencies.iter().any(|d| d.id == id)) {
            dependencies.push(DepDecl {
                id: id.to_string(),
                name: name.to_string(),
                publisher: "Microsoft".to_string(),
                min,
                optional: false,
            });
        }
    }
    AppJson {
        id: "alrunner-project".into(),
        name: "alrunner-project".into(),
        publisher: String::new(),
        version: Default::default(),
        platform: max(|j| j.platform),
        application: max(|j| j.application),
        dependencies,
    }
}

/// Whether `publisher` is Microsoft.
pub fn is_microsoft(publisher: &str) -> bool {
    publisher.eq_ignore_ascii_case("Microsoft")
}

/// The build the tests themselves come from: Microsoft's test archives and packages carry it in
/// the folder they lie in (`.../<build>/platform/...`) or as their version. Ahead of the feed's
/// newest build, the apps, `System.app` and the demo data should come from this one.
pub fn own_build(inputs: &[AppInput]) -> Option<al_deps::build::BuildId> {
    use al_deps::build::BuildId;
    inputs
        .iter()
        .filter(|i| is_microsoft(&i.manifest.publisher))
        .find_map(|i| {
            i.path
                .components()
                .rev()
                .filter_map(|c| c.as_os_str().to_str())
                .find_map(|c| BuildId::parse(c).ok())
                .or_else(|| BuildId::parse(&i.manifest.version).ok())
        })
}

/// What decided the Microsoft build of a run.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct BuildChoice {
    /// The build the feed and the test data should come from when it is cached, on disk or published.
    pub preferred: Option<al_deps::build::BuildId>,
    /// One line for the run header: the rule that applied.
    pub rule: String,
    /// The target's BC minor, when the packages say it.
    pub minor: Option<u32>,
    /// The packages named a build that was not used, and why.
    pub note: Option<String>,
    /// `preferred` is the build of the Microsoft packages the project carries.
    pub from_packages: bool,
}

/// The rule for the Microsoft build of a run (owner decision 2026-10-15): in this order,
/// 1. `--bc-version`;
/// 2. the build of the tests, when they are Microsoft's (`own_build`);
/// 3. the build of the Microsoft packages the project carries in its own package folders
///    (`.alpackages`, `--dep`, `--package-cache`; symbols only or with source): what its developer
///    compiled against, so the build the project really targets. Used when it is of the target's
///    major and not below the app.json floor (`application`, `platform`);
/// 4. the newest published build of the target's major at or above the floor.
///
/// The build wanted may be neither cached, on disk nor published; then the feed's usual rules pick one
/// and the run says so.
pub fn choose_build(
    bc_version: Option<&str>,
    own: Option<al_deps::build::BuildId>,
    packages: Option<(al_deps::build::BuildId, String)>,
    floor: Option<(u32, u32)>,
    target_major: u32,
) -> BuildChoice {
    // What app.json asks for, in words that read right with and without a floor.
    let (asks, above, above_floor) = match floor {
        Some((a, b)) => (
            format!("asks for {a}.{b}"),
            format!(" at or above the floor {a}.{b}"),
            format!(" at or above the app.json floor {a}.{b}"),
        ),
        None => (
            "sets no floor".to_string(),
            " (app.json sets no floor)".to_string(),
            String::new(),
        ),
    };
    if let Some(v) = bc_version {
        return BuildChoice {
            preferred: None,
            rule: format!("--bc-version {v}"),
            minor: None,
            note: None,
            from_packages: false,
        };
    }
    if let Some(b) = own {
        return BuildChoice {
            rule: format!("the build of the tests ({b})"),
            preferred: Some(b),
            minor: None,
            note: None,
            from_packages: false,
        };
    }
    if let Some((b, from)) = packages {
        let floor_ok = floor.is_none_or(|f| (b.major(), b.minor()) >= f);
        if b.major() == target_major && floor_ok {
            return BuildChoice {
                rule: format!("the build of the Microsoft packages the project carries ({from}); app.json {asks}"),
                minor: Some(b.minor()),
                preferred: Some(b),
                note: None,
                from_packages: true,
            };
        }
        return BuildChoice {
            preferred: None,
            rule: format!("newest published build of BC {target_major}{above}"),
            minor: None,
            note: Some(format!(
                "the Microsoft packages in the project's package folders are build {b} ({from}), which is not of BC {target_major}{above_floor}; not used to choose the build"
            )),
            from_packages: false,
        };
    }
    BuildChoice {
        preferred: None,
        rule: format!("newest published build of BC {target_major}{above}"),
        minor: None,
        note: None,
        from_packages: false,
    }
}

#[cfg(test)]
mod build_choice_tests {
    use super::*;
    use al_deps::build::BuildId;

    fn b(s: &str) -> BuildId {
        BuildId::parse(s).unwrap()
    }

    #[test]
    fn the_packages_the_project_carries_name_the_build() {
        let c = choose_build(
            None,
            None,
            Some((b("28.4.53241.53504"), "Base Application".into())),
            Some((28, 0)),
            28,
        );
        assert_eq!(c.preferred, Some(b("28.4.53241.53504")));
        assert_eq!(c.minor, Some(4));
        assert!(c.from_packages && c.rule.contains("Microsoft packages") && c.rule.contains("asks for 28.0"));
    }

    #[test]
    fn packages_below_the_floor_or_of_another_major_are_not_used_and_the_run_says_so() {
        for (pkg, floor, major) in [("28.0.1.1", (28, 2), 28), ("27.5.46862.48827", (27, 0), 28)] {
            let c = choose_build(None, None, Some((b(pkg), "x".into())), Some(floor), major);
            assert_eq!(c.preferred, None);
            assert!(c.note.as_deref().unwrap().contains("not used"), "{c:?}");
            assert!(c.rule.starts_with("newest published build"));
        }
    }

    #[test]
    fn bc_version_and_the_build_of_the_tests_come_first() {
        let pkg = Some((b("28.4.53241.53504"), "x".into()));
        let c = choose_build(Some("28.1"), Some(b("28.2.1.1")), pkg.clone(), None, 28);
        assert_eq!((c.preferred, c.rule.as_str()), (None, "--bc-version 28.1"));
        let c = choose_build(None, Some(b("28.2.1.1")), pkg, None, 28);
        assert_eq!(c.preferred, Some(b("28.2.1.1")));
        assert!(c.rule.contains("tests"));
    }

    #[test]
    fn without_anything_the_floor_and_the_major_decide() {
        let c = choose_build(None, None, None, Some((28, 0)), 28);
        assert_eq!(c.preferred, None);
        assert!(c.rule.contains("at or above the floor 28.0"));
    }

    #[test]
    fn without_a_floor_in_app_json_the_rule_says_so_in_words() {
        let c = choose_build(None, None, None, None, 28);
        assert_eq!(c.rule, "newest published build of BC 28 (app.json sets no floor)");
        let c = choose_build(None, None, Some((b("28.4.53241.53504"), "x".into())), None, 28);
        assert!(c.rule.ends_with("app.json sets no floor"), "{c:?}");
        let c = choose_build(None, None, Some((b("27.5.46862.48827"), "x".into())), None, 28);
        let note = c.note.clone().unwrap();
        assert!(
            !note.contains("no floor") && note.contains("which is not of BC 28;"),
            "{note}"
        );
        assert!(!c.rule.contains("floor no floor"), "{c:?}");
    }
}

#[cfg(test)]
mod encoding_tests {
    use super::*;

    /// An app folder whose app.json starts with a UTF-8 byte-order mark and whose `.al` files are UTF-16 LE and BE with a
    /// byte-order mark: the AL compiler accepts it (alc 17.0.41.14626, checked 2026-10-30; `al_deps::load::decode_text`).
    #[test]
    fn an_app_folder_with_a_bom_app_json_and_utf16_sources_loads() {
        let dir = tempfile::tempdir().unwrap();
        let app = dir.path();
        let mut json = b"\xef\xbb\xbf".to_vec();
        json.extend_from_slice(
            br#"{"id":"BB","name":"Bom","publisher":"P","version":"1.0.0.0","runtime":"14.0","preprocessorSymbols":["X"],"dependencies":[]}"#,
        );
        std::fs::write(app.join("app.json"), json).unwrap();
        let utf16 = |be: bool, s: &str| -> Vec<u8> {
            let mut out = if be { vec![0xfe, 0xff] } else { vec![0xff, 0xfe] };
            for u in s.encode_utf16() {
                out.extend_from_slice(&if be { u.to_be_bytes() } else { u.to_le_bytes() });
            }
            out
        };
        std::fs::write(app.join("Le.al"), utf16(false, "codeunit 1 Le { }")).unwrap();
        std::fs::write(app.join("Be.al"), utf16(true, "codeunit 2 Be { }")).unwrap();
        let input = load(app, None).unwrap();
        assert_eq!(input.json.name, "Bom");
        assert_eq!(input.symbols, vec!["X".to_string()]);
        let texts: Vec<&str> = input.source.files.iter().map(|(_, t)| t.as_str()).collect();
        assert_eq!(texts, vec!["codeunit 2 Be { }", "codeunit 1 Le { }"]);
    }
}
