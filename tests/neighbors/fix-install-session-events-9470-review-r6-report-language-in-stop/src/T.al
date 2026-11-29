codeunit 53620 "IS R6 Report Language Stop Tests"
{
    Subtype = Test;

    // P35's stopped subscriber set the language of a local report, which is gone with its frame, so P35's install
    // code runs as on main.
    [Test]
    procedure PartnerDependency_StopAfterLocalReportLanguage_InstallRow()
    var
        Log: Record "IS R6 P35 Log";
    begin
        Log.FindFirst();
        if Log.K <> 'p35' then
            Error('got %1', Log.K);
    end;

    // A test that reads no row of the dependency app: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
