table 88700 "LCR7 Version Row"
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

/// A login that stores the row version of a row it makes once: the counter behind it is not data.
codeunit 88701 "LCR7 Version Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure StoresRowVersion()
    var
        Row: Record "LCR7 Version Row";
    begin
        if not Row.Get('N') then begin
            Row."Code" := 'N';
            Row.Insert();
            IsolatedStorage.Set('Version', Format(Row.SystemRowVersion), DataScope::Module);
        end;
    end;

    procedure Stored(): Text
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('Version', DataScope::Module, Value) then
            exit('<none>');
        exit(Value);
    end;
}
