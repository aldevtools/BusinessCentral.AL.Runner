//! Per-version table values served from the nearest measured version (owner 2026-12-01, ADR-015 amendment): the
//! flagged mark and the summary line. The tables and the resolver are in `al-version`.

use crate::assumptions::{Assumption, assume};

static INHERITED: std::sync::Mutex<std::collections::BTreeSet<(String, String)>> =
    std::sync::Mutex::new(std::collections::BTreeSet::new());

/// The value of a per-version table (`al_version::resolve`) for the run `run` (its BC version, for the summary line). A
/// value inherited from another version marks [`Assumption::VersionInheritsNearestMeasured`] (a flagged pass) and notes the
/// pair for [`inherited_summary`].
pub fn inherited<T>(run: impl std::fmt::Display, r: al_version::Resolved<T>) -> T {
    if let al_version::Source::Inherited { from } = r.source {
        assume(Assumption::VersionInheritsNearestMeasured);
        INHERITED
            .lock()
            .unwrap_or_else(|e| e.into_inner())
            .insert((run.to_string(), from.to_string()));
    }
    r.value
}

/// [`inherited`] for the run of `target` (no target is the newest version, measured by definition).
pub fn inherited_in<T>(target: Option<&al_version::Target>, r: al_version::Resolved<T>) -> T {
    inherited(target.map_or_else(String::new, |t| t.bc.to_string()), r)
}

/// One line for the run summary: which builds ran on the values of which measured version; `None` when none did.
pub fn inherited_summary() -> Option<String> {
    let pairs = INHERITED.lock().unwrap_or_else(|e| e.into_inner());
    if pairs.is_empty() {
        return None;
    }
    let list: Vec<String> = pairs
        .iter()
        .map(|(run, from)| format!("BC {run} took BC {from}"))
        .collect();
    Some(format!(
        "Not measured, values of the nearest measured version used (flagged: version-inherits-nearest-measured): {}.",
        list.join("; ")
    ))
}
