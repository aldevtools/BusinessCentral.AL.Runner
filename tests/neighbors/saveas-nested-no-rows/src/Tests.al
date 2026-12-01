// One test per shape, each in a codeunit of its own (a refused test leaves its codeunit's later tests not run). The probed
// shapes (as Pdf, both forms: 97302 and 97304 whose parent breaks, 97315 and 97316 whose parent's view matches no row, 97305
// whose parent's table is empty; as Word and Html, both forms: 97302 and 97304) expect what corpus pull request 1717
// measured (reports/layouts-word-render/WrSaveAsNestedNoRows.al:203-334, :459-615, :692-938); every other shape keeps
// main's answer: the rows cases (97335, 97336, 97360) main's Pdf, the others main's refusal or answer. Where main refuses, the expectation is the probed answer, so a head that
// served the shape would show as a difference.
codeunit 97329 "NBN Save"
{
    var
        EmptyTxt: Label 'The report couldn’t be generated, because it was empty. Adjust your filters and try again.', Locked = true;

    procedure BooleanForm(Rep: Integer; Fmt: ReportFormat; Expected: Text)
    var
        TempRow: Record "NBN Row" temporary;
        OutS: OutStream;
        Ok: Boolean;
    begin
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        Ok := Report.SaveAs(Rep, '', Fmt, OutS);
        Check(Format(Ok) + ' ' + GetLastErrorCode() + '/' + GetLastErrorText() + ' head ' + Head(TempRow), Expected);
    end;

    procedure Statement(Rep: Integer; Fmt: ReportFormat; Expected: Text)
    var
        TempRow: Record "NBN Row" temporary;
        OutS: OutStream;
    begin
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        asserterror Report.SaveAs(Rep, '', Fmt, OutS);
        Check('raised ' + GetLastErrorCode() + '/' + GetLastErrorText() + ' head ' + Head(TempRow), Expected);
    end;

    procedure Head(var TempRow: Record "NBN Row" temporary): Text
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

    procedure Empty(): Text
    begin
        exit('No ReportResultEmpty/' + EmptyTxt + ' head empty');
    end;

    procedure Raised(): Text
    begin
        exit('raised ReportResultEmpty/' + EmptyTxt + ' head empty');
    end;
}

codeunit 97331 "NBN NestedNoRows_PdfBoolean_F"
{
    Subtype = Test;

    [Test]
    procedure NestedNoRows_PdfBoolean_FalseWithResultEmpty()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN No Rows", ReportFormat::Pdf, Save.Empty());
    end;
}

codeunit 97332 "NBN NestedNoRows_PdfStatement"
{
    Subtype = Test;

    [Test]
    procedure NestedNoRows_PdfStatement_RaisesResultEmpty()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.Statement(Report::"NBN No Rows", ReportFormat::Pdf, Save.Raised());
    end;
}

codeunit 97333 "NBN ThreeNoRows_PdfBoolean_Fa"
{
    Subtype = Test;

    [Test]
    procedure ThreeNoRows_PdfBoolean_FalseWithResultEmpty()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN Three No Rows", ReportFormat::Pdf, Save.Empty());
    end;
}

codeunit 97334 "NBN ThreeNoRows_PdfStatement_"
{
    Subtype = Test;

    [Test]
    procedure ThreeNoRows_PdfStatement_RaisesResultEmpty()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.Statement(Report::"NBN Three No Rows", ReportFormat::Pdf, Save.Raised());
    end;
}

codeunit 97335 "NBN NestedRows_PdfBoolean_Sav"
{
    Subtype = Test;

    [Test]
    procedure NestedRows_PdfBoolean_SavesPdf()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN Rows", ReportFormat::Pdf, 'Yes / head %PDF');
    end;
}

codeunit 97336 "NBN ChildEmpty_PdfBoolean_Sav"
{
    Subtype = Test;

    [Test]
    procedure ChildEmpty_PdfBoolean_SavesPdf()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN Child Empty", ReportFormat::Pdf, 'Yes / head %PDF');
    end;
}

codeunit 97337 "NBN NestedNoRows_WordBoolean_F"
{
    Subtype = Test;

    [Test]
    procedure NestedNoRows_WordBoolean_FalseWithResultEmpty()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN No Rows", ReportFormat::Word, Save.Empty());
    end;
}

codeunit 97338 "NBN NestedNoRows_HtmlStatement"
{
    Subtype = Test;

    [Test]
    procedure NestedNoRows_HtmlStatement_RaisesResultEmpty()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.Statement(Report::"NBN No Rows", ReportFormat::Html, Save.Raised());
    end;
}

codeunit 97339 "NBN NestedNoRows_ExcelBoolean"
{
    Subtype = Test;

    [Test]
    procedure NestedNoRows_ExcelBoolean_MainAnswer()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN No Rows", ReportFormat::Excel, 'No ReportUnsupportedFormat/The Excel output format is not supported by the current report layout format. head empty');
    end;
}

