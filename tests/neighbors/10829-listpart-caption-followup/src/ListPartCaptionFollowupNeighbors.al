// Neighbors of the al-runner issue 10829 follow-up (pages/listpart_own_caption.rs). The _Measured tests are shapes of
// cells of corpus PRs 2246 and 2559 and differ by design; every other test changes one fact the gate reads and keeps main's answer.

table 70320 "NB LF Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Doc No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(3; Description; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "Doc No.", "Line No.") { Clustered = true; }
    }
}

table 70321 "NB LF Dcf"
{
    DataClassification = SystemMetadata;
    DataCaptionFields = Description;

    fields
    {
        field(1; "Doc No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(3; Description; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "Doc No.", "Line No.") { Clustered = true; }
    }
}

page 70322 "NB LF Lines"
{
    PageType = ListPart;
    SourceTable = "NB LF Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Doc No."; Rec."Doc No.") { }
                field("Line No."; Rec."Line No.") { }
                field(Description; Rec.Description) { }
            }
        }
    }
}

page 70323 "NB LF Dcf Lines"
{
    PageType = ListPart;
    SourceTable = "NB LF Dcf";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Doc No."; Rec."Doc No.") { }
                field("Line No."; Rec."Line No.") { }
                field(Description; Rec.Description) { }
            }
        }
    }
}

page 70324 "NB LF Set Lines"
{
    PageType = ListPart;
    SourceTable = "NB LF Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Doc No."; Rec."Doc No.") { }
                field("Line No."; Rec."Line No.") { }
                field(Description; Rec.Description) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Caption := 'NB LF Set';
    end;
}

page 70325 "NB LF Set More Lines"
{
    PageType = ListPart;
    SourceTable = "NB LF Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Doc No."; Rec."Doc No.") { }
                field("Line No."; Rec."Line No.") { }
                field(Description; Rec.Description) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Caption := 'NB LF More';
        Rec.SetRange("Doc No.", 'R1');
    end;
}

page 70326 "NB LF Set Var Lines"
{
    PageType = ListPart;
    SourceTable = "NB LF Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Doc No."; Rec."Doc No.") { }
                field("Line No."; Rec."Line No.") { }
                field(Description; Rec.Description) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        T := 'NB LF Var';
        CurrPage.Caption := T;
    end;

    var
        T: Text;
}

page 70327 "NB LF Split Lines"
{
    PageType = ListPart;
    SourceTable = "NB LF Line";
    ApplicationArea = All;
    UsageCategory = None;
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Doc No."; Rec."Doc No.") { }
                field("Line No."; Rec."Line No.") { }
                field(Description; Rec.Description) { }
            }
        }
    }
}

page 70328 "NB LF Set Dcf Lines"
{
    PageType = ListPart;
    SourceTable = "NB LF Dcf";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Doc No."; Rec."Doc No.") { }
                field("Line No."; Rec."Line No.") { }
                field(Description; Rec.Description) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Caption := 'NB LF Set Dcf';
    end;
}

page 70329 "NB LF Var Lines"
{
    PageType = ListPart;
    SourceTable = "NB LF Line";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Doc No."; Rec."Doc No.") { }
                field(Note; Note) { }
            }
        }
    }

    var
        Note: Text;
}

page 70331 "NB LF Fdcf Lines"
{
    PageType = ListPart;
    SourceTable = "NB LF Line";
    DataCaptionFields = "Doc No.";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Doc No."; Rec."Doc No.") { }
                field("Line No."; Rec."Line No.") { }
                field(Description; Rec.Description) { }
            }
        }
    }
}

page 70332 "NB LF Fdcf Set Lines"
{
    PageType = ListPart;
    SourceTable = "NB LF Line";
    DataCaptionFields = "Doc No.";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Doc No."; Rec."Doc No.") { }
                field("Line No."; Rec."Line No.") { }
                field(Description; Rec.Description) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Caption := 'NB LF Fdcf';
    end;
}

page 70333 "NB LF Blank Lines"
{
    PageType = ListPart;
    SourceTable = "NB LF Line";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Doc No."; Rec."Doc No.") { }
                field("Line No."; Rec."Line No.") { }
                field(Description; Rec.Description) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Caption := '';
    end;
}

