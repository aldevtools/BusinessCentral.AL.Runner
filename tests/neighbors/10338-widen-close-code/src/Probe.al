// The writer WD objects and the al-runner issue 10469 tests of the corpus probe, renamed for this app.

codeunit 98050 "NB10469 Log"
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

table 98051 "NB10469 Day Row"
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

table 98052 "NB10469 Day Host Row"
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

codeunit 98053 "NB10469 Day Walker"
{
    // SingleInstance: the list, the part and the test share the range a test sets with SetDays (rows on every day 1 to LastDayNo,
    // the first read on StartDayNo); 60 and 30 until a test sets it. The position stays in each page's own Pos.
    SingleInstance = true;

    var
        Log: Codeunit "NB10469 Log";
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
        if LastDayNo = 0 then
            exit(20300301D);
        exit(20291231D + LastDayNo);
    end;

    local procedure StartDay(): Date
    begin
        if StartDayNo = 0 then
            exit(20300130D);
        exit(20291231D + StartDayNo);
    end;

    procedure Find(var Row: Record "NB10469 Day Row" temporary; var Pos: Date; Which: Text): Boolean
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

    procedure Next(var Row: Record "NB10469 Day Row" temporary; var Pos: Date; Steps: Integer): Integer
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

    procedure Read(var Row: Record "NB10469 Day Row" temporary; var Pos: Date)
    begin
        Pos := Row.Day;
        Log.Add('R' + Format(DayNo(Row.Day)));
    end;

    procedure LogRefill(HostCode: Code[10]; Pos: Date)
    begin
        Log.Add('U(' + HostCode + '):' + Format(DayNo(Pos)));
    end;

    local procedure Fill(var Row: Record "NB10469 Day Row" temporary; Day: Date)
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

page 98054 "NB10469 Day Part"
{
    PageType = ListPart;
    SourceTable = "NB10469 Day Row";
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
        Walker: Codeunit "NB10469 Day Walker";
        Pos: Date;

    procedure Refill(HostCode: Code[10])
    begin
        Walker.LogRefill(HostCode, Pos);
        Rec.DeleteAll();
        CurrPage.Update(false);
    end;
}

page 98055 "NB10469 Close List"
{
    PageType = List;
    SourceTable = "NB10469 Day Row";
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
        Walker: Codeunit "NB10469 Day Walker";
        Log: Codeunit "NB10469 Log";
        Pos: Date;
}

page 98056 "NB10469 Close Host"
{
    PageType = ListPlus;
    SourceTable = "NB10469 Day Host Row";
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
                field(RefillCode; RefillCode)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(Format(RefillCode));
                    end;
                }
            }
            part(Lines; "NB10469 Day Part")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Rec.Code);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('HQ');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('HC');
    end;

    var
        Log: Codeunit "NB10469 Log";
        RefillCode: Enum "NB10469 Refill Code";
}

page 98057 "NB10469 Ext Host"
{
    PageType = ListPlus;
    SourceTable = "NB10469 Day Host Row";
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
                field(RefillCode; RefillCode)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(Format(RefillCode));
                    end;
                }
            }
            part(Lines; "NB10469 Day Part")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Rec.Code);
    end;

    protected var
        RefillCode: Enum "NB10469 Refill Code";
}

pageextension 98058 "NB10469 Ext Host Close" extends "NB10469 Ext Host"
{
    layout
    {
        modify(RefillCode)
        {
            trigger OnAfterValidate()
            begin
                Log.Add('XV');
            end;
        }
    }

    trigger OnClosePage()
    begin
        Log.Add('XC');
    end;

    var
        Log: Codeunit "NB10469 Log";
}

page 98059 "NB10469 Close Part"
{
    PageType = ListPart;
    SourceTable = "NB10469 Day Row";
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

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('PQ');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('PC');
    end;

    var
        Walker: Codeunit "NB10469 Day Walker";
        Log: Codeunit "NB10469 Log";
        Pos: Date;

    procedure Refill(HostCode: Code[10])
    begin
        Walker.LogRefill(HostCode, Pos);
        Rec.DeleteAll();
        CurrPage.Update(false);
    end;
}

page 98060 "NB10469 Close Part Host"
{
    PageType = ListPlus;
    SourceTable = "NB10469 Day Host Row";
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
            part(Lines; "NB10469 Close Part")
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

enum 98063 "NB10469 Refill Code"
{
    Extensible = false;

    value(0; " ") { }
    value(1; R) { }
}

page 98064 "NB10469 Read Part"
{
    PageType = ListPart;
    SourceTable = "NB10469 Day Row";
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
        Walker: Codeunit "NB10469 Day Walker";
        Pos: Date;

    procedure Refill(HostCode: Code[10])
    begin
        Walker.LogRefill(HostCode, Pos);
        Rec.DeleteAll();
        CurrPage.Update(false);
    end;
}

pageextension 98065 "NB10469 Read Part Ext" extends "NB10469 Read Part"
{
    trigger OnAfterGetRecord()
    begin
        Log.Add('XR');
    end;

    var
        Log: Codeunit "NB10469 Log";
}

page 98066 "NB10469 Read Host"
{
    PageType = ListPlus;
    SourceTable = "NB10469 Day Host Row";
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
                field(RefillCode; RefillCode)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(Format(RefillCode));
                    end;
                }
            }
            part(Lines; "NB10469 Read Part")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Rec.Code);
    end;

    var
        RefillCode: Enum "NB10469 Refill Code";
}

pageextension 98067 "NB10469 Read Host Ext" extends "NB10469 Read Host"
{
    layout
    {
        modify(RefillCode)
        {
            trigger OnAfterValidate()
            begin
                Log.Add('XV');
            end;
        }
    }

    trigger OnClosePage()
    begin
        Log.Add('XC');
    end;

    var
        Log: Codeunit "NB10469 Log";
}

