codeunit 95620 "Repro Store At Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", OnAfterLogin, '', false, false)]
    local procedure StoreOnAfterLogin()
    begin
        IsolatedStorage.Set('ReproUser2', 'login ' + Format(SessionId()), DataScope::User);
        IsolatedStorage.Set('ReproModule2', 'login ' + Format(SessionId()), DataScope::Module);
        Commit();
    end;

    procedure Read(): Text
    var
        UserValue: Text;
        ModuleValue: Text;
    begin
        if IsolatedStorage.Get('ReproUser2', DataScope::User, UserValue) then;
        if IsolatedStorage.Get('ReproModule2', DataScope::Module, ModuleValue) then;
        exit('user=' + UserValue + ' module=' + ModuleValue + ' session=' + Format(SessionId()));
    end;
}
