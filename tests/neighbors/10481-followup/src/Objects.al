table 79700 "NB FOA Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; "Date Filter"; Date) { FieldClass = FlowFilter; }
        field(4; KeyLines; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB FOA Other" where("Row No." = field("No.")));
        }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 79701 "NB FOA Blob Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Picture; Blob) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 79703 "NB FOA Count Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Lines; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB FOA Other" where("Alt No." = field("No.")));
        }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 79704 "NB FOA Other"
{
    fields
    {
        field(1; "Row No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; "Alt No."; Code[10]) { }
    }
    keys { key(PK; "Row No.", "Line No.") { Clustered = true; } }
}

table 79705 "NB FOA Later Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 79702 "NB FOA Log"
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

    procedure Dump(): Text
    begin
        exit(Entries);
    end;

    procedure Fill(var Row: Record "NB FOA Row")
    begin
        InsertRows(Row);
        Row.FindFirst();
    end;

    procedure FillMany(var Row: Record "NB FOA Row"; Count: Integer)
    var
        Index: Integer;
    begin
        for Index := 1 to Count do begin
            Row.Init();
            Row."No." := 'R' + Format(100 + Index);
            Row.Insert();
        end;
        Row.FindFirst();
    end;

    // A view filtered to R2 and R3, Rec on R2 with its count calculated (over a field outside the counted table's key).
    procedure FillCounted(var Row: Record "NB FOA Count Row")
    var
        Other: Record "NB FOA Other";
        Index: Integer;
    begin
        for Index := 1 to 3 do begin
            Row.Init();
            Row."No." := 'R' + Format(Index);
            Row.Insert();
        end;
        Other.DeleteAll();
        Other."Row No." := 'X';
        Other."Line No." := 10;
        Other."Alt No." := 'R2';
        Other.Insert();
        Row.SetRange("No.", 'R2', 'R3');
        Row.FindFirst();
        Row.CalcFields(Lines);
    end;

    procedure InsertRows(var Row: Record "NB FOA Row")
    var
        Index: Integer;
    begin
        for Index := 1 to 3 do begin
            Row.Init();
            Row."No." := 'R' + Format(Index);
            Row.Insert();
        end;
    end;
}

