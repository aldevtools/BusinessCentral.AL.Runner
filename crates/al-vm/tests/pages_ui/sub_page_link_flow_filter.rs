//! `field(F)` of a SubPageLink with F a FlowFilter of the host: the part takes the host's filter on F, not the blank value of F
//! (al-runner issue 12101, assumption `subpagelink-host-flowfilter`). Measured, not pinned yet: corpus PR 2919, "XA HXT
//! Tests" Flow_* and FlowFilter_* (Enum), and corpus PR 2983, "XA FFL Tests" (Code, Date, Integer and Enum).

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_testkit::text;

const SRC: &str = r#"
enum 50900 "SPF Kind"
{
    value(0; Zero) { }
    value(1; One) { }
    value(2; Two) { }
}

table 50900 "SPF Entry"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Dim; Code[10]) { }
        field(3; Posted; Date) { }
        field(4; Num; Integer) { }
        field(5; Kind; Enum "SPF Kind") { }
        field(6; Amount; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50901 "SPF Host"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Code[10]) { }
        field(2; "Dim Filter"; Code[10]) { FieldClass = FlowFilter; }
        field(3; "Date Filter"; Date) { FieldClass = FlowFilter; }
        field(4; "Num Filter"; Integer) { FieldClass = FlowFilter; }
        field(5; "Kind Filter"; Enum "SPF Kind") { FieldClass = FlowFilter; }
        field(6; Total; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("SPF Entry".Amount where(Dim = field("Dim Filter"), Posted = field("Date Filter"),
                Num = field("Num Filter"), Kind = field("Kind Filter")));
        }
    }
    keys { key(PK; Id) { } }
}

page 50902 "SPF Part"
{
    PageType = CardPart;
    SourceTable = "SPF Host";
    layout
    {
        area(Content)
        {
            field(Total; Rec.Total) { ApplicationArea = All; }
            field(Filters; LinkFilters()) { ApplicationArea = All; }
        }
    }
    local procedure LinkFilters() Result: Text
    begin
        Rec.FilterGroup(4);
        Result := Rec.GetFilters();
        Rec.FilterGroup(0);
    end;
}

page 50903 "SPF Card"
{
    PageType = Card;
    SourceTable = "SPF Host";
    layout
    {
        area(Content) { field(Id; Rec.Id) { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Box; "SPF Part")
            {
                SubPageLink = Id = field(Id), "Dim Filter" = field("Dim Filter"), "Date Filter" = field("Date Filter"),
                    "Num Filter" = field("Num Filter"), "Kind Filter" = field("Kind Filter");
                ApplicationArea = All;
            }
        }
    }
}

page 50905 "SPF Date Card"
{
    PageType = Card;
    SourceTable = "SPF Host";
    layout
    {
        area(Content) { field(Id; Rec.Id) { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Box; "SPF Part")
            {
                SubPageLink = Id = field(Id), "Date Filter" = field("Date Filter");
                ApplicationArea = All;
            }
        }
    }
}

codeunit 50905 "SPF Log"
{
    SingleInstance = true;
    procedure Add() begin Calls += 1; end;
    procedure Reset() begin Calls := 0; end;
    procedure Get(): Integer begin exit(Calls); end;
    var Calls: Integer;
}

