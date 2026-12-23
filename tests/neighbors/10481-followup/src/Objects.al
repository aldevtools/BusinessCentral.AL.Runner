table 79700 "NB FOA Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; "Date Filter"; Date) { FieldClass = FlowFilter; }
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
    procedure SystemIdPart_False_KeepsMain()
    var
        P: TestPage "NB FOA Host";
    begin
        Initialize();
        P.OpenView();
        Check('=><;R:R1;R:R2;R:R3;R:R1;', 'R1', P.Lines.NoCtl.Value());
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
}
