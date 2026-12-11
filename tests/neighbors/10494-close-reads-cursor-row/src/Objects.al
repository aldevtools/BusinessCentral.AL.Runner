// The objects of the neighbors of al-runner issue 10494: the day list of corpus PR 2046 (tests/al-language/testpage/
// CrCloseReadAfterOpen.al, page 89353) and its variants, each changing one fact the new Close read reads. The walker serves rows
// on every day 1 to LastDayNo (60), the first read on StartDayNo; it logs F (OnFindRecord), N (OnNextRecord) and R<day>
// (OnAfterGetRecord). The variants log their own code too: Q (OnQueryClosePage), C (OnClosePage), X (an extension's
// OnAfterGetRecord), S (a subscriber of OnAfterGetRecordEvent), A (an action).

table 98100 "NB10494 Day Row"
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

table 98101 "NB10494 Real Day Row"
{
    DataClassification = SystemMetadata;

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

table 98102 "NB10494 Host Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

// The day row with a FlowField over the host rows.
table 98127 "NB10494 Flow Day Row"
{
    TableType = Temporary;

    fields
    {
        field(1; Day; Date) { }
        field(2; "Day No."; Integer) { }
        field(3; Hosts; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB10494 Host Row");
        }
    }

    keys
    {
        key(PK; Day) { Clustered = true; }
    }
}

codeunit 98103 "NB10494 Log"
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
}

codeunit 98104 "NB10494 Day Walker"
{
    SingleInstance = true;

    var
        Log: Codeunit "NB10494 Log";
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

    local procedure FindPos(var Pos: Date; Which: Text): Boolean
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
        Log.Add('F(' + Which + ')=' + Format(Found) + ':' + Format(DayNo(Pos)));
        exit(Found);
    end;

    local procedure NextPos(var Pos: Date; Steps: Integer): Integer
    var
        Target: Date;
        Result: Integer;
    begin
        Target := Pos + Steps;
        if Target < FirstDay() then
            Target := FirstDay();
        if Target > LastDay() then
            Target := LastDay();
        Result := Target - Pos;
        Pos := Target;
        Log.Add('N(' + Format(Steps) + ')=' + Format(Result) + ':' + Format(DayNo(Pos)));
        exit(Result);
    end;

    procedure Find(var Row: Record "NB10494 Day Row" temporary; var Pos: Date; Which: Text): Boolean
    begin
        if not FindPos(Pos, Which) then
            exit(false);
        Fill(Row, Pos);
        exit(true);
    end;

    procedure Next(var Row: Record "NB10494 Day Row" temporary; var Pos: Date; Steps: Integer): Integer
    var
        Result: Integer;
    begin
        Pos := Row.Day;
        Result := NextPos(Pos, Steps);
        if Result <> 0 then
            Fill(Row, Pos);
        exit(Result);
    end;

    procedure Read(var Row: Record "NB10494 Day Row" temporary; var Pos: Date)
    begin
        Pos := Row.Day;
        Log.Add('R' + Format(DayNo(Row.Day)));
    end;

    procedure Find(var Row: Record "NB10494 Real Day Row"; var Pos: Date; Which: Text): Boolean
    begin
        if not FindPos(Pos, Which) then
            exit(false);
        FillReal(Row, Pos);
        exit(true);
    end;

    procedure Next(var Row: Record "NB10494 Real Day Row"; var Pos: Date; Steps: Integer): Integer
    var
        Result: Integer;
    begin
        Pos := Row.Day;
        Result := NextPos(Pos, Steps);
        if Result <> 0 then
            FillReal(Row, Pos);
        exit(Result);
    end;

    procedure Read(var Row: Record "NB10494 Real Day Row"; var Pos: Date)
    begin
        Pos := Row.Day;
        Log.Add('R' + Format(DayNo(Row.Day)));
    end;

    procedure Find(var Row: Record "NB10494 Flow Day Row" temporary; var Pos: Date; Which: Text): Boolean
    begin
        if not FindPos(Pos, Which) then
            exit(false);
        FillFlow(Row, Pos);
        exit(true);
    end;

    procedure Next(var Row: Record "NB10494 Flow Day Row" temporary; var Pos: Date; Steps: Integer): Integer
    var
        Result: Integer;
    begin
        Pos := Row.Day;
        Result := NextPos(Pos, Steps);
        if Result <> 0 then
            FillFlow(Row, Pos);
        exit(Result);
    end;

    procedure Read(var Row: Record "NB10494 Flow Day Row" temporary; var Pos: Date)
    begin
        Pos := Row.Day;
        Log.Add('R' + Format(DayNo(Row.Day)));
    end;

    local procedure FillFlow(var Row: Record "NB10494 Flow Day Row" temporary; Day: Date)
    begin
        if not Row.Get(Day) then begin
            Row.Init();
            Row.Day := Day;
            Row."Day No." := DayNo(Day);
            Row.Insert();
        end;
    end;

    local procedure Fill(var Row: Record "NB10494 Day Row" temporary; Day: Date)
    begin
        if not Row.Get(Day) then begin
            Row.Init();
            Row.Day := Day;
            Row."Day No." := DayNo(Day);
            Row.Insert();
        end;
    end;

    local procedure FillReal(var Row: Record "NB10494 Real Day Row"; Day: Date)
    begin
        if not Row.Get(Day) then begin
            Row.Init();
            Row.Day := Day;
            Row."Day No." := DayNo(Day);
            Row.Insert();
        end;
    end;
}

