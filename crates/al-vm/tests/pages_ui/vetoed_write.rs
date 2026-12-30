//! A write on a TestPage that does not reach the store as typed (open corpus PR 3020): a No on the insert a SetValue makes
//! (`pages/vetoed_insert.rs`), a No on the modify of a list row (`pages/vetoed_edit.rs`), and an insert that meets a stored
//! key (`pages/insert_on_stored_key.rs`). The corpus and the standalone probe app pin each value. The routes that need a
//! page handler are in the neighbor app.

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::native::Signal;
use al_testkit::{run_in, text};

const SRC: &str = r#"
table 75460 "VW Row"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
page 75461 "VW Card"
{
    PageType = Card; SourceTable = "VW Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } }
    trigger OnInsertRecord(BelowxRec: Boolean) Result: Boolean begin Result := false; end;
}
page 75462 "VW List"
{
    PageType = List; SourceTable = "VW Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }
    trigger OnInsertRecord(BelowxRec: Boolean) Result: Boolean begin Result := false; end;
}
page 75470 "VW Named No List"
{
    PageType = List; SourceTable = "VW Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }
    trigger OnModifyRecord() Result: Boolean begin Result := false; end;
}
page 75463 "VW Boom Card"
{
    PageType = Card; SourceTable = "VW Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) {
        field(Id; Rec.Id) { trigger OnValidate() begin if Rec.Id = 9 then Error('key boom'); end; }
        field(Name; Rec.Name) { trigger OnValidate() begin Error('boom'); end; } } }
    trigger OnInsertRecord(BelowxRec: Boolean) Result: Boolean begin Result := false; end;
}
page 75464 "VW Temp List"
{
    PageType = List; SourceTable = "VW Row"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }
    trigger OnInsertRecord(BelowxRec: Boolean) Result: Boolean begin Result := false; end;
}
page 75465 "VW Exit No List"
{
    PageType = List; SourceTable = "VW Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }
    trigger OnModifyRecord(): Boolean begin exit(false); end;
}
page 75466 "VW Bare Exit List"
{
    PageType = List; SourceTable = "VW Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }
    trigger OnModifyRecord() Result: Boolean begin Result := false; exit; end;
}
page 75467 "VW Yes Card"
{
    PageType = Card; SourceTable = "VW Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } }
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin exit(true); end;
}
page 75468 "VW Plain Card"
{
    PageType = Card; SourceTable = "VW Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } }
}
page 75471 "VW Worksheet"
{
    PageType = Worksheet; SourceTable = "VW Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin exit(false); end;
}
page 75472 "VW Split List"
{
    PageType = List; SourceTable = "VW Row"; AutoSplitKey = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin exit(false); end;
}
page 75473 "VW Exit No Insert List"
{
    PageType = List; SourceTable = "VW Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin exit(false); end;
}
page 75474 "VW Temp Card"
{
    PageType = Card; SourceTable = "VW Row"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } }
    trigger OnOpenPage() begin Rec.Id := 2; Rec.Name := 'a'; Rec.Insert(); end;
    trigger OnInsertRecord(BelowxRec: Boolean) Result: Boolean begin Result := false; end;
}
page 75475 "VW Kept Preset Sheet"
{
    PageType = Worksheet; SourceTable = "VW Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }
    trigger OnInsertRecord(BelowxRec: Boolean) Result: Boolean begin if Rec.Id = 99 then Result := true; end;
}
page 75476 "VW Reads Preset Sheet"
{
    PageType = Worksheet; SourceTable = "VW Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }
    trigger OnInsertRecord(BelowxRec: Boolean) Result: Boolean begin if Result then Error('yes'); Result := true; end;
}
page 75477 "VW Unassigned Sheet"
{
    PageType = Worksheet; SourceTable = "VW Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }
    trigger OnInsertRecord(BelowxRec: Boolean) Result: Boolean begin end;
}
page 75478 "VW Exit Not Card"
{
    PageType = Card; SourceTable = "VW Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } }
    trigger OnInsertRecord(BelowxRec: Boolean) Result: Boolean begin exit(not Result); end;
}
page 75479 "VW Exit Itself Card"
{
    PageType = Card; SourceTable = "VW Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } }
    trigger OnInsertRecord(BelowxRec: Boolean) Result: Boolean begin exit(Result); end;
}
codeunit 75469 VW
{
    procedure ExitNotWrite() R: Text
    var P: TestPage "VW Exit Not Card";
    begin
        Seed(); P.OpenNew(); P.Id.SetValue(1);
        asserterror P.Name.SetValue('b'); R := Code() + Rows();
    end;
    procedure ExitItselfWrite(): Text
    var P: TestPage "VW Exit Itself Card";
    begin
        Seed(); P.OpenNew(); P.Id.SetValue(1); P.Name.SetValue('b'); P.Close(); exit(Rows());
    end;
    procedure ExitNotEditNew(): Text
    var P: TestPage "VW Exit Not Card";
    begin
        Seed(); P.OpenEdit(); P.New(); P.Id.SetValue(1); P.Name.SetValue('b'); P.Close(); exit(Rows());
    end;
    procedure ExitItselfEditNew(): Text
    var P: TestPage "VW Exit Itself Card";
    begin
        Seed(); P.OpenEdit(); P.New(); P.Id.SetValue(1); P.Name.SetValue('b'); P.Close(); exit(Rows());
    end;
    procedure ExitNotEditNewStoredKey(): Text
    var P: TestPage "VW Exit Not Card";
    begin
        Seed(); P.OpenEdit(); P.New(); P.Id.SetValue(2); P.Name.SetValue('b'); P.Close(); exit(Rows());
    end;
    procedure KeptPresetWrite()
    var P: TestPage "VW Kept Preset Sheet";
    begin
        Seed(); P.OpenEdit(); P.New(); P.Id.SetValue(1); P.Name.SetValue('b'); P.Close();
    end;
    procedure ReadsPresetWrite(): Text
    var P: TestPage "VW Reads Preset Sheet";
    begin
        Seed(); P.OpenEdit(); P.New(); P.Id.SetValue(1); P.Name.SetValue('b'); P.Close(); exit(Rows());
    end;
    procedure UnassignedWrite(): Text
    var P: TestPage "VW Unassigned Sheet";
    begin
        Seed(); P.OpenEdit(); P.New(); P.Id.SetValue(1); P.Name.SetValue('b'); P.Close(); exit(Rows());
    end;
    procedure TempCardWrite() R: Text
    var P: TestPage "VW Temp Card";
    begin
        Seed(); P.OpenNew(); P.Id.SetValue(1);
        asserterror P.Name.SetValue('b'); R := Code() + Rows();
    end;
    procedure TempCardThenClose()
    var P: TestPage "VW Temp Card";
    begin
        Seed(); P.OpenNew(); P.Id.SetValue(1);
        asserterror P.Name.SetValue('b'); P.Close();
    end;
    procedure TempCardCloseAfterKey()
    var P: TestPage "VW Temp Card";
    begin
        Seed(); P.OpenNew(); P.Id.SetValue(1); P.Close();
    end;
    procedure WorksheetWrite(): Text
    var P: TestPage "VW Worksheet";
    begin
        Seed(); P.OpenEdit(); P.New(); P.Id.SetValue(1); P.Name.SetValue('b'); P.Close(); exit(Rows());
    end;
    procedure SplitWrite(): Text
    var P: TestPage "VW Split List";
    begin
        Seed(); P.OpenNew(); P.Id.SetValue(1); P.Name.SetValue('b'); P.Close(); exit(Rows());
    end;
    procedure BlankKeyWrite(): Text
    var P: TestPage "VW Exit No Insert List";
    begin
        Seed(); P.OpenNew(); P.Name.SetValue('b'); P.Close(); exit(Rows());
    end;
    procedure BlankKeyNamedWrite(): Text
    var P: TestPage "VW List";
    begin
        Seed(); P.OpenNew(); P.Name.SetValue('b'); P.Close(); exit(Rows());
    end;
    local procedure Seed()
    var Row: Record "VW Row";
    begin
        Row.Id := 2; Row.Name := 'a'; Row.Insert();
        Row.Id := 3; Row.Name := 'c'; Row.Insert();
        Commit();
    end;
    local procedure Rows() R: Text
    var Row: Record "VW Row";
    begin
        if Row.FindSet() then repeat R += Format(Row.Id) + Row.Name + ','; until Row.Next() = 0;
    end;
    local procedure Code(): Text
    begin
        exit(GetLastErrorCode() + ' ');
    end;
    procedure CardClose() R: Text
    var P: TestPage "VW Card";
    begin
        Seed(); P.OpenNew(); P.Id.SetValue(1);
        asserterror P.Name.SetValue('b'); R := Code() + P.Name.Value() + ' ' + Rows();
    end;
    procedure ListClose() R: Text
    var P: TestPage "VW List";
    begin
        Seed(); P.OpenNew(); P.Id.SetValue(1);
        asserterror P.Name.SetValue('b'); R := Code() + P.Name.Value() + ' ';
        asserterror P.Close(); R += Code() + Rows();
    end;
    procedure ListEditNewClose() R: Text
    var P: TestPage "VW List";
    begin
        Seed(); P.OpenEdit(); P.New(); P.Id.SetValue(1);
        asserterror P.Name.SetValue('b'); R := Code();
        asserterror P.Close(); R += Code() + Rows();
    end;
    procedure TempListClose() R: Text
    var P: TestPage "VW Temp List";
    begin
        Seed(); P.OpenNew(); P.Id.SetValue(1);
        asserterror P.Name.SetValue('b'); R := Code();
        asserterror P.Close(); R += Code() + Rows();
    end;
    procedure NameRefused() R: Text
    var P: TestPage "VW Boom Card";
    begin
        Seed(); P.OpenNew(); P.Id.SetValue(1);
        asserterror P.Name.SetValue('b'); R := Code() + '[' + P.Name.Value() + '] ';
        P.Close(); R += Rows();
    end;
    procedure KeyRefused() R: Text
    var P: TestPage "VW Boom Card";
    begin
        Seed(); P.OpenNew();
        asserterror P.Id.SetValue(9); R := Code();
        asserterror P.Name.SetValue('b'); R += GetLastErrorText() + ' ';
        P.Close(); R += Rows();
    end;
    local procedure ListScope()
    var P: TestPage "VW List";
    begin
        P.OpenNew(); P.Id.SetValue(1); P.Name.SetValue('b');
    end;
    procedure ListScopeEnd(): Text
    begin
        Seed(); asserterror ListScope(); exit(Code() + Rows());
    end;
    local procedure TempListScope()
    var P: TestPage "VW Temp List";
    begin
        P.OpenNew(); P.Id.SetValue(1); P.Name.SetValue('b');
    end;
    procedure TempListScopeEnd()
    begin
        Seed(); asserterror TempListScope();
    end;
    procedure NamedNoPrevious() R: Text
    var P: TestPage "VW Named No List";
    begin
        Seed(); P.OpenEdit(); P.Name.SetValue('b'); P.Next(); R := P.Name.Value() + ' ';
        P.Previous(); R += P.Name.Value() + ' '; P.Close(); R += Rows();
    end;
    procedure ExitNoPrevious() R: Text
    var P: TestPage "VW Exit No List";
    begin
        Seed(); P.OpenEdit(); P.Name.SetValue('b'); P.Next(); R := P.Name.Value() + ' ';
        P.Previous(); R += P.Name.Value() + ' '; P.Close(); R += Rows();
    end;
    procedure BareExitPrevious(): Text
    var P: TestPage "VW Bare Exit List";
    begin
        Seed(); P.OpenEdit(); P.Name.SetValue('b'); P.Next(); P.Previous(); exit(P.Name.Value());
    end;
    procedure StoredKeyClose() R: Text
    var P: TestPage "VW Yes Card";
    begin
        Seed(); P.OpenNew(); P.Id.SetValue(2);
        asserterror P.Name.SetValue('b'); R := Code() + '[' + P.Name.Value() + '] ';
        P.Close(); R += Rows();
    end;
    procedure StoredKeyOpenNewClose() R: Text
    var P: TestPage "VW Yes Card";
    begin
        Seed(); P.OpenNew(); P.Id.SetValue(2);
        asserterror P.Close(); R := Code() + Rows();
    end;
    procedure StoredKeyNoTrigger() R: Text
    var P: TestPage "VW Plain Card";
    begin
        Seed(); P.OpenNew(); P.Id.SetValue(2);
        asserterror P.Name.SetValue('b'); R := Code() + Rows();
    end;
    procedure WriteAfterAction() R: Text
    var P: TestPage "VW Act Card";
    begin
        Seed(); P.OpenNew(); P.Act.Invoke(); P.Id.SetValue(5);
        P.Name.SetValue('b'); R := Rows();
    end;
    procedure NextInsertsOnList() R: Text
    var P: TestPage "VW List";
    begin
        Seed(); P.OpenNew(); P.Id.SetValue(1);
        P.Next(); R := Rows();
    end;
}
page 75491 "VW Yes List"
{
    PageType = List; SourceTable = "VW Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin if false then exit(false); end;
}
codeunit 75492 "VW Answers"
{
    procedure WriteAfterRaise() R: Text
    var P: TestPage "VW Card";
    begin
        P.OpenNew(); asserterror P.Id.SetValue('x');
        P.Id.SetValue(5); P.Name.SetValue('b'); R := Rows();
    end;
    procedure StoredKeyOnOpenNewList() R: Text
    var P: TestPage "VW Yes List";
    begin
        Seed(); P.OpenNew(); P.Id.SetValue(2);
        P.Name.SetValue('b'); R := Rows();
    end;
    local procedure Seed()
    var Row: Record "VW Row";
    begin
        Row.Id := 2; Row.Name := 'a'; Row.Insert();
    end;
    local procedure Rows() R: Text
    var Row: Record "VW Row";
    begin
        if Row.FindSet() then repeat R += Format(Row.Id) + Row.Name + ','; until Row.Next() = 0;
    end;
}
page 75493 "VW Named Exit List"
{
    PageType = List; SourceTable = "VW Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } } }
    trigger OnModifyRecord() Result: Boolean begin exit(false); end;
}
codeunit 75494 "VW Edits"
{
    procedure NamedExitPrevious() R: Text
    var P: TestPage "VW Named Exit List";
    begin
        Seed(); P.OpenEdit(); P.First(); P.Name.SetValue('b'); P.Next(); P.Previous();
        R := P.Name.Value();
    end;
    procedure TwoRowsBack() R: Text
    var P: TestPage "VW Named No List";
    begin
        Seed(); P.OpenEdit(); P.First(); P.Name.SetValue('b'); P.Next(); P.Name.SetValue('d'); P.Previous();
        R := P.Name.Value(); P.Next(); R += P.Name.Value(); P.First(); R += P.Name.Value();
    end;
    procedure NextOffPresetYes() R: Text
    var P: TestPage "VW Yes List";
    begin
        Seed(); P.OpenNew(); P.Id.SetValue(5); P.Name.SetValue('b'); P.Next(); R := P.Name.Value();
    end;
    procedure NextOffPresetYesAfterAction() R: Text
    var P: TestPage "VW Bad List";
    begin
        SeedBad(); P.OpenNew(); P.Id.SetValue(5); P.Name.SetValue('b'); Commit(); asserterror P.Err.Invoke();
        P.Next(); R := P.Name.Value();
    end;
    procedure SecondCloseAfterRaise() R: Text
    var P: TestPage "VW Bad List";
    begin
        SeedBad(); P.OpenEdit(); P.Name.SetValue('b'); asserterror P.Other.SetValue('bad');
        P.Close(); asserterror P.Close(); R := GetLastErrorText();
    end;
    procedure ActionAfterRaiseList() R: Text
    var P: TestPage "VW Bad List";
    begin
        SeedBad(); P.OpenEdit(); asserterror P.Other.SetValue('bad'); R := P.Name.Value(); P.Err.Invoke(); R += ' silent';
    end;
    procedure ActionAfterRaiseCard() R: Text
    var P: TestPage "VW Bad Card";
    begin
        SeedBad(); P.OpenEdit(); asserterror P.Other.SetValue('bad'); P.Err.Invoke(); R := 'silent';
    end;
    procedure ActionAfterRaiseAndMove() R: Text
    var P: TestPage "VW Bad List";
    begin
        SeedBad(); P.OpenEdit(); asserterror P.Other.SetValue('bad'); P.Next(); asserterror P.Err.Invoke(); R := GetLastErrorText();
    end;
    procedure ActionAfterVetoAndRaise() R: Text
    var P: TestPage "VW Bad Ext List";
    begin
        P.OpenNew(); P.Id.SetValue(5); asserterror P.Other.SetValue('bad'); P.Name.SetValue('b'); P.Err.Invoke();
        R := P.Id.Value() + P.Name.Value();
    end;
    procedure EditAfterActionAndExtNo() R: Text
    var P: TestPage "VW Bad Ext Mod List"; Row: Record "VW Bad";
    begin
        P.OpenNew(); P.Id.SetValue(5); asserterror P.Err.Invoke(); P.Name.SetValue('b'); P.Close();
        R := Format(Row.Count());
    end;
    local procedure SeedBad()
    var Row: Record "VW Bad";
    begin
        Row.Id := 2; Row.Name := 'a'; Row.Insert();
        Row.Id := 3; Row.Name := 'c'; Row.Insert();
        Commit();
    end;
    procedure MoveBackAfterTestWrite() R: Text
    var P: TestPage "VW Named No List"; Row: Record "VW Row";
    begin
        Seed(); P.OpenEdit(); P.First(); P.Name.SetValue('b'); P.Next();
        Row.Get(2); Row.Name := 'z'; Row.Modify(); P.Previous(); R := P.Name.Value();
    end;
    local procedure Seed()
    var Row: Record "VW Row";
    begin
        Row.Id := 2; Row.Name := 'a'; Row.Insert();
        Row.Id := 3; Row.Name := 'c'; Row.Insert();
    end;
}
table 75495 "VW Bad"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { }
        field(3; Other; Text[30]) { trigger OnValidate() begin if Other = 'bad' then Error('boom'); end; } }
    keys { key(PK; Id) { Clustered = true; } }
}
page 75496 "VW Bad List"
{
    PageType = List; SourceTable = "VW Bad"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } field(Other; Rec.Other) { } } } }
    actions { area(Processing) { action(Err) { trigger OnAction() begin Error('act'); end; } } }
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin if false then exit(false); end;
    trigger OnModifyRecord(): Boolean begin if false then exit(false); end;
}
page 75497 "VW Bad Card"
{
    PageType = Card; SourceTable = "VW Bad"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } field(Other; Rec.Other) { } } }
    actions { area(Processing) { action(Err) { trigger OnAction() begin Error('act'); end; } } }
}
page 75498 "VW Bad Ext List"
{
    PageType = List; SourceTable = "VW Bad"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } field(Other; Rec.Other) { } } } }
    actions { area(Processing) { action(Err) { trigger OnAction() begin Error('act'); end; } } }
}
pageextension 75499 "VW Bad Ext" extends "VW Bad Ext List"
{
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin exit(false); end;
}
page 75500 "VW Bad Ext Mod List"
{
    PageType = List; SourceTable = "VW Bad"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } field(Other; Rec.Other) { } } } }
    actions { area(Processing) { action(Err) { trigger OnAction() begin Error('act'); end; } } }
}
pageextension 75501 "VW Bad Ext Mod" extends "VW Bad Ext Mod List"
{
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin exit(false); end;
    trigger OnModifyRecord(): Boolean begin if false then exit(false); end;
}
page 75490 "VW Act Card"
{
    PageType = Card; SourceTable = "VW Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } }
    actions { area(Processing) { action(Act) { trigger OnAction() begin end; } } }
    trigger OnInsertRecord(BelowxRec: Boolean) Result: Boolean begin Result := false; end;
}
"#;

