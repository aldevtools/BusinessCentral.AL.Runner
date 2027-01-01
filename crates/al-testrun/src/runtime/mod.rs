//! Runs test codeunits the way BC's test runner does, as far as the corpus
//! pins it: one instance per test codeunit, `OnRun` once before the tests
//! (codeunit/TestCodeunitOnRun.al), tests in declaration order.
//!
//! Runs test codeunits the way BC's test runner does; one Session per codeunit. Holds the app and
//! manifest loading, `CorpusRuntime`, `TestResult`, `Phases` and the single-unit run. Entry points:
//! `CorpusRuntime`, `load_app`, `Phases`.

use crate::explain::{self, TestDetail};
use crate::isolation::{Checkpoint, TestIsolation, runner_isolation};
use crate::{CaseId, Outcome};
use al_builtins::assumptions::Assumption;
use al_builtins::describe::Describe;
use al_builtins::native::{AlError, Signal};
use al_builtins::refusal::Refusal;
use al_sema::lower::Lowered;
use al_vm::{Engine, Session, UiKind};
use std::collections::BTreeSet;
use std::sync::Arc;

/// Reads an app folder: its `app.json` manifest and every `.al` file under it.
pub fn load_app(dir: &std::path::Path) -> Result<al_sema::workspace::AppSource, String> {
    let manifest: serde_json::Value = serde_json::from_str(&al_deps::load::read_text(&dir.join("app.json"))?)
        .map_err(|e| format!("{}/app.json: {e}", dir.display()))?;
    let mut files = Vec::new();
    let mut stack = vec![dir.to_path_buf()];
    while let Some(d) = stack.pop() {
        for e in std::fs::read_dir(&d).map_err(|e| e.to_string())? {
            let p = e.map_err(|e| e.to_string())?.path();
            if p.is_dir() {
                stack.push(p);
            } else if p.extension().is_some_and(|x| x == "al") {
                let rel = p.strip_prefix(dir).unwrap_or(&p).to_string_lossy().into_owned();
                files.push((rel, al_deps::load::read_text(&p)?));
            }
        }
    }
    files.sort();
    let s = |k: &str| manifest[k].as_str().unwrap_or_default().to_string();
    Ok(al_sema::workspace::AppSource {
        id: s("id"),
        name: s("name"),
        dependencies: manifest["dependencies"]
            .as_array()
            .map(|a| a.iter().filter_map(|d| d["id"].as_str().map(String::from)).collect())
            .unwrap_or_default(),
        files,
    })
}

/// What only an app's manifest says that `ModuleInfo` reports (publisher and version).
#[derive(Debug, Clone, Default)]
pub struct Manifest {
    /// What the run's packages without AL source list (`deps::Dependencies::extend_run`): the same on every app of the
    /// run, so that a run with no dependency app has it too.
    pub unsourced: std::sync::Arc<al_ir::UnsourcedObjects>,
    pub publisher: String,
    pub version: String,
    /// The files under the manifest's `resourceFolders`, named relative to their folder.
    pub resources: Vec<(String, Vec<u8>)>,
    /// `resourceExposurePolicy.includeSourceInSymbolFile`: the Code Coverage table shows the source lines.
    pub include_source: bool,
    /// `target` (`Cloud` when the manifest leaves it out); empty when not known (a dependency package).
    pub target: String,
    /// The logo app.json declares (a blank one is none) with the file's content; `None` when not known (a package whose
    /// logo was not read, a declared file that cannot be read).
    pub logo: Option<al_ir::AppLogo>,
    /// The description the manifest declares; `None` when not known.
    pub description: Option<String>,
    /// `preprocessorSymbols` of the app's own app.json. A dependency app is compiled with these;
    /// the project's symbols apply to the workspace apps only (the publisher compiled the dependency).
    pub symbols: Vec<String>,
    /// The files under the app folder that the app's reports name with `LayoutFile` and the legacy `RDLCLayout` and
    /// `WordLayout` properties: path relative to the app (`/` separators), content.
    pub layout_files: Vec<(String, Vec<u8>)>,
    /// `idRanges` of the app's own app.json (`from`, `to`): the ids `--tdd` gives stub declarations (ADR-051 decision 10).
    pub id_ranges: Vec<(u32, u32)>,
    /// The app ships a translation file (`Translations/*.xlf` that is not the generated `*.g.xlf`): BC translates its
    /// labels and captions under another language, which the runtime refuses (ADR-053 step 1, al-runner issue 5772).
    pub translations: bool,
    /// The app ships package data (`*.navxdata`), which `NavApp.LoadPackageData` would load.
    pub package_data: bool,
    /// The package data files of an app folder: path relative to the app, content (empty for a package).
    pub package_data_files: Vec<(String, Vec<u8>)>,
    /// The translation files of an app folder (ADR-053 step 2); empty for a package.
    pub translation_files: Vec<al_ir::TranslationFile>,
    /// Reads the translation files of a package or a dependency folder when a translated read needs them
    /// (`al_deps::lazy::PackageTranslations`); `None` for an app whose files are in `translation_files`.
    pub translation_source: Option<al_ir::TranslationSourceRef>,
    /// `runtime` of the app's own app.json as (major, minor); `None` when it names none or is not known (a package).
    pub runtime: Option<(u32, u32)>,
    /// The top-level keys of the app's own app.json; empty for a package. With `target` and `runtime`, what the AL
    /// compiler's checks of the app's context need (`al_sema::alcodes::AppContext`).
    pub app_json_keys: Vec<String>,
    /// The modules the app's `internalsVisibleTo` names (`al_deps::package::Manifest::internals_visible_to`).
    pub internals_visible_to: Vec<al_deps::package::InternalsGrant>,
    /// The app's `WebServices.xml` (`al_deps::load::web_services_xml`).
    pub web_services: al_ir::WebServicesXml,
    /// The dependency ids the caller added to the app's `dependencies` for its floors (al-testrun
    /// `Dependencies::add_implied_to_folders`, al-runner issue 10028); empty for every other app.
    pub implied_dependencies: Vec<String>,
    /// `propagateDependencies` of the app's own app.json (absent is `false`); `None` for a dependency package, whose
    /// manifest's value is not read (al-sema `Workspace::set_propagate_dependencies`).
    pub propagate_dependencies: Option<bool>,
    /// The declared dependencies and floors of the manifest, for `ModuleInfo.Dependencies` (`al_ir::AppInfo::listed_dependencies`);
    /// `None` when not read.
    pub listed_dependencies: Option<al_ir::ListedDependencies>,
}

/// The components of `path` made absolute, with `.` and `..` resolved without touching the file system.
fn lexical(path: &std::path::Path) -> Vec<String> {
    let abs = std::path::absolute(path).unwrap_or_else(|_| path.to_path_buf());
    let mut parts: Vec<String> = Vec::new();
    for c in abs.components() {
        match c {
            std::path::Component::ParentDir => {
                parts.pop();
            }
            std::path::Component::CurDir => {}
            c => parts.push(c.as_os_str().to_string_lossy().to_string()),
        }
    }
    parts
}

/// The files the `.al` files of `dir` name with `LayoutFile = '...'` and with the legacy report properties `RDLCLayout` and
/// `WordLayout` (corpus:"LT Y17 Layout Export Tests"/Export_LegacyProperties Export_LegacyProperties exports the files of these
/// two; no corpus case exports the file of a legacy `ExcelLayout`), read where they exist under `dir`: the path is relative
/// to `dir` (the written path from the app's folder), content bytes.
fn load_layout_files(dir: &std::path::Path) -> Vec<(String, Vec<u8>)> {
    let mut out: Vec<(String, Vec<u8>)> = Vec::new();
    let mut stack = vec![dir.to_path_buf()];
    while let Some(d) = stack.pop() {
        let Ok(entries) = std::fs::read_dir(&d) else { continue };
        for e in entries.flatten() {
            let p = e.path();
            let name = e.file_name().to_string_lossy().to_string();
            if p.is_dir() {
                if !name.starts_with('.') && name != "target" && name != "node_modules" {
                    stack.push(p);
                }
                continue;
            }
            if !name.to_ascii_lowercase().ends_with(".al") {
                continue;
            }
            let Ok(text) = al_deps::load::read_text(&p) else {
                continue;
            };
            let lower = text.to_ascii_lowercase();
            for property in ["layoutfile", "rdlclayout", "wordlayout"] {
                let mut from = 0;
                while let Some(at) = lower[from..].find(property) {
                    from += at + property.len();
                    if let Some((rel, bytes)) = layout_file_at(dir, &text[from..])
                        && !out.iter().any(|(r, _)| *r == rel)
                    {
                        out.push((rel, bytes));
                    }
                }
            }
        }
    }
    out.sort();
    out
}

