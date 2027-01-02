table 54600 "PFR Row"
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

codeunit 54601 "PFR Log"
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

    procedure InsertRows(var Row: Record "PFR Row")
    begin
        Insert(Row, 'R1', 'alpha');
        Insert(Row, 'R2', 'bravo');
        Insert(Row, 'R3', 'charlie');
    end;

    procedure Insert(var Row: Record "PFR Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
    end;

    procedure Find(var Row: Record "PFR Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    procedure Next(var Row: Record "PFR Row"; Steps: Integer) Moved: Integer
    begin
        Moved := Row.Next(Steps);
        Add('N:' + Format(Steps) + '=' + Format(Moved));
    end;
}

page 54602 "PFR Part"
{
    PageType = ListPart;
    SourceTable = "PFR Row";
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
    var
        Log: Codeunit "PFR Log";
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "PFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "PFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "PFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    procedure AskUpdate()
    var
        Log: Codeunit "PFR Log";
    begin
        Log.Add('P:Update');
        CurrPage.Update(false);
    end;
}

page 54603 "PFR Current Part"
{
    PageType = ListPart;
    SourceTable = "PFR Row";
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
    var
        Log: Codeunit "PFR Log";
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "PFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "PFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "PFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "PFR Log";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

// More rows than one load holds.
page 54604 "PFR Big Part"
{
    PageType = ListPart;
    SourceTable = "PFR Row";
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
    var
        Log: Codeunit "PFR Log";
        I: Integer;
    begin
        for I := 100 to 199 do
            Log.Insert(Rec, 'R' + Format(I), 'row');
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "PFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "PFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "PFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 54605 "PFR Filtered Part"
{
    PageType = ListPart;
    SourceTable = "PFR Row";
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
    var
        Log: Codeunit "PFR Log";
    begin
        Log.InsertRows(Rec);
        Rec.SetRange("No.", 'R2', 'R3');
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "PFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "PFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "PFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 54606 "PFR Read Only Part"
{
    PageType = ListPart;
    SourceTable = "PFR Row";
    SourceTableTemporary = true;
    Editable = false;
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
    var
        Log: Codeunit "PFR Log";
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "PFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "PFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "PFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 54607 "PFR Real Part"
{
    PageType = ListPart;
    SourceTable = "PFR Row";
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
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "PFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "PFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "PFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}
