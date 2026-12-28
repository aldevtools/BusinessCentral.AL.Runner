//! `Filter.SetFilter` with an `=` text on a temporary Worksheet after the test wrote a control that a page extension adds
//! (corpus PR 2919 "XA HXW Tests", assumption `testfilter-eq-text-extended-worksheet`). A write whose OnValidate moved
//! Rec to another row is not served: Business Central keeps the row the test page shows (its `Move_Bool` and `Move_Enum`
//! read row 3 after `Rec.FindLast`), the runner shows Rec's row.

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
        }
        modify(PickCtl) { trigger OnAfterValidate() begin Rec.FindLast(); end; }
    }
    var NoneText: Text; MoveText: Text; RaiseText: Text;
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
    procedure Stays(): Text
    var P: TestPage "XW Host";
    begin
        P.OpenEdit(); P.Fill.Invoke(); P.GoToKey(3); P.NoneCtl.SetValue('abc');
        P.Filter.SetFilter(IsHist, '=1');
        exit(P.IdCtl.Value());
    end;
    procedure Moves(): Text
    var P: TestPage "XW Host";
    begin
        P.OpenEdit(); P.Fill.Invoke(); P.GoToKey(3); P.MoveCtl.SetValue('abc');
        P.Filter.SetFilter(IsHist, '=1');
        exit(P.IdCtl.Value());
    end;
    procedure MovesAfterValidate(): Text
    var P: TestPage "XW Host";
    begin
        P.OpenEdit(); P.PickCtl.SetValue('B'); P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=1');
        exit(P.IdCtl.Value());
    end;
    procedure MovesEnum(): Text
    var P: TestPage "XW Host";
    begin
        P.OpenEdit(); P.Fill.Invoke(); P.GoToKey(3); P.MoveCtl.SetValue('abc');
        P.Filter.SetFilter(Kind, '=B');
        exit(P.IdCtl.Value());
    end;
}
"#;

// The page's event is served only while no OnValidate moved Rec, for an Enum text too.
#[test]
fn an_enum_text_after_a_write_that_moved_rec_is_not_served() {
    let why = refusal(al_testkit::run_in(SRC, "C", "MovesEnum"));
    assert!(why.contains("SetFilter"), "{why}");
}

#[test]
fn a_write_that_keeps_the_row_is_served() {
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "Stays")), "1");
}

// The same when the trigger that moved Rec is an OnAfterValidate an extension adds (no cell measures it).
#[test]
fn an_extension_after_validate_that_moved_rec_is_not_served() {
    let why = refusal(al_testkit::run_in(SRC, "C", "MovesAfterValidate"));
    assert!(why.contains("SetFilter"), "{why}");
}

#[test]
fn a_write_that_moved_rec_is_not_served() {
    let why = refusal(al_testkit::run_in(SRC, "C", "Moves"));
    assert!(why.contains("SetFilter"), "{why}");
}
