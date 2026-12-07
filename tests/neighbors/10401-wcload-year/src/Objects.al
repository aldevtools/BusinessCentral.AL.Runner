// The shape of al-runner issue 10401 (corpus PR 2007, pages/parts/PartRefillFromHostVariable.al) and the shapes next to it:
// a ListPlus host whose page-variable control's OnValidate calls a procedure of its ListPart that empties the part's temporary
// table, takes a new period length and calls CurrPage.Update(false); the part serves one row per period from OnFindRecord and
// OnNextRecord. Log: U(<length>) for the procedure, F(<which>)=<Y|N>:<day>, N(<steps>)=<moved>:<day>, R<day>.

table 51400 "NB10401 Row"
{
    fields
    {
        field(1; Day; Date) { }
        field(2; "Day No."; Integer) { }
    }
    keys { key(PK; Day) { Clustered = true; } }
}

table 51401 "NB10401 Host"
{
    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Len; Integer) { }
    }
    keys { key(PK; Code) { Clustered = true; } }
}

codeunit 51402 "NB10401 Walker"
{
    SingleInstance = true;

    var
        Log: Text;
        LastDayNo: Integer;
        StartDayNo: Integer;
        NoForward: Boolean;
        NoRows: Boolean;

    procedure SetDays(NewLastDayNo: Integer; NewStartDayNo: Integer)
    begin
        LastDayNo := NewLastDayNo;
        StartDayNo := NewStartDayNo;
        NoForward := false;
        NoRows := false;
        Log := '';
    end;

    // OnFindRecord('=>') finds nothing from here on.
    procedure SetNoForward()
    begin
        NoForward := true;
    end;

    // OnFindRecord finds nothing from here on.
    procedure SetNoRows()
    begin
        NoRows := true;
    end;

    procedure Take() Result: Text
    begin
        Result := Log;
        Log := '';
    end;

    procedure Add(Entry: Text)
    begin
        Log += Entry + ';';
    end;

    local procedure DayNo(Day: Date): Integer
    begin
        if Day = 0D then
            exit(0);
        exit(Day - 20291231D);
    end;

    local procedure DayOf(No: Integer): Date
    begin
        exit(20291231D + No);
    end;

    local procedure Len(Length: Integer): Integer
    begin
        if Length < 1 then
            exit(1);
        exit(Length);
    end;

    local procedure IsStart(No: Integer; Length: Integer): Boolean
    begin
        exit((No - 1) mod Len(Length) = 0);
    end;

    procedure Find(var Row: Record "NB10401 Row" temporary; var Pos: Date; Length: Integer; Which: Text): Boolean
    var
        No: Integer;
        Found: Boolean;
        i: Integer;
        Target: Integer;
    begin
        No := DayNo(Pos);
        if Pos = 0D then
            No := StartDayNo;
        for i := 1 to StrLen(Which) do
            if (not Found) and (not NoRows) then
                case Which[i] of
                    '=':
                        if IsStart(No, Length) then begin
                            Target := No;
                            Found := true;
                        end;
                    '>':
                        if not NoForward then begin
                            Target := No + Len(Length) - ((No - 1) mod Len(Length));
                            Found := Target <= LastDayNo;
                        end;
                    '<':
                        begin
                            Target := No - ((No - 1) mod Len(Length));
                            if IsStart(No, Length) then
                                Target := No - Len(Length);
                            Found := Target >= 1;
                        end;
                    '-':
                        begin
                            Target := 1;
                            Found := true;
                        end;
                end;
        if Found then begin
            Pos := DayOf(Target);
            Fill(Row, Pos);
        end;
        Add('F(' + Which + ')=' + Format(Found) + ':' + Format(DayNo(Pos)));
        exit(Found);
    end;

    procedure Next(var Row: Record "NB10401 Row" temporary; var Pos: Date; Length: Integer; Steps: Integer) Result: Integer
    var
        No: Integer;
        Target: Integer;
    begin
        No := DayNo(Pos);
        Target := No + Steps * Len(Length);
        if Target > LastDayNo then
            Target := No + ((LastDayNo - No) div Len(Length)) * Len(Length);
        if Target < 1 then
            Target := No - ((No - 1) div Len(Length)) * Len(Length);
        Result := (Target - No) div Len(Length);
        if Result <> 0 then begin
            Pos := DayOf(Target);
            Fill(Row, Pos);
        end;
        Add('N(' + Format(Steps) + ')=' + Format(Result) + ':' + Format(DayNo(Pos)));
    end;

    procedure Read(var Row: Record "NB10401 Row" temporary; var Pos: Date)
    begin
        Pos := Row.Day;
        Add('R' + Format(Row."Day No."));
    end;

    local procedure Fill(var Row: Record "NB10401 Row" temporary; Day: Date)
    begin
        if not Row.Get(Day) then begin
            Row.Init();
            Row.Day := Day;
            Row."Day No." := Day - 20291231D;
            Row.Insert();
        end;
    end;
}

