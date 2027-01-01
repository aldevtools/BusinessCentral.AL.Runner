// A test leaves a row here; a login after it writes the second key too.
table 88621 "LIH Mark"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
    }
}

codeunit 88620 "LIH Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure SetAtLogin()
    var
        Mark: Record "LIH Mark";
    begin
        IsolatedStorage.Set('LihKey', 'vLogin', DataScope::Module);
        if Mark.Get(1) then
            IsolatedStorage.Set('LihLater', 'vLogin', DataScope::Module);
    end;

    procedure ReadKey(KeyName: Text): Text
    var
        Value: Text;
    begin
        if IsolatedStorage.Get(KeyName, DataScope::Module, Value) then
            exit(Value);
        exit('<none>');
    end;
}
