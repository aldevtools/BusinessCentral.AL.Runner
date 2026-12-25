// The readers of a Key row that are objects of their own: a page, an XMLport and a report. A query over Key is
// not here: BC raises "A query cannot be based on a virtual table." when it opens (not implemented by the runner).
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