// The probe's day list (corpus PR 2046 page 89353).
page 98110 "NB10494 Day List"
{
    PageType = List;
    SourceTable = "NB10494 Day Row";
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
        Walker: Codeunit "NB10494 Day Walker";
        Pos: Date;
}

// Editable: opened by OpenEdit.
page 98111 "NB10494 Day List Edit"
{
    PageType = List;
    SourceTable = "NB10494 Day Row";
    SourceTableTemporary = true;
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
        Walker: Codeunit "NB10494 Day Walker";
        Pos: Date;
}

// With OnClosePage.
page 98112 "NB10494 Day List OnClose"
{
    PageType = List;
    SourceTable = "NB10494 Day Row";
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
        Log.Add('C');
    end;

    var
        Walker: Codeunit "NB10494 Day Walker";
        Log: Codeunit "NB10494 Log";
        Pos: Date;
}

// With OnQueryClosePage that lets the page close.
page 98113 "NB10494 Day List Query"
{
    PageType = List;
    SourceTable = "NB10494 Day Row";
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

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q');
        exit(true);
    end;

    var
        Walker: Codeunit "NB10494 Day Walker";
        Log: Codeunit "NB10494 Log";
        Pos: Date;
}

// Extended by page extension 98115 (OnAfterGetRecord).
page 98114 "NB10494 Day List Ext"
{
    PageType = List;
    SourceTable = "NB10494 Day Row";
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
        Walker: Codeunit "NB10494 Day Walker";
        Pos: Date;
}

pageextension 98115 "NB10494 Day List Ext" extends "NB10494 Day List Ext"
{
    trigger OnAfterGetRecord()
    begin
        Log.Add('X');
    end;

    var
        Log: Codeunit "NB10494 Log";
}

// Heard by subscriber codeunit 98117 (OnAfterGetRecordEvent).
page 98116 "NB10494 Day List Heard"
{
    PageType = List;
    SourceTable = "NB10494 Day Row";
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
        Walker: Codeunit "NB10494 Day Walker";
        Pos: Date;
}

codeunit 98117 "NB10494 Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NB10494 Day List Heard", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure HearAfterGetRecord(var Rec: Record "NB10494 Day Row")
    var
        Log: Codeunit "NB10494 Log";
    begin
        Log.Add('S');
    end;
}

// Over a table that is not temporary.
page 98118 "NB10494 Real Day List"
{
    PageType = List;
    SourceTable = "NB10494 Real Day Row";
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
        Walker: Codeunit "NB10494 Day Walker";
        Pos: Date;
}

// With an action whose code logs A, and a RunObject action that opens page 98128.
page 98119 "NB10494 Day List Action"
{
    PageType = List;
    SourceTable = "NB10494 Day Row";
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

    actions
    {
        area(Processing)
        {
            action(Mark)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A');
                end;
            }
            action(OpenTarget)
            {
                ApplicationArea = All;
                RunObject = page "NB10494 Target";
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
        Walker: Codeunit "NB10494 Day Walker";
        Log: Codeunit "NB10494 Log";
        Pos: Date;
}

// A ListPart, opened by OpenView on its own and as the part of host 98121.
page 98120 "NB10494 Day Part"
{
    PageType = ListPart;
    SourceTable = "NB10494 Day Row";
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
        Walker: Codeunit "NB10494 Day Walker";
        Pos: Date;
}

page 98121 "NB10494 Day Host"
{
    PageType = ListPlus;
    SourceTable = "NB10494 Host Row";
    Editable = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10494 Day Part") { ApplicationArea = All; }
        }
    }
}

// A Worksheet.
page 98122 "NB10494 Day Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB10494 Day Row";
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
        Walker: Codeunit "NB10494 Day Walker";
        Pos: Date;
}

// A list with a part of its own.
page 98123 "NB10494 Day List With Part"
{
    PageType = List;
    SourceTable = "NB10494 Day Row";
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
        area(FactBoxes)
        {
            part(Info; "NB10494 Host Info") { ApplicationArea = All; }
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
        Walker: Codeunit "NB10494 Day Walker";
        Pos: Date;
}

page 98124 "NB10494 Host Info"
{
    PageType = CardPart;
    SourceTable = "NB10494 Host Row";
    Editable = false;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
        }
    }
}

// The probe's day list in a descending view.
page 98125 "NB10494 Day List Desc"
{
    PageType = List;
    SourceTable = "NB10494 Day Row";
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
        Walker: Codeunit "NB10494 Day Walker";
        Pos: Date;
}

