//! al-runner issue 8537: a ListPart on a temporary table that the host's OnAfterGetCurrRecord clears and refills, each step ending
//! with the part's own `CurrPage.Update(false)`, then the test's own `Filter.SetFilter` on the part and a move or a read. The
//! corpus probe (tests/al-language/pages/parts/PartRefillTestFilter.al: corpus pull request 1474, merged, not pinned yet, plus
//! the two-field key cell of corpus pull request 1475, merged, and the styled part of corpus pull request 1534, open, for al-runner
//! issue 8704; green 11/11 on a local Business Central 29.1) with a stand-in for
//! the corpus's Assert, and the reporter's repro (green on Business Central 29.1).
//! The calls the probe did not make after the test's filter keep the refusal of `part_update_left_view.rs`. When the probe is
//! pinned, delete the probe's test and read the objects from the corpus file.

use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;
// Each test of `codeunit` in `src` (with the stand-in Assert), each alone: its outcome and the assumptions it ran through.
use super::outside_fb_repros::assert_stub_outcomes as outcomes;

/// The probe's objects and tests, from the neighbor app of al-runner PR 8542 (one copy for this test and the neighbor check).
const PROBE: &str = concat!(
    include_str!("../../../../tests/neighbors/fix-8537-part-refill-first/src/ProbeObjects.al"),
    include_str!("../../../../tests/neighbors/fix-8537-part-refill-first/src/ProbeTests.al")
);
const REPRO: &str = include_str!("../fixtures/outside-fb/Issue8537.al");

fn outcome_of<'a>(
    list: &'a [(String, Outcome, Vec<Assumption>)],
    name: &str,
) -> &'a (String, Outcome, Vec<Assumption>) {
    list.iter()
        .find(|(n, ..)| n == name)
        .unwrap_or_else(|| panic!("no test {name} in {list:#?}"))
}

fn assert_flagged_pass(list: &[(String, Outcome, Vec<Assumption>)], name: &str) {
    let (_, o, marks) = outcome_of(list, name);
    assert!(
        *o == Outcome::Pass && marks.as_slice() == [Assumption::PartLeftViewTestFilter],
        "{name}: {o:?} {marks:?}"
    );
}

/// The probe's eight refill tests that meet the refusal pass through the assumption. Two never meet it and pass unmarked, as on
/// main: the host's Next reads the part's rows again before the test's filter, and without a new filter the rows differ from
/// the held ones.
#[test]
fn issue_8537_the_tests_filter_reads_the_refilled_rows() {
    let list = outcomes(PROBE, "LT PR Tests");
    for name in [
        "PartRefill_WorksheetActionThenFilterFirst_FindsRefilledRow",
        "PartRefill_WorksheetActionThenFilterRead_ShowsRefilledRow",
        "PartRefill_WorksheetActionThenFilterFirstNextPrevious_StayOnRefilledRow",
        "PartRefill_WorksheetActionThenFilterLast_FindsRefilledRow",
        "PartRefill_ListActionThenFilterFirst_FindsRefilledRow",
        "PartRefill_BackgroundTaskActionThenFilterFirst_FindsRefilledRow",
        "PartRefill_TriggerPartActionThenFilterFirst_FindsRefilledRow",
        "PartRefill_TypedKeyTriggerPartActionThenFilterFirst_FindsRefilledRow",
        // Corpus PR 1534 (al-runner issue 8704): the plain part with StyleExpr set in its OnAfterGetRecord.
        "PartRefill_StyledPartActionThenFilterFirst_FindsRefilledRow",
    ] {
        assert_flagged_pass(&list, name);
    }
    for name in [
        "PartRefill_WorksheetHostNextThenFilterFirst_FindsRowOfNextResource",
        "PartRefill_WorksheetActionThenFirstWithoutFilter_ResetDropsTheFilter",
    ] {
        let (_, o, marks) = outcome_of(&list, name);
        assert!(*o == Outcome::Pass && marks.is_empty(), "{name}: {o:?} {marks:?}");
    }
}

#[test]
fn issue_8537_reporters_repro_passes_flagged() {
    let list = outcomes(REPRO, "Repro Part Refill Tests");
    assert_flagged_pass(&list, "RefreshRefillsPartThenFirstFindsFilteredRow");
}