/// The file a property's value names when `rest` (the text after the property's name) is `= '<path>'`, the path stays
/// under `dir` once `.` and `..` are resolved, and the file exists: its path relative to `dir` (`/` separators) and its
/// bytes. A path that leaves `dir` names no file of the app.
fn layout_file_at(dir: &std::path::Path, rest: &str) -> Option<(String, Vec<u8>)> {
    let rest = rest.trim_start().strip_prefix('=')?.trim_start().strip_prefix('\'')?;
    let written = &rest[..rest.find('\'')?];
    let target = dir.join(written);
    let (root, full) = (lexical(dir), lexical(&target));
    let rel = full.strip_prefix(root.as_slice())?;
    let bytes = std::fs::read(&target).ok()?;
    Some((rel.join("/"), bytes))
}

impl Manifest {
    /// Sets each manifest's `implied_dependencies` from `implied`, the ids `Dependencies::add_implied_to_folders` added
    /// per app (in the order of `manifests`).
    pub fn set_implied_dependencies(manifests: &mut [Manifest], implied: Vec<Vec<String>>) {
        for (m, ids) in manifests.iter_mut().zip(implied) {
            m.implied_dependencies = ids;
        }
    }

    /// Whether the app ships translations and package data, and the package data files.
    pub(crate) fn shipped_files(&self) -> (bool, bool, Vec<(String, Vec<u8>)>) {
        (self.translations, self.package_data, self.package_data_files.clone())
    }
}

/// The manifest fields `NavApp.GetCurrentModuleInfo` reports, from `dir/app.json`.
pub fn load_manifest(dir: &std::path::Path) -> Result<Manifest, String> {
    load_manifest_reading(dir).map(|(m, _)| m)
}

/// [`load_manifest`], with the files and folders outside `dir` it read or looked for: resource folders and the logo (a
/// layout file outside `dir` is never read, `layout_file_at`); a warm server keeps the app while they are unchanged
/// (alrunner-cli `kept_apps.rs`).
pub fn load_manifest_reading(dir: &std::path::Path) -> Result<(Manifest, Vec<std::path::PathBuf>), String> {
    let mut outside = Vec::new();
    let is_outside = |p: &std::path::Path| !lexical(p).starts_with(&lexical(dir));
    let text = al_deps::load::read_text(&dir.join("app.json"))?;
    let manifest: serde_json::Value =
        serde_json::from_str(&text).map_err(|e| format!("{}/app.json: {e}", dir.display()))?;
    let s = |k: &str| manifest[k].as_str().unwrap_or_default().to_string();
    let mut resources = Vec::new();
    for folder in manifest["resourceFolders"]
        .as_array()
        .into_iter()
        .flatten()
        .filter_map(|f| f.as_str())
    {
        let root = dir.join(folder);
        if is_outside(&root) {
            outside.push(root.clone());
        }
        let mut stack = vec![root.clone()];
        while let Some(d) = stack.pop() {
            let Ok(entries) = std::fs::read_dir(&d) else { continue };
            for e in entries {
                let p = e.map_err(|e| e.to_string())?.path();
                if p.is_dir() {
                    stack.push(p);
                } else {
                    let rel = p.strip_prefix(&root).unwrap_or(&p).to_string_lossy().replace('\\', "/");
                    resources.push((rel, std::fs::read(&p).map_err(|e| format!("{}: {e}", p.display()))?));
                }
            }
        }
    }
    resources.sort();
    if let Some(logo) = al_deps::load::folder_logo_path(dir, manifest["logo"].as_str()).filter(|l| is_outside(l)) {
        outside.push(logo);
    }
    let manifest = Manifest {
        unsourced: Default::default(),
        publisher: s("publisher"),
        version: s("version"),
        resources,
        include_source: manifest["resourceExposurePolicy"]["includeSourceInSymbolFile"]
            .as_bool()
            .unwrap_or(false),
        layout_files: load_layout_files(dir),
        translations: al_deps::load::ships_translations(dir),
        package_data: al_deps::load::ships_package_data(dir),
        package_data_files: al_deps::load::package_data_files(dir)?,
        web_services: al_deps::load::web_services_xml(dir),
        // Set by the corpus run (`Manifest::set_implied_dependencies`, al-test-cli `run_version_inner`).
        implied_dependencies: Vec::new(),
        propagate_dependencies: Some(manifest["propagateDependencies"].as_bool().unwrap_or(false)),
        // The one app.json reader of al-deps; a manifest it cannot read keeps the graph list (al-vm module_dependencies.rs).
        listed_dependencies: al_deps::load::parse_app_json(&text)
            .ok()
            .map(|j| j.listed_dependencies()),
        translation_files: translation_files(dir),
        translation_source: None,
        id_ranges: manifest["idRanges"]
            .as_array()
            .into_iter()
            .flatten()
            .filter_map(|r| Some((r["from"].as_u64()? as u32, r["to"].as_u64()? as u32)))
            .collect(),
        target: manifest["target"].as_str().unwrap_or("Cloud").to_string(),
        logo: al_deps::load::folder_logo(dir, manifest["logo"].as_str()),
        description: Some(s("description")),
        symbols: manifest["preprocessorSymbols"]
            .as_array()
            .into_iter()
            .flatten()
            .filter_map(|s| s.as_str().map(String::from))
            .collect(),
        runtime: manifest["runtime"]
            .as_str()
            .and_then(|r| al_version::Runtime::parse(r).ok())
            .map(|r| (u32::from(r.major), u32::from(r.minor))),
        app_json_keys: manifest
            .as_object()
            .map(|o| o.keys().cloned().collect())
            .unwrap_or_default(),
        internals_visible_to: al_deps::load::app_json_internals_visible_to(&text),
    };
    Ok((manifest, outside))
}

/// Every corpus test's outcome on this runtime, keyed by (codeunit id, procedure).
#[derive(Clone)]
pub struct CorpusRuntime {
    /// Keyed by (suite, test codeunit id, lower-cased procedure). A suite is one test runner run
    /// over some of the apps; the same codeunit can be in two (the isolation probe).
    outcomes: std::collections::HashMap<(usize, u32, String), Outcome>,
    /// How long each test that ran took, keyed like `outcomes`.
    times: std::collections::HashMap<(usize, u32, String), std::time::Duration>,
    /// The outcome each case `adopt_cases` gave a strict run's outcome had in this run, keyed like `outcomes`: the
    /// default-order outcome of the codeunits of `metrics/strict-order-codeunits.txt` (ADR-070 decision 5, al-runner issue 8943).
    default_order: std::collections::HashMap<(usize, u32, String), Outcome>,
    suites: Vec<String>,
    pub panics: usize,
    /// How long the compile, the install baseline and the tests took.
    pub phases: Phases,
    /// With `RunOptions::trace`: where each test of the run codeunits was refused or failed.
    details: std::collections::HashMap<(usize, u32, String), TestDetail>,
    /// Every test the run decided, codeunit by codeunit.
    results: Vec<TestResult>,
    /// The unprobed assumptions each test ran through, same key as `outcomes`; tests with none are absent.
    marks: std::collections::HashMap<(usize, u32, String), Vec<Assumption>>,
    /// With `RunOptions::coverage`: every statement of the workspace's apps.
    coverage_statements: Vec<crate::coverage::CoverageStatement>,
    /// With `RunOptions::impact_trace`: the keys `TestResult::impact` numbers (`impact_trace::keys`).
    impact_keys: Vec<String>,
    /// With `RunOptions::impact_trace`: what the install baseline raised and touched (numbers of `impact_keys`);
    /// `None` when no baseline ran.
    impact_baseline: Option<Vec<u32>>,
    /// The apps of the compiled program: (id, name, version), in program order.
    program_apps: Vec<(String, String, String)>,
    /// `--tdd`: every stub of the compiled program (`Program::tdd_stubs`).
    tdd_stubs: Vec<String>,
    /// The compile errors of the apps under test (`compile_errors`).
    compile_errors: Vec<CompileError>,
    /// With `RunOptions::entries`: the results of each entry, as a range of `results`, in the order of the entries.
    pub entries: Vec<std::ops::Range<usize>>,
    /// What the run's install code (and a strict-order run over the same compile) met that the compile left out, besides
    /// the reasons in `results` (`narrowing::Met::of`).
    pub(crate) met: narrowing::Met,
}

/// An error in the code of an app under test: one the AL compiler gives (an `AL` code from `al_sema::alcodes` or the
/// checker, pinned by the must-not-compile corpus), which stops it from compiling, or source our parser does not accept
/// (`code` is empty). Both stop `al-runner test` (al-runner issue 5916): every file the parser rejects in the corpus
/// is one alc rejects, and every other corpus file parses (al-syntax/tests/corpus_parse.rs). Dependency apps are not
/// judged: the AL compiler has already vetted them.
#[derive(Debug, Clone, PartialEq)]
pub struct CompileError {
    /// The app, as the caller numbered the apps of the run.
    pub app: usize,
    /// The file, relative to its app.
    pub file: String,
    /// 1-based line and column of the error.
    pub line: usize,
    pub column: usize,
    /// The AL compiler's code (`AL0118`); empty for a parse error.
    pub code: String,
    pub message: String,
}

