codeunit 53654 "IS R7 ZeroDate Tests"
{
    Subtype = Test;

    // P43 caught the failed const(0D) view run. P44's stopped subscriber ran no report, so P44's install code runs as on
    // main.
    [Test]
    procedure PartnerDependency_StopAfterEarlierZeroDateView_InstallRow()
    var
        Log: Record "IS R7 P44 Log";
    begin
        Log.Get('p44');
    end;

    // A test that reads no row of the dependency app: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
