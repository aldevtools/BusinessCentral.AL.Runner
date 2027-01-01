// Fixtures of OpenFirstRowHostShapes.al: which find a part gets at its first fill, per host and per part layout.
table 80870 "LT PHS Row"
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

codeunit 80871 "LT PHS Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Clear()
    begin
        Entries := '';
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Taken: Text
    begin
        Taken := Entries;
        Entries := '';
    end;

    procedure InsertRows(var Row: Record "LT PHS Row")
    begin
        Insert(Row, 'R1', 'alpha');
        Insert(Row, 'R2', 'bravo');
        Insert(Row, 'R3', 'charlie');
    end;

    procedure Insert(var Row: Record "LT PHS Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
    end;

    procedure Find(var Row: Record "LT PHS Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    procedure Next(var Row: Record "LT PHS Row"; Steps: Integer) Moved: Integer
    begin
        Moved := Row.Next(Steps);
        Add('N:' + Format(Steps) + '=' + Format(Moved));
    end;
}

controladdin "LT PHS Addin"
{
    RequestedHeight = 30;
}

page 80872 "LT PHS Plain Part"
{
    PageType = ListPart;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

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
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure AskUpdate()
    var
        Asked: Codeunit "LT PHS Log";
    begin
        Asked.Add('P:Update');
        CurrPage.Update(false);
    end;

    var
        Log: Codeunit "LT PHS Log";
}

page 80873 "LT PHS NoRepeater Part"
{
    PageType = ListPart;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure AskUpdate()
    var
        Asked: Codeunit "LT PHS Log";
    begin
        Asked.Add('P:Update');
        CurrPage.Update(false);
    end;

    var
        Log: Codeunit "LT PHS Log";
}

page 80874 "LT PHS Hidden Part"
{
    PageType = ListPart;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; Visible = false; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure AskUpdate()
    var
        Asked: Codeunit "LT PHS Log";
    begin
        Asked.Add('P:Update');
        CurrPage.Update(false);
    end;

    var
        Log: Codeunit "LT PHS Log";
}

page 80875 "LT PHS Expr Part"
{
    PageType = ListPart;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(CalcCtl; Rec.Name + 'x') { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure AskUpdate()
    var
        Asked: Codeunit "LT PHS Log";
    begin
        Asked.Add('P:Update');
        CurrPage.Update(false);
    end;

    var
        Log: Codeunit "LT PHS Log";
}

page 80876 "LT PHS Trigger Part"
{
    PageType = ListPart;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V:' + Rec."No.");
                    end;
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure AskUpdate()
    var
        Asked: Codeunit "LT PHS Log";
    begin
        Asked.Add('P:Update');
        CurrPage.Update(false);
    end;

    var
        Log: Codeunit "LT PHS Log";
}

page 80877 "LT PHS OpenUpdate Part"
{
    PageType = ListPart;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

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
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
        CurrPage.Update(false);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure AskUpdate()
    var
        Asked: Codeunit "LT PHS Log";
    begin
        Asked.Add('P:Update');
        CurrPage.Update(false);
    end;

    var
        Log: Codeunit "LT PHS Log";
}