/// The compile errors of the workspace apps of a compiled program, in file order; `order[i]` is the caller's number of
/// program app `i`.
pub(crate) fn compile_errors(ws: &al_sema::Workspace, lowered: &Lowered, order: &[usize]) -> Vec<CompileError> {
    let parse: Vec<&al_sema::Diagnostic> = ws.diagnostics.iter().filter(|d| d.code == "AR0000").collect();
    // An AL diagnostic in a file the parser did not accept may come from the parser's recovery: the parse error stands
    // for the file.
    let unparsed = |d: &al_sema::Diagnostic| parse.iter().any(|p| p.app == d.app && p.file == d.file);
    let mut out: Vec<CompileError> = lowered
        .al_diagnostics
        .iter()
        .filter(|d| !unparsed(d))
        .chain(parse.iter().copied())
        .filter(|d| ws.kinds.get(d.app).is_some_and(|k| *k != al_sema::AppKind::Dependency))
        .map(|d| {
            let text = ws
                .files
                .iter()
                .find(|f| f.app == d.app && f.path == d.file)
                .and_then(|f| ws.apps.get(f.app).and_then(|a| a.files.get(f.file_in_app)))
                .map_or("", |(_, t)| t.as_str());
            let before = &text[..d.offset.min(text.len())];
            let line = before.matches('\n').count() + 1;
            let column = before.rsplit('\n').next().map_or(0, |l| l.chars().count()) + 1;
            CompileError {
                app: order.get(d.app).copied().unwrap_or(d.app),
                file: d.file.clone(),
                line,
                column,
                code: if d.code == "AR0000" {
                    String::new()
                } else {
                    d.code.to_string()
                },
                message: d.message.clone(),
            }
        })
        .collect();
    out.sort_by(|a, b| (a.app, &a.file, a.line, a.column).cmp(&(b.app, &b.file, b.line, b.column)));
    out.dedup();
    out
}

/// One test as the run left it, in the order the test codeunits were scheduled.
#[derive(Debug, Clone)]
pub struct TestResult {
    /// Index into the `SuiteRun`s of the run.
    pub suite: usize,
    /// Index of the app (as given to the compiler) that holds the test codeunit.
    pub app: usize,
    pub codeunit: u32,
    pub codeunit_name: String,
    pub test: String,
    pub outcome: Outcome,
    /// For a failure with an AL error: the call stack of the error, innermost frame first, one per
    /// line (`GetLastErrorCallStack` form). Empty otherwise.
    pub call_stack: String,
    /// The frames of `call_stack`, each with its file, line and column where the program has its source (issue 9985).
    pub frames: Vec<crate::events::FrameAt>,
    /// The unprobed assumptions the test ran through (`al_builtins::assumptions`), in registry order. A test
    /// that passed with a non-empty list is a flagged pass.
    pub assumptions: Vec<Assumption>,
    /// The wall time the test took; zero for a test that was not started.
    pub time: std::time::Duration,
    /// The time the test's `Sleep` calls asked for, in milliseconds, summed (`Session::slept_in_test_ms`). `Sleep`
    /// returns at once, so `time` does not hold it. Zero for a test that did not start or did not sleep.
    pub slept_ms: u64,
    /// With `RunOptions::coverage`: the statements the test ran, as (position id, runs), sorted by id. Position ids
    /// index `CorpusRuntime::coverage_statements`' `pos` and `Program::positions`.
    pub coverage: Vec<(u32, u32)>,
    /// With `RunOptions::execute`: the text of the `Message` calls the run made, in order.
    pub messages: Vec<String>,
    /// With `RunOptions::capture`: what the capture saw while the test ran.
    pub captured: Option<crate::events::CapturedAt>,
    /// With `RunOptions::impact_trace`: what the test raised and touched, as numbers of
    /// `CorpusRuntime::impact_keys`, sorted. The first test of a codeunit also holds what ran before it.
    pub impact: Vec<u32>,
    /// `--tdd` (ADR-051): the signatures of the stubs that ran while the test ran, sorted. A test with any is stubbed,
    /// whatever its outcome. Empty without `--tdd`.
    pub stubs: Vec<String>,
    /// `--dev-endpoint-ui` (`RunOptions::dev_endpoint_ui`): the UI calls no handler took that got the dev-endpoint
    /// answer, in order, each as `<call> <shown>: <answer>`. A test with any also hit the assumption `dev-endpoint-ui`.
    pub ui_answered: Vec<String>,
    /// With `RunOptions::impact_trace`, for `--affected` (ADR-050): the workspace objects whose code the test ran
    /// (`affected::object_key`), sorted. The first test of a codeunit also holds what ran before it.
    pub entered: Vec<String>,
    /// With `RunOptions::impact_trace`: a DotNet operation ran in the test.
    pub dotnet: bool,
    /// ADR-066 amendment 12, decision 2: a failed test of a default run (no `--strict-order`) that read first a
    /// SingleInstance global an earlier test codeunit would have left with another value on BC (`order_hint.rs`).
    pub order_hint: Option<OrderHint>,
    /// With `RunOptions::cell_tap`: the `Expect` cells the test matched (`al_vm::observer_tap`); `None` when it did not use the fixture.
    pub cells: Option<al_vm::observer_tap::CellRecord>,
    /// The test was not run because a stop (`stop.rs`) or `RunOptions::skip_after_timeout` left it
    /// out after an earlier test (al-runner issue 8492): a choice of the run, not a refusal.
    pub skipped_by_option: bool,
    /// ADR-083 decision 5: for a pass or failure after a refused step whose state it shares, the reporter line
    /// (`ran after refused <what> (<reason>); the missing state may cause this`). A failure also carries it as the last
    /// line of its message; the JSON and JUnit writers name it for a pass only.
    pub ran_after_refused: Option<String>,
    /// For a failure on a UI call no handler took: the errors caught and collected before it, one report line each
    /// (`Session::errors_before_failure`, al-runner issue 12632). Empty otherwise. No part of the failure's message.
    pub errors_before_failure: Vec<String>,
    /// For a not-run test: where the refusal was raised, the routines innermost first, or the routine a refusal decided
    /// before the run belongs to (al-runner issue 9971; the `raisedIn` and `refusedIn` of the JSON row). Tests refused at
    /// the same place share it.
    pub refusal: Option<std::sync::Arc<TestDetail>>,
}

impl TestResult {
    /// A test with its outcome and nothing else recorded (a test that did not start).
    pub(crate) fn bare(
        suite: usize,
        app: usize,
        codeunit: u32,
        codeunit_name: String,
        test: String,
        outcome: Outcome,
    ) -> Self {
        TestResult {
            suite,
            app,
            codeunit,
            codeunit_name,
            test,
            outcome,
            call_stack: String::new(),
            frames: Vec::new(),
            assumptions: Vec::new(),
            time: std::time::Duration::ZERO,
            slept_ms: 0,
            coverage: Vec::new(),
            messages: Vec::new(),
            captured: None,
            impact: Vec::new(),
            stubs: Vec::new(),
            ui_answered: Vec::new(),
            entered: Vec::new(),
            dotnet: false,
            order_hint: None,
            cells: None,
            skipped_by_option: false,
            ran_after_refused: None,
            errors_before_failure: Vec::new(),
            refusal: None,
        }
    }

    /// Whether the test is a refusal: not run, and not left out by a stop option (`skipped_by_option`). What "Top
    /// refusals" and `--refusal-detail` rank.
    pub fn is_refusal(&self) -> bool {
        matches!(self.outcome, Outcome::NotRun(_)) && !self.skipped_by_option
    }

    /// The result with `skipped_by_option` set to `skip`.
    pub(crate) fn skipped(self, skip: bool) -> Self {
        TestResult {
            skipped_by_option: skip,
            ..self
        }
    }
}

/// What the login starts of the engine did (`login_start.rs`, al-runner issue 8211), over every request it ran.
#[derive(Debug, Clone, Default)]
pub struct LoginReplay {
    /// The report lines (`login_replay::report`): the check's under `RunOptions::login_replay_check`, and the starts line
    /// with the replay alone; `None` when neither ran.
    pub report: Option<String>,
    /// How many test sessions took a login start in place of running the login.
    pub replays: u64,
    /// How many login starts the engine keeps.
    pub starts: usize,
}

