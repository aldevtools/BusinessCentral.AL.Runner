//! Which closes of a SaveValues request page run when a reportextension that changes the run has fields on it (al-vm
//! `pages/open/values.rs` `refuse_ext_save_values_close`). OK with a Boolean and a Text is
//! corpus:"LT CH Report Leads"/SaveValues_ExtensionFields_SecondRun; the other closes, a caller's value and a second RunModal
//! after a handler error are corpus pull request 2736 (assumption `report-ext-save-values`). What it does not measure refuses.

use super::field_extension_package_ids::run_isolated;
use super::user_reports::run_with_deps;
use al_builtins::assumptions::Assumption;
use al_sema::workspace::AppKind;
use al_test_cli::report::Outcome;
use al_testrun::isolation::TestIsolation;

const APP_ID: &str = "10582000-0000-4000-8000-000000010582";

#[test]
fn a_close_runs_only_where_its_store_is_measured_or_unseen() {
    let outcomes = run_with_deps(
        &[],
        &include_str!("../fixtures/savevalues-reportext-close.al").replace("\"SVX Tests\"", "T"),
    );
    assert_eq!(outcomes.len(), 24, "{outcomes:?}");
    for (name, outcome) in &outcomes {
        let refused = [
            ("_Ok_TimeSet", "closed by OK (not pinned)"),
            ("_HandlerError_FlagSet", "closed by a handler error (not pinned)"),
            (
                "_LeftOpen_FlagSet",
                "closed by a handler that left it open (not pinned)",
            ),
        ];
        // The OK stored 'raise' before OnPreReport failed, so the second run fails the same way:
        // corpus-pr2707:"RSH Tests"/RunModalAfterAnErrorInTheRun_KeepsTheCallersNote.
        if name.ends_with("Refuses_RunModalAfterAnErrorInTheRun") {
            assert!(
                matches!(outcome, Outcome::Fail(text) if text.contains("from the report")),
                "{name}: {outcome:?}"
            );
            continue;
        }
        match refused.iter().find(|(end, _)| name.ends_with(&format!("Refuses{end}"))) {
            Some((_, why)) => assert!(
                matches!(outcome, Outcome::NotRun(text) if text.contains(why)),
                "{name}: {outcome:?}"
            ),
            None => assert_eq!(outcome, &Outcome::Pass, "{name}"),
        }
    }
}

/// What OK stored stays after an error in OnPreReport, and a RunRequestPage stores nothing, also when an error follows (BC 28.5,
/// cells S_ModalPre_Get_Set and S_ModalPre_Modal_Set; corpus:"OBV Var Run Tests"/VarRunModal_OkInsideAsserterrorThenError_RowSurvivesTheRollback).
#[test]
fn what_ok_stored_stays_after_an_error_in_the_run() {
    let ids = ids(
        &[],
        r#"
report 50867 "SVE Saved"
{
    ProcessingOnly = true;
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { field(Note; Note) { ApplicationArea = All; } } }
    }
    trigger OnPreReport()
    begin
        if Note = 'raise' then
            Error('from the report');
    end;

    var
        Note: Text[30];
}

codeunit 50867 T
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Next: Text;
        Seen: Text;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure FailedRun()
    begin
        StoreX();
        Next := 'raise';
        asserterror Report.RunModal(Report::"SVE Saved");
        Stored('raise');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure RequestPageOnly()
    begin
        StoreX();
        Next := 'raise';
        asserterror begin
            if Report.RunRequestPage(Report::"SVE Saved") = '' then;
            Error('after the page');
        end;
        Stored('x');
    end;

    local procedure StoreX()
    begin
        Next := 'x';
        Report.RunModal(Report::"SVE Saved");
        Commit();
    end;

    local procedure Stored(Expected: Text)
    begin
        Next := '';
        Report.RunModal(Report::"SVE Saved");
        if Seen <> Expected then
            Error('%1 is stored', Seen);
    end;

    [RequestPageHandler]
    procedure PageHandler(var RequestPage: TestRequestPage "SVE Saved")
    begin
        Seen := RequestPage.Note.Value();
        if Next = '' then
            RequestPage.Cancel().Invoke()
        else begin
            RequestPage.Note.SetValue(Next);
            RequestPage.OK().Invoke();
        end;
    end;
}
"#,
    );
    assert_eq!(ids("FailedRun"), []);
    assert_eq!(ids("RequestPageOnly"), []);
}

