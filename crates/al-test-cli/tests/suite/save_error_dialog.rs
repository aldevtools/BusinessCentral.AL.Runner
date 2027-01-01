//! The save of a TestPage row whose modify code shows a dialog no handler takes (assumption `testpage-row-reread`): before an
//! action the error is held as Error() is, whatever the dialog (cells SM_N_S, SM_N_O); a direct Close raises it, the page counts
//! one validation error and a second Close saves nothing (cell SM_N_C). A request page after a write of OnModify is the
//! transaction error, held the same way (cell RR_N_S).
//! The subscriber tests are the Close after a TestField error of an OnAfterModifyEvent subscriber and a rollback of what that
//! save wrote (cells CS_S21, CO_S21 and TFS_C).

use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;

const SRC: &str = r#"
codeunit 51530 "SD Log"
{
    SingleInstance = true;
    var
        Entries: Text;
        Kind: Integer;
    procedure Arm(NewKind: Integer) begin Kind := NewKind; Entries := ''; end;
    procedure Fire(Asked: Integer): Boolean
    begin
        if Asked <> Kind then
            exit(false);
        Kind := 0;
        exit(true);
    end;
    procedure Is(Asked: Integer): Boolean begin exit(Asked = Kind); end;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Check(Expected: Text) begin if Entries <> Expected then Error('%1', Entries); end;
}
table 51530 "SD Row"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } field(3; Must; Text[30]) { } }
    keys { key(PK; Id) { } }
    trigger OnModify()
    var
        Log: Codeunit "SD Log";
    begin
        Log.Add('modify');
        if Log.Is(1) then
            Message('hello');
        if Log.Is(2) then
            if StrMenu('a,b') = 0 then;
        if Log.Is(5) then
            WriteOther();
        if Log.Is(4) or Log.Is(5) then
            if Report.RunRequestPage(Report::"SD Rep") = '' then;
        if Log.Is(7) then
            Report.RunModal(Report::"SD Rep");
        if Log.Is(6) then
            Error('plain');
    end;

    local procedure WriteOther()
    var
        Other: Record "SD Other";
    begin
        Other.Id := 1;
        Other.Insert();
    end;
}
report 51530 "SD Rep"
{
    ProcessingOnly = true;
    requestpage { layout { area(Content) { } } }
}
codeunit 51531 "SD Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"SD Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure After(var Rec: Record "SD Row")
    var
        Log: Codeunit "SD Log";
    begin
        Log.Add('after');
        if Log.Fire(3) then
            Rec.TestField(Must);
    end;

    [EventSubscriber(ObjectType::Page, Page::"SD Sub Card", 'OnModifyRecordEvent', '', false, false)]
    local procedure PageModify(var Rec: Record "SD Row")
    var
        Log: Codeunit "SD Log";
    begin
        Log.Add('sub');
        Rec.TestField(Must);
    end;
}
codeunit 51534 "SD Runner"
{
    trigger OnRun() begin Report.Run(Report::"SD Rep"); end;
}
// Codeunit.Run has a table of its own: the runner does not read modify code that holds one, so in "SD Row" it would turn off
// the save before the action for every other test here.
table 51533 "SD Run Row"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }
    trigger OnModify()
    var
        Log: Codeunit "SD Log";
    begin
        Log.Add('modify');
        if Log.Is(9) then
            Codeunit.Run(Codeunit::"SD Runner");
    end;
}
page 51535 "SD Run Row Card"
{
    PageType = Card;
    SourceTable = "SD Run Row";
    layout { area(Content) { field(IdF; Rec.Id) { } field(TxtF; Rec.Txt) { } } }
}
page 51534 "SD Run Card"
{
    PageType = Card;
    SourceTable = "SD Row";
    layout { area(Content) { field(IdF; Rec.Id) { } field(TxtF; Rec.Txt) { } } }
    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "SD Log";
    begin
        Log.Add('page');
        if Log.Is(8) then
            Report.Run(Report::"SD Rep");
    end;
}
page 51533 "SD Sub Card"
{
    PageType = Card;
    SourceTable = "SD Row";
    layout { area(Content) { field(IdF; Rec.Id) { } field(TxtF; Rec.Txt) { } } }
}
page 51530 "SD Card"
{
    PageType = Card;
    SourceTable = "SD Row";
    layout { area(Content) { field(IdF; Rec.Id) { } field(TxtF; Rec.Txt) { } } }
    actions { area(Processing) { action(Here) { trigger OnAction() var Log: Codeunit "SD Log"; begin Log.Add('action'); end; } } }
}
table 51532 "SD Other"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}
page 51532 "SD Other Card"
{
    PageType = Card;
    SourceTable = "SD Other";
    layout { area(Content) { field(IdF; Rec.Id) { } } }
    actions { area(Processing) { action(Ping) { trigger OnAction() var Log: Codeunit "SD Log"; begin Log.Add('action'); end; } } }
}
codeunit 51533 "SD Tests"
{
    Subtype = Test;

    local procedure Edit(var P: TestPage "SD Card"; Kind: Integer)
    var
        Row: Record "SD Row";
        Log: Codeunit "SD Log";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Txt := 'a';
        Row.Insert();
        Commit();
        P.OpenEdit();
        P.GoToKey(1);
        P.TxtF.SetValue('typed');
        Log.Arm(Kind);
    end;

    local procedure CheckStored()
    var
        Row: Record "SD Row";
    begin
        Row.Get(1);
        Row.TestField(Txt, 'a');
    end;

    [Test]
    procedure MessageSamePage()
    var
        P: TestPage "SD Card";
        Log: Codeunit "SD Log";
    begin
        Edit(P, 1);
        P.Here.Invoke();
        Log.Check('modify;');
        P.Close();
        Log.Check('modify;');
        CheckStored();
    end;

    [Test]
    procedure MessageOtherPage()
    var
        P: TestPage "SD Card";
        O: TestPage "SD Other Card";
        Log: Codeunit "SD Log";
    begin
        O.OpenEdit();
        Edit(P, 1);
        O.Ping.Invoke();
        Log.Check('modify;action;');
        P.Close();
        Log.Check('modify;action;');
        CheckStored();
    end;

    [Test]
    procedure StrMenuSamePage()
    var
        P: TestPage "SD Card";
        Log: Codeunit "SD Log";
    begin
        Edit(P, 2);
        P.Here.Invoke();
        Log.Check('modify;');
        CheckError(P, 'Unhandled UI: StrMenu');
        P.Close();
        Log.Check('modify;');
        CheckStored();
    end;

    local procedure CheckError(var P: TestPage "SD Card"; Expected: Text)
    begin
        if P.ValidationErrorCount() <> 1 then
            Error('count: %1', P.ValidationErrorCount());
        if StrPos(P.GetValidationError(1), Expected) <> 1 then
            Error('error: %1', P.GetValidationError(1));
    end;

    local procedure FailedClose(Kind: Integer; Expected: Text)
    var
        P: TestPage "SD Card";
        Log: Codeunit "SD Log";
    begin
        Edit(P, Kind);
        asserterror P.Close();
        if StrPos(GetLastErrorText(), Expected) <> 1 then
            Error('close: %1', GetLastErrorText());
        Log.Check('modify;');
        if P.ValidationErrorCount() <> 1 then
            Error('count: %1', P.ValidationErrorCount());
        P.Close();
        Log.Check('modify;');
        CheckStored();
    end;

    [Test]
    procedure StrMenuFailedClose()
    begin
        FailedClose(2, 'Unhandled UI: StrMenu');
    end;

    [Test]
    procedure ErrorFailedClose()
    begin
        FailedClose(6, 'plain');
    end;

    [Test]
    procedure RequestPageBeforeAWriteSamePage()
    var
        P: TestPage "SD Card";
        Log: Codeunit "SD Log";
    begin
        Edit(P, 4);
        asserterror P.Here.Invoke();
        if P.ValidationErrorCount() <> 0 then
            Error('count: %1', P.ValidationErrorCount());
        Log.Arm(0);
    end;

    [Test]
    procedure RequestPageBeforeAWriteOtherPage()
    var
        P: TestPage "SD Card";
        O: TestPage "SD Other Card";
        Log: Codeunit "SD Log";
    begin
        O.OpenEdit();
        Edit(P, 4);
        CheckHeld(P, O);
    end;

    local procedure CheckHeld(var P: TestPage "SD Card"; var O: TestPage "SD Other Card")
    var
        Log: Codeunit "SD Log";
    begin
        O.Ping.Invoke();
        Log.Check('modify;action;');
        if P.ValidationErrorCount() <> 1 then
            Error('count: %1', P.ValidationErrorCount());
        P.Close();
        Log.Check('modify;action;');
        CheckStored();
    end;

    [Test]
    procedure ReportRunModalOtherPage()
    var
        P: TestPage "SD Card";
        O: TestPage "SD Other Card";
    begin
        O.OpenEdit();
        Edit(P, 7);
        CheckHeld(P, O);
    end;

    // `Before`: what ran up to the second action.
    local procedure CheckWaitsForClose(Kind: Integer; Before: Text)
    var
        P: TestPage "SD Card";
        O: TestPage "SD Other Card";
        Log: Codeunit "SD Log";
    begin
        O.OpenEdit();
        Edit(P, Kind);
        O.Ping.Invoke();
        O.Ping.Invoke();
        Log.Check(Before);
        if P.ValidationErrorCount() <> 0 then
            Error('count: %1', P.ValidationErrorCount());
        asserterror P.Close();
        if StrPos(GetLastErrorText(), 'An error occurred and the transaction is stopped.') <> 1 then
            Error('close: %1', GetLastErrorText());
        Log.Check(Before + 'modify;');
        CheckStored();
    end;

    [Test]
    [HandlerFunctions('RepHandler')]
    procedure RequestPageWithHandlerOtherPage()
    begin
        CheckWaitsForClose(4, 'action;action;');
        Commit();
        if Report.RunRequestPage(Report::"SD Rep") = '' then;
    end;

    [Test]
    procedure RunInACodeunitRunOtherPage()
    var
        P: TestPage "SD Run Row Card";
        O: TestPage "SD Other Card";
        Row: Record "SD Run Row";
        Log: Codeunit "SD Log";
    begin
        Row.Id := 1;
        Row.Txt := 'a';
        Row.Insert();
        Commit();
        O.OpenEdit();
        P.OpenEdit();
        P.GoToKey(1);
        P.TxtF.SetValue('typed');
        Log.Arm(9);
        O.Ping.Invoke();
        // Not Business Central's answer: it gives 'modify;action;' here (cell RunInCuCleared, issue 12589).
        Log.Check('action;');
        if P.ValidationErrorCount() <> 0 then
            Error('count: %1', P.ValidationErrorCount());
        Log.Arm(0);
        P.Close();
        Log.Check('modify;');
        Row.Get(1);
        Row.TestField(Txt, 'typed');
    end;

    [Test]
    procedure StaticRunOtherPage()
    var
        P: TestPage "SD Run Card";
        O: TestPage "SD Other Card";
        Row: Record "SD Row";
        Log: Codeunit "SD Log";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        O.OpenEdit();
        P.OpenEdit();
        P.GoToKey(1);
        P.TxtF.SetValue('typed');
        Log.Arm(8);
        O.Ping.Invoke();
        Log.Check('action;');
        if P.ValidationErrorCount() <> 0 then
            Error('count: %1', P.ValidationErrorCount());
        Log.Arm(0);
        P.Close();
        Log.Check('page;modify;after;');
        Row.Get(1);
        Row.TestField(Txt, 'typed');
    end;

    [RequestPageHandler]
    procedure RepHandler(var R: TestRequestPage "SD Rep")
    begin
        R.Cancel().Invoke();
    end;

    [Test]
    procedure PageSubscriberTestFieldOtherPage()
    var
        P: TestPage "SD Sub Card";
        O: TestPage "SD Other Card";
        Row: Record "SD Row";
        Log: Codeunit "SD Log";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Txt := 'a';
        Row.Insert();
        Commit();
        O.OpenEdit();
        P.OpenEdit();
        P.GoToKey(1);
        P.TxtF.SetValue('typed');
        Log.Arm(0);
        O.Ping.Invoke();
        Log.Check('sub;action;');
        if P.ValidationErrorCount() <> 1 then
            Error('count: %1', P.ValidationErrorCount());
        P.Close();
        Log.Check('sub;action;sub;');
        CheckStored();
    end;

    [Test]
    procedure RequestPageAfterAWrite()
    var
        P: TestPage "SD Card";
    begin
        Edit(P, 5);
        P.Here.Invoke();
        CheckError(P, 'An error occurred and the transaction is stopped.');
    end;

    [Test]
    procedure SubscriberTestFieldFailedClose()
    var
        P: TestPage "SD Card";
        Log: Codeunit "SD Log";
    begin
        Edit(P, 3);
        asserterror P.Close();
        if P.ValidationErrorCount() <> 1 then
            Error('count: %1', P.ValidationErrorCount());
        P.Close();
        Log.Check('modify;after;modify;after;');
        CheckStored();
    end;

    [Test]
    procedure StrMenuOtherPage()
    var
        P: TestPage "SD Card";
        O: TestPage "SD Other Card";
        Log: Codeunit "SD Log";
    begin
        O.OpenEdit();
        Edit(P, 2);
        O.Ping.Invoke();
        Log.Check('modify;action;');
        CheckError(P, 'Unhandled UI: StrMenu');
        P.Close();
        Log.Check('modify;action;');
        CheckStored();
    end;

    [Test]
    procedure SubscriberTestFieldSamePage()
    var
        P: TestPage "SD Card";
        Log: Codeunit "SD Log";
    begin
        Edit(P, 3);
        P.Here.Invoke();
        Log.Check('modify;after;');
        asserterror Error('roll back');
        P.Close();
        Log.Check('modify;after;modify;after;');
        CheckStored();
    end;

    [Test]
    procedure SubscriberTestFieldOtherPage()
    var
        P: TestPage "SD Card";
        O: TestPage "SD Other Card";
        Log: Codeunit "SD Log";
    begin
        O.OpenEdit();
        Edit(P, 3);
        O.Ping.Invoke();
        Log.Check('modify;after;action;');
        asserterror Error('roll back');
        P.Close();
        Log.Check('modify;after;action;modify;after;');
        CheckStored();
    end;
}
"#;

