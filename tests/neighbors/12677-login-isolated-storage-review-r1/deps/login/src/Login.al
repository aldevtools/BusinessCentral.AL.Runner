// A login subscriber that writes one key in each data scope.
codeunit 88620 "LIR Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure WriteAtLogin()
    begin
        IsolatedStorage.Set('LirKey', 'vLogin', DataScope::Module);
        IsolatedStorage.Set('LirKey', 'vLogin', DataScope::Company);
        IsolatedStorage.Set('LirKey', 'vLogin', DataScope::User);
        IsolatedStorage.Set('LirKey', 'vLogin', DataScope::CompanyAndUser);
    end;

    procedure ReadKey(Scope: DataScope): Text
    var
        Value: Text;
    begin
        if IsolatedStorage.Get('LirKey', Scope, Value) then
            exit(Value);
        exit('<none>');
    end;

    procedure DeleteKey(Scope: DataScope): Boolean
    begin
        exit(IsolatedStorage.Delete('LirKey', Scope));
    end;

    procedure SetKey(Value: Text; Scope: DataScope)
    begin
        IsolatedStorage.Set('LirKey', Value, Scope);
    end;
}
