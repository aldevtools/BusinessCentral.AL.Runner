// The objects of the cells of al-runner issue 10489 (part_open_pins.rs), copied from the probes with their names changed,
// and the objects one fact away from them (review of runner PR 10509, round 2).

// The part's table, a copy of testpage/PnF06FindListMoves.al table 89310.
table 51450 "NB10489 Day Row"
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

// The host's table, a copy of table 89311.
table 51451 "NB10489 Day Host"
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

// Copies of probe PR 2050 (pages/parts/PartOpenReadsTwiceShapes.al): the walker and log,
codeunit 51452 "NB10489 Walker"
{
    // SingleInstance: the parts and the test share the log and the settings a test makes. The position stays in the part's
    // own variable.
    SingleInstance = true;

    var
        Entries: Text;
        Updates: Integer;
        Saves: Boolean;
        KeepRows: Boolean;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;

    // The part's procedure calls CurrPage.Update(NewSaves) NewUpdates times and empties its rows unless NewKeepRows.
    procedure SetAsk(NewUpdates: Integer; NewSaves: Boolean; NewKeepRows: Boolean)
    begin
        Updates := NewUpdates;
        Saves := NewSaves;
        KeepRows := NewKeepRows;
    end;

    procedure AskedUpdates(): Integer
    begin
        exit(Updates);
    end;

    procedure AskedSaves(): Boolean
    begin
        exit(Saves);
    end;

    procedure KeepsRows(): Boolean
    begin
        exit(KeepRows);
    end;

    procedure DayNo(Day: Date): Integer
    begin
        exit(Day - DMY2Date(1, 1, 2030) + 1);
    end;

    procedure DayOf(No: Integer): Date
    begin
        exit(DMY2Date(1, 1, 2030) + No - 1);
    end;

    procedure Find(var Row: Record "NB10489 Day Row" temporary; var Pos: Date; Which: Text): Boolean
    var
        i: Integer;
        No: Integer;
        Found: Boolean;
    begin
        if Pos = 0D then
            Pos := DayOf(30);
        No := DayNo(Pos);
        for i := 1 to StrLen(Which) do
            if not Found then
                case Which[i] of
                    '=':
                        Found := (No >= 1) and (No <= 60);
                    '>':
                        if No < 60 then begin
                            No += 1;
                            Found := true;
                        end;
                    '<':
                        if No > 1 then begin
                            No -= 1;
                            Found := true;
                        end;
                    '-':
                        begin
                            No := 1;
                            Found := true;
                        end;
                    '+':
                        begin
                            No := 60;
                            Found := true;
                        end;
                end;
        if Found then begin
            Pos := DayOf(No);
            Fill(Row, Pos);
        end;
        Add('F(' + Which + ')=' + YesNo(Found) + ':' + Format(DayNo(Pos)));
        exit(Found);
    end;

    procedure Next(var Row: Record "NB10489 Day Row" temporary; var Pos: Date; Steps: Integer): Integer
    var
        No: Integer;
        Target: Integer;
    begin
        Pos := Row.Day;
        No := DayNo(Pos);
        Target := No + Steps;
        if Target < 1 then
            Target := 1;
        if Target > 60 then
            Target := 60;
        if Target <> No then begin
            Pos := DayOf(Target);
            Fill(Row, Pos);
        end;
        Add('N(' + Format(Steps) + ')=' + Format(Target - No) + ':' + Format(DayNo(Pos)));
        exit(Target - No);
    end;

    local procedure Fill(var Row: Record "NB10489 Day Row" temporary; Day: Date)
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

// the find part,
page 51453 "NB10489 Find Part"
{
    PageType = ListPart;
    SourceTable = "NB10489 Day Row";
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
        Pos := Rec.Day;
        Walker.Add('R' + Format(Walker.DayNo(Rec.Day)));
    end;

    var
        Walker: Codeunit "NB10489 Walker";
        Pos: Date;

    procedure Ask(Who: Text)
    var
        i: Integer;
    begin
        Walker.Add('U(' + Who + ')');
        if not Walker.KeepsRows() then
            Rec.DeleteAll();
        for i := 1 to Walker.AskedUpdates() do
            CurrPage.Update(Walker.AskedSaves());
    end;
}

// the plain part,
page 51454 "NB10489 Plain Part"
{
    PageType = ListPart;
    SourceTable = "NB10489 Day Row";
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

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 60 do begin
            Rec.Init();
            Rec.Day := Walker.DayOf(No);
            Rec."Day No." := No;
            Rec.Insert();
        end;
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."Day No."));
    end;

    var
        Walker: Codeunit "NB10489 Walker";

    procedure Ask(Who: Text)
    var
        i: Integer;
    begin
        Walker.Add('U(' + Who + ')');
        for i := 1 to Walker.AskedUpdates() do
            CurrPage.Update(Walker.AskedSaves());
    end;
}

