table 70500 "NB KR Row"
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

table 70501 "NB KR Host Row"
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

codeunit 70502 "NB KR Walker"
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

    procedure Find(var Row: Record "NB KR Row" temporary; var Pos: Date; Which: Text): Boolean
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

    procedure Next(var Row: Record "NB KR Row" temporary; var Pos: Date; Steps: Integer): Integer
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

    local procedure Fill(var Row: Record "NB KR Row" temporary; Day: Date)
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

page 70503 "NB KR Part"
{
    PageType = ListPart;
    SourceTable = "NB KR Row";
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
        Walker: Codeunit "NB KR Walker";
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

page 70504 "NB KR Card"
{
    PageType = Card;
    SourceTable = "NB KR Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB KR Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

page 70505 "NB KR Plus"
{
    PageType = ListPlus;
    SourceTable = "NB KR Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB KR Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

page 70507 "NB KR Last Part"
{
    PageType = ListPart;
    SourceTable = "NB KR Row";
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
        Rec.FindLast();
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
        Walker: Codeunit "NB KR Walker";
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

page 70508 "NB KR Last Card"
{
    PageType = Card;
    SourceTable = "NB KR Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB KR Last Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}
