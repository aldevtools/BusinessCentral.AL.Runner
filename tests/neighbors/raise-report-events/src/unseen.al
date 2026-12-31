// Runs that are not served (Excel, a shown request page) next to a served one, by a test that names ReportManagement and none of the app's subscribers.
// "RE Forward Subs" and "RE App Printer" are always active, so BC calls them and the runtime does not: as on main
// (runner issue 12733 for the Excel runs).
codeunit 50422 "RE Unseen Tests"
{
    Subtype = Test;

    var
        ReportManagement: Codeunit ReportManagement;

    local procedure Seed()
    var
        Row: Record "RE Row";
    begin
        Row.DeleteAll();
        Row.Insert();
    end;

    // corpus PR 3144, Forwards_Excel_CalledPerRoute: BC calls the listeners, then its error. The error alone is answered.
    [Test]
    procedure ExcelRun()
    begin
        Seed();
        asserterror Report.Run(Report::"RE Excel");
    end;

    [Test]
    procedure ExcelExecute()
    begin
        Seed();
        asserterror Report.Execute(Report::"RE Excel", '');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure RefusedShownPage()
    begin
        Seed();
        Commit();
        Report.Run(Report::"RE With Page");
    end;

    [Test]
    procedure ServedRdlcRun()
    begin
        Seed();
        Report.Run(Report::"RE Rdlc");
    end;

    [RequestPageHandler]
    procedure PageOk(var P: TestRequestPage "RE With Page")
    begin
        P.Preview().Invoke();
    end;
}
