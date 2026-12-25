// Every route that hands a field of a record on: the stamp of "IC Checked" (two install routines) leaves the record, so each
// test carries the marks. No test asserts more than main's answer: the marks are what the rows check.
table 50315 "IC At Rows"
{
    fields
    {
        field(1; At; DateTime) { }
        field(2; Same; DateTime) { }
    }
    keys { key(PK; At) { } }
}

tableextension 50316 "IC Checked Routes" extends "IC Checked"
{
    fields
    {
        field(50316; AtRows; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("IC At Rows" where(At = field(SystemCreatedAt)));
        }
        field(50317; Related; DateTime)
        {
            TableRelation = "IC At Rows".At where(Same = field(SystemCreatedAt));
        }
    }
}

page 50343 "IC Checked Card"
{
    PageType = Card;
    SourceTable = "IC Checked";

    layout
    {
        area(Content)
        {
            field(CreatedAt; Rec.SystemCreatedAt) { ApplicationArea = All; }
            part(Rows; "IC At Rows Part")
            {
                ApplicationArea = All;
                SubPageLink = At = field(SystemCreatedAt);
            }
        }
    }
}

page 50344 "IC At Rows Part"
{
    PageType = ListPart;
    SourceTable = "IC At Rows";

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field(At; Rec.At) { ApplicationArea = All; }
            }
        }
    }
}

page 50345 "IC Checked Linked"
{
    PageType = Card;
    SourceTable = "IC Checked";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            part(Rows; "IC At Rows Part")
            {
                ApplicationArea = All;
                SubPageLink = At = field(SystemCreatedAt);
            }
        }
    }
}

xmlport 50346 "IC Checked Export"
{
    Direction = Export;
    Format = VariableText;

    schema
    {
        textelement(Root)
        {
            tableelement(Checked; "IC Checked")
            {
                fieldelement(CreatedAt; Checked.SystemCreatedAt) { }
            }
        }
    }
}

query 50347 "IC Linked To Stamp"
{
    elements
    {
        dataitem(Checked; "IC Checked")
        {
            column(Id; Id) { }
            dataitem(Rows; "IC At Rows")
            {
                DataItemLink = At = Checked.SystemCreatedAt;
                SqlJoinType = LeftOuterJoin;
                column(At; At) { }
            }
        }
    }
}

query 50348 "IC Linked By Stamp"
{
    elements
    {
        dataitem(Rows; "IC At Rows")
        {
            column(At; At) { }
            dataitem(Checked; "IC Checked")
            {
                DataItemLink = SystemCreatedAt = Rows.At;
                SqlJoinType = LeftOuterJoin;
                column(Id; Id) { }
            }
        }
    }
}

report 50349 "IC Checked Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Checked; "IC Checked")
        {
            dataitem(Rows; "IC At Rows")
            {
                DataItemLink = At = field(SystemCreatedAt);
            }
        }
    }
}

page 50350 "IC Checked Captioned"
{
    PageType = Card;
    SourceTable = "IC Checked";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
    }
}

page 50351 "IC At Rows List"
{
    PageType = List;
    SourceTable = "IC At Rows";

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field(At; Rec.At) { ApplicationArea = All; }
            }
        }
    }
}

page 50352 "IC Checked Opener"
{
    PageType = Card;
    SourceTable = "IC Checked";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(OpenRows)
            {
                ApplicationArea = All;
                RunObject = page "IC At Rows List";
                RunPageLink = At = field(SystemCreatedAt);
            }
        }
    }
}

xmlport 50353 "IC Checked Linked Export"
{
    Direction = Export;
    Format = Xml;

    schema
    {
        textelement(Root)
        {
            tableelement(Checked; "IC Checked")
            {
                fieldelement(Id; Checked.Id) { }
                tableelement(Rows; "IC At Rows")
                {
                    LinkTable = Checked;
                    LinkFields = At = field(SystemCreatedAt);
                    fieldelement(At; Rows.At) { }
                }
            }
        }
    }
}

