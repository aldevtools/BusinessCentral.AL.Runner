//! `Filter.SetFilter` with an `=` text on a temporary Worksheet after the test wrote a control that a page extension adds
//! (corpus PR 2919 "XA HXW Tests", assumption `testfilter-eq-text-extended-worksheet`). What the write's OnValidate left of
//! Rec decides (`pages/validation_left.rs`). The BC values are those of the matrix app
//! tests/neighbors/filter-ext-events-review-r2, cell named at each test.

use al_testkit::refusal;

const SRC: &str = r#"
enum 51565 "XW Kind" { value(0; A) { } value(1; B) { } }
table 51560 "XW Line" { fields { field(1; Id; Integer) { } field(2; IsHist; Boolean) { } field(3; Kind; Enum "XW Kind") { } } keys { key(PK; Id) { } } }
page 51561 "XW Host"
{
    PageType = Worksheet;
    SourceTable = "XW Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(PickCtl; Pick) { trigger OnValidate() begin end; }
            repeater(R) { field(IdCtl; Rec.Id) { } field(HistCtl; Rec.IsHist) { } field(KindCtl; Rec.Kind) { } }
        }
    }
    var Pick: Enum "XW Kind";
    trigger OnOpenPage()
    var I: Integer;
    begin
        for I := 1 to 6 do begin
            Rec.Id := I; Rec.IsHist := I mod 3 = 0; if Rec.Insert() then;
        end;
        Rec.FindFirst();
    end;
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var I: Integer;
                begin
                    for I := 1 to 6 do begin
                        Rec.Id := I; Rec.IsHist := I mod 3 = 0; if Rec.Insert() then;
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
            action(Nop) { trigger OnAction() begin end; }
            action(Stamp) { trigger OnAction() begin Rec.IsHist := true; Rec.Modify(); end; }
        }
    }
}
pageextension 51562 "XW Ext" extends "XW Host"
{
    layout
    {
        addfirst(Content)
        {
            field(NoneCtl; NoneText) { }
            field(MoveCtl; MoveText) { trigger OnValidate() begin Rec.FindLast(); end; }
            field(RaiseCtl; RaiseText) { trigger OnValidate() begin OnExtCriterion(Rec); end; }
            field(FrontCtl; FrontText) { trigger OnValidate() begin Rec.Id := 0; Rec.IsHist := true; Rec.Insert(); Rec.FindFirst(); end; }
            field(RangeCtl; RangeText) { trigger OnValidate() begin Rec.SetRange(Id, 2, 5); end; }
            field(AssignCtl; AssignText) { trigger OnValidate() begin Rec.IsHist := not Rec.IsHist; end; }
            field(DeleteCtl; DeleteText) { trigger OnValidate() begin Rec.Delete(); end; }
        }
        modify(PickCtl) { trigger OnAfterValidate() begin Rec.FindLast(); end; }
    }
    var NoneText: Text; MoveText: Text; RaiseText: Text; FrontText: Text; RangeText: Text; AssignText: Text; DeleteText: Text;
    [IntegrationEvent(false, false)]
    local procedure OnExtCriterion(var Line: Record "XW Line") begin end;
}
codeunit 51563 "XW Subscribers"
{
    [EventSubscriber(ObjectType::Page, Page::"XW Host", 'OnExtCriterion', '', false, false)]
    local procedure OnCriterion(var Line: Record "XW Line") begin end;
}
codeunit 51564 C
{
    local procedure Start(var P: TestPage "XW Host")
    begin
        P.OpenEdit(); P.Fill.Invoke(); P.GoToKey(3);
    end;
    local procedure Filtered(var P: TestPage "XW Host"): Text
    begin
        P.Filter.SetFilter(IsHist, '=1');
        exit(P.IdCtl.Value());
    end;
    procedure Stays(): Text
    var P: TestPage "XW Host";
    begin
        Start(P); P.NoneCtl.SetValue('abc');
        exit(Filtered(P));
    end;
    procedure Moves(): Text
    var P: TestPage "XW Host";
    begin
        Start(P); P.MoveCtl.SetValue('abc');
        exit(Filtered(P));
    end;
    procedure MovesAfterValidate(): Text
    var P: TestPage "XW Host";
    begin
        P.OpenEdit(); P.PickCtl.SetValue('B'); P.Nop.Invoke();
        exit(Filtered(P));
    end;
    procedure MovesThenStamps(): Text
    var P: TestPage "XW Host";
    begin
        P.OpenEdit(); P.PickCtl.SetValue('B'); P.Stamp.Invoke();
        exit(Filtered(P));
    end;
    procedure MovesEnum(): Text
    var P: TestPage "XW Host";
    begin
        Start(P); P.MoveCtl.SetValue('abc');
        P.Filter.SetFilter(Kind, '=B');
        exit(P.IdCtl.Value());
    end;
    procedure MovesThenRead(): Text
    var P: TestPage "XW Host"; Shown: Text;
    begin
        Start(P); P.MoveCtl.SetValue('abc');
        Shown := P.IdCtl.Value();
        exit(Shown + Filtered(P));
    end;
    procedure InsertsInFront(): Text
    var P: TestPage "XW Host";
    begin
        Start(P); P.FrontCtl.SetValue('abc'); P.First();
        exit(Filtered(P));
    end;
    procedure Narrows(): Text
    var P: TestPage "XW Host";
    begin
        Start(P); P.RangeCtl.SetValue('abc'); P.First();
        exit(Filtered(P));
    end;
    procedure Assigns(): Text
    var P: TestPage "XW Host";
    begin
        Start(P); P.AssignCtl.SetValue('abc');
        exit(Filtered(P));
    end;
    procedure Deletes(): Text
    var P: TestPage "XW Host";
    begin
        Start(P); P.DeleteCtl.SetValue('abc');
        exit(Filtered(P));
    end;
}
"#;