/// No cell has a named No at an insert after a call that raised, or a preset Yes on a stored key of a List.
#[test]
fn an_unmeasured_answer_of_a_measured_save_keeps_mains_refusal() {
    for (proc, why) in [
        ("WriteAfterRaise", "named return value set to false"),
        ("StoredKeyOnOpenNewList", "without running its exit(value)"),
    ] {
        let r = run_in(SRC, "VW Answers", proc);
        assert!(
            matches!(&r, Err(Signal::Unsupported(w)) if w.contains(why)),
            "{proc}: {r:?}"
        );
    }
    take_hits();
}

/// The typed values are kept per row and shown on every move back, and a named `exit(false)` is a measured No.
#[test]
fn every_row_with_a_vetoed_edit_shows_its_typed_values() {
    take_hits();
    assert_eq!(text(run_in(SRC, "VW Edits", "NamedExitPrevious")), "b");
    assert_eq!(text(run_in(SRC, "VW Edits", "TwoRowsBack")), "bdb");
    assert!(!take_hits().is_empty());
}

/// BC answers these calls otherwise than the runner can, so they stop.
#[test]
fn a_call_after_a_preset_save_that_bc_answers_otherwise_is_refused() {
    for (proc, why) in [
        ("NextOffPresetYes", "off the new row of a list"),
        ("NextOffPresetYesAfterAction", "off the new row of a list"),
        ("MoveBackAfterTestWrite", "after the test wrote records"),
    ] {
        let r = run_in(SRC, "VW Edits", proc);
        assert!(
            matches!(&r, Err(Signal::Unsupported(w)) if w.contains(why)),
            "{proc}: {r:?}"
        );
    }
    take_hits();
}

