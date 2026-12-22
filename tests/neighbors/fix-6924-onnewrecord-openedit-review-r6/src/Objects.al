// Round 6 neighbors of the one gate of `blank-record-landing` (pages/blank_record.rs `blank_row_measured`): the shapes the
// review of round 6 named, each next to the shape its cells measure (al-runner issue 6924).
table 79600 "R6 Row"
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

codeunit 79601 "R6 Log"
{
    SingleInstance = true;

    var
        Mode: Text;
        Runs: Integer;

    procedure Start(NewMode: Text)
    var
        Row: Record "R6 Row";
    begin
        Row.DeleteAll();
        Mode := NewMode;
        Runs := 0;
    end;

    procedure NewRecordRan()
    begin
        Runs += 1;
        if Mode = 'error' then
            Error('r6 raised');
    end;

    procedure NewRecords(): Integer
    begin
        exit(Runs);
    end;
}

page 79602 "R6 PartList"
{
    PageType = ListPart;
    SourceTable = "R6 Row";
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } } } }
}

page 79603 "R6 CardPart"
{
    PageType = Card;
    SourceTable = "R6 Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            part(Sub; "R6 PartList") { ApplicationArea = All; }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "R6 Log";
    begin
        Log.NewRecordRan();
    end;
}

page 79604 "R6 CardNotEd"
{
    PageType = Card;
    SourceTable = "R6 Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout { area(Content) { field(Id; Rec.Id) { ApplicationArea = All; } } }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "R6 Log";
    begin
        Log.NewRecordRan();
    end;
}

page 79605 "R6 ListNoInsFind"
{
    PageType = List;
    SourceTable = "R6 Row";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "R6 Log";
    begin
        Log.NewRecordRan();
    end;
}

page 79606 "R6 ListFind"
{
    PageType = List;
    SourceTable = "R6 Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "R6 Log";
    begin
        Log.NewRecordRan();
    end;
}
