table 73870 "LT PnF FL Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        // Review round 6 of al-runner PR 10521: the relation effect 19 of page extension 89358 validates against.
        field(3; "Parent Id"; Integer) { TableRelation = "LT PnF FL Row".Id; }
        // The relation to the Field table effect 23 validates against.
        field(4; "Field No"; Integer) { TableRelation = Field."No." where(TableNo = const(73870)); }
        // The relation whose where() names the whole primary key, effect 26 validates against.
        field(5; "Named Row"; Text[30]) { TableRelation = "LT PnF FL Row".Name where(Id = const(-7)); }
    }

    keys { key(PK; Id) { Clustered = true; } }
}



codeunit 89316 "TP FL Wide Day Walker"
{
    // SingleInstance: the list, the part and the test share the range a test sets with SetDays (rows on every day 1 to LastDayNo,
    // the first read on StartDayNo); 60 and 30 until a test sets it. The position stays in each page's own Pos.
    SingleInstance = true;

    var
        Log: Codeunit "LT PnF FL Log";
        LastDayNo: Integer;
        StartDayNo: Integer;
        NoRows: Boolean;
        EffectKind: Integer;
        ErrorTrigger: Text;
        ErrorNth: Integer;
        ErrorCalls: Integer;
        ErrorKind: Integer;

    // Also ends SetNoRows, SetEffect and SetErrorAt.
    procedure SetDays(NewLastDayNo: Integer; NewStartDayNo: Integer)
    begin
        LastDayNo := NewLastDayNo;
        StartDayNo := NewStartDayNo;
        NoRows := false;
        EffectKind := 0;
        ErrorTrigger := '';
    end;

    // Review round 5 of al-runner PR 10521: the Nth call from now of Trigger (F: the part's OnFindRecord, N: its OnNextRecord, R: its
    // OnAfterGetRecord, X: page extension 89358's OnAfterGetRecord) raises 'WD <Trigger> error on day <day>' once ('' ends it).
    // Also sets the kind of that error back to Error.
    procedure SetErrorAt(NewErrorTrigger: Text; NewErrorNth: Integer)
    begin
        ErrorTrigger := NewErrorTrigger;
        ErrorNth := NewErrorNth;
        ErrorCalls := 0;
        ErrorKind := 0;
    end;

    // Review round 6 of al-runner PR 10521: the error of SetErrorAt is a TestField (12) or a FieldError (14) of the effects of page
    // extension 89358 in place of the Error (0); from review round 7 also a Get (13) of a row that does not exist.
    procedure SetErrorKind(NewErrorKind: Integer)
    begin
        ErrorKind := NewErrorKind;
    end;

    procedure ErrorIfAt(Which: Text; Day: Integer)
    var
        Row: Record "LT PnF FL Row";
    begin
        if Which <> ErrorTrigger then
            exit;
        ErrorCalls += 1;
        if ErrorCalls <> ErrorNth then
            exit;
        ErrorTrigger := '';
        Row.Init();
        Row.Id := 7;
        case ErrorKind of
            12:
                Row.TestField(Name);
            13:
                Row.Get(-7);
            14:
                Row.FieldError(Name, 'is wrong');
        end;
        Error('WD %1 error on day %2', Which, Day);
    end;

    // Every Find finds nothing until the next SetDays.
    procedure SetNoRows(NewNoRows: Boolean)
    begin
        NoRows := NewNoRows;
    end;

    // What OnAfterGetRecord of page extension 89358 does (0: logs only, 1: changes Rec, 2: inserts a stored row), until the next
    // SetDays; kinds 3 to 9 (an error, a stored row and a Commit, CurrPage.Update(false), an error a TryFunction catches, a Message, a
    // report run, a read of CurrPage.Editable) run once, at the next read, which sets the kind back to 0, as do 10 to 19 (see the
    // extension: report layouts, TestField, Get, FieldError, and from review round 6 a failed FindFirst, Modify, Delete, relation check,
    // Rename, GetBySystemId, ChangeCompany, relation to the Field table, IsolatedStorage.Delete, CopyCompany and a relation whose
    // where() names the whole key).
    procedure SetEffect(NewEffectKind: Integer)
    begin
        EffectKind := NewEffectKind;
    end;

    procedure Effect(): Integer
    begin
        exit(EffectKind);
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

    procedure Find(var Row: Record "LT SF Day Row" temporary; var Pos: Date; Which: Text): Boolean
    var
        i: Integer;
        Found: Boolean;
    begin
        if Pos = 0D then
            Pos := StartDay();
        ErrorIfAt('F', DayNo(Pos));
        if NoRows then begin
            Log.Add('F(' + Which + ')=N:' + Format(DayNo(Pos)));
            exit(false);
        end;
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

    procedure Next(var Row: Record "LT SF Day Row" temporary; var Pos: Date; Steps: Integer): Integer
    var
        Target: Date;
        Result: Integer;
    begin
        if Row.Day <> Pos then
            Pos := Row.Day;
        ErrorIfAt('N', DayNo(Pos));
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

    procedure Read(var Row: Record "LT SF Day Row" temporary; var Pos: Date)
    begin
        ErrorIfAt('R', DayNo(Row.Day));
        Pos := Row.Day;
        Log.Add('R' + Format(DayNo(Row.Day)));
    end;

    procedure LogRefill(HostCode: Code[10]; Pos: Date)
    begin
        Log.Add('U(' + HostCode + '):' + Format(DayNo(Pos)));
    end;

    local procedure Fill(var Row: Record "LT SF Day Row" temporary; Day: Date)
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



page 89317 "TP FL Wide Day List"
{
    PageType = List;
    SourceTable = "LT SF Day Row";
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
        Walker: Codeunit "TP FL Wide Day Walker";
        Pos: Date;
}

// The day list of writer WD with a descending view (second review of al-runner PR 9967).


page 89325 "TP FL Wide Day List Desc"
{
    PageType = List;
    SourceTable = "LT SF Day Row";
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
        Walker: Codeunit "TP FL Wide Day Walker";
        Pos: Date;
}



page 89318 "TP FL Wide Day Part"
{
    PageType = ListPart;
    SourceTable = "LT SF Day Row";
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
        Walker: Codeunit "TP FL Wide Day Walker";
        Pos: Date;

    procedure Refill(HostCode: Code[10])
    begin
        Walker.LogRefill(HostCode, Pos);
        Rec.DeleteAll();
        CurrPage.Update(false);
    end;
}



page 89319 "TP FL Wide Day Host"
{
    PageType = ListPlus;
    SourceTable = "LT SF Day Host";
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
            part(Lines; "TP FL Wide Day Part")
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

// Writer WD, al-runner issue 10469: the day list with close triggers.
// local object: its OnQueryClosePage and OnClosePage are what the tests check.


page 89326 "TP FL Wide Day Close List"
{
    PageType = List;
    SourceTable = "LT SF Day Row";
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
        Walker: Codeunit "TP FL Wide Day Walker";
        Log: Codeunit "LT PnF FL Log";
        Pos: Date;
}

// Writer WD, al-runner issue 10469: the day host with close triggers and a control whose OnValidate refills the part.
// local object: its OnQueryClosePage and OnClosePage are what the tests check.


page 89327 "TP FL Wide Day Close Host"
{
    PageType = ListPlus;
    SourceTable = "LT SF Day Host";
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
            part(Lines; "TP FL Wide Day Part")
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
        Log: Codeunit "LT PnF FL Log";
        RefillCode: Enum "TP FL Wide Day Refill Code";
}

// Writer WD, al-runner issue 10469: the day host with no close trigger of its own; page extension 89328 adds OnClosePage.
// local object: page extension 89328 extends it, and its close is what the tests check.


page 89329 "TP FL Wide Day Ext Host"
{
    PageType = ListPlus;
    SourceTable = "LT SF Day Host";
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
            part(Lines; "TP FL Wide Day Part")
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
        RefillCode: Enum "TP FL Wide Day Refill Code";
}

// Writer WD, al-runner issue 10469: OnClosePage of a page extension logs XC; its OnAfterValidate of the refill control logs XV.
// local object: its OnClosePage is what the tests check.


pageextension 89328 "TP FL Wide Day Ext Host Close" extends "TP FL Wide Day Ext Host"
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
        Log: Codeunit "LT PnF FL Log";
}

// Writer WD, al-runner issue 10469: the day part with close triggers.
// local object: its OnQueryClosePage and OnClosePage are what the tests check.


page 89331 "TP FL Wide Day Close Part"
{
    PageType = ListPart;
    SourceTable = "LT SF Day Row";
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
        Walker: Codeunit "TP FL Wide Day Walker";
        Log: Codeunit "LT PnF FL Log";
        Pos: Date;

    procedure Refill(HostCode: Code[10])
    begin
        Walker.LogRefill(HostCode, Pos);
        Rec.DeleteAll();
        CurrPage.Update(false);
    end;
}

// Writer WD, al-runner issue 10469: a host of the day part with close triggers; no close trigger of its own.
// local object: the host of part 89331, whose close triggers the tests check.


page 89332 "TP FL Wide Day Close Part Host"
{
    PageType = ListPlus;
    SourceTable = "LT SF Day Host";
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
            part(Lines; "TP FL Wide Day Close Part")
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

// Writer WD, al-runner issue 10469: the value the refill control of the hosts sets; R refills the part.
// local object: the enum page variable behind the refill control, as a period type control is.


enum 89333 "TP FL Wide Day Refill Code"
{
    Extensible = false;

    value(0; " ") { }
    value(1; R) { }
}

// Writer WD, al-runner issue 10469: the day part again, for page extension 89335.
// local object: page extension 89335 extends it.


page 89334 "TP FL Wide Day Read Part"
{
    PageType = ListPart;
    SourceTable = "LT SF Day Row";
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
        Walker: Codeunit "TP FL Wide Day Walker";
        Pos: Date;

    procedure Refill(HostCode: Code[10])
    begin
        Walker.LogRefill(HostCode, Pos);
        Rec.DeleteAll();
        CurrPage.Update(false);
    end;
}

// Writer WD, al-runner issue 10469: OnAfterGetRecord of a page extension of the part logs XR after each read of a row.
// local object: its OnAfterGetRecord is what the tests check.


pageextension 89335 "TP FL Wide Day Read Part Ext" extends "TP FL Wide Day Read Part"
{
    trigger OnAfterGetRecord()
    begin
        Log.Add('XR');
    end;

    var
        Log: Codeunit "LT PnF FL Log";
}

// Writer WD, al-runner issue 10469: a host of the part of page extension 89335 with a control whose OnValidate refills the
// part; no close trigger of its own. Page extension 89337 adds OnAfterValidate of that control and OnClosePage.
// local object: page extension 89337 extends it.


page 89336 "TP FL Wide Day Read Host"
{
    PageType = ListPlus;
    SourceTable = "LT SF Day Host";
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
            part(Lines; "TP FL Wide Day Read Part")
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
        RefillCode: Enum "TP FL Wide Day Refill Code";
}

// Writer WD, al-runner issue 10469: OnAfterValidate of the refill control logs XV; OnClosePage logs XC.
// local object: its triggers are what the tests check.


pageextension 89337 "TP FL Wide Day Read Host Ext" extends "TP FL Wide Day Read Host"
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
        Log: Codeunit "LT PnF FL Log";
}

// Writer WD, al-runner issue 10469: the day list with OnQueryClosePage only.
// local object: its OnQueryClosePage is what the tests check.


page 89338 "TP FL Wide Day Query List"
{
    PageType = List;
    SourceTable = "LT SF Day Row";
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
        Walker: Codeunit "TP FL Wide Day Walker";
        Log: Codeunit "LT PnF FL Log";
        Pos: Date;
}

// Writer WD, al-runner issue 10469: the day list with OnClosePage only.
// local object: its OnClosePage is what the tests check.


page 89339 "TP FL Wide Day OnClose List"
{
    PageType = List;
    SourceTable = "LT SF Day Row";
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
        Walker: Codeunit "TP FL Wide Day Walker";
        Log: Codeunit "LT PnF FL Log";
        Pos: Date;
}

// Writer WD, al-runner issue 10469: a host of the day part with OnQueryClosePage only.
// local object: its OnQueryClosePage is what the tests check.


page 89340 "TP FL Wide Day Query Host"
{
    PageType = ListPlus;
    SourceTable = "LT SF Day Host";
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
            part(Lines; "TP FL Wide Day Part")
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
        Log: Codeunit "LT PnF FL Log";
}

// Writer WD, al-runner issue 10469: a host of the day part with OnClosePage only.
// local object: its OnClosePage is what the tests check.


page 89341 "TP FL Wide Day OnClose Host"
{
    PageType = ListPlus;
    SourceTable = "LT SF Day Host";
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
            part(Lines; "TP FL Wide Day Part")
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
        Log: Codeunit "LT PnF FL Log";
}

// Writer WD, al-runner issue 10469: the day part with OnQueryClosePage only.
// local object: its OnQueryClosePage is what the tests check.


page 89342 "TP FL Wide Day Query Part"
{
    PageType = ListPart;
    SourceTable = "LT SF Day Row";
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
        Walker: Codeunit "TP FL Wide Day Walker";
        Log: Codeunit "LT PnF FL Log";
        Pos: Date;

    procedure Refill(HostCode: Code[10])
    begin
        Walker.LogRefill(HostCode, Pos);
        Rec.DeleteAll();
        CurrPage.Update(false);
    end;
}

// Writer WD, al-runner issue 10469: a host of part 89342; no close trigger of its own.
// local object: the host of part 89342, whose close trigger the tests check.


page 89343 "TP FL Wide Day Query Part Host"
{
    PageType = ListPlus;
    SourceTable = "LT SF Day Host";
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
            part(Lines; "TP FL Wide Day Query Part")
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

// Writer WD, al-runner issue 10469: the day part with OnClosePage only.
// local object: its OnClosePage is what the tests check.


page 89344 "TP FL Wide Day OnClose Part"
{
    PageType = ListPart;
    SourceTable = "LT SF Day Row";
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
        Walker: Codeunit "TP FL Wide Day Walker";
        Log: Codeunit "LT PnF FL Log";
        Pos: Date;

    procedure Refill(HostCode: Code[10])
    begin
        Walker.LogRefill(HostCode, Pos);
        Rec.DeleteAll();
        CurrPage.Update(false);
    end;
}

// Writer WD, al-runner issue 10469: a host of part 89344; no close trigger of its own.
// local object: the host of part 89344, whose close trigger the tests check.


page 89345 "TP FL Wide Day OnClosePartHost"
{
    PageType = ListPlus;
    SourceTable = "LT SF Day Host";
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
            part(Lines; "TP FL Wide Day OnClose Part")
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

// Writer WD, al-runner issue 10469: a host with its own close triggers over the part with its own (page 89331).
// local object: its OnQueryClosePage and OnClosePage, with those of its part, are what the tests check.


page 89346 "TP FL Wide Day Both Close Host"
{
    PageType = ListPlus;
    SourceTable = "LT SF Day Host";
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
            part(Lines; "TP FL Wide Day Close Part")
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
        Log: Codeunit "LT PnF FL Log";
}

// Writer WD, al-runner issue 10515: the day part of page extension 89335 again, for page extension 89348.
// local object: page extension 89348 extends it.
