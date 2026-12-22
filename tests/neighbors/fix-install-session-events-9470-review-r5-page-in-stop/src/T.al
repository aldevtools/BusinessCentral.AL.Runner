codeunit 53595 "IS R5 Page Stop Tests"
{
    Subtype = Test;

    // P30's stopped subscriber gave a Page variable an instance; the page is gone with its frame, so P30's install
    // code runs as on main.
    [Test]
    procedure PartnerDependency_StopAfterOwnPageVariable_InstallRow()
    var
        Log: Record "IS R5 P30 Log";
    begin
        Log.FindFirst();
        if Log.K <> 'p30' then
            Error('got %1', Log.K);
    end;

    // A test that reads no row of the dependency app: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