/// The named tests pass, and run through the assumption.
fn check(names: &[&str]) {
    let all = al_testkit::outcomes_and_marks_alone_in(SRC, "SD Tests");
    for name in names {
        let (_, outcome, marks) = all.iter().find(|(n, ..)| n == name).expect("the test ran");
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        assert!(marks.contains(&Assumption::TestPageRowReread), "{name}: {marks:?}");
    }
}

#[test]
fn a_dialog_nobody_handles_is_held() {
    check(&[
        "MessageSamePage",
        "MessageOtherPage",
        "StrMenuSamePage",
        "StrMenuOtherPage",
    ]);
}

#[test]
fn a_failed_close_counts_one_error_and_the_second_close_saves_nothing() {
    check(&["StrMenuFailedClose", "ErrorFailedClose"]);
}

#[test]
fn the_transaction_error_of_a_request_page_after_a_write_is_held() {
    check(&["RequestPageAfterAWrite"]);
}

/// Not Business Central's answer (cells RR_N_S_nowrite and RR_N_O_nowrite: it runs the request page there). The runner raises the
/// transaction error of a run after a write, and that error is not held.
#[test]
fn the_error_of_a_request_page_before_any_write_is_not_held() {
    let all = al_testkit::outcomes_and_marks_alone_in(SRC, "SD Tests");
    let name = "RequestPageBeforeAWriteSamePage";
    let (_, outcome, _) = all.iter().find(|(n, ..)| n == name).expect("the test ran");
    assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
}