/// Right after a SetValue whose OnValidate raised, a page runs no action, also when it holds no other edit. The assumption
/// covers it; after a move main's answer stays.
#[test]
fn no_action_runs_right_after_a_refused_entry() {
    for (proc, want) in [("ActionAfterRaiseList", "a silent"), ("ActionAfterRaiseCard", "silent")] {
        take_hits();
        assert_eq!(text(run_in(SRC, "VW Edits", proc)), want, "{proc}");
        assert!(!take_hits().is_empty(), "{proc}: clean");
    }
    assert_eq!(text(run_in(SRC, "VW Edits", "ActionAfterRaiseAndMove")), "act");
    take_hits();
}

#[test]
fn a_second_close_after_a_refused_entry_raises_not_open() {
    assert_eq!(
        text(run_in(SRC, "VW Edits", "SecondCloseAfterRaise")),
        "The TestPage is not open."
    );
    take_hits();
}

/// The OnValidate of the write that made a list's extension veto the insert raised: the next write goes main's way.
#[test]
fn a_refused_value_at_an_extension_veto_on_a_list_keeps_mains_answer() {
    assert_eq!(text(run_in(SRC, "VW Edits", "ActionAfterVetoAndRaise")), "5b");
    take_hits();
}

/// An insert after an action keeps main's silent veto on a list, and so does the modify of that row, which is not stored.
#[test]
fn a_modify_of_a_row_an_extension_kept_out_keeps_mains_answer() {
    take_hits();
    assert_eq!(text(run_in(SRC, "VW Edits", "EditAfterActionAndExtNo")), "0");
    assert!(!take_hits().contains(&Assumption::PageTriggerAnswerStartsYes));
}

