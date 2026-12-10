codeunit 53646 "IS R7 PrintDetail Tests"
{
    Subtype = Test;

    // P41's report left PrintOnlyIfDetail set. P42's stopped subscriber ran no report, so P42's install code runs as on
    // main.
    [Test]
    procedure PartnerDependency_StopAfterEarlierPrintOnlyIfDetail_InstallRow()
    var
        Log: Record "IS R7 P42 Log";
    begin
        Log.Get('p42');
    end;

    // A test that reads no row of the dependency app: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