codeunit 70330 "NB LF Tests"
{
    Subtype = Test;

    [Test]
    procedure NewAfterOpenEdit_Measured()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        P.OpenEdit();
        P.New();
        Check(P.Caption(), 'NB LF Lines - 0');
    end;

    [Test]
    procedure SetValueDescription_Measured()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        P.OpenEdit();
        P.Description.SetValue('X1');
        Check(P.Caption(), 'NB LF Lines - R1 ∙ 10000');
    end;

    [Test]
    procedure CurrPageCaption_Measured()
    var
        P: TestPage "NB LF Set Lines";
    begin
        Initialize();
        P.OpenView();
        Check(P.Caption(), 'NB LF Set - R1 ∙ 10000');
    end;

    [Test]
    procedure NewAfterOpenEdit_AutoSplitKey_KeepsMain()
    var
        P: TestPage "NB LF Split Lines";
    begin
        Initialize();
        P.OpenEdit();
        P.New();
        Check(P.Caption(), 'NB LF Split Lines');
    end;

    [Test]
    procedure NewAfterOpenEdit_TableDcf_KeepsMain()
    var
        P: TestPage "NB LF Dcf Lines";
    begin
        Initialize();
        P.OpenEdit();
        P.New();
        Check(P.Caption(), 'NB LF Dcf Lines');
    end;

    [Test]
    procedure SetValueKeyField_KeepsMain()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        P.OpenEdit();
        P."Line No.".SetValue(15000);
        Check(P.Caption(), 'NB LF Lines');
    end;

    [Test]
    procedure SetValueVariable_KeepsMain()
    var
        P: TestPage "NB LF Var Lines";
    begin
        Initialize();
        P.OpenEdit();
        P.Note.SetValue('X1');
        Check(P.Caption(), 'NB LF Var Lines - R1 ∙ 10000');
    end;

    [Test]
    procedure SetValueAfterOpenNew_KeepsMain()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        P.OpenNew();
        P.Description.SetValue('X1');
        Check(P.Caption(), 'NB LF Lines');
    end;

    [Test]
    procedure SetValueTableDcf_KeepsMain()
    var
        P: TestPage "NB LF Dcf Lines";
    begin
        Initialize();
        P.OpenEdit();
        P.Description.SetValue('X1');
        Check(P.Caption(), 'NB LF Dcf Lines');
    end;

    [Test]
    procedure CurrPageCaption_OpenEdit_KeepsMain()
    var
        P: TestPage "NB LF Set Lines";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.Caption(), 'NB LF Set');
    end;

    [Test]
    procedure CurrPageCaption_MoreInOnOpenPage_KeepsMain()
    var
        P: TestPage "NB LF Set More Lines";
    begin
        Initialize();
        P.OpenView();
        Check(P.Caption(), 'NB LF More');
    end;

    [Test]
    procedure CurrPageCaption_Variable_KeepsMain()
    var
        P: TestPage "NB LF Set Var Lines";
    begin
        Initialize();
        P.OpenView();
        Check(P.Caption(), 'NB LF Var');
    end;

    [Test]
    procedure CurrPageCaption_TableDcf_KeepsMain()
    var
        P: TestPage "NB LF Set Dcf Lines";
    begin
        Initialize();
        P.OpenView();
        Check(P.Caption(), 'NB LF Set Dcf');
    end;

    [Test]
    procedure CurrPageCaption_SetValue_KeepsMain()
    var
        P: TestPage "NB LF Set Lines";
    begin
        Initialize();
        P.OpenEdit();
        P.Description.SetValue('X1');
        Check(P.Caption(), 'NB LF Set');
    end;

    [Test]
    procedure NewOverNoRow_Measured()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        EmptyLines();
        P.OpenEdit();
        P.New();
        Check(P.Caption(), 'NB LF Lines - 0');
    end;

    [Test]
    procedure OpenEditOverNoRow_Measured()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        EmptyLines();
        P.OpenEdit();
        Check(P.Caption(), 'NB LF Lines - 0');
    end;

    [Test]
    procedure NewThenSetDescription_Measured()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        P.OpenEdit();
        P.New();
        P.Description.SetValue('X1');
        Check(P.Caption(), 'NB LF Lines - 0');
    end;

    [Test]
    procedure FdcfFilter_SetValue_Measured()
    var
        P: TestPage "NB LF Fdcf Lines";
    begin
        Initialize();
        P.OpenEdit();
        P.Filter.SetFilter("Doc No.", 'R1');
        P.Description.SetValue('X1');
        Check(P.Caption(), 'NB LF Fdcf Lines - R1 ∙ 10000');
    end;

    [Test]
    procedure FdcfFilter_CurrPageCaption_Measured()
    var
        P: TestPage "NB LF Fdcf Set Lines";
    begin
        Initialize();
        P.OpenView();
        P.Filter.SetFilter("Doc No.", 'R1');
        Check(P.Caption(), 'NB LF Fdcf - R1 ∙ 10000');
    end;

    [Test]
    procedure BlankCurrPageCaption_Measured()
    var
        P: TestPage "NB LF Blank Lines";
    begin
        Initialize();
        P.OpenView();
        Check(P.Caption(), ' - R1 ∙ 10000');
    end;

    [Test]
    procedure NewAfterOpenEdit_PageDcf_KeepsMain()
    var
        P: TestPage "NB LF Fdcf Lines";
    begin
        Initialize();
        P.OpenEdit();
        P.New();
        Check(P.Caption(), 'NB LF Fdcf Lines');
    end;

    [Test]
    procedure OpenEditOverNoRow_PageDcf_KeepsMain()
    var
        P: TestPage "NB LF Fdcf Lines";
    begin
        Initialize();
        EmptyLines();
        P.OpenEdit();
        Check(P.Caption(), 'NB LF Fdcf Lines');
    end;

    [Test]
    procedure OpenEditOverNoRow_SetVariable_KeepsMain()
    var
        P: TestPage "NB LF Var Lines";
    begin
        Initialize();
        EmptyLines();
        P.OpenEdit();
        P.Note.SetValue('X1');
        Check(P.Caption(), 'NB LF Var Lines');
    end;

    [Test]
    procedure NewThenSetLineNoZero_KeepsMain()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        P.OpenEdit();
        P.New();
        P."Line No.".SetValue(0);
        Check(P.Caption(), 'NB LF Lines');
    end;

    [Test]
    procedure NewThenSetDocNoBlank_KeepsMain()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        P.OpenEdit();
        P.New();
        P."Doc No.".SetValue('');
        Check(P.Caption(), 'NB LF Lines');
    end;

    [Test]
    procedure OpenEditOverNoRow_Filter_Measured()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        P.OpenEdit();
        P.Filter.SetFilter(Description, 'NONE');
        Check(P.Caption(), 'NB LF Lines - 0');
    end;

    [Test]
    procedure NewThenPrevious_Measured()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        EmptyLines();
        P.OpenEdit();
        P.New();
        if P.Previous() then;
        Check(P.Caption(), 'NB LF Lines - 0');
    end;

    [Test]
    procedure NewThenFirst_Measured()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        EmptyLines();
        P.OpenEdit();
        P.New();
        if P.First() then;
        Check(P.Caption(), 'NB LF Lines - 0');
    end;

    [Test]
    procedure OpenEditOverNoRow_ManyReads_Measured()
    var
        P: TestPage "NB LF Lines";
        I: Integer;
    begin
        Initialize();
        EmptyLines();
        P.OpenEdit();
        for I := 1 to 300 do
            Check(P.Caption(), 'NB LF Lines - 0');
    end;

    [Test]
    procedure NewThenManyReads_Measured()
    var
        P: TestPage "NB LF Lines";
        I: Integer;
    begin
        Initialize();
        EmptyLines();
        P.OpenEdit();
        P.New();
        for I := 1 to 300 do
            Check(P.Caption(), 'NB LF Lines - 0');
    end;

    [Test]
    procedure NewThenFilterNoRow_KeepsMain()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        P.OpenEdit();
        P.New();
        P.Filter.SetFilter(Description, 'NONE');
        Check(P.Caption(), 'NB LF Lines');
    end;

    [Test]
    procedure OpenEditOverNoRowAscending_KeepsMain()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        EmptyLines();
        P.OpenEdit();
        P.Filter.Ascending(false);
        Check(P.Caption(), 'NB LF Lines');
    end;

    [Test]
    procedure NewThenAscending_KeepsMain()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        EmptyLines();
        P.OpenEdit();
        P.New();
        P.Filter.Ascending(false);
        Check(P.Caption(), 'NB LF Lines');
    end;

    [Test]
    procedure OpenEditOverNoRowSetCurrentKey_KeepsMain()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        EmptyLines();
        P.OpenEdit();
        P.Filter.SetCurrentKey("Doc No.", "Line No.");
        Check(P.Caption(), 'NB LF Lines');
    end;

    [Test]
    procedure NewThenSetCurrentKey_KeepsMain()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        EmptyLines();
        P.OpenEdit();
        P.New();
        P.Filter.SetCurrentKey("Doc No.", "Line No.");
        Check(P.Caption(), 'NB LF Lines');
    end;

    [Test]
    procedure OpenNewThenTypedRead_KeepsMain()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        P.OpenNew();
        if P."Line No.".AsInteger() = 0 then;
        Check(P.Caption(), 'New - NB LF Lines - 0');
    end;

    [Test]
    procedure OpenEditSortThenNew_KeepsMain()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        P.OpenEdit();
        P.Filter.Ascending(false);
        P.New();
        Check(P.Caption(), 'NB LF Lines');
    end;

    [Test]
    procedure NewThenFirstThenFilterNoRow_KeepsMain()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        P.OpenEdit();
        P.New();
        if P.First() then;
        P.Filter.SetFilter(Description, 'NONE');
        Check(P.Caption(), 'NB LF Lines');
    end;

    [Test]
    procedure LastThenFilterNoRow_KeepsMain()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        P.OpenEdit();
        if P.Last() then;
        P.Filter.SetFilter(Description, 'NONE');
        Check(P.Caption(), 'NB LF Lines');
    end;

    [Test]
    procedure OpenEditOverNoRow_First_Measured()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        EmptyLines();
        P.OpenEdit();
        if P.First() then;
        Check(P.Caption(), 'NB LF Lines - 0');
    end;

    [Test]
    procedure OpenEditOverNoRow_Last_Measured()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        EmptyLines();
        P.OpenEdit();
        if P.Last() then;
        Check(P.Caption(), 'NB LF Lines - 0');
    end;

    [Test]
    procedure OpenEditOverNoRow_Next_Measured()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        EmptyLines();
        P.OpenEdit();
        if P.Next() then;
        Check(P.Caption(), 'NB LF Lines - 0');
    end;

    [Test]
    procedure OpenEditOverNoRow_Previous_Measured()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        EmptyLines();
        P.OpenEdit();
        if P.Previous() then;
        Check(P.Caption(), 'NB LF Lines - 0');
    end;

    [Test]
    procedure OpenEditOverNoRow_GoToKey_Measured()
    var
        P: TestPage "NB LF Lines";
    begin
        Initialize();
        EmptyLines();
        P.OpenEdit();
        if P.GoToKey('R1', 10000) then;
        Check(P.Caption(), 'NB LF Lines - 0');
    end;

    local procedure EmptyLines()
    var
        Line: Record "NB LF Line";
    begin
        Line.DeleteAll();
    end;

    local procedure Initialize()
    var
        Line: Record "NB LF Line";
        Dcf: Record "NB LF Dcf";
    begin
        Line.DeleteAll();
        Dcf.DeleteAll();
        Line."Doc No." := 'R1';
        Line."Line No." := 10000;
        Line.Description := 'D11';
        Line.Insert();
        Dcf."Doc No." := 'R1';
        Dcf."Line No." := 10000;
        Dcf.Description := 'D11';
        Dcf.Insert();
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;
}