// the ListPlus host,
page 51455 "NB10489 List Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Find Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// the Card host,
page 51456 "NB10489 Card Host"
{
    PageType = Card;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Find Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// the host that asks from its OnOpenPage (review of runner PR 10509, round 2, MED 1),
page 51457 "NB10489 Open Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Find Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Ask('O');
    end;
}

// the plain part's host.
page 51458 "NB10489 Plain Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Plain Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// Copies of probe PR 2071 (pages/parts/PartOpenReadsTwiceOpenPage.al): the once-flag,
codeunit 51459 "NB10489 Once"
{
    SingleInstance = true;

    var
        Asked: Boolean;

    procedure Reset()
    begin
        Asked := false;
    end;

    procedure First(): Boolean
    begin
        if Asked then
            exit(false);
        Asked := true;
        exit(true);
    end;
}

// the find part with an empty OnOpenPage,
page 51460 "NB10489 Empty Part"
{
    PageType = ListPart;
    SourceTable = "NB10489 Day Row";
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

    trigger OnOpenPage()
    begin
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
        Pos := Rec.Day;
        Walker.Add('R' + Format(Walker.DayNo(Rec.Day)));
    end;

    var
        Walker: Codeunit "NB10489 Walker";
        Pos: Date;

    procedure Ask(Who: Text)
    begin
        Walker.Add('U(' + Who + ')');
        Rec.DeleteAll();
        CurrPage.Update(false);
    end;
}

// its host,
page 51461 "NB10489 Empty Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Empty Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// the host that asks its own Update after the part's procedure,
page 51462 "NB10489 Own After Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Find Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Walker.Add('H');
        CurrPage.Lines.Page.Ask('G');
        if Once.First() then begin
            Walker.Add('HU');
            CurrPage.Update(false);
        end;
    end;

    var
        Walker: Codeunit "NB10489 Walker";
        Once: Codeunit "NB10489 Once";
}

// and before it;
page 51463 "NB10489 Own Before Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Find Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Walker.Add('H');
        if Once.First() then begin
            Walker.Add('HU');
            CurrPage.Update(false);
        end;
        CurrPage.Lines.Page.Ask('G');
    end;

    var
        Walker: Codeunit "NB10489 Walker";
        Once: Codeunit "NB10489 Once";
}

// the find part whose OnOpenPage ends with FindFirst (round 2, H1),
page 51464 "NB10489 First Part"
{
    PageType = ListPart;
    SourceTable = "NB10489 Day Row";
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

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 28 to 32 do begin
            Rec.Init();
            Rec.Day := Walker.DayOf(No);
            Rec."Day No." := No;
            Rec.Insert();
        end;
        Rec.FindFirst();
        Walker.Add('O' + Format(Walker.DayNo(Rec.Day)));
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
        Pos := Rec.Day;
        Walker.Add('R' + Format(Walker.DayNo(Rec.Day)));
    end;

    var
        Walker: Codeunit "NB10489 Walker";
        Pos: Date;

    procedure Ask(Who: Text)
    begin
        Walker.Add('U(' + Who + ')');
        Rec.DeleteAll();
        CurrPage.Update(false);
    end;
}