/// The assumption travels with the stored values: a later test that only reads what an assumed close stored is flagged. Where
/// the close stored nothing the reader would see, the same read is clean, so the flag comes from the stored mark and not from the reading test.
#[test]
fn stored_values_of_an_assumed_close_flag_the_later_test_that_reads_them() {
    let fixture = include_str!("../fixtures/savevalues-reportext-close.al");
    let (objects, _) = fixture.split_once("codeunit 50867 \"SVX Tests\"").unwrap();
    let read_held_by_a_later_test = |changes: bool| {
        let mode = if changes { "Set" } else { "Keep" };
        let src = format!(
            r#"{objects}
codeunit 50867 T
{{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mode: Option Read,Set,Keep;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure A_Stores()
    begin
        Mode := Mode::{mode};
        Report.RunModal(Report::"SVX Saved");
        Commit();
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure B_Reads()
    begin
        Mode := Mode::Read;
        Report.RunModal(Report::"SVX Saved");
    end;

    [RequestPageHandler]
    procedure PageHandler(var RequestPage: TestRequestPage "SVX Saved")
    begin
        if Mode = Mode::Set then begin
            RequestPage.Flag.SetValue(true);
            RequestPage.Note.SetValue('x');
        end;
        if Mode = Mode::Read then
            RequestPage.Cancel().Invoke()
        else
            RequestPage.OK().Invoke();
    end;
}}
"#
        );
        let o = run_isolated(&[(APP_ID, AppKind::Workspace, &src)], TestIsolation::Codeunit, false);
        for (name, outcome, _) in &o {
            assert_eq!(outcome, &Outcome::Pass, "{name}");
        }
        o.into_iter().find(|(name, ..)| name == "B_Reads").unwrap().2
    };
    assert_eq!(read_held_by_a_later_test(false), []);
    assert_eq!(read_held_by_a_later_test(true), [Assumption::ReportExtSaveValues]);
}

/// Each test's ids, with every test passing but the ones `fails` names with a part of their error.
fn ids(fails: &[(&str, &str)], src: &str) -> impl Fn(&str) -> Vec<Assumption> {
    let o = run_isolated(&[(APP_ID, AppKind::Workspace, src)], TestIsolation::Codeunit, false);
    for (name, outcome, _) in &o {
        match fails.iter().find(|(test, _)| test == name) {
            Some((_, why)) => assert!(
                matches!(outcome, Outcome::Fail(text) if text.contains(why)),
                "{name}: {outcome:?}"
            ),
            None => assert_eq!(outcome, &Outcome::Pass, "{name}"),
        }
    }
    move |test| o.iter().find(|(name, ..)| name == test).unwrap().2.clone()
}

/// A run that starts on the values its variable took at its first use rests on the assumption, also where nothing was stored in
/// between, without the request page, and after a DeleteAll took the stored values away (assumption `report-ext-save-values`). So
/// does a procedure a later test calls on a variable of such a run.
#[test]
fn a_run_on_values_taken_at_first_use_is_flagged() {
    // BC 28.5: the error in the run before gave the variable a new instance, without its UseRequestPage(false), and the test has no
    // handler for the page.
    let ids = ids(
        &[("Global_LaterRunAfterDeleteAll", "Unhandled UI: RequestPage 50890")],
        include_str!("../fixtures/savevalues-taken-values.al"),
    );
    for test in [
        "UseRequestPage_RunModal",
        "UseRequestPage_Execute",
        "UseRequestPage_ExecuteLeavingTheFieldOut",
        "UseRequestPage_SaveAs",
        "SetterOfTheOtherVariable_RunWithoutPage",
        "DeleteAll_AfterUseRequestPage_RunModalWithPage",
        "DeleteAll_AfterAGetter_RunModalWithPage",
        "DeleteAll_AfterASetter_RunModalWithPage",
        "DeleteAll_AfterUseRequestPage_RunWithoutPage",
        "DeleteAll_AfterAGetter_RunWithoutPage",
        "DeleteAll_AfterASetter_RunWithoutPage",
        "Global_NeverUsedExecute",
        "Global_NeverUsedLaterGetter",
        "Global_RunWithPageAfterDeleteAll",
        "Global_RunWithPageLaterGetter",
    ] {
        assert_eq!(ids(test), [Assumption::ReportExtSaveValues], "{test}");
    }
    // The getter reads the new instance the failed RunModal left the variable with, in the same test and in a later one.
    for test in ["Global_FailedRunWithoutPage", "Global_LaterGetter"] {
        let both = [Assumption::ReportExtSaveValues, Assumption::ReportPageOnInitPlace];
        assert_eq!(ids(test), both, "{test}");
    }
    // Controls: a variable that never held a stored value.
    assert_eq!(ids("NothingStored_RunWithoutPage"), []);
    assert_eq!(ids("NothingStored_LaterGetter"), []);
}

