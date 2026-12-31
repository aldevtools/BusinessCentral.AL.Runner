//! Which corpus apps a run publishes: those of the CI jobs of the tested apps, in their order, read from the corpus
//! `.github/workflows/ci.yml`. Entry: `publish_dirs`.
//!
//! One limit: suites that need no environment of their own (onprem, onprem-dotnet) run in the main pass, which has one
//! publish list, the main job's. An app only their own job lists is not installed there, and their tests see the main
//! job's installed apps. A suite of that pass that depends on such a corpus app stops the run
//! (`require_suite_dependencies`).
//!
//! What a corpus test sees of the installed apps was recorded with the apps of its job, no more and no fewer: the order of
//! the company-open subscribers follows the ids and dependencies of all installed apps, also of one without a subscriber
//! (assumption `company-open-app-order`). Apps with no dependency path between them install in the order they are published
//! (ADR-082; a corpus app is a workspace app, so the list order is its install order, with and without the compile cache).
//! Every job lists its dependency apps in a literal `app_dirs: |` block and its test app in `test_app_dirs: "<folder>"`; a
//! matrix job writes `${{ matrix.set.app }}` there and names its folders in the `app:` of its rows. This reads those keys
//! only, not YAML in general.

use std::path::{Path, PathBuf};

use crate::config;
use crate::main_apps::MainApps;

/// The app folders the job that tests `tested` publishes (a folder relative to `corpus`, as the workflow writes it), in the
/// order of its `app_dirs`. `None`, and one line on stderr, without a workflow file or such a job.
pub fn published(corpus: &Path, tested: &str) -> Option<Vec<PathBuf>> {
    let path = corpus.join(".github/workflows/ci.yml");
    let workflow = std::fs::read_to_string(&path).unwrap_or_default();
    let listed = app_dirs_of(&workflow, tested).map(|l| l.iter().map(|d| corpus.join(d)).collect());
    if listed.is_none() {
        eprintln!(
            "publish order: no job in {} lists the apps of {tested}; the runner's own list is used",
            path.display()
        );
    }
    listed
}

/// The `app_dirs` of the first job that tests `tested`: by its `test_app_dirs`, or by a matrix row.
pub fn app_dirs_of<'a>(workflow: &'a str, tested: &str) -> Option<Vec<&'a str>> {
    let indent = |l: &str| l.len() - l.trim_start().len();
    let mut lines = workflow.lines().peekable();
    let mut listed: Vec<&str> = Vec::new();
    let mut in_a_row = false;
    while let Some(line) = lines.next() {
        let key = line.trim();
        // A job's name, two spaces in: the list of the job before it is not this job's.
        if indent(line) == 2 && key.ends_with(':') {
            listed.clear();
            in_a_row = false;
        }
        let row = key.strip_prefix("- ").unwrap_or(key);
        in_a_row |= row.strip_prefix("app:").is_some_and(|a| unquoted(a) == tested);
        if key == "app_dirs: |" {
            let inside = |l: &&str| l.trim().is_empty() || indent(l) > indent(line);
            while let Some(entry) = lines.next_if(inside) {
                let entry = entry.trim();
                if !entry.is_empty() && !entry.starts_with('#') {
                    listed.push(entry);
                }
            }
        }
        if let Some(value) = key.strip_prefix("test_app_dirs:") {
            let value = unquoted(value);
            if value == tested || (in_a_row && value == "${{ matrix.set.app }}") {
                return (!listed.is_empty()).then_some(listed);
            }
        }
    }
    None
}

fn unquoted(value: &str) -> &str {
    value.trim().trim_matches(['"', '\''])
}

/// The corpus apps published before the main app: those of the CI job of each app of `tested`, in the job's order, each app
/// once (`job_order::published`). `pass_app_dirs` adds the main apps and the apps of `suites`, so they are not listed here.
/// An app without a job publishes what [`discovered_dirs`] finds.
pub fn publish_dirs(
    root: &Path,
    cfg: &config::OracleFile,
    suites: &[config::SuiteEntry],
    tested: &[&str],
) -> Result<Vec<PathBuf>, String> {
    let corpus = root.join(&cfg.corpus_repo);
    let added = |dir: &PathBuf| {
        cfg.main_apps()
            .iter()
            .chain(suites.iter().map(|s| &s.app))
            .any(|a| root.join(a) == *dir)
    };
    let mut dirs: Vec<PathBuf> = Vec::new();
    for app in tested {
        let folder = app
            .strip_prefix(&cfg.corpus_repo)
            .unwrap_or(app)
            .trim_start_matches('/');
        let listed = match published(&corpus, folder) {
            Some(listed) => listed,
            None => discovered_dirs(root, cfg, suites)?,
        };
        for dir in listed {
            if !dirs.contains(&dir) && !added(&dir) {
                dirs.push(dir);
            }
        }
    }
    Ok(dirs)
}

/// The corpus apps the main app's folder and the ones next to it say are published before it (`deps::corpus_publish_dirs`),
/// for a corpus without a CI job of the tested app: without the app and the `extra_dirs` of every suite of every pass, which
/// CI publishes in the job of that suite only, then the `extra_dirs` of this pass's first suite.
fn discovered_dirs(
    root: &Path,
    cfg: &config::OracleFile,
    suites: &[config::SuiteEntry],
) -> Result<Vec<PathBuf>, String> {
    let all_suites = || cfg.versions.iter().flat_map(|v| &v.suites);
    let mut skip: Vec<PathBuf> = all_suites().map(|s| root.join(&s.app)).collect();
    skip.extend(all_suites().flat_map(|s| &s.extra_dirs).map(|d| root.join(d)));
    let mut dirs = MainApps::of(root, cfg).folder_dirs(&skip)?;
    let own = suites.first().map_or(&[][..], |s| &s.extra_dirs);
    dirs.extend(own.iter().map(|d| root.join(d)));
    Ok(dirs)
}

/// An error naming the first corpus app that a suite of the main pass depends on, directly or through another corpus
/// app, and that `app_dirs` (the folders the pass loads) does not hold. A suite whose app folder is not there is left to
/// the load of the pass.
pub fn require_suite_dependencies(
    root: &Path,
    suites: &[config::SuiteEntry],
    app_dirs: &[PathBuf],
) -> Result<(), String> {
    for suite in suites {
        let dir = root.join(&suite.app);
        if !dir.join("app.json").is_file() {
            continue;
        }
        if let Some(missing) = al_testrun::deps::corpus_source_dirs(&dir)?
            .iter()
            .find(|d| !app_dirs.contains(d))
        {
            return Err(format!(
                "suite {} runs in the main pass and depends on {}, which the published list of the main pass does not \
                 hold (the list of the main apps' CI jobs, corpus .github/workflows/ci.yml app_dirs)",
                suite.name,
                missing.display()
            ));
        }
    }
    Ok(())
}
