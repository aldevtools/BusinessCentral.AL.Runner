//! The corpus probe of al-runner issues 8712 and 8713 (corpus pull request 1521, open: tests/al-language/pages/currpage/
//! ListNewLineExtraCode.al, measured on BC 29.1, 14 of 14 green in 3 runs), run here until a bump pins it: a List page without
//! triggers whose new line the table field's OnValidate inserts, with extra code around `CurrPage.SaveRecord()` and
//! `CurrPage.Update` in the control's OnValidate (`al-vm` pages/code_inserted_extra.rs). The probe is read from its copy in the
//! neighbor app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{self, ListNewLineExtraCode};
use al_test_cli::report::Outcome;

/// The corpus probe, whole, as the neighbor app holds it (its first line says so).
const PROBE: &str = include_str!("../../../../tests/neighbors/8712-new-line-extra-code/src/Probe.al");

/// The neighbors just past the cells, each with BC's answer (3 runs of 3 on BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/8712-new-line-extra-code/src/Neighbors.al");

/// `r`, the outcome of test `name`, is main's refusal at the landing's refresh.
pub(super) fn assert_main_refusal(name: &str, r: &Outcome) {
    assert!(
        matches!(r, Outcome::NotRun(why) if why.starts_with("CurrPage.Update on a page that shows no row")),
        "{name}: {r:?}"
    );
}

/// The outcome of each test of codeunit `codeunit` in `src`, with the assumptions it ran under.
pub(super) fn outcomes(src: &str, codeunit: &str) -> Vec<(String, Outcome, Vec<Assumption>)> {
    outcomes_each(src, &[codeunit]).remove(0)
}

/// `outcomes` of each of `codeunits`, in their order, with `src` compiled once.
pub(super) fn outcomes_each(src: &str, codeunits: &[&str]) -> Vec<Vec<(String, Outcome, Vec<Assumption>)>> {
    let l = al_testkit::compile_apps(vec![al_testkit::app(src)]);
    let engine = al_vm::Engine::new(l.program.clone(), al_testkit::blocked(&l));
    codeunits
        .iter()
        .map(|codeunit| run_outcomes(&l, &engine, codeunit))
        .collect()
}

fn run_outcomes(
    l: &al_sema::lower::Lowered,
    engine: &std::sync::Arc<al_vm::Engine>,
    codeunit: &str,
) -> Vec<(String, Outcome, Vec<Assumption>)> {
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.name == codeunit)
        .expect("the codeunit");
    let mut hits = Vec::new();
    let outcomes = al_testrun::runtime::run_codeunit_full(
        engine,
        l,
        oi,
        None,
        al_testrun::isolation::TestIsolation::Codeunit,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut hits,
        None,
        al_testrun::host::RunClock::begin(),
    );
    assert!(!outcomes.is_empty());
    outcomes
        .into_iter()
        .map(|(n, o)| {
            let marks = hits
                .iter()
                .find(|(h, _)| *h == n)
                .map(|(_, m)| m.clone())
                .unwrap_or_default();
            (n, o, marks)
        })
        .collect()
}

