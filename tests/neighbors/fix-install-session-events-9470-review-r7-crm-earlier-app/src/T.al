codeunit 53660 "IS R7 Crm Tests"
{
    Subtype = Test;

    // P45 registered a CRM connection. P46's stopped subscriber touched no CRM table, so P46's install code runs as on
    // main.
    [Test]
    procedure PartnerDependency_StopAfterEarlierCrmRegistration_InstallRow()
    var
        Log: Record "IS R7 P46 Log";
    begin
        Log.Get('p46');
    end;

    // A test that reads no row of the dependency app: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
