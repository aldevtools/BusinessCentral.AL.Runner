//! Finding, choosing and reading the dependency apps of a project (ADR-013).
//!
//! The pool of packages is the project's `.alpackages` first, then any extra
//! directories (`--deps`). Downloading from the artifact feed is a later
//! fallback and is not here yet.
//!
//! Entry points: `parse_app_json`, `read_package_at`, `scan_dir`.

use crate::package::{
    InternalsGrant, Manifest, PackageError, Sources, Vars, manifest_of_source_zip, read_info_with, read_package_with,
};
use crate::select::{
    APPLICATION_APP_ID, Candidate, DepDecl, MissingPolicy, Options, Outside, Project, SYSTEM_APP_ID, SelectError,
    resolve,
};
use crate::version::Version;
use al_sema::workspace::AppSource;
use std::collections::BTreeMap;
use std::path::{Path, PathBuf};

/// What `app.json` says about an app: enough to resolve its dependencies.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AppJson {
    pub id: String,
    pub name: String,
    pub publisher: String,
    pub version: Version,
    pub platform: Option<Version>,
    pub application: Option<Version>,
    pub dependencies: Vec<DepDecl>,
}

impl AppJson {
    /// The declared dependencies and floors, as `ModuleInfo.Dependencies` reads them (`al_ir::ListedDependencies`).
    pub fn listed_dependencies(&self) -> al_ir::ListedDependencies {
        crate::package::listed_dependencies(&self.dependencies, self.platform.is_some(), self.application.is_some())
    }
}

/// The text of a source or manifest file as the AL compiler reads it: UTF-16 little or big endian when it starts with
/// that byte-order mark, else UTF-8, with a leading UTF-8 byte-order mark dropped. alc 17.0 accepts all of these for
/// `app.json` and `.al` files (checked on Linux, 2026-10-30; see `an_app_folder_with_byte_order_marks_and_utf16_sources`).
/// Text that is not valid in its encoding is an error.
pub fn decode_text(bytes: &[u8]) -> Result<String, String> {
    let utf16 = |rest: &[u8], be: bool| -> Result<String, String> {
        if rest.len() % 2 != 0 {
            return Err("stream did not contain valid UTF-16: odd number of bytes".into());
        }
        let units: Vec<u16> = rest
            .chunks_exact(2)
            .map(|c| {
                if be {
                    u16::from_be_bytes([c[0], c[1]])
                } else {
                    u16::from_le_bytes([c[0], c[1]])
                }
            })
            .collect();
        String::from_utf16(&units).map_err(|_| "stream did not contain valid UTF-16".to_string())
    };
    match bytes {
        [0xff, 0xfe, rest @ ..] => utf16(rest, false),
        [0xfe, 0xff, rest @ ..] => utf16(rest, true),
        [0xef, 0xbb, 0xbf, rest @ ..] => std::str::from_utf8(rest).map(str::to_string).map_err(|e| e.to_string()),
        _ => std::str::from_utf8(bytes)
            .map(str::to_string)
            .map_err(|e| e.to_string()),
    }
}

/// [`decode_text`] of the file at `path`; an error names the path.
pub fn read_text(path: &Path) -> Result<String, String> {
    let bytes = std::fs::read(path).map_err(|e| format!("{}: {e}", path.display()))?;
    decode_text(&bytes).map_err(|e| format!("{}: {e}", path.display()))
}

/// [`decode_text`], but bytes that are not valid UTF-8 become U+FFFD instead of an error (the source readers kept that
/// behavior for UTF-8 files before UTF-16 was read).
pub fn decode_text_lossy(bytes: &[u8]) -> String {
    match bytes {
        [0xff, 0xfe, ..] | [0xfe, 0xff, ..] => decode_text(bytes).unwrap_or_else(|_| {
            let be = bytes[0] == 0xfe;
            let units: Vec<u16> = bytes[2..]
                .chunks(2)
                .map(|c| {
                    let pair = [c[0], c.get(1).copied().unwrap_or(0)];
                    if be {
                        u16::from_be_bytes(pair)
                    } else {
                        u16::from_le_bytes(pair)
                    }
                })
                .collect();
            String::from_utf16_lossy(&units)
        }),
        _ => {
            let rest = bytes.strip_prefix(b"\xef\xbb\xbf").unwrap_or(bytes);
            String::from_utf8_lossy(rest).into_owned()
        }
    }
}

/// Parses an `app.json`. Versions are minimums; a missing one is 0.0.0.0.
pub fn parse_app_json(text: &str) -> Result<AppJson, String> {
    let v: serde_json::Value = serde_json::from_str(text).map_err(|e| e.to_string())?;
    let s = |o: &serde_json::Value, k: &str| o[k].as_str().unwrap_or_default().to_string();
    let ver = |o: &serde_json::Value, k: &str| -> Result<Option<Version>, String> {
        match o[k].as_str().filter(|t| !t.is_empty()) {
            Some(t) => t.parse().map(Some).map_err(|e| format!("`{k}`: {e}")),
            None => Ok(None),
        }
    };
    let mut dependencies = Vec::new();
    for d in v["dependencies"].as_array().map(Vec::as_slice).unwrap_or_default() {
        // Older manifests spell the id `appId`.
        let id = if d["id"].is_string() { s(d, "id") } else { s(d, "appId") };
        dependencies.push(DepDecl {
            id: id.to_ascii_lowercase(),
            name: s(d, "name"),
            publisher: s(d, "publisher"),
            min: ver(d, "version")?.unwrap_or_default(),
            optional: false,
        });
    }
    Ok(AppJson {
        id: s(&v, "id").to_ascii_lowercase(),
        name: s(&v, "name"),
        publisher: s(&v, "publisher"),
        version: ver(&v, "version")?.unwrap_or_default(),
        platform: ver(&v, "platform")?,
        application: ver(&v, "application")?,
        dependencies,
    })
}

/// The modules `internalsVisibleTo` of an `app.json` names, the one reading of it (`package.rs` reads the same of a
/// `NavxManifest.xml`).
pub fn app_json_internals_visible_to(text: &str) -> Vec<InternalsGrant> {
    let v: serde_json::Value = serde_json::from_str(text.trim_start_matches('\u{feff}')).unwrap_or_default();
    let s = |o: &serde_json::Value, k: &str| o[k].as_str().unwrap_or_default().to_string();
    let modules = v["internalsVisibleTo"]
        .as_array()
        .map(Vec::as_slice)
        .unwrap_or_default();
    modules
        .iter()
        .map(|m| {
            // Older manifests spell the id `appId`, as for a dependency.
            let id = if m["id"].is_string() { s(m, "id") } else { s(m, "appId") };
            InternalsGrant {
                id: id.to_ascii_lowercase(),
                publisher: s(m, "publisher"),
            }
        })
        .collect()
}

/// The name a dependency app's file at `path` (inside its package or folder) has in the workspace: `<app>/<path>`, with
/// `app` the app's name, so the files of two dependency apps never share a name.
pub fn dependency_file_name(app: &str, path: &str) -> String {
    format!("{app}/{path}")
}

/// The path inside its package or folder of the dependency app `app`'s file named `name` ([`dependency_file_name`]);
/// `None` for a name that is not one of that app's.
pub fn dependency_file_path<'a>(app: &str, name: &'a str) -> Option<&'a str> {
    name.strip_prefix(app)?.strip_prefix('/')
}

/// A package file found in a search directory.
#[derive(Debug, Clone)]
pub struct Found {
    pub path: PathBuf,
    pub manifest: Manifest,
    pub has_source: bool,
}

fn ext_is(p: &Path, ext: &str) -> bool {
    p.extension().is_some_and(|x| x.eq_ignore_ascii_case(ext))
}

/// A file a search directory may hold: an `.app`, or a `.zip` (a source archive such as
/// `System Application Test Library.Source.zip`).
fn is_package_file(p: &Path) -> bool {
    ext_is(p, "app") || ext_is(p, "zip")
}

/// Files that are meant to be packages: every `.app` and every `*.Source.zip`.
fn is_named_package(p: &Path) -> bool {
    ext_is(p, "app")
        || p.file_name()
            .is_some_and(|n| n.to_string_lossy().to_ascii_lowercase().ends_with(".source.zip"))
}

/// The first four-number build (`27.5.46862.48827`) among the folder names of `path`, as the
/// platform artifact cache lays them out (`.../sandbox/27.5.46862.48827/platform/...`).
fn build_in_path(path: &Path) -> Option<Vars> {
    path.components()
        .rev()
        .filter_map(|c| c.as_os_str().to_str())
        .find_map(Vars::for_build)
}

/// The build variables for a package: the build named by the cache's record beside it
/// (`<file>.json`), else a build among the folders it lies in, else `hint` when that is an exact
/// build (a `--bc-version` prefix such as `27.5` is not one), else none.
fn vars_for(path: &Path, hint: Option<&str>) -> Vars {
    let mut record = path.as_os_str().to_owned();
    record.push(".json");
    std::fs::read(PathBuf::from(record))
        .ok()
        .and_then(|b| serde_json::from_slice::<serde_json::Value>(&b).ok())
        .and_then(|v| v["build"].as_str().and_then(Vars::for_build))
        .or_else(|| build_in_path(path))
        .or_else(|| hint.and_then(Vars::for_build))
        .unwrap_or_default()
}

/// The `.al` files under `dir`, as (path relative to `dir` with `/`, text).
fn read_folder_sources(dir: &Path) -> Result<Sources, String> {
    let mut out: Sources = Vec::new();
    let mut stack = vec![dir.to_path_buf()];
    while let Some(d) = stack.pop() {
        for e in std::fs::read_dir(&d).map_err(|e| format!("{}: {e}", d.display()))? {
            let p = e.map_err(|e| e.to_string())?.path();
            if p.is_dir() {
                stack.push(p);
            } else if ext_is(&p, "al") {
                let rel = p.strip_prefix(dir).unwrap_or(&p).to_string_lossy().replace('\\', "/");
                let bytes = std::fs::read(&p).map_err(|e| format!("{}: {e}", p.display()))?;
                out.push((rel, decode_text_lossy(&bytes)));
            }
        }
    }
    out.sort();
    Ok(out)
}

fn folder_manifest(dir: &Path, vars: &Vars) -> Result<Manifest, String> {
    let p = dir.join("app.json");
    let text = read_text(&p)?;
    manifest_of_source_zip(&text, vars).map_err(|e| format!("{}: {e}", p.display()))
}

/// Reads a package file or an app folder (`app.json` and `.al` files), filling build variables
/// from the cache's record when it has one.
pub fn read_package_at(path: &Path) -> Result<(Manifest, Sources), String> {
    read_package_at_with(path, None)
}

/// [`read_package_at`] with a build to fill Microsoft's build variables when nothing else names one.
pub fn read_package_at_with(path: &Path, hint: Option<&str>) -> Result<(Manifest, Sources), String> {
    if path.is_dir() {
        let manifest = folder_manifest(path, &vars_for(path, hint))?;
        return Ok((manifest, read_folder_sources(path)?));
    }
    let bytes = std::fs::read(path).map_err(|e| format!("{}: {e}", path.display()))?;
    read_package_with(&bytes, &vars_for(path, hint)).map_err(|e| format!("{}: {e}", path.display()))
}

/// Reads the manifest of every `*.app` and `*.zip` file directly inside `dir`. A file that
/// cannot be read is returned as an error line, not dropped: the caller prints it.
pub fn scan_dir(dir: &Path) -> (Vec<Found>, Vec<String>) {
    scan_path(dir, None)
}

