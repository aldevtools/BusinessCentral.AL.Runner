codeunit 77204 "NB RP Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Seed(Rows: Integer; Children: Integer; Grands: Integer)
    var
        Row: Record "NB RP Row";
        Child: Record "NB RP Child";
        Grand: Record "NB RP Grand";
        Side: Record "NB RP Side";
        i: Integer;
        j: Integer;
        k: Integer;
    begin
        Row.DeleteAll();
        Child.DeleteAll();
        Grand.DeleteAll();
        Side.DeleteAll();
        for i := 1 to Rows do begin
            Row.Id := i;
            Row.Insert();
            for j := 1 to Children do begin
                Child.ParentId := i;
                Child.LineNo := j;
                Child.Insert();
                for k := 1 to Grands do begin
                    Grand.ParentId := i;
                    Grand.ChildNo := j;
                    Grand.LineNo := k;
                    Grand.Insert();
                end;
            end;
        end;
        ClearLastError();
    end;

    local procedure Save(ReportId: Integer): Boolean
    var
        Side: Record "NB RP Side" temporary;
        OutS: OutStream;
    begin
        Side.Data.CreateOutStream(OutS);
        exit(Report.SaveAs(ReportId, '', ReportFormat::Xml, OutS));
    end;

    local procedure SaveDropped(ReportId: Integer)
    var
        Side: Record "NB RP Side" temporary;
        OutS: OutStream;
    begin
        Side.Data.CreateOutStream(OutS);
        Report.SaveAs(ReportId, '', ReportFormat::Xml, OutS);
    end;

    local procedure Served(ReportId: Integer)
    begin
        if not Save(ReportId) then
            Error('not saved: %1', GetLastErrorText());
    end;

    local procedure Canceled(ReportId: Integer)
    begin
        if Save(ReportId) then
            Error('saved, expected the cancel');
        CheckCancel();
    end;

    local procedure CheckCancel()
    begin
        if GetLastErrorText() <> CancelTxt then
            Error('error text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'AL:OperationCanceled' then
            Error('error code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure FlatAtLimit()
    begin
        Seed(2, 0, 0);
        Served(Report::"NB RP Flat");
    end;

    [Test]
    procedure FlatOverLimit()
    begin
        Seed(3, 0, 0);
        Canceled(Report::"NB RP Flat");
    end;

    [Test]
    procedure FlatOverLimitResultDropped()
    begin
        Seed(3, 0, 0);
        asserterror SaveDropped(Report::"NB RP Flat");
        CheckCancel();
    end;

    [Test]
    procedure VariableSaveAsOverLimit()
    var
        Rep: Report "NB RP Flat";
        Side: Record "NB RP Side" temporary;
        OutS: OutStream;
    begin
        Seed(3, 0, 0);
        Side.Data.CreateOutStream(OutS);
        if Rep.SaveAs('', ReportFormat::Xml, OutS) then
            Error('saved, expected the cancel');
        CheckCancel();
    end;

    [Test]
    procedure ProcessingOnlyRunOverLimit()
    begin
        Seed(3, 0, 0);
        asserterror Report.Run(Report::"NB RP Proc", false);
        CheckCancel();
    end;

    [Test]
    procedure NextReportAfterCancel()
    begin
        Seed(3, 0, 0);
        Canceled(Report::"NB RP Flat");
        Served(Report::"NB RP Plain");
    end;

    [Test]
    procedure ParentsWithoutChildRows()
    begin
        Seed(3, 0, 0);
        Canceled(Report::"NB RP Tree");
    end;

    [Test]
    procedure SkippedRecordNotCounted()
    begin
        Seed(3, 0, 0);
        Served(Report::"NB RP Skip");
    end;

    [Test]
    procedure LimitZero()
    begin
        Seed(3, 0, 0);
        Served(Report::"NB RP Zero");
    end;

    [Test]
    procedure ChildWithoutColumns()
    begin
        Seed(1, 3, 0);
        Served(Report::"NB RP Bare Child");
    end;

    [Test]
    procedure PrintOnlyIfDetailBareChild()
    begin
        Seed(5, 1, 0);
        Served(Report::"NB RP Detail Bare");
    end;

    [Test]
    procedure LimitZeroExtensionColumn()
    begin
        Seed(3, 0, 0);
        Served(Report::"NB RP Zero Extended");
    end;

    [Test]
    procedure GrandchildAtLimit()
    begin
        Seed(1, 1, 2);
        Served(Report::"NB RP Grand");
    end;

    [Test]
    procedure GrandchildOverLimit()
    begin
        Seed(1, 1, 3);
        Canceled(Report::"NB RP Grand");
    end;

    local procedure SaveAs(ReportId: Integer; Format: ReportFormat): Boolean
    var
        Side: Record "NB RP Side" temporary;
        OutS: OutStream;
    begin
        Side.Data.CreateOutStream(OutS);
        exit(Report.SaveAs(ReportId, '', Format, OutS));
    end;

    [Test]
    procedure LimitPdfUnder()
    begin
        Seed(2, 0, 0);
        if not SaveAs(Report::"NB RP Word Laid Out", ReportFormat::Pdf) then
            Error('not saved: %1', GetLastErrorText());
    end;

    [Test]
    procedure LimitPdfOver()
    begin
        Seed(3, 0, 0);
        if SaveAs(Report::"NB RP Word Laid Out", ReportFormat::Pdf) then
            Error('saved, expected the cancel');
        CheckCancel();
    end;

    [Test]
    procedure LimitExcelFromLayoutOver()
    begin
        Seed(3, 0, 0);
        if SaveAs(Report::"NB RP Laid Out", ReportFormat::Excel) then
            Error('saved, expected the cancel');
        CheckCancel();
    end;

    [Test]
    procedure LimitRenderingExecuteOver()
    begin
        Seed(3, 0, 0);
        asserterror Report.Execute(Report::"NB RP Word Laid Out", '');
        CheckCancel();
    end;

    [Test]
    procedure LimitRenderingRunModalUnder()
    begin
        Seed(2, 0, 0);
        Report.RunModal(Report::"NB RP Word Laid Out", false);
    end;

    [Test]
    [HandlerFunctions('SavePdfHandler')]
    procedure LimitRequestPageSaveAsPdfOver()
    begin
        Seed(3, 0, 0);
        Commit();
        asserterror Report.Run(Report::"NB RP Paged");
        CheckCancel();
    end;

    [Test]
    [HandlerFunctions('SavePdfHandler')]
    procedure LimitRequestPageSaveAsPdfUnder()
    begin
        Seed(2, 0, 0);
        Commit();
        Report.Run(Report::"NB RP Paged");
    end;

    [Test]
    [HandlerFunctions('SaveExcelHandler')]
    procedure LimitRequestPageSaveAsExcelOver()
    begin
        Seed(3, 0, 0);
        Commit();
        asserterror Report.Run(Report::"NB RP Paged Excel");
        CheckCancel();
    end;

    [Test]
    [HandlerFunctions('CatchPdfHandler')]
    procedure LimitRequestPageCaughtRefused()
    begin
        Seed(3, 0, 0);
        Commit();
        Report.Run(Report::"NB RP Paged");
    end;

    [Test]
    [HandlerFunctions('SaveErrorHandler')]
    procedure LimitRequestPageOtherErrorRefused()
    begin
        Seed(1, 0, 0);
        Commit();
        asserterror Report.Run(Report::"NB RP Paged Error");
    end;

    [Test]
    [HandlerFunctions('SaveXmlHandler')]
    procedure LimitRequestPageSaveAsXmlRefused()
    begin
        Seed(1, 0, 0);
        Commit();
        Report.Run(Report::"NB RP Paged");
    end;

    [RequestPageHandler]
    procedure SavePdfHandler(var RequestPage: TestRequestPage "NB RP Paged")
    begin
        RequestPage.SaveAsPdf('nb.pdf');
    end;

    [RequestPageHandler]
    procedure SaveExcelHandler(var RequestPage: TestRequestPage "NB RP Paged Excel")
    begin
        RequestPage.SaveAsExcel('nb.xlsx');
    end;

    [RequestPageHandler]
    procedure CatchPdfHandler(var RequestPage: TestRequestPage "NB RP Paged")
    begin
        asserterror RequestPage.SaveAsPdf('nb.pdf');
    end;

    [RequestPageHandler]
    procedure SaveErrorHandler(var RequestPage: TestRequestPage "NB RP Paged Error")
    begin
        RequestPage.SaveAsPdf('nb.pdf');
    end;

    [RequestPageHandler]
    procedure SaveXmlHandler(var RequestPage: TestRequestPage "NB RP Paged")
    begin
        RequestPage.SaveAsXml('nb.xml', 'nbset.xml');
    end;

    [Test]
    procedure LimitWithExtensionColumnRefused()
    begin
        Seed(1, 0, 0);
        Served(Report::"NB RP Extended");
    end;

    [Test]
    procedure MultiSheetsVariableXml()
    var
        Rep: Report "NB RP Multi";
        Side: Record "NB RP Side" temporary;
        OutS: OutStream;
    begin
        Seed(1, 0, 0);
        Side.Data.CreateOutStream(OutS);
        if not Rep.SaveAs('', ReportFormat::Xml, OutS) then
            Error('not saved: %1', GetLastErrorText());
    end;

    [Test]
    procedure MultiSheetsRecordRefXml()
    var
        Row: Record "NB RP Row";
        Side: Record "NB RP Side" temporary;
        Ref: RecordRef;
        OutS: OutStream;
    begin
        Seed(1, 0, 0);
        Ref.GetTable(Row);
        Side.Data.CreateOutStream(OutS);
        if not Report.SaveAs(Report::"NB RP Multi", '', ReportFormat::Xml, OutS, Ref) then
            Error('not saved: %1', GetLastErrorText());
    end;

    [Test]
    procedure MultiSheetsVariableExcelFromLayout()
    var
        Rep: Report "NB RP Multi Excel";
        Side: Record "NB RP Side" temporary;
        OutS: OutStream;
    begin
        Seed(1, 0, 0);
        Side.Data.CreateOutStream(OutS);
        Rep.SaveAs('', ReportFormat::Excel, OutS);
    end;

    [Test]
    procedure InherentStaticSaveAsRuntimeId()
    begin
        Seed(1, 0, 0);
        Served(Report::"NB RP Inherent Save");
    end;

    [Test]
    procedure InherentVariableRun()
    var
        Rep: Report "NB RP Inherent";
        Side: Record "NB RP Side";
    begin
        Seed(1, 0, 0);
        Rep.UseRequestPage(false);
        Rep.Run();
        if not Side.Get(1) then
            Error('the report did not run');
    end;

    [Test]
    [TestPermissions(TestPermissions::Restrictive)]
    procedure InherentRestrictiveMethod()
    var
        Rep: Report "NB RP Inherent";
    begin
        Rep.UseRequestPage(false);
        Rep.Run();
    end;

    var
        CancelTxt: Label 'The operation has been canceled because the number of processed rows exceeded the maximum allowed number of rows (2). Refine your filters to include less data and try again.', Locked = true;
}

codeunit 77205 "NB RP No Property Tests"
{
    Subtype = Test;

    [Test]
    procedure InherentRunWithoutTestPermissions()
    var
        Side: Record "NB RP Side";
    begin
        Side.DeleteAll();
        Report.Run(Report::"NB RP Inherent", false);
        if not Side.Get(1) then
            Error('the report did not run');
    end;
}