/// Corpus PR 3020's cells measure no insert after an action of the page, and none that a move makes on a list: main's
/// refusal of a named No stays.
#[test]
fn an_insert_after_an_action_or_at_a_move_keeps_mains_refusal() {
    take_hits();
    for proc in ["WriteAfterAction", "NextInsertsOnList"] {
        let r = run_in(SRC, "VW", proc);
        assert!(
            matches!(&r, Err(Signal::Unsupported(w)) if w.contains("named return value set to false")),
            "{proc}: {r:?}"
        );
    }
    assert_eq!(take_hits(), Vec::<Assumption>::new());
}

fn flagged(proc: &str, want: &str) {
    take_hits();
    assert_eq!(text(run_in(SRC, "VW", proc)), want, "{proc}");
    assert!(!take_hits().is_empty(), "{proc}: clean");
}

#[test]
fn a_vetoed_insert_raises_at_the_write_and_close_differs_by_page_type() {
    // Close of the Card raises an unhandled message, which needs a test run: the neighbor app has it.
    flagged("CardClose", "TestValidation b 2a,3c,");
    flagged("ListClose", "TestValidation b TestWrapped 2a,3c,");
}

#[test]
fn a_vetoed_insert_is_held_on_the_other_opens() {
    flagged("ListEditNewClose", "TestValidation TestWrapped 2a,3c,");
    flagged("TempListClose", "TestValidation TestWrapped 2a,3c,");
}

