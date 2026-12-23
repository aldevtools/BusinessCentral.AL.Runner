// Round 7 neighbors of OnFindRecord under RunModal on a page without a repeater (al-runner issue 6924,
// pages/blank_record.rs `blank_row_measured`): BC reads it twice there and the runner once, on every page type.
table 79700 "R7 Row"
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

codeunit 79701 "R7 Log"
{
    SingleInstance = true;

    var
        Mode: Text;

    procedure Start(NewMode: Text)
    var
        Row: Record "R7 Row";
    begin
        Row.DeleteAll();
        Mode := NewMode;
    end;

    procedure NewRecordRan()
    var
        Row: Record "R7 Row";
    begin
        if Mode = 'error' then
            Error('r7 raised');
        if Mode = 'testfield' then
            Row.TestField(Name);
    end;
}

page 79702 "R7 CardFind"
{
    PageType = Card;
    SourceTable = "R7 Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { field(Id; Rec.Id) { ApplicationArea = All; } } }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnOpenPage()
    begin
        Rec.SetRange(Id, 100, 200);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "R7 Log";
    begin
        Log.NewRecordRan();
    end;
}

page 79703 "R7 PlusFind"
{
    PageType = ListPlus;
    SourceTable = "R7 Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { field(Id; Rec.Id) { ApplicationArea = All; } } }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnOpenPage()
    begin
        Rec.SetRange(Id, 100, 200);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "R7 Log";
    begin
        Log.NewRecordRan();
    end;
}

