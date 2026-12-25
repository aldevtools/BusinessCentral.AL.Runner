// Refused, on main too (there because the member is not known). Alone in its codeunit: a refusal flags the tests after it.
codeunit 50607 "MIL Refused 6"
{
    Subtype = Test;

    [Test]
    procedure Odd_LongPrivacy()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000003', Info);
        Eq('?', Info.PrivacyStatement());
    end;

    local procedure Eq(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('V:[%1]', Actual);
    end;
}
