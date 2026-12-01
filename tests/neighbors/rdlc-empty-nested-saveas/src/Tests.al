// One test per shape, each in a codeunit of its own. The probe's cells (97411-97414) expect what corpus pull request 1717
// measured for report 91748 (WrSaveAsNestedNoRows.al:946-1005): true, no error, nothing written. The others expect main's
// answer.
codeunit 97410 "NBR Save"
{
    procedure BooleanForm(Rep: Integer; Fmt: ReportFormat; Expected: Text)
    var
        TempRow: Record "NBR Row" temporary;
        OutS: OutStream;
        Ok: Boolean;
    begin
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        Ok := Report.SaveAs(Rep, '', Fmt, OutS);
        Check(Format(Ok) + ' ' + GetLastErrorCode() + ' head ' + Head(TempRow), Expected);
    end;

    procedure Statement(Rep: Integer; Fmt: ReportFormat; Expected: Text)
    var
        TempRow: Record "NBR Row" temporary;
        OutS: OutStream;
    begin
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        Report.SaveAs(Rep, '', Fmt, OutS);
        Check('completed ' + GetLastErrorCode() + ' head ' + Head(TempRow), Expected);
    end;

    procedure Head(var TempRow: Record "NBR Row" temporary): Text
    var
        InS: InStream;
        T: Text;
    begin
        TempRow.Data.CreateInStream(InS);
        InS.ReadText(T, 4);
        if T = '' then
            exit('empty');
        exit(T);
    end;

    procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;
}

codeunit 97411 "NBR RdlcNoRows_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure RdlcNoRows_PdfBoolean_TrueNothingWritten()
    var
        Save: Codeunit "NBR Save";
    begin
        Save.BooleanForm(Report::"NBR Rdlc No Rows", ReportFormat::Pdf, 'Yes  head empty');
    end;
}

codeunit 97412 "NBR RdlcNoRows_PdfStatement"
{
    Subtype = Test;

    [Test]
    procedure RdlcNoRows_PdfStatement_NothingWritten()
    var
        Save: Codeunit "NBR Save";
    begin
        Save.Statement(Report::"NBR Rdlc No Rows", ReportFormat::Pdf, 'completed  head empty');
    end;
}

codeunit 97413 "NBR RdlcNoRows_WordBoolean"
{
    Subtype = Test;

    [Test]
    procedure RdlcNoRows_WordBoolean_TrueNothingWritten()
    var
        Save: Codeunit "NBR Save";
    begin
        Save.BooleanForm(Report::"NBR Rdlc No Rows", ReportFormat::Word, 'Yes  head empty');
    end;
}

codeunit 97414 "NBR RdlcNoRows_WordStatement"
{
    Subtype = Test;

    [Test]
    procedure RdlcNoRows_WordStatement_NothingWritten()
    var
        Save: Codeunit "NBR Save";
    begin
        Save.Statement(Report::"NBR Rdlc No Rows", ReportFormat::Word, 'completed  head empty');
    end;
}

codeunit 97415 "NBR RdlcRows_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure RdlcRows_PdfBoolean_MainPlaceholder()
    var
        Save: Codeunit "NBR Save";
    begin
        Save.BooleanForm(Report::"NBR Rdlc Rows", ReportFormat::Pdf, 'Yes  head %PDF');
    end;
}

codeunit 97416 "NBR RdlcViewEmpty_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure RdlcViewEmpty_PdfBoolean_MainPlaceholder()
    var
        Save: Codeunit "NBR Save";
    begin
        Save.BooleanForm(Report::"NBR Rdlc View Empty", ReportFormat::Pdf, 'Yes  head %PDF');
    end;
}

codeunit 97417 "NBR RdlcSkip_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure RdlcSkip_PdfBoolean_MainPlaceholder()
    var
        Save: Codeunit "NBR Save";
    begin
        Save.BooleanForm(Report::"NBR Rdlc Skip", ReportFormat::Pdf, 'Yes  head %PDF');
    end;
}

codeunit 97418 "NBR RdlcThree_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure RdlcThree_PdfBoolean_MainPlaceholder()
    var
        Save: Codeunit "NBR Save";
    begin
        Save.BooleanForm(Report::"NBR Rdlc Three", ReportFormat::Pdf, 'Yes  head %PDF');
    end;
}

codeunit 97419 "NBR RdlcNoRows_XmlBoolean"
{
    Subtype = Test;

    [Test]
    procedure RdlcNoRows_XmlBoolean_MainAnswer()
    var
        Save: Codeunit "NBR Save";
        TempRow: Record "NBR Row" temporary;
        OutS: OutStream;
    begin
        TempRow.Data.CreateOutStream(OutS);
        Save.Check(Format(Report.SaveAs(Report::"NBR Rdlc No Rows", '', ReportFormat::Xml, OutS)), 'Yes');
    end;
}

codeunit 97420 "NBR ExcelNoRows_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure ExcelNoRows_PdfBoolean_MainAnswer()
    var
        Save: Codeunit "NBR Save";
    begin
        Save.BooleanForm(Report::"NBR Excel No Rows", ReportFormat::Pdf, 'No ReportUnsupportedFormat head empty');
    end;
}
