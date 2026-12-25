// Refused, on main too (there because the member is not known). Alone in its codeunit: a refusal flags the tests after it.
codeunit 50604 "MIL Refused 3"
{
    Subtype = Test;

    [Test]
    procedure Application_ContextUrlStated()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('c1335042-3002-4257-bf8a-75c898ccb1b8', Info);
        Eq('?', Info.ContextSensitiveHelpUrl());
    end;

    local procedure Eq(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('V:[%1]', Actual);
    end;
}
