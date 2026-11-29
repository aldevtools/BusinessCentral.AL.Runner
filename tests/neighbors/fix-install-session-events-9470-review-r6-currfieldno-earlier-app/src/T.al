codeunit 53615 "IS R6 CurrFieldNo Earlier Tests"
{
    Subtype = Test;

    // P33's install code set CurrFieldNo on a local record, which is gone. P34's stopped subscriber changed nothing,
    // so P34's install code runs as on main.
    [Test]
    procedure PartnerDependency_StopAfterEarlierCurrFieldNo_InstallRow()
    var
        Log: Record "IS R6 P34 Log";
    begin
        Log.FindFirst();
        if Log.K <> 'p34' then
            Error('got %1', Log.K);
    end;

    // A test that reads no row of the dependency app: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
