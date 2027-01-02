//! Dependency apps for a run (ADR-013). A project's `.alpackages` is the first place looked up, then any `--deps`
//! directories, then the artifact cache of the chosen Microsoft build ([`load_with`]). A corpus run does not look in
//! the corpus tree's `.alpackages` (ADR-013 amendment of 2026-11-10, [`load_corpus`]): its Microsoft apps come only
//! from the build `oracle/oracle.toml` pins.
//!
//! Dependency apps for a corpus run (ADR-013). Entry points: `Dependencies`, `Provision`, `load`,
//! `load_with`. The platform layer alone (`--no-deps`, ADR-084): `load_platform`; every corpus run checks it has
//! `System.app` with `require_platform`.

use al_deps::artifact::{ArtifactUse, Fetch, HttpCdn, load_with_artifacts, pick_build};
use al_deps::build::BuildQuery;
use al_deps::load::{AppJson, Request, WorkspaceApp, load_dependencies, parse_app_json};
use al_deps::select::{MissingPolicy, SYSTEM_APPLICATION_APP_ID, SelectError};
use al_sema::workspace::AppSource;
use std::path::{Path, PathBuf};

/// Microsoft's Test Runner app (`TestFramework/TestRunner/Test Runner.Source.zip`).
pub const TEST_RUNNER_APP_ID: &str = al_builtins::moduleinfo::TEST_RUNNER_APP_ID;

pub struct Dependencies {
    /// Dependency apps in dependency order.
    pub apps: Vec<AppSource>,
    /// The manifest facts `ModuleInfo` reports for each (publisher and version).
    pub manifests: Vec<crate::runtime::Manifest>,
    /// `name version` of each, for the report.
    pub summary: Vec<String>,
    /// One line per app loaded, and one per problem, for the run's log.
    pub log: Vec<String>,
    /// The Microsoft build the feed was consulted for (Layer A), when some dependency was not
    /// in `.alpackages` or `--deps`. `None`: every dependency was found on disk.
    pub build: Option<ArtifactUse>,
    /// The ids the `Application` aggregate depends on (see [`Dependencies::add_implied_dependencies`]).
    pub application_aggregate: Vec<String>,
    /// Per app of `apps`: set when the package was read lazily (`load_project_with`), in which case
    /// the app's files hold no text yet.
    pub lazy: Vec<Option<al_sema::LazySource>>,
    /// Per app of `apps`: the package file or the app folder it was read from.
    pub paths: Vec<PathBuf>,
    /// The files read by a name an app folder's `app.json` declares, which may lie outside it
    /// (`al_deps::load::Loaded::named_reads`).
    pub named_reads: Vec<PathBuf>,
    /// The dependency apps that were skipped (no package with their source, or none at the declared version), as
    /// `` `Name` by Publisher ``.
    pub skipped: Vec<String>,
    /// The same skipped dependencies with their parts, for a machine-readable report (al-runner issue 7139).
    pub skipped_details: Vec<SkippedDependency>,
    /// The objects of the packages without AL source (ADR-013); [`Dependencies::extend_run`] gives them to a run's apps.
    pub unsourced: std::sync::Arc<al_ir::UnsourcedObjects>,
}

impl Dependencies {
    /// Whether the run is known to use the Microsoft apps of W1: the artifact of a build supplied them for W1, and the
    /// Base Application, when there is one, is of the platform part of that artifact (`<build>/apps` in the cache of
    /// al-runner, `<build>/platform` in an extracted one), which holds the apps of W1. A Base Application from a folder of
    /// packages, or from a country folder of the build, can be of any country, which its manifest does not say.
    pub fn w1_database(&self) -> bool {
        let Some(used) = self.build.as_ref().filter(|u| al_deps::artifact::is_w1(&u.country)) else {
            return false;
        };
        let build = used.build.to_string();
        let of_the_artifact = |path: &Path| {
            let mut after_the_build = path
                .components()
                .skip_while(|c| c.as_os_str() != build.as_str())
                .skip(1);
            (after_the_build.next()).is_some_and(|c| ["apps", "platform"].iter().any(|known| c.as_os_str() == *known))
        };
        (self.apps.iter().zip(&self.paths))
            .filter(|(app, _)| app.id.eq_ignore_ascii_case(al_ir::BASE_APPLICATION_APP_ID))
            .all(|(_, path)| of_the_artifact(path))
    }
}

/// The part of a cache key that the packages without AL source are: their lowering bakes the ids in. `None` when the
/// run has none, so such a key stays as it was.
pub fn unsourced_digest(unsourced: &al_ir::UnsourcedObjects) -> Option<String> {
    use sha2::{Digest, Sha256};
    (!unsourced.is_empty()).then(|| {
        let digest = Sha256::digest(serde_json::to_vec(unsourced).expect("strings and numbers serialize"));
        format!("unsourced {}", al_cache::digest::hex(&digest))
    })
}

/// One dependency app that was not loaded. `reason` is the full message of the resolver.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SkippedDependency {
    pub id: String,
    pub name: String,
    pub publisher: String,
    /// The declared version, a minimum. Empty when the entry is not about one declared app (a cycle or conflict).
    pub version: String,
    pub reason: String,
}

impl SkippedDependency {
    /// The `skippedDependencies` entry of the JSON outputs.
    pub fn json(&self) -> serde_json::Value {
        serde_json::json!({
            "id": self.id, "name": self.name, "publisher": self.publisher,
            "version": self.version, "reason": self.reason,
        })
    }
}

impl Dependencies {
    /// Appends the dependency apps' kinds and manifests to the workspace apps', and gives every app of the run the
    /// objects of the packages without AL source (`runtime::Manifest::unsourced`).
    pub fn extend_run(&self, kinds: &mut Vec<al_sema::AppKind>, manifests: &mut Vec<crate::runtime::Manifest>) {
        kinds.extend(self.apps.iter().map(|_| al_sema::AppKind::Dependency));
        manifests.extend(self.manifests.iter().cloned());
        for m in manifests {
            m.unsourced = self.unsourced.clone();
        }
    }

    /// Per dependency app (by app id), the reader of the layout files of its package or folder (read when a run asks for
    /// one: `al_vm` `report_layout_export`).
    pub fn layout_sources(&self) -> Vec<(String, al_ir::LayoutSourceRef)> {
        self.apps
            .iter()
            .zip(&self.paths)
            .map(|(app, path)| {
                let source = al_deps::lazy::PackageFiles::new(path.clone());
                (app.id.clone(), al_ir::LayoutSourceRef(std::sync::Arc::new(source)))
            })
            .collect()
    }

    /// Adds to `app` the dependencies its manifest `json` implies with a `platform` and/or `application` floor (`System`,
    /// `Application` and the apps `Application` propagates) and does not declare: the rule dependency packages follow
    /// with `implied` on in [`load_project`] (al-deps `Loaded::add_implied_dependencies`), for an app the caller builds
    /// from source.
    pub fn add_implied_dependencies(&self, app: &mut AppSource, json: &AppJson) {
        al_deps::load::Loaded {
            application_aggregate: self.application_aggregate.clone(),
            ..Default::default()
        }
        .add_implied_dependencies(
            &app.id,
            &mut app.dependencies,
            json.platform.is_some(),
            json.application.is_some(),
        );
    }

