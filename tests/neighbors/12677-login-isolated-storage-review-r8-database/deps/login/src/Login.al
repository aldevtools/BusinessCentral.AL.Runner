table 88750 "LCR8 Database Setup"
{
    DataPerCompany = false;
    fields
    {
        field(1; "Code"; Code[10]) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

codeunit 88751 "LCR8 Database Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure StoresOnce()
    var
        Setup: Record "LCR8 Database Setup";
    begin
        if IsolatedStorage.Contains('State', DataScope::Module) then
            exit;
        if Setup.Get('SETUP') then
            IsolatedStorage.Set('State', 'ready', DataScope::Module)
        else
            IsolatedStorage.Set('State', 'new', DataScope::Module);
    end;

    procedure Stored() Value: Text
    begin
        if IsolatedStorage.Get('State', DataScope::Module, Value) then;
    end;
}
