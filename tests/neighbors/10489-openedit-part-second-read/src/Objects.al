// The shape of corpus PR 2007 OpenEdit_Open_PartReadsTwice (al-runner issue 10489): a ListPlus host whose OnAfterGetRecord
// calls a procedure of its ListPart that empties the part's temporary table and asks CurrPage.Update(false). The part serves
// one row per day over days 1 to 60 from OnFindRecord and OnNextRecord, the first read on day 30. Log: U the procedure,
// F(<which>)=<Y|N>:<day>, N(<steps>)=<moved>:<day>, R<day> the part's OnAfterGetRecord, PC its OnAfterGetCurrRecord.
table 51450 "NB10489 Row"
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

table 51451 "NB10489 Host"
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

codeunit 51452 "NB10489 Walker"
{
    SingleInstance = true;

    var
        Entries: Text;
        Updates: Integer;
        Saves: Boolean;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;

    procedure SetAsk(NewUpdates: Integer; NewSaves: Boolean)
    begin
        Updates := NewUpdates;
        Saves := NewSaves;
    end;

    procedure AskedUpdates(): Integer
    begin
        exit(Updates);
    end;

    procedure AskedSaves(): Boolean
    begin
        exit(Saves);
    end;

    procedure DayNo(Day: Date): Integer
    begin
        exit(Day - DMY2Date(1, 1, 2030) + 1);
    end;

    local procedure DayOf(No: Integer): Date
    begin
        exit(DMY2Date(1, 1, 2030) + No - 1);
    end;

    procedure Find(var Row: Record "NB10489 Row" temporary; var Pos: Date; Which: Text): Boolean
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

    procedure Next(var Row: Record "NB10489 Row" temporary; var Pos: Date; Steps: Integer): Integer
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

    local procedure Fill(var Row: Record "NB10489 Row" temporary; Day: Date)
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

page 51453 "NB10489 Part"
{
    PageType = ListPart;
    SourceTable = "NB10489 Row";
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

    procedure Ask()
    var
        i: Integer;
    begin
        Walker.Add('U');
        Rec.DeleteAll();
        for i := 1 to Walker.AskedUpdates() do
            CurrPage.Update(Walker.AskedSaves());
    end;
}

page 51454 "NB10489 Curr Part"
{
    PageType = ListPart;
    SourceTable = "NB10489 Row";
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

    procedure Ask()
    var
        i: Integer;
    begin
        Walker.Add('U');
        Rec.DeleteAll();
        for i := 1 to Walker.AskedUpdates() do
            CurrPage.Update(Walker.AskedSaves());
    end;
}

// The measured host.
page 51455 "NB10489 Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask();
    end;
}

// A Card host.
page 51456 "NB10489 Card Host"
{
    PageType = Card;
    SourceTable = "NB10489 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask();
    end;
}

// A host with OnAfterGetCurrRecord (corpus PR 2007 OpenEdit_CurrHost_Open_PartReadsOnce reads once).
page 51457 "NB10489 Curr Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask();
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;
}

// A host with a second part.
page 51458 "NB10489 Two Part Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Part") { ApplicationArea = All; }
            part(Other; "NB10489 Curr Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask();
    end;
}

// A host with an OnOpenPage trigger.
page 51459 "NB10489 Open Page Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask();
    end;

    trigger OnOpenPage()
    begin
    end;
}

// A host whose part has OnAfterGetCurrRecord.
page 51460 "NB10489 Curr Part Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Host";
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
        CurrPage.Lines.Page.Ask();
    end;
}

// A plain part over the same temporary table: OnOpenPage inserts days 1 to 30, no OnFindRecord or OnNextRecord.
page 51462 "NB10489 Plain Part"
{
    PageType = ListPart;
    SourceTable = "NB10489 Row";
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
        for No := 1 to 30 do begin
            Rec.Init();
            Rec.Day := DMY2Date(1, 1, 2030) + No - 1;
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

    procedure Ask()
    var
        i: Integer;
    begin
        Walker.Add('U');
        for i := 1 to Walker.AskedUpdates() do
            CurrPage.Update(Walker.AskedSaves());
    end;
}

// The ListPlus host of the plain part.
page 51463 "NB10489 Plain Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Host";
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
        CurrPage.Lines.Page.Ask();
    end;
}

// The plain part on a Card host.
page 51464 "NB10489 Plain Card Host"
{
    PageType = Card;
    SourceTable = "NB10489 Host";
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
        CurrPage.Lines.Page.Ask();
    end;
}

// The find part with an OnOpenPage of its own, empty (review of runner PR 10509, H1; probe PR 2071 OpenEdit_ListPlus_PartEmptyOnOpenPage).
page 51465 "NB10489 Open Page Part"
{
    PageType = ListPart;
    SourceTable = "NB10489 Row";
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

    procedure Ask()
    var
        i: Integer;
    begin
        Walker.Add('U');
        Rec.DeleteAll();
        for i := 1 to Walker.AskedUpdates() do
            CurrPage.Update(Walker.AskedSaves());
    end;
}

// Its ListPlus host.
page 51466 "NB10489 Open Page Part Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Open Page Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask();
    end;
}

// The host asks its own CurrPage.Update(false) after the part's (review of runner PR 10509, H2; probe PR 2071 OpenEdit_HostOwnUpdateAfterPart): refused.
page 51467 "NB10489 Self After Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask();
        CurrPage.Update(false);
    end;
}

// The host asks its own CurrPage.Update(false) before the part's.
page 51468 "NB10489 Self Before Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Update(false);
        CurrPage.Lines.Page.Ask();
    end;
}

// The plain part whose OnOpenPage leaves Rec on day 2 (review of runner PR 10509, H1): no cell measures it.
page 51469 "NB10489 Plain Day Two Part"
{
    PageType = ListPart;
    SourceTable = "NB10489 Row";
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
        for No := 1 to 30 do begin
            Rec.Init();
            Rec.Day := DMY2Date(1, 1, 2030) + No - 1;
            Rec."Day No." := No;
            Rec.Insert();
        end;
        Rec.Get(DMY2Date(2, 1, 2030));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."Day No."));
    end;

    var
        Walker: Codeunit "NB10489 Walker";

    procedure Ask()
    var
        i: Integer;
    begin
        Walker.Add('U');
        for i := 1 to Walker.AskedUpdates() do
            CurrPage.Update(Walker.AskedSaves());
    end;
}

// Its ListPlus host.
page 51470 "NB10489 Plain Day Two Host"
{
    PageType = ListPlus;
    SourceTable = "NB10489 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB10489 Plain Day Two Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask();
    end;
}
