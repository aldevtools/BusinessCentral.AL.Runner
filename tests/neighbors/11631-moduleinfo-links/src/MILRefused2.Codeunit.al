// Refused, on main too (there because the member is not known). Alone in its codeunit: a refusal flags the tests after it.
codeunit 50603 "MIL Refused 2"
{
    Subtype = Test;

    [Test]
    procedure BusinessFoundation_ContextUrlStated()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('f3552374-a1f2-4356-848e-196002525837', Info);
        Eq('?', Info.ContextSensitiveHelpUrl());
    end;

    local procedure Eq(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('V:[%1]', Actual);
    end;
}
