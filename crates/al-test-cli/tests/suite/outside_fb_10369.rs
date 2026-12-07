//! A TestPage First or Last that stays on the host's row (al-runner issue 10369, `al-vm` pages/first_last_stays.rs, assumption
//! `first-last-stay-parts`; corpus probes testpage/parts/FirstStayParts.al and FirstStayPartsMore.al). The neighbor app's
//! served shapes pass through the assumption, and every other shape runs main's way through no assumption: it passes or
//! fails as on main, which the neighbor diff compares. The report tests ("NB FS Report Tests") end in an error that reports their
//! log, which the neighbor diff compares with main's; here each must reach that error, through the assumption only where its
//! row says so. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::FirstLastStayParts;
use al_test_cli::report::Outcome;

const OBJECTS: &str = include_str!("../../../../tests/neighbors/first-last-stay-parts/src/FirstStayObjects.al");
const TESTS: &str = include_str!("../../../../tests/neighbors/first-last-stay-parts/src/FirstStayTests.al");
const DIFFERENCES: &str = include_str!("../../../../tests/neighbors/first-last-stay-parts/differences.tsv");

/// The `differences.tsv` rows of `codeunit`: test name and entry.
fn rows_of(codeunit: &str) -> Vec<(&'static str, &'static str)> {
    let prefix = format!("{codeunit}::");
    DIFFERENCES
        .lines()
        .filter(|l| !l.starts_with('#') && !l.trim().is_empty())
        .filter_map(|l| l.strip_prefix(prefix.as_str())?.split_once('\t'))
        .collect()
}

/// Each test of "NB FS Tests" runs as its `differences.tsv` row says: an ASSUMED row passes through the assumption, a REFUSED
/// row is not run with that reason, and a test without a row runs through no assumption (main's outcome, a pass or a fail).
#[test]
fn issue_10369_neighbors_run_as_their_rows_say() {
    // Each test alone: the test pins each neighbor's own result, not what an earlier refused one leaves (ADR-083).
    let o = al_testkit::outcomes_and_marks_alone_in(&format!("{OBJECTS}\n{TESTS}"), "NB FS Tests");
    let rows = rows_of("NB FS Tests");
    let unknown: Vec<_> = rows
        .iter()
        .filter(|(n, _)| !o.iter().any(|(name, ..)| name == n))
        .collect();
    assert!(unknown.is_empty(), "rows without a test: {unknown:?}");
    let wrong: Vec<_> = o
        .iter()
        .filter(|(name, r, marks)| {
            let Some(entry) = rows.iter().find(|(n, _)| n == name).map(|(_, e)| *e) else {
                return marks.contains(&FirstLastStayParts) || matches!(r, Outcome::NotRun(_));
            };
            match entry.strip_prefix("REFUSED ") {
                Some(reason) => !matches!(r, Outcome::NotRun(m) if m.contains(reason)),
                None => {
                    !(entry.starts_with("ASSUMED first-last-stay-parts")
                        && *r == Outcome::Pass
                        && marks.contains(&FirstLastStayParts))
                }
            }
        })
        .map(|(name, r, marks)| format!("{name}: {r:?} {marks:?}"))
        .collect();
    assert!(wrong.is_empty(), "{wrong:#?}");
}

/// Each test of "NB FS Report Tests" reaches the error that reports its log, through the assumption only where its
/// `differences.tsv` row is ASSUMED (an earlier call of the test is a served stay).
#[test]
fn issue_10369_report_neighbors_reach_their_report() {
    let o = al_testkit::outcomes_and_marks_alone_in(&format!("{OBJECTS}\n{TESTS}"), "NB FS Report Tests");
    let rows = rows_of("NB FS Report Tests");
    assert!(
        rows.iter()
            .all(|(n, e)| o.iter().any(|(name, ..)| name == n) && e.starts_with("ASSUMED first-last-stay-parts")),
        "rows without a test, or not ASSUMED: {rows:?}"
    );
    let wrong: Vec<_> = o
        .iter()
        .filter(|(name, r, marks)| {
            let assumed = rows.iter().any(|(n, _)| n == name);
            !(matches!(r, Outcome::Fail(m) if m.contains("log: ")) && marks.contains(&FirstLastStayParts) == assumed)
        })
        .map(|(name, r, marks)| format!("{name}: {r:?} {marks:?}"))
        .collect();
    assert!(!o.is_empty() && wrong.is_empty(), "{wrong:#?}");
}
