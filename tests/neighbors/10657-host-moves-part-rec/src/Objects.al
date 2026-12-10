// The shape of corpus PR 2072 (merged as e5f2752) HostMovesPartToSecond_OpenView_PartFirstRow, under other names, and its
// neighbors: each flips one fact of the host, the part or the part's procedure.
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

codeunit 79751 "NB HMP Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        Mode: Option FirstRow,SecondRow,FourRowsSecondRow,FourRowsFirstRow;

    procedure SetMode(NewMode: Option FirstRow,SecondRow,FourRowsSecondRow,FourRowsFirstRow)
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

    procedure Fill(var Row: Record "NB HMP Row")
    begin
        InsertRows(Row);
        Position(Row);
    end;

    procedure InsertRows(var Row: Record "NB HMP Row")
    begin
        Insert(Row, 'R1', 'alpha');
        Insert(Row, 'R2', 'bravo');
        Insert(Row, 'R3', 'charlie');
        if Mode in [Mode::FourRowsSecondRow, Mode::FourRowsFirstRow] then
            Insert(Row, 'R4', 'delta');
    end;

    procedure Position(var Row: Record "NB HMP Row")
    begin
        if Mode in [Mode::SecondRow, Mode::FourRowsSecondRow] then
            Row.Get('R2')
        else
            Row.FindFirst();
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