/// Wall time of the phases of a run (`--timings`).
#[derive(Debug, Clone, Default)]
pub struct Phases {
    /// The test codeunits that ran serially in the carry chain, and why (`--timings`).
    pub chain: ChainReport,
    /// The memory budget, the resident memory after the compile and the install baseline, the threads chosen.
    pub memory: memory::MemoryReport,
    /// The ids of the assumptions the install baseline relied on (a JUnit suite-level property).
    pub baseline_assumptions: Vec<String>,
    /// Install roots that ran to their end, and how many there were; `None` when no baseline ran.
    pub baseline_roots: Option<(usize, usize)>,
    pub compile: std::time::Duration,
    pub baseline: std::time::Duration,
    pub tests: std::time::Duration,
    /// The tests phase by run, in the order of the `SuiteRun`s (name, wall time).
    pub suites: Vec<(String, std::time::Duration)>,
    /// The parts of the compile.
    pub compile_parts: al_sema::lower::CompileTimings,
    /// What the compile cache did, when the run used it.
    pub cache: Option<crate::compile_cache::CacheReport>,
    /// What the workspace layer of the compile cache did, when the run asked for it.
    pub workspace_cache: Option<crate::workspace_cache::WorkspaceReport>,
    /// With a compile cache whose objects are decoded on first touch (ADR-054): how many the run decoded.
    pub decoded_on_touch: Option<usize>,
    /// Building the engine from the lowered program.
    pub engine: std::time::Duration,
    /// How many times the install code of the apps under test ran for the test codeunits, when no install baseline ran it
    /// (`install_once.rs`): once per run and texts of the resource files it read; once per codeunit in a run that notes
    /// the code it runs; and once per codeunit when it left state a new session does not start from
    /// (`Session::install_left`), the run that found that out being the first codeunit's. A run on files of a real folder
    /// (`--files-dir`) also runs it once per codeunit.
    pub install_runs: usize,
    /// The first reason noted that the install's run cannot be shared with a test codeunit's session
    /// (`install_once.rs` `Rerun`); `None` when none was. The first codeunit notes one too, so it is not always the reason
    /// of a rerun, and a later codeunit's other reason is not shown.
    pub install_rerun: Option<String>,
    /// The install baseline did not run because no selected test can observe it (`observe.rs`).
    pub baseline_skipped: bool,
    /// Why the baseline ran although the rule was tried: the first construct a selected test
    /// reaches that could observe it. `None`: the rule was not tried (no dependency app,
    /// `AL_FORCE_BASELINE`, a custom test runner) or the baseline was skipped.
    pub baseline_why: Option<String>,
    /// The compile cache was asked for and not used, because the selected tests were compiled
    /// first without the baseline and nothing needed the cache.
    pub compile_cache_skipped: bool,
    /// With such a compile and lazily read dependency apps: where the scan of their sources came from,
    /// `read` (the index in the cache folder) or `built` (scanned now, index saved).
    pub source_index: Option<&'static str>,
    /// The test codeunits (object id, name) that took longest, slowest first (at most
    /// [`SLOWEST`]).
    pub slowest: Vec<CodeunitTime>,
    /// The tests ran on a lean compile (`al_sema::check::Roots::lean`): (workspace objects it left out, workspace
    /// objects). `None`: the compile was complete.
    pub lean: Option<(usize, usize)>,
    /// A lean run met a routine the lean compile had left out, so the tests ran again on the complete compile; the
    /// outcomes are the second run's.
    pub lean_redone: bool,
    /// A run on the compile for the selection met a routine the selection left out, so the selected tests ran again on the
    /// full run's compile (every test codeunit a root; `narrowing.rs`); the outcomes are that run's.
    pub full_redone: bool,
    /// How many times the apps were compiled for the run: 2 when a compile without the baseline was thrown away
    /// because the rule said "may observe", or when a lean run ran again.
    pub compiles: usize,
    /// A warm server ([`Warm::run`]): the time this request spent on the compile (finding the kept one, updating it,
    /// or compiling again). `None` outside a warm server.
    pub warm_compile: Option<std::time::Duration>,
    /// Where the install baseline of the run came from: `ran` (the install code ran), `cache` (read from the compile
    /// cache folder), `kept` (a warm server's baseline of an earlier request). `None`: no baseline.
    pub baseline_source: Option<&'static str>,
    /// One per pass over the test codeunits (one per entry of a server request, else one).
    pub passes: Vec<PassTime>,
    /// How the test threads took the install baseline: shared (ADR-069), or a copy each and why; `None` with one
    /// test thread or no baseline.
    pub install_snapshot: Option<String>,
    /// A warm server ran the request on the engines an earlier request over the same compile kept.
    pub engine_kept: bool,
    /// The login starts (`login_start.rs`) and the login replay check, counted over every request the engine ran.
    pub login_replay: LoginReplay,
    /// What the run did, counted (the work ratchet of `al-test-cli`).
    pub work: RunWork,
}

/// What one run did, as counts that are the same on every run of the same inputs: the work ratchet of the corpus run
/// (`al-test-cli`, `metrics/<major>/work.json`) compares them, where times on a shared runner are too noisy.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct RunWork {
    /// How many times the apps were compiled ([`Phases::compiles`]).
    pub compiles: usize,
    /// What the compile the tests ran on lowered from source.
    pub lower: al_sema::lower::LowerWork,
    /// The dependency apps of the program.
    pub dependency_apps: usize,
    /// Those of them whose objects a compile cache supplied.
    pub dependency_apps_from_cache: usize,
    /// Layers of the compile cache found and used as they were.
    pub cache_layers_hit: usize,
    /// Layers of the compile cache this run built (a miss).
    pub cache_layers_built: usize,
    /// The rows the install baseline holds; `None` when no baseline ran.
    pub baseline_rows: Option<usize>,
    /// Tests that ran (passed or failed); a test that was not run does not count.
    pub tests_run: usize,
}

/// The time of one pass over the test codeunits ([`Phases::passes`]).
#[derive(Debug, Clone, Copy, Default)]
pub struct PassTime {
    /// The time the test threads took to set up their own copy of the install baseline before their first test
    /// codeunit: writing the snapshot they read (once per run), then the longest of them (they read it side by side).
    /// Zero with one test thread, which uses the baseline as it is.
    pub reset: std::time::Duration,
    /// The wall time of the pass, its reset included.
    pub wall: std::time::Duration,
    /// The digest of the resource texts the pass's tests ran with (`install_once::resources_digest`); `None` when the
    /// pass ran no test for a reason of the whole pass (`pass_refused`: al-runner issue 8206, or the stop of a group).
    pub resources_hash: Option<[u8; 32]>,
}

impl PassTime {
    /// The time of a pass that started at `started`: `encode`, writing the snapshot, and `reset_ns`, the longest time a
    /// test thread took to copy the baseline; `resources_hash`, the digest of the texts its tests ran with.
    fn ended(
        started: std::time::Instant,
        encode: std::time::Duration,
        reset_ns: &std::sync::atomic::AtomicU64,
        resources_hash: Option<[u8; 32]>,
    ) -> PassTime {
        PassTime {
            reset: encode + std::time::Duration::from_nanos(reset_ns.load(std::sync::atomic::Ordering::Relaxed)),
            wall: started.elapsed(),
            resources_hash,
        }
    }
}

impl Phases {
    /// One line for `--timings` about a lean compile or a compile that was done twice, `None` when there was one
    /// complete compile.
    pub fn compile_line(&self) -> Option<String> {
        if self.full_redone {
            return Some(
                "compile: for the selection, and a selected test or the install code before it met a routine the selection left out, so the tests ran again on the full run's compile"
                    .into(),
            );
        }
        match (self.lean, self.lean_redone) {
            (_, true) => Some(
                "compile: lean, and a selected test met an object the lean compile left out, so the tests ran again on the complete compile"
                    .into(),
            ),
            (Some((out, all)), false) => Some(format!(
                "compile: lean, {out} of {all} workspace objects left out (no selected test names them)"
            )),
            (None, false) if self.compiles > 1 => Some(
                "compile: twice, the compile without the install baseline was thrown away (a selected test may observe the baseline)"
                    .into(),
            ),
            (None, false) => None,
        }
    }

    /// One line for `--timings`: whether the install baseline ran, and if the rule that skips it
    /// was tried and said no, the first construct a selected test reaches that could observe it.
    /// `None` when there was nothing to say (no dependency app).
    /// When the install code of the apps under test ran more than once, one more line: how many times it ran and the
    /// first reason noted that its run cannot be shared (`install_rerun`).
    pub fn baseline_line(&self) -> Option<String> {
        let rerun = (self.install_rerun.as_ref())
            .filter(|_| self.install_runs > 1)
            .map(|why| {
                format!(
                    "install code: ran {} times for the test codeunits; first reason noted that its run cannot be shared: {why}",
                    self.install_runs
                )
            });
        let lines: Vec<String> = (self.baseline_rule_line().into_iter())
            .chain(self.install_snapshot_line())
            .chain(rerun)
            .collect();
        (!lines.is_empty()).then(|| lines.join("\n"))
    }