/// The repro of al-runner issue 8704 (green on Business Central 29.1): the repro of issue 8537 with `StyleExpr = LoadStyle` on
/// Allocated Qty. and a part OnAfterGetRecord that sets it.
fn repro_8704() -> String {
    let mut src = REPRO.to_string();
    for (from, to) in [
        (
            "field(\"Allocated Qty.\"; Rec.\"Allocated Qty.\") { }",
            "field(\"Allocated Qty.\"; Rec.\"Allocated Qty.\") { StyleExpr = LoadStyle; }",
        ),
        (
            "    var\n        ResourceNo: Code[20];\n        LinesLoaded: Boolean;\n",
            "    trigger OnAfterGetRecord()\n    begin\n        LoadStyle := 'Standard';\n        if Rec.\"Allocated Qty.\" > 20 then\n            LoadStyle := 'Unfavorable';\n    end;\n\n    var\n        ResourceNo: Code[20];\n        LinesLoaded: Boolean;\n        LoadStyle: Text;\n",
        ),
        (
            "procedure RefreshRefillsPartThenFirstFindsFilteredRow()",
            "procedure RefreshRefillsStyledPartThenFirstFindsFilteredRow()",
        ),
    ] {
        assert_eq!(src.matches(from).count(), 1, "{from}");
        src = src.replacen(from, to, 1);
    }
    src
}

#[test]
fn issue_8704_reporters_repro_passes_flagged() {
    let list = outcomes(&repro_8704(), "Repro Part Refill Tests");
    assert_flagged_pass(&list, "RefreshRefillsStyledPartThenFirstFindsFilteredRow");
}

/// The styled part of corpus PR 1534 with its style computed with another threshold, or with the StyleExpr on Period Start
/// instead of Allocated Qty. (no cell had either; `ObjectNeighbors.al` of the neighbor app) keeps the refusal at its First.
#[test]
fn issue_8704_a_styled_part_with_other_code_stays_refused() {
    const OBJECT_NEIGHBORS: &str =
        include_str!("../../../../tests/neighbors/fix-8537-part-refill-first/src/ObjectNeighbors.al");
    let list = outcomes(&format!("{PROBE}\n{OBJECT_NEIGHBORS}"), "LT PR NB Object Neighbors");
    for name in ["StyledPart_OtherThreshold_First", "StyledPart_StyleOnPeriodStart_First"] {
        assert_refused(&list, name, "First");
    }
}

/// Calls the probe did not make after the test's filter, on the probe's objects: the neighbor app of al-runner PR 8542, one
/// copy for this test and the neighbor check. Each one sets up the measured shape (the action refilled the part, then the
/// test's own filter) and then makes one call no cell made, or a move or read one cell measured on another cell.
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/fix-8537-part-refill-first/src/CallNeighbors.al");

fn assert_refused(list: &[(String, Outcome, Vec<Assumption>)], name: &str, how: &str) {
    match &outcome_of(list, name).1 {
        Outcome::NotRun(why) => assert!(
            why.contains(&format!(
                "{how}() on a part whose view no longer started with the rows it holds when its own CurrPage.Update was asked"
            )),
            "{name}: {why}"
        ),
        other => panic!("{name}: expected a refusal, got {other:?}"),
    }
}

#[test]
fn issue_8537_calls_no_cell_made_after_the_tests_filter_stay_refused() {
    let list = outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT PR Neighbors");
    for (name, how) in [
        ("NextRightAfterTheFilter", "Next"),
        ("PreviousRightAfterFirst", "Previous"),
        ("NextAfterLast", "Next"),
        ("GoToKeyAfterTheFilter", "GoToKey"),
        ("AssertEqualsAfterTheFilter", "AssertEquals"),
        ("AscendingAfterTheFilter", "First"),
        // A test call on the host or on another page between the filter and the part's calls ends the steps.
        ("HostReadBetweenFilterAndFirst", "First"),
        ("OtherPageBetweenFilterAndFirst", "First"),
        ("HostReadBetweenFirstAndARead", "AsDecimal"),
        // A move or read one cell measured, on a cell that did not: Last on the List host, Next on the trigger part, a Value read
        // on the plain part, and a Value read of the trigger part's QtyText before First.
        ("LastOnTheListHost", "Last"),
        ("NextOnTheTriggerPart", "Next"),
        ("ValueReadOfAPlainPartField", "Value"),
        ("ValueReadBeforeFirst", "Value"),
        // An AsDate or AsDecimal read one cell made, on another cell or of another control: right after the filter on the List
        // host and on the trigger part, and QtyText's AsDecimal after First.
        ("ReadWithoutMoveOnTheListHost", "AsDecimal"),
        ("ReadWithoutMoveOnTheTriggerPart", "AsDecimal"),
        ("QtyTextAsDecimalAfterFirst", "AsDecimal"),
    ] {
        assert_refused(&list, name, how);
    }
}

