// The app of the pages, as Base Application is for page 99000887 "Work Center Load" and its lines 99000888: a ListPlus host
// with two enum page-variable controls and load lines (Editable = false, SourceTableTemporary, DeleteAllowed, InsertAllowed,
// LinksAllowed, SaveValues, OnOpenPage, OnFindRecord, OnNextRecord and OnAfterGetRecord, a repeater with ShowCaption = false,
// fields with Caption, ToolTip, DecimalPlaces, AutoFormatType and OnDrillDown), which the neighbor app extends; a second host
// with lines nobody extends and lines that differ from the load lines in one fact each.
table 51080 "N10470 Row"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 51081 "N10470 Line"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Capacity; Decimal) { }
        field(3; Available; Decimal) { }
        field(4; Load; Decimal) { }
    }
    keys { key(PK; "Line No.") { Clustered = true; } }

    procedure FillLines()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec."Line No." := 1;
        Rec.Capacity := 8;
        Rec.Available := 5;
        Rec.Insert();
        Rec."Line No." := 2;
        Rec.Capacity := 16;
        Rec.Available := 12;
        Rec.Insert();
        Rec.FindFirst();
    end;
}

enum 51082 "N10470 Period"
{
    value(0; Day) { Caption = 'Day'; }
    value(1; Week) { Caption = 'Week'; }
    value(2; Month) { Caption = 'Month'; }
}

codeunit 51083 "N10470 Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        PartEntries: Text;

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

    procedure AddPart(Entry: Text)
    begin
        PartEntries += Entry + ';';
    end;

    procedure TakePart(): Text
    var
        Result: Text;
    begin
        Result := PartEntries;
        PartEntries := '';
        exit(Result);
    end;
}

page 51084 "N10470 Lines"
{
    Caption = 'Lines';
    DeleteAllowed = false;
    Editable = false;
    InsertAllowed = false;
    LinksAllowed = false;
    PageType = ListPart;
    SaveValues = true;
    SourceTable = "N10470 Line";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowCaption = false;
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Caption = 'Line No.'; ToolTip = 'The line.'; }
                field(Capacity; Rec.Capacity)
                {
                    ApplicationArea = All;
                    AutoFormatType = 0;
                    Caption = 'Capacity';
                    DecimalPlaces = 0 : 5;
                    ToolTip = 'The capacity.';

                    trigger OnDrillDown()
                    begin
                        Log.AddPart('lines.Capacity.OnDrillDown');
                    end;
                }
                field(Available; Rec.Available) { ApplicationArea = All; Caption = 'Available'; DecimalPlaces = 0 : 5; }
                field(Load; Rec.Load) { ApplicationArea = All; Caption = 'Load'; }
            }
        }
    }

    actions
    {
    }

    trigger OnOpenPage()
    begin
        Log.AddPart('lines.OnOpenPage');
        Rec.FillLines();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.AddPart('lines.OnFindRecord');
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        Log.AddPart('lines.OnNextRecord');
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.AddPart('lines.OnAfterGetRecord');
    end;

    var
        Log: Codeunit "N10470 Log";
}