    /// The corpus apps (al-runner issue 10028): [`add_implied_dependencies`](Self::add_implied_dependencies) for each app
    /// of `apps` built from the app folder of the same position in `dirs`, only in the two forms the corpus measures:
    /// `platform` and `application` set and `dependencies` empty (corpus PR 1843, XApp P,
    /// tests/al-language-xapp-p/app.json), or declaring System Application and apps of `apps` only (login-session
    /// LoginC.al:330 and LoginE.al:360 name `GlobalTriggerManagement` of Base Application; real BC passes
    /// oracle/27/junit-login-session.xml T03_LoginCHolder). Every other corpus app keeps its declared dependencies, as before. Returns, per app of `apps`, the ids it added (empty: none), for
    /// `runtime::Manifest::implied_dependencies`: the run carries the assumption only when the compile used one of them
    /// (al-sema `workspace/implied_use.rs`).
    pub fn add_implied_to_folders(&self, apps: &mut [AppSource], dirs: &[PathBuf]) -> Result<Vec<Vec<String>>, String> {
        let mut implied = Vec::new();
        let ids: Vec<String> = apps.iter().map(|a| a.id.clone()).collect();
        for (app, dir) in apps.iter_mut().zip(dirs) {
            let json = app_json(dir)?;
            let declared = app.dependencies.len();
            let siblings_only = json.dependencies.iter().any(|d| d.id == SYSTEM_APPLICATION_APP_ID)
                && json
                    .dependencies
                    .iter()
                    .all(|d| d.id == SYSTEM_APPLICATION_APP_ID || ids.contains(&d.id));
            if json.platform.is_some() && json.application.is_some() && (json.dependencies.is_empty() || siblings_only)
            {
                self.add_implied_dependencies(app, &json);
            }
            implied.push(app.dependencies[declared..].to_vec());
        }
        Ok(implied)
    }
}

/// How a run may use Microsoft's artifact feed (ADR-013 Layer A).
pub struct Provision {
    /// `--cache-dir`; else the environment and the default (`al_deps::cache::cache_root_from_env`).
    pub cache_dir: Option<PathBuf>,
    /// False for `--no-download`.
    pub download: bool,
    pub query: BuildQuery,
    /// Extracted artifacts on disk (`~/.bcartifacts.cache/sandbox`), see
    /// [`al_deps::artifact::Fetch::local_artifacts`].
    pub local_artifacts: Option<PathBuf>,
    /// `--country` (lower case); empty or `w1`: the platform artifact's Microsoft apps (ADR-020 amendment).
    pub country: String,
}

impl Provision {
    fn fetch(&self) -> Fetch {
        Fetch {
            cache_root: al_deps::cache::cache_root_from_env(self.cache_dir.as_deref()),
            download: self.download,
            query: self.query.clone(),
            local_artifacts: self.local_artifacts.clone(),
            country: self.country.clone(),
        }
    }

    /// The build [`load_project_with`] takes the Microsoft apps from when no search folder holds them
    /// (`al_deps::artifact::pick_build`), asked before the dependencies are loaded. `None`: offline and nothing
    /// matches, or the feed cannot answer (the load reports that).
    pub fn build_before_load(&self) -> Option<al_deps::build::BuildId> {
        let fetch = self.fetch();
        let store = al_deps::cache::Store::new(&fetch.cache_root);
        pick_build(&store, &fetch, &HttpCdn::from_env(), &mut Vec::new())
            .ok()
            .flatten()
            .map(|p| p.selection.build)
    }
}

/// The `app.json` of the app folder `dir`.
pub fn app_json(dir: &Path) -> Result<AppJson, String> {
    let p = dir.join("app.json");
    let text = al_deps::load::read_text(&p)?;
    parse_app_json(&text).map_err(|e| format!("{}: {e}", p.display()))
}

/// The source folders of the apps the app in `app_dir` depends on that sit next to it (a folder of the same parent
/// holding an `app.json` whose id the app declares, directly or through another such folder), in dependency order:
/// each app after the apps it depends on, apps that do not depend on each other in the order the app declares them.
/// This is how the corpus's main app finds its corpus dependencies (the internals fixture and the cross-app fixtures),
/// which CI publishes before it in that order (corpus `.github/workflows/ci.yml`, `app_dirs`). A dependency with no
/// such folder (a Microsoft app) is not listed: [`load_with`] resolves it from packages.
pub fn corpus_source_dirs(app_dir: &Path) -> Result<Vec<PathBuf>, String> {
    let project = app_json(app_dir)?;
    let parent = app_dir.parent().unwrap_or(Path::new("."));
    let apps = neighbor_apps(parent, Some(app_dir))?;
    let roots: Vec<usize> = project
        .dependencies
        .iter()
        .filter_map(|d| apps.iter().position(|(_, j)| j.id.eq_ignore_ascii_case(&d.id)))
        .collect();
    in_dependency_order(&apps, &roots)
}

/// The corpus apps CI publishes before the app in `app_dir`, in that order: [`corpus_source_dirs`], and each app next to
/// it that it does not depend on whose dependencies are all among those (corpus cross-app fixture D, which depends on
/// fixture A only), right after the last of them it depends on; two such apps at one place in folder-name order. Corpus
/// `.github/workflows/ci.yml` `app_dirs` publishes fixture, A, D, B, C, then the main app. An app that depends on the
/// main app (another suite's test app) or on any other app is not published with them. An app with no dependency (XApp N) is published last, with the apps that depend only on it (XApp T), as CI does.
pub fn corpus_publish_dirs(app_dir: &Path) -> Result<Vec<PathBuf>, String> {
    corpus_publish_dirs_without(app_dir, &[])
}

/// [`corpus_publish_dirs`] without the folders in `suites` (the apps that run as test suites of their own, which are
/// not published with the main app's environment).
pub fn corpus_publish_dirs_without(app_dir: &Path, suites: &[PathBuf]) -> Result<Vec<PathBuf>, String> {
    let suites: Vec<PathBuf> = suites
        .iter()
        .map(|d| d.canonicalize().unwrap_or_else(|_| d.clone()))
        .collect();
    let mut dirs = corpus_source_dirs(app_dir)?;
    let parent = app_dir.parent().unwrap_or(Path::new("."));
    let apps = neighbor_apps(parent, Some(app_dir))?;
    // The apps of `apps` left, in folder-name order. One that depends on no app at all goes last; one whose dependencies
    // are all loaded already goes right after the last of them (after earlier ones added there). Repeated until no app
    // fits, so an app that depends on an added one comes after it.
    let main_id = app_json(app_dir)?.id;
    let id_of = |dir: &PathBuf| apps.iter().find(|(p, _)| p == dir).map(|(_, j)| j.id.clone());
    let mut added: Vec<PathBuf> = Vec::new();
    // The first rounds leave out the apps that depend on Microsoft's apps; the rounds after them place those last.
    for late in [false, true] {
        loop {
            let mut progress = false;
            for (dir, json) in &apps {
                if dirs.contains(dir) || suites.contains(&dir.canonicalize().unwrap_or_else(|_| dir.clone())) {
                    continue;
                }
                let ids: Vec<Option<String>> = dirs.iter().map(&id_of).collect();
                // A dependency that no folder of `parent` holds and that is not the main app is Microsoft's: a package.
                let is_package = |id: &str| {
                    !main_id.eq_ignore_ascii_case(id) && !apps.iter().any(|(_, j)| j.id.eq_ignore_ascii_case(id))
                };
                let at: Option<Vec<usize>> = json
                    .dependencies
                    .iter()
                    .filter(|d| !is_package(&d.id))
                    .map(|d| {
                        ids.iter()
                            .position(|i| i.as_ref().is_some_and(|i| i.eq_ignore_ascii_case(&d.id)))
                    })
                    .collect();
                let Some(at) = at else { continue };
                let on_packages = json.dependencies.iter().any(|d| is_package(&d.id));
                if on_packages && (at.is_empty() || !late) {
                    continue;
                }
                let pos = match at.into_iter().max() {
                    None => dirs.len(),
                    // The apps of a corpus fixture folder that also depend on Microsoft's apps (XApp M, F, Q, R: XApp A and the
                    // two) come last, as CI publishes them (corpus `.github/workflows/ci.yml`, `app_dirs`: after N and T).
                    Some(_) if on_packages => dirs.len(),
                    Some(last) => {
                        let mut pos = last + 1;
                        while dirs.get(pos).is_some_and(|d| added.contains(d)) {
                            pos += 1;
                        }
                        pos
                    }
                };
                dirs.insert(pos, dir.clone());
                added.push(dir.clone());
                progress = true;
            }
            if !progress {
                break;
            }
        }
    }
    Ok(dirs)
}

