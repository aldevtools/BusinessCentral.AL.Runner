// The day part of corpus PR 2038 (testpage/PnF06FindListMoves.al writer WD): rows on every day 1 to 60 served by OnFindRecord
// and OnNextRecord, the first read on day 30; a host control over a page variable whose OnValidate refills the part. Each part
// below has page extensions of another shape.

table 51500 "NBX Row"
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

table 51501 "NBX Host Row"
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

codeunit 51502 "NBX Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;
}

codeunit 51503 "NBX Walker"
{
    SingleInstance = true;

    var
        Log: Codeunit "NBX Log";
        LastDayNo: Integer;
        Gone: Boolean;
        HostAsksKind: Integer;
        EffectKind: Integer;
        CurrAsks: Boolean;
        ExtReads: Integer;
        ErrorWhich: Text;
        ErrorNth: Integer;
        ErrorKind: Integer;
        ErrorCalls: Integer;

    // Also ends Gone.
    procedure SetLastDay(NewLastDayNo: Integer)
    begin
        LastDayNo := NewLastDayNo;
        Gone := false;
    end;

    // Gone: every OnFindRecord finds nothing, until the next SetLastDay.
    procedure SetGone(NewGone: Boolean)
    begin
        Gone := NewGone;
    end;

    // The Refill kind the host's OnAfterGetRecord asks of "NBX Host"'s part (0 by default).
    procedure SetHostAsks(NewKind: Integer)
    begin
        HostAsksKind := NewKind;
    end;

    procedure HostAsks(): Integer
    begin
        exit(HostAsksKind);
    end;

    // Whether the OnAfterGetCurrRecord of "NBX Curr Host" asks its part's Refill(0) (false by default).
    procedure SetCurrAsks(NewCurrAsks: Boolean)
    begin
        CurrAsks := NewCurrAsks;
    end;

    procedure CurrAsksRefill(): Boolean
    begin
        exit(CurrAsks);
    end;

    // What the OnAfterGetRecord of page extension "NBX Part Reads" also does: 0 nothing, 1 changes the shared Rec, 2 writes a
    // stored row, 3 raises an error, 4 commits, 5 asks CurrPage.Update(false), 6 raises an error a TryFunction catches, 7 shows
    // a Message, 8 runs Report.Run(Id, false), 9 reads CurrPage.Editable(), 10 asks a Confirm, 11 runs Report.RunModal(Id, false),
    // 12 runs Report.Run(Id, false) of a report that renders (RDLC), 13 raises an error at its second read from SetEffect on,
    // 14 runs a TestField that fails, 15 runs it at its second read from SetEffect on, 16 modifies a stored row that does not exist,
    // 17 writes stored row 900 and commits, 18 writes stored row 901 and does not commit, 19 runs IsolatedStorage.Get of a missing
    // key as a statement, 20 runs a FindFirst that finds nothing, 21 validates a relation to a host row that does not exist,
    // 22 runs a FindLast that finds nothing, 23 a FindSet, 24 a Find('-') and 25 a Find('+') that find nothing, 26 a RecordRef's
    // FindFirst that finds nothing, 27 validates a relation to a non-key field that holds no such value.
    procedure SetEffect(NewKind: Integer)
    begin
        EffectKind := NewKind;
        ExtReads := 0;
        ErrorWhich := '';
    end;

    // Review round 7: the Nth call of ErrorIfRead(Which) from now raises an error of kind Kind (0 an Error, 12 a TestField,
    // 13 a failed Get, 14 a FieldError). Which is X (the OnAfterGetRecord of page extension "NBX Part Reads") or R (the part's
    // own OnAfterGetRecord); SetEffect ends it.
    procedure SetErrorRead(NewWhich: Text; NewNth: Integer; NewKind: Integer)
    begin
        ErrorWhich := NewWhich;
        ErrorNth := NewNth;
        ErrorKind := NewKind;
        ErrorCalls := 0;
    end;

    procedure ErrorIfRead(Which: Text; DayNo: Integer)
    var
        Stored: Record "NBX Stored";
    begin
        if (ErrorWhich = '') or (Which <> ErrorWhich) then
            exit;
        ErrorCalls += 1;
        if ErrorCalls <> ErrorNth then
            exit;
        ErrorWhich := '';
        Stored.Init();
        Stored.Id := 7;
        case ErrorKind of
            12:
                Stored.TestField("Day No.");
            13:
                Stored.Get(-7);
            14:
                Stored.FieldError("Day No.", 'is wrong');
        end;
        Error('NBX %1 error on day %2', Which, DayNo);
    end;

    // The extension's reads since SetEffect, this one counted.
    procedure CountExtRead(): Integer
    begin
        ExtReads += 1;
        exit(ExtReads);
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

    local procedure LastDay(): Date
    begin
        if LastDayNo = 0 then
            exit(20300301D);
        exit(20291231D + LastDayNo);
    end;

    procedure Find(var Row: Record "NBX Row" temporary; var Pos: Date; Which: Text): Boolean
    var
        i: Integer;
        Found: Boolean;
    begin
        if Gone then begin
            Log.Add('F(' + Which + ')=No');
            exit(false);
        end;
        if Pos = 0D then
            Pos := 20300130D;
        for i := 1 to StrLen(Which) do
            if not Found then
                case Which[i] of
                    '=':
                        Found := (Pos >= 20300101D) and (Pos <= LastDay());
                    '>':
                        if Pos < LastDay() then begin
                            Pos := Pos + 1;
                            Found := true;
                        end;
                    '<':
                        if Pos > 20300101D then begin
                            Pos := Pos - 1;
                            Found := true;
                        end;
                    '-':
                        begin
                            Pos := 20300101D;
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
        Log.Add('F(' + Which + ')=' + Format(Found) + ':' + Format(DayNo(Pos)));
        exit(Found);
    end;

    procedure Next(var Row: Record "NBX Row" temporary; var Pos: Date; Steps: Integer): Integer
    var
        Target: Date;
        Result: Integer;
    begin
        if Row.Day <> Pos then
            Pos := Row.Day;
        Target := Pos + Steps;
        if Target < 20300101D then
            Target := 20300101D;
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

    procedure Read(var Row: Record "NBX Row" temporary; var Pos: Date)
    begin
        ErrorIfRead('R', DayNo(Row.Day));
        Pos := Row.Day;
        Log.Add('R' + Format(DayNo(Row.Day)));
    end;

    local procedure Fill(var Row: Record "NBX Row" temporary; Day: Date)
    begin
        if not Row.Get(Day) then begin
            Row.Init();
            Row.Day := Day;
            Row."Day No." := DayNo(Day);
            Row.Insert();
        end;
    end;
}

