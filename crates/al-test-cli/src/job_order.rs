//! The order a corpus CI job publishes its apps in, read from the corpus `.github/workflows/ci.yml`. Entry: `apply`.
//!
//! Apps with no dependency path between them install in the order they are published (ADR-082; a corpus app is a
//! workspace app, so the list order is its install order, with and without the compile cache), so a corpus pass lists them as the job that recorded its expected values did. Every job lists its dependency
//! apps in a literal `app_dirs: |` block and its test app in `test_app_dirs: "<folder>"`; a matrix job writes
//! `${{ matrix.set.app }}` there and names its folders in the `app:` of its rows. This reads those keys only, not YAML
//! in general.

use std::path::{Path, PathBuf};

/// Puts `dirs` in the order of `app_dirs` of the job that tests `tested` (a folder relative to `corpus`, as the workflow
/// writes it). An app the job does not list goes last, in the order it had. Without a workflow file or such a job, `dirs`
/// keeps its order, and one line on stderr says so.
pub fn apply(corpus: &Path, tested: &str, dirs: &mut [PathBuf]) {
    let path = corpus.join(".github/workflows/ci.yml");
    let workflow = std::fs::read_to_string(&path).unwrap_or_default();
    match app_dirs_of(&workflow, tested) {
        Some(listed) => dirs.sort_by_key(|d| listed.iter().position(|l| d.ends_with(l)).unwrap_or(usize::MAX)),
        None => eprintln!(
            "publish order: no job in {} lists the apps of {tested}; the runner's own order is used",
            path.display()
        ),
    }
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
