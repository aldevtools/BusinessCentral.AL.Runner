table 88770 "LCR8 Stays Setup"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

/// A login that stores its answer once. The login at the publish of this app ran before the later app wrote anything.
codeunit 88771 "LCR8 Stays Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure StoresOnce()
    var
        Setup: Record "LCR8 Stays Setup";
    begin
        if IsolatedStorage.Contains('Once', DataScope::Module) then
            exit;
        if Setup.Get('SETUP') or NumberSequence.Exists('LCR8Seq') then
            IsolatedStorage.Set('Once', 'ready', DataScope::Module)
        else
            IsolatedStorage.Set('Once', 'new', DataScope::Module);
    end;

    procedure Stored() Value: Text
    begin
        if IsolatedStorage.Get('Once', DataScope::Module, Value) then;
    end;
}