/// The source folders in `tests_dir` of the apps named `names` (the `name` of their `app.json`, any case) and of the
/// apps there they depend on, in the order of [`corpus_source_dirs`]. A name no folder holds is left out (a Microsoft
/// app). For the must-not-compile cases' `@depends` (corpus `tests/must-not-compile/README.md`).
pub fn corpus_apps_named(tests_dir: &Path, names: &[String]) -> Result<Vec<PathBuf>, String> {
    let apps = neighbor_apps(tests_dir, None)?;
    let roots: Vec<usize> = names
        .iter()
        .filter_map(|n| apps.iter().position(|(_, j)| j.name.eq_ignore_ascii_case(n.trim())))
        .collect();
    in_dependency_order(&apps, &roots)
}

/// The folders of `parent` that hold an `app.json` (other than `exclude`), sorted by folder name, one per app id (the
/// first by name wins, so a duplicate id resolves the same way on every machine). A folder whose `app.json` does not
/// parse is no app here.
fn neighbor_apps(parent: &Path, exclude: Option<&Path>) -> Result<Vec<(PathBuf, AppJson)>, String> {
    let own = exclude.and_then(|e| e.canonicalize().ok());
    let mut entries: Vec<PathBuf> = std::fs::read_dir(parent)
        .map_err(|e| format!("{}: {e}", parent.display()))?
        .filter_map(|e| e.ok().map(|e| e.path()))
        .filter(|p| p.join("app.json").is_file())
        .filter(|p| own.is_none() || p.canonicalize().ok() != own)
        .collect();
    entries.sort();
    let mut apps: Vec<(PathBuf, AppJson)> = Vec::new();
    for dir in entries {
        let Ok(json) = app_json(&dir) else { continue };
        if !apps.iter().any(|(_, j)| j.id.eq_ignore_ascii_case(&json.id)) {
            apps.push((dir, json));
        }
    }
    Ok(apps)
}

/// `roots` and the apps of `apps` they depend on, each after the apps it depends on. Of the apps that may come next, a root
/// goes by its place in `roots`, before the apps that are no root, and those go in the order a depth-first walk over the
/// declared dependencies finds them: an app that depends on apps declared after it does not pull them in front of a root
/// declared before them (corpus main app `dependencies`: the support app, which depends on XApp A and C, is declared
/// first and is published last, after the internals fixture and XApp A, B, C, D, as ci.yml `app_dirs` publishes them: corpus master 8e11705c23 `.github/workflows/ci.yml:540`, pin 600cb7324e `ci.yml:407` for the apps
/// it has). At the pin the main app has no support app, and both orders give the same result.
fn in_dependency_order(apps: &[(PathBuf, AppJson)], roots: &[usize]) -> Result<Vec<PathBuf>, String> {
    fn needs(apps: &[(PathBuf, AppJson)], at: usize) -> Vec<usize> {
        let deps = &apps[at].1.dependencies;
        deps.iter()
            .filter_map(|d| apps.iter().position(|(_, j)| j.id.eq_ignore_ascii_case(&d.id)))
            .collect()
    }
    // The apps to place, in the order the walk finds them, with the place in `roots` of the root whose walk found them.
    fn walk(apps: &[(PathBuf, AppJson)], at: usize, from: usize, found: &mut Vec<(usize, usize)>) {
        if !found.iter().any(|f| f.0 == at) {
            found.push((at, from));
            for d in needs(apps, at) {
                walk(apps, d, from, found);
            }
        }
    }
    let mut found: Vec<(usize, usize)> = Vec::new();
    for (place, &r) in roots.iter().enumerate() {
        walk(apps, r, place, &mut found);
    }
    // A root goes by its own place in `roots`; an app that is no root goes where the root that needs it first goes, so
    // its dependencies come in the order of a depth-first walk (the old order where no app is declared before its dependency).
    let place = |at: usize| {
        let found_at = found.iter().position(|f| f.0 == at);
        let from = found.iter().find(|f| f.0 == at).map_or(usize::MAX, |f| f.1);
        (roots.iter().position(|&r| r == at).unwrap_or(from), found_at)
    };
    let found: Vec<usize> = found.iter().map(|f| f.0).collect();
    let mut order: Vec<usize> = Vec::new();
    while let Some(next) = found
        .iter()
        .copied()
        .filter(|a| !order.contains(a))
        .filter(|&a| {
            needs(apps, a)
                .iter()
                .all(|d| *d == a || !found.contains(d) || order.contains(d))
        })
        .min_by_key(|&a| place(a))
    {
        order.push(next);
    }
    if let Some(&stuck) = found.iter().find(|a| !order.contains(a)) {
        return Err(format!("{}: dependency cycle", apps[stuck].0.display()));
    }
    Ok(order.into_iter().map(|i| apps[i].0.clone()).collect())
}

/// Resolves and reads the dependencies of the project in `app_dir`: its own `.alpackages` first, then `extra_dirs`
/// (`--deps`). Apps in `source_dirs` are built from source by the caller and satisfy their own dependents.
///
/// A dependency no package supplies is skipped and logged, not an error: the objects it would supply stay unresolved
/// and are refused. With `Some(provision)` such a dependency is downloaded from Microsoft's artifact feed; with
/// `download: false` it is taken from the artifact cache or skipped and logged. A feed that does not answer is an
/// error: a run that expected an app must not quietly lose it.
pub fn load_with(
    app_dir: &Path,
    source_dirs: &[PathBuf],
    extra_dirs: &[PathBuf],
    provision: Option<&Provision>,
) -> Result<Dependencies, String> {
    let mut search_dirs = vec![app_dir.join(".alpackages")];
    search_dirs.extend(extra_dirs.iter().cloned());
    load_app_dir(app_dir, source_dirs, &search_dirs, provision, &[])
}

