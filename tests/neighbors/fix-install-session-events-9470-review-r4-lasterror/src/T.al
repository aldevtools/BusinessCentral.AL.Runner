codeunit 53560 "IS R4 Tests"
{
    Subtype = Test;

    // P20's install code logs GetLastErrorText after its stopped subscriber caught an error: main's '' (the subscriber never ran), or a refusal.
    [Test]
    procedure PartnerDependency_LastErrorAfterStop_InstallRow()
    var
        Log: Record "IS R4 P20 Log";
    begin
        Log.FindFirst();
        if Log.K <> 'p20 ' then
            Error('got %1', Log.K);
    end;

    // A test that reads no row of the dependency apps: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