codeunit 50332 "IC Route Tests"
{
    Subtype = Test;

    [Test]
    procedure PageControl_ShowsTheStamp()
    var
        Card: TestPage "IC Checked Card";
    begin
        Card.OpenView();
        if Card.CreatedAt.Value() = '' then
            Error('blank');
    end;

    [Test]
    procedure PagePart_LinkedToTheStamp()
    var
        Card: TestPage "IC Checked Linked";
    begin
        Card.OpenView();
        if Card.Rows.First() then
            Error('a row');
    end;

    [Test]
    procedure XmlPort_ExportsTheStamp()
    var
        Store: Codeunit "Temp Blob";
        Out: OutStream;
    begin
        Store.CreateOutStream(Out);
        Xmlport.Export(Xmlport::"IC Checked Export", Out);
        if not Store.HasValue() then
            Error('empty');
    end;

    [Test]
    procedure FlowField_ConditionOnTheHostsStamp()
    var
        Checked: Record "IC Checked";
    begin
        Checked.Get(1);
        Checked.CalcFields(AtRows);
        if Checked.AtRows <> 0 then
            Error('%1 rows', Checked.AtRows);
    end;

    [Test]
    procedure TableRelation_ConditionOnTheStamp()
    var
        Checked: Record "IC Checked";
    begin
        Checked.Get(1);
        asserterror Checked.Validate(Related, CreateDateTime(20200101D, 0T));
    end;

    [Test]
    procedure TestField_OfTheStamp()
    var
        Checked: Record "IC Checked";
    begin
        Checked.Get(1);
        asserterror Checked.TestField(SystemCreatedAt, CreateDateTime(20200101D, 0T));
    end;

    [Test]
    procedure FieldError_OfTheStamp()
    var
        Checked: Record "IC Checked";
    begin
        Checked.Get(1);
        asserterror Checked.FieldError(SystemCreatedAt);
    end;

    [Test]
    procedure Format_OfTheFieldRef()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"IC Checked");
        Ref.FindFirst();
        if Format(Ref.Field(Ref.SystemCreatedAtNo())) = '' then
            Error('blank');
    end;

    [Test]
    procedure Query_LinkToTheParentsStamp()
    var
        Linked: Query "IC Linked To Stamp";
    begin
        Linked.Open();
        if not Linked.Read() then
            Error('no row');
    end;

    [Test]
    procedure Query_LinkByTheOwnStamp()
    var
        Linked: Query "IC Linked By Stamp";
    begin
        Linked.Open();
        if Linked.Read() then
            Error('a row');
    end;

    [Test]
    procedure Report_LinkToTheParentsStamp()
    begin
        Report.Run(Report::"IC Checked Report", false);
    end;

    // The dependency app's table with one install routine: only install-logs-in-before-tests.
    [Test]
    procedure Next_OverAStampKeySetAfterGet()
    var
        Row: Record "ICD Own";
    begin
        Row.Get(1);
        Row.SetCurrentKey(SystemCreatedAt);
        if Row.Next() <> 1 then
            Error('no next row');
    end;

    [Test]
    procedure Next_OverAStampFilterSetAfterFind()
    var
        Row: Record "ICD Own";
    begin
        Row.FindFirst();
        Row.SetFilter(SystemCreatedAt, '>%1', CreateDateTime(20200101D, 0T));
        if Row.Next() <> 1 then
            Error('no next row');
    end;

    // No stamp in the key or the filters: clean.
    [Test]
    procedure Next_OverOtherFields_IsClean()
    var
        Row: Record "ICD Own";
    begin
        Row.FindFirst();
        Row.SetFilter(Id, '>0');
        if Row.Next() <> 1 then
            Error('no next row');
    end;

    // A row the test wrote, and only such rows in the table: its stamp is no stamp of install code.
    [Test]
    procedure RowOfTheTest_OnThePageAndInTheLoop_IsClean()
    var
        Row: Record "IC At Rows";
        Found: Integer;
    begin
        Row.At := CreateDateTime(20200101D, 0T);
        Row.Insert();
        Row.SetFilter(SystemCreatedAt, '>%1', CreateDateTime(20200101D, 0T));
        if Row.FindSet() then
            repeat
                Found += 1;
            until Row.Next() = 0;
        Row.TestField(SystemCreatedAt);
        if Found <> 1 then
            Error('%1 rows', Found);
    end;

    // Two install routines of a dependency app write the table, no code of this app does.
    [Test]
    procedure DependencyTableOfTwoRoutines_CreatedAt()
    var
        First: Record "ICT Two Routines";
        Second: Record "ICT Two Routines";
    begin
        First.Get(1);
        Second.Get(2);
        if First.SystemCreatedAt > Second.SystemCreatedAt then
            Error('first %1, second %2', First.SystemCreatedAt, Second.SystemCreatedAt);
    end;

    [Test]
    procedure DataCaptionFields_OfTheStamp()
    var
        Card: TestPage "IC Checked Captioned";
    begin
        Card.OpenView();
        if Card.Caption() = '' then
            Error('blank');
    end;

    [Test]
    [HandlerFunctions('AtRowsHandler')]
    procedure RunPageLink_ToTheStamp()
    var
        Card: TestPage "IC Checked Opener";
    begin
        Card.OpenView();
        Card.OpenRows.Invoke();
    end;

    [Test]
    procedure XmlPort_LinkFieldsToTheStamp()
    var
        Store: Codeunit "Temp Blob";
        Out: OutStream;
    begin
        Store.CreateOutStream(Out);
        Xmlport.Export(Xmlport::"IC Checked Linked Export", Out);
        if not Store.HasValue() then
            Error('empty');
    end;

    [PageHandler]
    procedure AtRowsHandler(var Rows: TestPage "IC At Rows List")
    begin
        if Rows.First() then
            Error('a row');
    end;
}
