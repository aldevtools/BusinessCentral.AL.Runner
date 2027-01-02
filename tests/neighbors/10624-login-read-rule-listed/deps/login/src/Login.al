/// Runner issue 10624: a login subscriber that makes only calls the runner compares over several logins. Base Application is
/// in the run, and its own login code calls Record.SecurityFiltering.
codeunit 88720 "LRL Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", OnAfterLogin, '', false, false)]
    local procedure WriteAtLogin()
    begin
        IsolatedStorage.Set('LrlConstant', 'login', DataScope::Module);
        IsolatedStorage.Set('LrlSession', 'login ' + Format(SessionId()), DataScope::User);
        Commit();
    end;
}

codeunit 88721 "LRL Api"
{
    procedure Read(KeyName: Text; Scope: DataScope) Value: Text
    begin
        if not IsolatedStorage.Get(KeyName, Scope, Value) then
            Value := '<none>';
    end;
}
