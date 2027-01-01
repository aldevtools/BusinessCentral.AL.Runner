enum 88760 "LCR8 Enum Kind"
{
    Extensible = true;
    value(0; None) { }
    value(1; One) { }
}

table 88761 "LCR8 Enum Row"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Kind; Enum "LCR8 Enum Kind") { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

codeunit 88762 "LCR8 Enum Has Value"
{
    trigger OnRun()
    var
        Row: Record "LCR8 Enum Row";
    begin
        Row.SetFilter(Kind, 'Added');
    end;
}

/// A login whose answer depends on the values of an enum that the later app extends.
codeunit 88763 "LCR8 Enum Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure StoresAnew()
    begin
        if Codeunit.Run(Codeunit::"LCR8 Enum Has Value") then
            IsolatedStorage.Set('State', 'ready', DataScope::Module)
        else
            IsolatedStorage.Set('State', 'new', DataScope::Module);
    end;

    procedure Stored() Value: Text
    begin
        if IsolatedStorage.Get('State', DataScope::Module, Value) then;
    end;
}