codeunit 97340 "NBN NestedNoRows_XmlBoolean_M"
{
    Subtype = Test;

    [Test]
    procedure NestedNoRows_XmlBoolean_MainAnswer()
    var
        Save: Codeunit "NBN Save";
        TempRow: Record "NBN Row" temporary;
        OutS: OutStream;
    begin
        TempRow.Data.CreateOutStream(OutS);
        Save.Check(Format(Report.SaveAs(Report::"NBN No Rows", '', ReportFormat::Xml, OutS)), 'Yes');
    end;
}

codeunit 97341 "NBN TableEmpty_PdfBoolean_Fal"
{
    Subtype = Test;

    [Test]
    procedure TableEmpty_PdfBoolean_FalseWithResultEmpty()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN Empty Table", ReportFormat::Pdf, Save.Empty());
    end;
}

codeunit 97342 "NBN ConditionalBreak_PdfBoole"
{
    Subtype = Test;

    [Test]
    procedure ConditionalBreak_PdfBoolean_NotMeasured()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN Conditional Break", ReportFormat::Pdf, Save.Empty());
    end;
}

codeunit 97343 "NBN BreakAndPost_PdfBoolean_N"
{
    Subtype = Test;

    [Test]
    procedure BreakAndPost_PdfBoolean_NotMeasured()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN Break And Post", ReportFormat::Pdf, Save.Empty());
    end;
}

codeunit 97344 "NBN RdlcNoRows_PdfBoolean_Mai"
{
    Subtype = Test;

    [Test]
    procedure RdlcNoRows_PdfBoolean_MainPlaceholder()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN Rdlc No Rows", ReportFormat::Pdf, 'Yes / head %PDF');
    end;
}

codeunit 97345 "NBN FourNoRows_PdfBoolean_Not"
{
    Subtype = Test;

    [Test]
    procedure FourNoRows_PdfBoolean_NotMeasured()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN Four No Rows", ReportFormat::Pdf, Save.Empty());
    end;
}

codeunit 97346 "NBN NoRowsPreReport_PdfStatem"
{
    Subtype = Test;

    [Test]
    procedure NoRowsPreReport_PdfStatement_NotMeasured()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.Statement(Report::"NBN No Rows PreReport", ReportFormat::Pdf, Save.Raised());
    end;
}

codeunit 97347 "NBN SiblingsFirstBreaks_PdfBo"
{
    Subtype = Test;

    [Test]
    procedure SiblingsFirstBreaks_PdfBoolean_MainAnswer()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN Siblings First Breaks", ReportFormat::Pdf, 'Yes / head %PDF');
    end;
}

codeunit 97348 "NBN ChildTrigger_PdfBoolean_N"
{
    Subtype = Test;

    [Test]
    procedure ChildTrigger_PdfBoolean_NotMeasured()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN Child Trigger", ReportFormat::Pdf, Save.Empty());
    end;
}

codeunit 97349 "NBN NestedNoRows_VariablePdfB"
{
    Subtype = Test;

    [Test]
    procedure NestedNoRows_VariablePdfBoolean_NotMeasured()
    var
        Save: Codeunit "NBN Save";
        Rep: Report "NBN No Rows";
        TempRow: Record "NBN Row" temporary;
        OutS: OutStream;
    begin
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        Save.Check(Format(Rep.SaveAs('', ReportFormat::Pdf, OutS)) + ' ' + GetLastErrorCode(), 'No ReportResultEmpty');
    end;
}

codeunit 97350 "NBN NestedNoRows_SaveAsPdfFil"
{
    Subtype = Test;

    [Test]
    procedure NestedNoRows_SaveAsPdfFile_NotMeasured()
    var
        Save: Codeunit "NBN Save";
    begin
        ClearLastError();
        Save.Check(Format(Report.SaveAsPdf(Report::"NBN No Rows", 'nbn-no-rows.pdf')) + ' ' + GetLastErrorCode(), 'No ReportResultEmpty');
    end;
}

codeunit 97351 "NBN NestedNoRows_Run_MainAnsw"
{
    Subtype = Test;

    [Test]
    procedure NestedNoRows_Run_MainAnswer()
    var
        Save: Codeunit "NBN Save";
    begin
        Report.Run(Report::"NBN No Rows", false);
    end;
}

codeunit 97352 "NBN OtherTable_PdfBoolean_Not"
{
    Subtype = Test;

    [Test]
    procedure OtherTable_PdfBoolean_NotMeasured()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN Other Table", ReportFormat::Pdf, Save.Empty());
    end;
}

codeunit 97353 "NBN OtherView_PdfBoolean_Not"
{
    Subtype = Test;

    [Test]
    procedure OtherView_PdfBoolean_NotMeasured()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN Other View", ReportFormat::Pdf, Save.Empty());
    end;
}

codeunit 97354 "NBN TableEmpty_PdfStatement_R"
{
    Subtype = Test;

    [Test]
    procedure TableEmpty_PdfStatement_RaisesResultEmpty()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.Statement(Report::"NBN Empty Table", ReportFormat::Pdf, Save.Raised());
    end;
}

