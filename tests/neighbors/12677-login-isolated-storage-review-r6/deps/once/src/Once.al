/// A login that stores one value once, made from what tells its session apart. A later login changes no entry.
codeunit 88660 "LCR Once"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure StoresOnce()
    begin
        if not IsolatedStorage.Contains('First', DataScope::Module) then
            IsolatedStorage.Set('First', Format(SessionId()), DataScope::Module);
    end;

    procedure First(): Text
    var
        Stored: Text;
    begin
        if not IsolatedStorage.Get('First', DataScope::Module, Stored) then
            exit('<none>');
        exit(Stored);
    end;

    procedure HasOther(): Boolean
    begin
        exit(IsolatedStorage.Contains('Other', DataScope::Module));
    end;

}
