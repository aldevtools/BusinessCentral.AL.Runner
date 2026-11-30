codeunit 53560 "IS R4 Tests"
{
    Subtype = Test;

    // P25's install code left a group 1 filter that ends with its install session; P26's stopped subscriber changed
    // nothing, so P26's install code runs as on main.
    [Test]
    procedure PartnerDependency_StopAfterEarlierGroup1Filter_InstallRow()
    var
        Log: Record "IS R4 P26 Log";
    begin
        Log.FindFirst();
        if Log.K <> 'p26' then
            Error('got %1', Log.K);
    end;

    // A test that reads no row of the dependency apps: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
