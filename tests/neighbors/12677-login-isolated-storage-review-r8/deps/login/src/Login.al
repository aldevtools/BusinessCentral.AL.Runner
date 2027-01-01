table 88740 "LCR8 Writes Setup"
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

/// A login that stores its answer anew each time: the test session's login meets what the later app wrote.
codeunit 88742 "LCR8 Writes Anew"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure StoresAnew()
    var
        Setup: Record "LCR8 Writes Setup";
    begin
        if Setup.Get('SETUP') then
            IsolatedStorage.Set('Anew', 'ready', DataScope::Module)
        else
            IsolatedStorage.Set('Anew', 'new', DataScope::Module);
    end;

    procedure Stored() Value: Text
    begin
        if IsolatedStorage.Get('Anew', DataScope::Module, Value) then;
    end;
}
