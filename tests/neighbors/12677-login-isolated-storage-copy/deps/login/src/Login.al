codeunit 88620 "LIC Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure SetAtLogin()
    begin
        IsolatedStorage.Set('LicKey', 'vLogin', DataScope::Module);
    end;

    procedure ReadKey(): Text
    var
        Value: Text;
    begin
        if IsolatedStorage.Get('LicKey', DataScope::Module, Value) then
            exit(Value);
        exit('<none>');
    end;

    procedure CopyKey()
    begin
        IsolatedStorage.Set('LicKeyCopy', ReadKey(), DataScope::Module);
    end;

    procedure ReadCopiedKey(): Text
    var
        Value: Text;
    begin
        if IsolatedStorage.Get('LicKeyCopy', DataScope::Module, Value) then
            exit(Value);
        exit('<none>');
    end;
}

table 88621 "LIC Copy"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
}

// Runs after the login subscriber above and keeps a copy of its value in a row.
codeunit 88622 "LIC Copier"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure CopyAtLogin()
    var
        Copied: Record "LIC Copy";
        Login: Codeunit "LIC Login";
    begin
        if Copied.Get(1) then
            Copied.Delete();
        Copied."Entry No." := 1;
        Copied.Name := CopyStr(Login.ReadKey(), 1, MaxStrLen(Copied.Name));
        Copied.Insert();
        Login.CopyKey();
    end;
}
