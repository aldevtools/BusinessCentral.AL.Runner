/// A login that stores constants and reads nothing of an earlier login. One subscriber, no install code.
codeunit 88641 "LCR Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure StoresConstants()
    begin
        IsolatedStorage.Set('Mode', 'again', DataScope::Module);
        IsolatedStorage.Set('Init', 'x', DataScope::Module);
    end;
}

codeunit 88645 "LCR Api"
{
    procedure Value(KeyName: Text): Text
    var
        Stored: Text;
    begin
        if not IsolatedStorage.Get(KeyName, DataScope::Module, Stored) then
            exit('<none>');
        exit(Stored);
    end;

    procedure Has(KeyName: Text): Boolean
    begin
        exit(IsolatedStorage.Contains(KeyName, DataScope::Module));
    end;
}
