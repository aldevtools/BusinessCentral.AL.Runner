//! The SetValue on an expression control after `New()` that BC answers differently from the served rule stays refused
//! (assumption `page-expression-control-set-value-after-unpinned-call`; al-runner issue 11887): a second, different
//! expression control, and a Card without DelayedInsert where only a field outside the key was typed.

use al_builtins::native::Signal;
use al_testkit::run_in;

const SRC: &str = r#"
table 69900 "SN Line"
{
    fields { field(1; "No."; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { } }
}
table 69903 "SN Buffer"
{
    fields { field(1; "No."; Integer) { } field(2; Amount; Decimal) { } field(3; Label; Text[10]) { } }
    keys { key(PK; "No.") { } }
}
page 69901 "SN Card"
{
    PageType = Card; SourceTable = "SN Line"; UsageCategory = None; ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field(Name; Rec.Name) { }
            field(Plain; Buf.Amount) { }
            field(Other; Buf.Label) { }
        }
    }
    var Buf: Record "SN Buffer";
}
page 69904 "SN Sheet"
{
    PageType = Worksheet; SourceTable = "SN Line"; UsageCategory = None; ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field(Plain; Buf.Amount) { }
            field(Other; Buf.Label) { }
            repeater(Rows) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } }
        }
    }
    var Buf: Record "SN Buffer";
}
codeunit 69902 T
{
    local procedure Open(var Card: TestPage "SN Card")
    var Line: Record "SN Line";
    begin
        Line."No." := 1;
        Line.Insert();
        Card.OpenEdit();
        Card.New();
    end;

    local procedure NewSheetRow(var Sheet: TestPage "SN Sheet")
    var Line: Record "SN Line";
    begin
        Line."No." := 1;
        Line.Insert();
        Sheet.OpenEdit();
        Sheet.New();
        Sheet.Name.SetValue('x');
        Sheet.Plain.SetValue(5);
    end;

    procedure SameControlTwice()
    var Sheet: TestPage "SN Sheet";
    begin
        NewSheetRow(Sheet);
        Sheet.Plain.SetValue(6);
    end;

    procedure TwoControls()
    var Sheet: TestPage "SN Sheet";
    begin
        NewSheetRow(Sheet);
        Sheet.Other.SetValue('abc');
    end;

    procedure NameOnlyTyped()
    var Card: TestPage "SN Card";
    begin
        Open(Card);
        Card.Name.SetValue('x');
        Card.Plain.SetValue(5);
    end;
}
"#;

fn refused(routine: &str) -> bool {
    matches!(run_in(SRC, "T", routine), Err(Signal::Unsupported(_)))
}

#[test]
fn the_same_expression_control_twice_runs() {
    run_in(SRC, "T", "SameControlTwice").unwrap();
}

#[test]
fn a_second_expression_control_is_refused() {
    assert!(refused("TwoControls"));
}

#[test]
fn a_card_with_only_a_non_key_field_typed_is_refused() {
    assert!(refused("NameOnlyTyped"));
}