#[test]
fn a_refused_value_at_a_vetoed_insert_closes_cleanly() {
    flagged("NameRefused", "TestValidation [] 2a,3c,");
    flagged(
        "KeyRefused",
        "TestValidation Validation error for Field: Name,  Message = 'This field cannot be validated since the key fields are not valid.' 2a,3c,",
    );
}

#[test]
fn the_end_of_the_scope_closes_a_vetoed_insert() {
    flagged("ListScopeEnd", "DB:RecordNotFound 2a,3c,");
    // No cell measures the end of the scope on a temporary source: refused, as for a part.
    let r = run_in(SRC, "VW", "TempListScopeEnd");
    assert!(
        matches!(&r, Err(Signal::Unsupported(w)) if w.contains("goes out of scope")),
        "{r:?}"
    );
}

#[test]
fn the_named_no_of_a_temporary_card_raises_at_the_write_only() {
    flagged("TempCardWrite", "TestValidation 2a,3c,");
    // No cell measures what the page holds afterwards, nor the insert another call makes (main's refusal).
    for (proc, why) in [
        ("TempCardThenClose", "after its OnInsertRecord vetoed"),
        ("TempCardCloseAfterKey", "named return value set to false"),
    ] {
        let r = run_in(SRC, "VW", proc);
        assert!(
            matches!(&r, Err(Signal::Unsupported(w)) if w.contains(why)),
            "{proc}: {r:?}"
        );
    }
}

