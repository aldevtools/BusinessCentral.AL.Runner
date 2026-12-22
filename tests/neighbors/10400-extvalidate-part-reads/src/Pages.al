// The pages of the neighbor shapes of al-runner issue 10400: a ListPlus page with a source table, two controls bound to
// protected Enum page variables, each with its own OnValidate, and four parts of its own: a plain ListPart, a ListPart with
// code, the plain ListPart again with a SubPageLink, and a plain ListPart over a table declared TableType = Temporary. A pageextension of this app gives the ViewBy control an
// OnAfterValidate through modify() and adds a CardPart with Visible = a variable of the extension (false) and a plain
// ListPart. A List page with the same Enum control and the plain ListPart.
table 51030 "N10400 Row"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 51031 "N10400 Line"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Capacity; Decimal) { }
    }
    keys { key(PK; "Line No.") { Clustered = true; } }
}

table 51044 "N10400 Temp Line"
{
    TableType = Temporary;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Capacity; Decimal) { }
    }
    keys { key(PK; "Line No.") { Clustered = true; } }
}

page 51045 "N10400 Temp Lines"
{
    PageType = ListPart;
    SourceTable = "N10400 Temp Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Capacity; Rec.Capacity) { ApplicationArea = All; }
            }
        }
    }
}

enum 51032 "N10400 Period"
{
    value(0; Day) { Caption = 'Day'; }
    value(1; Week) { Caption = 'Week'; }
    value(2; Month) { Caption = 'Month'; }
}

codeunit 51033 "N10400 Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Entries;
        Entries := '';
        exit(Result);
    end;

    procedure Expect(Want: Text)
    var
        Got: Text;
    begin
        Got := Take();
        if Got <> Want then
            Error('The triggers ran as %1, not as %2', Got, Want);
    end;
}

page 51034 "N10400 Lines"
{
    PageType = ListPart;
    SourceTable = "N10400 Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Capacity; Rec.Capacity) { ApplicationArea = All; }
            }
        }
    }
}

page 51035 "N10400 Card"
{
    PageType = CardPart;
    SourceTable = "N10400 Line";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(Capacity; Rec.Capacity) { ApplicationArea = All; }
        }
    }
}

page 51036 "N10400 Coded Lines"
{
    PageType = ListPart;
    SourceTable = "N10400 Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Capacity; Rec.Capacity) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Seen += 1;
    end;

    var
        Seen: Integer;
}

page 51037 "N10400 ListPlus"
{
    PageType = ListPlus;
    SourceTable = "N10400 Row";

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('page.ViewBy(' + Format(ViewBy) + ')');
                    end;
                }
                field(ViewAs; ViewAs)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('page.ViewAs(' + Format(ViewAs) + ')');
                    end;
                }
            }
            part(Lines; "N10400 Lines") { ApplicationArea = All; }
            part(Coded; "N10400 Coded Lines") { ApplicationArea = All; }
            part(Linked; "N10400 Lines") { ApplicationArea = All; SubPageLink = "Line No." = const(1); }
            part(TempLines; "N10400 Temp Lines") { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "N10400 Log";

    protected var
        ViewBy: Enum "N10400 Period";
        ViewAs: Enum "N10400 Period";
}

pageextension 51038 "N10400 ListPlus Ext" extends "N10400 ListPlus"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnAfterValidate()
            begin
                Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')');
            end;
        }
        addlast(Content)
        {
            part(ExtCard; "N10400 Card") { ApplicationArea = All; Visible = ShowExtCard; }
            part(ExtLines; "N10400 Lines") { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "N10400 Log";
        ShowExtCard: Boolean;
}

page 51039 "N10400 List"
{
    PageType = List;
    SourceTable = "N10400 Row";

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('page.ViewBy(' + Format(ViewBy) + ')');
                    end;
                }
            }
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
            part(Lines; "N10400 Lines") { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "N10400 Log";

    protected var
        ViewBy: Enum "N10400 Period";
}

pageextension 51040 "N10400 List Ext" extends "N10400 List"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnAfterValidate()
            begin
                Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')');
            end;
        }
    }

    var
        Log: Codeunit "N10400 Log";
}