// The load lines, never extended.
page 51085 "N10470 Bare Lines"
{
    Caption = 'Bare Lines';
    DeleteAllowed = false;
    Editable = false;
    InsertAllowed = false;
    LinksAllowed = false;
    PageType = ListPart;
    SaveValues = true;
    SourceTable = "N10470 Line";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowCaption = false;
                field(Capacity; Rec.Capacity) { ApplicationArea = All; Caption = 'Capacity'; ToolTip = 'The capacity.'; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FillLines();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

// One trigger more than the load lines: OnAfterGetCurrRecord.
page 51086 "N10470 CurrRec Lines"
{
    DeleteAllowed = false;
    Editable = false;
    InsertAllowed = false;
    LinksAllowed = false;
    PageType = ListPart;
    SaveValues = true;
    SourceTable = "N10470 Line";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows) { ShowCaption = false; field(Capacity; Rec.Capacity) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FillLines();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;
}

// One property less than the load lines: no Editable = false.
page 51087 "N10470 Editable Lines"
{
    DeleteAllowed = false;
    InsertAllowed = false;
    LinksAllowed = false;
    PageType = ListPart;
    SaveValues = true;
    SourceTable = "N10470 Line";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows) { ShowCaption = false; field(Capacity; Rec.Capacity) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FillLines();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

// The load lines with a page extension of their own app (below).
page 51088 "N10470 Same App Lines"
{
    DeleteAllowed = false;
    Editable = false;
    InsertAllowed = false;
    LinksAllowed = false;
    PageType = ListPart;
    SaveValues = true;
    SourceTable = "N10470 Line";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows) { ShowCaption = false; field(Capacity; Rec.Capacity) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FillLines();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

pageextension 51089 "N10470 Same App Lines Ext" extends "N10470 Same App Lines"
{
    layout
    {
        modify(Capacity) { Visible = not Flag; }
    }

    var
        Flag: Boolean;
}

// The load lines that the neighbor app extends with one more trigger than the measured extension (OnAfterGetCurrRecord).
page 51090 "N10470 Other Ext Lines"
{
    DeleteAllowed = false;
    Editable = false;
    InsertAllowed = false;
    LinksAllowed = false;
    PageType = ListPart;
    SaveValues = true;
    SourceTable = "N10470 Line";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows) { ShowCaption = false; field(Capacity; Rec.Capacity) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FillLines();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

// The load lines that the neighbor app extends twice, each extension as the measured one.
page 51093 "N10470 Two Ext Lines"
{
    DeleteAllowed = false;
    Editable = false;
    InsertAllowed = false;
    LinksAllowed = false;
    PageType = ListPart;
    SaveValues = true;
    SourceTable = "N10470 Line";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows) { ShowCaption = false; field(Capacity; Rec.Capacity) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FillLines();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

// The load lines that the neighbor app extends with an added column that has a trigger (OnDrillDown).
page 51094 "N10470 Trigger Col Lines"
{
    DeleteAllowed = false;
    Editable = false;
    InsertAllowed = false;
    LinksAllowed = false;
    PageType = ListPart;
    SaveValues = true;
    SourceTable = "N10470 Line";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows) { ShowCaption = false; field(Capacity; Rec.Capacity) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FillLines();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

// The load lines that the neighbor app extends with an added column whose Visible is a literal.
page 51095 "N10470 Literal Col Lines"
{
    DeleteAllowed = false;
    Editable = false;
    InsertAllowed = false;
    LinksAllowed = false;
    PageType = ListPart;
    SaveValues = true;
    SourceTable = "N10470 Line";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows) { ShowCaption = false; field(Capacity; Rec.Capacity) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FillLines();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

// One column property more than the load lines: Style.
page 51096 "N10470 Style Lines"
{
    DeleteAllowed = false;
    Editable = false;
    InsertAllowed = false;
    LinksAllowed = false;
    PageType = ListPart;
    SaveValues = true;
    SourceTable = "N10470 Line";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows) { ShowCaption = false; field(Capacity; Rec.Capacity) { ApplicationArea = All; Style = Strong; } }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FillLines();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

// The load lines with a repeater that does not declare ShowCaption = false.
page 51097 "N10470 Caption Lines"
{
    DeleteAllowed = false;
    Editable = false;
    InsertAllowed = false;
    LinksAllowed = false;
    PageType = ListPart;
    SaveValues = true;
    SourceTable = "N10470 Line";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Capacity; Rec.Capacity) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FillLines();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

// The load lines with an action.
page 51098 "N10470 Action Lines"
{
    DeleteAllowed = false;
    Editable = false;
    InsertAllowed = false;
    LinksAllowed = false;
    PageType = ListPart;
    SaveValues = true;
    SourceTable = "N10470 Line";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows) { ShowCaption = false; field(Capacity; Rec.Capacity) { ApplicationArea = All; } }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Refresh)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FillLines();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

page 51091 "N10470 ListPlus"
{
    PageType = ListPlus;
    SourceTable = "N10470 Row";

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('page.ViewBy(' + Format(ViewBy) + ')');
                    end;
                }
                field(ViewAs; ViewAs)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('page.ViewAs(' + Format(ViewAs) + ')');
                    end;
                }
            }
            part(Lines; "N10470 Lines") { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "N10470 Log";

    protected var
        ViewBy: Enum "N10470 Period";
        ViewAs: Enum "N10470 Period";
}

page 51092 "N10470 Other ListPlus"
{
    PageType = ListPlus;
    SourceTable = "N10470 Row";

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('page.ViewBy(' + Format(ViewBy) + ')');
                    end;
                }
            }
            part(Lines; "N10470 Bare Lines") { ApplicationArea = All; }
            part(CurrRecLines; "N10470 CurrRec Lines") { ApplicationArea = All; }
            part(EditableLines; "N10470 Editable Lines") { ApplicationArea = All; }
            part(SameAppLines; "N10470 Same App Lines") { ApplicationArea = All; }
            part(OtherExtLines; "N10470 Other Ext Lines") { ApplicationArea = All; }
            part(LinkedLines; "N10470 Bare Lines") { ApplicationArea = All; SubPageLink = "Line No." = const(1); }
            part(TwoExtLines; "N10470 Two Ext Lines") { ApplicationArea = All; }
            part(TriggerColLines; "N10470 Trigger Col Lines") { ApplicationArea = All; }
            part(LiteralColLines; "N10470 Literal Col Lines") { ApplicationArea = All; }
            part(StyleLines; "N10470 Style Lines") { ApplicationArea = All; }
            part(CaptionLines; "N10470 Caption Lines") { ApplicationArea = All; }
            part(ActionLines; "N10470 Action Lines") { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "N10470 Log";

    protected var
        ViewBy: Enum "N10470 Period";
}