/// BC keeps the filters, the sort key and the direction of a data item, as the variable found them at its first use, and no marks.
/// The assumption is named only where the run then differs from one that restored all that is stored now, or without the page
/// nothing; an item whose own view sorts is no difference.
#[test]
fn a_data_item_order_is_flagged_where_the_run_shows_it() {
    let ids = ids(&[], include_str!("../fixtures/savevalues-taken-order.al"));
    for test in [
        "NoPage_FreshVariable_Descending",
        "Page_UsedBeforeADeleteAll_Descending",
        "Page_UsedBeforeAnotherStore_Descending",
        "Page_FreshVariable_Marks",
    ] {
        assert_eq!(ids(test), [Assumption::ReportExtSaveValues], "{test}");
    }
    for test in [
        "NoPage_NothingOfTheUserStored",
        "Page_FreshVariable_Descending",
        "Page_StoredAgainUnchanged_Descending",
        "Page_CallersView_Marks",
    ] {
        assert_eq!(ids(test), [], "{test}");
    }
}

/// A data item starts from what OnInitReport left, with the stored view over it; what a procedure or OnPreReport sets does not count
/// (corpus pull request 2736, "RPT SVS Item Start Tests"). The stored filters are those of the filter group that is active on the
/// item, and they go into the group that is active at the start. A filter the report body set before `SaveAsXml` does not reach a later start
/// without the page, and the next page shows the filters of the group the page had. A procedure's `SetAscending` that follows a stored descending view runs
/// only between the first use and the start of an untouched item; next to that it stays refused.
#[test]
fn a_data_item_starts_from_oninitreport_and_the_stored_view() {
    let src = include_str!("../fixtures/savevalues-item-start.al");
    let outcomes = run_isolated(&[(APP_ID, AppKind::Workspace, src)], TestIsolation::Codeunit, false);
    assert_eq!(outcomes.len(), 41, "{outcomes:?}");
    let refused = [
        "OnPreReport_SetAscending_OverAStoredDescending",
        "SetAscending_OnInitReportDescending_StoredDescending",
        "SetAscending_AfterRunRequestPage_StoredDescending",
    ];
    for (name, outcome, ids) in &outcomes {
        if refused.contains(&name.as_str()) {
            assert!(
                matches!(outcome, Outcome::NotRun(text) if text.contains("on a primary key field that follows the key")),
                "{name}: {outcome:?}"
            );
            continue;
        }
        assert_eq!(outcome, &Outcome::Pass, "{name}");
        // On the request page the run shows what it shows without the assumption, and `SetAscending` is accepted either way. A
        // procedure that reads the item there before the run shows the stored view. The page shows the first filter of a field, so
        // the same filters in another order are another view.
        match name.as_str() {
            "Procedure_SetAscending_OverAStoredDescending"
            | "Procedure_SetAscending_OverAStoredSorting"
            | "Procedure_ReadsAStoredDescending_Page"
            | "OnInitReport_AdHocKeyUnderAStoredOne"
            | "Page_ShowsTheDataItemTableView_AfterAGroup2Filter_StoredGroup2"
            | "Procedure_LeavesGroup2"
            | "OnPreReport_LeavesGroup2"
            | "StoredFromGroup2_LoadedIntoGroup0"
            | "StoredWithGroup2Active_StoresNothing"
            | "StoredFilter_LoadedIntoGroup2"
            | "StoredFilter_LoadedIntoGroup3"
            | "SaveAsXml_BodySetsAFilterAndLeavesGroup2_StoresThePagesEmptyView"
            | "SaveAsXml_Twice_FirstBodyAlsoFiltersInGroup2_NextSaveAsStartsEmpty"
            | "SaveAsXml_BodyLeavesGroup2_ThenOnInitReportFiltersInIt_NextSaveAsStartsEmpty"
            | "SaveAsXml_BodyFiltersInGroup2_NextPageRunStartsInGroup0"
            | "SaveAsXml_BodyLeavesGroup2_NextPageRunStartsInGroup0" => {
                assert_eq!(ids, &[Assumption::ReportExtSaveValues], "{name}")
            }
            "Procedure_SetAscending_OverAStoredDescending_Page"
            | "Procedure_FilterOverAStoredDescending_Page"
            | "OnInitReport_LeavesGroup2"
            | "OnOpenPage_LeavesGroup2"
            | "Procedure_LeavesGroup2_UnfilteredStore_Page"
            | "SaveAsXml_BodySetsAFilter_NextSaveAsStartsEmpty"
            | "SaveAsXml_BodySetsAFilterAndLeavesGroup2_NextSaveAsStartsEmpty"
            | "SaveAsXml_Twice_BodySetsAFilter_NextSaveAsStartsEmpty"
            | "SaveAsXml_BodySetsAFilter_ThenOK_NextRunStartsEmpty" => {
                assert_eq!(ids, &[], "{name}")
            }
            _ => {}
        }
    }
}

/// The mark of an assumed close stays with a value a later close stores unchanged, also a pinned close.
#[test]
fn the_mark_of_an_assumed_close_survives_a_close_that_changes_nothing() {
    let ids = ids(&[], include_str!("../fixtures/savevalues-assumed-mark.al"));
    for t in ["A_AssumedClose", "B_PinnedCloseUnchanged", "C_Reads"] {
        assert_eq!(ids(t), [Assumption::ReportExtSaveValues], "{t}");
    }
}