    /// `install_snapshot` with the time the test threads took to set up their baseline (`PassTime::reset`, the longest
    /// pass).
    fn install_snapshot_line(&self) -> Option<String> {
        let reset = self.passes.iter().map(|p| p.reset).max().unwrap_or_default();
        let line = self.install_snapshot.as_ref()?;
        Some(format!("{line}; test thread setup {:.3} s", reset.as_secs_f64()))
    }

    fn baseline_rule_line(&self) -> Option<String> {
        if self.baseline_skipped {
            Some(format!(
                "install baseline: not run, no selected test can observe it{}",
                match (self.compile_cache_skipped, self.source_index) {
                    (true, Some(how)) => format!(
                        "; compile cache: not used, compiling what the tests reach was enough; source index: {how}"
                    ),
                    (true, None) => "; compile cache: not used, compiling what the tests reach was enough".to_string(),
                    (false, _) => String::new(),
                }
            ))
        } else {
            self.baseline_why
                .as_ref()
                .map(|why| format!("install baseline: ran, a selected test may observe it: {why}"))
        }
    }
}

/// How long one test codeunit took.
#[derive(Debug, Clone)]
pub struct CodeunitTime {
    pub id: u32,
    pub name: String,
    /// Wall time of the whole codeunit.
    pub took: std::time::Duration,
    /// The part of `took` spent starting .NET sidecar processes (ADR-014): start-up of a helper
    /// process, not the runtime. A budget on the runtime subtracts it.
    pub sidecar_start: std::time::Duration,
}

/// How many test codeunits `--timings` names.
pub const SLOWEST: usize = 8;

/// A test codeunit to run: its object, id and the isolation of the runner it belongs to.
#[derive(Clone)]
pub(crate) struct Unit {
    si: usize,
    oi: usize,
    id: u32,
    isolation: TestIsolation,
    /// Run without putting the install baseline back (`AL_CHECK_BASELINE_RULE`).
    without_baseline: bool,
    /// Count the statements each test runs (`RunOptions::coverage`).
    coverage: bool,
    /// Run the `OnRun` trigger as the one test (`RunOptions::execute`).
    execute: bool,
    /// What to capture of each test (`RunOptions::capture`).
    capture: al_vm::CaptureConfig,
    /// See `Scratch::order`.
    order: Arc<Vec<usize>>,
    hooks: crate::events::Hooks,
    /// See `Scratch::clock`.
    clock: crate::host::RunClock,
    /// Note what each test raised and touched (`RunOptions::impact_trace`).
    impact: bool,
    /// The test methods that run (`compiled::RunOnly`).
    run_only: compiled::RunOnly,
    /// See `Scratch::hub`.
    hub: bool,
    /// BC runs it on the TestRunnerHub (`corpus.rs` `on_hub`), before the codeunits runner 130450 runs.
    hub_leg: bool,
    /// Why runner 130450 carries what it leaves to the later codeunits (`chain::carry_why`); see `Scratch::onrun_carry`.
    carry: Option<chain::ChainWhy>,
    /// See `Scratch::leak`.
    leak: carry_after::Leak,
    /// See `RunOptions::on_run_rows`.
    on_run_rows: OnRunRows,
    /// See `session_flags.rs`.
    flags: session_flags::SessionFlags,
    /// See `RunOptions::report_unpinned_errors`.
    report_unpinned_errors: bool,
    /// See `RunOptions::skip_after_timeout`.
    skip_after_timeout: bool,
    /// The pass's stop (`stop.rs`).
    stop: Option<stop::Stop>,
    /// See `RunOptions::perturb`.
    perturb: crate::stability::Perturb,
    /// See `RunOptions::run_seed`.
    run_seed: crate::seed::RunSeed,
    /// See `Scratch::runner`.
    runner: Option<usize>,
    /// The session watches the single instances it makes (`single_lane.rs`).
    watch: bool,
    /// See `Scratch::singles_past_stop`.
    singles_past_stop: bool,
    /// See `Scratch::onrun_pass`.
    onrun_pass: onrun::OnRunPass,
    /// See `Scratch::numbers_unmeasured`.
    numbers_unmeasured: Option<Arc<str>>,
    /// The driver whose behavior the unit models (ADR-074, `discovery.rs`).
    driver: TestDriver,
    /// This unit runs BcContainerHelper's discovery pass over these test codeunits instead of its tests
    /// (`discovery::run_pass`).
    discovery: Option<Arc<Vec<usize>>>,
    /// See `Scratch::installs`.
    installs: Arc<install_once::RunInstalls>,
}

