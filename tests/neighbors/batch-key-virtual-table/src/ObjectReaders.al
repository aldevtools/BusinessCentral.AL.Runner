// The readers of a Key row that are objects of their own: a page, a query, an XMLport and a report.
// A query over Key raises at Open, as every query over a virtual table does (assumption query-over-virtual-table).
codeunit 50105 "KP Object Readers"
{
    Subtype = Test;

    var
        Assert: Codeunit "KP Assert";

    [Test]
    procedure Page_SqlIndexControl()
    var
        Keys: TestPage "KP Keys";
    begin
        Keys.OpenView();
        Keys.Filter.SetFilter(TableNo, Format(Database::"KP Spell"));
        Keys.Filter.SetFilter("No.", '2');
        Assert.AreEqual('City,Name', Keys.SqlIdx.Value(), 'control over SQLIndex');
        Keys.Close();
    end;

    // The primary key of KP B reads Clustered = No because its second key says Clustered = true.
    [Test]
    procedure Page_ClusteredControl()
    var
        Keys: TestPage "KP Keys";
    begin
        Keys.OpenView();
        Keys.Filter.SetFilter(TableNo, Format(Database::"KP B"));
        Keys.Filter.SetFilter("No.", '1');
        Assert.AreEqual(false, Keys.IsClustered.AsBoolean(), 'control over Clustered');
        Keys.Close();
    end;

    [Test]
    procedure Page_RowsOfATemporaryType()
    var
        Keys: TestPage "KP Keys";
        Rows: Integer;
    begin
        Keys.OpenView();
        Keys.Filter.SetFilter(TableNo, Format(Database::"KP T"));
        if Keys.First() then
            repeat
                Rows += 1;
            until not Keys.Next();
        Keys.Close();
        Assert.AreEqual(17, Rows, 'rows of the page');
    end;

    [Test]
    procedure Query_SqlIndexColumn()
    var
        Keys: Query "KP Keys";
    begin
        Keys.SetRange(TableNo, Database::"KP Spell");
        Keys.SetRange(No, 2);
        asserterror Keys.Open();
        Assert.AreEqual('A query cannot be based on a virtual table. Please contact your system administrator.', GetLastErrorText(), 'error of Open');
    end;

    [Test]
    procedure Query_ClusteredColumn()
    var
        Keys: Query "KP Keys";
    begin
        Keys.SetRange(TableNo, Database::"KP B");
        Keys.SetRange(No, 1);
        asserterror Keys.Open();
        Assert.AreEqual('A query cannot be based on a virtual table. Please contact your system administrator.', GetLastErrorText(), 'error of Open');
    end;

    [Test]
    procedure Query_RowsOfATemporaryType()
    var
        Keys: Query "KP Keys";
    begin
        Keys.SetRange(TableNo, Database::"KP T");
        asserterror Keys.Open();
        Assert.AreEqual('A query cannot be based on a virtual table. Please contact your system administrator.', GetLastErrorText(), 'error of Open');
    end;

    [Test]
    procedure Query_FilterOnSqlIndexColumn()
    var
        Keys: Query "KP Key Filter";
    begin
        Keys.SetRange(TableNo, Database::"KP Spell");
        Keys.SetRange(SqlIdx, 'City,Name');
        asserterror Keys.Open();
        Assert.AreEqual('A query cannot be based on a virtual table. Please contact your system administrator.', GetLastErrorText(), 'error of Open');
    end;

    [Test]
    procedure Page_FilterOnSqlIndex()
    var
        Keys: TestPage "KP Keys";
    begin
        Keys.OpenView();
        Keys.Filter.SetFilter(TableNo, Format(Database::"KP Spell"));
        Keys.Filter.SetFilter(SQLIndex, '''City,Name''');
        Keys.First();
        Assert.AreEqual('2', Keys."No.".Value(), 'row of the filter');
        Keys.Close();
    end;

    [Test]
    procedure XmlPort_SqlIndexElement()
    var
        KeyRow: Record "Key";
        Buffer: Record "KP Blob" temporary;
        Out: OutStream;
    begin
        KeyRow.SetRange(TableNo, Database::"KP Spell");
        KeyRow.SetRange("No.", 2);
        Buffer.Data.CreateOutStream(Out);
        Xmlport.Export(Xmlport::"KP Keys", Out, KeyRow);
        CheckText(Buffer);
    end;

    [Test]
    procedure Report_SqlIndexColumn()
    var
        KeyRow: Record "Key";
        Buffer: Record "KP Blob" temporary;
        Ref: RecordRef;
        Out: OutStream;
    begin
        KeyRow.SetRange(TableNo, Database::"KP Spell");
        KeyRow.SetRange("No.", 2);
        Ref.GetTable(KeyRow);
        Buffer.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"KP Keys", '', ReportFormat::Xml, Out, Ref);
        CheckText(Buffer);
    end;

    // The link takes SQLIndex out of the Key row's buffer; no column and no AL code of this report reads it.
    [Test]
    procedure Report_LinkFromSqlIndex()
    var
        KeyRow: Record "Key";
        Linked: Record "KP Linked";
        Buffer: Record "KP Blob" temporary;
        Ref: RecordRef;
        Out: OutStream;
    begin
        Linked.Name := 'City,Name';
        Linked.Insert();
        KeyRow.SetRange(TableNo, Database::"KP Spell");
        KeyRow.SetRange("No.", 2);
        Ref.GetTable(KeyRow);
        Buffer.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"KP Key Link", '', ReportFormat::Xml, Out, Ref);
        CheckText(Buffer);
    end;

    // The lookup takes SQLIndex out of the picked Key row; neither page shows that column.
    [Test]
    [HandlerFunctions('PickTheSpelledKey')]
    procedure Lookup_PicksSqlIndex()
    var
        Picked: TestPage "KP Pick";
    begin
        Picked.OpenNew();
        Picked.Idx.Lookup();
        if Picked.Idx.Value() <> 'City,Name' then
            Error('picked %1', Picked.Idx.Value());
    end;

    [ModalPageHandler]
    procedure PickTheSpelledKey(var Keys: TestPage "KP Key Pick")
    begin
        Keys.Filter.SetFilter(TableNo, Format(Database::"KP Spell"));
        Keys.Filter.SetFilter("No.", '2');
        Keys.First();
        Keys.OK().Invoke();
    end;

    local procedure CheckText(var Buffer: Record "KP Blob" temporary)
    var
        InS: InStream;
        Line: Text;
        All: Text;
    begin
        Buffer.Data.CreateInStream(InS);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            All += Line;
        end;
        if StrPos(All, 'City,Name') = 0 then
            Error('the value is not in the output');
    end;
}

