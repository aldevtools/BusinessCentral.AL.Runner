// Round 5 neighbors of the blank row a page lands on over an empty view (al-runner issue 6924): the shapes the fact table of
// pages/blank_record.rs does not read, each next to the shape its cells measure.
table 79500 "R5 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 79501 "R5 Log"
{
    SingleInstance = true;

    var
        Mode: Text;
        Runs: Integer;
        Finds: Integer;

    procedure Start(NewMode: Text)
    var
        Row: Record "R5 Row";
    begin
        Row.DeleteAll();
        Mode := NewMode;
        Runs := 0;
        Finds := 0;
    end;

    procedure NewRecordRan(var Rec: Record "R5 Row")
    begin
        Runs += 1;
        if Mode = 'error' then
            Error('r5 raised');
        if Mode = 'testfield' then
            Rec.TestField(Name);
    end;

    procedure Found()
    begin
        Finds += 1;
    end;

    procedure NewRecords(): Integer
    begin
        exit(Runs);
    end;

    procedure FindReads(): Integer
    begin
        exit(Finds);
    end;
}

page 79502 "R5 CardQuiet"
{
    PageType = Card;
    SourceTable = "R5 Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { field(Id; Rec.Id) { ApplicationArea = All; } } }
}

page 79503 "R5 Card"
{
    PageType = Card;
    SourceTable = "R5 Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
            field(Pv; Pv) { ApplicationArea = All; }
        }
    }
    var
        Pv: Text[20];

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "R5 Log";
    begin
        Log.NewRecordRan(Rec);
    end;
}

page 79504 "R5 CardNotEd"
{
    PageType = Card;
    SourceTable = "R5 Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout { area(Content) { field(Id; Rec.Id) { ApplicationArea = All; } } }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "R5 Log";
    begin
        Log.NewRecordRan(Rec);
    end;
}

page 79505 "R5 List"
{
    PageType = List;
    SourceTable = "R5 Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "R5 Log";
    begin
        Log.NewRecordRan(Rec);
    end;
}

page 79506 "R5 ListNoIns"
{
    PageType = List;
    SourceTable = "R5 Row";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "R5 Log";
    begin
        Log.NewRecordRan(Rec);
    end;
}

page 79507 "R5 WsNoInsDenied"
{
    PageType = Worksheet;
    SourceTable = "R5 Row";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    layout { area(Content) { repeater(Rows) { Editable = false; field(Id; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "R5 Log";
    begin
        Log.NewRecordRan(Rec);
    end;
}

page 79508 "R5 PartList"
{
    PageType = ListPart;
    SourceTable = "R5 Row";
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } } } }
}

page 79509 "R5 WsPart"
{
    PageType = Worksheet;
    SourceTable = "R5 Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows) { Editable = false; field(Id; Rec.Id) { ApplicationArea = All; } }
            part(Sub; "R5 PartList") { ApplicationArea = All; }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "R5 Log";
    begin
        Log.NewRecordRan(Rec);
    end;
}

page 79510 "R5 ListFind"
{
    PageType = List;
    SourceTable = "R5 Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "R5 Log";
    begin
        Log.Found();
        exit(Rec.Find(Which));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "R5 Log";
    begin
        Log.NewRecordRan(Rec);
    end;
}

page 79511 "R5 WsDelayedNoIns"
{
    PageType = Worksheet;
    SourceTable = "R5 Row";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;
    InsertAllowed = false;
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "R5 Log";
    begin
        Log.NewRecordRan(Rec);
    end;
}