/// One entry of a package search list (ADR-013): a directory of packages (as [`scan_dir`]), one
/// package file (`.app`, `*.Source.zip`), or one app folder (it holds an `app.json`). A file
/// named on purpose that is no package is a problem, not skipped. `hint` is the exact build that
/// fills Microsoft's build variables when no record or path names one.
pub fn scan_path(path: &Path, hint: Option<&str>) -> (Vec<Found>, Vec<String>) {
    let mut found = Vec::new();
    let mut problems = Vec::new();
    if path.is_dir() && path.join("app.json").is_file() {
        match folder_manifest(path, &vars_for(path, hint)) {
            Ok(manifest) => found.push(Found {
                path: path.to_path_buf(),
                manifest,
                has_source: true,
            }),
            Err(e) => problems.push(e),
        }
        return (found, problems);
    }
    let explicit = path.is_file();
    let paths: Vec<PathBuf> = if explicit {
        vec![path.to_path_buf()]
    } else {
        let Ok(rd) = std::fs::read_dir(path) else {
            return (found, problems);
        };
        let mut v: Vec<PathBuf> = rd
            .filter_map(|e| e.ok().map(|e| e.path()))
            .filter(|p| is_package_file(p))
            .collect();
        v.sort();
        v
    };
    // The files are read side by side (a big package is tens of megabytes); the results are
    // handled in path order.
    use rayon::prelude::*;
    let reads: Vec<Result<(Manifest, bool), String>> = paths
        .par_iter()
        .map(|path| {
            let vars = vars_for(path, hint);
            // The manifest and the zip directory are enough, and a big package is not read whole.
            if let Some(l) = crate::lazy::read_lazy(path, &vars) {
                return Ok((l.manifest, !l.names.is_empty() || l.no_objects));
            }
            std::fs::read(path)
                .map_err(|e| e.to_string())
                .and_then(|bytes| read_info_with(&bytes, &vars).map_err(|e: PackageError| e.to_string()))
        })
        .collect();
    for (path, read) in paths.into_iter().zip(reads) {
        match read {
            Ok((manifest, has_source)) => found.push(Found {
                path,
                manifest,
                has_source,
            }),
            // A stray `.zip` in a directory is no problem; a broken `.app` or `.Source.zip`, or any
            // file the caller named, is.
            Err(_) if !explicit && !is_named_package(&path) => {}
            Err(e) => problems.push(format!("{}: {e}", path.display())),
        }
    }
    (found, problems)
}

/// An app the caller already has as source (built in this run).
#[derive(Debug, Clone)]
pub struct WorkspaceApp {
    pub json: AppJson,
    /// Shown in messages.
    pub origin: String,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Role {
    /// The platform's `System` app: system tables, no providers yet (ADR-013 step 4).
    Platform,
    Standard,
}

#[derive(Debug, Clone)]
pub struct DependencyApp {
    pub app: AppSource,
    pub publisher: String,
    pub version: Version,
    pub path: PathBuf,
    pub role: Role,
    /// The manifest's declared dependencies and floors, before the implied ones are added (`ModuleInfo.Dependencies`).
    pub listed_dependencies: al_ir::ListedDependencies,
    /// With `Request::lazy_sources`, a package read lazily: `app.files` holds the paths and empty
    /// texts, and this reads a file and hashes the package (ADR-022, "pure tests").
    pub lazy: Option<al_sema::LazySource>,
    /// The `preprocessorSymbols` of the app's own `app.json`, or of `NavxManifest.xml` for a compiled package. The
    /// app's sources are preprocessed with these and not with the project's.
    pub preprocessor_symbols: Vec<String>,
    /// The packaged resources (`resources/` of a compiled package): name relative to the folder, content.
    pub resources: Resources,
    /// The package ships a translation file (`crate::package::is_translation_file`), ADR-053 step 1.
    pub translations: bool,
    /// The logo the manifest declares ([`crate::package::read_logo`], [`folder_logo`]); `None` when not known.
    pub logo: Option<al_ir::AppLogo>,
    /// The description the manifest declares.
    pub description: String,
    /// The app ships package data (`*.navxdata`, [`ships_package_data`]), in a folder or a package.
    pub package_data: bool,
    /// The package data files of an app folder ([`package_data_files`]); empty for a package, whose files are not read.
    pub package_data_files: Resources,
    /// The modules the app grants access to its internal members (`Manifest::internals_visible_to`).
    pub internals_visible_to: Vec<crate::package::InternalsGrant>,
}

#[derive(Debug, Default)]
pub struct Loaded {
    /// Dependency apps in dependency order (dependencies first). Workspace apps are not here.
    pub apps: Vec<DependencyApp>,
    /// Lines worth printing: below-minimum Microsoft apps, skipped optional ones, unreadable files.
    pub notes: Vec<String>,
    /// Dependencies no package satisfied.
    pub skipped: Vec<SelectError>,
    /// What the packages without AL source of the dependencies list (`unsourced_objects`).
    pub unsourced: al_ir::UnsourcedObjects,
    /// The ids the chosen `Application` aggregate depends on (it is in `apps` with no files); empty
    /// when none was chosen.
    pub application_aggregate: Vec<String>,
    /// The apps of `apps` outside the closure of the project (ADR-076 section 2a), in load order.
    pub outside: Vec<OutsideApp>,
    /// How many entries of `skipped` belong to the closure. The entries after them are what installed apps miss.
    pub closure_skipped: usize,
}

/// An app that only an installed app brought into the run: the installed app itself or one it depends on.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct OutsideApp {
    pub id: String,
    pub name: String,
    pub publisher: String,
    pub version: Version,
    pub path: PathBuf,
    /// The installed app that depends on it; `None` for an installed app itself.
    pub pulled_in_by: Option<String>,
    /// The package is one of the artifact of the run's build, not of a search folder.
    pub from_artifact: bool,
    /// For an installed app whose name both the build and a search folder have: every place. Otherwise empty.
    pub also_at: Vec<String>,
}

impl Loaded {
    /// Stops the run when an installed app, or an app it depends on, was not found: the user named it, so a run without
    /// it is not the server the user described (ADR-076 section 7). `describe` words each miss.
    pub fn require_installed(&self, describe: impl Fn(&SelectError) -> String) -> Result<(), String> {
        let missing: Vec<String> = self.skipped.iter().skip(self.closure_skipped).map(describe).collect();
        if missing.is_empty() {
            return Ok(());
        }
        Err(crate::installed::not_loaded(&missing))
    }

    /// The dependencies an app with a `platform` and/or an `application` floor has without
    /// declaring them: `System`, `Application` and what `Application` propagates.
    pub fn implied_dependencies(&self, platform: bool, application: bool) -> Vec<String> {
        let mut v = Vec::new();
        if application {
            v.push(APPLICATION_APP_ID.to_string());
            v.extend(self.application_aggregate.iter().cloned());
        }
        if platform {
            v.push(SYSTEM_APP_ID.to_string());
        }
        v
    }

    /// The one rule for every app, workspace app or dependency package (al-runner issue 10028): appends to the
    /// `dependencies` of app `id` the [`implied_dependencies`](Self::implied_dependencies) of its floors that it does not
    /// declare. Which apps get it is the caller's: al-testrun `Dependencies::add_implied_to_folders` for the corpus apps.
    pub fn add_implied_dependencies(
        &self,
        id: &str,
        dependencies: &mut Vec<String>,
        platform: bool,
        application: bool,
    ) {
        for d in self.implied_dependencies(platform, application) {
            if !d.eq_ignore_ascii_case(id) && !dependencies.iter().any(|x| x.eq_ignore_ascii_case(&d)) {
                dependencies.push(d);
            }
        }
    }
}

#[derive(Clone, Copy)]
pub struct Request<'a> {
    pub project: &'a AppJson,
    /// Apps installed on the modeled server although nothing depends on them (`select::Project::installed`). One that is
    /// not found stops the run whatever `missing` says.
    pub installed: &'a [DepDecl],
    /// Apps the caller loads from source itself, e.g. the internals fixture.
    pub workspace_apps: &'a [WorkspaceApp],
    /// `<project>/.alpackages` first, then any `--deps` directories.
    pub search_dirs: &'a [PathBuf],
    pub missing: MissingPolicy,
    /// An exact build that fills Microsoft's build variables (`$(app_currentVersion)`) in source
    /// archives and folders that no record or path names a build for.
    pub source_build: Option<&'a str>,
    /// An app with an `application` (or `platform`) floor depends on the Microsoft `Application`
    /// aggregate (`System`), and the aggregate propagates its own dependencies (Base Application,
    /// System Application, Business Foundation), as AL's `app.json` rules say. With this on, the
    /// loaded apps see them without declaring them. Off for the corpus, which declares its own.
    pub application_implies_dependencies: bool,
    /// Leave the text of a package's files unread: the loaded app has the paths and empty texts, and
    /// `Loaded::lazy` says how to read a file later and holds a hash of the package's zip directory
    /// (ADR-022, "pure tests"). A package that cannot be read lazily (a folder, a wrapper) is read as usual.
    pub lazy_sources: bool,
}

/// The Microsoft build the packages in `search` come from: the highest version, among the packages
/// of Business Foundation, System Application, Base Application and Application (the apps that ship
/// one package per build, `MICROSOFT_PLATFORM_APP_IDS`), that reads as a four-part build. A package
/// with or without AL source counts: a project's `.alpackages` holds what its developer compiled
/// against, which is the build the project really targets, whatever the floor in its app.json says.
/// Returns the build and the package it was read from. Reads manifests only.
pub fn microsoft_packages_build(search: &[PathBuf], hint: Option<&str>) -> Option<(crate::build::BuildId, String)> {
    use crate::select::MICROSOFT_PLATFORM_APP_IDS;
    let mut best: Option<(crate::build::BuildId, String)> = None;
    for dir in search {
        for f in scan_path(dir, hint).0 {
            let m = &f.manifest;
            let ships_per_build = MICROSOFT_PLATFORM_APP_IDS
                .iter()
                .filter(|id| **id != crate::select::SYSTEM_APP_ID)
                .any(|id| id.eq_ignore_ascii_case(&m.id));
            if !ships_per_build || !m.publisher.eq_ignore_ascii_case("Microsoft") {
                continue;
            }
            let Ok(b) = crate::build::BuildId::parse(&m.version.to_string()) else {
                continue;
            };
            if best.as_ref().is_none_or(|(c, _)| b > *c) {
                best = Some((b, format!("{} {} in {}", m.name, m.version, f.path.display())));
            }
        }
    }
    best
}

/// Chooses the packages that satisfy the project's dependencies and reads their source.
pub fn load_dependencies(req: &Request<'_>) -> Result<Loaded, String> {
    let loaded = read_planned(plan_dependencies(req, &mut ScanCache::new())?, req)?;
    loaded.require_installed(SelectError::to_string)?;
    Ok(loaded)
}

/// The packages chosen for the dependencies of a project, not read yet.
pub struct Planned {
    pool: Vec<Candidate>,
    paths: Vec<Option<PathBuf>>,
    notes: Vec<String>,
    order: Vec<usize>,
    /// Dependencies no package satisfied.
    pub skipped: Vec<SelectError>,
    /// Optional dependencies no package satisfied (see `select::Plan::optional_missing`).
    pub optional_missing: Vec<DepDecl>,
    application_aggregate: Vec<String>,
    outside: Vec<Outside>,
    closure_skipped: usize,
}

/// What `scan_path` found, by search entry: a search that goes round again with one more
/// directory does not read the first ones again.
pub type ScanCache = std::collections::HashMap<PathBuf, (Vec<Found>, Vec<String>)>;

