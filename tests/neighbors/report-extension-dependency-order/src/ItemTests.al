codeunit 61861 "NB Item Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        StartTrace: Label 'L;a;b[];o1;d;o2;d;o3;d;f;', Locked = true;

    local procedure Traced(Expected: Text)
    var
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Expected then
            Error('trace %1', Got);
    end;

    local procedure Variable(Modal: Boolean; Page: Boolean)
    var
        Rep: Report "NB Start";
    begin
        Log.Take();
        Rep.UseRequestPage(Page);
        if Modal then
            Rep.RunModal()
        else
            Rep.Run();
    end;

    [Test]
    procedure SaveAsByIdOfAddedLastItem()
    var
        Xml: Text;
    begin
        Log.Take();
        Xml := Log.Save(Report::"NB Data");
        Traced('o1;d;o2;d;');
    end;

    [Test]
    procedure RunModalOfVariableWithoutPage()
    begin
        Variable(true, false);
        Traced(StartTrace);
    end;

    [Test]
    procedure RunOfVariableWithoutPage()
    begin
        Variable(false, false);
        Traced(StartTrace);
    end;

    [Test]
    procedure StaticRunModalWithoutPage()
    begin
        Log.Take();
        Report.RunModal(Report::"NB Start", false);
        Traced(StartTrace);
    end;

    [Test]
    procedure StaticRunWithoutPage()
    begin
        Log.Take();
        Report.Run(Report::"NB Start", false);
        Traced(StartTrace);
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure RunModalOfVariableClosedByOk()
    begin
        Variable(true, true);
        Traced(StartTrace);
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure RunOfVariableClosedByOk()
    begin
        Variable(false, true);
        Traced(StartTrace);
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure StaticRunModalClosedByOk()
    begin
        Log.Take();
        Report.RunModal(Report::"NB Start");
        Traced(StartTrace);
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure StaticRunClosedByOk()
    begin
        Log.Take();
        Report.Run(Report::"NB Start");
        Traced(StartTrace);
    end;

    [Test]
    [HandlerFunctions('PageCancel')]
    procedure RunModalClosedByCancel()
    begin
        Variable(true, true);
        Traced('');
    end;

    [Test]
    [HandlerFunctions('PageXml')]
    procedure SaveAsXmlFromTheRequestPage()
    begin
        Variable(true, true);
        Traced(StartTrace);
    end;

    [Test]
    procedure ExecuteWithEmptyParameters()
    begin
        Log.Take();
        Report.Execute(Report::"NB Start", '');
        Traced(StartTrace);
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure RunRequestPageStaysRefused()
    var
        Parameters: Text;
    begin
        Parameters := Report.RunRequestPage(Report::"NB Start");
    end;

    [Test]
    procedure ExecuteWithParametersTextStaysRefused()
    begin
        Report.Execute(Report::"NB Start", '<ReportParameters />');
    end;

    [Test]
    [HandlerFunctions('TakesTheRun')]
    procedure RunTakenByAReportHandlerStaysRefused()
    begin
        Variable(true, false);
    end;

    [Test]
    procedure SaveAsOfVariable()
    var
        Rep: Report "NB Data";
        Store: Record "NB Blob" temporary;
        Target: OutStream;
    begin
        Log.Take();
        Store.Data.CreateOutStream(Target);
        Rep.SaveAs('', ReportFormat::Xml, Target);
        Traced('o1;d;o2;d;');
    end;

    [Test]
    procedure SaveAsOfVariableWithParametersStaysRefused()
    var
        Rep: Report "NB Data";
        Store: Record "NB Blob" temporary;
        Target: OutStream;
    begin
        Store.Data.CreateOutStream(Target);
        Rep.SaveAs('<ReportParameters />', ReportFormat::Xml, Target);
    end;

    [Test]
    procedure SaveAsByIdWithRecordRef()
    var
        Store: Record "NB Blob" temporary;
        Number: Record Integer;
        Ref: RecordRef;
        Target: OutStream;
    begin
        Log.Take();
        Number.SetRange(Number, 1);
        Ref.GetTable(Number);
        Store.Data.CreateOutStream(Target);
        Report.SaveAs(Report::"NB Data", '', ReportFormat::Xml, Target, Ref);
        Traced('o1;d;o2;d;');
    end;

    [Test]
    procedure SkipInAModifyDropsTheRowAndItsNestedItem()
    var
        Xml: Text;
    begin
        Log.Take();
        Xml := Log.Save(Report::"NB Skip");
        Traced('c1;c-;o1;d;s;c2;o2;d;c3;c-;o3;d;s;');
    end;

    [Test]
    procedure BreakInAModifyGivesNoRows()
    var
        Xml: Text;
    begin
        Log.Take();
        Xml := Log.Save(Report::"NB Break");
        Traced('a;o<;b;e;o>;f;');
    end;

    [Test]
    procedure ItemAddedFirstInAnotherApp()
    var
        Xml: Text;
    begin
        Log.Take();
        Xml := Log.Save(Report::"NB First");
        Traced('o1;d;o2;d;');
    end;

    [RequestPageHandler]
    procedure PageOk(var RequestPage: TestRequestPage "NB Start")
    begin
        RequestPage.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure PageCancel(var RequestPage: TestRequestPage "NB Start")
    begin
        RequestPage.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure PageXml(var RequestPage: TestRequestPage "NB Start")
    begin
        RequestPage.SaveAsXml(TemporaryPath() + 'nb-params.xml', TemporaryPath() + 'nb-data.xml');
    end;

    [ReportHandler]
    procedure TakesTheRun(var Rep: Report "NB Start")
    begin
    end;
}