/// Nothing waits, so main's answer stays, unmarked: the reopened page's part reads its rows fresh, and a two-day filter's
/// refill reads the rows the part held (its second Update finds them again, `note_part_update_left_view`).
#[test]
fn issue_8537_shapes_where_nothing_waits_keep_mains_answer() {
    let list = outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT PR Neighbors");
    for name in ["FirstAfterReopen", "RangeFilter"] {
        let (_, o, marks) = outcome_of(&list, name);
        assert!(*o == Outcome::Pass && marks.is_empty(), "{name}: {o:?} {marks:?}");
    }
}

/// A part trigger set no cell had (OnAfterGetCurrRecord and OnAfterGetRecord) keeps the refusal at the probe's First.
#[test]
fn issue_8537_a_part_with_other_triggers_stays_refused() {
    let src = PROBE.replacen("trigger OnOpenPage()", "trigger OnAfterGetCurrRecord()", 1);
    assert_ne!(src, PROBE);
    let list = outcomes(&src, "LT PR Tests");
    assert_refused(
        &list,
        "PartRefill_TriggerPartActionThenFilterFirst_FindsRefilledRow",
        "First",
    );
}

/// A part over a stored table (no cell had one) keeps the refusal at the probe's First.
#[test]
fn issue_8537_a_part_over_a_stored_table_stays_refused() {
    let src = PROBE
        .replace("TableType = Temporary;", "")
        .replace("SourceTableTemporary = true;", "");
    assert!(!src.contains("TableType = Temporary") && !src.contains("SourceTableTemporary"));
    let list = outcomes(&src, "LT PR Tests");
    assert_refused(
        &list,
        "PartRefill_WorksheetActionThenFilterFirst_FindsRefilledRow",
        "First",
    );
}

/// The two-field key part without its two triggers (no cell had that combination) keeps the refusal at the probe's First.
#[test]
fn issue_8537_a_two_field_key_part_without_triggers_stays_refused() {
    let (head, rest) = PROBE.split_once("page 97113").expect("the typed part");
    let (part, tail) = rest.split_once("page 97114").expect("the typed host");
    let part = part
        .replace("trigger OnOpenPage()", "procedure NoOpenPage()")
        .replace("trigger OnAfterGetRecord()", "procedure NoAfterGetRecord()");
    let src = format!("{head}page 97113{part}page 97114{tail}");
    let list = outcomes(&src, "LT PR Tests");
    assert_refused(
        &list,
        "PartRefill_TypedKeyTriggerPartActionThenFilterFirst_FindsRefilledRow",
        "First",
    );
}

/// The objects are compared as written, not only by their trigger names (`part_refill_pins.rs`): the repro with one statement
/// less in a part procedure, one more control on the host, or the part's table with one more field keeps the refusal.
#[test]
fn issue_8537_the_repro_changed_in_its_code_stays_refused() {
    for (what, from, to) in [
        ("part procedure", "if Rec.FindFirst() then;", "if Rec.FindLast() then;"),
        (
            "host control",
            "field(\"Resource No.\"; Rec.\"Resource No.\") { }",
            "field(\"Resource No.\"; Rec.\"Resource No.\") { }\n                field(Other; Rec.\"No.\") { }",
        ),
        (
            "part table field",
            "field(2; \"Allocated Qty.\"; Decimal) { }",
            "field(2; \"Allocated Qty.\"; Decimal) { }\n        field(3; Note; Text[30]) { }",
        ),
    ] {
        assert!(REPRO.contains(from), "{what}");
        let src = REPRO.replacen(from, to, 1);
        let list = outcomes(&src, "Repro Part Refill Tests");
        assert_refused(&list, "RefreshRefillsPartThenFirstFindsFilteredRow", "First");
    }
}