/// Looks at the packages in the search directories and chooses one for every dependency; reads
/// only their manifests. `scans` remembers entries already looked at.
pub fn plan_dependencies(req: &Request<'_>, scans: &mut ScanCache) -> Result<Planned, String> {
    plan_dependencies_labeled(req, scans, &|_| None)
}

/// [`plan_dependencies`] where `label` may name where a package came from for messages (for
/// example "the artifact feed"); `None` names it by its path.
pub fn plan_dependencies_labeled(
    req: &Request<'_>,
    scans: &mut ScanCache,
    label: &dyn Fn(&Path) -> Option<String>,
) -> Result<Planned, String> {
    let mut pool: Vec<Candidate> = Vec::new();
    let mut paths: Vec<Option<PathBuf>> = Vec::new();
    let mut notes = Vec::new();
    for w in req.workspace_apps {
        pool.push(Candidate {
            id: w.json.id.clone(),
            name: w.json.name.clone(),
            publisher: w.json.publisher.clone(),
            version: w.json.version,
            has_source: true,
            tier: 0,
            from_workspace: true,
            origin: w.origin.clone(),
            deps: w.json.dependencies.clone(),
            platform: w.json.platform,
            application: w.json.application,
        });
        paths.push(None);
    }
    for (tier, dir) in req.search_dirs.iter().enumerate() {
        let (found, problems) = scans
            .entry(dir.clone())
            .or_insert_with(|| scan_path(dir, req.source_build))
            .clone();
        notes.extend(problems);
        for f in found {
            let m = f.manifest;
            pool.push(Candidate {
                id: m.id,
                name: m.name,
                publisher: m.publisher,
                version: m.version,
                has_source: f.has_source,
                tier,
                from_workspace: false,
                origin: label(&f.path).unwrap_or_else(|| f.path.display().to_string()),
                deps: m.dependencies,
                platform: m.platform,
                application: m.application,
            });
            paths.push(Some(f.path));
        }
    }
    let project = Project {
        deps: req.project.dependencies.clone(),
        platform: req.project.platform,
        application: req.project.application,
        installed: req.installed.to_vec(),
    };
    let opts = Options {
        missing: req.missing,
        searched: req.search_dirs.iter().map(|d| d.display().to_string()).collect(),
    };
    let plan = resolve(&project, &pool, &opts).map_err(|e| e.to_string())?;
    notes.extend(plan.notes);
    let application_aggregate: Vec<String> = plan
        .order
        .iter()
        .find(|&&i| pool[i].id.eq_ignore_ascii_case(APPLICATION_APP_ID))
        .map(|&i| pool[i].deps.iter().map(|d| d.id.clone()).collect())
        .unwrap_or_default();
    Ok(Planned {
        pool,
        paths,
        notes,
        order: plan.order,
        skipped: plan.skipped,
        optional_missing: plan.optional_missing,
        application_aggregate,
        outside: plan.outside,
        closure_skipped: plan.closure_skipped,
    })
}

/// Packaged resources: name relative to the resource folder, content.
pub type Resources = Vec<(String, Vec<u8>)>;

/// What [`read_resources_at`] reads besides the sources.
struct PackageExtras {
    resources: Resources,
    /// A translation file ships ([`ships_translations`]).
    translations: bool,
    logo: Option<al_ir::AppLogo>,
    /// Package data ships ([`ships_package_data`]).
    package_data: bool,
    /// The package data files of a folder ([`package_data_files`]); empty for a package.
    package_data_files: Resources,
}

/// The packaged resources of the package at `path`, whether it ships a translation file ([`ships_translations`]) and
/// package data ([`ships_package_data`]), its logo ([`crate::package::read_logo`], [`folder_logo`]) and the package data
/// files of a folder. A folder has no resources; a package file is read a second time here.
fn read_resources_at(path: &Path, hint: Option<&str>) -> Result<PackageExtras, String> {
    if !path.is_file() {
        let declared = read_text(&path.join("app.json"))
            .ok()
            .and_then(|t| serde_json::from_str::<serde_json::Value>(&t).ok())
            .and_then(|v| v["logo"].as_str().map(String::from));
        return Ok(PackageExtras {
            resources: Vec::new(),
            translations: ships_translations(path),
            logo: folder_logo(path, declared.as_deref()),
            package_data: ships_package_data(path),
            package_data_files: package_data_files(path)?,
        });
    }
    let bytes = std::fs::read(path).map_err(|e| format!("{}: {e}", path.display()))?;
    let vars = vars_for(path, hint);
    let at = |e: crate::package::PackageError| format!("{}: {e}", path.display());
    Ok(PackageExtras {
        resources: crate::package::read_resources(&bytes, &vars).map_err(at)?,
        translations: crate::package::ships_translations(&bytes, &vars).map_err(at)?,
        logo: crate::package::read_logo(&bytes, &vars).map_err(at)?,
        package_data: crate::package::ships_package_data(&bytes, &vars).map_err(at)?,
        package_data_files: Vec::new(),
    })
}

/// The logo of the app folder `dir` whose app.json declares `declared` (its `logo`): none when the name is absent or
/// blank, else the content of the file it names relative to the folder; `None` when that file cannot be read.
pub fn folder_logo(dir: &Path, declared: Option<&str>) -> Option<al_ir::AppLogo> {
    match declared.map(str::trim).filter(|n| !n.is_empty()) {
        None => Some(al_ir::AppLogo::None),
        Some(name) => std::fs::read(dir.join(name)).ok().map(al_ir::AppLogo::File),
    }
}

/// The packaged resources of the package file at `path` ([`crate::package::read_resources`]: `resources/` of a `.app`
/// with its names decoded, the `resourceFolders` of a source archive), read with the build variables of `hint`.
pub fn package_resources_at(path: &Path, hint: Option<&str>) -> Result<Resources, String> {
    let bytes = std::fs::read(path).map_err(|e| format!("{}: {e}", path.display()))?;
    crate::package::read_resources(&bytes, &vars_for(path, hint)).map_err(|e| format!("{}: {e}", path.display()))
}

/// The logo of the package file at `path` ([`crate::package::read_logo`]); `None` when it is not known or the package
/// cannot be read (reading its sources reports that error).
pub fn package_logo_at(path: &Path, hint: Option<&str>) -> Option<al_ir::AppLogo> {
    let bytes = std::fs::read(path).ok()?;
    crate::package::read_logo(&bytes, &vars_for(path, hint)).ok().flatten()
}

/// Whether the app at `path` ships a translation file (`crate::package::is_translation_file`): a folder's `Translations/`
/// folder holds one, or a package file has such an entry. A package that cannot be read ships none here (reading its
/// sources reports the error).
pub fn ships_translations(path: &Path) -> bool {
    if path.is_dir() {
        let mut stack = vec![path.join("Translations")];
        while let Some(d) = stack.pop() {
            let Ok(entries) = std::fs::read_dir(&d) else { continue };
            for e in entries.flatten() {
                let p = e.path();
                if p.is_dir() {
                    stack.push(p);
                } else if let Ok(rel) = p.strip_prefix(path) {
                    if crate::package::is_translation_file(&rel.to_string_lossy()) {
                        return true;
                    }
                }
            }
        }
        return false;
    }
    std::fs::read(path)
        .ok()
        .and_then(|bytes| crate::package::ships_translations(&bytes, &vars_for(path, None)).ok())
        .unwrap_or(false)
}

/// Whether the app at `path` ships package data (`*.navxdata`, `NavApp.LoadPackageData`): a file of that name anywhere in a
/// folder, or an entry of that name in a package file. A package that cannot be read ships none here (reading its sources
/// reports the error).
pub fn ships_package_data(path: &Path) -> bool {
    if path.is_dir() {
        let mut stack = vec![path.to_path_buf()];
        while let Some(d) = stack.pop() {
            let Ok(entries) = std::fs::read_dir(&d) else { continue };
            for e in entries.flatten() {
                let p = e.path();
                let name = e.file_name().to_string_lossy().to_ascii_lowercase();
                if p.is_dir() {
                    if !name.starts_with('.')
                        && name != "target"
                        && name != "node_modules"
                        && !p.join("app.json").is_file()
                    {
                        stack.push(p);
                    }
                } else if name.ends_with(".navxdata") {
                    return true;
                }
            }
        }
        return false;
    }
    std::fs::read(path)
        .ok()
        .and_then(|bytes| crate::package::ships_package_data(&bytes, &vars_for(path, None)).ok())
        .unwrap_or(false)
}

/// The `WebServices.xml` at the root of the app folder or package at `path` (BC publishes its rows when it installs the app):
/// `None` when there is none, `Unread` when it cannot be read or is not of the form `ExportedData`, then
/// `TenantWebServiceCollection` or `WebServiceCollection` elements, then `TenantWebService` or `WebService` elements of
/// `ObjectType`, `ObjectID`, `ServiceName` and `Published` texts. A package's entry is read alone (its directory, not the
/// whole file).
pub fn web_services_xml(path: &Path) -> al_ir::WebServicesXml {
    use al_ir::LayoutSource;
    let bytes = crate::lazy::PackageFiles::new(path.to_path_buf()).file("WebServices.xml");
    match bytes {
        None => al_ir::WebServicesXml::None,
        Some(b) => match parse_web_services(&String::from_utf8_lossy(&b)) {
            Ok(rows) => al_ir::WebServicesXml::Rows(rows),
            Err(why) => al_ir::WebServicesXml::Unread(format!("{}: WebServices.xml: {why}", path.display())),
        },
    }
}

/// The rows of a `WebServices.xml` text ([`web_services_xml`]).
fn parse_web_services(text: &str) -> Result<Vec<al_ir::WebServicesXmlRow>, String> {
    use quick_xml::events::Event;
    let mut reader = quick_xml::Reader::from_str(text.trim_start_matches('\u{feff}'));
    reader.config_mut().trim_text(true);
    let (mut path, mut rows, mut fields) = (Vec::<String>::new(), Vec::new(), Vec::<(String, String)>::new());
    loop {
        match reader.read_event().map_err(|e| e.to_string())? {
            Event::Eof => break,
            Event::Start(e) => {
                let name = String::from_utf8_lossy(e.name().as_ref()).into_owned();
                let parent = path.last().map(String::as_str);
                let allowed = matches!(
                    (path.len(), parent, name.as_str()),
                    (0, None, "ExportedData")
                        | (1, _, "TenantWebServiceCollection" | "WebServiceCollection")
                        | (2, Some("TenantWebServiceCollection"), "TenantWebService")
                        | (2, Some("WebServiceCollection"), "WebService")
                        | (3, _, "ObjectType" | "ObjectID" | "ServiceName" | "Published")
                );
                if !allowed {
                    return Err(format!("element <{name}> at depth {}", path.len()));
                }
                path.push(name);
            }
            Event::Text(t) if path.len() == 4 => {
                let text = t.unescape().map_err(|e| e.to_string())?.into_owned();
                fields.push((path[3].clone(), text));
            }
            Event::End(_) => {
                let closed = path.pop().unwrap_or_default();
                if closed == "TenantWebService" || closed == "WebService" {
                    let field = |k: &str| -> Result<String, String> {
                        match fields.iter().filter(|(n, _)| n == k).collect::<Vec<_>>()[..] {
                            [(_, v)] => Ok(v.clone()),
                            _ => Err(format!("a <{closed}> without exactly one <{k}>")),
                        }
                    };
                    rows.push(al_ir::WebServicesXmlRow {
                        tenant: closed == "TenantWebService",
                        object_type: field("ObjectType")?,
                        object_id: field("ObjectID")?,
                        service_name: field("ServiceName")?,
                        published: field("Published")?,
                    });
                    fields.clear();
                }
            }
            Event::Decl(_) | Event::Comment(_) => {}
            Event::Text(_) if path.len() < 4 => {}
            _ => return Err(format!("unexpected content at depth {}", path.len())),
        }
    }
    if !path.is_empty() {
        return Err("the file ends inside an element".into());
    }
    Ok(rows)
}