// its ListPlus host,
page 51465 "NB10489 First Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 First Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// its Card host,
page 51466 "NB10489 First Card Host"
{
    PageType = Card;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 First Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// the find part whose OnOpenPage ends with Get on day 29,
page 51467 "NB10489 Get Part"
{
    PageType = ListPart;
    SourceTable = "NB10489 Day Row";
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

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 28 to 32 do begin
            Rec.Init();
            Rec.Day := Walker.DayOf(No);
            Rec."Day No." := No;
            Rec.Insert();
        end;
        Rec.Get(Walker.DayOf(29));
        Walker.Add('O' + Format(Walker.DayNo(Rec.Day)));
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
        Pos := Rec.Day;
        Walker.Add('R' + Format(Walker.DayNo(Rec.Day)));
    end;

    var
        Walker: Codeunit "NB10489 Walker";
        Pos: Date;

    procedure Ask(Who: Text)
    begin
        Walker.Add('U(' + Who + ')');
        Rec.DeleteAll();
        CurrPage.Update(false);
    end;
}

// its Card host.
page 51468 "NB10489 Get Card Host"
{
    PageType = Card;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Get Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// Copies of corpus PR 2007 (pages/parts/PartRefillFromHostVariable.al): the period walker,
codeunit 51469 "NB10489 Period Walker"
{
    // SingleInstance: the part and the test share the range a test sets with SetDays and the log. The position and the length
    // stay in the part's own variables.
    SingleInstance = true;

    var
        Entries: Text;
        LastDayNo: Integer;
        StartDayNo: Integer;
        KeepRows: Boolean;
        NoForward: Boolean;
        NoRows: Boolean;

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

    procedure SetDays(NewLastDayNo: Integer; NewStartDayNo: Integer)
    begin
        LastDayNo := NewLastDayNo;
        StartDayNo := NewStartDayNo;
        KeepRows := false;
        NoForward := false;
        NoRows := false;
    end;

    // OnFindRecord's '>' finds nothing until SetDays runs again.
    procedure SetNoForward()
    begin
        NoForward := true;
    end;

    // OnFindRecord finds nothing until SetDays runs again.
    procedure SetNoRows()
    begin
        NoRows := true;
    end;

    // The part's procedure leaves the rows of its temporary table as they are (no DeleteAll) until SetDays runs again.
    procedure SetKeepRows()
    begin
        KeepRows := true;
    end;

    procedure KeepsRows(): Boolean
    begin
        exit(KeepRows);
    end;

    procedure DayNo(Day: Date): Integer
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
        exit((No >= 1) and (No <= LastDayNo) and ((No - 1) mod Len(Length) = 0));
    end;

    // The start of the period that holds day No.
    local procedure StartOf(No: Integer; Length: Integer): Integer
    begin
        exit(No - ((No - 1) mod Len(Length)));
    end;

    local procedure LastStart(Length: Integer): Integer
    begin
        exit(StartOf(LastDayNo, Length));
    end;

    procedure Find(var Row: Record "NB10489 Day Row" temporary; var Pos: Date; Length: Integer; Which: Text): Boolean
    var
        i: Integer;
        No: Integer;
        Found: Boolean;
    begin
        if Pos = 0D then
            Pos := DayOf(StartDayNo);
        No := DayNo(Pos);
        for i := 1 to StrLen(Which) do
            if (not Found) and (not NoRows) then
                case Which[i] of
                    '=':
                        Found := IsStart(No, Length);
                    '>':
                        if (not NoForward) and (StartOf(No, Length) + Len(Length) <= LastStart(Length)) then begin
                            No := StartOf(No, Length) + Len(Length);
                            Found := true;
                        end;
                    '<':
                        if IsStart(No, Length) and (No > 1) then begin
                            No := No - Len(Length);
                            Found := true;
                        end else
                            if (not IsStart(No, Length)) and (StartOf(No, Length) >= 1) then begin
                                No := StartOf(No, Length);
                                Found := true;
                            end;
                    '-':
                        begin
                            No := 1;
                            Found := true;
                        end;
                    '+':
                        begin
                            No := LastStart(Length);
                            Found := true;
                        end;
                end;
        if Found then begin
            Pos := DayOf(No);
            Fill(Row, Pos);
        end;
        Add('F(' + Which + ')=' + YesNo(Found) + ':' + Format(DayNo(Pos)));
        exit(Found);
    end;

    procedure Next(var Row: Record "NB10489 Day Row" temporary; var Pos: Date; Length: Integer; Steps: Integer): Integer
    var
        No: Integer;
        Target: Integer;
        Result: Integer;
    begin
        if Row.Day <> Pos then
            Pos := Row.Day;
        No := DayNo(Pos);
        Target := No + Steps * Len(Length);
        if Target < 1 then
            Target := 1;
        if Target > LastStart(Length) then
            Target := LastStart(Length);
        Result := (Target - No) div Len(Length);
        if Result <> 0 then begin
            Pos := DayOf(Target);
            Fill(Row, Pos);
        end;
        Add('N(' + Format(Steps) + ')=' + Format(Result) + ':' + Format(DayNo(Pos)));
        exit(Result);
    end;

    procedure Read(var Row: Record "NB10489 Day Row" temporary; var Pos: Date)
    begin
        Pos := Row.Day;
        Add('R' + Format(DayNo(Row.Day)));
    end;

    procedure LogRefill(Who: Text; Length: Integer; Pos: Date)
    begin
        Add('U(' + Who + '/' + Format(Length) + '):' + Format(DayNo(Pos)));
    end;

    local procedure Fill(var Row: Record "NB10489 Day Row" temporary; Day: Date)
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

// the period part,
page 51470 "NB10489 Period Part"
{
    PageType = ListPart;
    SourceTable = "NB10489 Day Row";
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
        Walker: Codeunit "NB10489 Period Walker";
        Pos: Date;
        Length: Integer;

    procedure SetLength(Who: Text; NewLength: Integer)
    begin
        SetLengthBy(Who, NewLength, false, 1);
    end;

    // The procedure with CurrPage.Update(Save) asked Updates times.
    procedure SetLengthBy(Who: Text; NewLength: Integer; Save: Boolean; Updates: Integer)
    var
        i: Integer;
    begin
        Walker.LogRefill(Who, NewLength, Pos);
        if not Walker.KeepsRows() then
            Rec.DeleteAll();
        Length := NewLength;
        for i := 1 to Updates do
            CurrPage.Update(Save);
    end;
}

// its ListPlus host.
page 51471 "NB10489 Period Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Day Host";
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
                        CurrPage.Lines.Page.SetLength('V', Length);
                    end;
                }
                // The same procedure with CurrPage.Update(true), and with two CurrPage.Update(false).
                field(SavedLength; Length)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.SetLengthBy('S', Length, true, 1);
                    end;
                }
                field(TwiceLength; Length)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.SetLengthBy('T', Length, false, 2);
                    end;
                }
                // A variable control without code.
                field(Other; Other) { ApplicationArea = All; }
            }
            part(Lines; "NB10489 Period Part")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.SetLength('G', Length);
    end;

    var
        Length: Integer;
        Other: Integer;
}

