// The shape of corpus PR 2072 (merged as e5f2752) HostMovesPartToSecond_OpenView_PartFirstRow, its objects copied under other
// names, and its neighbors: each flips one fact of the host, the part, the part's procedure, the table or the log.
table 79750 "NB HMP Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

// The cell's log codeunit 68771 (OpenFirstRowWhich.al:67-190 at e5f2752), under other names.
codeunit 79751 "NB HMP Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        FirstRowId: Guid;
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    procedure SetMode(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Mode := NewMode;
    end;

    procedure Clear()
    begin
        Entries := '';
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Dump(): Text
    begin
        exit(Entries);
    end;

    procedure FindsInOpen(): Boolean
    begin
        exit(Mode = Mode::FirstRow);
    end;

    procedure Fill(var Row: Record "NB HMP Row")
    var
        Buffer: Record "NB HMP Row" temporary;
    begin
        if Mode = Mode::CopyShared then begin
            Insert(Buffer, 'R1', 'alpha');
            Insert(Buffer, 'R2', 'bravo');
            Insert(Buffer, 'R3', 'charlie');
            Buffer.FindFirst();
            Row.Copy(Buffer, true);
            exit;
        end;
        case Mode of
            Mode::OneRow, Mode::OneRowFirst:
                Insert(Row, 'R1', 'alpha');
            Mode::Reverse, Mode::ReverseFindEq:
                begin
                    Insert(Row, 'R3', 'charlie');
                    Insert(Row, 'R2', 'bravo');
                    Insert(Row, 'R1', 'alpha');
                end;
            else begin
                Insert(Row, 'R1', 'alpha');
                Insert(Row, 'R2', 'bravo');
                Insert(Row, 'R3', 'charlie');
            end;
        end;
        Position(Row);
    end;

    procedure Position(var Row: Record "NB HMP Row")
    begin
        case Mode of
            Mode::FirstRow, Mode::OneRowFirst:
                Row.FindFirst();
            Mode::SecondRow:
                Row.Get('R2');
            Mode::GetFirst:
                Row.Get('R1');
            Mode::Filtered:
                begin
                    Row.SetRange("No.", 'R2', 'R3');
                    Row.FindFirst();
                end;
            Mode::FindMinus:
                Row.Find('-');
            Mode::FindSetFirst:
                Row.FindSet();
            Mode::LastBack:
                begin
                    Row.FindLast();
                    Row.Next(-1);
                    Row.Next(-1);
                end;
            Mode::BySystemId:
                Row.GetBySystemId(FirstRowId);
            Mode::ReverseFindEq:
                Row.Find('=');
        end;
    end;

    procedure InsertRows(var Row: Record "NB HMP Row")
    begin
        Insert(Row, 'R1', 'alpha');
        Insert(Row, 'R2', 'bravo');
        Insert(Row, 'R3', 'charlie');
    end;

    local procedure Insert(var Row: Record "NB HMP Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
        if No = 'R1' then
            FirstRowId := Row.SystemId;
    end;

    procedure Find(var Row: Record "NB HMP Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    procedure Next(var Row: Record "NB HMP Row"; Steps: Integer) Moved: Integer
    begin
        Moved := Row.Next(Steps);
        Add('N:' + Format(Steps) + '=' + Format(Moved));
    end;
}

page 79752 "NB HMP Part"
{
    PageType = ListPart;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB HMP Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB HMP Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;

    procedure MoveToThird()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Add('P:R3=' + Format(Rec.Get('R3')));
    end;

    procedure MoveToFirst()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Add('P:R1=' + Format(Rec.Get('R1')));
    end;

    procedure MoveByNext()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Add('P:N=' + Format(Rec.Next()));
    end;

    procedure MoveByFindLast()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Add('P:L=' + Format(Rec.FindLast()));
    end;

    procedure GetMissing()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Add('P:R9=' + Format(Rec.Get('R9')));
    end;

    procedure FilterThenMove()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Rec.SetRange("No.", 'R1', 'R3');
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;
}

// The part without OnFindRecord and OnNextRecord.
page 79753 "NB HMP Plain Part"
{
    PageType = ListPart;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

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

    trigger OnOpenPage()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;
}

// The part over the database table: the test inserts the rows, its OnOpenPage positions Rec.
page 79754 "NB HMP Db Part"
{
    PageType = ListPart;
    SourceTable = "NB HMP Row";
    ApplicationArea = All;
    UsageCategory = None;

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

    trigger OnOpenPage()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Position(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB HMP Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB HMP Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;
}

page 79755 "NB HMP Host Get"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToSecond();
    end;
}

page 79756 "NB HMP Host Third"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToThird();
    end;
}

page 79757 "NB HMP Host Next"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveByNext();
    end;
}