page 98080 "NB10469 Query List"
{
    PageType = List;
    SourceTable = "NB10469 Day Row";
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
        Walker: Codeunit "NB10469 Day Walker";
        Log: Codeunit "NB10469 Log";
        Pos: Date;
}

page 98081 "NB10469 OnClose List"
{
    PageType = List;
    SourceTable = "NB10469 Day Row";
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
        Walker: Codeunit "NB10469 Day Walker";
        Log: Codeunit "NB10469 Log";
        Pos: Date;
}

page 98082 "NB10469 Query Host"
{
    PageType = ListPlus;
    SourceTable = "NB10469 Day Host Row";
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
            part(Lines; "NB10469 Day Part")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Rec.Code);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('HQ');
        exit(true);
    end;

    var
        Log: Codeunit "NB10469 Log";
}

page 98083 "NB10469 OnClose Host"
{
    PageType = ListPlus;
    SourceTable = "NB10469 Day Host Row";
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
            part(Lines; "NB10469 Day Part")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Rec.Code);
    end;

    trigger OnClosePage()
    begin
        Log.Add('HC');
    end;

    var
        Log: Codeunit "NB10469 Log";
}

page 98084 "NB10469 Query Part"
{
    PageType = ListPart;
    SourceTable = "NB10469 Day Row";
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

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('PQ');
        exit(true);
    end;

    var
        Walker: Codeunit "NB10469 Day Walker";
        Log: Codeunit "NB10469 Log";
        Pos: Date;

    procedure Refill(HostCode: Code[10])
    begin
        Walker.LogRefill(HostCode, Pos);
        Rec.DeleteAll();
        CurrPage.Update(false);
    end;
}

