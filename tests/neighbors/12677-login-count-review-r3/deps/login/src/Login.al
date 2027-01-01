/// Values a login makes from what the login before it left. Three subscribers of one app, no install code.
codeunit 88640 "LCR Earlier"
{
    SingleInstance = true;

    var
        Number: Integer;

    procedure Put(Value: Integer)
    begin
        Number := Value;
    end;

    procedure Get(): Integer
    begin
        exit(Number);
    end;
}

codeunit 88641 "LCR Reads"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure ReadsTheCount()
    var
        Api: Codeunit "LCR Api";
        Earlier: Codeunit "LCR Earlier";
    begin
        Earlier.Put(Api.Number('Count'));
    end;
}

codeunit 88642 "LCR Stores"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure StoresTheCount()
    var
        Earlier: Codeunit "LCR Earlier";
    begin
        IsolatedStorage.Set('Count', Format(Earlier.Get() + 1), DataScope::Module);
    end;
}

codeunit 88643 "LCR Derives"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure DerivesOtherKeys()
    var
        Api: Codeunit "LCR Api";
        Copies: Codeunit "LCR Copies";
    begin
        IsolatedStorage.Set('Total', Format(Api.Number('Count') + 1), DataScope::Module);
        if IsolatedStorage.Contains('Init', DataScope::Module) then
            IsolatedStorage.Set('Mode', 'again', DataScope::Module)
        else
            IsolatedStorage.Set('Mode', 'first', DataScope::Module);
        IsolatedStorage.Set('Init', 'x', DataScope::Module);
        if IsolatedStorage.Contains('Toggle', DataScope::Module) then
            IsolatedStorage.Delete('Toggle', DataScope::Module)
        else
            IsolatedStorage.Set('Toggle', 'on', DataScope::Module);
        IsolatedStorage.Set('Fixed', 'v', DataScope::Module);
        Copies.Put(Api.Value('Count'));
    end;
}

codeunit 88644 "LCR Copies"
{
    SingleInstance = true;

    var
        OfCount: Text;

    procedure Put(Value: Text)
    begin
        OfCount := Value;
    end;

    procedure Get(): Text
    begin
        exit(OfCount);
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

    procedure Number(KeyName: Text): Integer
    var
        Stored: Text;
        Result: Integer;
    begin
        if IsolatedStorage.Get(KeyName, DataScope::Module, Stored) then
            Evaluate(Result, Stored);
        exit(Result);
    end;

    procedure Has(KeyName: Text): Boolean
    begin
        exit(IsolatedStorage.Contains(KeyName, DataScope::Module));
    end;

    procedure Put(KeyName: Text; NewValue: Text)
    begin
        IsolatedStorage.Set(KeyName, NewValue, DataScope::Module);
    end;
}