page 50906 "SPF Act Card"
{
    PageType = Card;
    SourceTable = "SPF Host";
    layout
    {
        area(Content) { field(Id; Rec.Id) { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Box; "SPF Part")
            {
                SubPageLink = Id = field(Id), "Dim Filter" = field("Dim Filter");
                ApplicationArea = All;
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(CrossDim)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.FilterGroup(-1);
                    Rec.SetFilter("Dim Filter", 'D1');
                    Rec.FilterGroup(0);
                    CurrPage.Update(false);
                end;
            }
            action(ClearDim)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange("Dim Filter");
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 50907 "SPF Find List"
{
    PageType = ListPart;
    SourceTable = "SPF Host";
    layout
    {
        area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } }
    }
    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "SPF Log";
    begin
        Log.Add();
        exit(Rec.Find(Which));
    end;
}

page 50908 "SPF Find Card"
{
    PageType = Card;
    SourceTable = "SPF Host";
    layout
    {
        area(Content) { field(Id; Rec.Id) { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Rows; "SPF Find List")
            {
                SubPageLink = "Dim Filter" = field("Dim Filter");
                ApplicationArea = All;
            }
        }
    }
}

codeunit 50904 C
{
    var
        P: TestPage "SPF Card";
        Q: TestPage "SPF Date Card";

    local procedure Add(No: Integer; Dim: Code[10]; Posted: Date; Num: Integer; Kind: Enum "SPF Kind"; Amount: Integer)
    var
        E: Record "SPF Entry";
    begin
        E."No." := No;
        E.Dim := Dim;
        E.Posted := Posted;
        E.Num := Num;
        E.Kind := Kind;
        E.Amount := Amount;
        E.Insert();
    end;

    local procedure Open(var H: Record "SPF Host")
    begin
        Add(1, 'D1', DMY2Date(1, 1, 2024), 1, "SPF Kind"::One, 1);
        Add(2, 'D2', DMY2Date(1, 2, 2024), 2, "SPF Kind"::Two, 10);
        Add(3, '', DMY2Date(1, 3, 2024), 0, "SPF Kind"::Zero, 100);
        Add(4, 'D2', 0D, 0, "SPF Kind"::Zero, 1000);
        H.Id := 'H';
        H.Insert();
        P.Trap();
    end;

    local procedure Read(): Text
    begin
        exit(P.Box.Total.Value() + '[' + P.Box.Filters.Value() + ']');
    end;

    procedure NoFilter(): Text
    var
        H: Record "SPF Host";
    begin
        Open(H);
        Page.Run(Page::"SPF Card", H);
        exit(Read());
    end;

    procedure CodeFilter(): Text
    var
        H: Record "SPF Host";
    begin
        Open(H);
        H.SetRange("Dim Filter", 'D1');
        Page.Run(Page::"SPF Card", H);
        exit(Read());
    end;

    procedure CodeExpression(): Text
    var
        H: Record "SPF Host";
    begin
        Open(H);
        H.SetFilter("Dim Filter", 'D1|D2');
        Page.Run(Page::"SPF Card", H);
        exit(Read());
    end;

    procedure DateRange(): Text
    var
        H: Record "SPF Host";
    begin
        Open(H);
        H.SetRange("Date Filter", DMY2Date(1, 2, 2024), DMY2Date(1, 3, 2024));
        Page.Run(Page::"SPF Card", H);
        exit(Read());
    end;

    procedure DateOnlyRange(): Text
    var
        H: Record "SPF Host";
    begin
        Open(H);
        H.SetRange("Date Filter", DMY2Date(1, 2, 2024), DMY2Date(1, 3, 2024));
        exit(OpenDateCard(H));
    end;

    procedure BlankDateFilter(): Text
    var
        H: Record "SPF Host";
    begin
        Open(H);
        H.SetRange("Date Filter", 0D);
        exit(OpenDateCard(H));
    end;

    local procedure OpenDateCard(var H: Record "SPF Host"): Text
    begin
        Q.Trap();
        Page.Run(Page::"SPF Date Card", H);
        exit(Q.Box.Total.Value() + '[' + Q.Box.Filters.Value() + ']');
    end;

    procedure IntegerAndEnum(): Text
    var
        H: Record "SPF Host";
    begin
        Open(H);
        H.SetRange("Num Filter", 2);
        H.SetRange("Kind Filter", "SPF Kind"::Two);
        Page.Run(Page::"SPF Card", H);
        exit(Read());
    end;

    procedure SetOnTheOpenPage(): Text
    var
        H: Record "SPF Host";
    begin
        Open(H);
        Page.Run(Page::"SPF Card", H);
        P.Filter.SetFilter("Dim Filter", 'D1');
        exit(Read());
    end;

    procedure ClearedByHostAction(): Text
    var
        H: Record "SPF Host";
        A: TestPage "SPF Act Card";
        Before: Text;
    begin
        Open(H);
        H.SetRange("Dim Filter", 'D1');
        A.Trap();
        Page.Run(Page::"SPF Act Card", H);
        Before := A.Box.Total.Value();
        A.ClearDim.Invoke();
        exit(Before + '>' + A.Box.Total.Value() + '[' + A.Box.Filters.Value() + ']');
    end;

    procedure HostMovesEq(): Text
    begin
        exit(HostMoves('=D1'));
    end;

    procedure HostMovesOr(): Text
    begin
        exit(HostMoves('D1|D2'));
    end;

    procedure HostMovesNotEqual(): Text
    begin
        exit(HostMoves('<>D1'));
    end;

    local procedure HostMoves(Filter: Text): Text
    var
        H: Record "SPF Host";
        F: TestPage "SPF Find Card";
        Log: Codeunit "SPF Log";
    begin
        Open(H);
        H.Id := 'I';
        H.Insert();
        H.Get('H');
        H.SetFilter("Dim Filter", Filter);
        F.Trap();
        Page.Run(Page::"SPF Find Card", H);
        F.Rows.Last();
        Log.Reset();
        F.Next();
        exit(Format(Log.Get()) + ':' + F.Rows.Id.Value());
    end;

    procedure GroupMinusOne(): Text
    var
        H: Record "SPF Host";
        A: TestPage "SPF Act Card";
    begin
        Open(H);
        A.Trap();
        Page.Run(Page::"SPF Act Card", H);
        A.CrossDim.Invoke();
        exit(A.Box.Total.Value() + '[' + A.Box.Filters.Value() + ']');
    end;
}
"#;

fn run(routine: &str) -> (String, bool) {
    assumptions::clear_hits();
    let out: Result<String, Signal> = al_testkit::run_in(SRC, "C", routine).map(|v| text(Ok(v)));
    let flagged = assumptions::take_hits().contains(&Assumption::SubpagelinkHostFlowfilter);
    (out.expect("runs"), flagged)
}

#[test]
fn a_host_without_a_filter_gives_the_part_none() {
    let (out, flagged) = run("NoFilter");
    assert_eq!(out, "1111[Id: H]");
    assert!(flagged);
}

#[test]
fn the_part_takes_the_hosts_code_filter() {
    assert_eq!(run("CodeFilter"), ("1[Id: H, Dim Filter: D1]".into(), true));
}

#[test]
fn a_filter_expression_passes_as_it_is() {
    assert_eq!(run("CodeExpression"), ("1011[Id: H, Dim Filter: D1|D2]".into(), true));
}

#[test]
fn the_part_takes_the_hosts_date_range() {
    assert_eq!(
        run("DateRange"),
        ("110[Id: H, Date Filter: 02/01/24..03/01/24]".into(), true)
    );
}

#[test]
fn integer_and_enum_filters_pass_too() {
    assert_eq!(
        run("IntegerAndEnum"),
        ("10[Id: H, Num Filter: 2, Kind Filter: Two]".into(), true)
    );
}

#[test]
fn a_filter_set_on_the_open_page_reaches_the_part() {
    assert_eq!(run("SetOnTheOpenPage"), ("1[Id: H, Dim Filter: D1]".into(), true));
}

/// Removing the host's filter while the page is open is not measured: the part takes the blank value again, as on main.
#[test]
fn a_removed_host_filter_keeps_the_blank_value() {
    assert_eq!(run("ClearedByHostAction").0, "1>100[Id: H, Dim Filter: '']");
}

/// The host's filter does not change as the host moves, so a part with OnFindRecord is not read again.
#[test]
fn an_unchanged_filter_keeps_the_parts_rows() {
    for routine in ["HostMovesEq", "HostMovesOr", "HostMovesNotEqual"] {
        assert_eq!(run(routine), ("0:I".into(), true), "{routine}");
    }
}

/// Only filter groups 0 and 2 are measured.
#[test]
fn a_filter_in_group_minus_one_is_not_served() {
    // The flag is the measured open, before the action: no filter on the host.
    assert_eq!(run("GroupMinusOne").0, "100[Id: H, Dim Filter: '']");
}

/// BC differs by version here (corpus PR 2983 Date_BlankValue: the 28 series passes the filter `''`, the 29 series none), so a
/// blank Date filter keeps the answer of before. The card links no other FlowFilter, so the mark tells the two paths apart.
#[test]
fn a_blank_date_filter_is_not_served() {
    assert!(run("DateOnlyRange").1);
    assert_eq!(run("BlankDateFilter"), ("1000[Id: H, Date Filter: '']".into(), false));
}
