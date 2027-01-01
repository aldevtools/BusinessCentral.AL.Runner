//! Per-version table values served from the nearest measured version (owner 2026-12-01, ADR-015 amendment): the
//! flagged mark and the summary line. The tables and the resolver are in `al-version`.

use crate::assumptions::{Assumption, assume};

static INHERITED: std::sync::Mutex<std::collections::BTreeSet<(String, String)>> =
    std::sync::Mutex::new(std::collections::BTreeSet::new());

/// The value of a per-version table (`al_version::resolve`, `resolve_for`) for the run of `target`. A value inherited from
/// another version marks [`Assumption::VersionInheritsNearestMeasured`] (a flagged pass) and notes the pair (the run's BC
/// version, the measured one) for [`inherited_summary`]. Call it where the value is read.
pub fn inherited_in<T>(target: Option<&al_version::Target>, r: al_version::Resolved<T>) -> T {
    if inherited_noted(target, r.source) {
        assume(Assumption::VersionInheritsNearestMeasured);
    }
    r.value
}

/// Whether `source` is inherited; if so, notes the pair for [`inherited_summary`] without the mark. For a value served now
/// and read later (a key the next test reads): the caller marks [`Assumption::VersionInheritsNearestMeasured`] at that read.
pub fn inherited_noted(target: Option<&al_version::Target>, source: al_version::Source) -> bool {
    let al_version::Source::Inherited { from } = source else {
        return false;
    };
    let run = target.map_or_else(String::new, |t| t.bc.to_string());
    INHERITED
        .lock()
        .unwrap_or_else(|e| e.into_inner())
        .insert((run, from.to_string()));
    true
}

/// [`inherited_in`] for a fact of one artifact build, the .NET version of its service tier: the run's build `run` took the
/// value of the build `from` (al-version `nearest_service_runtime`). Marks
/// [`Assumption::DotnetVersionInheritsNearestMeasured`]. Call it at each use.
pub fn inherited_build(run: &str, from: &str) {
    INHERITED
        .lock()
        .unwrap_or_else(|e| e.into_inner())
        .insert((run.to_string(), from.to_string()));
    assume(Assumption::DotnetVersionInheritsNearestMeasured);
}

/// Whether a probe measured on some versions alone answers for the run of `target` (an `al-version` `*_measured` table):
/// `false` with no target; else `true`, and a version that inherits the answer marks the read as [`inherited_in`] does. Call
/// it where its answer is read, after the other facts of the shape.
pub fn measured_in(target: Option<&al_version::Target>, r: Option<al_version::Resolved<()>>) -> bool {
    r.map(|r| inherited_in(target, r)).is_some()
}

/// One line for the run summary: which builds ran on the values of which measured version; `None` when none did. Takes the
/// pairs out, so the next run of the same process (`al-test-cli --all-versions`) starts with none.
pub fn inherited_summary() -> Option<String> {
    let pairs = std::mem::take(&mut *INHERITED.lock().unwrap_or_else(|e| e.into_inner()));
    if pairs.is_empty() {
        return None;
    }
    let list: Vec<String> = pairs
        .iter()
        .map(|(run, from)| format!("BC {run} took BC {from}"))
        .collect();
    Some(format!(
        "Not measured, values of the nearest measured version used (flagged: version-inherits-nearest-measured, or for a .NET version dotnet-version-inherits-nearest-measured): {}.",
        list.join("; ")
    ))
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The summary names one run once and starts empty for the next run of the same process (review of al-runner PR 9886,
    /// round 1: `--all-versions` printed the pairs of earlier versions in each version's line).
    #[test]
    fn the_summary_takes_its_pairs_out() {
        const TABLE: &[(al_version::Span, u8)] = &[(al_version::Span::major(29), 1)];
        let target = al_version::Target::for_bc(al_version::BcVersion::parse("30.0").unwrap());
        assert_eq!(
            inherited_in(Some(&target), al_version::resolve_for(TABLE, Some(&target), 0)),
            1
        );
        assert_eq!(
            inherited_in(Some(&target), al_version::resolve_for(TABLE, Some(&target), 0)),
            1
        );
        let line = inherited_summary().expect("a pair");
        assert_eq!(line.matches("took BC 29").count(), 1, "{line}");
        assert_eq!(inherited_summary(), None);
        inherited_build("30.0.1.1", "29.0.1.1");
        let line = inherited_summary().expect("a pair of builds");
        assert!(line.contains("dotnet-version-inherits-nearest-measured"), "{line}");
        assert!(line.contains("BC 30.0.1.1 took BC 29.0.1.1"), "{line}");
    }
}
