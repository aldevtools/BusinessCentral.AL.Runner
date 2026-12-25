codeunit 52830 "NB Lang Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure SetLanguageAfterLogin()
    begin
        GlobalLanguage(1031);
    end;
}

/// Runner 130450 starts each codeunit with the session's own language, not the one the login set, and keeps what a test sets.
codeunit 52831 "NB Lang Runner First"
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
    procedure Language_OnRunAndFirstTest()
    begin
        if (OnRunLanguage <> 1033) or (GlobalLanguage() <> 1033) then
            Error('OnRun %1, test %2', OnRunLanguage, GlobalLanguage());
        GlobalLanguage(1030);
    end;

    [Test]
    procedure Language_KeptFromTheTestBefore()
    begin
        if GlobalLanguage() <> 1030 then
            Error('test %1', GlobalLanguage());
    end;
}

codeunit 52832 "NB Lang Runner Second"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Language_AfterACodeunitSetAnother()
    begin
        if GlobalLanguage() <> 1033 then
            Error('test %1', GlobalLanguage());
    end;
}