// The part of every host below. Refill: 0 one Update(false), 1 one Update(true), 2 two Update(false), 3 no Update.
page 51504 "NBX Part"
{
    PageType = ListPart;
    SourceTable = "NBX Row";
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
        Walker: Codeunit "NBX Walker";
        Pos: Date;

    procedure Refill(Kind: Integer)
    begin
        if Kind = 3 then
            exit;
        Rec.DeleteAll();
        case Kind of
            1:
                CurrPage.Update(true);
            2:
                begin
                    CurrPage.Update(false);
                    CurrPage.Update(false);
                end;
            else
                CurrPage.Update(false);
        end;
    end;
}

// The measured extension: OnAfterGetRecord, and a field over its own variable that it fills (corpus PR 2038 page extension
// 89335, probe PR 2064 page extension 89348).
pageextension 51505 "NBX Part Reads" extends "NBX Part"
{
    layout
    {
        addlast(Rows)
        {
            field(ExtDay; ExtDay) { ApplicationArea = All; Caption = 'Ext Day'; }
        }
    }

    trigger OnAfterGetRecord()
    var
        Stored: Record "NBX Stored";
        TempStored: Record "NBX Stored" temporary;
        Company: Record Company;
        Guarded: Record "NBX Guarded";
        StoredRef: RecordRef;
        StorageValue: Text;
    begin
        Walker.ErrorIfRead('X', Rec."Day No.");
        ExtDay := Walker.DayNo(Rec.Day);
        case Walker.Effect() of
            1:
                Rec."Day No." += 100;
            2:
                begin
                    Stored.Id := Stored.Count() + 1;
                    Stored."Day No." := Rec."Day No.";
                    Stored.Insert();
                end;
            3:
                Error('Ext error on day %1', Rec."Day No.");
            4:
                Commit();
            5:
                CurrPage.Update(false);
            6:
                if TryFail() then;
            7:
                Message('Ext message on day %1', Rec."Day No.");
            8:
                Report.Run(Report::"NBX Effect Report", false);
            9:
                if CurrPage.Editable() then
                    Log.Add('G1')
                else
                    Log.Add('G0');
            10:
                if Confirm('Ext confirm on day %1', true, Rec."Day No.") then
                    Log.Add('C');
            11:
                Report.RunModal(Report::"NBX Effect Report", false);
            12:
                Report.Run(Report::"NBX Rdlc Report", false);
            13:
                if Walker.CountExtRead() = 2 then
                    Error('Ext error at read 2, day %1', Rec."Day No.");
            14:
                begin
                    Stored.Init();
                    Stored.Id := 7;
                    Stored.TestField("Day No.");
                end;
            15:
                if Walker.CountExtRead() = 2 then begin
                    Stored.Init();
                    Stored.Id := 7;
                    Stored.TestField("Day No.");
                end;
            16:
                begin
                    Stored.Init();
                    Stored.Id := -7;
                    Stored.Modify();
                end;
            17, 18:
                begin
                    Stored.Init();
                    Stored.Id := 900;
                    if Walker.Effect() = 18 then
                        Stored.Id := 901;
                    Stored."Day No." := Rec."Day No.";
                    if Stored.Insert() then;
                    if Walker.Effect() = 17 then
                        Commit();
                end;
            19:
                IsolatedStorage.Get('NBX missing key', StorageValue);
            20:
                begin
                    Stored.SetRange(Id, -7);
                    Stored.FindFirst();
                end;
            21:
                begin
                    Stored.Init();
                    Stored.Id := 7;
                    Stored.Validate("Host Code", 'NOPE');
                end;
            22:
                begin
                    Stored.SetRange(Id, -7);
                    Stored.FindLast();
                end;
            23:
                begin
                    Stored.SetRange(Id, -7);
                    Stored.FindSet();
                end;
            24:
                begin
                    Stored.SetRange(Id, -7);
                    Stored.Find('-');
                end;
            25:
                begin
                    Stored.SetRange(Id, -7);
                    Stored.Find('+');
                end;
            26:
                begin
                    StoredRef.Open(Database::"NBX Stored");
                    StoredRef.Field(1).SetRange(-7);
                    StoredRef.FindFirst();
                end;
            27:
                begin
                    Stored.Init();
                    Stored.Id := 7;
                    Stored.Validate("Day Ref", 999);
                end;
            28:
                Stored.Get(-7);
            29:
                begin
                    Stored.Init();
                    Stored.Find('=');
                end;
            30:
                begin
                    Stored.Init();
                    Stored.Id := 7;
                    Stored.Find('=');
                end;
            31:
                TempStored.Get(-7);
            32:
                begin
                    Stored.Init();
                    Stored.Id := 7;
                    Stored.Validate("Cond Ref", 'NOPE');
                end;
            33:
                Company.Get('NBX NO COMPANY');
            34:
                begin
                    Guarded.Id := -7;
                    Guarded.Delete();
                end;
        end;
        Log.Add('XR');
    end;

    [TryFunction]
    local procedure TryFail()
    begin
        Error('Caught');
    end;

    var
        Log: Codeunit "NBX Log";
        Walker: Codeunit "NBX Walker";
        ExtDay: Decimal;
}

