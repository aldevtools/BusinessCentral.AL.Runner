// Refused, on main too (there because the member is not known). Alone in its codeunit: a refusal flags the tests after it.
codeunit 50611 "MIL Refused 10"
{
    Subtype = Test;

    [Test]
    procedure NullId_PrivacyStatement()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('00000000-0000-0000-0000-000000000000', Info);
        Eq('?', Info.PrivacyStatement());
    end;

    local procedure Eq(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('V:[%1]', Actual);
    end;
}