page 79710 "NB FOA Temp False"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79711 "NB FOA Db False"
{
    PageType = List;
    SourceTable = "NB FOA Row";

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
        Log: Codeunit "NB FOA Log";
    begin
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79712 "NB FOA SysId False"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.SystemId := CreateGuid();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79713 "NB FOA Date False"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec."Date Filter" := DMY2Date(1, 1, 2030);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79714 "NB FOA Db Date False"
{
    PageType = List;
    SourceTable = "NB FOA Row";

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
        Log: Codeunit "NB FOA Log";
    begin
        Rec.FindFirst();
        Rec."Date Filter" := DMY2Date(1, 1, 2030);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79715 "NB FOA Blob False"
{
    PageType = List;
    SourceTable = "NB FOA Blob Row";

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
        Log: Codeunit "NB FOA Log";
    begin
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79716 "NB FOA Filtered False"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.InsertRows(Rec);
        Rec.SetRange("No.", 'R1', 'R3');
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79717 "NB FOA Init False"
{
    PageType = List;
    SourceTable = "NB FOA Row";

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

    trigger OnInit()
    begin
        Rec.FindFirst();
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79718 "NB FOA Two Finds"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then begin
            Rec.Find(Which);
            exit(Rec.FindLast());
        end;
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79719 "NB FOA Find Minus"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(Rec.Find('-'));
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79720 "NB FOA Writes"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then begin
            Rec.Name := 'x';
            exit(false);
        end;
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79721 "NB FOA Error Branch"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            Error('forward');
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79722 "NB FOA Error Guard"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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

    var
        Mode: Code[10];

    trigger OnOpenPage()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Mode := 'B';
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which <> '=>' then
            exit(Rec.Find(Which));
        case Mode of
            'A':
                exit(Rec.Find(Which));
            'B':
                exit(false);
        end;
        Error('unknown %1', Mode);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79723 "NB FOA Error Fallthrough"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        case Which of
            '=>':
                if Rec."No." = '' then
                    exit(false);
            '=><':
                exit(Rec.Find(Which));
        end;
        Error('unknown %1', Which);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79724 "NB FOA SysId Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.SystemId := CreateGuid();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79725 "NB FOA Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA SysId Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79726 "NB FOA Last20"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.FillMany(Rec, 20);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(Rec.FindLast());
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79727 "NB FOA Last21"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.FillMany(Rec, 21);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(Rec.FindLast());
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79728 "NB FOA Last3"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(Rec.FindLast());
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79729 "NB FOA Db Last"
{
    PageType = List;
    SourceTable = "NB FOA Row";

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
        Log: Codeunit "NB FOA Log";
    begin
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(Rec.FindLast());
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79730 "NB FOA Error On Which"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        case Which of
            '=><':
                exit(Rec.Find(Which));
            '-':
                exit(Rec.Find(Which));
        end;
        Error('x');
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79731 "NB FOA Second FindLast"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.FindLast());
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79732 "NB FOA Second Compare"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec."No." = 'R1');
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79733 "NB FOA SysId Filtered"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.SetRange("No.", 'R2', 'R3');
        Rec.FindFirst();
        Rec.SystemId := CreateGuid();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79734 "NB FOA Date Filtered"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.SetRange("No.", 'R2', 'R3');
        Rec.FindFirst();
        Rec."Date Filter" := DMY2Date(1, 1, 2030);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79735 "NB FOA Count Filtered"
{
    PageType = List;
    SourceTable = "NB FOA Count Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.FillCounted(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79736 "NB FOA Count Plain"
{
    PageType = List;
    SourceTable = "NB FOA Count Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.FillCounted(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79737 "NB FOA Last Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(Rec.FindLast());
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79738 "NB FOA Later Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Later Row";
    SourceTableTemporary = true;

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
    begin
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
    end;
}

page 79739 "NB FOA One Part Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA Last Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79740 "NB FOA Two Part Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA Last Part") { ApplicationArea = All; }
            part(Later; "NB FOA Later Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79741 "NB FOA Db Second FindLast"
{
    PageType = List;
    SourceTable = "NB FOA Row";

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.FindLast());
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79742 "NB FOA Second Get"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        Rec.Get('R2');
        exit(true);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79743 "NB FOA Db Second Get"
{
    PageType = List;
    SourceTable = "NB FOA Row";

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        Rec.Get('R2');
        exit(true);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79744 "NB FOA First Get"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
        begin
            Rec.Get('R1');
            exit(true);
        end;
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79745 "NB FOA Db SysId Set"
{
    PageType = List;
    SourceTable = "NB FOA Row";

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.SystemId := CreateGuid();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(Rec.FindSet());
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79700 "NB FOA Db SysId Last"
{
    PageType = List;
    SourceTable = "NB FOA Row";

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.SystemId := CreateGuid();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.FindLast());
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79746 "NB FOA Set Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(Rec.FindSet());
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79747 "NB FOA Set Two Part Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA Set Part") { ApplicationArea = All; }
            part(Later; "NB FOA Later Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79750 "NB FOA Ask Writes Guard"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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

    var
        Mode: Integer;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Mode := 1;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then begin
            Mode := 9;
            exit(false);
        end;
        case Mode of
            1:
                exit(Rec.Find(Which));
        end;
        Error('unknown %1', Mode);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79751 "NB FOA Other Next"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(Rec.FindLast());
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        if Steps < 0 then
            exit(0);
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79752 "NB FOA Other Next Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(Rec.FindLast());
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        if Steps < 0 then
            exit(0);
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79753 "NB FOA Other Next Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA Other Next Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79760 "NB FOA SysId Second FindLast"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
        Rec.SystemId := CreateGuid();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.FindLast());
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79761 "NB FOA SysId Get Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
        Rec.SystemId := CreateGuid();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        Rec.Get('R2');
        exit(true);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79762 "NB FOA SysId Filtered Get Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.SetRange("No.", 'R2', 'R3');
        Rec.FindFirst();
        Rec.SystemId := CreateGuid();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        Rec.Get('R2');
        exit(true);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79763 "NB FOA SysId Db Get Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";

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
        Log: Codeunit "NB FOA Log";
    begin
        Rec.FindFirst();
        Rec.SystemId := CreateGuid();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        Rec.Get('R2');
        exit(true);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79764 "NB FOA SysId Get Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA SysId Get Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79765 "NB FOA SysId Get Two Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA SysId Get Part") { ApplicationArea = All; }
            part(Later; "NB FOA Later Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79766 "NB FOA SysId Filtered Get Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA SysId Filtered Get Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79767 "NB FOA SysId Db Get Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA SysId Db Get Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79770 "NB FOA Key Count Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.CalcFields(KeyLines);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79771 "NB FOA Key Assigned Set"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.KeyLines := 7;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(Rec.FindSet());
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79772 "NB FOA Key Count Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA Key Count Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79773 "NB FOA Key Control"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(LinesCtl; Rec.KeyLines) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.CalcFields(KeyLines);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        exit(true);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No." + '=' + Format(Rec.KeyLines));
    end;
}

page 79774 "NB FOA 79774 Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
        Rec.SystemId := CreateGuid();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
        Flag: Boolean;
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(Rec.FindSet());
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79775 "NB FOA 79774 Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA 79774 Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79776 "NB FOA 79776 Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
        Rec.SystemId := CreateGuid();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
        Flag: Boolean;
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(true);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79777 "NB FOA 79776 Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA 79776 Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79778 "NB FOA 79778 Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
        Rec.SystemId := CreateGuid();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
        Flag: Boolean;
    begin
        Log.Add(Which);
        if Which = '=>' then begin
            Rec.Find(Which);
            exit(false);
        end;
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79779 "NB FOA 79778 Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA 79778 Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79780 "NB FOA 79780 Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
        Rec.SystemId := CreateGuid();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
        Flag: Boolean;
    begin
        Log.Add(Which);
        if Which = '=>' then begin
            if Flag then
                exit(true);
            if Flag then
                exit(false);
            exit(Rec.FindSet());
        end;
        exit(Rec.FindLast());
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79781 "NB FOA 79780 Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA 79780 Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79782 "NB FOA 79782 Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(LinesCtl; Rec.KeyLines) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
        Rec.CalcFields(KeyLines);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
        Flag: Boolean;
    begin
        Log.Add(Which);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No." + '=' + Format(Rec.KeyLines));
    end;
}

page 79783 "NB FOA 79782 Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA 79782 Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79784 "NB FOA 79784 Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(LinesCtl; Format(Rec.KeyLines)) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
        Rec.CalcFields(KeyLines);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
        Flag: Boolean;
    begin
        Log.Add(Which);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No." + '=' + Format(Rec.KeyLines));
    end;
}

page 79785 "NB FOA 79784 Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA 79784 Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79786 "NB FOA 79786 Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(LinesCtl; Format(Rec.Name)) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
        Rec.CalcFields(KeyLines);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
        Flag: Boolean;
    begin
        Log.Add(Which);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79787 "NB FOA 79786 Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA 79786 Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79788 "NB FOA 79788 Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(LinesCtl; Rec.KeyLines) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
        Rec.KeyLines := 7;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
        Flag: Boolean;
    begin
        Log.Add(Which);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No." + '=' + Format(Rec.KeyLines));
    end;
}

page 79789 "NB FOA 79788 Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA 79788 Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79791 "NB FOA 79791 Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(LinesCtl; Rec.KeyLines) { ApplicationArea = All; Visible = true; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
        Rec.CalcFields(KeyLines);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
        Flag: Boolean;
    begin
        Log.Add(Which);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No." + '=' + Format(Rec.KeyLines));
    end;
}

page 79792 "NB FOA 79791 Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA 79791 Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79793 "NB FOA 79793 Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(LinesCtl; Rec.KeyLines) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
        Rec.CalcFields(KeyLines);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
        Flag: Boolean;
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(Rec.FindSet());
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No." + '=' + Format(Rec.KeyLines));
    end;
}

page 79794 "NB FOA 79793 Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA 79793 Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79795 "NB FOA 79795 List"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(LinesCtl; Format(Rec.KeyLines)) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
        Rec.CalcFields(KeyLines);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
        Flag: Boolean;
    begin
        Log.Add(Which);
        exit(true);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No." + '=' + Format(Rec.KeyLines));
    end;
}