// The hosts of the measured part: ListPlus (measured) and Card (not measured with the extension).
page 51506 "NBX Host"
{
    PageType = ListPlus;
    SourceTable = "NBX Host Row";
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
                field(RefillKind; RefillKind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(RefillKind);
                    end;
                }
            }
            part(Lines; "NBX Part")
            {
                ApplicationArea = All;
            }
        }
    }

    // Review round 5: the host closed by CurrPage.Close() from its own action.
    actions
    {
        area(Processing)
        {
            action(CloseHost)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Walker.HostAsks());
    end;

    var
        Walker: Codeunit "NBX Walker";
        RefillKind: Integer;
}

page 51507 "NBX Card Host"
{
    PageType = Card;
    SourceTable = "NBX Host Row";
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
                field(RefillKind; RefillKind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(RefillKind);
                    end;
                }
            }
            part(Lines; "NBX Part")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(0);
    end;

    var
        RefillKind: Integer;
}

// Two page extensions with OnAfterGetRecord: not measured.
page 51508 "NBX Part Two"
{
    PageType = ListPart;
    SourceTable = "NBX Row";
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
        Walker: Codeunit "NBX Walker";
        Pos: Date;

    procedure Refill(Kind: Integer)
    begin
        Rec.DeleteAll();
        case Kind of
            1:
                CurrPage.Update(true);
            2:
                begin
                    CurrPage.Update(false);
                    CurrPage.Update(false);
                end;
            else
                CurrPage.Update(false);
        end;
    end;
}

pageextension 51509 "NBX Part Two A" extends "NBX Part Two"
{
    trigger OnAfterGetRecord()
    begin
        Log.Add('XA');
    end;

    var
        Log: Codeunit "NBX Log";
}

pageextension 51510 "NBX Part Two B" extends "NBX Part Two"
{
    trigger OnAfterGetRecord()
    begin
        Log.Add('XB');
    end;

    var
        Log: Codeunit "NBX Log";
}