fn shows(procedure: &str) -> String {
    al_testkit::text(al_testkit::run_in(SRC, "C", procedure))
}

fn not_served(procedure: &str) {
    let why = refusal(al_testkit::run_in(SRC, "C", procedure));
    assert!(why.contains("SetFilter"), "{procedure}: {why}");
}

#[test]
fn a_write_that_keeps_the_row_is_served() {
    assert_eq!(shows("Stays"), "1");
}

// Cell E_FindLast_Stay: BC keeps the row the test page shows and ignores the text; the filter then shows row 1.
#[test]
fn a_write_that_moved_rec_to_another_stored_row_is_served_without_a_read() {
    assert_eq!(shows("Moves"), "1");
}

// The same cell, its Enum form.
#[test]
fn an_enum_text_after_a_write_that_moved_rec_is_served() {
    assert_eq!(shows("MovesEnum"), "1");
}

// Cell A_FindLast_Stay: an OnAfterValidate an extension adds, then an action.
#[test]
fn an_extension_after_validate_that_moved_rec_is_served_after_an_action() {
    assert_eq!(shows("MovesAfterValidate"), "1");
}

// Cells P_NoneM_Show and P_NoneM_Modify of "XA HXR P Tests": Business Central runs the action on the row the test page shows.
#[test]
fn a_non_empty_action_after_a_write_that_moved_rec_is_not_served() {
    not_served("MovesThenStamps");
}

// BC reads row 3 there and Rec stands on row 6 (cell E_FindLast_Stay).
#[test]
fn a_value_read_after_a_write_that_moved_rec_is_not_served() {
    not_served("MovesThenRead");
}

// Cell E_InsertFront_Land: BC's First lands elsewhere than the runner's.
#[test]
fn a_write_that_inserted_a_row_and_moved_to_it_is_not_served() {
    not_served("InsertsInFront");
}

// Cells E_RangeIn_Land, E_Assign_Land and E_Delete_Stay: a changed view, an unsaved value, a deleted row.
#[test]
fn a_write_that_left_rec_in_another_state_is_not_served() {
    not_served("Narrows");
    not_served("Assigns");
    not_served("Deletes");
}
