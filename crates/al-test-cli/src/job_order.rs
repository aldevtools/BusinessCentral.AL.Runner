//! The apps a corpus CI job publishes, in its order, read from the corpus `.github/workflows/ci.yml`. Entry: `published`.
//!
//! What a corpus test sees of the installed apps was recorded with the apps of its job, no more and no fewer: the order of
//! the company-open subscribers follows the ids and dependencies of all installed apps, also of one without a subscriber
//! (assumption `company-open-app-order`). Apps with no dependency path between them install in the order they are published
//! (ADR-082; a corpus app is a workspace app, so the list order is its install order, with and without the compile cache).
//! Every job lists its dependency apps in a literal `app_dirs: |` block and its test app in `test_app_dirs: "<folder>"`; a
//! matrix job writes `${{ matrix.set.app }}` there and names its folders in the `app:` of its rows. This reads those keys
//! only, not YAML in general.

use std::path::{Path, PathBuf};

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
pub(crate) fn app_dirs_of<'a>(workflow: &'a str, tested: &str) -> Option<Vec<&'a str>> {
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