page 79796 "NB FOA 79796 List"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(LinesCtl; Rec.KeyLines) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Rec.FindFirst();
        Rec.CalcFields(KeyLines);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
        Flag: Boolean;
    begin
        Log.Add(Which);
        exit(true);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No." + '=' + Format(Rec.KeyLines));
    end;
}

page 79797 "NB FOA Stored SetFalse"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then begin
            Rec.FindSet();
            exit(false);
        end;
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79798 "NB FOA SysId Control"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(IdCtl; Rec.SystemId) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
        Rec.SystemId := CreateGuid();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(true);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79799 "NB FOA Other Next True"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        if Steps = 0 then
            exit(0);
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79748 "NB FOA Later Card"
{
    PageType = CardPart;
    SourceTable = "NB FOA Later Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
    end;
}
page 79749 "NB FOA Card Part Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA Last Part") { ApplicationArea = All; }
            part(Later; "NB FOA Later Card") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}
page 79754 "NB FOA Stored Flow Control"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(LinesCtl; Rec.KeyLines) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79755 "NB FOA Stored Expr Control"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Format(Rec.Name)) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79756 "NB FOA SysId Flow Control"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(LinesCtl; Rec.KeyLines) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
        Rec.SystemId := CreateGuid();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79757 "NB FOA Stored Flow True"
{
    PageType = List;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(LinesCtl; Rec.KeyLines) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        exit(true);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79758 "NB FOA SysId SF Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
        Rec.SystemId := CreateGuid();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then begin
            Rec.FindSet();
            exit(false);
        end;
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79759 "NB FOA SysId SF Part Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA SysId SF Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79768 "NB FOA Assigned F Part"
{
    PageType = ListPart;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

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
        Log: Codeunit "NB FOA Log";
    begin
        Log.Fill(Rec);
        Rec.FindFirst();
        Rec.KeyLines := 7;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add(Which);
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB FOA Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79769 "NB FOA Assigned F Part Host"
{
    PageType = Card;
    SourceTable = "NB FOA Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB FOA Assigned F Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

codeunit 79790 "NB FOA Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB FOA Log";

    local procedure Initialize()
    var
        Row: Record "NB FOA Row";
        BlobRow: Record "NB FOA Blob Row";
    begin
        Row.DeleteAll();
        BlobRow.DeleteAll();
        Log.Clear();
    end;

    local procedure InsertBlobRows()
    var
        BlobRow: Record "NB FOA Blob Row";
        Index: Integer;
    begin
        for Index := 1 to 3 do begin
            BlobRow.Init();
            BlobRow."No." := 'R' + Format(Index);
            BlobRow.Insert();
        end;
    end;

    local procedure CheckRow(ExpectedRow: Text; Row: Text)
    begin
        if Row <> ExpectedRow then
            Error('row %1, expected %2', Row, ExpectedRow);
    end;

    local procedure CheckFirst(ExpectedAsk: Text; ExpectedRow: Text; Row: Text)
    begin
        if CopyStr(Log.Dump(), 1, StrLen(ExpectedAsk)) <> ExpectedAsk then
            Error('log %1, expected to start with %2', Log.Dump(), ExpectedAsk);
        CheckRow(ExpectedRow, Row);
    end;

    local procedure Check(ExpectedLog: Text; ExpectedRow: Text; Row: Text)
    begin
        if Log.Dump() <> ExpectedLog then
            Error('log %1, expected %2', Log.Dump(), ExpectedLog);
        if Row <> ExpectedRow then
            Error('row %1, expected %2', Row, ExpectedRow);
    end;

    [Test]
    procedure TempList_OpenEdit_False_Served()
    var
        P: TestPage "NB FOA Temp False";
    begin
        Initialize();
        P.OpenEdit();
        Check('=>;=><;R:R1;R:R2;R:R3;R:R1;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure DbList_OpenView_False_Served()
    var
        P: TestPage "NB FOA Db False";
        Row: Record "NB FOA Row";
    begin
        Initialize();
        Log.InsertRows(Row);
        P.OpenView();
        Check('=>;=><;R:R1;R:R2;R:R3;R:R1;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure DbList_OpenEdit_False_KeepsMain()
    var
        P: TestPage "NB FOA Db False";
        Row: Record "NB FOA Row";
    begin
        Initialize();
        Log.InsertRows(Row);
        P.OpenEdit();
        Check('=><;R:R1;R:R2;R:R3;R:R1;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SystemId_OpenView_False_Served()
    var
        P: TestPage "NB FOA SysId False";
    begin
        Initialize();
        P.OpenView();
        Check('=>;=><;R:R1;R:R2;R:R3;R:R1;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SystemId_OpenEdit_False_KeepsMain()
    var
        P: TestPage "NB FOA SysId False";
    begin
        Initialize();
        P.OpenEdit();
        Check('=><;R:R1;R:R2;R:R3;R:R1;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure TempDateFilter_OpenView_False_Served()
    var
        P: TestPage "NB FOA Date False";
    begin
        Initialize();
        P.OpenView();
        Check('=>;=><;R:R1;R:R2;R:R3;R:R1;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure DbDateFilter_OpenView_False_KeepsMain()
    var
        P: TestPage "NB FOA Db Date False";
        Row: Record "NB FOA Row";
    begin
        Initialize();
        Log.InsertRows(Row);
        P.OpenView();
        Check('=><;R:R1;R:R2;R:R3;R:R1;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure DbBlob_OpenView_False_KeepsMain()
    var
        P: TestPage "NB FOA Blob False";
    begin
        Initialize();
        InsertBlobRows();
        P.OpenView();
        Check('=><;R:R1;R:R2;R:R3;R:R1;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure TempFiltered_OpenView_False_Served()
    var
        P: TestPage "NB FOA Filtered False";
    begin
        Initialize();
        P.OpenView();
        Check('=>;=><;R:R1;R:R2;R:R3;R:R1;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure TempFiltered_OpenEdit_False_KeepsMain()
    var
        P: TestPage "NB FOA Filtered False";
    begin
        Initialize();
        P.OpenEdit();
        Check('=><;R:R1;R:R2;R:R3;R:R1;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure DbOnInit_OpenView_False_KeepsMain()
    var
        P: TestPage "NB FOA Init False";
        Row: Record "NB FOA Row";
    begin
        Initialize();
        Log.InsertRows(Row);
        P.OpenView();
        Check('=><;R:R1;R:R2;R:R3;R:R1;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure FindThenFindLast_KeepsMain()
    var
        P: TestPage "NB FOA Two Finds";
    begin
        Initialize();
        P.OpenView();
        Check('=><;R:R1;R:R2;R:R3;R:R1;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure FindMinus_KeepsMain()
    var
        P: TestPage "NB FOA Find Minus";
    begin
        Initialize();
        P.OpenView();
        Check('=><;R:R1;R:R2;R:R3;R:R1;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure WritesRec_KeepsMain()
    var
        P: TestPage "NB FOA Writes";
    begin
        Initialize();
        P.OpenView();
        Check('=><;R:R1;R:R2;R:R3;R:R1;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure ErrorInWhichBranch_KeepsMain()
    var
        P: TestPage "NB FOA Error Branch";
    begin
        Initialize();
        P.OpenView();
        Check('=><;R:R1;R:R2;R:R3;R:R1;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure ErrorAfterExitingCase_Served()
    var
        P: TestPage "NB FOA Error Guard";
    begin
        Initialize();
        P.OpenView();
        Check('=>;=><;R:R1;R:R2;R:R3;R:R1;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure ErrorAfterCaseThatFallsThrough_KeepsMain()
    var
        P: TestPage "NB FOA Error Fallthrough";
    begin
        Initialize();
        P.OpenView();
        Check('=><;R:R1;R:R2;R:R3;R:R1;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SystemIdPart_False_Served()
    var
        P: TestPage "NB FOA Host";
    begin
        Initialize();
        P.OpenView();
        Check('=>;=><;R:R1;R:R2;R:R3;R:R1;', 'R1', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure LastRow_20Rows_Served()
    var
        P: TestPage "NB FOA Last20";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=>;', 'R120', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure LastRow_21Rows_KeepsMain()
    var
        P: TestPage "NB FOA Last21";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R101', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure LastRow_ThenMoves_Served()
    var
        P: TestPage "NB FOA Last3";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=>;', 'R3', P.NoCtl.Value());
        P.First();
        CheckRow('R1', P.NoCtl.Value());
        P.Next();
        CheckRow('R2', P.NoCtl.Value());
        P.Last();
        CheckRow('R3', P.NoCtl.Value());
        P.Previous();
        CheckRow('R2', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure DbLastRow_OpenView_Served()
    var
        P: TestPage "NB FOA Db Last";
        Row: Record "NB FOA Row";
    begin
        Initialize();
        Log.InsertRows(Row);
        P.OpenView();
        CheckFirst('=>;', 'R3', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure DbLastRow_OpenEdit_KeepsMain()
    var
        P: TestPage "NB FOA Db Last";
        Row: Record "NB FOA Row";
    begin
        Initialize();
        Log.InsertRows(Row);
        P.OpenEdit();
        CheckFirst('=><;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure ErrorOnWhich_KeepsMain()
    var
        P: TestPage "NB FOA Error On Which";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SecondAskFindLast_Served()
    var
        P: TestPage "NB FOA Second FindLast";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=>;=><;', 'R3', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SecondAskComparison_KeepsMain()
    var
        P: TestPage "NB FOA Second Compare";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SystemIdFiltered_False_KeepsMain()
    var
        P: TestPage "NB FOA SysId Filtered";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R2', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure DateFiltered_False_KeepsMain()
    var
        P: TestPage "NB FOA Date Filtered";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R2', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure CountFiltered_False_KeepsMain()
    var
        P: TestPage "NB FOA Count Filtered";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R2', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure CountFiltered_PlainBody_KeepsMain()
    var
        P: TestPage "NB FOA Count Plain";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R2', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure LastPart_Alone_Served()
    var
        P: TestPage "NB FOA One Part Host";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=>;', 'R3', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure LastPart_LaterPart_Served()
    var
        P: TestPage "NB FOA Two Part Host";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=>;', 'R3', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure DbSecondAskFindLast_Served()
    var
        P: TestPage "NB FOA Db Second FindLast";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=>;=><;', 'R3', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SecondAskGet_Served()
    var
        P: TestPage "NB FOA Second Get";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=>;=><;', 'R2', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure DbSecondAskGet_Served()
    var
        P: TestPage "NB FOA Db Second Get";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=>;=><;', 'R2', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure FirstAskGet_KeepsMain()
    var
        P: TestPage "NB FOA First Get";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure DbSystemIdFindSet_KeepsMain()
    var
        P: TestPage "NB FOA Db SysId Set";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure DbSystemIdFalseThenLast_KeepsMain()
    var
        P: TestPage "NB FOA Db SysId Last";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure FindSetPart_LaterPart_Served()
    var
        P: TestPage "NB FOA Set Two Part Host";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=>;', 'R1', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure AskWritesGuardGlobal_KeepsMain()
    var
        P: TestPage "NB FOA Ask Writes Guard";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure LastRow_OtherNextBody_KeepsMain()
    var
        P: TestPage "NB FOA Other Next";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure LastPart_OtherNextBody_KeepsMain()
    var
        P: TestPage "NB FOA Other Next Host";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SystemIdSecondAskFindLast_Served()
    var
        P: TestPage "NB FOA SysId Second FindLast";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=>;=><;', 'R3', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SystemIdLonePartGet_Served()
    var
        P: TestPage "NB FOA SysId Get Host";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=>;=><;', 'R2', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SystemIdTwoPartsGet_KeepsMain()
    var
        P: TestPage "NB FOA SysId Get Two Host";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R2', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SystemIdFilteredPartGet_KeepsMain()
    var
        P: TestPage "NB FOA SysId Filtered Get Host";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R2', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SystemIdDbPartGet_KeepsMain()
    var
        P: TestPage "NB FOA SysId Db Get Host";
        Row: Record "NB FOA Row";
    begin
        Initialize();
        Log.InsertRows(Row);
        P.OpenView();
        CheckFirst('=><;', 'R2', P.Lines.NoCtl.Value());
        P.Close();
    end;

    local procedure CountFirstRow()
    var
        Other: Record "NB FOA Other";
    begin
        Other.DeleteAll();
        Other."Row No." := 'R1';
        Other."Line No." := 1;
        Other.Insert();
    end;

    [Test]
    procedure KeyCountPart_Plain_Served()
    var
        P: TestPage "NB FOA Key Count Host";
    begin
        Initialize();
        CountFirstRow();
        P.OpenView();
        CheckFirst('=>;', 'R1', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure KeyCountAssigned_FindSet_KeepsMain()
    var
        P: TestPage "NB FOA Key Assigned Set";
    begin
        Initialize();
        CountFirstRow();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure KeyCountControl_True_Served()
    var
        P: TestPage "NB FOA Key Control";
    begin
        Initialize();
        CountFirstRow();
        P.OpenView();
        CheckFirst('=>;', 'R1', P.NoCtl.Value());
        if StrPos(Log.Dump(), 'R:R1=0') <> 0 then
            Error('log %1', Log.Dump());
        P.Close();
    end;

    [Test]
    procedure SysIdPart_FindSet_Served()
    var
        P: TestPage "NB FOA 79774 Host";
    begin
        Initialize();
        CountFirstRow();
        P.OpenView();
        CheckFirst('=>;', 'R1', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SysIdPart_TrueNoFind_Served()
    var
        P: TestPage "NB FOA 79776 Host";
    begin
        Initialize();
        CountFirstRow();
        P.OpenView();
        CheckFirst('=>;', 'R1', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SysIdPart_FindThenFalse_Served()
    var
        P: TestPage "NB FOA 79778 Host";
    begin
        Initialize();
        CountFirstRow();
        P.OpenView();
        CheckFirst('=>;=><;', 'R1', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SysIdPart_MixedPaths_Served()
    var
        P: TestPage "NB FOA 79780 Host";
    begin
        Initialize();
        CountFirstRow();
        P.OpenView();
        CheckFirst('=>;', 'R1', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure KeyPartFieldControl_Plain_Served()
    var
        P: TestPage "NB FOA 79782 Host";
    begin
        Initialize();
        CountFirstRow();
        P.OpenView();
        CheckFirst('=>;', 'R1', P.Lines.NoCtl.Value());
        if StrPos(Log.Dump(), 'R:R1=0') <> 0 then
            Error('log %1', Log.Dump());
        P.Close();
    end;

    [Test]
    procedure KeyPartFormatControl_Plain_Served()
    var
        P: TestPage "NB FOA 79784 Host";
    begin
        Initialize();
        CountFirstRow();
        P.OpenView();
        CheckFirst('=>;', 'R1', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure KeyPartOtherExpression_Plain_KeepsMain()
    var
        P: TestPage "NB FOA 79786 Host";
    begin
        Initialize();
        CountFirstRow();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure KeyPartFieldControl_Assigned_KeepsMain()
    var
        P: TestPage "NB FOA 79788 Host";
    begin
        Initialize();
        CountFirstRow();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure KeyPartVisibleControl_Plain_KeepsMain()
    var
        P: TestPage "NB FOA 79791 Host";
    begin
        Initialize();
        CountFirstRow();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure KeyPartFieldControl_FindSet_KeepsMain()
    var
        P: TestPage "NB FOA 79793 Host";
    begin
        Initialize();
        CountFirstRow();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure KeyListFormatControl_True_Served()
    var
        P: TestPage "NB FOA 79795 List";
    begin
        Initialize();
        CountFirstRow();
        P.OpenView();
        CheckFirst('=>;', 'R1', P.NoCtl.Value());
        if StrPos(Log.Dump(), 'R:R1=0') = 0 then
            Error('log %1', Log.Dump());
        P.Close();
    end;

    [Test]
    procedure DbKeyListFieldControl_True_KeepsMain()
    var
        P: TestPage "NB FOA 79796 List";
        Row: Record "NB FOA Row";
    begin
        Initialize();
        Log.InsertRows(Row);
        CountFirstRow();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure StoredList_FindSetThenFalse_KeepsMain()
    var
        P: TestPage "NB FOA Stored SetFalse";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SysIdControl_True_KeepsMain()
    var
        P: TestPage "NB FOA SysId Control";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure OtherNextBody_True_KeepsMain()
    var
        P: TestPage "NB FOA Other Next True";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure LastPart_LaterCardPart_KeepsMain()
    var
        P: TestPage "NB FOA Card Part Host";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure StoredFlowControl_False_KeepsMain()
    var
        P: TestPage "NB FOA Stored Flow Control";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure StoredExpressionControl_False_KeepsMain()
    var
        P: TestPage "NB FOA Stored Expr Control";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SysIdOtherFlowControl_False_KeepsMain()
    var
        P: TestPage "NB FOA SysId Flow Control";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure StoredFlowControl_True_MainAsksForward()
    var
        P: TestPage "NB FOA Stored Flow True";
    begin
        Initialize();
        P.OpenView();
        CheckFirst('=>;', 'R1', P.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SysIdPart_FindSetThenFalse_KeepsMain()
    var
        P: TestPage "NB FOA SysId SF Part Host";
    begin
        Initialize();
        CountFirstRow();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.Lines.NoCtl.Value());
        P.Close();
    end;

    [Test]
    procedure KeyPartAssigned_False_KeepsMain()
    var
        P: TestPage "NB FOA Assigned F Part Host";
    begin
        Initialize();
        CountFirstRow();
        P.OpenView();
        CheckFirst('=><;', 'R1', P.Lines.NoCtl.Value());
        P.Close();
    end;
}