page 79758 "NB HMP Host FindLast"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveByFindLast();
    end;
}

page 79759 "NB HMP Host Missing"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.GetMissing();
    end;
}

page 79760 "NB HMP Host Filter"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.FilterThenMove();
    end;
}

page 79761 "NB HMP Host Plain Part"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Plain Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToSecond();
    end;
}

page 79762 "NB HMP Host Twice"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToSecond();
        CurrPage.Lines.Page.MoveToSecond();
    end;
}

page 79763 "NB HMP Host Db Part"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Db Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToSecond();
    end;
}

// The host over the database table: the test inserts its row H.
page 79764 "NB HMP Db Host"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToSecond();
    end;
}

// The host whose OnAfterGetRecord gets the part's Rec back onto R1, the row its OnOpenPage left.
page 79765 "NB HMP Host First"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToFirst();
    end;
}

// The table with an OnModify trigger, and the cell's log over it: only the table differs from the cell.
table 79766 "NB HMP Trig Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnModify()
    begin
    end;
}

codeunit 79767 "NB HMP Trig Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        FirstRowId: Guid;
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    procedure SetMode(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Mode := NewMode;
    end;

    procedure Clear()
    begin
        Entries := '';
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Dump(): Text
    begin
        exit(Entries);
    end;

    procedure FindsInOpen(): Boolean
    begin
        exit(Mode = Mode::FirstRow);
    end;

    procedure Fill(var Row: Record "NB HMP Trig Row")
    var
        Buffer: Record "NB HMP Trig Row" temporary;
    begin
        if Mode = Mode::CopyShared then begin
            Insert(Buffer, 'R1', 'alpha');
            Insert(Buffer, 'R2', 'bravo');
            Insert(Buffer, 'R3', 'charlie');
            Buffer.FindFirst();
            Row.Copy(Buffer, true);
            exit;
        end;
        case Mode of
            Mode::OneRow, Mode::OneRowFirst:
                Insert(Row, 'R1', 'alpha');
            Mode::Reverse, Mode::ReverseFindEq:
                begin
                    Insert(Row, 'R3', 'charlie');
                    Insert(Row, 'R2', 'bravo');
                    Insert(Row, 'R1', 'alpha');
                end;
            else begin
                Insert(Row, 'R1', 'alpha');
                Insert(Row, 'R2', 'bravo');
                Insert(Row, 'R3', 'charlie');
            end;
        end;
        Position(Row);
    end;

    procedure Position(var Row: Record "NB HMP Trig Row")
    begin
        case Mode of
            Mode::FirstRow, Mode::OneRowFirst:
                Row.FindFirst();
            Mode::SecondRow:
                Row.Get('R2');
            Mode::GetFirst:
                Row.Get('R1');
            Mode::Filtered:
                begin
                    Row.SetRange("No.", 'R2', 'R3');
                    Row.FindFirst();
                end;
            Mode::FindMinus:
                Row.Find('-');
            Mode::FindSetFirst:
                Row.FindSet();
            Mode::LastBack:
                begin
                    Row.FindLast();
                    Row.Next(-1);
                    Row.Next(-1);
                end;
            Mode::BySystemId:
                Row.GetBySystemId(FirstRowId);
            Mode::ReverseFindEq:
                Row.Find('=');
        end;
    end;

    procedure InsertRows(var Row: Record "NB HMP Trig Row")
    begin
        Insert(Row, 'R1', 'alpha');
        Insert(Row, 'R2', 'bravo');
        Insert(Row, 'R3', 'charlie');
    end;

    local procedure Insert(var Row: Record "NB HMP Trig Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
        if No = 'R1' then
            FirstRowId := Row.SystemId;
    end;

    procedure Find(var Row: Record "NB HMP Trig Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    procedure Next(var Row: Record "NB HMP Trig Row"; Steps: Integer) Moved: Integer
    begin
        Moved := Row.Next(Steps);
        Add('N:' + Format(Steps) + '=' + Format(Moved));
    end;
}

// The cell's log whose Fill inserts a fourth row, R4.
codeunit 79768 "NB HMP Log4"
{
    SingleInstance = true;

    var
        Entries: Text;
        FirstRowId: Guid;
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    procedure SetMode(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Mode := NewMode;
    end;

    procedure Clear()
    begin
        Entries := '';
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Dump(): Text
    begin
        exit(Entries);
    end;

    procedure FindsInOpen(): Boolean
    begin
        exit(Mode = Mode::FirstRow);
    end;

    procedure Fill(var Row: Record "NB HMP Row")
    var
        Buffer: Record "NB HMP Row" temporary;
    begin
        if Mode = Mode::CopyShared then begin
            Insert(Buffer, 'R1', 'alpha');
            Insert(Buffer, 'R2', 'bravo');
            Insert(Buffer, 'R3', 'charlie');
            Buffer.FindFirst();
            Row.Copy(Buffer, true);
            exit;
        end;
        case Mode of
            Mode::OneRow, Mode::OneRowFirst:
                Insert(Row, 'R1', 'alpha');
            Mode::Reverse, Mode::ReverseFindEq:
                begin
                    Insert(Row, 'R3', 'charlie');
                    Insert(Row, 'R2', 'bravo');
                    Insert(Row, 'R1', 'alpha');
                end;
            else begin
                Insert(Row, 'R1', 'alpha');
                Insert(Row, 'R2', 'bravo');
                Insert(Row, 'R3', 'charlie');
                Insert(Row, 'R4', 'delta');
            end;
        end;
        Position(Row);
    end;

    procedure Position(var Row: Record "NB HMP Row")
    begin
        case Mode of
            Mode::FirstRow, Mode::OneRowFirst:
                Row.FindFirst();
            Mode::SecondRow:
                Row.Get('R2');
            Mode::GetFirst:
                Row.Get('R1');
            Mode::Filtered:
                begin
                    Row.SetRange("No.", 'R2', 'R3');
                    Row.FindFirst();
                end;
            Mode::FindMinus:
                Row.Find('-');
            Mode::FindSetFirst:
                Row.FindSet();
            Mode::LastBack:
                begin
                    Row.FindLast();
                    Row.Next(-1);
                    Row.Next(-1);
                end;
            Mode::BySystemId:
                Row.GetBySystemId(FirstRowId);
            Mode::ReverseFindEq:
                Row.Find('=');
        end;
    end;

    procedure InsertRows(var Row: Record "NB HMP Row")
    begin
        Insert(Row, 'R1', 'alpha');
        Insert(Row, 'R2', 'bravo');
        Insert(Row, 'R3', 'charlie');
    end;

    local procedure Insert(var Row: Record "NB HMP Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
        if No = 'R1' then
            FirstRowId := Row.SystemId;
    end;

    procedure Find(var Row: Record "NB HMP Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    procedure Next(var Row: Record "NB HMP Row"; Steps: Integer) Moved: Integer
    begin
        Moved := Row.Next(Steps);
        Add('N:' + Format(Steps) + '=' + Format(Moved));
    end;
}

// The part whose OnAfterGetRecord also writes a field of Rec.
page 79769 "NB HMP Part AGR Writes"
{
    PageType = ListPart;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB HMP Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB HMP Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Add('R:' + Rec."No.");
        Rec.Name := 'seen';
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;
}

// The part whose OnFindRecord logs the find and then answers false.
page 79771 "NB HMP Part Find False"
{
    PageType = ListPart;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Find(Rec, Which);
        exit(false);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB HMP Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;
}

// The part whose OnNextRecord logs the step and then answers 0: it stops after the first row.
page 79772 "NB HMP Part Next Stops"
{
    PageType = ListPart;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB HMP Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Next(Rec, Steps);
        exit(0);
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;
}

// The part whose OnOpenPage, after the rows are in, also modifies the row it left Rec on.
page 79773 "NB HMP Part Open Modify"
{
    PageType = ListPart;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Fill(Rec);
        Rec.Name := 'changed';
        Rec.Modify();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB HMP Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB HMP Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB HMP Log";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;
}

// The cell's part over the table with an OnModify trigger.
page 79774 "NB HMP Trig Part"
{
    PageType = ListPart;
    SourceTable = "NB HMP Trig Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB HMP Trig Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB HMP Trig Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB HMP Trig Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB HMP Trig Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB HMP Trig Log";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;
}

// The cell's part over the log that inserts four rows.
page 79775 "NB HMP Part4"
{
    PageType = ListPart;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB HMP Log4";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB HMP Log4";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB HMP Log4";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB HMP Log4";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB HMP Log4";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;

    procedure MoveToThird()
    var
        Log: Codeunit "NB HMP Log4";
    begin
        Log.Add('P:R3=' + Format(Rec.Get('R3')));
    end;
}

page 79776 "NB HMP Host AGR Writes"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Part AGR Writes") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToSecond();
    end;
}

page 79777 "NB HMP Host Find False"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Part Find False") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToSecond();
    end;
}

page 79778 "NB HMP Host Next Stops"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Part Next Stops") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToSecond();
    end;
}

page 79779 "NB HMP Host Open Modify"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Part Open Modify") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToSecond();
    end;
}

page 79780 "NB HMP Host Trig"
{
    PageType = Card;
    SourceTable = "NB HMP Trig Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Trig Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToSecond();
    end;
}

page 79781 "NB HMP Host4 Second"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Part4") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToSecond();
    end;
}

