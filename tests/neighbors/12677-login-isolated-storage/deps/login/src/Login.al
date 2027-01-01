codeunit 88610 "LIS Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure SetAtLogin()
    begin
        IsolatedStorage.Set('LisKey', 'vLogin', DataScope::Module);
    end;

    procedure ReadKey(): Text
    var
        Value: Text;
    begin
        if IsolatedStorage.Get('LisKey', DataScope::Module, Value) then
            exit(Value);
        exit('<none>');
    end;

    procedure ReadOtherKey(): Text
    var
        Value: Text;
    begin
        if IsolatedStorage.Get('LisOther', DataScope::Module, Value) then
            exit(Value);
        exit('<none>');
    end;

    procedure ReadCompanyScope(): Text
    var
        Value: Text;
    begin
        if IsolatedStorage.Get('LisKey', DataScope::Company, Value) then
            exit(Value);
        exit('<none>');
    end;

    procedure HasKey(): Boolean
    begin
        exit(IsolatedStorage.Contains('LisKey', DataScope::Module));
    end;

    procedure DeleteKey(): Boolean
    begin
        exit(IsolatedStorage.Delete('LisKey', DataScope::Module));
    end;

    procedure SetKey(Value: Text)
    begin
        IsolatedStorage.Set('LisKey', Value, DataScope::Module);
    end;

    procedure SetKeyEncrypted(Value: Text)
    begin
        IsolatedStorage.SetEncrypted('LisKey', Value, DataScope::Module);
    end;
}
