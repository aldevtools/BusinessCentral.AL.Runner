//! Every `[Test]` method of a test codeunit the run reached has a result: pass, fail, skipped by the test runner, or not
//! run with a reason (al-runner issue 6924, 155 tests that were in no log and no JUnit). [`accounted`] is the last step of
//! a unit's run (`run_unit`): a method with no outcome gets one here. It checks `[Test]` methods only: a data-driven
//! procedure (`[TestDataSource]`, no `[Test]`) with an empty data set has no result, as pinned (`data_driven.rs`).
//!
//! - The run stopped at its memory limit (ADR-066 amendment 10, decision 6): not run, with the limit as the reason.
//! - The test runner codeunit skipped the method: its OnBeforeTestRun answered false, so neither the body nor
//!   OnAfterTestRun ran (corpus:"LT RP Reader"/P1_FalseFromOnBeforeTestRun). It is listed as `Outcome::Skipped`
//!   (`docs/adr/059-test-framework-results.md` decision 1, note of 2026-12-01) with [`BY_RUNNER`]: not a pass, a failure
//!   or a refusal. The row keeps the assumption marks the skip decision ran through (`run.rs`). Listing it is reporting
//!   (ADR-009).
//! - Any other method without an outcome is a bug of the runner: not run, with [`INTERNAL`].
//!
//! An added row goes in declaration order: before the first row of a `[Test]` method declared after it, or of a
//! data-driven case (those run after the plain tests).
//! A cancelled run starts no further test (`run.rs`): the tests it did not start have no row, as before.
//! A codeunit whose OnRun raised in the Test Runner app's shape has no rows by design (`Scratch::no_rows`, ADR-055).
//!
//! [`filled`] does the same for a codeunit whose whole result is missing. Entry points: `accounted`, `filled`.

use super::{Outcome, Scratch, Unit, UnitOutcomes, UnitResult, test_routines};
use al_sema::lower::Lowered;

/// Why a method the test runner skipped is listed as skipped.
pub(super) const BY_RUNNER: &str = "skipped by the test runner: its OnBeforeTestRun answered false";

/// Why a method with no outcome is listed as not run.
pub(super) const INTERNAL: &str =
    "internal error: the run kept no result for this test (a bug of the runner, please report it)";

/// `done` with a row for every test of `u` (`run_only` keeps) that has none.
pub(super) fn accounted(lowered: &Lowered, u: &Unit, mut done: UnitOutcomes) -> UnitOutcomes {
    if u.execute || done.5.no_rows || crate::events::cancelled() {
        return done;
    }
    let halted = crate::events::halted();
    let o = &lowered.program.objects[u.oi];
    let declared: Vec<&str> = test_routines(o).map(|r| r.name.as_str()).collect();
    let place = |t: &str| declared.iter().position(|n| n.eq_ignore_ascii_case(t));
    for (i, r) in test_routines(o).enumerate() {
        let has_row = done.0.iter().any(|(t, _)| t.eq_ignore_ascii_case(&r.name));
        if !u.run_only.keeps(o.id.unwrap_or(0), &r.name) || has_row {
            continue;
        }
        let skipped = done.5.skipped.iter().find(|(n, _)| n.eq_ignore_ascii_case(&r.name));
        let outcome = match (skipped, &halted) {
            (Some((_, why)), _) if why == BY_RUNNER => Outcome::Skipped(why.clone()),
            (_, Some(why)) => Outcome::NotRun(why.clone()),
            _ => Outcome::NotRun(INTERNAL.to_string()),
        };
        let at = done.0.iter().position(|(t, _)| place(t).is_none_or(|p| p > i));
        done.0.insert(at.unwrap_or(done.0.len()), (r.name.clone(), outcome));
    }
    done
}

/// The result of each of `units` (`slots` runs in its order); a codeunit the run left no result for gets each of its tests
/// not run, with [`INTERNAL`].
pub(super) fn filled(slots: Vec<Option<UnitResult>>, units: &[Unit], lowered: &Lowered) -> Vec<UnitResult> {
    slots
        .into_iter()
        .zip(units)
        .map(|(slot, u)| slot.unwrap_or_else(|| no_result(lowered, u)))
        .collect()
}

fn no_result(lowered: &Lowered, u: &Unit) -> UnitResult {
    let empty = (
        Vec::new(),
        Vec::new(),
        Vec::new(),
        Vec::new(),
        Vec::new(),
        Scratch::new(u.clock),
    );
    UnitResult {
        si: u.si,
        oi: u.oi,
        id: u.id,
        result: Ok(accounted(lowered, u, empty)),
        took: std::time::Duration::ZERO,
        sidecar_start: std::time::Duration::ZERO,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use al_sema::workspace::AppSource;

    /// A codeunit the run left no result for (a slot that stayed empty) is listed, each test not run with [`INTERNAL`];
    /// a test the run kept a row for keeps it, and one the runner skipped says so, in its declaration place (al-runner issue
    /// 6924).
    #[test]
    fn every_test_of_a_codeunit_without_a_result_is_not_run_with_an_internal_error() {
        let src = "codeunit 50900 T { Subtype = Test; [Test] procedure A() begin end; [Test] procedure B() begin end; [Test] procedure C() begin end; }";
        let (ws, l) = al_sema::lower::compile(
            vec![AppSource {
                id: "a".into(),
                name: "a".into(),
                dependencies: vec![],
                files: vec![("f.al".into(), src.into())],
            }],
            &Default::default(),
        );
        assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
        let oi = l.program.objects.iter().position(|o| o.id == Some(50900)).unwrap();
        let clock = crate::host::RunClock::begin();
        let mut u = super::super::scratch_unit(
            &l,
            0,
            oi,
            &Default::default(),
            &Default::default(),
            &Default::default(),
            clock,
        );
        u.execute = false;
        let Ok((done, ..)) = no_result(&l, &u).result else {
            panic!("a result");
        };
        let why = |n: &str| done.iter().find(|(t, _)| t == n).map(|(_, o)| o.clone());
        for n in ["A", "B", "C"] {
            assert_eq!(why(n), Some(Outcome::NotRun(INTERNAL.into())), "{n}");
        }
        // A row the run kept stays; the method the runner skipped says so.
        let mut scratch = Scratch::new(clock);
        scratch.skip("B", BY_RUNNER);
        let kept = (
            vec![("A".to_string(), Outcome::Pass), ("C".to_string(), Outcome::Pass)],
            Vec::new(),
            Vec::new(),
            Vec::new(),
            Vec::new(),
            scratch,
        );
        let (done, ..) = accounted(&l, &u, kept);
        assert_eq!(
            done.iter().map(|(n, o)| (n.as_str(), o.clone())).collect::<Vec<_>>(),
            vec![
                ("A", Outcome::Pass),
                ("B", Outcome::Skipped(BY_RUNNER.into())),
                ("C", Outcome::Pass)
            ]
        );
    }
}
