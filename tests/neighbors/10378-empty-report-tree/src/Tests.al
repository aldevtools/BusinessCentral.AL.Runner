// One test per shape, each in a codeunit of its own (a refused test leaves its codeunit's later tests not run). The expectation is
// what BC answers: the empty-report error where every top-level item yields no row (corpus pull requests 1717 and 1991), a Pdf
// where a top-level item gives a row, the dataset as Xml, and for the shapes no cell measures the empty-report answer of the
// rule, so a head that served one would show as a difference.
codeunit 97498 "NBT Save"
{
    procedure Run(Rep: Integer; Fmt: ReportFormat; Form: Text; Expected: Text)
    var
        TempRow: Record "NBT Row" temporary;
        OutS: OutStream;
        Ok: Boolean;
        Actual: Text;
    begin
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        case Form of
            'Boolean':
                begin
                    Ok := Report.SaveAs(Rep, '', Fmt, OutS);
                    Actual := Format(Ok) + ' ' + GetLastErrorCode() + '/' + GetLastErrorText();
                end;
            'Statement':
                begin
                    asserterror Report.SaveAs(Rep, '', Fmt, OutS);
                    Actual := 'raised ' + GetLastErrorCode() + '/' + GetLastErrorText();
                end;
            'Completed':
                begin
                    Report.SaveAs(Rep, '', Fmt, OutS);
                    Actual := 'completed ' + GetLastErrorCode() + '/' + GetLastErrorText();
                end;
        end;
        Actual += ' written ' + Format(TempRow.Data.HasValue()) + ' head ' + Head(TempRow, Fmt);
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    local procedure Head(var TempRow: Record "NBT Row" temporary; Fmt: ReportFormat): Text
    var
        InS: InStream;
        T: Text;
    begin
        if not TempRow.Data.HasValue() then
            exit('empty');
        if Fmt <> ReportFormat::Pdf then
            exit('');
        TempRow.Data.CreateInStream(InS);
        InS.ReadText(T, 4);
        exit(T);
    end;
}

