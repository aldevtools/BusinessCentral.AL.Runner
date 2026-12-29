//! The save before an action whose modify code shows a dialog no handler takes. Measured for a Message and a Confirm only
//! (assumption `testpage-row-reread`, cells G_CO_MsgNone and G_CO_MsgErr): the error is held as Error() is. A StrMenu keeps the
//! earlier answer: the page's own action raises, and beside another page's action nothing is saved until the Close, which raises.
//! The last tests are the Close after a TestField error of an OnAfterModifyEvent subscriber and a rollback of what that save
//! wrote (cells CS_S21 and CO_S21).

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
    end;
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
        asserterror P.Here.Invoke();
        if StrPos(GetLastErrorText(), 'Unhandled UI: StrMenu') <> 1 then
            Error('invoke: %1', GetLastErrorText());
        Log.Check('modify;');
        Log.Arm(0);
        P.Close();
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
        if P.ValidationErrorCount() <> 0 then
            Error('held');
        asserterror P.Close();
        if StrPos(GetLastErrorText(), 'Unhandled UI: StrMenu') <> 1 then
            Error('close: %1', GetLastErrorText());
        CheckStored();
        Log.Arm(0);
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

/// The named tests pass, and run through the assumption exactly when `held`.
fn check(names: &[&str], held: bool) {
    let all = al_testkit::outcomes_and_marks_alone_in(SRC, "SD Tests");
    for name in names {
        let (_, outcome, marks) = all.iter().find(|(n, ..)| n == name).expect("the test ran");
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        assert_eq!(
            marks.contains(&Assumption::TestPageRowReread),
            held,
            "{name}: {marks:?}"
        );
    }
}

#[test]
fn a_message_nobody_handles_is_held() {
    check(&["MessageSamePage", "MessageOtherPage"], true);
}

#[test]
fn a_strmenu_nobody_handles_keeps_the_earlier_answer() {
    check(&["StrMenuSamePage", "StrMenuOtherPage"], false);
}

#[test]
fn the_close_after_a_subscribers_test_field_error_runs_the_modify_code_and_writes_nothing() {
    check(&["SubscriberTestFieldSamePage", "SubscriberTestFieldOtherPage"], true);
}
