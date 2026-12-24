// The objects of another app that the neighbors of pages/get_field_cells.rs extend.
table 77352 "NB GF Base Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[50]) { DataClassification = SystemMetadata; }
        field(3; Qty; Integer) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 77350 "NB GF Base Role"
{
    PageType = RoleCenter;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(RoleCenter)
        {
        }
    }
}

page 77351 "NB GF Base Card Part"
{
    PageType = CardPart;
    SourceTable = "NB GF Base Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Inner)
            {
                field(PartName; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

page 77353 "NB GF Base Sheet"
{
    PageType = Worksheet;
    SourceTable = "NB GF Base Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
        area(Promoted)
        {
            actionref(ActRef; Act) { }
        }
    }
}

page 77354 "NB GF Base Lines Part"
{
    PageType = ListPart;
    SourceTable = "NB GF Base Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

page 77355 "NB GF Base Card"
{
    PageType = Card;
    SourceTable = "NB GF Base Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB GF Base Lines Part") { }
        }
    }
}

page 77356 "NB GF Base Own Part"
{
    PageType = CardPart;
    SourceTable = "NB GF Base Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Inner)
            {
                field(PartName; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

page 77357 "NB GF Base Host"
{
    PageType = Card;
    SourceTable = "NB GF Base Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Part; "NB GF Base Own Part") { ApplicationArea = All; SubPageLink = "No." = field("No."); }
        }
    }
}

pageextension 77358 "NB GF Base Host Ext" extends "NB GF Base Host"
{
    layout
    {
        addlast(General)
        {
            field(HostExt; Rec.Qty) { ApplicationArea = All; }
        }
    }
}

// Reads a page of this app that an extension of the app under test extends.
codeunit 77359 "NB GF Base Reads"
{
    procedure OwnActionRef() Shown: Text
    var
        Row: Record "NB GF Base Row";
        Pg: TestPage "NB GF Base Sheet";
    begin
        if Row.IsEmpty() then begin
            Row."No." := 'R1';
            Row.Insert();
            Commit();
        end;
        Pg.OpenEdit();
        Shown := Pg.GetField(1522352417).Value();
    end;

    procedure PartCaption() Shown: Text
    var
        Row: Record "NB GF Base Row";
        Pg: TestPage "NB GF Base Card";
    begin
        if Row.IsEmpty() then begin
            Row."No." := 'R1';
            Row.Insert();
            Commit();
        end;
        Pg.OpenView();
        Shown := Pg.GetField(1174916787).Caption();
    end;

    procedure PartVisible() Shown: Text
    var
        Row: Record "NB GF Base Row";
        Pg: TestPage "NB GF Base Card";
    begin
        if Row.IsEmpty() then begin
            Row."No." := 'R1';
            Row.Insert();
            Commit();
        end;
        Pg.OpenView();
        Shown := Format(Pg.GetField(1174916787).Visible());
    end;

    procedure HostExtFieldByExtId() Shown: Text
    var
        Row: Record "NB GF Base Row";
        Pg: TestPage "NB GF Base Host";
    begin
        if Row.IsEmpty() then begin
            Row."No." := 'R1';
            Row.Insert();
            Commit();
        end;
        Pg.OpenEdit();
        Shown := Pg.Part.GetField(1219984786).Value();
    end;

    procedure HostExtFieldByHostId() Shown: Text
    var
        Row: Record "NB GF Base Row";
        Pg: TestPage "NB GF Base Host";
    begin
        if Row.IsEmpty() then begin
            Row."No." := 'R1';
            Row.Insert();
            Commit();
        end;
        Pg.OpenEdit();
        Shown := Pg.Part.GetField(1120667629).Value();
    end;
}
