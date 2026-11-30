codeunit 53560 "IS R4 Tests"
{
    Subtype = Test;

    // P21's install code logs ApplicationArea() after its stopped subscriber set it: main's '', or a refusal.
    [Test]
    procedure PartnerDependency_ApplicationAreaAfterStop_InstallRow()
    var
        Log: Record "IS R4 P21 Log";
    begin
        Log.FindFirst();
        if Log.K <> 'p21 ' then
            Error('got %1', Log.K);
    end;

    // A test that reads no row of the dependency apps: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