/// What a scratch run or a capture leaves besides outcomes, per test. Made with [`Scratch::new`], which takes the run's
/// clock: there is no default clock, so a scratch never begins one of its own (ADR-045, amendment of 2026-11-22).
pub(crate) struct Scratch {
    /// What to capture (`RunOptions::capture`).
    capture: al_vm::CaptureConfig,
    /// The apps of the program, as the caller numbered them (to place what a capture names).
    order: Arc<Vec<usize>>,
    /// The text of the `Message` calls of an `execute` run.
    messages: Vec<(String, Vec<String>)>,
    /// What the capture saw.
    captured: Vec<(String, crate::events::CapturedAt)>,
    /// The frames of the call stack of each test that failed (`TestResult::frames`).
    frames: Vec<(String, Vec<crate::events::FrameAt>)>,
    /// The clock of the codeunit's sessions: the run's (`RunOptions::run_clock`), or where `RunOptions::clock_starts`
    /// starts this codeunit.
    clock: crate::host::RunClock,
    /// Note what each test raised and touched (`RunOptions::impact_trace`).
    trace: bool,
    /// What each test raised and touched, as keys (`impact_trace::keys`).
    traces: Vec<(String, Vec<String>)>,
    /// `--tdd`: the stubs each test reached (`TestResult::stubs`).
    stubbed: Vec<(String, Vec<String>)>,
    /// `--dev-endpoint-ui`: the UI calls answered for each test (`TestResult::ui_answered`).
    ui_answered: Vec<(String, Vec<String>)>,
    /// `RunOptions::cell_tap`: the cells each test matched (`TestResult::cells`).
    cells: Vec<(String, al_vm::observer_tap::CellRecord)>,
    /// The time each test that slept asked `Sleep` for (`TestResult::slept_ms`).
    slept: Vec<(String, u64)>,
    /// The tests `skip_after_timeout` or a stop (`stop.rs`) left out, with the reason they were given
    /// (`TestResult::skipped_by_option`), and the tests the test runner skipped (`accounted::BY_RUNNER`).
    skipped: Vec<(String, String)>,
    /// The codeunit has no rows by design: its OnRun raised, as in Microsoft's Test Runner app (`accounted.rs` adds none).
    no_rows: bool,
    /// With `trace`: the workspace objects each test entered and whether it ran DotNet (`TestResult::entered`).
    entered: Vec<(String, Vec<String>, bool)>,
    /// The test methods that run (`compiled::RunOnly`).
    run_only: compiled::RunOnly,
    /// The isolation is the codeunit's `RequiredTestIsolation` under BC's TestRunnerHub (`RunOptions::required_isolation`).
    hub: bool,
    /// See `Unit::hub_leg`. Not set (a run outside the corpus routing): runner 130450, as before the hub leg existed.
    hub_leg: bool,
    /// The tables an earlier codeunit with RequiredTestIsolation = Disabled left rows in; reading one notes it in `leak_hits`.
    leak: carry_after::Leak,
    /// The tables of `leak` a test or the `OnRun` trigger read or wrote.
    leak_hits: std::collections::BTreeSet<u32>,
    /// The tables the run's one held login wrote, when this codeunit's session holds it (`held_login.rs` `login_tables`):
    /// `carry_after.rs` `after_disabled_measured` serves a read of these tables only.
    login_tables: std::collections::BTreeSet<u32>,
    /// The NumberSequence and IsolatedStorage calls the codeunit's OnRun, tests or their handlers made (al-vm
    /// `Session::take_storage_calls`; `carry_after.rs` `After::read_storage`, `discovery.rs` `unpinned_reach`). The other
    /// runner steps do not count, as main's static reach did not walk them.
    calls: al_vm::StorageCalls,
    /// What the run's `OnRun` and each test read of what an earlier codeunit left (`test_reads.rs`): a codeunit after a carry
    /// is refused per test (`carry_after.rs` `After::refused`). `calls` and `leak_hits` are the union.
    per_test: test_reads::PerTest,
    /// Runner 130450 runs the codeunit and its `OnRun` can write: what OnRun left reaches the later codeunits
    /// (`corpus.rs` `onrun_writes`; run.rs sets CARRIED).
    onrun_carry: bool,
    /// See `Unit::driver`.
    driver: TestDriver,
    /// Under [`TestDriver::watches_reads`]: the tables the codeunit read, measured: record operations (typed records,
    /// `RecordRef`, the page client) and indirect reads (FlowFields, queries, TableRelation checks;
    /// `al_vm::impact::Touches::indirect_reads`). Read by `discovery::refuse_after_pass`.
    pub(crate) read_tables: BTreeSet<u32>,
    /// See `Unit::discovery`.
    discovery: Option<Arc<Vec<usize>>>,
    /// How the codeunit's `OnRun` shows in its rows (`RunOptions::on_run_rows`).
    on_run_rows: OnRunRows,
    /// See `session_flags.rs`.
    flags: session_flags::SessionFlags,
    /// What the install code left for the codeunits of the run that start from no install baseline (`install_once.rs`).
    installs: Arc<install_once::RunInstalls>,
    /// See `RunOptions::report_unpinned_errors`.
    report_unpinned_errors: bool,
    /// See `RunOptions::skip_after_timeout`.
    skip_after_timeout: bool,
    /// The pass's stop (`stop.rs`).
    stop: Option<stop::Stop>,
    /// The first row of the codeunit that triggered `stop` (`stop.rs`); the pass keeps its reason for the later entries
    /// while the codeunit's rows still hold that row (`stop::Trigger::kept_in`, `corpus::pass_stopped`).
    stop_trigger: Option<stop::Trigger>,
    /// See `RunOptions::perturb`.
    perturb: crate::stability::Perturb,
    /// See `RunOptions::run_seed`.
    run_seed: crate::seed::RunSeed,
    /// The test runner codeunit (object index) whose OnRun runs the test codeunit (ADR-066 decision 1, `al_runner.rs`);
    /// `None`: al-runner's own runner.
    pub(crate) runner: Option<usize>,
    /// See `Unit::watch`.
    watch: bool,
    /// The sequential strict run (ADR-070 step 2, review finding 1): after a test refused while it ran or stopped by the
    /// time limit, the single instances still move to the next codeunit (`run.rs` `singles_out`). What ran before the stop
    /// ran on BC too; the part that did not run is the stopped codeunit's reach, which `strict_taint.rs` checks the later
    /// codeunits against. Off: R3 of ADR-066 amendment 3, the next codeunit starts without single instances.
    singles_past_stop: bool,
    /// Which run of the codeunit's OnRun this is (`onrun.rs`).
    onrun_pass: onrun::OnRunPass,
    /// The codeunit's OnRun ran to its end and is committed. `None`: no OnRun, one that raised or was refused, one after a
    /// refused step of the codeunit, or one that a test runner codeunit of the app calls.
    onrun_end: Option<onrun::OnRunEnd>,
    /// Why no NumberSequence call of the codeunit's session can have BC's answer (`order_hint::mark_unmeasured_numbers`):
    /// every call is refused (al-vm `storage_checkpoint.rs`). `None`: every call runs.
    numbers_unmeasured: Option<Arc<str>>,
    /// What this codeunit did with the watched single instances (`al_vm::single_track`).
    pub(crate) singles_out: Option<al_vm::single_track::SingleOut>,
    /// A test of the codeunit started and did not run to its end: it failed (also a failure judged not trusted) or was
    /// refused while it ran. A test refused before it started does not count (ADR-066 amendment 5, decision 2:
    /// only this, or a failed test, makes a dependent codeunit run again serially).
    pub(crate) unfinished_after_start: bool,
    /// A test of the codeunit was refused while it ran, or stopped by the time limit (`Ended::RefusedMidRun`): what it left
    /// is not what BC's run of it to its end would have left (ADR-070: the later codeunits of a strict session are flagged).
    pub(crate) refused_mid_run: bool,
    /// A test method panicked (a runtime bug, caught as a refusal while it ran): the session was unwound in the middle
    /// of a VM operation, so its single instances may hold a state no AL statement made (ADR-070: a panic drops them).
    pub(crate) test_panicked: bool,
    /// The tests that started and did not run to their end (as for `unfinished_after_start`), each with the number
    /// `Session::single_test_begins` gave it (from 1) and its name (ADR-066 amendment 7, option 1).
    pub(crate) unfinished_at: Vec<(u32, String)>,
    /// ADR-066 amendment 12, decision 2: the hint of each failed test (`TestResult::order_hint`), set by the lane.
    pub(crate) order_hints: Vec<(String, OrderHint)>,
    /// ADR-070 decision 3: the number sequences (company, name) each test took numbers from (`""`: OnRun and the
    /// runner steps outside a test), for the numbers hint (`order_hint::note_taken`).
    pub(crate) numbers_taken: Vec<(String, BTreeSet<(String, String)>)>,
    /// ADR-070 decision 3, the default carry chain's walk (`chain_walk.rs`): the place in the walk's list of carries of
    /// the carry this run started from (a member: the member before it in its suite; a codeunit outside the chain run
    /// again from a carry: that carry, `corpus.rs`), and of the carry this member left. The numbers a member took reach
    /// every run started from its carry or a later one of its suite (`numbers_taken.rs`), so the numbers hint leaves
    /// such a pair out (`order_hint::hint_numbers`).
    pub(crate) carry_from: Option<usize>,
    pub(crate) carry_at: Option<usize>,
    /// Each test that began, with the number `Session::single_test_begins` gave it (watched codeunits only; ADR-070
    /// decision 4: which SingleInstance reads count for a passing test).
    pub(crate) test_numbers: Vec<(u32, String)>,
    /// ADR-083: each test that passed or failed after a refused step, with the steps it ran after (`after_refused.rs`),
    /// moved onto `TestResult::ran_after_refused` as its reporter line.
    pub(crate) after_refused: Vec<(String, Vec<after_refused::Step>)>,
    /// Where each refused test was refused (`refusal_sites.rs`), moved onto `TestResult::refusal`.
    pub(crate) refusal_sites: refusal_sites::RefusalSites,
    /// The report lines of the errors before a failure (`keep_failure`), moved onto
    /// `TestResult::errors_before_failure`.
    pub(crate) errors_before: Vec<(String, Vec<String>)>,
}

/// How the tests of a codeunit ended (`Scratch::note_ended`).
#[derive(Debug, Clone, Copy, Default)]
pub(crate) struct Ends {
    pub(crate) unfinished_after_start: bool,
    pub(crate) refused_mid_run: bool,
    pub(crate) test_panicked: bool,
}

impl Scratch {
    /// A scratch whose sessions read `clock`, the clock of the run it belongs to; every other part starts empty.
    pub(crate) fn new(clock: crate::host::RunClock) -> Scratch {
        Scratch {
            clock,
            capture: Default::default(),
            order: Default::default(),
            messages: Default::default(),
            errors_before: Default::default(),
            captured: Default::default(),
            frames: Default::default(),
            trace: Default::default(),
            traces: Default::default(),
            stubbed: Default::default(),
            ui_answered: Default::default(),
            cells: Default::default(),
            slept: Default::default(),
            skipped: Default::default(),
            no_rows: false,
            entered: Default::default(),
            run_only: Default::default(),
            hub: Default::default(),
            hub_leg: Default::default(),
            leak: Default::default(),
            leak_hits: Default::default(),
            login_tables: Default::default(),
            calls: Default::default(),
            per_test: Default::default(),
            onrun_carry: Default::default(),
            driver: Default::default(),
            read_tables: Default::default(),
            discovery: Default::default(),
            on_run_rows: Default::default(),
            flags: Default::default(),
            installs: Default::default(),
            report_unpinned_errors: Default::default(),
            skip_after_timeout: Default::default(),
            stop: Default::default(),
            stop_trigger: None,
            perturb: Default::default(),
            run_seed: Default::default(),
            runner: Default::default(),
            watch: Default::default(),
            singles_past_stop: Default::default(),
            onrun_pass: Default::default(),
            onrun_end: None,
            numbers_unmeasured: Default::default(),
            singles_out: Default::default(),
            unfinished_after_start: Default::default(),
            refused_mid_run: Default::default(),
            test_panicked: Default::default(),
            unfinished_at: Default::default(),
            order_hints: Default::default(),
            numbers_taken: Default::default(),
            carry_from: None,
            carry_at: None,
            test_numbers: Default::default(),
            after_refused: Default::default(),
            refusal_sites: Default::default(),
        }
    }

    /// Adds the tables `touched` used to `read_tables` under [`TestDriver::watches_reads`], and gives `touched` back.
    pub(crate) fn note_reads(&mut self, touched: al_vm::impact::Touches) -> al_vm::impact::Touches {
        if self.driver.watches_reads() {
            self.read_tables.extend(touched.tables.iter().copied());
            self.read_tables.extend(touched.indirect_reads.iter().copied());
        }
        touched
    }

