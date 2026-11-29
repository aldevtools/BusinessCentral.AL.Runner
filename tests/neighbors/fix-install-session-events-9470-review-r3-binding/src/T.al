codeunit 53470 "IS R3 Tests"
{
    Subtype = Test;

    // P8's stopped subscriber left a manual binding alive: the stop is refused as a whole.
    [Test]
    procedure PartnerDependency_BindingLeftByStop_InstallRow()
    var
        Log: Record "IS R3 P8 Log";
    begin
        Log.Get('p8 install');
        if Log.Get('p8 caught') then
            Error('the binding of the stopped subscriber caught the event');
    end;

    // A test that reads no row of the dependency app: it runs on both binaries, so the refusal above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
