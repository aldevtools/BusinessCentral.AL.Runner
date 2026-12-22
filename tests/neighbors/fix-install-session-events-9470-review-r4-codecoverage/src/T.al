codeunit 53560 "IS R4 Tests"
{
    Subtype = Test;

    // P22's install code logs CodeCoverageLog() after its stopped subscriber started it: main's No, or a refusal.
    [Test]
    procedure PartnerDependency_CodeCoverageLogAfterStop_InstallRow()
    var
        Log: Record "IS R4 P22 Log";
    begin
        Log.FindFirst();
        if Log.K <> 'p22 No' then
            Error('got %1', Log.K);
    end;

    // A test that reads no row of the dependency apps: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