/// The dependencies of the corpus app in `app_dir`, for a corpus run and for everything else that reads the corpus
/// with Microsoft's apps (the coverage maps, the golden files).
///
/// ADR-013 amendment of 2026-11-10 (owner): the corpus tree's `.alpackages` is not searched. The only places are
/// `extra_dirs` (`--deps`) and the artifact cache of the build `provision` asks for, which is the build
/// `oracle/oracle.toml` pins. So a local run and CI load the same Microsoft apps, and a package someone staged into
/// the corpus checkout (compile symbols for the AL compiler) changes no result.
///
/// The environment also has `extra` installed, given as (id, name): apps the corpus CI installs for a test app although
/// no app declares them (oracle.toml `extra_apps`, corpus `.github/workflows/ci.yml` job test-testlibraries). They are
/// looked up by id like declared dependencies of the app in `app_dir`, with their own dependencies; one that is not
/// found is skipped and reported like a missing dependency. As for the Test Runner app (`with_test_environment`),
/// loading them does not make them visible to an app that does not declare them.
pub fn load_corpus(
    app_dir: &Path,
    source_dirs: &[PathBuf],
    extra_dirs: &[PathBuf],
    provision: Option<&Provision>,
    extra: &[(String, String)],
) -> Result<Dependencies, String> {
    load_app_dir(app_dir, source_dirs, extra_dirs, provision, extra)
}

/// The dependencies of the app in `app_dir` and of the `extra` apps of its environment, from the search list `search`
/// and then the artifact feed of `provision`.
fn load_app_dir(
    app_dir: &Path,
    source_dirs: &[PathBuf],
    search: &[PathBuf],
    provision: Option<&Provision>,
    extra: &[(String, String)],
) -> Result<Dependencies, String> {
    let mut project = app_json(app_dir)?;
    // ADR-084 decision 2: `System` is a required root of every corpus run, with or without a `platform` floor in
    // `app_json`. Required, not the resolver's optional implicit root (`al_deps::select`): the artifact feed and cache
    // are asked for a required Microsoft app even when no other one needs a build. The run checks it came
    // (`require_platform`).
    if !project
        .dependencies
        .iter()
        .any(|d| d.id.eq_ignore_ascii_case(al_deps::select::SYSTEM_APP_ID))
    {
        project
            .dependencies
            .push(system_dependency(project.platform.unwrap_or_default()));
    }
    for (id, name) in extra {
        if !project.dependencies.iter().any(|d| d.id.eq_ignore_ascii_case(id)) {
            project.dependencies.push(al_deps::select::DepDecl {
                id: id.clone(),
                name: name.clone(),
                publisher: "Microsoft".into(),
                min: Default::default(),
                optional: false,
            });
        }
    }
    let mut workspace_apps = Vec::new();
    for d in source_dirs {
        workspace_apps.push(WorkspaceApp {
            json: app_json(d)?,
            origin: format!("source {}", d.display()),
        });
    }
    // A dependency package with an `application` floor sees the `Application` aggregate and what it depends on, as
    // alc compiles it (`a_dependency_package_with_an_application_floor_sees_the_application`: Tests-TestLibraries
    // names Base Application's `Notification Context` without declaring Base Application). The corpus apps declare
    // their own dependencies; the flag changes only what the packages see.
    load_project(&project, &workspace_apps, search, provision, None, true)
}

/// `project` with the apps BC's test environment has installed although no test app declares them: Microsoft's Test
/// Runner app, whose codeunits run every test (corpus:"LT BA TP Env"/BaTpEnv_InstalledFrameworkCodeunits: AllObj has
/// 130450-130455 on BC 27, 28 and 29; Microsoft's own recipe builds it with the test apps, BCApps
/// `build/projects/Apps W1/.AL-Go/settings.json:120`). It is an optional root, looked up like a declared dependency (the
/// project's packages, `--deps`, the artifact feed when a build is chosen anyway); a run that finds no package for it
/// goes on without it. Loading it does not make it visible: an app sees only what it declares (`al_sema::workspace`).
/// The other apps of the environment are not pinned (Tests-TestLibraries and Prevent Metadata Updates are absent from
/// the corpus environment, corpus:"LT BA TP Env"/BaTpEnv_InstalledFrameworkCodeunits), so nothing else is added.
fn with_test_environment(project: &AppJson, workspace_apps: &[WorkspaceApp]) -> AppJson {
    let mut project = project.clone();
    let known = |id: &str| id.eq_ignore_ascii_case(TEST_RUNNER_APP_ID);
    let declared = known(&project.id)
        || project.dependencies.iter().any(|d| known(&d.id))
        || workspace_apps.iter().any(|w| known(&w.json.id));
    if !declared {
        project.dependencies.push(al_deps::select::DepDecl {
            id: TEST_RUNNER_APP_ID.into(),
            name: "Test Runner".into(),
            publisher: "Microsoft".into(),
            min: Default::default(),
            optional: true,
        });
    }
    project
}

/// Resolves and reads the dependencies of `project`. `workspace_apps` are built from source by the
/// caller and satisfy their own dependents. `search` is the package search list in order: each
/// entry a directory of packages, a package file or an app folder (`al_deps::load::scan_path`).
/// `source_build` is an exact build that fills Microsoft's build variables in source archives and
/// folders that no record or path names a build for. `implied` makes an app with an `application`
/// or `platform` floor depend on `Application` and `System` without declaring them.
pub fn load_project(
    project: &AppJson,
    workspace_apps: &[WorkspaceApp],
    search: &[PathBuf],
    provision: Option<&Provision>,
    source_build: Option<&str>,
    implied: bool,
) -> Result<Dependencies, String> {
    load_project_with(project, workspace_apps, search, provision, source_build, implied, false)
}

/// [`load_project`] where, with `lazy_sources`, the text of a package's files is left unread
/// (`Dependencies::lazy`). The caller must read it (`LazySource::fill`) or hand the apps to a run that
/// knows (`RunOptions::lazy`); a file of such an app holds an empty text until then.
pub fn load_project_with(
    project: &AppJson,
    workspace_apps: &[WorkspaceApp],
    search: &[PathBuf],
    provision: Option<&Provision>,
    source_build: Option<&str>,
    implied: bool,
    lazy_sources: bool,
) -> Result<Dependencies, String> {
    let project = &with_test_environment(project, workspace_apps);
    read_dependencies(
        &Request {
            project,
            workspace_apps,
            search_dirs: search,
            missing: MissingPolicy::Skip,
            source_build,
            application_implies_dependencies: implied,
            lazy_sources,
        },
        provision,
    )
}

/// The platform layer alone (ADR-084 decision 2): Microsoft's `System.app`, which declares the system tables, platform
/// enums, interfaces and event publishers that BC has with no app installed. `--no-deps` drops every app layer but
/// this one. `System` is a required dependency here, so a cache miss is filled from the feed like the `System` of a full
/// run (`provision` with `download: false` is cache only). No package folder is searched: the schema comes from the
/// `System.app` of the build `provision` picks, never from another build (ADR-084 section 3). No Test Runner app: it is
/// an app layer (`with_test_environment`). The caller checks the result with [`require_platform`].
pub fn load_platform(provision: Option<&Provision>) -> Result<Dependencies, String> {
    let project = AppJson {
        id: "platform-layer".into(),
        name: "platform layer".into(),
        publisher: String::new(),
        version: Default::default(),
        platform: None,
        application: None,
        dependencies: vec![system_dependency(Default::default())],
    };
    read_dependencies(
        &Request {
            project: &project,
            workspace_apps: &[],
            search_dirs: &[],
            missing: MissingPolicy::Skip,
            source_build: None,
            application_implies_dependencies: false,
            lazy_sources: false,
        },
        provision,
    )
}

/// A required dependency on Microsoft's `System` app of version `min` or later (ADR-084 decision 2: a required root of
/// every corpus run, `load_app_dir` and `load_platform`).
fn system_dependency(min: al_deps::version::Version) -> al_deps::select::DepDecl {
    al_deps::select::DepDecl {
        id: al_deps::select::SYSTEM_APP_ID.into(),
        name: "System".into(),
        publisher: "Microsoft".into(),
        min,
        optional: false,
    }
}