/// The package data files of the app folder `dir` (`*.navxdata`, `NavApp.LoadPackageData`): path relative to the app (`/`
/// separators) and content, sorted by path. A folder that holds an `app.json` of its own is another app and is not entered.
/// A package file gives none (where a package keeps them is not measured).
pub fn package_data_files(dir: &Path) -> Result<Vec<(String, Vec<u8>)>, String> {
    let mut out = Vec::new();
    if !dir.is_dir() {
        return Ok(out);
    }
    let mut stack = vec![dir.to_path_buf()];
    while let Some(d) = stack.pop() {
        let Ok(entries) = std::fs::read_dir(&d) else { continue };
        for e in entries.flatten() {
            let p = e.path();
            let name = e.file_name().to_string_lossy().to_ascii_lowercase();
            if p.is_dir() {
                if !name.starts_with('.') && name != "target" && name != "node_modules" && !p.join("app.json").is_file()
                {
                    stack.push(p);
                }
            } else if name.ends_with(".navxdata") {
                let rel = p.strip_prefix(dir).unwrap_or(&p).to_string_lossy().replace('\\', "/");
                out.push((rel, std::fs::read(&p).map_err(|e| format!("{}: {e}", p.display()))?));
            }
        }
    }
    out.sort();
    Ok(out)
}

/// The translation files of the app folder `dir` (`crate::package::is_translation_file`, ADR-053 step 2): name relative to the
/// app (`/` separators) and the parsed file, or why it could not be read. Sorted by name. A package gives none here.
pub fn translation_files(dir: &Path) -> Vec<(String, Result<crate::xliff::Xliff, String>)> {
    translation_file_paths(dir)
        .into_iter()
        .map(|(rel, p)| {
            let parsed = std::fs::read(&p)
                .map_err(|e| e.to_string())
                .and_then(|b| crate::xliff::parse(&b));
            (rel, parsed)
        })
        .collect()
}

/// The translation files of the app folder `dir`: name relative to the app (`/` separators) and path, sorted by name.
pub(crate) fn translation_file_paths(dir: &Path) -> Vec<(String, PathBuf)> {
    let mut out = Vec::new();
    if !dir.is_dir() {
        return out;
    }
    let mut stack = vec![dir.join("Translations")];
    while let Some(d) = stack.pop() {
        let Ok(entries) = std::fs::read_dir(&d) else { continue };
        for e in entries.flatten() {
            let p = e.path();
            if p.is_dir() {
                stack.push(p);
            } else if let Ok(rel) = p.strip_prefix(dir) {
                let rel = rel.to_string_lossy().replace('\\', "/");
                if crate::package::is_translation_file(&rel) {
                    out.push((rel, p));
                }
            }
        }
    }
    out.sort_by(|a, b| a.0.cmp(&b.0));
    out
}

/// Reads the sources of the packages a plan chose, side by side.
pub fn read_planned(planned: Planned, req: &Request<'_>) -> Result<Loaded, String> {
    use rayon::prelude::*;
    let Planned {
        pool,
        paths,
        mut notes,
        order,
        skipped,
        optional_missing: _,
        application_aggregate,
        outside,
        closure_skipped,
    } = planned;
    let unsourced = unsourced_objects(&pool, &paths, &skipped, &order, req.source_build, &mut notes)?;
    // The chosen `Application` aggregate is a listed app with no files whatever its package holds: a compiled package
    // whose symbols list no object ([`crate::empty`]) or the feed's `Application.Source.zip` (an `app.json` and a logo,
    // no `.al` file, no `SymbolReference.json`). BC publishes it as any other app: Published Application has its row
    // with a Description and a Logo (onprem corpus:"PZ Published App Columns"/TenantVisible_Installed_AndDescription_OfWellKnownApps, corpus:"PZ Published App Columns"/Logo_GuidedExperienceSequence_OfThisAppAndMicrosoftApps; onprem
    // corpus:"LT Y48 Published App"/PA_ApplicationRow_PackageIds), and an app that depends on it has the dependency
    // resolved (corpus:"LT PlT NavApp"/Dependencies_Relations). Only this id: any other package without source is skipped.
    let listed = |c: &Candidate| c.has_source || c.id.eq_ignore_ascii_case(APPLICATION_APP_ID);
    let to_read: Vec<&PathBuf> = order
        .iter()
        .filter_map(|&i| paths[i].as_ref().filter(|_| listed(&pool[i])))
        .collect();
    // A package read lazily has no sources; its files are named and read later.
    enum Read {
        Eager(Box<Manifest>, Sources),
        Lazy(Box<crate::lazy::LazyPackage>),
    }
    let mut reads: std::collections::VecDeque<Result<Read, String>> = to_read
        .par_iter()
        .map(|path| {
            if req.lazy_sources && path.is_file() {
                if let Some(l) = crate::lazy::read_lazy(path, &vars_for(path, req.source_build)) {
                    return Ok(Read::Lazy(Box::new(l)));
                }
            }
            read_package_at_with(path, req.source_build).map(|(m, s)| Read::Eager(Box::new(m), s))
        })
        .collect();
    // The resources of the same packages (`NavApp.GetResource` of a dependency app reads its own).
    let mut resources: std::collections::VecDeque<Result<PackageExtras, String>> = to_read
        .par_iter()
        .map(|path| read_resources_at(path, req.source_build))
        .collect();
    let mut loaded = Loaded {
        application_aggregate,
        closure_skipped,
        ..Default::default()
    };
    for i in order {
        let Some(path) = paths[i].clone() else { continue };
        let c = &pool[i];
        if !listed(c) {
            // Symbols only: nothing to compile. Its objects stay unresolved, so what needs them is
            // refused. Say so.
            notes.push(format!(
                "{}: `{}` {} carries no AL source; the runtime compiles source (ADR-013), so its objects are unavailable",
                path.display(),
                c.name,
                c.version
            ));
            continue;
        }
        let (manifest, sources, lazy): (Manifest, Option<Sources>, Option<crate::lazy::LazyPackage>) =
            match reads.pop_front().expect("one read per package")? {
                Read::Eager(m, s) => (*m, Some(s), None),
                Read::Lazy(l) => (l.manifest.clone(), None, Some(*l)),
            };
        let extras = resources.pop_front().expect("one read per package")?;
        let role = if manifest.id.eq_ignore_ascii_case(SYSTEM_APP_ID) {
            Role::Platform
        } else {
            Role::Standard
        };
        let mut dependencies: Vec<String> = manifest.dependencies.iter().map(|d| d.id.clone()).collect();
        if req.application_implies_dependencies {
            let (platform, application) = (manifest.platform.is_some(), manifest.application.is_some());
            loaded.add_implied_dependencies(&manifest.id, &mut dependencies, platform, application);
        }
        if let Some(o) = outside.iter().find(|o| o.app == i) {
            let root = &req.installed[o.installed];
            loaded.outside.push(OutsideApp {
                id: manifest.id.clone(),
                name: manifest.name.clone(),
                publisher: manifest.publisher.clone(),
                version: manifest.version,
                path: path.clone(),
                pulled_in_by: (!root.names_app(&manifest.id, &manifest.name)).then(|| root.name.clone()),
                from_artifact: false,
                also_at: Vec::new(),
            });
        }
        loaded.apps.push(DependencyApp {
            app: AppSource {
                id: manifest.id.clone(),
                name: manifest.name.clone(),
                dependencies,
                files: match (&lazy, sources) {
                    (Some(l), _) => l
                        .names
                        .iter()
                        .map(|p| (dependency_file_name(&manifest.name, p), String::new()))
                        .collect(),
                    (None, sources) => sources
                        .unwrap_or_default()
                        .into_iter()
                        .map(|(p, text)| (dependency_file_name(&manifest.name, &p), text))
                        .collect(),
                },
            },
            publisher: manifest.publisher.clone(),
            version: manifest.version,
            path,
            role,
            listed_dependencies: manifest.listed_dependencies(),
            lazy: lazy.map(|l| l.source),
            preprocessor_symbols: manifest.preprocessor_symbols.clone(),
            resources: extras.resources,
            translations: extras.translations,
            logo: extras.logo,
            description: manifest.description.clone(),
            package_data: extras.package_data,
            package_data_files: extras.package_data_files,
            internals_visible_to: manifest.internals_visible_to.clone(),
        });
    }
    loaded.notes = notes;
    loaded.skipped = skipped;
    loaded.unsourced = unsourced;
    Ok(loaded)
}