/// The two-field key part whose refill inserts a Day and a Week row for each day (no cell had two rows in the filtered view):
/// the filter on Period Start leaves two rows, and First keeps the refusal.
#[test]
fn issue_8537_two_rows_left_by_the_filter_stay_refused() {
    let from = "            Rec.\"Period Type\" := Rec.\"Period Type\"::Day;\n            Evaluate(Rec.\"Period Start\", DayKey, 9);\n            Evaluate(Rec.\"Allocated Qty.\", Results.Get(DayKey), 9);\n            Rec.Insert();";
    assert!(PROBE.contains(from));
    let to =
        format!("{from}\n            Rec.\"Period Type\" := Rec.\"Period Type\"::Week;\n            Rec.Insert();");
    let list = outcomes(&PROBE.replacen(from, &to, 1), "LT PR Tests");
    assert_refused(
        &list,
        "PartRefill_TypedKeyTriggerPartActionThenFilterFirst_FindsRefilledRow",
        "First",
    );
}

/// al-runner issue 10256: a Card host's OnAfterGetRecord and its action call the part's `Refill` (Reset, DeleteAll, Insert,
/// SetRange on the host's item, `CurrPage.Update(false)`); the test filtered the part on a non-key field before the action and
/// sets the filter again after it. The corpus probe pages/parts/PartRefillCardAction.al (corpus pull request 1918, open), one
/// copy in the neighbor app of this change, and the reporter's repro (green on Business Central 29.0).
const CARD_PROBE: &str = include_str!("../../../../tests/neighbors/10256-part-filter-update/src/Probe.al");
const CARD_NEIGHBORS: &str = include_str!("../../../../tests/neighbors/10256-part-filter-update/src/Neighbors.al");
const REPRO_10256: &str = include_str!("../fixtures/outside-fb/Issue10256.al");

#[test]
fn issue_10256_reporters_repro_passes() {
    let src = format!(
        "{REPRO_10256}\n{}",
        include_str!("../fixtures/outside-fb/LibraryAssert.al")
    );
    let list = al_testkit::outcomes_and_marks_alone_in(&src, "Repro Part Filter Update Test");
    assert_flagged_pass(
        &list,
        "FirstFindsTheFilteredRowAfterTheActionWhenThePartWasFilteredBefore",
    );
    let (_, o, marks) = outcome_of(
        &list,
        "FirstFindsTheFilteredRowAfterTheActionWhenThePartWasNotFilteredBefore",
    );
    assert!(*o == Outcome::Pass && marks.is_empty(), "{o:?} {marks:?}");
}

/// The probe's tests that filter the part before the action meet the refusal and pass through the assumption (the held row
/// first in the view, and a write to the held row before the action too, on the Card and on the Select Card); the controls without that filter, or with another filter or none
/// after the action (in the copy's codeunit "LT PFU Controls"), never meet it and pass unmarked, as on main.
#[test]
fn issue_10256_the_card_cells_find_the_filtered_row() {
    let list = outcomes(CARD_PROBE, "LT PFU Tests");
    for name in [
        "CardPartRefill_FilterBeforeActionOpenEdit_FirstFindsFilteredRow",
        "CardPartRefill_FilterBeforeActionOpenView_FirstFindsFilteredRow",
        "CardPartRefill_RoundsFilterBeforeActionOpenEdit_FirstFindsRefilledRow",
        "CardPartRefill_RoundsFilterBeforeActionOpenView_FirstFindsRefilledRow",
        "CardPartRefill_RoundsHeldRowFirstInView_FirstFindsRefilledRow",
        "CardPartRefill_SelectedBeforeActionOpenEdit_FirstFindsRefilledRow",
        "CardPartRefill_SelectedBeforeActionOpenView_SetValue",
        "CardPartRefill_HeldRowFirstInViewOpenEdit_FirstFindsFilteredRow",
        "CardPartRefill_SetValueBeforeActionOpenEdit_FirstFindsFilteredRow",
        "CardPartRefill_SetValueBeforeActionOpenView_FirstFindsFilteredRow",
    ] {
        assert_flagged_pass(&list, name);
    }
    let controls = outcomes(CARD_PROBE, "LT PFU Controls");
    for name in [
        "CardPartRefill_NoFilterBeforeActionOpenEdit_FirstFindsFilteredRow",
        "CardPartRefill_RoundsNoFilterBeforeActionOpenEdit_FirstFindsRefilledRow",
        "CardPartRefill_RoundsOtherFilterAfterAction_FirstFindsRefilledRow",
        "CardPartRefill_RoundsNoFilterAgain_FirstAfterAction",
        "CardPartRefill_OtherFilterAfterActionOpenEdit_FirstFindsFilteredRow",
        "CardPartRefill_NoFilterAgainOpenEdit_FirstAfterAction",
    ] {
        let (_, o, marks) = outcome_of(&controls, name);
        assert!(*o == Outcome::Pass && marks.is_empty(), "{name}: {o:?} {marks:?}");
    }
    // The probe reads the part's fields after Invoke, before the test's filter: a read no Card cell admits, refused alike
    // on main.
    assert_refused(
        &controls,
        "CardPartRefill_RoundsReadAtEachStep_RoundAfterInvokeFilterAndFirst",
        "Value",
    );
}

