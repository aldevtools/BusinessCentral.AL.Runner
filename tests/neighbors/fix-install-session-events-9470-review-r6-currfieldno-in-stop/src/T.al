codeunit 53603 "IS R6 CurrFieldNo Stop Tests"
{
    Subtype = Test;

    // P31's stopped subscriber set CurrFieldNo on a local record, which is gone with its frame, so P31's install code
    // runs as on main.
    [Test]
    procedure PartnerDependency_StopAfterLocalCurrFieldNo_InstallRow()
    var
        Log: Record "IS R6 P31 Log";
    begin
        Log.FindFirst();
        if Log.K <> 'p31' then
            Error('got %1', Log.K);
    end;

    // A test that reads no row of the dependency app: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