page 79782 "NB HMP Host4 Third"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Part4") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToThird();
    end;
}

// The cell's host with the part control hidden.
page 79783 "NB HMP Host Hidden"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Part") { ApplicationArea = All; Visible = false; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToSecond();
    end;
}

// The cell's host, not editable.
page 79784 "NB HMP Host Not Editable"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToSecond();
    end;
}

// The log codeunit 68834 of corpus PR 2141 (OpenFirstRowCopyAndMoves.al:48-164 at fec092ea), under other names.
codeunit 79785 "NB HMP OFC Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        Flag: Text;
        Mode: Option FirstRow,CopyNoShare,CopyNoShareSecond,FourRows;

    procedure SetMode(NewMode: Option FirstRow,CopyNoShare,CopyNoShareSecond,FourRows)
    begin
        Mode := NewMode;
    end;

    procedure Clear()
    begin
        Entries := '';
        Flag := '';
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Dump(): Text
    begin
        exit(Entries);
    end;

    procedure SetFlag(NewFlag: Text)
    begin
        Flag := NewFlag;
    end;

    procedure GetFlag(): Text
    begin
        exit(Flag);
    end;

    // The temporary List and the part: their own rows, then the record is positioned by the mode.
    procedure Fill(var Row: Record "NB HMP Row")
    var
        Buffer: Record "NB HMP Row" temporary;
    begin
        InsertRows(Row);
        case Mode of
            Mode::FourRows:
                begin
                    Insert(Row, 'R4', 'delta');
                    Row.FindFirst();
                end;
            Mode::CopyNoShare, Mode::CopyNoShareSecond:
                begin
                    InsertRows(Buffer);
                    PositionBuffer(Buffer);
                    Row.Copy(Buffer, false);
                end;
            else
                Row.FindFirst();
        end;
    end;

    // The List over the normal table: the test inserted the rows.
    procedure Position(var Row: Record "NB HMP Row")
    var
        Buffer: Record "NB HMP Row";
    begin
        case Mode of
            Mode::CopyNoShare, Mode::CopyNoShareSecond:
                begin
                    PositionBuffer(Buffer);
                    Row.Copy(Buffer, false);
                end;
            else
                Row.FindFirst();
        end;
    end;

    local procedure PositionBuffer(var Buffer: Record "NB HMP Row")
    begin
        if Mode = Mode::CopyNoShareSecond then
            Buffer.Get('R2')
        else
            Buffer.FindFirst();
    end;

    procedure InsertRows(var Row: Record "NB HMP Row")
    begin
        Insert(Row, 'R1', 'alpha');
        Insert(Row, 'R2', 'bravo');
        Insert(Row, 'R3', 'charlie');
    end;

    local procedure Insert(var Row: Record "NB HMP Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
    end;

    procedure Find(var Row: Record "NB HMP Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        if Flag = '' then
            Add('F:' + Which + '=' + Format(Found))
        else
            Add('F:' + Which + '=' + Format(Found) + '@' + Flag);
    end;

    procedure Next(var Row: Record "NB HMP Row"; Steps: Integer) Moved: Integer
    begin
        Moved := Row.Next(Steps);
        Add('N:' + Format(Steps) + '=' + Format(Moved));
    end;
}

// The part 68837 of corpus PR 2141 (:264-332), under other names, with a Get onto R4 as well.
page 79786 "NB HMP OFC Part"
{
    PageType = ListPart;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB HMP OFC Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB HMP OFC Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB HMP OFC Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB HMP OFC Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToFirst()
    var
        Log: Codeunit "NB HMP OFC Log";
    begin
        Log.Add('P:R1=' + Format(Rec.Get('R1')));
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB HMP OFC Log";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;

    procedure MoveToThird()
    var
        Log: Codeunit "NB HMP OFC Log";
    begin
        Log.Add('P:R3=' + Format(Rec.Get('R3')));
    end;

    procedure MoveToFourth()
    var
        Log: Codeunit "NB HMP OFC Log";
    begin
        Log.Add('P:R4=' + Format(Rec.Get('R4')));
    end;
}

page 79787 "NB HMP OFC Host Second"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP OFC Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToSecond();
    end;
}

