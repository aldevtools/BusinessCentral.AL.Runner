//! al-runner issue 10407: the part refill gate of al-runner issue 10256 (`part_update_left_view.rs`, `part_refill_pins.rs`) on
//! more routes, a header card and the host step that asks the part's Update. The corpus probes pages/parts/
//! PartRefillTrappedRun.al (corpus pull request 2008, merged, not pinned yet) and PartRefillHostStep.al (corpus pull request
//! 2031, merged), green on a local Business Central of each major the corpus CI requires; one copy each in the neighbor app of
//! this change with the objects of PartRefillCardAction.al they use, and the shapes next to them. When the probes are pinned,
//! delete the probes' tests here and read the objects from the corpus files.

use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;
// Each test of `codeunit` in `src` (with the stand-in Assert), each alone: its outcome and the assumptions it ran through.
use super::outside_fb_repros::assert_stub_outcomes as outcomes;

const PROBE: &str = concat!(
    include_str!("../../../../tests/neighbors/10407-trapped-run-part-refill/src/PfuObjects.al"),
    include_str!("../../../../tests/neighbors/10407-trapped-run-part-refill/src/Probe.al"),
    include_str!("../../../../tests/neighbors/10407-trapped-run-part-refill/src/HostStep.al")
);
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/10407-trapped-run-part-refill/src/Neighbors.al");

type Outcomes = [(String, Outcome, Vec<Assumption>)];

fn outcome_of<'a>(list: &'a Outcomes, name: &str) -> &'a (String, Outcome, Vec<Assumption>) {
    list.iter()
        .find(|(n, ..)| n == name)
        .unwrap_or_else(|| panic!("no test {name} in {list:#?}"))
}

fn assert_flagged_pass(list: &Outcomes, name: &str) {
    let (_, o, marks) = outcome_of(list, name);
    assert!(
        *o == Outcome::Pass && marks.as_slice() == [Assumption::PartLeftViewTestFilter],
        "{name}: {o:?} {marks:?}"
    );
}

/// The controls never meet the refusal: a pass that runs through no part refill assumption, as on main.
fn assert_control_pass(list: &Outcomes, name: &str) {
    let (_, o, marks) = outcome_of(list, name);
    assert!(
        *o == Outcome::Pass && !marks.contains(&Assumption::PartLeftViewTestFilter),
        "{name}: {o:?} {marks:?}"
    );
}