    /// Takes what this holds of the tests `names`, by test, from `second`, the second run of the codeunit's OnRun
    /// (`onrun.rs` `replace_rows`). What either run read of the data an earlier codeunit left is added up.
    fn take_tests(&mut self, second: Scratch, names: &BTreeSet<String>) {
        macro_rules! take {
            ($($notes:ident)*) => { $(onrun::take_rows(&mut self.$notes, second.$notes, names);)* };
        }
        take!(messages captured frames traces stubbed ui_answered cells slept skipped order_hints numbers_taken after_refused);
        self.entered.retain(|(name, ..)| !names.contains(name));
        let entered = second.entered.into_iter();
        self.entered.extend(entered.filter(|(name, ..)| names.contains(name)));
        self.refusal_sites.take_tests(second.refusal_sites, names);
        self.per_test.take_tests(second.per_test, names);
        self.calls.merge(&second.calls);
        self.leak_hits.extend(second.leak_hits);
        self.read_tables.extend(second.read_tables);
    }

    /// How the codeunit's tests ended (`unfinished_after_start`, `refused_mid_run`, `test_panicked`).
    pub(crate) fn note_ended(&mut self, e: Ends) {
        self.unfinished_after_start = e.unfinished_after_start;
        self.refused_mid_run = e.refused_mid_run;
        self.test_panicked = e.test_panicked;
    }

    /// The codeunit hands no single instances to the next one (`run.rs` `singles_out`): a test panicked (ADR-070, second
    /// review, finding B), or a test was refused while it ran or stopped by the time limit outside the sequential strict
    /// run (R3 of ADR-066 amendment 3; `singles_past_stop`).
    pub(crate) fn hands_on_none(&self) -> bool {
        self.test_panicked || (self.refused_mid_run && !self.singles_past_stop)
    }
}

/// What a test codeunit left: each test's outcome, the call stack of each AL error that failed one, how long
/// each test that ran took (wall time), and the unprobed assumptions each test ran through.
type UnitOutcomes = (
    Vec<(String, Outcome)>,
    Vec<(String, String)>,
    Vec<(String, std::time::Duration)>,
    Vec<(String, Vec<Assumption>)>,
    Vec<(String, Vec<(u32, u32)>)>,
    Scratch,
);

pub(crate) struct UnitResult {
    si: usize,
    oi: usize,
    id: u32,
    /// The outcome of each test, or the message of a Rust panic.
    result: Result<UnitOutcomes, String>,
    took: std::time::Duration,
    sidecar_start: std::time::Duration,
}

/// The `[Test]` routines of a codeunit.
fn test_routines(o: &al_ir::Object) -> impl Iterator<Item = &al_ir::Routine> {
    o.routines
        .iter()
        .filter(|r| r.attributes.iter().any(|a| a.name.eq_ignore_ascii_case("Test")))
}

/// Runs one test codeunit. A Rust panic is a runtime bug; it is contained to this codeunit.
fn run_unit(
    engine: &Arc<Engine>,
    lowered: &Lowered,
    baseline: Option<&al_vm::Baseline>,
    u: &Unit,
    observe: Option<&mut Observer>,
    limit: Option<std::time::Duration>,
) -> UnitResult {
    let started = std::time::Instant::now();
    let clock = u.clock;
    crate::dotnet::take_start_time();
    let baseline = baseline.filter(|_| !u.without_baseline);
    crate::events::install(u.hooks.clone());
    // A crash of the process names this codeunit (and, once it starts, the test).
    crate::crash::running(u.id, "");
    // A cancelled run starts no further codeunit, nor does a run stopped at its memory limit (its tests are reported
    // as not run below).
    if crate::events::cancelled() || crate::events::halted().is_some() {
        crate::crash::idle();
        let empty = (
            Vec::new(),
            Vec::new(),
            Vec::new(),
            Vec::new(),
            Vec::new(),
            Scratch::new(clock),
        );
        let result = Ok(accounted::accounted(lowered, u, empty));
        crate::events::uninstall();
        return UnitResult {
            si: u.si,
            oi: u.oi,
            id: u.id,
            result,
            took: started.elapsed(),
            sidecar_start: std::time::Duration::ZERO,
        };
    }
    let result = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| {
        let mut stacks = Vec::new();
        let mut times = Vec::new();
        let mut hits = Vec::new();
        let mut scratch = Scratch {
            capture: u.capture,
            order: u.order.clone(),
            trace: u.impact,
            run_only: u.run_only.clone(),
            hub: u.hub,
            hub_leg: u.hub_leg,
            leak: u.leak.clone(),
            onrun_carry: u.carry.is_some(),
            driver: u.driver,
            discovery: u.discovery.clone(),
            on_run_rows: u.on_run_rows,
            flags: u.flags,
            report_unpinned_errors: u.report_unpinned_errors,
            skip_after_timeout: u.skip_after_timeout,
            stop: u.stop.clone(),
            stop_trigger: None,
            perturb: u.perturb.clone(),
            run_seed: u.run_seed,
            runner: u.runner,
            watch: u.watch,
            singles_past_stop: u.singles_past_stop,
            onrun_pass: u.onrun_pass,
            numbers_unmeasured: u.numbers_unmeasured.clone(),
            installs: u.installs.clone(),
            ..Scratch::new(clock)
        };
        if u.coverage {
            crate::coverage::begin();
        }
        let done = run_codeunit_core(
            engine,
            lowered,
            u.oi,
            baseline,
            u.isolation,
            observe,
            &mut stacks,
            &mut times,
            &mut hits,
            &mut scratch,
            limit,
            u.execute,
        );
        (done, stacks, times, hits, crate::coverage::finish(), scratch)
    }))
    .map_err(|p| panic_text(&*p));
    let result = result.map(|done| accounted::accounted(lowered, u, done));
    // Tests the loop did not report as they finished (a codeunit refused as a whole, a panic) are reported now. They
    // carry no call stack, time or coverage: the loop keeps those of a test in the same iteration that reports it.
    if crate::events::wants_events() {
        let have = crate::events::reported();
        let name = lowered.program.objects[u.oi].name.clone();
        let event = |test: &str, outcome: Outcome, assumptions| crate::events::TestEvent {
            codeunit: u.id,
            codeunit_name: name.clone(),
            test: test.to_string(),
            outcome,
            call_stack: String::new(),
            frames: Vec::new(),
            time: std::time::Duration::ZERO,
            coverage: Vec::new(),
            captured: None,
            stubs: Vec::new(),
            ui_answered: Vec::new(),
            entry: None,
            slept_ms: 0,
            assumptions,
            ran_after_refused: None,
            refusal: None,
            errors_before_failure: Vec::new(),
        };
        match &result {
            Ok((done, _, _, hits, _, _)) => {
                for (test, outcome) in done.iter().filter(|(t, _)| !have.contains(t)) {
                    // A method the runner's OnBeforeTestRun skipped keeps its marks on its Skipped row (`keep_skip_marks`).
                    let marks = hits.iter().find(|(n, _)| n == test).map(|(_, h)| h.clone());
                    crate::events::report(event(test, outcome.clone(), marks.unwrap_or_default()));
                }
            }
            Err(msg) => {
                for r in test_routines(&lowered.program.objects[u.oi]).filter(|r| !have.contains(&r.name)) {
                    let why = Outcome::NotRun(format!("runtime panic (bug): {msg}"));
                    crate::events::report(event(&r.name, why, Vec::new()));
                }
            }
        }
    }
    let took = started.elapsed();
    let sidecar_start = crate::dotnet::take_start_time();
    crate::crash::idle();
    crate::events::uninstall();
    UnitResult {
        si: u.si,
        oi: u.oi,
        id: u.id,
        result,
        took,
        sidecar_start,
    }
}

/// The unit of a scratch run (`RunOptions::execute`): the `OnRun` trigger of codeunit `oi` of suite `si`, as the one test.
fn scratch_unit(
    lowered: &Lowered,
    si: usize,
    oi: usize,
    opts: &RunOptions,
    order: &Arc<Vec<usize>>,
    hooks: &crate::events::Hooks,
    clock: crate::host::RunClock,
) -> Unit {
    Unit {
        si,
        oi,
        id: lowered.program.objects[oi].id.unwrap_or(0),
        isolation: TestIsolation::default(),
        without_baseline: false,
        coverage: opts.coverage,
        execute: true,
        capture: opts.capture,
        order: order.clone(),
        hooks: hooks.clone(),
        clock,
        impact: opts.impact_trace,
        run_only: Default::default(),
        hub: false,
        hub_leg: false,
        carry: None,
        leak: None,
        on_run_rows: OnRunRows::PerTest,
        flags: Default::default(),
        report_unpinned_errors: false,
        skip_after_timeout: false,
        stop: None,
        perturb: Default::default(),
        run_seed: opts.run_seed,
        runner: None,
        watch: false,
        numbers_unmeasured: None,
        singles_past_stop: false,
        onrun_pass: Default::default(),
        driver: opts.test_driver,
        discovery: None,
        installs: Default::default(),
    }
}