/// ADR-084 decision 2 (owner, 2026-12-01): every run has the platform layer. A run whose dependencies hold no
/// `System.app` stops here with an error naming the file, in every mode (full, `--deps`, `--no-deps`); it never runs
/// without the platform.
pub fn require_platform(deps: &Dependencies) -> Result<(), String> {
    let system = al_deps::select::SYSTEM_APP_ID;
    if deps.apps.iter().any(|a| a.id.eq_ignore_ascii_case(system)) {
        return Ok(());
    }
    let why = deps
        .log
        .iter()
        .filter(|l| l.contains(system))
        .cloned()
        .collect::<Vec<_>>()
        .join("; ");
    Err(format!(
        "the platform layer is missing: no `System.app` (Microsoft's platform symbols, app id {system}) was found{}; \
         fill the artifact cache with `al-test-cli --root . --bc-version <major> --fetch-deps`",
        if why.is_empty() {
            String::new()
        } else {
            format!(" ({why})")
        }
    ))
}

/// Resolves `req` (through Microsoft's artifact feed with `provision`) and reads the chosen apps.
fn read_dependencies(req: &Request<'_>, provision: Option<&Provision>) -> Result<Dependencies, String> {
    let mut log = Vec::new();
    let (loaded, build) = match provision {
        None => (load_dependencies(req)?, None),
        Some(p) => {
            let got = load_with_artifacts(req, &p.fetch(), &HttpCdn::from_env()).map_err(|e| {
                format!("{e}\n(pass --no-download to run without the dependency apps the artifact feed would supply)")
            })?;
            log.extend(got.log);
            (got.loaded, got.artifact)
        }
    };
    // The Test Runner app is the environment's, not the project's: no package for it is not a problem of the
    // project's dependencies, only a line for the verbose log.
    log.extend(loaded.notes.iter().map(|n| {
        if n.starts_with("optional dependency `Test Runner` ") {
            "test environment: Microsoft's Test Runner app was not found; AllObj reads of its codeunits are refused"
                .into()
        } else {
            format!("dependency note: {n}")
        }
    }));
    let mut skipped = Vec::new();
    let mut skipped_details = Vec::new();
    for s in &loaded.skipped {
        log.push(format!("dependency skipped: {s}"));
        let dep = match s {
            SelectError::Missing { dep, .. } | SelectError::BelowMinimum { dep, .. } => Some(dep),
            _ => None,
        };
        match dep {
            Some(dep) => skipped.push(format!("`{}` by {}", dep.name, dep.publisher)),
            None => skipped.push(s.to_string()),
        }
        skipped_details.push(SkippedDependency {
            id: dep.map(|d| d.id.clone()).unwrap_or_default(),
            name: dep.map(|d| d.name.clone()).unwrap_or_default(),
            publisher: dep.map(|d| d.publisher.clone()).unwrap_or_default(),
            version: dep.map(|d| d.min.to_string()).unwrap_or_default(),
            reason: s.to_string(),
        });
    }
    let mut apps = Vec::new();
    let mut summary = Vec::new();
    let mut manifests = Vec::new();
    let mut lazy = Vec::new();
    let mut paths = Vec::new();
    let application_aggregate = loaded.application_aggregate.clone();
    for mut d in loaded.apps {
        let files = d.app.files.len();
        log.push(format!(
            "dependency: {} {} ({files} files) from {}",
            d.app.name,
            d.version,
            d.path.display()
        ));
        manifests.push(crate::runtime::Manifest {
            unsourced: Default::default(),
            publisher: d.publisher.clone(),
            version: d.version.to_string(),
            resources: std::mem::take(&mut d.resources),
            include_source: false,
            // Not read from the package.
            target: String::new(),
            logo: d.logo.take(),
            description: Some(d.description.clone()),
            layout_files: Vec::new(),
            id_ranges: Vec::new(),
            symbols: d.preprocessor_symbols.clone(),
            translations: d.translations,
            // NavApp.LoadPackageData in its install code reads the data files of an app folder; a package's are not
            // read and its load stays refused (al-vm `package_data`, al-runner issue 6649).
            package_data: d.package_data,
            package_data_files: std::mem::take(&mut d.package_data_files),
            web_services: al_deps::load::web_services_xml(&d.path),
            // A dependency package gets its implied dependencies from al-deps; only a corpus app folder names them.
            implied_dependencies: Vec::new(),
            propagate_dependencies: None,
            listed_dependencies: Some(d.listed_dependencies.clone()),
            translation_files: Vec::new(),
            // Read on demand: Base Application's translation files are tens of MB each (ADR-053 step 2).
            translation_source: d.translations.then(|| {
                al_ir::TranslationSourceRef(std::sync::Arc::new(al_deps::lazy::PackageTranslations::new(
                    d.path.clone(),
                )))
            }),
            runtime: None,
            app_json_keys: Vec::new(),
            internals_visible_to: std::mem::take(&mut d.internals_visible_to),
        });
        summary.push(format!("{} {}", d.app.name, d.version));
        lazy.push(d.lazy);
        paths.push(d.path);
        apps.push(d.app);
    }
    Ok(Dependencies {
        apps,
        manifests,
        summary,
        log,
        build,
        application_aggregate,
        lazy,
        paths,
        named_reads: loaded.named_reads,
        skipped,
        skipped_details,
        unsourced: std::sync::Arc::new(loaded.unsourced),
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn app_folder(root: &Path, name: &str, json: &str, files: &[(&str, &str)]) -> PathBuf {
        let dir = root.join(name);
        std::fs::create_dir_all(&dir).unwrap();
        std::fs::write(dir.join("app.json"), json).unwrap();
        for (f, text) in files {
            std::fs::write(dir.join(f), text).unwrap();
        }
        dir
    }

    fn json(id: &str, deps: &[&str]) -> String {
        let deps: Vec<String> = deps
            .iter()
            .map(|d| format!(r#"{{"id":"{d}","name":"{d}","publisher":"X","version":"1.0.0.0"}}"#))
            .collect();
        format!(
            r#"{{"id":"{id}","name":"{id}","publisher":"X","version":"1.0.0.0","dependencies":[{}]}}"#,
            deps.join(",")
        )
    }

    /// The corpus's main app depends on other corpus apps (the fixture, and cross-app fixtures A, B, C where B depends
    /// on the fixture and A, C on A and B). They are the folders next to it whose app id the main app declares, directly
    /// or through another of them; a Microsoft dependency is not a folder there. Dependencies come before their
    /// dependents, and apps that do not depend on each other keep the order the main app declares them in.
    #[test]
    fn the_corpus_apps_a_corpus_app_depends_on_come_in_dependency_order() {
        let tmp = tempfile::tempdir().unwrap();
        let t = tmp.path();
        app_folder(t, "fixture", &json("f", &[]), &[]);
        app_folder(t, "xapp-a", &json("a", &[]), &[]);
        app_folder(t, "xapp-b", &json("b", &["f", "a"]), &[]);
        app_folder(t, "xapp-c", &json("c", &["a", "b"]), &[]);
        app_folder(t, "unrelated", &json("u", &[]), &[]);
        // Declared in an order that is not a dependency order: C before B.
        let main = app_folder(t, "main", &json("m", &["f", "c", "b", "a", "ms-system"]), &[]);
        let dirs = corpus_source_dirs(&main).unwrap();
        let names: Vec<String> = dirs
            .iter()
            .map(|d| d.file_name().unwrap().to_string_lossy().into_owned())
            .collect();
        assert_eq!(names, ["fixture", "xapp-a", "xapp-b", "xapp-c"]);
        // An app declared only through another corpus app is included too (C declares A before B, B the fixture).
        let only_c = app_folder(t, "main2", &json("m2", &["c"]), &[]);
        let names: Vec<String> = corpus_source_dirs(&only_c)
            .unwrap()
            .iter()
            .map(|d| d.file_name().unwrap().to_string_lossy().into_owned())
            .collect();
        assert_eq!(names, ["xapp-a", "fixture", "xapp-b", "xapp-c"]);
        // An app declared first that depends on apps declared after it (the support app: on A and C) comes after them,
        // and does not move A in front of the fixture, which is declared before A (ci.yml `app_dirs`: fixture, A, B, C, support).
        app_folder(t, "support", &json("s", &["a", "c"]), &[]);
        let support_first = app_folder(t, "main3", &json("m3", &["s", "f", "a", "b", "c"]), &[]);
        let names: Vec<String> = corpus_source_dirs(&support_first)
            .unwrap()
            .iter()
            .map(|d| d.file_name().unwrap().to_string_lossy().into_owned())
            .collect();
        assert_eq!(names, ["fixture", "xapp-a", "xapp-b", "xapp-c", "support"]);
        // The dependency of an earlier root that is no root itself (`x`) comes right before it, ahead of the later root.
        app_folder(t, "x", &json("x", &[]), &[]);
        app_folder(t, "needs-x", &json("nx", &["x"]), &[]);
        app_folder(t, "later", &json("l", &[]), &[]);
        let via_x = app_folder(t, "main4", &json("m4", &["nx", "l"]), &[]);
        let names: Vec<String> = corpus_source_dirs(&via_x)
            .unwrap()
            .iter()
            .map(|d| d.file_name().unwrap().to_string_lossy().into_owned())
            .collect();
        assert_eq!(names, ["x", "needs-x", "later"]);
    }

    /// Corpus CI also publishes a cross-app fixture the main app does not depend on (corpus `.github/workflows/ci.yml`,
    /// `app_dirs`: fixture, A, D, B, C, then the main app; D depends on A only). It goes right after the last corpus app
    /// it depends on. An app with no dependency at all (XApp N) goes last, and an app that depends only on such an app
    /// (XApp T) after it: CI publishes both after C, and the subscriber-order probe needs them
    /// (corpus:"LT TT Subscriber Order Tests"/SubscriberOrder_CompanyOnAfterModifyEvent_TwoTopLevelApps, `N;A;M;T;`). An app that depends on the main app (a
    /// suite's test app) or on an app that is left out is not one of them; one that depends only on a loaded app (`on-d`, on D)
    /// follows it. One that depends on a loaded app and on Microsoft's apps (`mixed`: XApp M, F, Q and R, which CI publishes
    /// after N and T, and the cells of corpus:"LT XRM Apps Tests"/Insert_True_XAOrder_SixApps need M and F) goes last; one
    /// that depends on Microsoft's apps only (`runner-only`) is not one of them.
    #[test]
    fn a_fixture_app_outside_the_main_apps_dependencies_is_published_after_its_own() {
        let tmp = tempfile::tempdir().unwrap();
        let t = tmp.path();
        app_folder(t, "fixture", &json("f", &[]), &[]);
        app_folder(t, "xapp-a", &json("a", &[]), &[]);
        app_folder(t, "xapp-b", &json("b", &["f", "a"]), &[]);
        app_folder(t, "xapp-c", &json("c", &["a", "b"]), &[]);
        app_folder(t, "xapp-d", &json("d", &["a"]), &[]);
        app_folder(t, "xapp-n", &json("n", &[]), &[]);
        app_folder(t, "xapp-t", &json("t", &["n"]), &[]);
        app_folder(t, "runner-only", &json("r", &["ms-test-runner"]), &[]);
        app_folder(t, "onprem", &json("o", &["m"]), &[]);
        app_folder(t, "on-d", &json("e", &["d"]), &[]);
        app_folder(t, "mixed", &json("x", &["a", "ms-system"]), &[]);
        let main = app_folder(t, "main", &json("m", &["f", "a", "b", "c", "ms-system"]), &[]);
        let names: Vec<String> = corpus_publish_dirs(&main)
            .unwrap()
            .iter()
            .map(|d| d.file_name().unwrap().to_string_lossy().into_owned())
            .collect();
        assert_eq!(
            names,
            [
                "fixture", "xapp-a", "xapp-d", "on-d", "xapp-b", "xapp-c", "xapp-n", "xapp-t", "mixed"
            ]
        );
    }

    /// A dependency-free app next to the main app that runs as a suite of its own is not published with the main app.
    #[test]
    fn a_suite_app_without_dependencies_is_not_published_with_the_main_app() {
        let tmp = tempfile::tempdir().unwrap();
        let t = tmp.path();
        let suite = app_folder(t, "suite", &json("s", &[]), &[]);
        let main = app_folder(t, "main", &json("m", &[]), &[]);
        assert_eq!(corpus_publish_dirs(&main).unwrap(), vec![suite.clone()]);
        assert!(corpus_publish_dirs_without(&main, &[suite]).unwrap().is_empty());
    }

    /// BC's test environment has Microsoft's Test Runner app installed although no test app declares it
    /// (corpus:"LT BA TP Env"/BaTpEnv_InstalledFrameworkCodeunits: AllObj has codeunits 130450-130455). The run loads it
    /// from the same search list as the declared dependencies.
    #[test]
    fn the_test_runner_app_is_loaded_although_the_project_does_not_declare_it() {
        let tmp = tempfile::tempdir().unwrap();
        let runner = app_folder(
            tmp.path(),
            "TestRunner",
            &format!(
                r#"{{"id":"{TEST_RUNNER_APP_ID}","name":"Test Runner","publisher":"Microsoft","version":"27.5.1.2","dependencies":[]}}"#
            ),
            &[("Mgt.Codeunit.al", "codeunit 130454 \"Test Runner - Mgt\" { }")],
        );
        let project =
            parse_app_json(r#"{"id":"p","name":"P","publisher":"Me","version":"1.0.0.0","dependencies":[]}"#).unwrap();
        let deps = load_project(&project, &[], &[runner], None, None, false).unwrap();
        assert_eq!(deps.summary, ["Test Runner 27.5.1.2"], "{:?}", deps.log);
    }

    /// An app that declares the Test Runner (or is it) gets it once, as before.
    #[test]
    fn a_project_that_declares_the_test_runner_gets_it_once() {
        let tmp = tempfile::tempdir().unwrap();
        let runner = app_folder(
            tmp.path(),
            "TestRunner",
            &format!(
                r#"{{"id":"{TEST_RUNNER_APP_ID}","name":"Test Runner","publisher":"Microsoft","version":"27.5.1.2","dependencies":[]}}"#
            ),
            &[("Mgt.Codeunit.al", "codeunit 130454 \"Test Runner - Mgt\" { }")],
        );
        let project = parse_app_json(&format!(
            r#"{{"id":"p","name":"P","publisher":"Me","version":"1.0.0.0","dependencies":[{{"id":"{TEST_RUNNER_APP_ID}","name":"Test Runner","publisher":"Microsoft","version":"27.0.0.0"}}]}}"#
        ))
        .unwrap();
        let deps = load_project(&project, &[], &[runner], None, None, false).unwrap();
        assert_eq!(deps.summary, ["Test Runner 27.5.1.2"], "{:?}", deps.log);
    }

    /// A Microsoft dependency package with an `application` floor and no declared Base Application sees the
    /// `Application` aggregate and what it depends on, as alc compiles it: Tests-TestLibraries 29.0
    /// (`ResetStateBeforeTestRun.Codeunit.al:12`, table `Notification Context` of Base Application) declares only
    /// System Application Test Library, Permissions Mock and Application Test Library, and has `application`
    /// 29.0.0.0. It compiles in Microsoft's builds and runs before every test of the corpus testlibraries suite.
    #[test]
    fn a_dependency_package_with_an_application_floor_sees_the_application() {
        let tmp = tempfile::tempdir().unwrap();
        let lib = app_folder(
            tmp.path(),
            "Lib",
            r#"{"id":"lib","name":"Lib","publisher":"Microsoft","version":"29.0.0.0","application":"29.0.0.0","platform":"29.0.0.0","dependencies":[]}"#,
            &[("Lib.Codeunit.al", "codeunit 130301 \"Lib\" { }")],
        );
        let project = tmp.path().join("project");
        std::fs::create_dir_all(&project).unwrap();
        std::fs::write(project.join("app.json"), json("p", &[])).unwrap();
        let deps = load_corpus(&project, &[], &[lib], None, &[("lib".into(), "Lib".into())]).unwrap();
        let app = deps.apps.iter().find(|a| a.id == "lib").expect("lib loaded");
        assert!(
            app.dependencies
                .iter()
                .any(|d| d.eq_ignore_ascii_case(al_deps::select::APPLICATION_APP_ID)),
            "{:?}",
            app.dependencies
        );
    }

    /// al-runner issue 10028, assumption `application-floor-implies-dependencies`: a corpus app folder sees what its floors
    /// imply only in the form corpus PR 1843 measures (`platform` and `application` set, no dependencies), and the run
    /// carries the id. Every other form keeps main's dependencies. An app the caller builds itself (al-runner) gets the
    /// implied dependencies in every form, as on main, and no id.
    #[test]
    fn a_corpus_app_sees_through_its_application_floor_only_in_the_measured_form() {
        let tmp = tempfile::tempdir().unwrap();
        let project = tmp.path().join("project");
        std::fs::create_dir_all(&project).unwrap();
        std::fs::write(project.join("app.json"), json("main", &[])).unwrap();
        let mut deps = load_corpus(&project, &[], &[], None, &[]).unwrap();
        deps.application_aggregate = vec!["sysapp".into(), "base".into()];
        let app = al_deps::select::APPLICATION_APP_ID;
        let sys = al_deps::select::SYSTEM_APP_ID;
        let floors = [
            (
                "measured",
                r#""platform":"29.0.0.0","application":"29.0.0.0","dependencies":[]"#,
            ),
            (
                "declared",
                r#""platform":"29.0.0.0","application":"29.0.0.0","dependencies":[{"id":"sysapp","name":"S","publisher":"X","version":"1.0.0.0"}]"#,
            ),
            (
                "siblings",
                r#""platform":"29.0.0.0","application":"29.0.0.0","dependencies":[{"id":"63ca2fa4-4f03-4f2b-a480-172fef340d3f","name":"System Application","publisher":"X","version":"1.0.0.0"},{"id":"measured","name":"measured","publisher":"X","version":"1.0.0.0"}]"#,
            ),
            (
                "foreign",
                r#""platform":"29.0.0.0","application":"29.0.0.0","dependencies":[{"id":"63ca2fa4-4f03-4f2b-a480-172fef340d3f","name":"System Application","publisher":"X","version":"1.0.0.0"},{"id":"elsewhere","name":"elsewhere","publisher":"X","version":"1.0.0.0"}]"#,
            ),
            ("no-platform", r#""application":"29.0.0.0","dependencies":[]"#),
            ("platform-only", r#""platform":"29.0.0.0","dependencies":[]"#),
        ];
        let mut dirs = Vec::new();
        let mut apps = Vec::new();
        for (name, rest) in floors {
            let text = format!(r#"{{"id":"{name}","name":"{name}","publisher":"X","version":"1.0.0.0",{rest}}}"#);
            dirs.push(app_folder(tmp.path(), name, &text, &[]));
            let declared = app_json(dirs.last().unwrap())
                .unwrap()
                .dependencies
                .iter()
                .map(|d| d.id.clone())
                .collect();
            apps.push(AppSource {
                id: name.into(),
                name: name.into(),
                dependencies: declared,
                files: Vec::new(),
            });
        }
        let main = apps.clone();
        let implied = deps.add_implied_to_folders(&mut apps, &dirs).unwrap();
        assert_eq!(implied[0], [app, "sysapp", "base", sys]);
        // "siblings": System Application and an app of the workspace (login-session LoginC.al:330, LoginE.al:360).
        assert_eq!(implied[2], [app, "sysapp", "base", sys]);
        assert!(
            implied[1].is_empty() && implied[3..].iter().all(Vec::is_empty),
            "{implied:?}"
        );
        assert_eq!(apps[0].dependencies, [app, "sysapp", "base", sys]);
        for (head, main) in apps
            .iter()
            .zip(&main)
            .enumerate()
            .filter_map(|(i, p)| (i != 0 && i != 2).then_some(p))
        {
            assert_eq!(head.dependencies, main.dependencies, "{}", head.id);
        }
        // al-runner's own apps: every form, as on main (no id: only the corpus run names the implied ids).
        let mut runner = main[0].clone();
        deps.add_implied_dependencies(&mut runner, &app_json(&dirs[0]).unwrap());
        assert_eq!(runner.dependencies, apps[0].dependencies);
    }

    /// ADR-013 amendment of 2026-11-10: a corpus run does not search the `.alpackages` of the corpus app, and an
    /// ordinary project still does. The folder here is an app folder (it holds an `app.json`), which a search list
    /// entry may be (`al_deps::load::scan_path`), so the test needs no compiled package.
    #[test]
    fn a_corpus_run_does_not_search_the_alpackages_of_the_corpus_app() {
        let tmp = tempfile::tempdir().unwrap();
        let project = tmp.path().join("project");
        std::fs::create_dir_all(&project).unwrap();
        std::fs::write(project.join("app.json"), json("p", &["staged"])).unwrap();
        app_folder(
            &project,
            ".alpackages",
            r#"{"id":"staged","name":"Staged","publisher":"Microsoft","version":"27.5.0.0","dependencies":[]}"#,
            &[("Staged.Codeunit.al", "codeunit 50100 Staged { }")],
        );
        let names = |d: &Dependencies| d.apps.iter().map(|a| a.name.clone()).collect::<Vec<_>>();
        let as_project = load_with(&project, &[], &[], None).unwrap();
        assert_eq!(names(&as_project), ["Staged"], "{:?}", as_project.log);
        let as_corpus = load_corpus(&project, &[], &[], None, &[]).unwrap();
        assert!(names(&as_corpus).is_empty(), "{:?}", names(&as_corpus));
        // `System` is a required root of a corpus run (ADR-084 decision 2); with no provision it is skipped too.
        assert_eq!(
            as_corpus.skipped,
            ["`staged` by X", "`System` by Microsoft"],
            "{:?}",
            as_corpus.log
        );
    }

    /// An AL source app passed with `--dep` hands its data files to the manifest, so NavApp.LoadPackageData in its install
    /// code reads them in the install baseline (al-runner issue 6649).
    #[test]
    fn a_dependency_app_folder_hands_its_package_data_files_to_the_manifest() {
        let tmp = tempfile::tempdir().unwrap();
        let lib = app_folder(
            tmp.path(),
            "Lib",
            &json("lib", &[]),
            &[("Lib.al", "codeunit 50100 Lib { }")],
        );
        std::fs::create_dir_all(lib.join("res")).unwrap();
        std::fs::write(lib.join("res/Tab50100.navxdata"), b"data").unwrap();
        let project = app_folder(tmp.path(), "project", &json("p", &["lib"]), &[]);
        let deps = load_with(&project, &[], &[lib], None).unwrap();
        let i = deps.apps.iter().position(|a| a.id == "lib").expect("lib loaded");
        assert!(deps.manifests[i].package_data);
        assert_eq!(
            deps.manifests[i].package_data_files,
            vec![("res/Tab50100.navxdata".to_string(), b"data".to_vec())]
        );
    }

    fn system_folder(root: &Path) -> PathBuf {
        app_folder(
            root,
            "System",
            &format!(
                r#"{{"id":"{}","name":"System","publisher":"Microsoft","version":"29.0.0.0","dependencies":[]}}"#,
                al_deps::select::SYSTEM_APP_ID
            ),
            &[(
                "Integer.Table.al",
                "table 2000000026 Integer { fields { field(1; Number; Integer) { } } }",
            )],
        )
    }

    /// ADR-084 decision 2 (owner, 2026-12-01): a run that finds no `System.app` stops with an error that names the file,
    /// under `--no-deps` and in a full run, with and without a `platform` floor in the corpus app.
    #[test]
    fn a_run_without_system_app_stops_with_an_error_naming_it() {
        let names_file = |deps: &Dependencies| {
            let err = require_platform(deps).unwrap_err();
            assert!(err.contains("`System.app`") && err.contains("--fetch-deps"), "{err}");
        };
        names_file(&load_platform(None).unwrap());
        let tmp = tempfile::tempdir().unwrap();
        for floor in ["", r#""platform":"29.0.0.0","#] {
            let project = tmp.path().join(format!("project{}", floor.len()));
            std::fs::create_dir_all(&project).unwrap();
            std::fs::write(
                project.join("app.json"),
                format!(r#"{{"id":"p","name":"P","publisher":"X","version":"1.0.0.0",{floor}"dependencies":[]}}"#),
            )
            .unwrap();
            names_file(&load_corpus(&project, &[], &[], None, &[]).unwrap());
            // With a `System.app` in the search list it is loaded, also without a floor.
            let with_system = load_corpus(&project, &[], &[system_folder(tmp.path())], None, &[]).unwrap();
            assert_eq!(require_platform(&with_system), Ok(()), "{:?}", with_system.log);
        }
    }

    /// The pinned BC 27 build, read from the artifact cache only (`download: false`).
    fn cached_pinned_build() -> Provision {
        Provision {
            cache_dir: None,
            download: false,
            query: BuildQuery::new(Some(&al_testfiles::pinned_build()), 27, None),
            local_artifacts: None,
            country: String::new(),
        }
    }

    /// ADR-084 decision 2: `System` is a required root of every corpus run, so a corpus app that declares no Microsoft
    /// dependency (and no `platform` floor), with no package folder, still gets the build's `System.app` from the
    /// artifact cache, without downloading.
    #[test]
    fn a_corpus_app_without_microsoft_dependencies_gets_system_from_the_cache() {
        al_testfiles::system_app();
        let tmp = tempfile::tempdir().unwrap();
        let project = app_folder(tmp.path(), "suite", &json("p", &[]), &[]);
        let deps = load_corpus(&project, &[], &[], Some(&cached_pinned_build()), &[]).unwrap();
        assert_eq!(require_platform(&deps), Ok(()), "{:?}", deps.log);
        let build = deps.build.as_ref().map(|u| u.build.to_string());
        assert_eq!(build, Some(al_testfiles::pinned_build()), "{:?}", deps.log);
    }

    /// ADR-084 decision 2 and section 3: the platform layer of a `--no-deps` run is the `System.app` of the run's build
    /// and nothing above it (no app layer, no Test Runner app); no package folder is searched.
    #[test]
    fn the_platform_layer_alone_is_system_of_the_build_of_the_run() {
        al_testfiles::system_app();
        let deps = load_platform(Some(&cached_pinned_build())).unwrap();
        assert_eq!(require_platform(&deps), Ok(()), "{:?}", deps.log);
        assert_eq!(deps.apps.len(), 1, "{:?}", deps.summary);
        let build = deps.build.as_ref().map(|u| u.build.to_string());
        assert_eq!(build, Some(al_testfiles::pinned_build()), "{:?}", deps.log);
    }

    /// Without a package for it the run goes on without it (the AllObj rows of its codeunits stay refused).
    #[test]
    fn a_run_without_the_test_runner_package_goes_on_without_it() {
        let project =
            parse_app_json(r#"{"id":"p","name":"P","publisher":"Me","version":"1.0.0.0","dependencies":[]}"#).unwrap();
        let deps = load_project(&project, &[], &[], None, None, false).unwrap();
        assert!(deps.apps.is_empty(), "{:?}", deps.summary);
        assert!(
            deps.log.iter().all(|l| !l.starts_with("dependency note"))
                && deps.log.iter().any(|l| l.starts_with("test environment:")),
            "{:?}",
            deps.log
        );
    }

    // ADR-046 amendment 13: only a Base Application of the build's own platform artifact, on a run for W1, makes the
    // database one of W1. A folder of packages can be of any country, also a country folder of the same build.
    #[test]
    fn only_the_platform_artifact_of_a_build_makes_a_run_one_of_w1() {
        let project =
            parse_app_json(r#"{"id":"p","name":"P","publisher":"Me","version":"1.0.0.0","dependencies":[]}"#).unwrap();
        let w1 = |country: Option<&str>, base_application: &str| {
            let mut deps = load_project(&project, &[], &[], None, None, false).unwrap();
            deps.build = country.map(|c| ArtifactUse {
                build: al_deps::build::BuildId::parse("28.5.54151.54365").unwrap(),
                origin: al_deps::build::Origin::Cache,
                country: c.into(),
                fetched: Vec::new(),
            });
            deps.apps = vec![AppSource {
                id: al_ir::BASE_APPLICATION_APP_ID.to_uppercase(),
                name: "Base Application".into(),
                dependencies: Vec::new(),
                files: Vec::new(),
            }];
            deps.paths = vec![base_application.into()];
            deps.w1_database()
        };
        let cached = "/c/artifacts/28.5.54151.54365/apps/Base Application.Source.zip";
        assert!(w1(Some("w1"), cached));
        assert!(w1(
            Some("w1"),
            "/b/sandbox/28.5.54151.54365/platform/Applications/Base.app"
        ));
        assert!(!w1(Some("de"), cached), "a run for DE");
        assert!(!w1(None, cached), "no build was consulted");
        for folder in [
            "/project/.alpackages/Microsoft_Base Application.app",
            "/c/artifacts/28.5.54151.54365/country-de/Base Application.Source.zip",
            "/b/sandbox/28.5.54151.54365/de/Applications/Base.app",
            "/c/artifacts/28.5.54976.58543/apps/Base Application.Source.zip",
        ] {
            assert!(!w1(Some("w1"), folder), "{folder}");
        }
    }
}