fn assert_refused(list: &Outcomes, name: &str, how: &str) {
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

/// The Card and the Select Card of PartRefillCardAction.al opened by a trapped Page variable Run() or a trapped static
/// Page.Run: the tests that filter the part before the action meet the refusal and pass through the assumption; the control
/// without that filter (in the copy's codeunit "LT PFT Route Controls") never meets it.
#[test]
fn issue_10407_the_trapped_routes_find_the_filtered_row() {
    let list = outcomes(PROBE, "LT PFT Route Tests");
    for name in [
        "TrappedPageVarRun_FilterBeforeAction_FirstFindsFilteredRow",
        "TrappedStaticRun_FilterBeforeAction_FirstFindsFilteredRow",
        "TrappedPageVarRun_OtherComponentAfterAction_FirstFindsIt",
        "TrappedPageVarRun_SelectedBeforeAction_FirstFindsRefilledRow",
        "TrappedStaticRun_SelectedBeforeAction_FirstFindsRefilledRow",
        "TrappedPageVarRun_SetValueBeforeAction_FirstFindsFilteredRow",
        "TrappedStaticRun_SetValueBeforeAction_FirstFindsFilteredRow",
    ] {
        assert_flagged_pass(&list, name);
    }
    let controls = outcomes(PROBE, "LT PFT Route Controls");
    assert_control_pass(
        &controls,
        "TrappedPageVarRun_NoFilterBeforeAction_FirstFindsFilteredRow",
    );
}

/// The header card, opened with OpenEdit and by a trapped Page variable Run(), its part filled by the header's SetValues:
/// both actions, without a write and with Selected set on the held row before the action, pass through the assumption; the
/// control without the test's filter before the action, the reads after each header SetValue, the test's filter and First
/// without an action, and Propose without a header SetValue, each on both routes (in the copy's codeunit "LT PFT Header
/// Controls"), never meet the refusal.
#[test]
fn issue_10407_the_header_card_finds_the_filtered_row() {
    let list = outcomes(PROBE, "LT PFT Header Tests");
    for name in [
        "OpenEdit_HeaderSetValues_FilterBeforeAction_FirstFindsFilteredRow",
        "TrappedPageVarRun_HeaderSetValues_FilterBeforeAction_FirstFindsFilteredRow",
        "OpenEdit_HeaderSetValues_SelectedBeforeAction_SelectedKept",
        "TrappedPageVarRun_HeaderSetValues_SelectedBeforeAction_SelectedKept",
        "TrappedPageVarRun_HeaderSetValues_HostUpdateOnly_SelectedKept",
        "TrappedPageVarRun_HeaderSetValues_HostUpdateOnly_FirstFindsFilteredRow",
        "OpenEdit_HeaderSetValues_HostUpdateOnly_SelectedKept",
        "OpenEdit_HeaderSetValues_HostUpdateOnly_FirstFindsFilteredRow",
    ] {
        assert_flagged_pass(&list, name);
    }
    let controls = outcomes(PROBE, "LT PFT Header Controls");
    for name in [
        "TrappedPageVarRun_HeaderSetValues_NoFilterBeforeAction_FirstFindsFilteredRow",
        "TrappedPageVarRun_HeaderSetValues_ReadAtEachStep",
        "OpenEdit_HeaderSetValues_ReadAtEachStep",
        "OpenEdit_HeaderSetValues_FilterWithoutAction_FirstFindsFilteredRow",
        "TrappedPageVarRun_HeaderSetValues_FilterWithoutAction_FirstFindsFilteredRow",
        "OpenEdit_NoHeaderSetValue_FilterBeforeAction_FirstFindsFilteredRow",
        "TrappedPageVarRun_NoHeaderSetValue_FilterBeforeAction_FirstFindsFilteredRow",
    ] {
        assert_control_pass(&controls, name);
    }
}

/// A host step in place of the action (the copy of pages/parts/PartRefillHostStep.al): the Card's GoToRecord on OpenEdit and
/// OpenView, main's path, and a second Demand Date SetValue on the header card, on OpenEdit and the trapped Page variable
/// Run(), without a write and after Selected set on the held row, pass through the assumption.
#[test]
fn issue_10407_a_measured_host_step_in_place_of_the_action_finds_the_filtered_row() {
    let list = outcomes(PROBE, "LT PFS Host Step Tests");
    for name in [
        "OpenEdit_CardGoToRecordInPlaceOfAction_FirstFindsFilteredRow",
        "OpenView_CardGoToRecordInPlaceOfAction_FirstFindsFilteredRow",
        "OpenEdit_HeaderSetValues_DemandDateInPlaceOfAction_FirstFindsFilteredRow",
        "TrappedPageVarRun_HeaderSetValues_DemandDateInPlaceOfAction_FirstFindsFilteredRow",
    ] {
        assert_flagged_pass(&list, name);
    }
    // The Selected write on the part's row, then the host's Demand Date SetValue: the part's edited row is saved before the
    // host field validates (`part-row-saved-before-host-set-value`), a step of its own in the chain.
    for name in [
        "OpenEdit_HeaderSetValues_SelectedThenDemandDate_FirstFindsFilteredRow",
        "TrappedPageVarRun_HeaderSetValues_SelectedThenDemandDate_FirstFindsFilteredRow",
    ] {
        let (_, o, marks) = outcome_of(&list, name);
        assert!(
            *o == Outcome::Pass
                && marks.as_slice()
                    == [
                        Assumption::PartLeftViewTestFilter,
                        Assumption::PartRowSavedBeforeHostSetValue
                    ],
            "{name}: {o:?} {marks:?}"
        );
    }
}

/// A fact no cell measured keeps the refusal: the Round Card on a trapped route, a Page variable run without SetTableView, the
/// header card on a route it was not measured on (a trapped static Page.Run, OpenView), Selected set to false, a filter on
/// Line No., a move or read after First no cell made, and an Update asked by a host step no cell measured on that route
/// (GoToRecord on the Card opened by a trapped Page variable Run()).
#[test]
fn issue_10407_shapes_no_cell_measured_stay_refused() {
    let list = outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT PFT Neighbors");
    for (name, how) in [
        ("RoundCardTrappedPageVarRun", "First"),
        ("CardTrappedPageVarRunWithoutSetTableView", "First"),
        ("HeaderCardTrappedStaticRun", "First"),
        ("HeaderCardOpenView", "First"),
        ("HeaderCardSelectedSetToFalse", "First"),
        ("HeaderCardFilterOnLineNo", "First"),
        ("HeaderCardNextAfterFirst", "Next"),
        ("HeaderCardValueOfLineNoAfterFirst", "Value"),
        ("CardTrappedGoToRecordInPlaceOfAction", "First"),
    ] {
        assert_refused(&list, name, how);
    }
}

/// The header card's objects are compared as written: a fill that deletes the part's rows, `ShowData` without its `SetRange`,
/// a header control more, or a part table field more keeps the refusal at the probe's First.
#[test]
fn issue_10407_the_header_card_changed_in_its_code_stays_refused() {
    for (what, from, to) in [
        (
            "part fill",
            "        Demand := NewDemand;\n        Rounds += 1;\n        Rec.Reset();\n",
            "        Demand := NewDemand;\n        Rounds += 1;\n        Rec.Reset();\n        Rec.DeleteAll();\n",
        ),
        (
            "part procedure",
            "    procedure ShowData()\n    begin\n        Rec.SetRange(\"Item No.\", ItemNo);\n",
            "    procedure ShowData()\n    begin\n",
        ),
        (
            "host control",
            "            part(Lines; \"LT PFT Lines\")",
            "            field(Again; Rec.\"No.\")\n            {\n                ApplicationArea = All;\n            }\n            part(Lines; \"LT PFT Lines\")",
        ),
        (
            "part table field",
            "table 79084 \"LT PFT Line\"\n{\n    DataClassification = CustomerContent;\n\n    fields\n    {\n",
            "table 79084 \"LT PFT Line\"\n{\n    DataClassification = CustomerContent;\n\n    fields\n    {\n        field(9; Note; Text[30]) { }\n",
        ),
    ] {
        assert_eq!(PROBE.matches(from).count(), 1, "{what}");
        let src = PROBE.replacen(from, to, 1);
        let list = outcomes(&src, "LT PFT Header Tests");
        assert_refused(
            &list,
            "TrappedPageVarRun_HeaderSetValues_FilterBeforeAction_FirstFindsFilteredRow",
            "First",
        );
    }
}