/// The codeunit a scratch run executes in the app `app` (the program's numbering; `None`: any app that is not a
/// dependency): of the codeunits with an `OnRun` trigger the one with the lowest id, a codeunit that declares no test
/// before one that does.
fn on_run_target(lowered: &Lowered, apps: Option<&[usize]>) -> Option<usize> {
    lowered
        .program
        .objects
        .iter()
        .enumerate()
        .filter(|(oi, o)| {
            o.is_kind(al_ir::ObjKind::Codeunit)
                && o.id.is_some()
                && !lowered.dependency[*oi]
                && apps.is_none_or(|apps| apps.contains(&(o.app as usize)))
                && o.routines
                    .iter()
                    .any(|r| r.is_trigger && r.name.eq_ignore_ascii_case("OnRun"))
        })
        .min_by_key(|(_, o)| {
            let is_test = test_routines(o).next().is_some()
                || o.properties
                    .iter()
                    .any(|(k, v)| k.eq_ignore_ascii_case("Subtype") && v.eq_ignore_ascii_case("Test"));
            (is_test, o.id)
        })
        .map(|(oi, _)| oi)
}

/// Whether object `oi` is a test codeunit that `suite` runs under the selection `only`.
fn is_selected_test(lowered: &Lowered, oi: usize, suite: &SuiteRun, only: &Option<Vec<(usize, u32)>>) -> bool {
    let o = &lowered.program.objects.heads()[oi];
    o.is_kind(al_ir::ObjKind::Codeunit)
        && !lowered.dependency[oi]
        && suite.apps.as_ref().is_none_or(|apps| apps.contains(&(o.app as usize)))
        && only
            .as_ref()
            .is_none_or(|only| o.id.is_some_and(|id| only.contains(&(o.app as usize, id))))
        && o.properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("Subtype") && v.trim().eq_ignore_ascii_case("Test"))
}

/// The objects (indices) of every test codeunit the suites run.
fn selected_tests(lowered: &Lowered, suites: &[SuiteRun], only: &Option<Vec<(usize, u32)>>) -> Vec<usize> {
    (0..lowered.program.objects.len())
        .filter(|&oi| suites.iter().any(|s| is_selected_test(lowered, oi, s, only)))
        .collect()
}

/// How many threads run test codeunits. `AL_TEST_THREADS` sets it (1 runs them one after the
/// other on the calling thread); the default is the number of cores.
fn test_workers() -> usize {
    std::env::var("AL_TEST_THREADS")
        .ok()
        .and_then(|v| v.parse().ok())
        .unwrap_or_else(|| std::thread::available_parallelism().map_or(1, |n| n.get()))
        .clamp(1, 64)
}

/// Stack of a test thread: the VM recurses on the native stack per AL call, up to `MAX_CALL_DEPTH` in one session and up to
/// `MAX_OPEN_CALLS` in all sessions of a chain of started sessions.
pub(crate) const TEST_STACK: usize = 256 << 20;

/// Drops `value` on another thread. The process does not wait for it when it ends.
pub fn retire<T: Send + 'static>(value: T) {
    std::thread::spawn(move || drop(value));
}

/// What a run holds at its end: with `leak` ([`RunOptions::process_ends_after`]) it is never freed, as the process ends
/// right after and the system takes the memory back at once; otherwise it is [`retire`]d. Nothing in these values has a
/// drop the outside sees (the sidecar processes are shut down by their host, which the caller holds).
pub(crate) fn retire_at_end<T: Send + 'static>(value: T, leak: bool) {
    if leak {
        std::mem::forget(value);
    } else {
        retire(value);
    }
}

/// Holds `value` and [`retire`]s it when it goes out of scope, so the end of a function that
/// holds a big runtime does not wait for the drop.
pub struct Retiring<T: Send + 'static>(Option<T>);

impl<T: Send + 'static> Retiring<T> {
    pub fn new(value: T) -> Self {
        Retiring(Some(value))
    }
}

impl<T: Send + 'static> std::ops::Deref for Retiring<T> {
    type Target = T;
    fn deref(&self) -> &T {
        self.0.as_ref().expect("held until dropped")
    }
}

impl<T: Send + 'static> Drop for Retiring<T> {
    fn drop(&mut self) {
        if let Some(v) = self.0.take() {
            retire(v);
        }
    }
}

/// The message of a caught panic's payload `p` (a `String` or `&str`); empty for any other payload.
pub(crate) fn panic_text(p: &(dyn std::any::Any + Send)) -> String {
    p.downcast_ref::<String>()
        .cloned()
        .or_else(|| p.downcast_ref::<&str>().map(|s| s.to_string()))
        .unwrap_or_default()
}

#[cfg(test)]
mod absent_publisher_tests;
mod accounted;
pub(crate) mod after_refused;
mod al_runner;
#[cfg(test)]
mod al_runner_tests;
#[cfg(test)]
mod app_outcomes_tests;
mod apply_manifests;
pub(crate) mod baseline_key;
mod blocked;
mod cache;
mod carry_after;
mod case_lookup;
mod chain;
mod chain_walk;
#[cfg(test)]
mod company_data_tests;
#[cfg(test)]
mod company_open_marks_tests;
#[cfg(test)]
mod company_open_order_tests;
#[cfg(test)]
mod company_open_task_tests;
mod compile_halt;
mod compiled;
mod corpus;
mod data_driven;
mod deferred_end;
#[cfg(test)]
mod diagnostics_tests;
#[cfg(test)]
mod disabled_login_memo_tests;
mod discovery;
#[cfg(test)]
mod group1_sessions_tests;
mod grow;
mod handlers;
mod held_login;
#[cfg(test)]
mod held_login_tests;
#[cfg(test)]
mod hub_sequence_tests;
#[cfg(test)]
mod impact_dotnet_tests;
mod install_once;
#[cfg(test)]
mod install_reads_tests;
mod install_snapshot;
#[cfg(test)]
mod install_unknown_tests;
#[cfg(test)]
mod install_writes_tests;
mod internals_grant;
#[cfg(test)]
mod login_enum_list_cache_tests;
#[cfg(test)]
mod login_explain_tests;
#[cfg(test)]
mod login_image_tests;
mod login_later_apps;
#[cfg(test)]
mod login_memo_tests;
mod login_points;
#[cfg(test)]
mod login_reads_tests;
#[cfg(test)]
mod login_replay_tests;
mod login_settled;
#[cfg(test)]
mod login_start_tests;
#[cfg(test)]
mod login_tests;
#[cfg(test)]
mod login_wrapper_cache_tests;
pub mod memory;
#[cfg(test)]
mod min_row_version_tests;
#[cfg(test)]
mod missing_object_caller_tests;
pub(crate) mod narrowing;
#[cfg(test)]
mod no_company_tests;
mod not_run_link;
mod numbers_taken;
mod onrun;
mod onrun_held;
mod order_hint;
#[cfg(test)]
mod partner_login_tests;
#[cfg(test)]
mod record_ref_get_caller_tests;
mod refusal_sites;
mod run;
#[cfg(test)]
mod run_clock_tests;
#[cfg(test)]
mod run_on_client_reach_tests;
#[cfg(test)]
mod runner_frames_tests;
mod runner_reset;
pub(crate) mod session_flags;
mod single_fresh;
mod single_lane;
#[cfg(test)]
mod started_open_tests;
mod stop;
mod strict_walk;
mod suite_rows;
#[cfg(test)]
mod suite_rows_tests;
mod table_reads;
mod test_handlers;
mod test_marks;
mod test_reads;
#[cfg(test)]
mod tests;
mod threads;
mod workspace_layer;
pub(crate) mod written;

pub use self::blocked::*;
pub use self::cache::*;
pub use self::chain::{ChainEntry, ChainReport, ChainWhy, RerunWhy};
pub use self::compiled::*;
pub use self::discovery::TestDriver;
use self::grow::{Grow, GrowKept};
pub use self::grow::{KeptCompile, fresh_pass_compile};
use self::handlers::*;
pub use self::order_hint::{NumbersTaken, OrderHint, TakenAfter};
pub use self::run::*;
pub use self::single_fresh::{CarriedCodeunit, CarriedRead};
pub use self::single_lane::LaneReport;
pub use self::stop::stop_triggers;

/// The translation files of the app folder `dir`, as the IR keeps them (ADR-053 step 2). A file that cannot be read keeps its
/// reason, and its language refuses every translated read.
pub fn translation_files(dir: &std::path::Path) -> Vec<al_ir::TranslationFile> {
    al_deps::load::translation_files(dir)
        .into_iter()
        .map(|(name, parsed)| al_deps::xliff::translation_file(name, parsed))
        .collect()
}