codeunit 97355 "NBN ViewEmpty_PdfBoolean_Fals"
{
    Subtype = Test;

    [Test]
    procedure ViewEmpty_PdfBoolean_FalseWithResultEmpty()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN View Empty", ReportFormat::Pdf, Save.Empty());
    end;
}

codeunit 97356 "NBN ViewEmpty_PdfStatement_Ra"
{
    Subtype = Test;

    [Test]
    procedure ViewEmpty_PdfStatement_RaisesResultEmpty()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.Statement(Report::"NBN View Empty", ReportFormat::Pdf, Save.Raised());
    end;
}

codeunit 97357 "NBN ThreeViewEmpty_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure ThreeViewEmpty_PdfBoolean_FalseWithResultEmpty()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN Three View Empty", ReportFormat::Pdf, Save.Empty());
    end;
}

codeunit 97358 "NBN ThreeViewEmpty_PdfStateme"
{
    Subtype = Test;

    [Test]
    procedure ThreeViewEmpty_PdfStatement_RaisesResultEmpty()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.Statement(Report::"NBN Three View Empty", ReportFormat::Pdf, Save.Raised());
    end;
}

codeunit 97359 "NBN OtherEmptyView_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure OtherEmptyView_PdfBoolean_NotMeasured()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN Other Empty View", ReportFormat::Pdf, Save.Empty());
    end;
}

codeunit 97360 "NBN TableWithRow_PdfBoolean_M"
{
    Subtype = Test;

    [Test]
    procedure TableWithRow_PdfBoolean_MainPdf()
    var
        Save: Codeunit "NBN Save";
        Row: Record "NBN Row";
    begin
        Row.Code := 'A';
        Row.Insert();
        Save.BooleanForm(Report::"NBN Empty Table", ReportFormat::Pdf, 'Yes / head %PDF');
    end;
}

codeunit 97361 "NBN NestedNoRows_WordStatement"
{
    Subtype = Test;

    [Test]
    procedure NestedNoRows_WordStatement_RaisesResultEmpty()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.Statement(Report::"NBN No Rows", ReportFormat::Word, Save.Raised());
    end;
}

codeunit 97362 "NBN NestedNoRows_HtmlBoolean_F"
{
    Subtype = Test;

    [Test]
    procedure NestedNoRows_HtmlBoolean_FalseWithResultEmpty()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN No Rows", ReportFormat::Html, Save.Empty());
    end;
}

codeunit 97363 "NBN ThreeNoRows_WordBoolean_F"
{
    Subtype = Test;

    [Test]
    procedure ThreeNoRows_WordBoolean_FalseWithResultEmpty()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN Three No Rows", ReportFormat::Word, Save.Empty());
    end;
}

codeunit 97364 "NBN ThreeNoRows_WordStatement"
{
    Subtype = Test;

    [Test]
    procedure ThreeNoRows_WordStatement_RaisesResultEmpty()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.Statement(Report::"NBN Three No Rows", ReportFormat::Word, Save.Raised());
    end;
}

codeunit 97365 "NBN ThreeNoRows_HtmlBoolean_F"
{
    Subtype = Test;

    [Test]
    procedure ThreeNoRows_HtmlBoolean_FalseWithResultEmpty()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN Three No Rows", ReportFormat::Html, Save.Empty());
    end;
}

codeunit 97366 "NBN ThreeNoRows_HtmlStatement"
{
    Subtype = Test;

    [Test]
    procedure ThreeNoRows_HtmlStatement_RaisesResultEmpty()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.Statement(Report::"NBN Three No Rows", ReportFormat::Html, Save.Raised());
    end;
}

codeunit 97367 "NBN ViewEmpty_WordBoolean_Not"
{
    Subtype = Test;

    [Test]
    procedure ViewEmpty_WordBoolean_NotMeasured()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN View Empty", ReportFormat::Word, Save.Empty());
    end;
}

codeunit 97368 "NBN TableEmpty_HtmlBoolean_No"
{
    Subtype = Test;

    [Test]
    procedure TableEmpty_HtmlBoolean_NotMeasured()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN Empty Table", ReportFormat::Html, Save.Empty());
    end;
}

codeunit 97369 "NBN ThreeNoRows_XmlBoolean_Ma"
{
    Subtype = Test;

    [Test]
    procedure ThreeNoRows_XmlBoolean_MainAnswer()
    var
        Save: Codeunit "NBN Save";
        TempRow: Record "NBN Row" temporary;
        OutS: OutStream;
    begin
        TempRow.Data.CreateOutStream(OutS);
        Save.Check(Format(Report.SaveAs(Report::"NBN Three No Rows", '', ReportFormat::Xml, OutS)), 'Yes');
    end;
}

codeunit 97370 "NBN RdlcNoRows_WordBoolean_Ma"
{
    Subtype = Test;

    [Test]
    procedure RdlcNoRows_WordBoolean_MainAnswer()
    var
        Save: Codeunit "NBN Save";
    begin
        Save.BooleanForm(Report::"NBN Rdlc No Rows", ReportFormat::Word, Save.Empty());
    end;
}
