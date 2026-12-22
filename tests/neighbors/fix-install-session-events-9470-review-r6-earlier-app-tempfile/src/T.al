codeunit 53625 "IS R6 TempFile Earlier Tests"
{
    Subtype = Test;

    // P36's install code made a temporary file. P37's stopped subscriber made none, so P37's install code runs as on
    // main.
    [Test]
    procedure PartnerDependency_StopAfterEarlierTempFile_InstallRow()
    var
        Log: Record "IS R6 P37 Log";
    begin
        Log.FindFirst();
        if Log.K <> 'p37' then
            Error('got %1', Log.K);
    end;

    // A test that reads no row of the dependency app: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