/// Cell RR_N_O_nowrite: BC shows the request page in the save before an action of another page, and nobody handles it.
#[test]
fn a_request_page_nobody_handles_is_held_before_another_pages_action() {
    check(&["RequestPageBeforeAWriteOtherPage"]);
}

/// Cells RunModalStateCleared and RunModalAlways.
#[test]
fn a_run_modal_nobody_handles_is_held_before_another_pages_action() {
    check(&["ReportRunModalOtherPage"]);
}

/// The named tests pass without a mark: nothing is saved before the action, and the edit waits for the Close.
fn check_waits_for_the_close(names: &[&str]) {
    let all = al_testkit::outcomes_and_marks_alone_in(SRC, "SD Tests");
    for name in names {
        let (_, outcome, marks) = all.iter().find(|(n, ..)| n == name).expect("the test ran");
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        assert!(marks.is_empty(), "{name}: {marks:?}");
    }
}

/// No cell: a bound request page handler, a static Report.Run in the modify code itself.
#[test]
fn an_unmeasured_report_run_leaves_the_edit_for_the_close() {
    check_waits_for_the_close(&["RequestPageWithHandlerOtherPage", "StaticRunOtherPage"]);
}

/// Not Business Central's answer. For `Report.Run(Id)` behind a Codeunit.Run it saves before the action and holds the error (cells
/// RunInCuCleared and RunInCuAlways). The runner does not read modify code with a Codeunit.Run and saves nothing there (issue 12589).
#[test]
fn a_report_run_behind_a_codeunit_run_still_leaves_the_edit_for_the_close() {
    check_waits_for_the_close(&["RunInACodeunitRunOtherPage"]);
}

/// Cells M02CardTestField and M05ListTestField.
#[test]
fn the_close_drops_the_second_test_field_error_of_a_page_subscriber() {
    check(&["PageSubscriberTestFieldOtherPage"]);
}

#[test]
fn the_close_after_a_subscribers_test_field_error_runs_the_modify_code_and_writes_nothing() {
    check(&[
        "SubscriberTestFieldSamePage",
        "SubscriberTestFieldOtherPage",
        "SubscriberTestFieldFailedClose",
    ]);
}
