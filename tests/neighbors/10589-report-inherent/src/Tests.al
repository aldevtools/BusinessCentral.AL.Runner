codeunit 77244 "NB RI Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Seed()
    var
        Row: Record "NB RI Row";
        Side: Record "NB RI Side";
    begin
        Row.DeleteAll();
        Side.DeleteAll();
        Row.Id := 1;
        Row.Insert();
    end;

    [Test]
    procedure InherentStaticSaveAsRuntimeId()
    var
        Side: Record "NB RI Side" temporary;
        OutS: OutStream;
        ReportId: Integer;
    begin
        Seed();
        ReportId := Report::"NB RI Save";
        Side.Data.CreateOutStream(OutS);
        if not Report.SaveAs(ReportId, '', ReportFormat::Xml, OutS) then
            Error('not saved: %1', GetLastErrorText());
    end;

    [Test]
    procedure InherentVariableRun()
    var
        Rep: Report "NB RI Both";
        Side: Record "NB RI Side";
    begin
        Seed();
        Rep.UseRequestPage(false);
        Rep.Run();
        if not Side.Get(1) then
            Error('the report did not run');
    end;

    [Test]
    [TestPermissions(TestPermissions::Restrictive)]
    procedure InherentRestrictiveMethod()
    var
        Rep: Report "NB RI Both";
    begin
        Rep.UseRequestPage(false);
        Rep.Run();
    end;
}

codeunit 77245 "NB RI No Property Tests"
{
    Subtype = Test;

    [Test]
    procedure InherentRunWithoutTestPermissions()
    var
        Side: Record "NB RI Side";
    begin
        Side.DeleteAll();
        Report.Run(Report::"NB RI Both", false);
        if not Side.Get(1) then
            Error('the report did not run');
    end;
}
