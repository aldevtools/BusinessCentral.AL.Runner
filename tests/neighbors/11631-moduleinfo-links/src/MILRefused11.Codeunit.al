// Refused, on main too (there because the member is not known). Alone in its codeunit: a refusal flags the tests after it.
codeunit 50612 "MIL Refused 11"
{
    Subtype = Test;

    [Test]
    procedure FailedLookup_Help()
    var
        Info: ModuleInfo;
    begin
        if NavApp.GetModuleInfo('0D6F1E2A-0000-4000-8000-0000000000AB', Info) then;
        Eq('?', Info.Help());
    end;

    local procedure Eq(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('V:[%1]', Actual);
    end;
}
