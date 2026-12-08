// Neighbors of the TestPage.Close() of a page whose save of the changed row fails with an AL error (al-vm
// pages/close_save_failed.rs). Pinned on a Card by corpus testpage/lifecycle/Y67CloseSaveError.al:239-428; measured on the
// other page types by the probe of corpus PR 2066 (assumption close-save-error-page-types). Each test: OpenEdit on the stored
// row R1, a SetValue whose save fails, then Close() raises the error with the code TestWrapped, a second Close() succeeds and
// the row stays as stored.

table 51960 "NLC Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    begin
        if Rec.Name = 'FAILMOD' then
            Error('Table modify refused for %1.', Rec."Code");
    end;
}

page 51962 "NLC Card"
{
    PageType = Card;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;
}

page 51963 "NLC List"
{
    PageType = List;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;
}

page 51964 "NLC Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;
}

page 51965 "NLC ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;
}

page 51966 "NLC Document"
{
    PageType = Document;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;
}

page 51967 "NLC ListPart"
{
    PageType = ListPart;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;
}

page 51968 "NLC CardPart"
{
    PageType = CardPart;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;
}

page 51969 "NLC Navigate"
{
    PageType = NavigatePage;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;
}

page 51970 "NLC StdDialog"
{
    PageType = StandardDialog;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;
}

page 51971 "NLC Confirm"
{
    PageType = ConfirmationDialog;
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;
}

page 51972 "NLC NoType"
{
    SourceTable = "NLC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Name = 'FAILPAGE' then
            Error('Page modify refused for %1.', Rec."Code");
        exit(true);
    end;
}

codeunit 51961 "NLC Tests"
{
    Subtype = Test;

    [Test]
    procedure Card_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
    begin
        Steps.FailingCloseCard('FAILMOD', 'Table modify refused for R1.');
    end;

    [Test]
    procedure List_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
    begin
        Steps.FailingCloseList('FAILMOD', 'Table modify refused for R1.');
    end;

    [Test]
    procedure Worksheet_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
    begin
        Steps.FailingCloseWorksheet('FAILMOD', 'Table modify refused for R1.');
    end;

    [Test]
    procedure ListPlus_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
    begin
        Steps.FailingCloseListPlus('FAILMOD', 'Table modify refused for R1.');
    end;

    [Test]
    procedure Document_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
    begin
        Steps.FailingCloseDocument('FAILMOD', 'Table modify refused for R1.');
    end;

    [Test]
    procedure ListPart_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
    begin
        Steps.FailingCloseListPart('FAILMOD', 'Table modify refused for R1.');
    end;

    [Test]
    procedure CardPart_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
    begin
        Steps.FailingCloseCardPart('FAILMOD', 'Table modify refused for R1.');
    end;

    [Test]
    procedure Navigate_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
    begin
        Steps.FailingCloseNavigate('FAILMOD', 'Table modify refused for R1.');
    end;

    [Test]
    procedure StdDialog_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
    begin
        Steps.FailingCloseStdDialog('FAILMOD', 'Table modify refused for R1.');
    end;

    [Test]
    procedure List_PageModifyError()
    var
        Steps: Codeunit "NLC Steps";
    begin
        Steps.FailingCloseList('FAILPAGE', 'Page modify refused for R1.');
    end;

    [Test]
    procedure List_CleanSave()
    var
        Steps: Codeunit "NLC Steps";
        P: TestPage "NLC List";
        Row: Record "NLC Row";
    begin
        Steps.Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue('fine');
        P.Close();
        Steps.Check('stored', Steps.StoredName(), 'fine');
    end;
}

// The page types the runner refuses at the Close (not measured), in a codeunit of their own so that no other test runs
// after a refused one.
codeunit 51973 "NLC Refused Tests"
{
    Subtype = Test;

    [Test]
    procedure Confirm_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
    begin
        Steps.FailingCloseConfirm('FAILMOD', 'Table modify refused for R1.');
    end;

    [Test]
    procedure NoType_TableModifyError()
    var
        Steps: Codeunit "NLC Steps";
    begin
        Steps.FailingCloseNoType('FAILMOD', 'Table modify refused for R1.');
    end;
}