page 98085 "NB10469 Query Part Host"
{
    PageType = ListPlus;
    SourceTable = "NB10469 Day Host Row";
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
            part(Lines; "NB10469 Query Part")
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

page 98086 "NB10469 OnClose Part"
{
    PageType = ListPart;
    SourceTable = "NB10469 Day Row";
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

    trigger OnClosePage()
    begin
        Log.Add('PC');
    end;

    var
        Walker: Codeunit "NB10469 Day Walker";
        Log: Codeunit "NB10469 Log";
        Pos: Date;

    procedure Refill(HostCode: Code[10])
    begin
        Walker.LogRefill(HostCode, Pos);
        Rec.DeleteAll();
        CurrPage.Update(false);
    end;
}

page 98087 "NB10469 OnClose Part Host"
{
    PageType = ListPlus;
    SourceTable = "NB10469 Day Host Row";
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
            part(Lines; "NB10469 OnClose Part")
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

page 98088 "NB10469 Both Close Host"
{
    PageType = ListPlus;
    SourceTable = "NB10469 Day Host Row";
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
            part(Lines; "NB10469 Close Part")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Rec.Code);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('HQ');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('HC');
    end;

    var
        Log: Codeunit "NB10469 Log";
}

// A stand-in for the corpus Probe Observer: Verify fails with every observed value that differs from its expected one.
codeunit 98061 "NB10469 Observer"
{
    SingleInstance = true;

    var
        Observed: Dictionary of [Text, Text];
        Expected: Dictionary of [Text, Text];

    procedure Observe(ObservedName: Text; ObservedValue: Text)
    begin
        Observed.Set(ObservedName, ObservedValue);
    end;

    procedure Expect(ExpectedName: Text; ExpectedValue: Text)
    begin
        Expected.Set(ExpectedName, ExpectedValue);
    end;

    procedure Verify()
    var
        Name: Text;
        Value: Text;
        Diffs: Text;
    begin
        foreach Name in Expected.Keys() do begin
            if not Observed.Get(Name, Value) then
                Value := '<not observed>';
            if Value <> Expected.Get(Name) then
                Diffs += Name + ' = ' + Value + ' | ';
        end;
        Clear(Observed);
        Clear(Expected);
        if Diffs <> '' then
            Error(Diffs);
    end;
}

codeunit 98099 "NB10469 Tests"
{
    Subtype = Test;

    local procedure Initialize()
    var
        HostRow: Record "NB10469 Day Host Row";
        Log: Codeunit "NB10469 Log";
        Walker: Codeunit "NB10469 Day Walker";
    begin
        HostRow.DeleteAll();
        Log.Take();
        Walker.SetDays(60, 30);
    end;

    local procedure WD_StepUpFromTopLog(TopHeld: Integer): Text
    var
        Day: Integer;
        Result: Text;
    begin
        for Day := TopHeld - 1 downto 1 do
            Result += 'N(-1)=-1:' + Format(Day) + ';R' + Format(Day) + ';';
        exit(Result + 'N(-1)=0:1;');
    end;
    local procedure WD_Steps(Move: Text; FromDay: Integer; ToDay: Integer): Text
    var
        Day: Integer;
        Result: Text;
    begin
        if FromDay <= ToDay then begin
            for Day := FromDay to ToDay do
                Result += Move + ':' + Format(Day) + '[],';
        end else
            for Day := FromDay downto ToDay do
                Result += Move + ':' + Format(Day) + '[],';
        exit(Result);
    end;
    local procedure WD_Repeat(Move: Text; Count: Integer): Text
    var
        I: Integer;
        Result: Text;
    begin
        for I := 1 to Count do
            Result += Move;
        exit(Result);
    end;
    local procedure WD_Answers(Count: Integer): Text
    var
        I: Integer;
        Result: Text;
    begin
        for I := 1 to Count do
            Result += 'Yes,';
        exit(Result);
    end;
    local procedure WD_ReadOnLog(LastHeld: Integer; LastDayNo: Integer): Text
    var
        Day: Integer;
        LastRead: Integer;
        Result: Text;
    begin
        Result := 'R' + Format(LastHeld - 1) + ';R' + Format(LastHeld) + ';';
        LastRead := LastHeld + 20;
        if LastDayNo < LastRead then
            LastRead := LastDayNo;
        for Day := LastHeld + 1 to LastRead do
            Result += 'N(1)=1:' + Format(Day) + ';R' + Format(Day) + ';';
        if LastDayNo < LastHeld + 20 then
            Result += 'N(1)=0:' + Format(LastDayNo) + ';';
        exit(Result);
    end;
    // Writer WD, al-runner issue 10469: the pages of the tests above with code that runs when they close. Each close trigger
    // adds a mark to the log: the list Q (OnQueryClosePage) and C (OnClosePage); the host HQ and HC; a page extension of a host
    // XC; the part PQ and PC. The close log shows where the read of
    // the cursor row falls among them, after 20 Previous and Previous on the top row held (day 10), also after Previous, Next and
    // Previous over the rows then held (day 9), and with no move. The Refill cells first set a host control bound to an enum
    // variable whose OnValidate refills the part (U(<code>), then DeleteAll and CurrPage.Update(false)), as a period type control
    // refills a period part. The ReadHost cells add a page extension's OnAfterGetRecord to the part (XR after each read of a
    // row) and a page extension's OnAfterValidate of the refill control and OnClosePage to the host. The Query and OnClose pages
    // declare one close trigger only. The close list cells after them close from each state Previous on the top row held leaves,
    // and close by OK on the list and by the end of a procedure that leaves the list open. Cancel in the modal handler of the
    // host raises an error: the host run by Page.RunModal has no Cancel. The BothCloseHost cells close a host with its own
    // OnQueryClosePage and OnClosePage over the part with its own: the part's triggers run first (`R10;PQ;HQ;PC;HC;`).
    // Not measured: an OnQueryClosePage that answers false, a page extension's OnQueryClosePage, a subscriber of the close
    // events, the list page 89326 run by Page.RunModal, and the close of a page left open at the end of a test method.

    [Test]
    procedure WD_DayCloseList_NoMove_Close()
    var
        List: TestPage "NB10469 Close List";
    begin
        Initialize();
        List.OpenView();
        WD_CloseListWalk(List, '', '', 'R30;Q;C;');
    end;

    [Test]
    [HandlerFunctions('WD_DayCloseHostHandler')]
    procedure WD_DayCloseHost_RunModal_PartNoMove_Ok()
    begin
        WD_SeedHostRows('', '');
        Page.RunModal(Page::"NB10469 Close Host", WD_HostRowA());
        WD_VerifyClose('', '', 'R30;HQ;HC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayExtHostHandler')]
    procedure WD_DayExtHost_RunModal_PartNoMove_Ok()
    begin
        WD_SeedHostRows('', '');
        Page.RunModal(Page::"NB10469 Ext Host", WD_HostRowA());
        WD_VerifyClose('', '', 'R30;XC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayExtHostHandler')]
    procedure WD_DayExtHost_RunModal_Refill_NoMove_Ok()
    begin
        WD_SeedHostRows('', 'R');
        Page.RunModal(Page::"NB10469 Ext Host", WD_HostRowA());
        WD_VerifyClose(WD_RefillLog('R', 'XV;'), '', 'R30;XC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayClosePartHostHandler')]
    procedure WD_DayClosePartHost_RunModal_PartNoMove_Ok()
    begin
        WD_SeedHostRows('', '');
        Page.RunModal(Page::"NB10469 Close Part Host", WD_HostRowA());
        WD_VerifyClose('', '', 'R30;PQ;PC;');
    end;

    [Test]
    procedure WD_DayCloseList_TwentyPrevious_ThenPreviousFromTheTopRowHeld_Close()
    var
        List: TestPage "NB10469 Close List";
    begin
        Initialize();
        List.OpenView();
        WD_CloseListWalk(List, WD_Repeat('P', 21), WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],', 'R10;Q;C;');
    end;

    [Test]
    procedure WD_DayCloseList_TwentyPrevious_ThenPreviousNextPrevious_Close()
    var
        List: TestPage "NB10469 Close List";
    begin
        Initialize();
        List.OpenView();
        WD_CloseListWalk(List, WD_Repeat('P', 20) + 'PPNP',
            WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],PYes:9[],NYes:10[],PYes:9[],', 'R9;Q;C;');
    end;

    [Test]
    procedure WD_DayCloseHost_Trap_PartTwentyPrevious_ThenPreviousFromTheTopRowHeld_Close()
    var
        Host: TestPage "NB10469 Close Host";
    begin
        WD_SeedHostRows(WD_Repeat('P', 21), '');
        Host.Trap();
        Page.Run(Page::"NB10469 Close Host", WD_HostRowA());
        WD_CloseHostWalk(Host);
        Host.Close();
        WD_VerifyClose('', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],', 'R10;HQ;HC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayCloseHostHandler')]
    procedure WD_DayCloseHost_RunModal_PartTwentyPrevious_ThenPreviousFromTheTopRowHeld_Ok()
    begin
        WD_SeedHostRows(WD_Repeat('P', 21), '');
        Page.RunModal(Page::"NB10469 Close Host", WD_HostRowA());
        WD_VerifyClose('', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],', 'R10;HQ;HC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayCloseHostHandler')]
    procedure WD_DayCloseHost_RunModal_PartTwentyPrevious_ThenPreviousNextPrevious_Ok()
    begin
        WD_SeedHostRows(WD_Repeat('P', 20) + 'PPNP', '');
        Page.RunModal(Page::"NB10469 Close Host", WD_HostRowA());
        WD_VerifyClose('', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],PYes:9[],NYes:10[],PYes:9[],', 'R9;HQ;HC;');
    end;

    [Test]
    procedure WD_DayExtHost_Trap_PartTwentyPrevious_ThenPreviousFromTheTopRowHeld_Close()
    var
        Host: TestPage "NB10469 Ext Host";
    begin
        WD_SeedHostRows(WD_Repeat('P', 21), '');
        Host.Trap();
        Page.Run(Page::"NB10469 Ext Host", WD_HostRowA());
        WD_ExtHostWalk(Host);
        Host.Close();
        WD_VerifyClose('', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],', 'R10;XC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayExtHostHandler')]
    procedure WD_DayExtHost_RunModal_PartTwentyPrevious_ThenPreviousFromTheTopRowHeld_Ok()
    begin
        WD_SeedHostRows(WD_Repeat('P', 21), '');
        Page.RunModal(Page::"NB10469 Ext Host", WD_HostRowA());
        WD_VerifyClose('', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],', 'R10;XC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayExtHostHandler')]
    procedure WD_DayExtHost_RunModal_PartTwentyPrevious_ThenPreviousNextPrevious_Ok()
    begin
        WD_SeedHostRows(WD_Repeat('P', 20) + 'PPNP', '');
        Page.RunModal(Page::"NB10469 Ext Host", WD_HostRowA());
        WD_VerifyClose('', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],PYes:9[],NYes:10[],PYes:9[],', 'R9;XC;');
    end;

    [Test]
    procedure WD_DayClosePartHost_Trap_PartTwentyPrevious_ThenPreviousFromTheTopRowHeld_Close()
    var
        Host: TestPage "NB10469 Close Part Host";
    begin
        WD_SeedHostRows(WD_Repeat('P', 21), '');
        Host.Trap();
        Page.Run(Page::"NB10469 Close Part Host", WD_HostRowA());
        WD_ClosePartHostWalk(Host);
        Host.Close();
        WD_VerifyClose('', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],', 'R10;PQ;PC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayClosePartHostHandler')]
    procedure WD_DayClosePartHost_RunModal_PartTwentyPrevious_ThenPreviousFromTheTopRowHeld_Ok()
    begin
        WD_SeedHostRows(WD_Repeat('P', 21), '');
        Page.RunModal(Page::"NB10469 Close Part Host", WD_HostRowA());
        WD_VerifyClose('', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],', 'R10;PQ;PC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayReadHostHandler')]
    procedure WD_DayReadHost_RunModal_PartTwentyPrevious_ThenPreviousFromTheTopRowHeld_Ok()
    begin
        WD_SeedHostRows(WD_Repeat('P', 21), '');
        Page.RunModal(Page::"NB10469 Read Host", WD_HostRowA());
        WD_VerifyClose('', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_WithExtReads(WD_StepUpFromTopLog(10)) + '],', 'R10;XR;XC;');
    end;

    [Test]
    procedure WD_DayQueryList_TwentyPrevious_ThenPreviousFromTheTopRowHeld_Close()
    var
        List: TestPage "NB10469 Query List";
        Log: Codeunit "NB10469 Log";
        Observer: Codeunit "NB10469 Observer";
    begin
        Initialize();
        List.OpenView();
        Log.Take();
        Observer.Observe('walk', WD_QueryListWalk(List, WD_Repeat('P', 21)));
        List.Close();
        Observer.Observe('close', Log.Take());
        WD_ResetDays();
        Observer.Expect('walk', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],');
        Observer.Expect('close', 'R10;Q;');
        Observer.Verify();
    end;

    [Test]
    procedure WD_DayOnCloseList_TwentyPrevious_ThenPreviousFromTheTopRowHeld_Close()
    var
        List: TestPage "NB10469 OnClose List";
        Log: Codeunit "NB10469 Log";
        Observer: Codeunit "NB10469 Observer";
    begin
        Initialize();
        List.OpenView();
        Log.Take();
        Observer.Observe('walk', WD_OnCloseListWalk(List, WD_Repeat('P', 21)));
        List.Close();
        Observer.Observe('close', Log.Take());
        WD_ResetDays();
        Observer.Expect('walk', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],');
        Observer.Expect('close', 'R10;C;');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('WD_DayQueryHostHandler')]
    procedure WD_DayQueryHost_RunModal_PartTwentyPrevious_ThenPreviousFromTheTopRowHeld_Ok()
    begin
        WD_SeedHostRows(WD_Repeat('P', 21), '');
        Page.RunModal(Page::"NB10469 Query Host", WD_HostRowA());
        WD_VerifyClose('', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],', 'R10;HQ;');
    end;

    [Test]
    [HandlerFunctions('WD_DayOnCloseHostHandler')]
    procedure WD_DayOnCloseHost_RunModal_PartTwentyPrevious_ThenPreviousFromTheTopRowHeld_Ok()
    begin
        WD_SeedHostRows(WD_Repeat('P', 21), '');
        Page.RunModal(Page::"NB10469 OnClose Host", WD_HostRowA());
        WD_VerifyClose('', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],', 'R10;HC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayQueryPartHostHandler')]
    procedure WD_DayQueryPartHost_RunModal_PartTwentyPrevious_ThenPreviousFromTheTopRowHeld_Ok()
    begin
        WD_SeedHostRows(WD_Repeat('P', 21), '');
        Page.RunModal(Page::"NB10469 Query Part Host", WD_HostRowA());
        WD_VerifyClose('', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],', 'R10;PQ;');
    end;

    [Test]
    [HandlerFunctions('WD_DayOnClosePartHostHandler')]
    procedure WD_DayOnClosePartHost_RunModal_PartTwentyPrevious_ThenPreviousFromTheTopRowHeld_Ok()
    begin
        WD_SeedHostRows(WD_Repeat('P', 21), '');
        Page.RunModal(Page::"NB10469 OnClose Part Host", WD_HostRowA());
        WD_VerifyClose('', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],', 'R10;PC;');
    end;

    [Test]
    procedure WD_DayCloseList_TwentyPrevious_ThenPreviousToDayOne_Close()
    var
        List: TestPage "NB10469 Close List";
    begin
        Initialize();
        List.OpenView();
        WD_CloseListMovesThenWalk(List, WD_Repeat('P', 20), 'PPPPPPPPPPP', WD_Answers(20) + '|10|',
            'PNo:10[' + WD_StepUpFromTopLog(10) + '],' + WD_Steps('PYes', 9, 1) + 'PNo:1[],', 'Q;C;');
    end;

    [Test]
    procedure WD_DayCloseList_OpensOnDayTwentyOne_TwentyPrevious_ThenPrevious_NoRowAbove_Close()
    var
        Walker: Codeunit "NB10469 Day Walker";
        List: TestPage "NB10469 Close List";
    begin
        Initialize();
        Walker.SetDays(60, 21);
        List.OpenView();
        WD_CloseListMovesThenWalk(List, WD_Repeat('P', 20), 'PP', WD_Answers(20) + '|1|', 'PNo:1[N(-1)=0:1;],PNo:1[],', 'Q;C;');
    end;

    [Test]
    procedure WD_DayCloseList_TwentyPrevious_ThenPreviousAndFirst_Close()
    var
        List: TestPage "NB10469 Close List";
    begin
        Initialize();
        List.OpenView();
        WD_CloseListMovesThenWalk(List, WD_Repeat('P', 20), 'PF', WD_Answers(20) + '|10|',
            'PNo:10[' + WD_StepUpFromTopLog(10) + '],FYes:1[],', 'Q;C;');
    end;

    [Test]
    procedure WD_DayCloseList_OpensOnDayFifteen_NineteenNext_ThirtyThreePrevious_ThenPreviousTwice_Close()
    var
        Walker: Codeunit "NB10469 Day Walker";
        List: TestPage "NB10469 Close List";
    begin
        Initialize();
        Walker.SetDays(60, 15);
        List.OpenView();
        WD_CloseListMovesThenWalk(List, WD_Repeat('N', 19) + WD_Repeat('P', 33), 'PP', WD_Answers(52) + '|1|' + WD_ReadOnLog(34, 60),
            'PNo:1[],PNo:1[],', 'R1;Q;C;');
    end;

    [Test]
    procedure WD_DayCloseList_NineteenNext_ThirtyNinePrevious_ThenPreviousFromTheTopRowHeldAndNext_Close()
    var
        List: TestPage "NB10469 Close List";
    begin
        Initialize();
        List.OpenView();
        WD_CloseListMovesThenWalk(List, WD_Repeat('N', 19) + WD_Repeat('P', 39), 'PN', WD_Answers(58) + '|10|' + WD_ReadOnLog(49, 60),
            'PNo:10[R10;' + WD_StepUpFromTopLog(10) + '],NYes:11[],', 'R11;Q;C;');
    end;

    [Test]
    procedure WD_DayCloseList_TwentyPrevious_ThenPreviousFromTheTopRowHeld_OkInvoke()
    var
        List: TestPage "NB10469 Close List";
        Log: Codeunit "NB10469 Log";
        Observer: Codeunit "NB10469 Observer";
    begin
        Initialize();
        List.OpenView();
        Log.Take();
        Observer.Observe('walk', WD_CloseListSteps(List, WD_Repeat('P', 21)));
        List.OK().Invoke();
        Observer.Observe('close', Log.Take());
        WD_ResetDays();
        Observer.Expect('walk', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],');
        Observer.Expect('close', 'R10;Q;C;');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('WD_DayClosePartHostHandler')]
    procedure WD_DayClosePartHost_RunModal_PartTwentyPrevious_ThenPreviousNextPrevious_Ok()
    begin
        WD_SeedHostRows(WD_Repeat('P', 20) + 'PPNP', '');
        Page.RunModal(Page::"NB10469 Close Part Host", WD_HostRowA());
        WD_VerifyClose('', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],PYes:9[],NYes:10[],PYes:9[],', 'R9;PQ;PC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayExtHostHandler')]
    procedure WD_DayExtHost_RunModal_Refill_ThenTwentyOnePrevious_Ok()
    begin
        WD_SeedHostRows(WD_Repeat('P', 21), 'R');
        Page.RunModal(Page::"NB10469 Ext Host", WD_HostRowA());
        WD_VerifyClose(WD_RefillLog('R', 'XV;'), WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],', 'R10;XC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayExtHostHandler')]
    procedure WD_DayExtHost_RunModal_Refill_ThenFivePrevious_Ok()
    begin
        WD_SeedHostRows(WD_Repeat('P', 5), 'R');
        Page.RunModal(Page::"NB10469 Ext Host", WD_HostRowA());
        WD_VerifyClose(WD_RefillLog('R', 'XV;'), WD_Steps('PYes', 29, 25), 'R25;XC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayCloseHostHandler')]
    procedure WD_DayCloseHost_RunModal_Refill_ThenTwentyOnePrevious_Ok()
    begin
        WD_SeedHostRows(WD_Repeat('P', 21), 'R');
        Page.RunModal(Page::"NB10469 Close Host", WD_HostRowA());
        WD_VerifyClose(WD_RefillLog('R', ''), WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],', 'R10;HQ;HC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayExtHostHandler')]
    procedure WD_DayExtHost_RunModal_Refill_ThenNextAndPrevious_Ok()
    begin
        WD_SeedHostRows('NP', 'R');
        Page.RunModal(Page::"NB10469 Ext Host", WD_HostRowA());
        WD_VerifyClose(WD_RefillLog('R', 'XV;'), 'NYes:31[],PYes:30[],', 'R30;XC;');
    end;

    [Test]
    procedure WD_DayExtHost_Trap_Refill_ThenTwentyOnePrevious_Close()
    var
        Host: TestPage "NB10469 Ext Host";
    begin
        WD_SeedHostRows(WD_Repeat('P', 21), 'R');
        Host.Trap();
        Page.Run(Page::"NB10469 Ext Host", WD_HostRowA());
        WD_ExtHostWalk(Host);
        Host.Close();
        WD_VerifyClose(WD_RefillLog('R', 'XV;'), WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],', 'R10;XC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayReadHostHandler')]
    procedure WD_DayReadHost_RunModal_Refill_ThenTwentyOnePrevious_Ok()
    begin
        WD_SeedHostRows(WD_Repeat('P', 21), 'R');
        Page.RunModal(Page::"NB10469 Read Host", WD_HostRowA());
        WD_VerifyClose(WD_WithExtReads(WD_RefillLog('R', 'XV;')),
            WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_WithExtReads(WD_StepUpFromTopLog(10)) + '],', 'R10;XR;XC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayReadHostHandler')]
    procedure WD_DayReadHost_RunModal_Refill_ThenFivePrevious_Ok()
    begin
        WD_SeedHostRows(WD_Repeat('P', 5), 'R');
        Page.RunModal(Page::"NB10469 Read Host", WD_HostRowA());
        WD_VerifyClose(WD_WithExtReads(WD_RefillLog('R', 'XV;')), WD_Steps('PYes', 29, 25), 'R25;XR;XC;');
    end;

    [Test]
    procedure WD_DayReadHost_Trap_Refill_ThenTwentyOnePrevious_Close()
    var
        Host: TestPage "NB10469 Read Host";
    begin
        WD_SeedHostRows(WD_Repeat('P', 21), 'R');
        Host.Trap();
        Page.Run(Page::"NB10469 Read Host", WD_HostRowA());
        WD_ReadHostWalk(Host);
        Host.Close();
        WD_VerifyClose(WD_WithExtReads(WD_RefillLog('R', 'XV;')),
            WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_WithExtReads(WD_StepUpFromTopLog(10)) + '],', 'R10;XR;XC;');
    end;

    [Test]
    procedure WD_DayCloseList_TwentyPrevious_ThenPreviousFromTheTopRowHeld_LeftOpen()
    var
        Log: Codeunit "NB10469 Log";
        Observer: Codeunit "NB10469 Observer";
    begin
        Initialize();
        Observer.Observe('walk', WD_CloseListLeftOpen(WD_Repeat('P', 21)));
        Observer.Observe('close', Log.Take());
        WD_ResetDays();
        Observer.Expect('walk', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],');
        Observer.Expect('close', 'R10;Q;C;');
        Observer.Verify();
    end;

    // The host run by Page.RunModal (not in lookup mode) has no Cancel: Cancel in the handler raises an error.
    [Test]
    [HandlerFunctions('WD_DayCloseHostHandler')]
    procedure WD_DayCloseHost_RunModal_PartTwentyPrevious_ThenPreviousFromTheTopRowHeld_CancelNotFound()
    var
        Observer: Codeunit "NB10469 Observer";
    begin
        WD_SeedHostRows(WD_Repeat('P', 21), '');
        WdCancel := true;
        asserterror Page.RunModal(Page::"NB10469 Close Host", WD_HostRowA());
        Observer.Observe('error', GetLastErrorText());
        Observer.Expect('error', 'The built-in action = Cancel is not found on the page.');
        Observer.Verify();
        WD_VerifyClose('', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],', 'R10;HQ;HC;');
    end;

    // The close list opened on day 30 of 60 in a procedure of its own, walked by Steps and left open: the page closes when the
    // procedure ends. Returns the walk; the close log stays in the log.
    local procedure WD_CloseListLeftOpen(Steps: Text): Text
    var
        List: TestPage "NB10469 Close List";
        Log: Codeunit "NB10469 Log";
    begin
        List.OpenView();
        Log.Take();
        exit(WD_CloseListSteps(List, Steps));
    end;

    // Each step of Steps on the close list (N: Next, P: Previous, F: First): the move, its answer, the day and its log.
    local procedure WD_CloseListSteps(var List: TestPage "NB10469 Close List"; Steps: Text) Walk: Text
    var
        Log: Codeunit "NB10469 Log";
        Moved: Boolean;
        I: Integer;
    begin
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'N':
                    Moved := List.Next();
                'P':
                    Moved := List.Previous();
                'F':
                    Moved := List.First();
            end;
            Walk += Format(Steps[I]) + Format(Moved) + ':' + List."Day No.".Value() + '[' + Log.Take() + '],';
        end;
    end;

    // Moves (N, P) on the close list, whose answers, day and log are one observation, then Steps one by one, then Close.
    local procedure WD_CloseListMovesThenWalk(var List: TestPage "NB10469 Close List"; Moves: Text; Steps: Text; ExpectMoves: Text; ExpectWalk: Text; ExpectClose: Text)
    var
        Log: Codeunit "NB10469 Log";
        Observer: Codeunit "NB10469 Observer";
        Answers: Text;
        I: Integer;
    begin
        Log.Take();
        for I := 1 to StrLen(Moves) do
            if Moves[I] = 'N' then
                Answers += Format(List.Next()) + ','
            else
                Answers += Format(List.Previous()) + ',';
        Observer.Observe('moves', Answers + '|' + List."Day No.".Value() + '|' + Log.Take());
        Observer.Observe('walk', WD_CloseListSteps(List, Steps));
        List.Close();
        Observer.Observe('close', Log.Take());
        WD_ResetDays();
        Observer.Expect('moves', ExpectMoves);
        Observer.Expect('walk', ExpectWalk);
        Observer.Expect('close', ExpectClose);
        Observer.Verify();
    end;

    local procedure WD_QueryListWalk(var List: TestPage "NB10469 Query List"; Steps: Text) Walk: Text
    var
        Log: Codeunit "NB10469 Log";
        I: Integer;
    begin
        for I := 1 to StrLen(Steps) do
            Walk += 'P' + Format(List.Previous()) + ':' + List."Day No.".Value() + '[' + Log.Take() + '],';
    end;

    local procedure WD_OnCloseListWalk(var List: TestPage "NB10469 OnClose List"; Steps: Text) Walk: Text
    var
        Log: Codeunit "NB10469 Log";
        I: Integer;
    begin
        for I := 1 to StrLen(Steps) do
            Walk += 'P' + Format(List.Previous()) + ':' + List."Day No.".Value() + '[' + Log.Take() + '],';
    end;

    [Test]
    procedure WD_DayBothCloseHost_Trap_PartTwentyPrevious_ThenPreviousFromTheTopRowHeld_Close()
    var
        Host: TestPage "NB10469 Both Close Host";
    begin
        WD_SeedHostRows(WD_Repeat('P', 21), '');
        Host.Trap();
        Page.Run(Page::"NB10469 Both Close Host", WD_HostRowA());
        WD_BothCloseHostWalk(Host);
        Host.Close();
        WD_VerifyClose('', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],', 'R10;PQ;HQ;PC;HC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayBothCloseHostHandler')]
    procedure WD_DayBothCloseHost_RunModal_PartTwentyPrevious_ThenPreviousFromTheTopRowHeld_Ok()
    begin
        WD_SeedHostRows(WD_Repeat('P', 21), '');
        Page.RunModal(Page::"NB10469 Both Close Host", WD_HostRowA());
        WD_VerifyClose('', WD_Steps('PYes', 29, 10) + 'PNo:10[' + WD_StepUpFromTopLog(10) + '],', 'R10;PQ;HQ;PC;HC;');
    end;

    local procedure WD_BothCloseHostWalk(var Host: TestPage "NB10469 Both Close Host")
    var
        Log: Codeunit "NB10469 Log";
        I: Integer;
    begin
        Log.Take();
        for I := 1 to StrLen(WdCloseSteps) do
            WD_PartStep('P', Host.Lines.Previous(), Host.Lines."Day No.".Value());
    end;

    [ModalPageHandler]
    procedure WD_DayBothCloseHostHandler(var Host: TestPage "NB10469 Both Close Host")
    begin
        WD_BothCloseHostWalk(Host);
        Host.OK().Invoke();
    end;

    // Log with XR after each read of a row (an entry R<day>): what the part's page extension's OnAfterGetRecord adds.
    local procedure WD_WithExtReads(Log: Text): Text
    var
        Entries: List of [Text];
        Entry: Text;
        Result: Text;
    begin
        Entries := Log.Split(';');
        foreach Entry in Entries do
            if Entry <> '' then begin
                Result += Entry + ';';
                if (StrLen(Entry) > 1) and (Entry[1] = 'R') and (Entry[2] >= '0') and (Entry[2] <= '9') then
                    Result += 'XR;';
            end;
        exit(Result);
    end;

    // On the close list opened on day 30 of 60, walks Steps (N: Next, P: Previous), then closes it.
    local procedure WD_CloseListWalk(var List: TestPage "NB10469 Close List"; Steps: Text; ExpectWalk: Text; ExpectClose: Text)
    var
        Log: Codeunit "NB10469 Log";
        Observer: Codeunit "NB10469 Observer";
        Walk: Text;
        Moved: Boolean;
        I: Integer;
    begin
        Log.Take();
        for I := 1 to StrLen(Steps) do begin
            if Steps[I] = 'N' then
                Moved := List.Next()
            else
                Moved := List.Previous();
            Walk += Format(Steps[I]) + Format(Moved) + ':' + List."Day No.".Value() + '[' + Log.Take() + '],';
        end;
        Observer.Observe('walk', Walk);
        List.Close();
        Observer.Observe('close', Log.Take());
        WD_ResetDays();
        Observer.Expect('walk', ExpectWalk);
        Observer.Expect('close', ExpectClose);
        Observer.Verify();
    end;

    // The first line of the host tests: rows A and B of the host table, days 1 to 60 opened on day 30, the steps of the walk
    // (N: Next, P: Previous) and the refill code the walk sets first ('' sets none).
    local procedure WD_SeedHostRows(Steps: Text; RefillCode: Code[10])
    var
        HostRow: Record "NB10469 Day Host Row";
    begin
        Initialize();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        WdPartSeen := '';
        WdRefillSeen := '';
        WdCloseSteps := Steps;
        WdRefillCode := RefillCode;
        WdCancel := false;
    end;

    // The day the part shows after the refill, then the log of the SetValue: the host control's OnValidate refills the part from
    // the day its last read left (day 10), AfterValidate is the log of a page extension's OnAfterValidate of that control, then
    // the part reads its row, finds from it (=>), reads on to day 49, reads day 30 again and steps back to day 10.
    local procedure WD_RefillLog(RefillCode: Text; AfterValidate: Text): Text
    var
        Day: Integer;
        Result: Text;
    begin
        Result := '30|U(' + RefillCode + '):10;' + AfterValidate + 'R30;F(=>)=Y:30;R30;';
        for Day := 31 to 49 do
            Result += 'N(1)=1:' + Format(Day) + ';R' + Format(Day) + ';';
        Result += 'R30;';
        for Day := 29 downto 10 do
            Result += 'N(-1)=-1:' + Format(Day) + ';R' + Format(Day) + ';';
        exit(Result);
    end;

    local procedure WD_HostRowA() HostRow: Record "NB10469 Day Host Row"
    begin
        HostRow.SetRange(Code, 'A');
    end;

    local procedure WD_ResetDays()
    var
        Walker: Codeunit "NB10469 Day Walker";
    begin
        Walker.SetDays(0, 0);
    end;

    // What the refill (WdRefillSeen: the day, then the log) and the walk of the part (WdPartSeen) saw, and the log of the close.
    local procedure WD_VerifyClose(ExpectRefill: Text; ExpectWalk: Text; ExpectClose: Text)
    var
        Log: Codeunit "NB10469 Log";
        HostRow: Record "NB10469 Day Host Row";
        Observer: Codeunit "NB10469 Observer";
    begin
        Observer.Observe('refill', CopyStr(WdRefillSeen, 1, 400));
        Observer.Observe('refill2', CopyStr(WdRefillSeen, 401, 400));
        Observer.Observe('refill3', CopyStr(WdRefillSeen, 801));
        Observer.Observe('walk', WdPartSeen);
        Observer.Observe('close', Log.Take());
        HostRow.Reset();
        HostRow.DeleteAll();
        WD_ResetDays();
        Observer.Expect('refill', CopyStr(ExpectRefill, 1, 400));
        Observer.Expect('refill2', CopyStr(ExpectRefill, 401, 400));
        Observer.Expect('refill3', CopyStr(ExpectRefill, 801));
        Observer.Expect('walk', ExpectWalk);
        Observer.Expect('close', ExpectClose);
        Observer.Verify();
    end;

    // One step of a part walk: the move, its answer, the day it stands on and the log of the step.
    local procedure WD_PartStep(Move: Text; Moved: Boolean; DayNo: Text)
    var
        Log: Codeunit "NB10469 Log";
    begin
        WdPartSeen += Move + Format(Moved) + ':' + DayNo + '[' + Log.Take() + '],';
    end;

    local procedure WD_CloseHostWalk(var Host: TestPage "NB10469 Close Host")
    var
        Log: Codeunit "NB10469 Log";
        I: Integer;
    begin
        Log.Take();
        if WdRefillCode <> '' then begin
            Host.RefillCode.SetValue(WdRefillCode);
            WdRefillSeen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        end;
        for I := 1 to StrLen(WdCloseSteps) do
            if WdCloseSteps[I] = 'N' then
                WD_PartStep('N', Host.Lines.Next(), Host.Lines."Day No.".Value())
            else
                WD_PartStep('P', Host.Lines.Previous(), Host.Lines."Day No.".Value());
    end;

    local procedure WD_ExtHostWalk(var Host: TestPage "NB10469 Ext Host")
    var
        Log: Codeunit "NB10469 Log";
        I: Integer;
    begin
        Log.Take();
        if WdRefillCode <> '' then begin
            Host.RefillCode.SetValue(WdRefillCode);
            WdRefillSeen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        end;
        for I := 1 to StrLen(WdCloseSteps) do
            if WdCloseSteps[I] = 'N' then
                WD_PartStep('N', Host.Lines.Next(), Host.Lines."Day No.".Value())
            else
                WD_PartStep('P', Host.Lines.Previous(), Host.Lines."Day No.".Value());
    end;

    local procedure WD_ReadHostWalk(var Host: TestPage "NB10469 Read Host")
    var
        Log: Codeunit "NB10469 Log";
        I: Integer;
    begin
        Log.Take();
        if WdRefillCode <> '' then begin
            Host.RefillCode.SetValue(WdRefillCode);
            WdRefillSeen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        end;
        for I := 1 to StrLen(WdCloseSteps) do
            if WdCloseSteps[I] = 'N' then
                WD_PartStep('N', Host.Lines.Next(), Host.Lines."Day No.".Value())
            else
                WD_PartStep('P', Host.Lines.Previous(), Host.Lines."Day No.".Value());
    end;

    local procedure WD_ClosePartHostWalk(var Host: TestPage "NB10469 Close Part Host")
    var
        Log: Codeunit "NB10469 Log";
        I: Integer;
    begin
        Log.Take();
        for I := 1 to StrLen(WdCloseSteps) do
            if WdCloseSteps[I] = 'N' then
                WD_PartStep('N', Host.Lines.Next(), Host.Lines."Day No.".Value())
            else
                WD_PartStep('P', Host.Lines.Previous(), Host.Lines."Day No.".Value());
    end;

    [ModalPageHandler]
    procedure WD_DayCloseHostHandler(var Host: TestPage "NB10469 Close Host")
    begin
        WD_CloseHostWalk(Host);
        if WdCancel then
            Host.Cancel().Invoke()
        else
            Host.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WD_DayExtHostHandler(var Host: TestPage "NB10469 Ext Host")
    begin
        WD_ExtHostWalk(Host);
        Host.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WD_DayClosePartHostHandler(var Host: TestPage "NB10469 Close Part Host")
    begin
        WD_ClosePartHostWalk(Host);
        Host.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WD_DayReadHostHandler(var Host: TestPage "NB10469 Read Host")
    begin
        WD_ReadHostWalk(Host);
        Host.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WD_DayQueryHostHandler(var Host: TestPage "NB10469 Query Host")
    var
        Log: Codeunit "NB10469 Log";
        I: Integer;
    begin
        Log.Take();
        for I := 1 to StrLen(WdCloseSteps) do
            WD_PartStep('P', Host.Lines.Previous(), Host.Lines."Day No.".Value());
        Host.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WD_DayOnCloseHostHandler(var Host: TestPage "NB10469 OnClose Host")
    var
        Log: Codeunit "NB10469 Log";
        I: Integer;
    begin
        Log.Take();
        for I := 1 to StrLen(WdCloseSteps) do
            WD_PartStep('P', Host.Lines.Previous(), Host.Lines."Day No.".Value());
        Host.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WD_DayQueryPartHostHandler(var Host: TestPage "NB10469 Query Part Host")
    var
        Log: Codeunit "NB10469 Log";
        I: Integer;
    begin
        Log.Take();
        for I := 1 to StrLen(WdCloseSteps) do
            WD_PartStep('P', Host.Lines.Previous(), Host.Lines."Day No.".Value());
        Host.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WD_DayOnClosePartHostHandler(var Host: TestPage "NB10469 OnClose Part Host")
    var
        Log: Codeunit "NB10469 Log";
        I: Integer;
    begin
        Log.Take();
        for I := 1 to StrLen(WdCloseSteps) do
            WD_PartStep('P', Host.Lines.Previous(), Host.Lines."Day No.".Value());
        Host.OK().Invoke();
    end;

    var
        WdPartSeen: Text;
        WdRefillSeen: Text;
        WdCloseSteps: Text;
        WdRefillCode: Code[10];
        WdCancel: Boolean;
}