// The measured part.
page 51403 "NB10401 Part"
{
    PageType = ListPart;
    SourceTable = "NB10401 Row";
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
        exit(Walker.Find(Rec, Pos, Length, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Length, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    var
        Walker: Codeunit "NB10401 Walker";
        Pos: Date;
        Length: Integer;

    procedure SetLength(NewLength: Integer; Save: Boolean; Updates: Integer)
    var
        i: Integer;
    begin
        Walker.Add('U(' + Format(NewLength) + ')');
        Rec.DeleteAll();
        Length := NewLength;
        for i := 1 to Updates do
            CurrPage.Update(Save);
    end;

    // CurrPage.Update(true), then CurrPage.Update(false).
    procedure SetLengthMixed(NewLength: Integer)
    begin
        Walker.Add('U(' + Format(NewLength) + ')');
        Rec.DeleteAll();
        Length := NewLength;
        CurrPage.Update(true);
        CurrPage.Update(false);
    end;
}

// The part above with OnAfterGetCurrRecord: another shape, main's path.
page 51404 "NB10401 Curr Part"
{
    PageType = ListPart;
    SourceTable = "NB10401 Row";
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
        exit(Walker.Find(Rec, Pos, Length, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Length, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Walker.Add('C');
    end;

    var
        Walker: Codeunit "NB10401 Walker";
        Pos: Date;
        Length: Integer;

    procedure SetLength(NewLength: Integer; Save: Boolean; Updates: Integer)
    var
        i: Integer;
    begin
        Walker.Add('U(' + Format(NewLength) + ')');
        Rec.DeleteAll();
        Length := NewLength;
        for i := 1 to Updates do
            CurrPage.Update(Save);
    end;
}

// The measured host: the part, a variable control per Update shape, and a field control.
page 51405 "NB10401 Host"
{
    PageType = ListPlus;
    SourceTable = "NB10401 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
                field(Length; Length)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.SetLength(Length, false, 1);
                    end;
                }
                field(SavedLength; Length)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.SetLength(Length, true, 1);
                    end;
                }
                field(TwiceLength; Length)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.SetLength(Length, false, 2);
                    end;
                }
                field(ThriceLength; Length)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.SetLength(Length, false, 3);
                    end;
                }
                field(MixedLength; Length)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.SetLengthMixed(Length);
                    end;
                }
                field(Len; Rec.Len)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.SetLength(Rec.Len, false, 1);
                    end;
                }
            }
            part(Lines; "NB10401 Part")
            {
                ApplicationArea = All;
            }
        }
    }

    var
        Length: Integer;
}

// The same host as a Card.
page 51406 "NB10401 Card Host"
{
    PageType = Card;
    SourceTable = "NB10401 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
                field(Length; Length)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.SetLength(Length, false, 1);
                    end;
                }
            }
            part(Lines; "NB10401 Part")
            {
                ApplicationArea = All;
            }
        }
    }

    var
        Length: Integer;
}

// The measured host over the part with OnAfterGetCurrRecord.
page 51407 "NB10401 Curr Host"
{
    PageType = ListPlus;
    SourceTable = "NB10401 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
                field(Length; Length)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.SetLength(Length, false, 1);
                    end;
                }
            }
            part(Lines; "NB10401 Curr Part")
            {
                ApplicationArea = All;
            }
        }
    }

    var
        Length: Integer;
}

// The measured host with OnQueryClosePage.
page 51408 "NB10401 Query Host"
{
    PageType = ListPlus;
    SourceTable = "NB10401 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
                field(Length; Length)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.SetLength(Length, false, 1);
                    end;
                }
            }
            part(Lines; "NB10401 Part")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(true);
    end;

    var
        Length: Integer;
}

// The measured host with a second part over the same page: the control's OnValidate asks both parts' Update.
page 51409 "NB10401 Two Ask Host"
{
    PageType = ListPlus;
    SourceTable = "NB10401 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
                field(Length; Length)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.SetLength(Length, false, 1);
                        CurrPage.Others.Page.SetLength(Length, false, 1);
                    end;
                }
            }
            part(Lines; "NB10401 Part")
            {
                ApplicationArea = All;
            }
            part(Others; "NB10401 Part")
            {
                ApplicationArea = All;
            }
        }
    }

    var
        Length: Integer;
}
