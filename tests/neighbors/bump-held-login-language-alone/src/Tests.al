// Only runner 130450 codeunits, no hub session before: BC keeps the language the login set (Business Central 28.5 probe
// standalone-login-language-casing, 1055; al-testrun runtime/login_tests.rs L1_TheLanguageTheLoginSet).
codeunit 52840 "NB Alone Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure SetLanguageAfterLogin()
    begin
        GlobalLanguage(1055);
    end;
}

codeunit 52841 "NB Alone Runner"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        OnRunLanguage: Integer;

    trigger OnRun()
    begin
        OnRunLanguage := GlobalLanguage();
    end;

    [Test]
    procedure Alone_OnRunAndTestKeepTheLoginsLanguage()
    begin
        if (OnRunLanguage <> 1055) or (GlobalLanguage() <> 1055) then
            Error('OnRun %1, test %2', OnRunLanguage, GlobalLanguage());
    end;
}
