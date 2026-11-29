codeunit 53632 "IS R6 Deferred Dup Earlier Tests"
{
    Subtype = Test;

    // P38's install code caught a deferred duplicate-key error. P39's stopped subscriber changed nothing, so P39's
    // install code runs as on main.
    [Test]
    procedure PartnerDependency_StopAfterEarlierCaughtDuplicate_InstallRow()
    var
        Log: Record "IS R6 P39 Log";
    begin
        Log.FindFirst();
        if Log.K <> 'p39' then
            Error('got %1', Log.K);
    end;

    // A test that reads no row of the dependency app: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
