// The refusals are in their own codeunit: a test that follows a refused one in a codeunit is flagged.
codeunit 61862 "NB Refusal Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";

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
    var
        Rep: Report "NB Start";
    begin
        Rep.UseRequestPage(false);
        Rep.RunModal();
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
    procedure TwoLabelsInOneExtensionStayRefused()
    var
        Xml: Text;
    begin
        Xml := Log.Save(Report::"NB Two Labels");
    end;

    [RequestPageHandler]
    procedure PageOk(var RequestPage: TestRequestPage "NB Start")
    begin
        RequestPage.OK().Invoke();
    end;

    [ReportHandler]
    procedure TakesTheRun(var Rep: Report "NB Start")
    begin
    end;
}