/// A call or a fact no Card cell measured keeps the refusal: a move or read the cells did not make after the filter, another
/// filter, a test call on the host between the filter and First, a host the test did not open itself, and a write to the part
/// before the action other than the one its cell made (a code inside the filter or in lowercase, another control, two writes,
/// a write on the Round Card, Selected set to false, the Select Card without its write).
#[test]
fn issue_10256_shapes_no_card_cell_measured_stay_refused() {
    let list = outcomes(&format!("{CARD_PROBE}\n{CARD_NEIGHBORS}"), "LT PFU Neighbors");
    for (name, how) in [
        ("NextAfterFirst", "Next"),
        ("LastAfterTheFilter", "Last"),
        ("ValueOfLineNoAfterFirst", "Value"),
        ("ValueBeforeFirst", "Value"),
        ("FilterOnLineNo", "First"),
        ("FilterAsAPattern", "First"),
        ("TestFilterOnItemNoToo", "First"),
        ("HostReadBetweenFilterAndFirst", "First"),
        ("HostRunByPageRun", "First"),
        ("WriteKeepsTheRowInTheFilter", "First"),
        ("WriteOfALowercaseCode", "First"),
        ("TwoWrites", "First"),
        ("WriteOnTheRoundCard", "First"),
        ("SelectedSetToFalse", "First"),
        ("SelectCardWithoutAWrite", "First"),
    ] {
        assert_refused(&list, name, how);
    }
    // A write to the key moves the row: the action's save of it refuses first, as on main.
    match &outcome_of(&list, "WriteOnLineNo").1 {
        Outcome::NotRun(why) => assert!(
            why.contains("a page saves a changed row that is no longer stored"),
            "{why}"
        ),
        other => panic!("WriteOnLineNo: expected a refusal, got {other:?}"),
    }
}

/// The Card cells' objects are compared as written: the part's `Refill` without its `SetRange`, the host with one more
/// control, or the part's table with one more field keeps the refusal at the probe's First.
#[test]
fn issue_10256_the_card_cell_changed_in_its_code_stays_refused() {
    for (what, from, to) in [
        ("part procedure", "        Rec.SetRange(\"Item No.\", ItemNo);\n", ""),
        (
            "host control",
            "            part(Lines; \"LT PFU Lines\")",
            "            field(Again; Rec.\"No.\")\n            {\n                ApplicationArea = All;\n            }\n            part(Lines; \"LT PFU Lines\")",
        ),
        (
            "part table field",
            "        field(3; \"Component No.\"; Code[20])\n        {\n            DataClassification = CustomerContent;\n        }\n    }",
            "        field(3; \"Component No.\"; Code[20])\n        {\n            DataClassification = CustomerContent;\n        }\n        field(9; Note; Text[30]) { }\n    }",
        ),
    ] {
        assert!(CARD_PROBE.contains(from), "{what}");
        let src = CARD_PROBE.replacen(from, to, 1);
        let list = outcomes(&src, "LT PFU Tests");
        assert_refused(
            &list,
            "CardPartRefill_FilterBeforeActionOpenEdit_FirstFindsFilteredRow",
            "First",
        );
    }
}