// Review of runner PR 10509, round 2, H2: the find part whose OnOpenPage sorts its rows descending; no cell measures it.
page 51472 "NB10489 Key Part"
{
    PageType = ListPart;
    SourceTable = "NB10489 Day Row";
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

    trigger OnOpenPage()
    begin
        Rec.SetCurrentKey(Day);
        Rec.Ascending(false);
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
        Pos := Rec.Day;
        Walker.Add('R' + Format(Walker.DayNo(Rec.Day)));
    end;

    var
        Walker: Codeunit "NB10489 Walker";
        Pos: Date;

    procedure Ask(Who: Text)
    var
        i: Integer;
    begin
        Walker.Add('U(' + Who + ')');
        if not Walker.KeepsRows() then
            Rec.DeleteAll();
        for i := 1 to Walker.AskedUpdates() do
            CurrPage.Update(Walker.AskedSaves());
    end;
}

// Its host.
page 51473 "NB10489 Key Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Key Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// H2: the find part whose procedure puts day 30 back into its emptied rows before it asks the Update; no cell measures it.
page 51474 "NB10489 Replace Part"
{
    PageType = ListPart;
    SourceTable = "NB10489 Day Row";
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
        Pos := Rec.Day;
        Walker.Add('R' + Format(Walker.DayNo(Rec.Day)));
    end;

    var
        Walker: Codeunit "NB10489 Walker";
        Pos: Date;

    procedure Ask(Who: Text)
    var
        i: Integer;
    begin
        Walker.Add('U(' + Who + ')');
        if not Walker.KeepsRows() then
            Rec.DeleteAll();
        Rec.Init();
        Rec.Day := Walker.DayOf(30);
        Rec."Day No." := 30;
        Rec.Insert();
        for i := 1 to Walker.AskedUpdates() do
            CurrPage.Update(Walker.AskedSaves());
    end;
}