page 51511 "NBX Two Host"
{
    PageType = ListPlus;
    SourceTable = "NBX Host Row";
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
                field(RefillKind; RefillKind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(RefillKind);
                    end;
                }
            }
            part(Lines; "NBX Part Two")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(0);
    end;

    var
        RefillKind: Integer;
}

// An extension with OnAfterGetRecord and OnOpenPage: not measured.
page 51512 "NBX Part Open"
{
    PageType = ListPart;
    SourceTable = "NBX Row";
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
        Walker: Codeunit "NBX Walker";
        Pos: Date;

    procedure Refill(Kind: Integer)
    begin
        Rec.DeleteAll();
        case Kind of
            1:
                CurrPage.Update(true);
            2:
                begin
                    CurrPage.Update(false);
                    CurrPage.Update(false);
                end;
            else
                CurrPage.Update(false);
        end;
    end;
}

pageextension 51513 "NBX Part Open Ext" extends "NBX Part Open"
{
    trigger OnOpenPage()
    begin
        Log.Add('XO');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('XR');
    end;

    var
        Log: Codeunit "NBX Log";
}

page 51514 "NBX Open Host"
{
    PageType = ListPlus;
    SourceTable = "NBX Host Row";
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
                field(RefillKind; RefillKind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(RefillKind);
                    end;
                }
            }
            part(Lines; "NBX Part Open")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(0);
    end;

    var
        RefillKind: Integer;
}

// An extension with OnAfterGetRecord and an action: not measured.
page 51515 "NBX Part Action"
{
    PageType = ListPart;
    SourceTable = "NBX Row";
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
        Walker: Codeunit "NBX Walker";
        Pos: Date;

    procedure Refill(Kind: Integer)
    begin
        Rec.DeleteAll();
        case Kind of
            1:
                CurrPage.Update(true);
            2:
                begin
                    CurrPage.Update(false);
                    CurrPage.Update(false);
                end;
            else
                CurrPage.Update(false);
        end;
    end;
}

