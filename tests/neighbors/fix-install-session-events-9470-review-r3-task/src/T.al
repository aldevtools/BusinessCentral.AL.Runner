codeunit 53470 "IS R3 Tests"
{
    Subtype = Test;

    // The stopped subscriber left a committed task, which main never made: the stop is refused as a whole.
    [Test]
    procedure PartnerDependency_CommittedTaskLeftByStop_InstallRow()
    var
        Log: Record "IS R3 P10 Log";
    begin
        Log.Get('p10 install');
    end;

    // A test that reads no row of the dependency app: it runs on both binaries, so the refusal above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
