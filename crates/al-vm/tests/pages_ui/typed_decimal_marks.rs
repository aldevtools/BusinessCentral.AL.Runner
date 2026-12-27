//! The assumption `testpage-typed-decimal-places` marks a Decimal control only where the shown text, the stored value or the
//! refusal differs from the answer without it.

use al_builtins::assumptions::{Assumption, take_hits};
use al_testkit::{run_in, text};

const SRC: &str = r#"
table 4 Currency
{
    fields { field(1; Code; Code[10]) { } field(2; "Amount Decimal Places"; Text[5]) { } field(3; "Unit-Amount Decimal Places"; Text[5]) { } }
    keys { key(PK; Code) { } }
}
table 50100 "Mark Row"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Two; Decimal) { DecimalPlaces = 2 : 2; }
        field(3; Three; Decimal) { DecimalPlaces = 3 : 3; }
        field(4; UpToTwo; Decimal) { DecimalPlaces = 0 : 2; }
        field(5; "Currency Code"; Code[10]) { }
        field(6; Amount; Decimal) { AutoFormatType = 1; AutoFormatExpression = Rec."Currency Code"; }
        field(7; Both; Decimal) { AutoFormatType = 1; DecimalPlaces = 0 : 5; }
        field(8; UpToFour; Decimal) { DecimalPlaces = 0 : 4; }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}
page 50100 "Mark No Source"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            field(TwoCtl; Global.Two) { }
            field(ThreeCtl; Global.Three) { }
            field(AmountCtl; Global.Amount) { }
            field(OpenMin; Shown) { DecimalPlaces = 2 :; }
            field(OpenMin3; Shown) { DecimalPlaces = 3 :; }
        }
    }
    trigger OnOpenPage()
    var
        Currency: Record Currency;
    begin
        Currency.Code := 'K3';
        Currency."Amount Decimal Places" := '3:3';
        if Currency.Insert() then;
        Global.Two := 1.5;
        Global.Three := 1.5;
        Global.Amount := 1.5;
        Global."Currency Code" := Setup.Get();
        Shown := 1.5;
    end;

    var
        Global: Record "Mark Row";
        Setup: Codeunit Setup;
        Shown: Decimal;
}
codeunit 50101 Setup
{
    SingleInstance = true;

    procedure Set(NewCode: Code[10])
    begin
        CurrencyCode := NewCode;
    end;

    procedure Get(): Code[10]
    begin
        exit(CurrencyCode);
    end;

    var
        CurrencyCode: Code[10];
}
page 50101 "Mark Card"
{
    PageType = Card;
    SourceTable = "Mark Row";
    layout
    {
        area(Content)
        {
            field(Wide; Rec.UpToTwo) { DecimalPlaces = 0 : 5; }
            field(BothCtl; Rec.Both) { }
            field(Bound; Rec.Two) { MaxValue = 1; }
            field(WideBound; Rec.UpToFour) { MaxValue = 1; }
        }
    }
}
codeunit 50100 T
{
    procedure NoSource(CurrencyCode: Code[10]; Which: Integer): Text
    var
        Setup: Codeunit Setup;
        P: TestPage "Mark No Source";
    begin
        Setup.Set(CurrencyCode);
        P.OpenEdit();
        case Which of
            1: exit(P.TwoCtl.Value());
            2: exit(P.ThreeCtl.Value());
            3: exit(P.AmountCtl.Value());
            4: exit(P.OpenMin.Value());
            5: exit(P.OpenMin3.Value());
        end;
    end;

    procedure Two(): Text
    begin
        exit(NoSource('', 1));
    end;

    procedure Three(): Text
    begin
        exit(NoSource('', 2));
    end;

    procedure AmountBlank(): Text
    begin
        exit(NoSource('', 3));
    end;

    procedure AmountK3(): Text
    begin
        exit(NoSource('K3', 3));
    end;

    procedure OpenMinimum(): Text
    begin
        exit(NoSource('', 4));
    end;

    procedure OpenMinimum3(): Text
    begin
        exit(NoSource('', 5));
    end;

    local procedure Card(Amount: Decimal; Both: Boolean): Text
    var
        Row: Record "Mark Row";
        P: TestPage "Mark Card";
    begin
        Row.UpToTwo := Amount;
        Row.Both := Amount;
        Row.Insert();
        P.OpenEdit();
        P.GoToRecord(Row);
        if Both then
            exit(P.BothCtl.Value());
        exit(P.Wide.Value());
    end;

    procedure WideSame(): Text
    begin
        exit(Card(1.5, false));
    end;

    procedure WideCut(): Text
    begin
        exit(Card(1.234, false));
    end;

    procedure BothSame(): Text
    begin
        exit(Card(1.25, true));
    end;

    procedure BothOther(): Text
    begin
        exit(Card(1.5, true));
    end;

    local procedure Refused(Amount: Decimal; Wide: Boolean): Text
    var
        Row: Record "Mark Row";
        P: TestPage "Mark Card";
    begin
        Row.Insert();
        P.OpenEdit();
        P.GoToRecord(Row);
        if Wide then
            asserterror P.WideBound.SetValue(Amount)
        else
            asserterror P.Bound.SetValue(Amount);
        exit(CopyStr(GetLastErrorText(), StrPos(GetLastErrorText(), 'Value: '), 13));
    end;

    procedure BoundRounded(): Text
    begin
        exit(Refused(1.234, false));
    end;

    procedure BoundTwoPlaces(): Text
    begin
        exit(Refused(1.25, true));
    end;

    procedure BoundThreePlaces(): Text
    begin
        exit(Refused(1.234, true));
    end;
}
"#;

/// The text the procedure `name` returns, and whether the assumption marked it.
fn read(name: &str) -> (String, bool) {
    take_hits();
    let shown = text(run_in(SRC, "T", name));
    (shown, take_hits().contains(&Assumption::TestPageTypedDecimalPlaces))
}

#[test]
fn a_dropped_field_marks_only_another_text() {
    assert_eq!(read("Two"), ("1.50".into(), false));
    assert_eq!(read("Three"), ("1.50".into(), true));
    assert_eq!(read("AmountBlank"), ("1.50".into(), false));
    assert_eq!(read("AmountK3"), ("1.50".into(), true));
}

#[test]
fn a_minimum_alone_marks_only_another_text() {
    assert_eq!(read("OpenMinimum"), ("1.50".into(), false));
    assert_eq!(read("OpenMinimum3"), ("1.500".into(), true));
}

#[test]
fn a_limit_of_the_field_marks_only_another_text() {
    assert_eq!(read("WideSame"), ("1.5".into(), false));
    assert_eq!(read("WideCut"), ("1.23".into(), true));
}

#[test]
fn an_auto_format_beside_decimal_places_marks_only_another_text() {
    assert_eq!(read("BothSame"), ("1.25".into(), false));
    assert_eq!(read("BothOther"), ("1.50".into(), true));
}

/// Without the assumption a number with more than two places outside the bounds was refused.
#[test]
fn a_refused_bound_marks_a_number_with_more_than_two_places() {
    assert_eq!(read("BoundRounded"), ("Value: 1.23. ".into(), false));
    assert_eq!(read("BoundTwoPlaces"), ("Value: 1.25. ".into(), false));
    assert_eq!(read("BoundThreePlaces"), ("Value: 1.234.".into(), true));
}
