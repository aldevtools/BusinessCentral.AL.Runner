// Refused, on main too (there because the member is not known). Alone in its codeunit: a refusal flags the tests after it.
codeunit 50607 "MIL Refused 6"
{
    Subtype = Test;

    [Test]
    procedure NullId_EULA()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('00000000-0000-0000-0000-000000000000', Info);
        Eq('?', Info.EULA());
    end;

    local procedure Eq(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('V:[%1]', Actual);
    end;
}