#[test]
fn an_unmeasured_page_or_key_keeps_mains_silent_veto() {
    take_hits();
    for proc in ["WorksheetWrite", "SplitWrite", "BlankKeyWrite"] {
        assert_eq!(text(run_in(SRC, "VW", proc)), "2a,3c,", "{proc}");
    }
    // Main refuses a named No there.
    let r = run_in(SRC, "VW", "BlankKeyNamedWrite");
    assert!(
        matches!(&r, Err(Signal::Unsupported(w)) if w.contains("named return value set to false")),
        "{r:?}"
    );
    assert_eq!(take_hits(), Vec::<Assumption>::new());
}

/// `exit(not Result)` is a No and `exit(Result)` a Yes at the write of a Card opened with OpenNew, and at a stored key after
/// OpenEdit and New, where the No turns the write into a modify (standalone cells a.I.O.n.exnot, a.I.O.n.exok and
/// c.I.Card.pNoX, corpus PR 3020).
#[test]
fn an_exit_that_reads_the_named_value_answers_from_yes() {
    flagged("ExitNotWrite", "TestValidation 2a,3c,");
    take_hits();
    assert_eq!(text(run_in(SRC, "VW", "ExitItselfWrite")), "1b,2a,3c,");
    assert_eq!(text(run_in(SRC, "VW", "ExitNotEditNewStoredKey")), "2b,3c,");
}

