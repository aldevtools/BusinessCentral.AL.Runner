//! A ModalPageHandler that raised an error left a modal page with an open part: the platform asks the part (None), then the
//! page (its own action); when both allow the close, the page closes and RunModal raises the handler's error
//! (corpus:"LT WB Modal Close Tests"/HandlerErrorLeavesPageOpenAndCloseIsAllowed, corpus:"LT WB Modal Close Tests"/PageActionErrorLeavesPageOpenAndCloseIsAllowed, al-runner issue 6291). Outside lookup mode (a Page variable's RunModal) it runs through assumption
//! `modal-handler-error-close-outside-lookup` (corpus PRs 2350 and 2352 and the probe files ModalForms*.al, which pin the statement forms, CardParts and part counts).

use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;
use al_testkit::{outcomes_and_marks_in, outcomes_in};

const SRC: &str = r#"
table 50100 "MW Row" { fields { field(1; "Entry No."; Integer) { } } keys { key(PK; "Entry No.") { } } }
codeunit 50101 "MW Trace"
{
    SingleInstance = true;
    var Trace: Text; AllowClose: Boolean;
    procedure Reset(Allow: Boolean) begin Trace := ''; AllowClose := Allow; end;
    procedure Add(Source: Text; CloseAction: Action) begin if Trace <> '' then Trace += '|'; Trace += Source + ':' + Format(CloseAction, 0, 9); end;
    procedure GetTrace(): Text begin exit(Trace); end;
    procedure IsCloseAllowed(): Boolean begin exit(AllowClose); end;
}
page 50102 "MW Part"
{
    PageType = ListPart; SourceTable = "MW Row"; SourceTableTemporary = true;
    layout { area(Content) { repeater(Lines) { field("Entry No."; Rec."Entry No.") { } } } }
    trigger OnOpenPage() begin Rec."Entry No." := 1; Rec.Insert(); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "MW Trace"; begin T.Add('Part', CloseAction); exit(T.IsCloseAllowed()); end;
}
page 50103 "MW Worksheet"
{
    PageType = Worksheet; UsageCategory = None;
    layout { area(Content) { part(Lines; "MW Part") { } } }
    actions { area(Processing) { action(RaisePageError) { trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "MW Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed()); end;
}
codeunit 50104 T
{
    Subtype = Test;
    [Test] [HandlerFunctions('LeaveOpenHandler')]
    procedure HandlerError()
    var T: Codeunit "MW Trace";
    begin
        T.Reset(true);
        asserterror RunModalWorksheet(true);
        Check('Handler failure', T.GetTrace());
    end;
    [Test] [HandlerFunctions('PageErrorHandler')]
    procedure PageActionError()
    var T: Codeunit "MW Trace";
    begin
        T.Reset(true);
        asserterror RunModalWorksheet(true);
        Check('Page failure', T.GetTrace());
    end;
    [Test] [HandlerFunctions('LeaveOpenHandler')]
    procedure NotLookupModeCloses()
    var T: Codeunit "MW Trace";
    begin
        T.Reset(true);
        asserterror RunModalWorksheet(false);
        if GetLastErrorText() <> 'Handler failure' then Error('error %1', GetLastErrorText());
        if T.GetTrace() <> 'Part:None|Page:OK' then Error('trace %1', T.GetTrace());
    end;
    [Test] [HandlerFunctions('LeaveOpenHandler')]
    procedure RefusedCloseDirectUnderAsserterror()
    var T: Codeunit "MW Trace"; W: Page "MW Worksheet";
    begin
        T.Reset(false);
        asserterror W.RunModal();
        if GetLastErrorCode() <> 'FormCloseNotAllowed' then Error('code %1', GetLastErrorCode());
        if T.GetTrace() <> 'Part:None' then Error('trace %1', T.GetTrace());
    end;
    [Test] [HandlerFunctions('LeaveOpenHandler')]
    procedure RefusedCloseInAProcedureKeepsTheHandlerError()
    var T: Codeunit "MW Trace";
    begin
        T.Reset(false);
        asserterror RunModalWorksheet(false);
        if GetLastErrorText() <> 'Handler failure' then Error('error %1', GetLastErrorText());
    end;
    local procedure Check(Expected: Text; Trace: Text)
    begin
        if GetLastErrorText() <> Expected then Error('error %1', GetLastErrorText());
        if Trace <> 'Part:None|Page:LookupCancel' then Error('trace %1', Trace);
    end;
    local procedure RunModalWorksheet(Lookup: Boolean): Action
    var W: Page "MW Worksheet";
    begin
        W.LookupMode(Lookup);
        exit(W.RunModal());
    end;
    [ModalPageHandler] procedure LeaveOpenHandler(var W: TestPage "MW Worksheet") begin Error('Handler failure'); end;
    [ModalPageHandler] procedure PageErrorHandler(var W: TestPage "MW Worksheet") begin W.RaisePageError.Invoke(); end;
}
"#;

#[test]
fn a_handler_error_closes_a_modal_page_with_a_part_whose_close_is_allowed() {
    let o = outcomes_in(SRC, "T");
    let get = |n: &str| format!("{:?}", o.iter().find(|(name, _)| name == n).map(|(_, x)| x));
    assert_eq!(get("HandlerError"), "Some(Pass)");
    assert_eq!(get("PageActionError"), "Some(Pass)");
    assert_eq!(get("NotLookupModeCloses"), "Some(Pass)");
    // A refused close raises FormCloseNotAllowed when the RunModal call is in the method body of the asserterror and leaves the
    // handler's error one frame below (the probe ModalFormsStatement.al of the corpus pins every statement form).
    assert_eq!(get("RefusedCloseDirectUnderAsserterror"), "Some(Pass)");
    assert_eq!(get("RefusedCloseInAProcedureKeepsTheHandlerError"), "Some(Pass)");
}

const CLEARED: &str = r#"
table 50110 "CV Row" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { } } }
codeunit 50111 "CV State"
{
    SingleInstance = true;
    var FailOpen: Boolean;
    procedure Set(F: Boolean) begin FailOpen := F; end;
    procedure Opened() begin if FailOpen then Error('open failed'); end;
}
page 50112 "CV List"
{
    PageType = List; SourceTable = "CV Row";
    layout { area(Content) { repeater(Lines) { field("No."; Rec."No.") { } } } }
    trigger OnOpenPage() var S: Codeunit "CV State"; begin S.Opened(); end;
}
codeunit 50113 T
{
    Subtype = Test;
    [Test] [HandlerFunctions('Failing')] procedure RowsHidden() begin Run(9, false, false); end;
    [Test] [HandlerFunctions('Failing')] procedure OnARow() begin Run(2, false, false); end;
    [Test] [HandlerFunctions('Failing')] procedure RowHanded() begin Run(9, true, false); end;
    [Test] procedure OpenFailed() begin Run(9, false, true); end;
    [Test] [HandlerFunctions('Failing')] procedure SelectionFilter()
    var P: Page "CV List"; R: Record "CV Row";
    begin
        asserterror P.RunModal();
        P.SetSelectionFilter(R);
    end;
    local procedure Run(Shown: Integer; Handed: Boolean; FailOpen: Boolean)
    var S: Codeunit "CV State"; P: Page "CV List"; R: Record "CV Row";
    begin
        if R.IsEmpty() then begin R."No." := 1; R.Insert(); R."No." := 2; R.Insert(); end;
        Commit();
        S.Set(FailOpen);
        if Handed then begin R.Get(2); P.SetRecord(R); end;
        R.SetRange("No.", Shown);
        P.SetTableView(R);
        asserterror P.RunModal();
        Clear(R);
        P.GetRecord(R);
        if R."No." <> 0 then Error('GetRecord gave %1', R."No.");
    end;
    [ModalPageHandler] procedure Failing(var TP: TestPage "CV List") begin Error('handler failed'); end;
}
"#;

/// `GetRecord` on a Page variable a failed `RunModal` cleared hands back the blank record. Only a page that opened on no row, with
/// no row handed to it, is pinned (corpus:"GRL PageVar Close Tests"/PageVar_Hidden_NonKey_New_TpOK); every other run is the
/// assumption's: the page stood on a row, `SetRecord` had handed one, or the open raised before the page was shown.
#[test]
fn get_record_on_a_cleared_page_variable_is_flagged_unless_the_failed_page_stood_on_no_row() {
    let o = outcomes_and_marks_in(CLEARED, "T");
    assert!(o.iter().all(|t| matches!(t.1, Outcome::Pass)), "{o:?}");
    let flagged: Vec<(&str, bool)> = o
        .iter()
        .map(|t| {
            (
                t.0.as_str(),
                t.2.contains(&Assumption::ModalHandlerErrorCloseOutsideLookup),
            )
        })
        .collect();
    let want = [
        ("RowsHidden", false),
        ("OnARow", true),
        ("RowHanded", true),
        ("OpenFailed", true),
        ("SelectionFilter", true),
    ];
    assert_eq!(flagged, want);
}

const CLEARED_ONINIT: &str = r#"
table 50120 "CS Row" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { } } }
page 50121 "CS Card"
{
    PageType = Card; SourceTable = "CS Row";
    layout { area(Content) { field("No."; Rec."No.") { } } }
    trigger OnInit() begin CurrPage.LookupMode(true); CurrPage.Editable(true); end;
}
codeunit 50122 T
{
    Subtype = Test;
    var Closes: Boolean;
    [Test] [HandlerFunctions('Failing')] procedure LookupModeSetAfterTheFailedRunReachesTheNextRun()
    var P: Page "CS Card";
    begin
        asserterror P.RunModal();
        P.LookupMode(false);
        Closes := true;
        P.RunModal();
        if P.LookupMode() then Error('LookupMode is on');
    end;
    [Test] [HandlerFunctions('Failing')] procedure SelectionFilterAfterTheFailedRun()
    var P: Page "CS Card"; R: Record "CS Row";
    begin
        Closes := false;
        asserterror P.RunModal();
        P.SetSelectionFilter(R);
    end;
    [ModalPageHandler] procedure Failing(var TP: TestPage "CS Card") begin if not Closes then Error('handler failed'); end;
}
"#;

/// A Page variable a failed `RunModal` cleared builds its page at its next setting, so OnInit runs before the setting and the
/// setting wins (assumption `modal-handler-error-close-outside-lookup`). `SetSelectionFilter` builds it too.
#[test]
fn a_setting_of_a_cleared_page_variable_applies_after_its_oninit() {
    let o = outcomes_and_marks_in(CLEARED_ONINIT, "T");
    assert_eq!(o.len(), 2);
    for t in &o {
        assert!(matches!(t.1, Outcome::Pass), "{o:?}");
        assert!(t.2.contains(&Assumption::ModalHandlerErrorCloseOutsideLookup), "{o:?}");
    }
}