// Its host.
page 51475 "NB10489 Replace Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Replace Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// H2: the plain part whose OnOpenPage sorts its rows descending before FindFirst; no cell measures it.
page 51476 "NB10489 Desc Plain Part"
{
    PageType = ListPart;
    SourceTable = "NB10489 Day Row";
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

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 60 do begin
            Rec.Init();
            Rec.Day := Walker.DayOf(No);
            Rec."Day No." := No;
            Rec.Insert();
        end;
        Rec.Ascending(false);
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."Day No."));
    end;

    var
        Walker: Codeunit "NB10489 Walker";

    procedure Ask(Who: Text)
    var
        i: Integer;
    begin
        Walker.Add('U(' + Who + ')');
        for i := 1 to Walker.AskedUpdates() do
            CurrPage.Update(Walker.AskedSaves());
    end;
}

// Its host.
page 51477 "NB10489 Desc Plain Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Desc Plain Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// H3: the ListPlus host whose part control has a SubPageView and no SubPageLink; no cell measures it.
page 51478 "NB10489 View Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Find Part") { ApplicationArea = All; SubPageView = where("Day No." = filter(1 .. 60)); }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// H4: the host that asks its own Update(true) after the part's procedure; no cell measures it.
page 51479 "NB10489 Own True Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Find Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Walker.Add('H');
        CurrPage.Lines.Page.Ask('G');
        if Once.First() then begin
            Walker.Add('HU');
            CurrPage.Update(true);
        end;
    end;

    var
        Walker: Codeunit "NB10489 Walker";
        Once: Codeunit "NB10489 Once";
}

// H4: the same host as a Card, opened with OpenView; no cell measures it.
page 51480 "NB10489 Own Card Host"
{
    PageType = Card;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Find Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Walker.Add('H');
        CurrPage.Lines.Page.Ask('G');
        if Once.First() then begin
            Walker.Add('HU');
            CurrPage.Update(false);
        end;
    end;

    var
        Walker: Codeunit "NB10489 Walker";
        Once: Codeunit "NB10489 Once";
}


// One-fact flips of the measured cells that keep main's single read (review of runner PR 10509, rounds 1 and 2): a host or
// part trigger no cell has, a second part, a plain part on a Card host or ending with Get.

page 51483 "NB10489 Curr Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Find Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;
}

page 51484 "NB10489 Open Page Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Find Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;

    trigger OnOpenPage()
    begin
    end;
}

page 51485 "NB10489 Curr Part"
{
    PageType = ListPart;
    SourceTable = "NB10489 Day Row";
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
        Pos := Rec.Day;
        Walker.Add('R' + Format(Walker.DayNo(Rec.Day)));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Walker.Add('PC');
    end;

    var
        Walker: Codeunit "NB10489 Walker";
        Pos: Date;

    procedure Ask(Who: Text)
    var
        i: Integer;
    begin
        Walker.Add('U(' + Who + ')');
        if not Walker.KeepsRows() then
            Rec.DeleteAll();
        for i := 1 to Walker.AskedUpdates() do
            CurrPage.Update(Walker.AskedSaves());
    end;
}

page 51486 "NB10489 Two Part Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Find Part") { ApplicationArea = All; }
            part(Other; "NB10489 Curr Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

page 51487 "NB10489 Curr Part Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Curr Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

page 51488 "NB10489 Plain Card Host"
{
    PageType = Card;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Plain Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

page 51489 "NB10489 Plain Get Part"
{
    PageType = ListPart;
    SourceTable = "NB10489 Day Row";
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

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 60 do begin
            Rec.Init();
            Rec.Day := Walker.DayOf(No);
            Rec."Day No." := No;
            Rec.Insert();
        end;
        Rec.Get(Walker.DayOf(2));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."Day No."));
    end;

    var
        Walker: Codeunit "NB10489 Walker";

    procedure Ask(Who: Text)
    var
        i: Integer;
    begin
        Walker.Add('U(' + Who + ')');
        for i := 1 to Walker.AskedUpdates() do
            CurrPage.Update(Walker.AskedSaves());
    end;
}

page 51490 "NB10489 Plain Get Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Plain Get Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}