/// The names and ids of the objects of every dependency that only packages without AL source satisfy (ADR-013,
/// amendment 2026-12-26). One package per app: the nearest place searched, then the highest version, as for a package
/// with source.
fn unsourced_objects(
    pool: &[Candidate],
    paths: &[Option<PathBuf>],
    skipped: &[SelectError],
    order: &[usize],
    hint: Option<&str>,
    notes: &mut Vec<String>,
) -> Result<al_ir::UnsourcedObjects, String> {
    let best = |id: &str, min: Version| {
        (0..pool.len())
            .filter(|&i| {
                let c = &pool[i];
                !c.has_source && c.id.eq_ignore_ascii_case(id) && c.version >= min
            })
            .min_by_key(|&i| (pool[i].tier, std::cmp::Reverse(pool[i].version), i))
    };
    // Each missing app once, with the highest minimum any dependent asks for.
    let mut wanted: BTreeMap<String, Version> = BTreeMap::new();
    for s in skipped {
        if let SelectError::Missing { dep, .. } = s {
            let min = wanted.entry(dep.id.to_ascii_lowercase()).or_insert(dep.min);
            *min = (*min).max(dep.min);
        }
    }
    let mut chosen: Vec<usize> = wanted.iter().filter_map(|(id, &min)| best(id, min)).collect();
    let selected = order.iter().copied().filter(|&i| !pool[i].has_source);
    chosen.extend(selected.filter(|&i| !wanted.contains_key(&pool[i].id.to_ascii_lowercase())));
    // The aggregate declares no objects and is loaded as an app of its own.
    chosen.retain(|&i| !pool[i].id.eq_ignore_ascii_case(APPLICATION_APP_ID));
    chosen.sort_unstable();
    chosen.dedup();
    let mut out = al_ir::UnsourcedObjects::default();
    let unlisted = |name: &str, publisher: &str| format!("`{name}` by {publisher}");
    // A missing app with no package at all: nothing says what it declares.
    for s in skipped {
        if let SelectError::Missing { dep, .. } = s
            && !dep.id.eq_ignore_ascii_case(APPLICATION_APP_ID)
            && wanted
                .get(&dep.id.to_ascii_lowercase())
                .is_some_and(|&min| best(&dep.id, min).is_none())
        {
            out.unlisted.push(unlisted(&dep.name, &dep.publisher));
        }
    }
    out.unlisted.sort();
    out.unlisted.dedup();
    for i in chosen {
        let Some(path) = paths[i].as_ref().filter(|p| p.is_file()) else {
            out.unlisted.push(unlisted(&pool[i].name, &pool[i].publisher));
            continue;
        };
        let bytes = std::fs::read(path).map_err(|e| format!("{}: {e}", path.display()))?;
        let listed = match crate::package::read_symbol_file(&bytes, &vars_for(path, hint)) {
            Ok(None) => {
                out.unlisted.push(unlisted(&pool[i].name, &pool[i].publisher));
                continue;
            }
            Ok(Some(symbols)) => crate::symbols::listed_objects(&symbols).ok_or("it is not a symbol file".into()),
            Err(e) => Err(e.to_string()),
        };
        match listed {
            Ok(objects) => out.packages.push(al_ir::UnsourcedPackage {
                app_id: pool[i].id.clone(),
                name: pool[i].name.clone(),
                publisher: pool[i].publisher.clone(),
                objects,
            }),
            Err(why) => {
                out.unlisted.push(unlisted(&pool[i].name, &pool[i].publisher));
                notes.push(format!(
                    "{}: its SymbolReference.json cannot be read, so its object names are not known: {why}",
                    path.display()
                ));
            }
        }
    }
    Ok(out)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::zip::testutil::{Builder, navx};

    /// The WebServices.xml of an app folder: its rows in file order (the form of the probe app
    /// tests/al-language-webservice-geturl/WebServices.xml), none without the file, and `Unread` for another form.
    #[test]
    fn an_app_folders_web_services_xml() {
        let dir = tempfile::tempdir().unwrap();
        assert_eq!(web_services_xml(dir.path()), al_ir::WebServicesXml::None);
        let file = dir.path().join("WebServices.xml");
        std::fs::write(
            &file,
            "\u{feff}<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<ExportedData>\n  <TenantWebServiceCollection>\n    <TenantWebService>\n      <ObjectType>Page</ObjectType>\n      <ServiceName>A&amp;B</ServiceName>\n      <ObjectID>97401</ObjectID>\n      <Published>true</Published>\n    </TenantWebService>\n  </TenantWebServiceCollection>\n  <WebServiceCollection><WebService><ObjectType>Query</ObjectType><ServiceName>Q</ServiceName><ObjectID>100</ObjectID><Published>false</Published></WebService></WebServiceCollection>\n</ExportedData>\n",
        )
        .unwrap();
        let row = |tenant, ty: &str, id: &str, name: &str, published: &str| al_ir::WebServicesXmlRow {
            tenant,
            object_type: ty.into(),
            object_id: id.into(),
            service_name: name.into(),
            published: published.into(),
        };
        assert_eq!(
            web_services_xml(dir.path()),
            al_ir::WebServicesXml::Rows(vec![
                row(true, "Page", "97401", "A&B", "true"),
                row(false, "Query", "100", "Q", "false"),
            ])
        );
        for other in [
            "<ExportedData><TenantWebServiceCollection><TenantWebService><ObjectType>Page</ObjectType></TenantWebService></TenantWebServiceCollection></ExportedData>",
            "<ExportedData><Other/></ExportedData>",
            "<ExportedData><TenantWebServiceCollection>",
        ] {
            std::fs::write(&file, other).unwrap();
            assert!(
                matches!(web_services_xml(dir.path()), al_ir::WebServicesXml::Unread(_)),
                "{other}"
            );
        }
    }

    fn manifest(id: &str, name: &str, version: &str, deps: &[(&str, &str, &str)]) -> String {
        let deps: String = deps
            .iter()
            .map(|(id, name, min)| {
                format!(r#"<Dependency Id="{id}" Name="{name}" Publisher="P" MinVersion="{min}" />"#)
            })
            .collect();
        format!(
            r#"<Package><App Id="{id}" Name="{name}" Publisher="P" Version="{version}" /><Dependencies>{deps}</Dependencies></Package>"#
        )
    }

    fn write_app(
        dir: &Path,
        file: &str,
        id: &str,
        name: &str,
        version: &str,
        deps: &[(&str, &str, &str)],
        al: &[(&str, &str)],
    ) {
        let mut b = Builder::new().add("NavxManifest.xml", manifest(id, name, version, deps).as_bytes(), true);
        for (p, t) in al {
            b = b.add(p, t.as_bytes(), true);
        }
        std::fs::write(dir.join(file), navx(&b.finish())).unwrap();
    }

    fn project(deps: &[(&str, &str, &str)]) -> AppJson {
        AppJson {
            id: "p".into(),
            name: "Proj".into(),
            publisher: "P".into(),
            version: Version(1, 0, 0, 0),
            platform: None,
            application: None,
            dependencies: deps
                .iter()
                .map(|(id, name, min)| DepDecl {
                    id: id.to_string(),
                    name: name.to_string(),
                    publisher: "P".into(),
                    min: min.parse().unwrap(),
                    optional: false,
                })
                .collect(),
        }
    }

    #[test]
    fn app_json_dependencies_and_floors_are_read() {
        let a = parse_app_json(
            r#"{"id":"A1B2","name":"N","publisher":"P","version":"1.2.0.0","platform":"27.0.0.0","application":"27.0.0.0",
                "dependencies":[{"id":"C3D4","name":"D","publisher":"Q","version":"27.0.0.0"},{"appId":"e5","name":"O","publisher":"Q","version":"1.0.0.0"}]}"#,
        )
        .unwrap();
        assert_eq!(a.id, "a1b2");
        assert_eq!(a.platform, Some(Version(27, 0, 0, 0)));
        assert_eq!(a.dependencies.len(), 2);
        assert_eq!(a.dependencies[0].id, "c3d4");
        assert_eq!(a.dependencies[1].id, "e5");
        assert!(parse_app_json("{").is_err());
    }

    #[test]
    fn loads_the_chosen_packages_in_dependency_order_with_prefixed_paths() {
        let dir = tempfile::tempdir().unwrap();
        write_app(
            dir.path(),
            "top.app",
            "top",
            "Top",
            "2.0.0.0",
            &[("base", "Base", "1.0.0.0")],
            &[("src/T.al", "codeunit 2 T { }")],
        );
        write_app(
            dir.path(),
            "base.app",
            "base",
            "Base",
            "1.0.0.0",
            &[],
            &[("src/B.al", "codeunit 1 B { }")],
        );
        write_app(
            dir.path(),
            "unused.app",
            "unused",
            "Unused",
            "1.0.0.0",
            &[],
            &[("src/U.al", "codeunit 3 U { }")],
        );
        std::fs::write(dir.path().join("readme.txt"), "x").unwrap();
        let loaded = load_dependencies(&Request {
            project: &project(&[("top", "Top", "2.0.0.0")]),
            workspace_apps: &[],
            installed: &[],
            search_dirs: &[dir.path().to_path_buf()],
            missing: MissingPolicy::Error,
            source_build: None,
            application_implies_dependencies: false,
            lazy_sources: false,
        })
        .unwrap();
        let names: Vec<_> = loaded.apps.iter().map(|a| a.app.name.as_str()).collect();
        assert_eq!(names, ["Base", "Top"]);
        assert_eq!(loaded.apps[1].app.dependencies, ["base"]);
        assert_eq!(loaded.apps[0].app.files[0].0, "Base/src/B.al");
        assert_eq!(loaded.apps[0].app.files[0].1, "codeunit 1 B { }");
    }

    #[test]
    fn every_package_carries_its_internals_grants() {
        let dir = tempfile::tempdir().unwrap();
        let grant = r#"<InternalsVisibleTo><Module Id="C64D75F0-E9F1-4D0F-9949-CD453B9B1466" Name="Guided Experience" Publisher="Microsoft" /></InternalsVisibleTo>"#;
        for (file, id, name, al) in [
            ("system.app", SYSTEM_APP_ID, "System", "codeunit 2000000004 S { }"),
            ("other.app", "other", "Other", "codeunit 1 O { }"),
        ] {
            let xml = format!(
                r#"<Package><App Id="{id}" Name="{name}" Publisher="Microsoft" Version="1.0.0.0" /><Dependencies />{grant}</Package>"#
            );
            let b = Builder::new()
                .add("NavxManifest.xml", xml.as_bytes(), true)
                .add("src/X.al", al.as_bytes(), true);
            std::fs::write(dir.path().join(file), navx(&b.finish())).unwrap();
        }
        let loaded = load_dependencies(&Request {
            project: &project(&[(SYSTEM_APP_ID, "System", "1.0.0.0"), ("other", "Other", "1.0.0.0")]),
            workspace_apps: &[],
            installed: &[],
            search_dirs: &[dir.path().to_path_buf()],
            missing: MissingPolicy::Error,
            source_build: None,
            application_implies_dependencies: false,
            lazy_sources: false,
        })
        .unwrap();
        let grants = |name: &str| {
            let a = loaded.apps.iter().find(|a| a.app.name == name).unwrap();
            a.internals_visible_to
                .iter()
                .map(|g| (g.id.clone(), g.publisher.clone()))
                .collect::<Vec<_>>()
        };
        for name in ["System", "Other"] {
            assert_eq!(
                grants(name),
                [(
                    "c64d75f0-e9f1-4d0f-9949-cd453b9b1466".to_string(),
                    "Microsoft".to_string()
                )]
            );
        }
    }

    #[test]
    fn a_workspace_app_satisfies_its_dependency_and_is_not_loaded_again() {
        let dir = tempfile::tempdir().unwrap();
        write_app(
            dir.path(),
            "base.app",
            "base",
            "Base",
            "1.0.0.0",
            &[],
            &[("src/B.al", "codeunit 1 B { }")],
        );
        let fixture = WorkspaceApp {
            json: AppJson {
                dependencies: vec![DepDecl {
                    id: "base".into(),
                    name: "Base".into(),
                    publisher: "P".into(),
                    min: Version(1, 0, 0, 0),
                    optional: false,
                }],
                ..project(&[])
            },
            origin: "fixture".into(),
        };
        let mut fixture = fixture;
        fixture.json.id = "fix".into();
        let loaded = load_dependencies(&Request {
            project: &project(&[("fix", "Proj", "1.0.0.0")]),
            workspace_apps: &[fixture],
            installed: &[],
            search_dirs: &[dir.path().to_path_buf()],
            missing: MissingPolicy::Error,
            source_build: None,
            application_implies_dependencies: false,
            lazy_sources: false,
        })
        .unwrap();
        let names: Vec<_> = loaded.apps.iter().map(|a| a.app.name.as_str()).collect();
        assert_eq!(names, ["Base"]);
    }

    #[test]
    fn a_planned_search_reads_no_sources_and_a_scan_cache_does_not_look_twice() {
        let dir = tempfile::tempdir().unwrap();
        write_app(
            dir.path(),
            "base.app",
            "base",
            "Base",
            "1.0.0.0",
            &[],
            &[("src/B.al", "codeunit 1 B { }")],
        );
        let req = Request {
            project: &project(&[("base", "Base", "1.0.0.0")]),
            workspace_apps: &[],
            installed: &[],
            search_dirs: &[dir.path().to_path_buf()],
            missing: MissingPolicy::Skip,
            source_build: None,
            application_implies_dependencies: false,
            lazy_sources: false,
        };
        let mut scans = ScanCache::new();
        let first = plan_dependencies(&req, &mut scans).unwrap();
        assert!(first.skipped.is_empty());
        // A package added after the first look is not seen by a second plan that shares the scans...
        write_app(
            dir.path(),
            "later.app",
            "later",
            "Later",
            "1.0.0.0",
            &[],
            &[("src/L.al", "codeunit 9 L { }")],
        );
        let again = plan_dependencies(&req, &mut scans).unwrap();
        assert_eq!(again.pool.len(), 1);
        // ...and is seen by one that scans afresh.
        assert_eq!(plan_dependencies(&req, &mut ScanCache::new()).unwrap().pool.len(), 2);
        let loaded = read_planned(again, &req).unwrap();
        assert_eq!(loaded.apps.len(), 1);
        assert_eq!(loaded.apps[0].app.files.len(), 1);
    }

    #[test]
    fn a_dependency_with_no_package_is_an_error_naming_the_searched_directory() {
        let dir = tempfile::tempdir().unwrap();
        let err = load_dependencies(&Request {
            project: &project(&[("zzz", "Zed", "1.0.0.0")]),
            workspace_apps: &[],
            installed: &[],
            search_dirs: &[dir.path().to_path_buf()],
            missing: MissingPolicy::Error,
            source_build: None,
            application_implies_dependencies: false,
            lazy_sources: false,
        })
        .unwrap_err();
        assert!(
            err.contains("Zed") && err.contains(&dir.path().display().to_string()),
            "{err}"
        );
    }

    #[test]
    fn the_skip_policy_reports_what_is_missing_and_loads_the_rest() {
        let dir = tempfile::tempdir().unwrap();
        write_app(
            dir.path(),
            "base.app",
            "base",
            "Base",
            "1.0.0.0",
            &[],
            &[("src/B.al", "codeunit 1 B { }")],
        );
        let loaded = load_dependencies(&Request {
            project: &project(&[("zzz", "Zed", "1.0.0.0"), ("base", "Base", "1.0.0.0")]),
            workspace_apps: &[],
            installed: &[],
            search_dirs: &[dir.path().to_path_buf()],
            missing: MissingPolicy::Skip,
            source_build: None,
            application_implies_dependencies: false,
            lazy_sources: false,
        })
        .unwrap();
        assert_eq!(loaded.apps.len(), 1);
        assert_eq!(loaded.skipped.len(), 1);
    }

    #[test]
    fn a_corrupt_package_is_reported_and_does_not_hide_the_others() {
        let dir = tempfile::tempdir().unwrap();
        write_app(
            dir.path(),
            "base.app",
            "base",
            "Base",
            "1.0.0.0",
            &[],
            &[("src/B.al", "codeunit 1 B { }")],
        );
        std::fs::write(dir.path().join("broken.app"), b"NAVX nonsense").unwrap();
        let loaded = load_dependencies(&Request {
            project: &project(&[("base", "Base", "1.0.0.0")]),
            workspace_apps: &[],
            installed: &[],
            search_dirs: &[dir.path().to_path_buf()],
            missing: MissingPolicy::Error,
            source_build: None,
            application_implies_dependencies: false,
            lazy_sources: false,
        })
        .unwrap();
        assert_eq!(loaded.apps.len(), 1);
        assert!(
            loaded.notes.iter().any(|n| n.contains("broken.app")),
            "{:?}",
            loaded.notes
        );
    }

    #[test]
    fn a_package_without_source_is_not_found_and_says_where_the_search_went() {
        let dir = tempfile::tempdir().unwrap();
        write_app(dir.path(), "sym.app", "sym", "Sym", "1.0.0.0", &[], &[]);
        let proj = project(&[("sym", "Sym", "1.0.0.0")]);
        let searched = [dir.path().to_path_buf()];
        let req = |missing| Request {
            project: &proj,
            workspace_apps: &[],
            installed: &[],
            search_dirs: &searched,
            missing,
            source_build: None,
            application_implies_dependencies: false,
            lazy_sources: false,
        };
        let loaded = load_dependencies(&req(MissingPolicy::Skip)).unwrap();
        assert!(
            loaded.apps.is_empty(),
            "a package without source is not loaded as a dependency"
        );
        let text = loaded.skipped[0].to_string();
        assert!(
            text.contains("Sym") && text.contains("without AL source") && text.contains("sym.app"),
            "{text}"
        );
        assert!(
            text.contains(&dir.path().display().to_string()),
            "names the place searched: {text}"
        );
        // With the default policy it is an error, as a missing package is.
        assert!(load_dependencies(&req(MissingPolicy::Error)).is_err());
    }

    /// A package kept as an empty placeholder holds no objects at all: no `.al` file, and symbols that list none
    /// (al-runner issue 6924). It is the whole of its source, so it serves its dependents as an app with no files,
    /// with no skip and no note. Tooling only (ADR-009). A package whose symbols list an object stays symbols only.
    #[test]
    fn a_package_with_no_objects_serves_as_an_empty_app() {
        const NO_OBJECTS: &str = "\u{feff}{\"RuntimeVersion\":\"14.0\",\"Namespaces\":[{\"Name\":\"Acme\",\"Namespaces\":[],\"Codeunits\":[]}],\"Tables\":[],\"Codeunits\":[],\"Pages\":[],\"AppId\":\"empty\",\"Name\":\"Empty\"}";
        const ONE_OBJECT: &str = "{\"Namespaces\":[{\"Name\":\"Acme\",\"Codeunits\":[{\"Id\":1,\"Name\":\"A\"}]}],\"Tables\":[],\"Codeunits\":[]}";
        for lazy_sources in [false, true] {
            let dir = tempfile::tempdir().unwrap();
            write_app(
                dir.path(),
                "empty.app",
                "empty",
                "Empty",
                "1.0.0.0",
                &[],
                &[("SymbolReference.json", NO_OBJECTS)],
            );
            write_app(
                dir.path(),
                "sym.app",
                "sym",
                "Sym",
                "1.0.0.0",
                &[],
                &[("SymbolReference.json", ONE_OBJECT)],
            );
            let proj = project(&[("empty", "Empty", "1.0.0.0"), ("sym", "Sym", "1.0.0.0")]);
            let searched = [dir.path().to_path_buf()];
            let loaded = load_dependencies(&Request {
                project: &proj,
                workspace_apps: &[],
                installed: &[],
                search_dirs: &searched,
                missing: MissingPolicy::Skip,
                source_build: None,
                application_implies_dependencies: false,
                lazy_sources,
            })
            .unwrap();
            let names: Vec<&str> = loaded.apps.iter().map(|a| a.app.name.as_str()).collect();
            assert_eq!(names, ["Empty"], "lazy {lazy_sources}");
            assert!(loaded.apps[0].app.files.is_empty());
            let skipped: Vec<String> = loaded.skipped.iter().map(|e| e.to_string()).collect();
            assert_eq!(
                skipped.len(),
                1,
                "only the symbols-only package is skipped: {skipped:?}"
            );
            assert!(skipped[0].contains("Sym"), "{skipped:?}");
            assert!(
                loaded.notes.iter().all(|n| !n.contains("Empty")),
                "nothing is said about the empty app: {:?}",
                loaded.notes
            );
        }
    }

    /// Microsoft's placeholder apps (Manufacturing, Service Management and others, al-runner issue 8102): a source
    /// archive with an `app.json`, a logo and translations, no `.al` file. It serves its dependents as an app with no
    /// files, lazily or not, with no skip and no note. An archive of another publisher without a `.al` file keeps
    /// main's answer: it is skipped.
    #[test]
    fn a_microsoft_source_archive_without_al_files_serves_as_an_empty_app() {
        let archive = |id: &str, name: &str, publisher: &str| {
            let json = format!(
                r#"{{"id":"{id}","name":"{name}","publisher":"{publisher}","version":"28.0.0.0","dependencies":[]}}"#
            );
            Builder::new()
                .add("app.json", json.as_bytes(), true)
                .add("Directory.App.Props.json", b"{}", true)
                .add("ExtensionLogo.png", b"png", false)
                .add(&format!("Translations/{name}.g.xlf"), b"<xliff/>", true)
                .finish()
        };
        for lazy_sources in [false, true] {
            let dir = tempfile::tempdir().unwrap();
            std::fs::write(
                dir.path().join("Placeholder.Source.zip"),
                archive("mfg", "Placeholder", "Microsoft"),
            )
            .unwrap();
            std::fs::write(dir.path().join("Other.Source.zip"), archive("oth", "Other", "P")).unwrap();
            let loaded = load_dependencies(&Request {
                project: &project(&[("mfg", "Placeholder", "28.0.0.0"), ("oth", "Other", "28.0.0.0")]),
                workspace_apps: &[],
                installed: &[],
                search_dirs: &[dir.path().to_path_buf()],
                missing: MissingPolicy::Skip,
                source_build: None,
                application_implies_dependencies: false,
                lazy_sources,
            })
            .unwrap();
            let names: Vec<&str> = loaded.apps.iter().map(|a| a.app.name.as_str()).collect();
            assert_eq!(names, ["Placeholder"], "lazy {lazy_sources}");
            assert!(loaded.apps[0].app.files.is_empty());
            let skipped: Vec<String> = loaded.skipped.iter().map(|e| e.to_string()).collect();
            assert_eq!(
                skipped.len(),
                1,
                "only the other publisher's archive is skipped: {skipped:?}"
            );
            assert!(skipped[0].contains("Other"), "{skipped:?}");
            assert!(
                loaded.notes.iter().all(|n| !n.contains("Placeholder")),
                "{:?}",
                loaded.notes
            );
        }
    }

    /// An empty Microsoft archive now serves, so a dependency on it is checked against its version: below the declared
    /// minimum is `BelowMinimum`, which `MissingPolicy::Skip` does not skip (main skipped it as not found; BC cannot
    /// install the app either). One that meets the minimum loads. Each case changes one fact: the declared minimum.
    #[test]
    fn an_empty_microsoft_archive_below_the_declared_minimum_is_refused_and_one_that_meets_it_loads() {
        let dir = tempfile::tempdir().unwrap();
        let json =
            r#"{"id":"mfg","name":"Placeholder","publisher":"Microsoft","version":"28.0.0.0","dependencies":[]}"#;
        std::fs::write(
            dir.path().join("Placeholder.Source.zip"),
            Builder::new().add("app.json", json.as_bytes(), true).finish(),
        )
        .unwrap();
        let load = |min: &str| {
            load_dependencies(&Request {
                project: &project(&[("mfg", "Placeholder", min)]),
                workspace_apps: &[],
                installed: &[],
                search_dirs: &[dir.path().to_path_buf()],
                missing: MissingPolicy::Skip,
                source_build: None,
                application_implies_dependencies: false,
                lazy_sources: false,
            })
        };
        let err = load("29.0.0.0").expect_err("below the minimum is an error, not a skip");
        assert!(
            err.contains("needs version 29.0.0.0 or higher") && err.contains("28.0.0.0"),
            "{err}"
        );
        let loaded = load("28.0.0.0").unwrap();
        assert_eq!(loaded.apps.len(), 1);
        assert!(loaded.skipped.is_empty());
    }

    /// The owner's case: the symbol package is in the project's `.alpackages`, the source is elsewhere
    /// (a source archive in another search directory): the search goes on and finds it.
    #[test]
    fn a_symbol_package_in_the_first_place_does_not_hide_the_source_in_the_second() {
        let alpackages = tempfile::tempdir().unwrap();
        let elsewhere = tempfile::tempdir().unwrap();
        write_app(alpackages.path(), "sym.app", "sym", "Sym", "2.0.0.0", &[], &[]);
        let app_json = r#"{"id":"sym","name":"Sym","publisher":"P","version":"1.0.0.0","dependencies":[]}"#;
        let zip = Builder::new()
            .add("app.json", app_json.as_bytes(), true)
            .add("S.Codeunit.al", b"codeunit 9 S { }", true)
            .finish();
        std::fs::write(elsewhere.path().join("Sym.Source.zip"), zip).unwrap();
        let loaded = load_dependencies(&Request {
            project: &project(&[("sym", "Sym", "1.0.0.0")]),
            workspace_apps: &[],
            installed: &[],
            search_dirs: &[alpackages.path().to_path_buf(), elsewhere.path().to_path_buf()],
            missing: MissingPolicy::Skip,
            source_build: None,
            application_implies_dependencies: false,
            lazy_sources: false,
        })
        .unwrap();
        assert_eq!(loaded.apps.len(), 1);
        assert!(loaded.skipped.is_empty());
        assert!(loaded.apps[0].app.files.iter().any(|(_, t)| t.contains("codeunit 9 S")));
    }

    /// Two dependents ask for one app that only packages without source have: the package that serves both is listed,
    /// and only it.
    #[test]
    fn one_package_without_source_per_app_serves_the_highest_minimum() {
        let near = tempfile::tempdir().unwrap();
        let far = tempfile::tempdir().unwrap();
        for (dir, version) in [(near.path(), "1.0.0.0"), (far.path(), "2.0.0.0")] {
            let manifest = format!(
                r#"<Package><App Id="sym" Name="Sym" Publisher="Test" Version="{version}" /><Dependencies/></Package>"#
            );
            let symbols = format!(r#"{{"Codeunits":[{{"Id":50330,"Name":"V{}"}}]}}"#, &version[..1]);
            let z = Builder::new()
                .add("NavxManifest.xml", manifest.as_bytes(), true)
                .add("SymbolReference.json", symbols.as_bytes(), true)
                .finish();
            std::fs::write(dir.join("sym.app"), navx(&z)).unwrap();
        }
        let loaded = load_dependencies(&Request {
            project: &project(&[("sym", "Sym", "1.0.0.0"), ("sym", "Sym", "2.0.0.0")]),
            workspace_apps: &[],
            installed: &[],
            search_dirs: &[near.path().to_path_buf(), far.path().to_path_buf()],
            missing: MissingPolicy::Skip,
            source_build: None,
            application_implies_dependencies: false,
            lazy_sources: false,
        })
        .unwrap();
        let names: Vec<&str> = loaded
            .unsourced
            .packages
            .iter()
            .flat_map(|p| p.objects.iter().map(|o| o.name.as_str()))
            .collect();
        assert_eq!(names, ["V2"]);
    }

    /// A symbol file that cannot be unpacked, or that is not a symbol file, gives no names and a note; the run goes on.
    #[test]
    fn a_symbol_file_that_cannot_be_read_gives_no_names_and_a_note() {
        let dir = tempfile::tempdir().unwrap();
        let manifest = |id: &str| {
            format!(
                r#"<Package><App Id="{id}" Name="{id}" Publisher="Test" Version="1.0.0.0" /><Dependencies/></Package>"#
            )
        };
        let damaged = Builder::new()
            .add("NavxManifest.xml", manifest("damaged").as_bytes(), true)
            .add_with_crc("SymbolReference.json", br#"{"Codeunits":[{"Id":1,"Name":"A"}]}"#, 0)
            .finish();
        std::fs::write(dir.path().join("damaged.app"), navx(&damaged)).unwrap();
        let other = Builder::new()
            .add("NavxManifest.xml", manifest("other").as_bytes(), true)
            .add("SymbolReference.json", b"not json", true)
            .finish();
        std::fs::write(dir.path().join("other.app"), navx(&other)).unwrap();
        let loaded = load_dependencies(&Request {
            project: &project(&[
                ("damaged", "damaged", "1.0.0.0"),
                ("other", "other", "1.0.0.0"),
                ("gone", "gone", "1.0.0.0"),
            ]),
            workspace_apps: &[],
            installed: &[],
            search_dirs: &[dir.path().to_path_buf()],
            missing: MissingPolicy::Skip,
            source_build: None,
            application_implies_dependencies: false,
            lazy_sources: false,
        })
        .unwrap();
        assert!(loaded.unsourced.packages.is_empty(), "{:?}", loaded.unsourced);
        // Their objects are not known, which is not the same as none; so are those of a dependency with no package.
        assert_eq!(
            loaded.unsourced.unlisted,
            ["`gone` by P", "`damaged` by Test", "`other` by Test"]
        );
        for file in ["damaged.app", "other.app"] {
            assert!(
                loaded
                    .notes
                    .iter()
                    .any(|n| n.contains(file) && n.contains("object names are not known")),
                "{file}: {:?}",
                loaded.notes
            );
        }
    }

    #[test]
    fn the_build_of_a_project_is_the_build_of_the_microsoft_packages_it_carries() {
        let dir = tempfile::tempdir().unwrap();
        let put = |file: &str, id: &str, name: &str, version: &str, publisher: &str| {
            let m = format!(
                r#"<Package><App Id="{id}" Name="{name}" Publisher="{publisher}" Version="{version}" /><Dependencies/></Package>"#
            );
            let z = Builder::new().add("NavxManifest.xml", m.as_bytes(), true).finish();
            std::fs::write(dir.path().join(file), navx(&z)).unwrap();
        };
        // Symbol packages, as VS Code downloads them: no AL source.
        put(
            "ba.app",
            "437dbf0e-84ff-417a-965d-ed2bb9650972",
            "Base Application",
            "28.4.53241.53504",
            "Microsoft",
        );
        put(
            "sa.app",
            "63ca2fa4-4f03-4f2b-a480-172fef340d3f",
            "System Application",
            "28.3.52162.52931",
            "Microsoft",
        );
        // System has the platform's own number; a test library and another publisher's app do not count.
        put(
            "sys.app",
            crate::select::SYSTEM_APP_ID,
            "System",
            "28.0.53445.0",
            "Microsoft",
        );
        put(
            "lib.app",
            "dd0be2ea-f733-4d65-bb34-a28f4624fb14",
            "Library Assert",
            "99.9.99999.99999",
            "Microsoft",
        );
        put(
            "other.app",
            "437dbf0e-84ff-417a-965d-ed2bb9650973",
            "Mine",
            "99.9.99999.99999",
            "Me",
        );
        let (build, from) = microsoft_packages_build(&[dir.path().to_path_buf()], None).unwrap();
        assert_eq!(build.to_string(), "28.4.53241.53504");
        assert!(from.contains("Base Application") && from.contains("ba.app"), "{from}");
        assert!(microsoft_packages_build(&[tempfile::tempdir().unwrap().path().to_path_buf()], None).is_none());
    }

    #[test]
    fn a_source_zip_in_a_search_directory_satisfies_a_dependency() {
        let dir = tempfile::tempdir().unwrap();
        let app_json = r#"{"id":"zz","name":"Zed","publisher":"P","version":"2.0.0.0","dependencies":[]}"#;
        let zip = Builder::new()
            .add("app.json", app_json.as_bytes(), true)
            .add("Sub/Z.Codeunit.al", b"codeunit 9 Z { }", true)
            .finish();
        std::fs::write(dir.path().join("Zed.Source.zip"), zip).unwrap();
        std::fs::write(dir.path().join("notes.zip"), b"not an archive").unwrap();
        let loaded = load_dependencies(&Request {
            project: &project(&[("zz", "Zed", "2.0.0.0")]),
            workspace_apps: &[],
            installed: &[],
            search_dirs: &[dir.path().to_path_buf()],
            missing: MissingPolicy::Error,
            source_build: None,
            application_implies_dependencies: false,
            lazy_sources: false,
        })
        .unwrap();
        assert_eq!(loaded.apps.len(), 1);
        assert_eq!(loaded.apps[0].app.files[0].0, "Zed/Sub/Z.Codeunit.al");
        // A stray .zip that is no package is ignored; only `*.Source.zip` files are reported when broken.
        assert!(
            loaded.notes.iter().all(|n| !n.contains("notes.zip")),
            "{:?}",
            loaded.notes
        );
    }

    #[test]
    fn a_broken_source_zip_is_reported_like_a_broken_app() {
        let dir = tempfile::tempdir().unwrap();
        std::fs::write(dir.path().join("Broken.Source.zip"), b"not an archive").unwrap();
        let (found, problems) = scan_dir(dir.path());
        assert!(found.is_empty());
        assert!(problems.iter().any(|p| p.contains("Broken.Source.zip")), "{problems:?}");
    }

    #[test]
    fn a_templated_source_zip_in_the_cache_is_read_with_the_build_its_record_names() {
        let dir = tempfile::tempdir().unwrap();
        let app_json = r#"{"id":"zz","name":"Zed","publisher":"P","version":"$(app_currentVersion)",
            "dependencies":[{"id":"yy","name":"Why","publisher":"P","version":"$(app_minimumVersion)"}]}"#;
        let zip = Builder::new()
            .add("app.json", app_json.as_bytes(), true)
            .add("Z.al", b"codeunit 9 Z { }", true)
            .finish();
        std::fs::write(dir.path().join("Zed.Source.zip"), &zip).unwrap();
        // Without a record of the build the variables cannot be filled: reported, not guessed.
        let (found, problems) = scan_dir(dir.path());
        assert!(found.is_empty());
        assert!(problems.iter().any(|p| p.contains("$(app_")), "{problems:?}");
        // The cache writes such a record next to every entry.
        std::fs::write(
            dir.path().join("Zed.Source.zip.json"),
            r#"{"build":"27.5.46862.56249","entry":"x","size":1,"crc":1}"#,
        )
        .unwrap();
        let (found, problems) = scan_dir(dir.path());
        assert!(problems.is_empty(), "{problems:?}");
        assert_eq!(found[0].manifest.version, "27.5.46862.56249".parse().unwrap());
        assert_eq!(found[0].manifest.dependencies[0].min, "27.5.0.0".parse().unwrap());
        let (m, _) = read_package_at(&found[0].path).unwrap();
        assert_eq!(m.version, found[0].manifest.version);
    }

    #[test]
    fn a_package_file_as_a_search_path_is_the_only_candidate() {
        let dir = tempfile::tempdir().unwrap();
        let app_json = r#"{"id":"zz","name":"Zed","publisher":"P","version":"2.0.0.0","dependencies":[]}"#;
        let zip = Builder::new()
            .add("app.json", app_json.as_bytes(), true)
            .add("Z.al", b"codeunit 9 Z { }", true)
            .finish();
        std::fs::write(dir.path().join("Zed.Source.zip"), &zip).unwrap();
        std::fs::write(dir.path().join("Other.Source.zip"), &zip).unwrap();
        let (found, problems) = scan_path(&dir.path().join("Zed.Source.zip"), None);
        assert!(problems.is_empty(), "{problems:?}");
        assert_eq!(found.len(), 1);
        assert!(found[0].path.ends_with("Zed.Source.zip"));
        // A file that is no package is a problem when it was named on purpose.
        std::fs::write(dir.path().join("notes.zip"), b"not an archive").unwrap();
        let (found, problems) = scan_path(&dir.path().join("notes.zip"), None);
        assert!(found.is_empty());
        assert_eq!(problems.len(), 1, "{problems:?}");
    }

    /// An app.json that starts with a UTF-8 byte-order mark, and `.al` files in UTF-16 LE and BE with a byte-order mark
    /// and in UTF-8 with one: the AL compiler accepts all of them (checked with alc 17.0.41.14626 on Linux, 2026-10-30:
    /// such a folder compiles, and an unknown name inside the UTF-16 BE file gets AL0118 at its line and column).
    pub(crate) fn bom_app_folder(app: &Path) {
        std::fs::create_dir_all(app).unwrap();
        let mut json = b"\xef\xbb\xbf".to_vec();
        json.extend_from_slice(br#"{"id":"BB","name":"Bom","publisher":"P","version":"1.0.0.0","dependencies":[]}"#);
        std::fs::write(app.join("app.json"), json).unwrap();
        let utf16 = |be: bool, s: &str| -> Vec<u8> {
            let mut out = if be { vec![0xfe, 0xff] } else { vec![0xff, 0xfe] };
            for u in s.encode_utf16() {
                out.extend_from_slice(&if be { u.to_be_bytes() } else { u.to_le_bytes() });
            }
            out
        };
        std::fs::write(app.join("Le.al"), utf16(false, "codeunit 1 \"L\u{e4}\" { }")).unwrap();
        std::fs::write(app.join("Be.al"), utf16(true, "codeunit 2 Be { }")).unwrap();
        let mut u8 = b"\xef\xbb\xbf".to_vec();
        u8.extend_from_slice(b"codeunit 3 U8 { }");
        std::fs::write(app.join("U8.al"), u8).unwrap();
    }

    #[test]
    fn an_app_folder_with_byte_order_marks_and_utf16_sources() {
        let dir = tempfile::tempdir().unwrap();
        let app = dir.path().join("bom");
        bom_app_folder(&app);
        let (m, sources) = read_package_at(&app).unwrap();
        assert_eq!(m.name, "Bom");
        let texts: Vec<(&str, &str)> = sources.iter().map(|(p, t)| (p.as_str(), t.as_str())).collect();
        assert_eq!(
            texts,
            vec![
                ("Be.al", "codeunit 2 Be { }"),
                ("Le.al", "codeunit 1 \"L\u{e4}\" { }"),
                ("U8.al", "codeunit 3 U8 { }")
            ]
        );
        assert_eq!(read_text(&app.join("app.json")).unwrap().chars().next(), Some('{'));
        // UTF-16 without a byte-order mark, or with an odd byte count, is no UTF-16 text the reader guesses.
        assert_eq!(decode_text(b"\xff\xfea\x00").unwrap(), "a");
        assert!(decode_text(b"\xff\xfea").is_err());
        assert!(decode_text(b"\xff\xfe\x00\xd8").is_err());
        assert!(decode_text(b"\xc3\x28").is_err());
    }

    #[test]
    fn an_app_folder_as_a_search_path_is_a_source_package() {
        let dir = tempfile::tempdir().unwrap();
        let app = dir.path().join("zed");
        std::fs::create_dir_all(app.join("Sub")).unwrap();
        std::fs::write(
            app.join("app.json"),
            r#"{"id":"ZZ","name":"Zed","publisher":"P","version":"2.0.0.0","dependencies":[]}"#,
        )
        .unwrap();
        std::fs::write(app.join("Sub/Z.al"), "codeunit 9 Z { }").unwrap();
        std::fs::write(app.join("notes.txt"), "not al").unwrap();
        let (found, problems) = scan_path(&app, None);
        assert!(problems.is_empty(), "{problems:?}");
        assert_eq!(found.len(), 1);
        assert!(found[0].has_source);
        assert_eq!(found[0].manifest.name, "Zed");
        let (m, sources) = read_package_at(&app).unwrap();
        assert_eq!(m.id, "zz");
        assert_eq!(sources.len(), 1);
        assert_eq!(sources[0].0, "Sub/Z.al");
        // The folder is not a directory of packages: nothing else under it is scanned.
        let (found, _) = scan_path(dir.path(), None);
        assert!(found.is_empty());
    }

    /// A dependency app folder hands its data files to NavApp.LoadPackageData in its install code (al-runner issue 6649); a
    /// package says it ships data but its files are not read (where a package keeps them is not measured).
    #[test]
    fn a_dependency_folder_gives_its_package_data_files_and_a_package_only_says_it_ships_some() {
        let dir = tempfile::tempdir().unwrap();
        let app_json = r#"{"id":"ZZ","name":"Zed","publisher":"P","version":"2.0.0.0","dependencies":[]}"#;
        let app = dir.path().join("zed");
        std::fs::create_dir_all(app.join("res")).unwrap();
        std::fs::write(app.join("app.json"), app_json).unwrap();
        std::fs::write(app.join("res/Tab50100.navxdata"), b"data").unwrap();
        let extras = read_resources_at(&app, None).unwrap();
        assert!(extras.package_data);
        assert_eq!(
            extras.package_data_files,
            vec![("res/Tab50100.navxdata".to_string(), b"data".to_vec())]
        );
        let zip = Builder::new()
            .add("app.json", app_json.as_bytes(), true)
            .add("Tab50100.navxdata", b"data", true)
            .finish();
        std::fs::write(dir.path().join("Zed.Source.zip"), &zip).unwrap();
        let extras = read_resources_at(&dir.path().join("Zed.Source.zip"), None).unwrap();
        assert!(extras.package_data);
        assert!(extras.package_data_files.is_empty());
        // A folder without a data file ships none.
        std::fs::remove_file(app.join("res/Tab50100.navxdata")).unwrap();
        let extras = read_resources_at(&app, None).unwrap();
        assert!(!extras.package_data && extras.package_data_files.is_empty());
    }

    #[test]
    fn build_variables_are_filled_from_a_build_in_the_path_or_from_the_hint() {
        let dir = tempfile::tempdir().unwrap();
        let app_json =
            r#"{"id":"zz","name":"Zed","publisher":"P","version":"$(app_currentVersion)","dependencies":[]}"#;
        let zip = Builder::new()
            .add("app.json", app_json.as_bytes(), true)
            .add("Z.al", b"codeunit 9 Z { }", true)
            .finish();
        let built = dir.path().join("27.5.46862.48827").join("Applications");
        std::fs::create_dir_all(&built).unwrap();
        std::fs::write(built.join("Zed.Source.zip"), &zip).unwrap();
        let (found, problems) = scan_path(&built.join("Zed.Source.zip"), None);
        assert!(problems.is_empty(), "{problems:?}");
        assert_eq!(found[0].manifest.version, "27.5.46862.48827".parse().unwrap());
        // Elsewhere the caller's hint (an exact `--bc-version`) names the build; a prefix does not.
        std::fs::write(dir.path().join("Zed.Source.zip"), &zip).unwrap();
        let p = dir.path().join("Zed.Source.zip");
        assert!(scan_path(&p, None).0.is_empty());
        assert!(scan_path(&p, Some("27.5")).0.is_empty());
        let (found, _) = scan_path(&p, Some("27.5.46862.56249"));
        assert_eq!(found[0].manifest.version, "27.5.46862.56249".parse().unwrap());
    }

    #[test]
    fn an_application_floor_implies_the_application_and_what_it_propagates() {
        use crate::select::{APPLICATION_APP_ID, SYSTEM_APP_ID};
        let dir = tempfile::tempdir().unwrap();
        // The `Application` aggregate holds no source; its dependency is Base Application.
        write_app(
            dir.path(),
            "application.app",
            APPLICATION_APP_ID,
            "Application",
            "27.5.0.0",
            &[("ba", "Base", "27.0.0.0")],
            &[],
        );
        write_app(
            dir.path(),
            "ba.app",
            "ba",
            "Base",
            "27.5.0.0",
            &[],
            &[("B.al", "codeunit 1 B { }")],
        );
        // An app that names an `application` floor and a `platform`, and declares no dependency.
        let manifest = r#"<Package><App Id="top" Name="Top" Publisher="P" Version="1.0.0.0" Platform="27.0.0.0" Application="27.5.0.0" /><Dependencies /></Package>"#;
        let b =
            Builder::new()
                .add("NavxManifest.xml", manifest.as_bytes(), true)
                .add("T.al", b"codeunit 2 T { }", true);
        std::fs::write(dir.path().join("top.app"), crate::zip::testutil::navx(&b.finish())).unwrap();
        let load = |implies: bool| {
            load_dependencies(&Request {
                project: &project(&[("top", "Top", "1.0.0.0")]),
                workspace_apps: &[],
                installed: &[],
                search_dirs: &[dir.path().to_path_buf()],
                missing: MissingPolicy::Skip,
                source_build: None,
                application_implies_dependencies: implies,
                lazy_sources: false,
            })
            .unwrap()
        };
        let top_deps = |l: &Loaded| {
            l.apps
                .iter()
                .find(|a| a.app.name == "Top")
                .unwrap()
                .app
                .dependencies
                .clone()
        };
        assert!(top_deps(&load(false)).is_empty());
        let l = load(true);
        assert_eq!(top_deps(&l), [APPLICATION_APP_ID, "ba", SYSTEM_APP_ID]);
        // A caller's own app (not in `apps`) asks for the same set.
        assert_eq!(
            l.implied_dependencies(true, true),
            [APPLICATION_APP_ID, "ba", SYSTEM_APP_ID]
        );
        assert_eq!(l.implied_dependencies(false, false), Vec::<String>::new());
    }

    /// The feed's `Application.Source.zip`: an `app.json` and a logo, no `.al` file and no `SymbolReference.json`.
    #[test]
    fn the_application_aggregate_from_a_source_archive_is_a_listed_app_with_no_files() {
        use crate::select::APPLICATION_APP_ID;
        let dir = tempfile::tempdir().unwrap();
        let app_json = format!(
            r#"{{"id":"{APPLICATION_APP_ID}","name":"Application","publisher":"Microsoft","version":"28.5.0.0",
            "description":"The aggregate","logo":"ExtensionLogo.png",
            "dependencies":[{{"id":"ba","name":"Base","publisher":"P","version":"28.0.0.0"}}]}}"#
        );
        let zip = Builder::new()
            .add("app.json", app_json.as_bytes(), true)
            .add("ExtensionLogo.png", b"picture", true)
            .finish();
        std::fs::write(dir.path().join("Application.Source.zip"), zip).unwrap();
        write_app(
            dir.path(),
            "ba.app",
            "ba",
            "Base",
            "28.5.0.0",
            &[],
            &[("B.al", "codeunit 1 B { }")],
        );
        let mut project = project(&[]);
        project.application = Some(Version(28, 0, 0, 0));
        for (implies, lazy_sources) in [(true, false), (true, true), (false, false)] {
            let l = load_dependencies(&Request {
                project: &project,
                workspace_apps: &[],
                installed: &[],
                search_dirs: &[dir.path().to_path_buf()],
                missing: MissingPolicy::Skip,
                source_build: None,
                application_implies_dependencies: implies,
                lazy_sources,
            })
            .unwrap();
            let names: Vec<&str> = l.apps.iter().map(|a| a.app.name.as_str()).collect();
            assert_eq!(names, ["Base", "Application"], "implies {implies}, lazy {lazy_sources}");
            let application = &l.apps[1];
            assert!(application.app.files.is_empty());
            assert_eq!(application.app.dependencies, ["ba"]);
            assert_eq!(application.description, "The aggregate");
            assert!(matches!(&application.logo, Some(al_ir::AppLogo::File(b)) if b == b"picture"));
            assert!(
                l.notes.iter().all(|n| !n.contains("carries no AL source")),
                "{:?}",
                l.notes
            );
            assert_eq!(l.application_aggregate, ["ba"]);
        }
    }

    /// Any other package without source stays out: it does not serve the dependency, which stays missing.
    #[test]
    fn another_source_archive_without_al_files_is_not_listed() {
        let dir = tempfile::tempdir().unwrap();
        let app_json = r#"{"id":"zz","name":"Zed","publisher":"P","version":"2.0.0.0","dependencies":[]}"#;
        let zip = Builder::new().add("app.json", app_json.as_bytes(), true).finish();
        std::fs::write(dir.path().join("Zed.Source.zip"), zip).unwrap();
        let l = load_dependencies(&Request {
            project: &project(&[("zz", "Zed", "1.0.0.0")]),
            workspace_apps: &[],
            installed: &[],
            search_dirs: &[dir.path().to_path_buf()],
            missing: MissingPolicy::Skip,
            source_build: None,
            application_implies_dependencies: true,
            lazy_sources: false,
        })
        .unwrap();
        assert!(l.apps.is_empty());
        assert!(
            matches!(l.skipped.as_slice(), [SelectError::Missing { dep, .. }] if dep.name == "Zed"),
            "{:?}",
            l.skipped
        );
    }
}