codeunit 51974 "NLC Steps"
{
    procedure FailingCloseCard(NewName: Text; Expected: Text)
    var
        P: TestPage "NLC Card";
        Row: Record "NLC Row";
    begin
        Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue(NewName);
        asserterror P.Close();
        Check('close error', GetLastErrorText() + '|' + GetLastErrorCode(), Expected + '|TestWrapped');
        ClearLastError();
        P.Close();
        Check('stored', StoredName(), 'start');
    end;

    procedure FailingCloseList(NewName: Text; Expected: Text)
    var
        P: TestPage "NLC List";
        Row: Record "NLC Row";
    begin
        Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue(NewName);
        asserterror P.Close();
        Check('close error', GetLastErrorText() + '|' + GetLastErrorCode(), Expected + '|TestWrapped');
        ClearLastError();
        P.Close();
        Check('stored', StoredName(), 'start');
    end;

    procedure FailingCloseWorksheet(NewName: Text; Expected: Text)
    var
        P: TestPage "NLC Worksheet";
        Row: Record "NLC Row";
    begin
        Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue(NewName);
        asserterror P.Close();
        Check('close error', GetLastErrorText() + '|' + GetLastErrorCode(), Expected + '|TestWrapped');
        ClearLastError();
        P.Close();
        Check('stored', StoredName(), 'start');
    end;

    procedure FailingCloseListPlus(NewName: Text; Expected: Text)
    var
        P: TestPage "NLC ListPlus";
        Row: Record "NLC Row";
    begin
        Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue(NewName);
        asserterror P.Close();
        Check('close error', GetLastErrorText() + '|' + GetLastErrorCode(), Expected + '|TestWrapped');
        ClearLastError();
        P.Close();
        Check('stored', StoredName(), 'start');
    end;

    procedure FailingCloseDocument(NewName: Text; Expected: Text)
    var
        P: TestPage "NLC Document";
        Row: Record "NLC Row";
    begin
        Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue(NewName);
        asserterror P.Close();
        Check('close error', GetLastErrorText() + '|' + GetLastErrorCode(), Expected + '|TestWrapped');
        ClearLastError();
        P.Close();
        Check('stored', StoredName(), 'start');
    end;

    procedure FailingCloseListPart(NewName: Text; Expected: Text)
    var
        P: TestPage "NLC ListPart";
        Row: Record "NLC Row";
    begin
        Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue(NewName);
        asserterror P.Close();
        Check('close error', GetLastErrorText() + '|' + GetLastErrorCode(), Expected + '|TestWrapped');
        ClearLastError();
        P.Close();
        Check('stored', StoredName(), 'start');
    end;

    procedure FailingCloseCardPart(NewName: Text; Expected: Text)
    var
        P: TestPage "NLC CardPart";
        Row: Record "NLC Row";
    begin
        Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue(NewName);
        asserterror P.Close();
        Check('close error', GetLastErrorText() + '|' + GetLastErrorCode(), Expected + '|TestWrapped');
        ClearLastError();
        P.Close();
        Check('stored', StoredName(), 'start');
    end;

    procedure FailingCloseNavigate(NewName: Text; Expected: Text)
    var
        P: TestPage "NLC Navigate";
        Row: Record "NLC Row";
    begin
        Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue(NewName);
        asserterror P.Close();
        Check('close error', GetLastErrorText() + '|' + GetLastErrorCode(), Expected + '|TestWrapped');
        ClearLastError();
        P.Close();
        Check('stored', StoredName(), 'start');
    end;

    procedure FailingCloseStdDialog(NewName: Text; Expected: Text)
    var
        P: TestPage "NLC StdDialog";
        Row: Record "NLC Row";
    begin
        Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue(NewName);
        asserterror P.Close();
        Check('close error', GetLastErrorText() + '|' + GetLastErrorCode(), Expected + '|TestWrapped');
        ClearLastError();
        P.Close();
        Check('stored', StoredName(), 'start');
    end;

    procedure FailingCloseConfirm(NewName: Text; Expected: Text)
    var
        P: TestPage "NLC Confirm";
        Row: Record "NLC Row";
    begin
        Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue(NewName);
        asserterror P.Close();
        Check('close error', GetLastErrorText() + '|' + GetLastErrorCode(), Expected + '|TestWrapped');
        ClearLastError();
        P.Close();
        Check('stored', StoredName(), 'start');
    end;

    procedure FailingCloseNoType(NewName: Text; Expected: Text)
    var
        P: TestPage "NLC NoType";
        Row: Record "NLC Row";
    begin
        Seed();
        Row.Get('R1');
        P.OpenEdit();
        P.GoToRecord(Row);
        P.Name.SetValue(NewName);
        asserterror P.Close();
        Check('close error', GetLastErrorText() + '|' + GetLastErrorCode(), Expected + '|TestWrapped');
        ClearLastError();
        P.Close();
        Check('stored', StoredName(), 'start');
    end;

    procedure Seed()
    var
        Row: Record "NLC Row";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        // asserterror rolls the transaction back: the seeded row is committed (as Seed of Y67CloseSaveError.al:137).
        Commit();
    end;

    procedure StoredName(): Text
    var
        Row: Record "NLC Row";
    begin
        Row.Get('R1');
        exit(Row.Name);
    end;

    procedure Check(What: Text; Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;
}