codeunit 97421 "NBT Branch_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure Branch_PdfBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT Branch", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97422 "NBT Branch_PdfStatement"
{
    Subtype = Test;

    [Test]
    procedure Branch_PdfStatement_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT Branch", ReportFormat::Pdf, 'Statement', 'raised ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97423 "NBT Branch_WordBoolean"
{
    Subtype = Test;

    [Test]
    procedure Branch_WordBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT Branch", ReportFormat::Word, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97424 "NBT Branch_WordStatement"
{
    Subtype = Test;

    [Test]
    procedure Branch_WordStatement_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT Branch", ReportFormat::Word, 'Statement', 'raised ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97425 "NBT Branch_HtmlBoolean"
{
    Subtype = Test;

    [Test]
    procedure Branch_HtmlBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT Branch", ReportFormat::Html, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97426 "NBT Branch_HtmlStatement"
{
    Subtype = Test;

    [Test]
    procedure Branch_HtmlStatement_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT Branch", ReportFormat::Html, 'Statement', 'raised ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97427 "NBT Branch_XmlBoolean"
{
    Subtype = Test;

    [Test]
    procedure Branch_XmlBoolean_Dataset()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT Branch", ReportFormat::Xml, 'Boolean', 'Yes / written Yes head ');
    end;
}

codeunit 97428 "NBT Rows_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure Rows_PdfBoolean_Pdf()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT Rows", ReportFormat::Pdf, 'Boolean', 'Yes / written Yes head %PDF');
    end;
}

codeunit 97429 "NBT KidsBreak_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure KidsBreak_PdfBoolean_Pdf()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT KidsBreak", ReportFormat::Pdf, 'Boolean', 'Yes / written Yes head %PDF');
    end;
}

codeunit 97430 "NBT NestParent_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure NestParent_PdfBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT NestParent", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97431 "NBT NestParent_PdfStatement"
{
    Subtype = Test;

    [Test]
    procedure NestParent_PdfStatement_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT NestParent", ReportFormat::Pdf, 'Statement', 'raised ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97432 "NBT Deep_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure Deep_PdfBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT Deep", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97433 "NBT Deep_PdfStatement"
{
    Subtype = Test;

    [Test]
    procedure Deep_PdfStatement_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT Deep", ReportFormat::Pdf, 'Statement', 'raised ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97434 "NBT Tops_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure Tops_PdfBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT Tops", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97435 "NBT Tops_PdfStatement"
{
    Subtype = Test;

    [Test]
    procedure Tops_PdfStatement_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT Tops", ReportFormat::Pdf, 'Statement', 'raised ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97436 "NBT T1Only_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure T1Only_PdfBoolean_Pdf()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT T1Only", ReportFormat::Pdf, 'Boolean', 'Yes / written Yes head %PDF');
    end;
}

codeunit 97437 "NBT T2Only_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure T2Only_PdfBoolean_Pdf()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT T2Only", ReportFormat::Pdf, 'Boolean', 'Yes / written Yes head %PDF');
    end;
}

codeunit 97438 "NBT Three_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure Three_PdfBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT Three", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97439 "NBT Three_PdfStatement"
{
    Subtype = Test;

    [Test]
    procedure Three_PdfStatement_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT Three", ReportFormat::Pdf, 'Statement', 'raised ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97440 "NBT Four_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure Four_PdfBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT Four", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97441 "NBT FourBranch_PdfStatement"
{
    Subtype = Test;

    [Test]
    procedure FourBranch_PdfStatement_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT FourBranch", ReportFormat::Pdf, 'Statement', 'raised ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97442 "NBT ThreeTops_WordBoolean"
{
    Subtype = Test;

    [Test]
    procedure ThreeTops_WordBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT ThreeTops", ReportFormat::Word, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97443 "NBT RdlcBranch_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure RdlcBranch_PdfBoolean_TrueNothing()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT RdlcBranch", ReportFormat::Pdf, 'Boolean', 'Yes / written No head empty');
    end;
}

codeunit 97444 "NBT RdlcBranch_WordStatement"
{
    Subtype = Test;

    [Test]
    procedure RdlcBranch_WordStatement_NothingWritten()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT RdlcBranch", ReportFormat::Word, 'Completed', 'completed / written No head empty');
    end;
}

codeunit 97445 "NBT RdlcDeep_WordBoolean"
{
    Subtype = Test;

    [Test]
    procedure RdlcDeep_WordBoolean_TrueNothing()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT RdlcDeep", ReportFormat::Word, 'Boolean', 'Yes / written No head empty');
    end;
}

codeunit 97446 "NBT ViewEmpty_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure ViewEmpty_PdfBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT ViewEmpty", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97447 "NBT TopsViewEmpty_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure TopsViewEmpty_PdfBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT TopsViewEmpty", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97448 "NBT ViewEmpty_WordBoolean"
{
    Subtype = Test;

    [Test]
    procedure ViewEmpty_WordBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT ViewEmpty", ReportFormat::Word, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97449 "NBT Mixed_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure Mixed_PdfBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT Mixed", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97450 "NBT ChildTrigger_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure ChildTrigger_PdfBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT ChildTrigger", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97451 "NBT ChildOtherView_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure ChildOtherView_PdfBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT ChildOtherView", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97452 "NBT TopTrigger_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure TopTrigger_PdfBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT TopTrigger", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97470 "NBT ViewTable_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure ViewTable_PdfBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT ViewTable", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97471 "NBT TableView_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure TableView_PdfBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT TableView", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97472 "NBT BreakTable_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure BreakTable_PdfBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT BreakTable", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97473 "NBT TableBreak_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure TableBreak_PdfBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT TableBreak", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97474 "NBT ViewBreak_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure ViewBreak_PdfBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT ViewBreak", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97475 "NBT TableTable_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure TableTable_PdfBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT TableTable", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97476 "NBT Mixed_PdfStatement"
{
    Subtype = Test;

    [Test]
    procedure Mixed_PdfStatement_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT Mixed", ReportFormat::Pdf, 'Statement', 'raised ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97477 "NBT ViewTable_PdfStatement"
{
    Subtype = Test;

    [Test]
    procedure ViewTable_PdfStatement_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT ViewTable", ReportFormat::Pdf, 'Statement', 'raised ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97478 "NBT Mixed_WordBoolean"
{
    Subtype = Test;

    [Test]
    procedure Mixed_WordBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT Mixed", ReportFormat::Word, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97479 "NBT MixedThree_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure MixedThree_PdfBoolean_EmptyReportError()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT MixedThree", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97480 "NBT MixedRdlc_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure MixedRdlc_PdfBoolean_TrueNothing()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT MixedRdlc", ReportFormat::Pdf, 'Boolean', 'Yes / written No head empty');
    end;
}

codeunit 97481 "NBT MixedThree_WordBoolean"
{
    Subtype = Test;

    [Test]
    procedure MixedThree_WordBoolean()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT MixedThree", ReportFormat::Word, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97482 "NBT MixedThree_HtmlStatement"
{
    Subtype = Test;

    [Test]
    procedure MixedThree_HtmlStatement()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT MixedThree", ReportFormat::Html, 'Statement', 'raised ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97483 "NBT Mixed_HtmlBoolean"
{
    Subtype = Test;

    [Test]
    procedure Mixed_HtmlBoolean()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT Mixed", ReportFormat::Html, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97484 "NBT ViewTable_WordStatement"
{
    Subtype = Test;

    [Test]
    procedure ViewTable_WordStatement()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT ViewTable", ReportFormat::Word, 'Statement', 'raised ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97485 "NBT TableTable_HtmlBoolean"
{
    Subtype = Test;

    [Test]
    procedure TableTable_HtmlBoolean()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT TableTable", ReportFormat::Html, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97486 "NBT FourLeaf_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure FourLeaf_PdfBoolean()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT FourLeaf", ReportFormat::Pdf, 'Boolean', 'No ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97487 "NBT FourLeaf_HtmlStatement"
{
    Subtype = Test;

    [Test]
    procedure FourLeaf_HtmlStatement()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT FourLeaf", ReportFormat::Html, 'Statement', 'raised ReportResultEmpty/The report couldn’t be generated, because it was empty. Adjust your filters and try again. written No head empty');
    end;
}

codeunit 97488 "NBT FourLeaf_XmlCompleted"
{
    Subtype = Test;

    [Test]
    procedure FourLeaf_XmlCompleted()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT FourLeaf", ReportFormat::Xml, 'Completed', 'completed / written Yes head ');
    end;
}

codeunit 97489 "NBT MixedThree_XmlCompleted"
{
    Subtype = Test;

    [Test]
    procedure MixedThree_XmlCompleted()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT MixedThree", ReportFormat::Xml, 'Completed', 'completed / written Yes head ');
    end;
}

codeunit 97490 "NBT MixedRdlc_WordBoolean"
{
    Subtype = Test;

    [Test]
    procedure MixedRdlc_WordBoolean()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT MixedRdlc", ReportFormat::Word, 'Boolean', 'Yes / written No head empty');
    end;
}

codeunit 97491 "NBT MixedRdlc_PdfCompleted"
{
    Subtype = Test;

    [Test]
    procedure MixedRdlc_PdfCompleted()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT MixedRdlc", ReportFormat::Pdf, 'Completed', 'completed / written No head empty');
    end;
}

codeunit 97492 "NBT MixThreeRdlc_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure MixThreeRdlc_PdfBoolean()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT MixedThreeRdlc", ReportFormat::Pdf, 'Boolean', 'Yes / written No head empty');
    end;
}

codeunit 97493 "NBT MixThreeRdlc_WordCompleted"
{
    Subtype = Test;

    [Test]
    procedure MixThreeRdlc_WordCompleted()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT MixedThreeRdlc", ReportFormat::Word, 'Completed', 'completed / written No head empty');
    end;
}

codeunit 97494 "NBT MixedRow_PdfBoolean"
{
    Subtype = Test;

    [Test]
    procedure MixedRow_PdfBoolean()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT MixedRow", ReportFormat::Pdf, 'Boolean', 'Yes / written Yes head %PDF');
    end;
}

codeunit 97495 "NBT MixedRow_WordBoolean"
{
    Subtype = Test;

    [Test]
    procedure MixedRow_WordBoolean()
    var
        Save: Codeunit "NBT Save";
    begin
        Save.Run(Report::"NBT MixedRow", ReportFormat::Word, 'Boolean', 'Yes / written Yes head ');
    end;
}