/// The measured cells pass, flagged by list-new-line-extra-code: the repro of 8712 (a modify through another record between
/// the save and `Update(false)`) on an empty group and with a row before; the repro of 8713 (a field set before
/// the save) on an empty group and with a row before; a field the table field sets; `Update(true)` after a field set; a field set
/// after the save, which `Update(false)` drops; a write of another table after the save; the field the table field sets, the
/// field set after the save and the write of another table also with a row before the line (review of #8720, point 3).
#[test]
fn issue_8712_probe_cells() {
    let o = outcomes(PROBE, "LT NE Tests");
    for name in [
        "NewLine_SaveRecordThenModifyThroughAnotherRecord_ShowsAndSavesIt",
        "NewLine_SaveRecordThenModifyThroughAnotherRecord_RowBefore_ShowsAndSavesIt",
        "NewLine_FieldSetBeforeSaveRecord_ShowsAndSavesIt",
        "NewLine_FieldSetBeforeSaveRecord_RowBefore_ShowsAndSavesIt",
        "NewLine_TableFieldSetsFieldBeforeSaveRecord_ShowsAndSavesIt",
        "NewLine_FieldSetThenUpdateTrue_ShowsAndSavesIt",
        "NewLine_FieldSetAfterSaveRecord_UpdateFalseReadsTheStoredRow",
        "NewLine_SaveRecordThenWriteAnotherTable_ShowsAndSavesTheRow",
        "NewLine_TableFieldSetsFieldBeforeSaveRecord_RowBefore_ShowsAndSavesIt",
        "NewLine_FieldSetAfterSaveRecord_RowBefore_UpdateFalseReadsTheStoredRow",
        "NewLine_SaveRecordThenWriteAnotherTable_RowBefore_ShowsAndSavesTheRow",
        "NewLine_SaveRecordModifyThroughAnotherRecordThenUpdateTrue_SaveWritesRecOverIt",
        "NewLine_SaveRecordThenModifyThroughAnotherRecord_OpenEdit_ShowsAndSavesIt",
        "NewLine_ModifyThroughAnotherRecordBeforeSaveRecord_SaveWritesRecOverIt",
    ] {
        let (_, r, marks) = o.iter().find(|(n, _, _)| n == name).expect("the test");
        assert_eq!(*r, Outcome::Pass, "{name}");
        assert!(marks.contains(&ListNewLineExtraCode), "{name}: {marks:?}");
    }
}

/// Code just past the cells is refused, also where BC's answer follows the same rule: the row and Rec both changed between the
/// save and `Update(false)` (through another record, or through `Rec.Modify()`), another row of the page's table changed, Rec's
/// view changed, `Update(true)` with a row before, a page with a trigger, and code after the `CurrPage.Update` (a modify through
/// another record after `Update(false)` or `Update(true)`, a field set after `Update(false)`; review of #8720, points 1 and 2).
/// A write of another table before the save, by the table field or the control, runs since ListNewLineWritesOtherTable.al
/// measures it (`outside_fb_8735.rs`). The row the control's OnValidate rewrote through another record before the save
/// (`Inserted::Rewritten`, measured at :443 under Page.RunModal with SaveRecord) is refused under TestPage.OpenEdit and before
/// `Update(true)` without SaveRecord (al-runner issue 8812).
#[test]
fn issue_8712_neighbors_are_refused() {
    let o = outcomes(NEIGHBORS, "LT NN Tests");
    assert_eq!(o.len(), 13);
    let other_tables = [
        "NewLine_TableFieldWritesAnotherTable_ShowsAndSavesTheRow",
        "NewLine_WriteAnotherTableBeforeSaveRecord_ShowsAndSavesTheRow",
    ];
    let ran: Vec<_> = o
        .iter()
        .filter(|(name, r, marks)| match other_tables.contains(&name.as_str()) {
            true => !(*r == Outcome::Pass && marks.contains(&Assumption::ListNewLineWritesOtherTable)),
            false => !matches!(r, Outcome::NotRun(_)),
        })
        .map(|(name, r, _)| format!("{name}: {r:?}"))
        .collect();
    assert!(ran.is_empty(), "{ran:#?}");
    // The rewritten row's two refusals and where they come from: the effect gate's (`extra_code_cell`) under OpenEdit, and
    // the view without the line for Update(true), which the rewritten row's view never takes (`code_inserted_cell`).
    for (name, reason) in [
        (
            "NewLine_RewrittenBeforeSaveRecord_OpenEdit_Refused",
            "CurrPage.SaveRecord or Update(true) on the new line",
        ),
        (
            "NewLine_RewrittenThenUpdateTrue_Refused",
            "CurrPage.Update on a page that shows no row",
        ),
    ] {
        let (_, r, _) = o.iter().find(|(n, _, _)| n == name).expect("the test");
        assert!(
            matches!(r, Outcome::NotRun(why) if why.starts_with(reason)),
            "{name}: {r:?}"
        );
    }
}
