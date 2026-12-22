// Hub writer under Function isolation commits a login row; the Disabled MessageHandler codeunit after it reads one. The probe measured
// only a Disabled hub writer (LgnRunnerSessions.al:345-349), so this stays main's refusal.
codeunit 52730 "BBL B Writer Function"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure B_WriteLoginRow()
    var
        Row: Record "BBL Login Row";
    begin
        Row."User Logins" := 99;
        Row.Insert();
        Commit();
    end;
}

codeunit 52731 "BBL B Handler Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('Ignore')]
    procedure B_ReadsLoginRow()
    var
        Row: Record "BBL Login Row";
    begin
        Message('x');
        if Row.IsEmpty() then
            Error('no login row');
    end;

    [MessageHandler]
    procedure Ignore(Msg: Text[1024])
    begin
    end;
}
