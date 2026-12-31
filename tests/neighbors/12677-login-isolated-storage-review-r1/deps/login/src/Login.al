// A login subscriber that writes one key in each data scope, removes a key, and keeps a counter: its new value is made
// from the value the key had before.
codeunit 88620 "LIR Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure WriteAtLogin()
    var
        Count: Text;
        Number: Integer;
    begin
        IsolatedStorage.Set('LirKey', 'vLogin', DataScope::Module);
        IsolatedStorage.Set('LirKey', 'vLogin', DataScope::Company);
        IsolatedStorage.Set('LirKey', 'vLogin', DataScope::User);
        IsolatedStorage.Set('LirKey', 'vLogin', DataScope::CompanyAndUser);
        if IsolatedStorage.Get('LirCount', DataScope::Module, Count) then
            Evaluate(Number, Count);
        IsolatedStorage.Set('LirCount', Format(Number + 1), DataScope::Module);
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

    procedure ReadCount(): Text
    var
        Value: Text;
    begin
        if IsolatedStorage.Get('LirCount', DataScope::Module, Value) then
            exit(Value);
        exit('<none>');
    end;

    procedure HasCount(): Boolean
    begin
        exit(IsolatedStorage.Contains('LirCount', DataScope::Module));
    end;

    procedure SetCount(Value: Text)
    begin
        IsolatedStorage.Set('LirCount', Value, DataScope::Module);
    end;
}