pageextension 51516 "NBX Part Action Ext" extends "NBX Part Action"
{
    actions
    {
        addlast(Processing)
        {
            action(ExtAction)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Add('XA');
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('XR');
    end;

    var
        Log: Codeunit "NBX Log";
}

page 51517 "NBX Action Host"
{
    PageType = ListPlus;
    SourceTable = "NBX Host Row";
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
                field(RefillKind; RefillKind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(RefillKind);
                    end;
                }
            }
            part(Lines; "NBX Part Action")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(0);
    end;

    var
        RefillKind: Integer;
}

// An extension with OnAfterGetRecord and a field with OnDrillDown: not measured.
page 51518 "NBX Part Drill"
{
    PageType = ListPart;
    SourceTable = "NBX Row";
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
        Walker: Codeunit "NBX Walker";
        Pos: Date;

    procedure Refill(Kind: Integer)
    begin
        Rec.DeleteAll();
        case Kind of
            1:
                CurrPage.Update(true);
            2:
                begin
                    CurrPage.Update(false);
                    CurrPage.Update(false);
                end;
            else
                CurrPage.Update(false);
        end;
    end;
}

pageextension 51519 "NBX Part Drill Ext" extends "NBX Part Drill"
{
    layout
    {
        addlast(Rows)
        {
            field(ExtDay; ExtDay)
            {
                ApplicationArea = All;
                trigger OnDrillDown()
                begin
                    Log.Add('XD');
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        ExtDay := Rec."Day No.";
        Log.Add('XR');
    end;

    var
        Log: Codeunit "NBX Log";
        ExtDay: Integer;
}

page 51520 "NBX Drill Host"
{
    PageType = ListPlus;
    SourceTable = "NBX Host Row";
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
                field(RefillKind; RefillKind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(RefillKind);
                    end;
                }
            }
            part(Lines; "NBX Part Drill")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(0);
    end;

    var
        RefillKind: Integer;
}

// An extension with OnAfterGetRecord on a part with a subscriber of its OnAfterGetRecordEvent: not measured.
page 51521 "NBX Part Sub"
{
    PageType = ListPart;
    SourceTable = "NBX Row";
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
        Walker: Codeunit "NBX Walker";
        Pos: Date;

    procedure Refill(Kind: Integer)
    begin
        Rec.DeleteAll();
        case Kind of
            1:
                CurrPage.Update(true);
            2:
                begin
                    CurrPage.Update(false);
                    CurrPage.Update(false);
                end;
            else
                CurrPage.Update(false);
        end;
    end;
}

pageextension 51522 "NBX Part Sub Ext" extends "NBX Part Sub"
{
    trigger OnAfterGetRecord()
    begin
        Log.Add('XR');
    end;

    var
        Log: Codeunit "NBX Log";
}

codeunit 51523 "NBX Part Sub Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NBX Part Sub", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure OnAfterGetRecord(var Rec: Record "NBX Row")
    begin
        Log.Add('S');
    end;

    var
        Log: Codeunit "NBX Log";
}

page 51524 "NBX Sub Host"
{
    PageType = ListPlus;
    SourceTable = "NBX Host Row";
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
                field(RefillKind; RefillKind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(RefillKind);
                    end;
                }
            }
            part(Lines; "NBX Part Sub")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(0);
    end;

    var
        RefillKind: Integer;
}

// A page extension that adds OnAfterGetRecord and modifies a control of the part with a property the control does not state.
page 51525 "NBX Part Style"
{
    PageType = ListPart;
    SourceTable = "NBX Row";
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
        Walker: Codeunit "NBX Walker";
        Pos: Date;

    procedure Refill(Kind: Integer)
    begin
        Rec.DeleteAll();
        case Kind of
            1:
                CurrPage.Update(true);
            2:
                begin
                    CurrPage.Update(false);
                    CurrPage.Update(false);
                end;
            else
                CurrPage.Update(false);
        end;
    end;
}

pageextension 51526 "NBX Part Style Ext" extends "NBX Part Style"
{
    layout
    {
        modify("Day No.")
        {
            Style = Strong;
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('XR');
    end;

    var
        Log: Codeunit "NBX Log";
}

page 51527 "NBX Style Host"
{
    PageType = ListPlus;
    SourceTable = "NBX Host Row";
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
                field(RefillKind; RefillKind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(RefillKind);
                    end;
                }
            }
            part(Lines; "NBX Part Style")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(0);
    end;

    var
        RefillKind: Integer;
}

// A page extension that adds OnAfterGetRecord and modifies a control of the part with a property the control states.
page 51528 "NBX Part Area"
{
    PageType = ListPart;
    SourceTable = "NBX Row";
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
        Walker: Codeunit "NBX Walker";
        Pos: Date;

    procedure Refill(Kind: Integer)
    begin
        Rec.DeleteAll();
        case Kind of
            1:
                CurrPage.Update(true);
            2:
                begin
                    CurrPage.Update(false);
                    CurrPage.Update(false);
                end;
            else
                CurrPage.Update(false);
        end;
    end;
}

pageextension 51529 "NBX Part Area Ext" extends "NBX Part Area"
{
    layout
    {
        modify("Day No.")
        {
            ApplicationArea = Basic;
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('XR');
    end;

    var
        Log: Codeunit "NBX Log";
}

page 51533 "NBX Area Host"
{
    PageType = ListPlus;
    SourceTable = "NBX Host Row";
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
                field(RefillKind; RefillKind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(RefillKind);
                    end;
                }
            }
            part(Lines; "NBX Part Area")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(0);
    end;

    var
        RefillKind: Integer;
}

// The stored rows the effect 2 of page extension "NBX Part Reads" writes.
table 51535 "NBX Stored"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; "Day No."; Integer) { }
        field(3; "Host Code"; Code[10]) { TableRelation = "NBX Host Row"; }
        field(4; "Day Ref"; Integer) { TableRelation = "NBX Stored"."Day No."; }
        field(5; "Cond Ref"; Code[10]) { TableRelation = if (Id = const(7)) "NBX Host Row"; }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// Left empty; its OnDelete trigger makes it a table unlike the cells' (effect 34, review round 10).
table 51555 "NBX Guarded"
{
    fields
    {
        field(1; Id; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnDelete()
    begin
    end;
}

// Run by the extension's OnAfterGetRecord (effects 8 and 11).
report 51552 "NBX Effect Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    begin
        Log.Add('P');
    end;

    var
        Log: Codeunit "NBX Log";
}

// Run by the extension's OnAfterGetRecord (effect 12): a report that renders, by an RDLC layout.
report 51554 "NBX Rdlc Report"
{
    UseRequestPage = false;
    DefaultRenderingLayout = NbxRdlc;

    dataset
    {
        dataitem(NbxRow; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = filter(1 .. 1));
            column(NbxNum; Number) { }
        }
    }

    rendering
    {
        layout(NbxRdlc)
        {
            Type = RDLC;
            LayoutFile = './src/NbxRdlc.rdlc';
        }
    }

    trigger OnPreReport()
    begin
        Log.Add('PR');
    end;

    var
        Log: Codeunit "NBX Log";
}
