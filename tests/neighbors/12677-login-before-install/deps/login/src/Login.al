// The login subscriber of a dependency app with install code: the install session of the app logs in before its
// install code, and the test session logs in too.
codeunit 88620 "LIS2 Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure WriteAtLogin()
    begin
        Append(SessionKey());
        IsolatedStorage.Set('LisConst', 'vLogin', DataScope::Module);
        IsolatedStorage.Set('LisCopy', ReadKey('LisConst'), DataScope::Module);
    end;

    local procedure Append(KeyName: Text)
    var
        Value: Text;
    begin
        if IsolatedStorage.Get(KeyName, DataScope::Module, Value) then;
        IsolatedStorage.Set(KeyName, Value + 'x', DataScope::Module);
    end;

    procedure SessionKey(): Text
    begin
        exit('LisSid-' + Format(SessionId()));
    end;

    procedure ReadKey(KeyName: Text): Text
    var
        Value: Text;
    begin
        if IsolatedStorage.Get(KeyName, DataScope::Module, Value) then
            exit(Value);
        exit('<none>');
    end;

    procedure DeleteKey(KeyName: Text): Boolean
    begin
        exit(IsolatedStorage.Delete(KeyName, DataScope::Module));
    end;
}

codeunit 88621 "LIS2 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        ActiveSession: Record "Active Session";
        Session: Record Session;
    begin
        IsolatedStorage.Set('LisInstallId', Format(SessionId()), DataScope::Module);
        IsolatedStorage.Set('LisInstallActive', Format(ActiveSession.Get(ServiceInstanceId(), SessionId()), 0, 9), DataScope::Module);
        IsolatedStorage.Set('LisInstallRow', Format(Session.Get(SessionId()), 0, 9), DataScope::Module);
    end;
}
