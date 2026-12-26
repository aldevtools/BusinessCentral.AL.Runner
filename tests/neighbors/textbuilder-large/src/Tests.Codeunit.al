// The guard of rendered content looks at every TextBuilder and BigText once one test of the process read a report saved as Html.
// The tests run in this order: the first one reads such a report, the others use a TextBuilder, a BigText or a List after it.
// T08 stands before the refused tests: a test after a refused one carries another assumption.
table 98700 "TBL Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; Txt; Text[50]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

report 98701 "TBL Decl"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './src/TblLayout.docx';

    dataset
    {
        dataitem(Row; "TBL Row") { column(RowId; Id) { } column(RowTxt; Txt) { } }
    }
}

codeunit 98702 "TBL Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Body(): Text
    var
        Row: Record "TBL Row";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        InS: InStream;
        Html: Text;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Txt := 'one';
        Row.Insert();
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(Report::"TBL Decl", '', ReportFormat::Html, OutS);
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        InS.Read(Html);
        exit(Html);
    end;

    local procedure IsTrue(Condition: Boolean; What: Text)
    begin
        if not Condition then
            Error(What);
    end;

    [Test]
    procedure T01_ReadRenderedHtml()
    begin
        IsTrue(Body() <> '', 'the body is empty');
    end;

    [Test]
    procedure T02_AppendLetters()
    var
        Tb: TextBuilder;
        I: Integer;
    begin
        for I := 1 to 1000000 do
            Tb.Append('a');
        IsTrue(Tb.Length() = 1000000, 'length');
        IsTrue(Tb.ToText() = PadStr('', 1000000, 'a'), 'text');
    end;

    [Test]
    procedure T03_AppendLettersWithCapacity()
    var
        Tb: TextBuilder;
        I: Integer;
    begin
        Tb.EnsureCapacity(100000);
        for I := 1 to 20000 do
            Tb.Append('a');
        IsTrue(Tb.Length() = 20000, 'length');
    end;

    [Test]
    procedure T04_BigTextAddText()
    var
        Big: BigText;
        I: Integer;
    begin
        for I := 1 to 20000 do
            Big.AddText('a');
        IsTrue(Big.Length() = 20000, 'length');
    end;

    [Test]
    procedure T08_HalfOfASurrogatePairInABuilder()
    var
        Tb: TextBuilder;
        Source: Text;
        Half: Text;
    begin
        Source := '😀';
        Half := CopyStr(Source, 1, 1);
        Tb.Append(Half);
        Tb.Append(CopyStr(Source, 2, 1));
        IsTrue(Tb.ToText() = Source, 'text');
    end;

    [Test]
    procedure T05_LengthOfBuilderWithRenderedHtml()
    var
        Tb: TextBuilder;
    begin
        Tb.Append('a');
        Tb.Append(Body());
        IsTrue(Tb.Length() > 1, 'length');
    end;

    [Test]
    procedure T06_LengthOfBuilderWithCapacityAndRenderedHtml()
    var
        Tb: TextBuilder;
    begin
        Tb.EnsureCapacity(100000);
        Tb.Append(Body());
        IsTrue(Tb.Length() > 1, 'length');
    end;

    [Test]
    procedure T07_LengthOfBigTextWithRenderedHtml()
    var
        Big: BigText;
    begin
        Big.AddText(Body());
        IsTrue(Big.Length() > 1, 'length');
    end;

    [Test]
    procedure T09_CountOfListWithRenderedHtml()
    var
        L: List of [Text];
    begin
        L.Add('a');
        L.Add(Body());
        IsTrue(L.Contains('a'), 'contains');
    end;
}