/// No cell has the insert of a new key on a Card after OpenEdit and New: the named value starts as No there, as on main.
#[test]
fn an_exit_that_reads_the_named_value_keeps_mains_answer_on_an_unmeasured_open() {
    take_hits();
    assert_eq!(text(run_in(SRC, "VW", "ExitNotEditNew")), "1b,2a,3c,");
    assert_eq!(text(run_in(SRC, "VW", "ExitItselfEditNew")), "2a,3c,");
    assert_eq!(take_hits(), Vec::<Assumption>::new());
}

#[test]
fn an_unmeasured_page_starts_the_named_value_as_no_and_marks_nothing() {
    take_hits();
    for proc in ["ReadsPresetWrite", "UnassignedWrite"] {
        assert_eq!(text(run_in(SRC, "VW", proc)), "1b,2a,3c,", "{proc}");
    }
    let r = run_in(SRC, "VW", "KeptPresetWrite");
    assert!(
        matches!(&r, Err(Signal::Unsupported(w)) if w.contains("named return value set to false")),
        "{r:?}"
    );
    assert_eq!(take_hits(), Vec::<Assumption>::new());
}

#[test]
fn previous_shows_the_typed_row_after_the_named_no_only() {
    flagged("NamedNoPrevious", "c b 2a,3c,");
    // The page's own `exit(false)` is pinned: it runs no assumption.
    assert_eq!(text(run_in(SRC, "VW", "ExitNoPrevious")), "c a 2a,3c,");
    let r = run_in(SRC, "VW", "BareExitPrevious");
    assert!(
        matches!(&r, Err(Signal::Unsupported(w)) if w.contains("with an exit statement vetoed")),
        "{r:?}"
    );
}

#[test]
fn an_insert_on_a_stored_key_fails_once_at_the_write() {
    flagged("StoredKeyClose", "TestValidation [] 2a,3c,");
    flagged("StoredKeyOpenNewClose", "TestWrapped 2a,3c,");
}

#[test]
fn a_stored_key_on_a_page_without_on_insert_record_keeps_mains_error() {
    take_hits();
    assert_eq!(text(run_in(SRC, "VW", "StoredKeyNoTrigger")), "DB:RecordExists 2a,3c,");
    assert_eq!(take_hits(), Vec::<Assumption>::new());
}