// Positioned by its OnOpenPage on day 30, which logs O (corpus PR 2070 page 89356; the test sets the walker's start day to 1).
page 98126 "NB10494 Day List Open"
{
    PageType = List;
    SourceTable = "NB10494 Day Row";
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

    trigger OnOpenPage()
    begin
        Pos := 20300130D;
        Log.Add('O');
    end;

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
        Walker: Codeunit "NB10494 Day Walker";
        Log: Codeunit "NB10494 Log";
        Pos: Date;
}

// The target of the RunObject action of page 98119: it logs T when it opens.
page 98128 "NB10494 Target"
{
    PageType = Card;
    UsageCategory = None;

    trigger OnOpenPage()
    begin
        Log.Add('T');
    end;

    var
        Log: Codeunit "NB10494 Log";
}

// With its own OnQueryClosePage and OnClosePage (corpus PR 2038 page 89326 "TP FL Wide Day Close List").
page 98129 "NB10494 Day List Both Close"
{
    PageType = List;
    SourceTable = "NB10494 Day Row";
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

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('C');
    end;

    var
        Walker: Codeunit "NB10494 Day Walker";
        Log: Codeunit "NB10494 Log";
        Pos: Date;
}

// Its OnAfterGetRecord also logs xRec's day.
page 98135 "NB10494 Day List XRec"
{
    PageType = List;
    SourceTable = "NB10494 Day Row";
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
        Log.Add('x' + Format(xRec."Day No."));
    end;

    var
        Walker: Codeunit "NB10494 Day Walker";
        Log: Codeunit "NB10494 Log";
        Pos: Date;
}

// Over the day row with a FlowField, which it shows.
page 98136 "NB10494 Flow Day List"
{
    PageType = List;
    SourceTable = "NB10494 Flow Day Row";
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
                field(Hosts; Rec.Hosts) { ApplicationArea = All; }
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
        Walker: Codeunit "NB10494 Day Walker";
        Pos: Date;
}

// With a control bound to an expression that logs X.
page 98137 "NB10494 Day List Expr"
{
    PageType = List;
    SourceTable = "NB10494 Day Row";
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
                field(Marker; Marker()) { ApplicationArea = All; }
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

    local procedure Marker(): Text
    begin
        Log.Add('X');
        exit('x');
    end;

    var
        Walker: Codeunit "NB10494 Day Walker";
        Log: Codeunit "NB10494 Log";
        Pos: Date;
}

// The probe's log with its entries in a Text[1024] (review of runner PR 10507, round 3).
codeunit 98138 "NB10494 Short Log"
{
    SingleInstance = true;

    var
        Entries: Text[1024];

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
}

// The probe's walker over the log above.
codeunit 98139 "NB10494 Short Walker"
{
    SingleInstance = true;

    var
        Log: Codeunit "NB10494 Short Log";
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

    local procedure FindPos(var Pos: Date; Which: Text): Boolean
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
        Log.Add('F(' + Which + ')=' + Format(Found) + ':' + Format(DayNo(Pos)));
        exit(Found);
    end;

    local procedure NextPos(var Pos: Date; Steps: Integer): Integer
    var
        Target: Date;
        Result: Integer;
    begin
        Target := Pos + Steps;
        if Target < FirstDay() then
            Target := FirstDay();
        if Target > LastDay() then
            Target := LastDay();
        Result := Target - Pos;
        Pos := Target;
        Log.Add('N(' + Format(Steps) + ')=' + Format(Result) + ':' + Format(DayNo(Pos)));
        exit(Result);
    end;

    procedure Find(var Row: Record "NB10494 Day Row" temporary; var Pos: Date; Which: Text): Boolean
    begin
        if not FindPos(Pos, Which) then
            exit(false);
        Fill(Row, Pos);
        exit(true);
    end;

    procedure Next(var Row: Record "NB10494 Day Row" temporary; var Pos: Date; Steps: Integer): Integer
    var
        Result: Integer;
    begin
        Pos := Row.Day;
        Result := NextPos(Pos, Steps);
        if Result <> 0 then
            Fill(Row, Pos);
        exit(Result);
    end;

    procedure Read(var Row: Record "NB10494 Day Row" temporary; var Pos: Date)
    begin
        Pos := Row.Day;
        Log.Add('R' + Format(DayNo(Row.Day)));
    end;

    local procedure Fill(var Row: Record "NB10494 Day Row" temporary; Day: Date)
    begin
        if not Row.Get(Day) then begin
            Row.Init();
            Row.Day := Day;
            Row."Day No." := DayNo(Day);
            Row.Insert();
        end;
    end;
}

// The probe's day list over the walker above.
page 98140 "NB10494 Short Day List"
{
    PageType = List;
    SourceTable = "NB10494 Day Row";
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
        Walker: Codeunit "NB10494 Short Walker";
        Pos: Date;
}

// The list with both close triggers whose own log is the dependency's log of the same name in namespace NB10494.Split
// (review of runner PR 10507, round 4): the walker logs to the main app's log, the page to that one.
page 98141 "NB10494 Split Close List"
{
    PageType = List;
    SourceTable = "NB10494 Day Row";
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

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('C');
    end;

    var
        Walker: Codeunit "NB10494 Day Walker";
        Log: Codeunit NB10494.Split."NB10494 Log";
        Pos: Date;
}