page 79788 "NB HMP OFC Host Third"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP OFC Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToThird();
    end;
}

page 79789 "NB HMP OFC Host Fourth"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP OFC Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToFourth();
    end;
}

// The cell's log whose Find takes the record by value: OnFindRecord finds on a copy.
codeunit 79790 "NB HMP Log Find Val"
{
    SingleInstance = true;

    var
        Entries: Text;
        FirstRowId: Guid;
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    procedure SetMode(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Mode := NewMode;
    end;

    procedure Clear()
    begin
        Entries := '';
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Dump(): Text
    begin
        exit(Entries);
    end;

    procedure FindsInOpen(): Boolean
    begin
        exit(Mode = Mode::FirstRow);
    end;

    procedure Fill(var Row: Record "NB HMP Row")
    var
        Buffer: Record "NB HMP Row" temporary;
    begin
        if Mode = Mode::CopyShared then begin
            Insert(Buffer, 'R1', 'alpha');
            Insert(Buffer, 'R2', 'bravo');
            Insert(Buffer, 'R3', 'charlie');
            Buffer.FindFirst();
            Row.Copy(Buffer, true);
            exit;
        end;
        case Mode of
            Mode::OneRow, Mode::OneRowFirst:
                Insert(Row, 'R1', 'alpha');
            Mode::Reverse, Mode::ReverseFindEq:
                begin
                    Insert(Row, 'R3', 'charlie');
                    Insert(Row, 'R2', 'bravo');
                    Insert(Row, 'R1', 'alpha');
                end;
            else begin
                Insert(Row, 'R1', 'alpha');
                Insert(Row, 'R2', 'bravo');
                Insert(Row, 'R3', 'charlie');
            end;
        end;
        Position(Row);
    end;

    procedure Position(var Row: Record "NB HMP Row")
    begin
        case Mode of
            Mode::FirstRow, Mode::OneRowFirst:
                Row.FindFirst();
            Mode::SecondRow:
                Row.Get('R2');
            Mode::GetFirst:
                Row.Get('R1');
            Mode::Filtered:
                begin
                    Row.SetRange("No.", 'R2', 'R3');
                    Row.FindFirst();
                end;
            Mode::FindMinus:
                Row.Find('-');
            Mode::FindSetFirst:
                Row.FindSet();
            Mode::LastBack:
                begin
                    Row.FindLast();
                    Row.Next(-1);
                    Row.Next(-1);
                end;
            Mode::BySystemId:
                Row.GetBySystemId(FirstRowId);
            Mode::ReverseFindEq:
                Row.Find('=');
        end;
    end;

    procedure InsertRows(var Row: Record "NB HMP Row")
    begin
        Insert(Row, 'R1', 'alpha');
        Insert(Row, 'R2', 'bravo');
        Insert(Row, 'R3', 'charlie');
    end;

    local procedure Insert(var Row: Record "NB HMP Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
        if No = 'R1' then
            FirstRowId := Row.SystemId;
    end;

    procedure Find(Row: Record "NB HMP Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    procedure Next(var Row: Record "NB HMP Row"; Steps: Integer) Moved: Integer
    begin
        Moved := Row.Next(Steps);
        Add('N:' + Format(Steps) + '=' + Format(Moved));
    end;
}

// The cell's part over that log.
page 79791 "NB HMP Part Find Val"
{
    PageType = ListPart;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB HMP Log Find Val";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB HMP Log Find Val";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB HMP Log Find Val";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB HMP Log Find Val";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB HMP Log Find Val";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;

    procedure UpdateNoSave()
    var
        Log: Codeunit "NB HMP Log Find Val";
    begin
        Log.Add('P:Update');
        CurrPage.Update(false);
    end;
}
page 79792 "NB HMP Host Find Val"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Part Find Val") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToSecond();
    end;
}

// The cell's log whose Next takes the record by value: OnNextRecord steps a copy.
codeunit 79793 "NB HMP Log Next Val"
{
    SingleInstance = true;

    var
        Entries: Text;
        FirstRowId: Guid;
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    procedure SetMode(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Mode := NewMode;
    end;

    procedure Clear()
    begin
        Entries := '';
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Dump(): Text
    begin
        exit(Entries);
    end;

    procedure FindsInOpen(): Boolean
    begin
        exit(Mode = Mode::FirstRow);
    end;

    procedure Fill(var Row: Record "NB HMP Row")
    var
        Buffer: Record "NB HMP Row" temporary;
    begin
        if Mode = Mode::CopyShared then begin
            Insert(Buffer, 'R1', 'alpha');
            Insert(Buffer, 'R2', 'bravo');
            Insert(Buffer, 'R3', 'charlie');
            Buffer.FindFirst();
            Row.Copy(Buffer, true);
            exit;
        end;
        case Mode of
            Mode::OneRow, Mode::OneRowFirst:
                Insert(Row, 'R1', 'alpha');
            Mode::Reverse, Mode::ReverseFindEq:
                begin
                    Insert(Row, 'R3', 'charlie');
                    Insert(Row, 'R2', 'bravo');
                    Insert(Row, 'R1', 'alpha');
                end;
            else begin
                Insert(Row, 'R1', 'alpha');
                Insert(Row, 'R2', 'bravo');
                Insert(Row, 'R3', 'charlie');
            end;
        end;
        Position(Row);
    end;

    procedure Position(var Row: Record "NB HMP Row")
    begin
        case Mode of
            Mode::FirstRow, Mode::OneRowFirst:
                Row.FindFirst();
            Mode::SecondRow:
                Row.Get('R2');
            Mode::GetFirst:
                Row.Get('R1');
            Mode::Filtered:
                begin
                    Row.SetRange("No.", 'R2', 'R3');
                    Row.FindFirst();
                end;
            Mode::FindMinus:
                Row.Find('-');
            Mode::FindSetFirst:
                Row.FindSet();
            Mode::LastBack:
                begin
                    Row.FindLast();
                    Row.Next(-1);
                    Row.Next(-1);
                end;
            Mode::BySystemId:
                Row.GetBySystemId(FirstRowId);
            Mode::ReverseFindEq:
                Row.Find('=');
        end;
    end;

    procedure InsertRows(var Row: Record "NB HMP Row")
    begin
        Insert(Row, 'R1', 'alpha');
        Insert(Row, 'R2', 'bravo');
        Insert(Row, 'R3', 'charlie');
    end;

    local procedure Insert(var Row: Record "NB HMP Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
        if No = 'R1' then
            FirstRowId := Row.SystemId;
    end;

    procedure Find(var Row: Record "NB HMP Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    procedure Next(Row: Record "NB HMP Row"; Steps: Integer) Moved: Integer
    begin
        Moved := Row.Next(Steps);
        Add('N:' + Format(Steps) + '=' + Format(Moved));
    end;
}

// The cell's part over that log.
page 79794 "NB HMP Part Next Val"
{
    PageType = ListPart;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB HMP Log Next Val";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB HMP Log Next Val";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB HMP Log Next Val";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB HMP Log Next Val";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure MoveToSecond()
    var
        Log: Codeunit "NB HMP Log Next Val";
    begin
        Log.Add('P:R2=' + Format(Rec.Get('R2')));
    end;

    procedure UpdateNoSave()
    var
        Log: Codeunit "NB HMP Log Next Val";
    begin
        Log.Add('P:Update');
        CurrPage.Update(false);
    end;
}
page 79795 "NB HMP Host Next Val"
{
    PageType = Card;
    SourceTable = "NB HMP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB HMP Part Next Val") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveToSecond();
    end;
}
