// The by-value copy here holds the view of a field sorted descending by SetAscending, which no probe pins: main and head
// mark it. Each test is one shape next to the served `RecordRef.SetTable(Rec)` from a codeunit.
codeunit 50110 "STB Shapes"
{
    procedure Count(RecVariant: Variant)
    var
        Header: Record "STB Header";
        RecRef: RecordRef;
    begin
        RecRef.GetTable(RecVariant);
        RecRef.SetTable(Header);
        Header.Count();
    end;

    procedure HandOnByValue(RecVariant: Variant)
    var
        Header: Record "STB Header";
        RecRef: RecordRef;
    begin
        RecRef.GetTable(RecVariant);
        RecRef.SetTable(Header);
        Filters(Header);
    end;

    local procedure Filters(Header: Record "STB Header")
    begin
        Header.GetFilters();
    end;

    procedure HandBackToRef(RecVariant: Variant)
    var
        Header: Record "STB Header";
        RecRef: RecordRef;
        Second: RecordRef;
    begin
        RecRef.GetTable(RecVariant);
        RecRef.SetTable(Header);
        Second.GetTable(Header);
        Second.Count();
    end;

    procedure ResetThenCount(RecVariant: Variant)
    var
        Header: Record "STB Header";
        RecRef: RecordRef;
    begin
        RecRef.GetTable(RecVariant);
        RecRef.SetTable(Header);
        Header.Reset();
        if Header.Count() <> 1 then
            Error('count %1', Header.Count());
    end;

    procedure VariantTarget(RecVariant: Variant)
    var
        Target: Variant;
        Header: Record "STB Header";
        RecRef: RecordRef;
    begin
        RecRef.GetTable(RecVariant);
        Target := Header;
        RecRef.SetTable(Target);
    end;

    procedure RefInVariant(RecVariant: Variant)
    var
        RecRef: RecordRef;
        Second: RecordRef;
        Target: Variant;
    begin
        RecRef.GetTable(RecVariant);
        Target := Second;
        RecRef.SetTable(Target);
    end;

    procedure ShareTable(RecVariant: Variant)
    var
        Header: Record "STB Header";
        RecRef: RecordRef;
    begin
        RecRef.GetTable(RecVariant);
        RecRef.SetTable(Header, false);
    end;

    procedure TemporaryTarget(RecVariant: Variant)
    var
        Header: Record "STB Header" temporary;
        RecRef: RecordRef;
    begin
        RecRef.GetTable(RecVariant);
        RecRef.SetTable(Header);
    end;

    procedure OtherTable(RecVariant: Variant)
    var
        Line: Record "STB Line";
        RecRef: RecordRef;
    begin
        RecRef.GetTable(RecVariant);
        RecRef.SetTable(Line);
    end;
}

page 50120 "STB Page"
{
    PageType = Card;
    SourceTable = "STB Header";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }
}

report 50121 "STB Own SetTable"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Header; "STB Header")
        {
            trigger OnPreDataItem()
            begin
                SetCurrentKey(Kind);
                SetAscending(Kind, false);
            end;

            trigger OnAfterGetRecord()
            begin
                ByValue(Header);
            end;
        }
    }

    local procedure ByValue(Rec: Record "STB Header")
    var
        Filled: Record "STB Header";
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Rec);
        RecRef.SetTable(Filled);
    end;
}

codeunit 50111 "STB Shape Tests"
{
    Subtype = Test;

    local procedure Source(var Header: Record "STB Header")
    begin
        Header.DeleteAll();
        Header.Init();
        Header."No." := 'A';
        Header.Kind := 1;
        Header.Insert();
        Header.SetCurrentKey(Kind);
        Header.SetAscending("Customer No.", false);
        Header.FindFirst();
    end;

    [Test]
    procedure ViewReadRefuses()
    var
        Header: Record "STB Header";
    begin
        Source(Header);
        CountByValue(Header);
    end;

    local procedure CountByValue(Rec: Record "STB Header")
    var
        Shapes: Codeunit "STB Shapes";
    begin
        Shapes.Count(Rec);
    end;

    [Test]
    procedure HandedOnByValueRefuses()
    var
        Header: Record "STB Header";
    begin
        Source(Header);
        HandOn(Header);
    end;

    local procedure HandOn(Rec: Record "STB Header")
    var
        Shapes: Codeunit "STB Shapes";
    begin
        Shapes.HandOnByValue(Rec);
    end;

    [Test]
    procedure BackIntoRefRefuses()
    var
        Header: Record "STB Header";
    begin
        Source(Header);
        BackIntoRef(Header);
    end;

    local procedure BackIntoRef(Rec: Record "STB Header")
    var
        Shapes: Codeunit "STB Shapes";
    begin
        Shapes.HandBackToRef(Rec);
    end;

    [Test]
    procedure ResetGivesAFreshView()
    var
        Header: Record "STB Header";
    begin
        Source(Header);
        ResetIt(Header);
    end;

    local procedure ResetIt(Rec: Record "STB Header")
    var
        Shapes: Codeunit "STB Shapes";
    begin
        Shapes.ResetThenCount(Rec);
    end;

    [Test]
    procedure VariantTargetShape()
    var
        Header: Record "STB Header";
    begin
        Source(Header);
        ToVariant(Header);
    end;

    local procedure ToVariant(Rec: Record "STB Header")
    var
        Shapes: Codeunit "STB Shapes";
    begin
        Shapes.VariantTarget(Rec);
    end;

    [Test]
    procedure RefInVariantShape()
    var
        Header: Record "STB Header";
    begin
        Source(Header);
        ToRefInVariant(Header);
    end;

    local procedure ToRefInVariant(Rec: Record "STB Header")
    var
        Shapes: Codeunit "STB Shapes";
    begin
        Shapes.RefInVariant(Rec);
    end;

    [Test]
    procedure ShareTableShape()
    var
        Header: Record "STB Header";
    begin
        Source(Header);
        Share(Header);
    end;

    local procedure Share(Rec: Record "STB Header")
    var
        Shapes: Codeunit "STB Shapes";
    begin
        Shapes.ShareTable(Rec);
    end;

    [Test]
    procedure TemporaryTargetRefuses()
    var
        Header: Record "STB Header";
    begin
        Source(Header);
        ToTemporary(Header);
    end;

    local procedure ToTemporary(Rec: Record "STB Header")
    var
        Shapes: Codeunit "STB Shapes";
    begin
        Shapes.TemporaryTarget(Rec);
    end;

    [Test]
    procedure OtherTableShape()
    var
        Header: Record "STB Header";
    begin
        Source(Header);
        ToOther(Header);
    end;

    local procedure ToOther(Rec: Record "STB Header")
    var
        Shapes: Codeunit "STB Shapes";
    begin
        Shapes.OtherTable(Rec);
    end;

    [Test]
    procedure SetTableByReportCodeRefuses()
    begin
        Report.RunModal(Report::"STB Own SetTable", false, false);
    end;
}
