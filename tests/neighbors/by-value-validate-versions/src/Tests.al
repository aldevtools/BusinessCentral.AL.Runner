codeunit 59079 "NB Tests"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB Helper";

    [Test]
    procedure FromCodeunit()
    begin
        Helper.Seed();
        Helper.ValidateFiltered();
    end;

    [Test]
    procedure NoItemPreReportCallsCodeunit()
    var
        Rep: Report "NB No Item";
    begin
        Helper.Seed();
        Rep.Use(1);
        Rep.Run();
    end;

    [Test]
    procedure NoItemPreReportCallsProcedure()
    var
        Rep: Report "NB No Item";
    begin
        Helper.Seed();
        Rep.Use(2);
        Rep.Run();
    end;

    [Test]
    procedure NoItemPostReport()
    var
        Rep: Report "NB No Item";
    begin
        Helper.Seed();
        Rep.Use(3);
        Rep.Run();
    end;

    [Test]
    procedure InitReport()
    begin
        Helper.Seed();
        Report.Run(Report::"NB Init Report");
    end;

    [Test]
    procedure TwoItemsFirst()
    var
        Rep: Report "NB Two Items";
    begin
        Helper.Seed();
        Rep.Use(1);
        Rep.Run();
    end;

    [Test]
    procedure TwoItemsSecond()
    var
        Rep: Report "NB Two Items";
    begin
        Helper.Seed();
        Rep.Use(2);
        Rep.Run();
    end;

    [Test]
    procedure NestedItems()
    begin
        Helper.Seed();
        Report.Run(Report::"NB Nested Items");
    end;

    [Test]
    procedure ExtendedReport()
    begin
        Helper.Seed();
        Report.Run(Report::"NB Extended");
    end;

    [Test]
    [HandlerFunctions('RequestHandler')]
    procedure RequestPageTrigger()
    begin
        Helper.Seed();
        Report.Run(Report::"NB Request");
    end;

    [Test]
    procedure ExtensionOwnTrigger()
    begin
        Helper.Seed();
        Report.Run(Report::"NB Extension Code");
    end;

    [RequestPageHandler]
    procedure RequestHandler(var Page: TestRequestPage "NB Request")
    begin
        Page.Cancel().Invoke();
    end;
}