table 50135 "KP Blob"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }

    keys
    {
        key(PK; Id) { }
    }
}

page 50100 "KP Keys"
{
    PageType = List;
    SourceTable = "Key";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(TableNo; Rec.TableNo) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(SqlIdx; Rec.SQLIndex) { ApplicationArea = All; }
                field(IsClustered; Rec.Clustered) { ApplicationArea = All; }
            }
        }
    }
}

query 50100 "KP Keys"
{
    QueryType = Normal;

    elements
    {
        dataitem(KeyRow; "Key")
        {
            column(TableNo; TableNo) { }
            column(No; "No.") { }
            column(SqlIdx; SQLIndex) { }
            column(IsClustered; Clustered) { }
        }
    }
}

query 50101 "KP Key Filter"
{
    QueryType = Normal;

    elements
    {
        dataitem(KeyRow; "Key")
        {
            column(TableNo; TableNo) { }
            column(No; "No.") { }
            filter(SqlIdx; SQLIndex) { }
        }
    }
}

xmlport 50100 "KP Keys"
{
    Direction = Export;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(KeyRow; "Key")
            {
                fieldelement(SqlIdx; KeyRow.SQLIndex) { }
            }
        }
    }
}

report 50100 "KP Keys"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(KeyRow; "Key")
        {
            column(SqlIdx; SQLIndex) { }
        }
    }
}

table 50137 "KP Linked"
{
    fields
    {
        field(1; Name; Text[250]) { }
    }

    keys
    {
        key(PK; Name) { }
    }
}

report 50101 "KP Key Link"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(KeyRow; "Key")
        {
            column(TableNo; TableNo) { }

            dataitem(Linked; "KP Linked")
            {
                DataItemLink = Name = field(SQLIndex);

                column(Name; Name) { }
            }
        }
    }
}

table 50139 "KP Picked"
{
    fields
    {
        field(1; Name; Code[10]) { }
        field(2; Idx; Text[250]) { }
    }

    keys
    {
        key(PK; Name) { }
    }
}

page 50103 "KP Pick"
{
    PageType = Card;
    SourceTable = "KP Picked";

    layout
    {
        area(Content)
        {
            field(Idx; Rec.Idx)
            {
                ApplicationArea = All;
                TableRelation = "Key".SQLIndex;
                LookupPageId = "KP Key Pick";
            }
        }
    }
}

page 50104 "KP Key Pick"
{
    PageType = List;
    SourceTable = "Key";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(TableNo; Rec.TableNo) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
}
