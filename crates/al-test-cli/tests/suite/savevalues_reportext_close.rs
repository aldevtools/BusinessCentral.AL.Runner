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
            (
                "_RunAfterAHandlerError",
                "a second run of a report variable after an error",
            ),
            (
                "_RunModalAfterAnErrorInTheRun",
                "a second run of a report variable after an error",
            ),
        ];
        match refused.iter().find(|(end, _)| name.ends_with(&format!("Refuses{end}"))) {
            Some((_, why)) => assert!(
                matches!(outcome, Outcome::NotRun(text) if text.contains(why)),
                "{name}: {outcome:?}"
            ),
            None => assert_eq!(outcome, &Outcome::Pass, "{name}"),
        }
    }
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
        let o = run_isolated(
            &[(APP_ID, AppKind::Workspace, &src)],
            TestIsolation::Codeunit,
            false,
        );
        for (name, outcome, _) in &o {
            assert_eq!(outcome, &Outcome::Pass, "{name}");
        }
        o.into_iter().find(|(name, ..)| name == "B_Reads").unwrap().2
    };
    assert_eq!(read_held_by_a_later_test(false), []);
    assert_eq!(
        read_held_by_a_later_test(true),
        [Assumption::ReportExtSaveValues]
    );
}
