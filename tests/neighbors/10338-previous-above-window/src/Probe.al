// The objects of corpus PR 1823 (testpage/PnF06FindListMoves.al writer WD, pages/list-order/AiListOrderTests.al LT AI List), as in
// the neighbor app of al-runner issue 9957, renamed for this app: a walker over days 1 to LastDayNo with its list, part and
// ListPlus host, and a list over the rows of a table that passes OnFindRecord and OnNextRecord to Rec. Both logs go to one
// SingleInstance codeunit. Page 98044 is the day list with an OnClosePage.

table 98030 "NB10338 Day Row"
{
    TableType = Temporary;

    fields
    {
        field(1; Day; Date) { }
        field(2; "Day No."; Integer) { }
    }

    keys
    {
        key(PK; Day) { Clustered = true; }
    }
}

table 98031 "NB10338 Day Host"
{
    fields
    {
        field(1; Code; Code[10]) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

table 98037 "NB10338 Item"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Qty; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 98032 "NB10338 Log"
{
    SingleInstance = true;

    var
        Entries: List of [Text];

    procedure Add(Entry: Text)
    begin
        Entries.Add(Entry);
    end;

    // The walker's form: each entry followed by ';'.
    procedure Take(): Text
    var
        Entry: Text;
        Result: Text;
    begin
        foreach Entry in Entries do
            Result += Entry + ';';
        Clear(Entries);
        exit(Result);
    end;

    // The form of LT AI Log Mgt.Dump: the entries joined by ';'.
    procedure Dump(): Text
    var
        Entry: Text;
        Result: Text;
    begin
        foreach Entry in Entries do begin
            if Result <> '' then
                Result += ';';
            Result += Entry;
        end;
        Clear(Entries);
        exit(Result);
    end;

    procedure Seed(Count: Integer)
    var
        Item: Record "NB10338 Item";
        i: Integer;
    begin
        Item.DeleteAll();
        for i := 1 to Count do begin
            Item.Init();
            Item."No." := 'R' + Format(1000 + i);
            Item.Qty := i;
            Item.Insert();
        end;
        Clear(Entries);
    end;
}

codeunit 98033 "NB10338 Day Walker"
{
    SingleInstance = true;

    var
        Log: Codeunit "NB10338 Log";
        LastDayNo: Integer;
        StartDayNo: Integer;

    procedure SetDays(NewLastDayNo: Integer; NewStartDayNo: Integer)
    begin
        LastDayNo := NewLastDayNo;
        StartDayNo := NewStartDayNo;
    end;

    procedure DayNo(Day: Date): Integer
    begin
        if Day = 0D then
            exit(0);
        exit(Day - 20291231D);
    end;

    local procedure FirstDay(): Date
    begin
        exit(20300101D);
    end;

    local procedure LastDay(): Date
    begin
        exit(20291231D + LastDayNo);
    end;

    local procedure StartDay(): Date
    begin
        exit(20291231D + StartDayNo);
    end;

    procedure Find(var Row: Record "NB10338 Day Row" temporary; var Pos: Date; Which: Text): Boolean
    var
        i: Integer;
        Found: Boolean;
    begin
        if Pos = 0D then
            Pos := StartDay();
        for i := 1 to StrLen(Which) do
            if not Found then
                case Which[i] of
                    '=':
                        Found := (Pos >= FirstDay()) and (Pos <= LastDay());
                    '>':
                        if Pos < LastDay() then begin
                            Pos := Pos + 1;
                            Found := true;
                        end;
                    '<':
                        if Pos > FirstDay() then begin
                            Pos := Pos - 1;
                            Found := true;
                        end;
                    '-':
                        begin
                            Pos := FirstDay();
                            Found := true;
                        end;
                    '+':
                        begin
                            Pos := LastDay();
                            Found := true;
                        end;
                end;
        if Found then
            Fill(Row, Pos);
        Log.Add('F(' + Which + ')=' + YesNo(Found) + ':' + Format(DayNo(Pos)));
        exit(Found);
    end;

    procedure Next(var Row: Record "NB10338 Day Row" temporary; var Pos: Date; Steps: Integer): Integer
    var
        Target: Date;
        Result: Integer;
    begin
        if Row.Day <> Pos then
            Pos := Row.Day;
        Target := Pos + Steps;
        if Target < FirstDay() then
            Target := FirstDay();
        if Target > LastDay() then
            Target := LastDay();
        Result := Target - Pos;
        if Result <> 0 then begin
            Pos := Target;
            Fill(Row, Pos);
        end;
        Log.Add('N(' + Format(Steps) + ')=' + Format(Result) + ':' + Format(DayNo(Pos)));
        exit(Result);
    end;

    procedure Read(var Row: Record "NB10338 Day Row" temporary; var Pos: Date)
    begin
        Pos := Row.Day;
        Log.Add('R' + Format(DayNo(Row.Day)));
    end;

    procedure LogRefill(HostCode: Code[10]; Pos: Date)
    begin
        Log.Add('U(' + HostCode + '):' + Format(DayNo(Pos)));
    end;

    local procedure Fill(var Row: Record "NB10338 Day Row" temporary; Day: Date)
    begin
        if not Row.Get(Day) then begin
            Row.Init();
            Row.Day := Day;
            Row."Day No." := DayNo(Day);
            Row.Insert();
        end;
    end;

    local procedure YesNo(Value: Boolean): Text
    begin
        if Value then
            exit('Y');
        exit('N');
    end;
}

page 98034 "NB10338 Day List"
{
    PageType = List;
    SourceTable = "NB10338 Day Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Walker.Find(Rec, Pos, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    var
        Walker: Codeunit "NB10338 Day Walker";
        Pos: Date;
}

page 98035 "NB10338 Day Part"
{
    PageType = ListPart;
    SourceTable = "NB10338 Day Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Walker.Find(Rec, Pos, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    var
        Walker: Codeunit "NB10338 Day Walker";
        Pos: Date;

    procedure Refill(HostCode: Code[10])
    begin
        Walker.LogRefill(HostCode, Pos);
        Rec.DeleteAll();
        CurrPage.Update(false);
    end;
}

page 98036 "NB10338 Day Host"
{
    PageType = ListPlus;
    SourceTable = "NB10338 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "NB10338 Day Part")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Rec.Code);
    end;
}

page 98038 "NB10338 Item List"
{
    PageType = List;
    ApplicationArea = All;
    SourceTable = "NB10338 Item";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB10338 Log";
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        Log.Add('F:' + Which + '=' + Format(Found));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB10338 Log";
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N:' + Format(Steps) + '=' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB10338 Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// The same list with OnAfterGetCurrRecord: its open read takes another path (AiListOrderTests.al PageRun_RecordOnTenthOfForty_NavCurr).
page 98039 "NB10338 Item List Curr"
{
    PageType = List;
    ApplicationArea = All;
    SourceTable = "NB10338 Item";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB10338 Log";
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        Log.Add('F:' + Which + '=' + Format(Found));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB10338 Log";
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N:' + Format(Steps) + '=' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB10338 Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB10338 Log";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

// The day list with a descending view (corpus PR 1911 page 89325).
page 98043 "NB10338 Day List Desc"
{
    PageType = List;
    SourceTable = "NB10338 Day Row";
    SourceTableTemporary = true;
    SourceTableView = sorting(Day) order(descending);
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Walker.Find(Rec, Pos, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    var
        Walker: Codeunit "NB10338 Day Walker";
        Pos: Date;
}

// The day list with an OnClosePage that logs 'closed'.
page 98044 "NB10338 Day List Closing"
{
    PageType = List;
    SourceTable = "NB10338 Day Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Walker.Find(Rec, Pos, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    trigger OnClosePage()
    begin
        Log.Add('closed');
    end;

    var
        Walker: Codeunit "NB10338 Day Walker";
        Log: Codeunit "NB10338 Log";
        Pos: Date;
}
