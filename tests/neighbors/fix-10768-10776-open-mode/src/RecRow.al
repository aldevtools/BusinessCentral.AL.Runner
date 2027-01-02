// Which row OpenNew of a StandardDialog or NavigatePage shows when OnOpenPage leaves Rec on a row (BC 28.5; corpus PR 2511,
// "PAG OMr RecRow"). DlgMarked is not measured: it expects the new row main starts.

table 81800 "LT RR Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Integer) { } field(2; Label; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 81801 "LT RR DlgDbLast"
{
    PageType = StandardDialog;
    SourceTable = "LT RR Row";
    layout { area(Content) { field(KeyCtl; Rec."No.") { ApplicationArea = All; } field(LabelCtl; Rec.Label) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.FindLast();
    end;
}

page 81802 "LT RR NavDbLast"
{
    PageType = NavigatePage;
    SourceTable = "LT RR Row";
    layout { area(Content) { field(KeyCtl; Rec."No.") { ApplicationArea = All; } field(LabelCtl; Rec.Label) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.FindLast();
    end;
}

page 81803 "LT RR NavTempCoded"
{
    PageType = NavigatePage;
    SourceTable = "LT RR Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(KeyCtl; Rec."No.") { ApplicationArea = All; } field(LabelCtl; Rec.Label) { ApplicationArea = All; trigger OnValidate() begin end; } } }
    trigger OnOpenPage()
    begin
        Rec.Init(); Rec."No." := 1; Rec.Label := 'one'; Rec.Insert(); Rec.Init(); Rec."No." := 2; Rec.Label := 'two'; Rec.Insert();
    end;
}

page 81804 "LT RR DlgTempCoded"
{
    PageType = StandardDialog;
    SourceTable = "LT RR Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(KeyCtl; Rec."No.") { ApplicationArea = All; } field(LabelCtl; Rec.Label) { ApplicationArea = All; trigger OnValidate() begin end; } } }
    trigger OnOpenPage()
    begin
        Rec.Init(); Rec."No." := 1; Rec.Label := 'one'; Rec.Insert(); Rec.Init(); Rec."No." := 2; Rec.Label := 'two'; Rec.Insert();
    end;
}

page 81805 "LT RR DlgUnsaved"
{
    PageType = StandardDialog;
    SourceTable = "LT RR Row";
    layout { area(Content) { field(KeyCtl; Rec."No.") { ApplicationArea = All; } field(LabelCtl; Rec.Label) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.FindLast(); Rec.Label := 'mem';
    end;
}

page 81806 "LT RR DlgFiltered"
{
    PageType = StandardDialog;
    SourceTable = "LT RR Row";
    layout { area(Content) { field(KeyCtl; Rec."No.") { ApplicationArea = All; } field(LabelCtl; Rec.Label) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.SetFilter("No.", '>=1'); Rec.FindLast();
    end;
}

page 81807 "LT RR NavFiltered"
{
    PageType = NavigatePage;
    SourceTable = "LT RR Row";
    layout { area(Content) { field(KeyCtl; Rec."No.") { ApplicationArea = All; } field(LabelCtl; Rec.Label) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.SetFilter("No.", '>=1'); Rec.FindLast();
    end;
}

page 81808 "LT RR DlgFilterOnly"
{
    PageType = StandardDialog;
    SourceTable = "LT RR Row";
    layout { area(Content) { field(KeyCtl; Rec."No.") { ApplicationArea = All; } field(LabelCtl; Rec.Label) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.SetRange("No.", 2);
    end;
}

page 81809 "LT RR DlgMarked"
{
    PageType = StandardDialog;
    SourceTable = "LT RR Row";
    layout { area(Content) { field(KeyCtl; Rec."No.") { ApplicationArea = All; } field(LabelCtl; Rec.Label) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Get(2); Rec.Mark(true); Rec.MarkedOnly(true);
    end;
}

codeunit 81815 "LT RR Tests"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "LT RR Row";
    begin
        R.DeleteAll();
        R."No." := 1; R.Label := 'one'; R.Insert();
        R."No." := 2; R.Label := 'two'; R.Insert();
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;

    [Test]
    procedure DlgDbLast()
    var P: TestPage "LT RR DlgDbLast";
    begin
        Seed();
        P.OpenNew();
        Check('2 two', P.KeyCtl.Value() + ' ' + P.LabelCtl.Value());
    end;

    [Test]
    procedure NavDbLast()
    var P: TestPage "LT RR NavDbLast";
    begin
        Seed();
        P.OpenNew();
        Check('2 two', P.KeyCtl.Value() + ' ' + P.LabelCtl.Value());
    end;

    [Test]
    procedure NavTempCoded()
    var P: TestPage "LT RR NavTempCoded";
    begin
        Seed();
        P.OpenNew();
        Check('2 two', P.KeyCtl.Value() + ' ' + P.LabelCtl.Value());
    end;

    [Test]
    procedure DlgTempCoded()
    var P: TestPage "LT RR DlgTempCoded";
    begin
        Seed();
        P.OpenNew();
        Check('2 two', P.KeyCtl.Value() + ' ' + P.LabelCtl.Value());
    end;

    [Test]
    procedure DlgUnsaved()
    var P: TestPage "LT RR DlgUnsaved";
    begin
        Seed();
        P.OpenNew();
        Check('2 two', P.KeyCtl.Value() + ' ' + P.LabelCtl.Value());
    end;

    [Test]
    procedure DlgFiltered()
    var P: TestPage "LT RR DlgFiltered";
    begin
        Seed();
        P.OpenNew();
        Check('2 two', P.KeyCtl.Value() + ' ' + P.LabelCtl.Value());
    end;

    [Test]
    procedure NavFiltered()
    var P: TestPage "LT RR NavFiltered";
    begin
        Seed();
        P.OpenNew();
        Check('2 two', P.KeyCtl.Value() + ' ' + P.LabelCtl.Value());
    end;

    [Test]
    procedure DlgFilterOnly()
    var P: TestPage "LT RR DlgFilterOnly";
    begin
        Seed();
        P.OpenNew();
        Check('2 two', P.KeyCtl.Value() + ' ' + P.LabelCtl.Value());
    end;

    [Test]
    procedure DlgMarked()
    var P: TestPage "LT RR DlgMarked";
    begin
        Seed();
        P.OpenNew();
        Check('0 ', P.KeyCtl.Value() + ' ' + P.LabelCtl.Value());
    end;
}
