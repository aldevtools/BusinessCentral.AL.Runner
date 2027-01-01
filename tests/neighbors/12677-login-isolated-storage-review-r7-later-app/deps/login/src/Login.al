table 88720 "LCR7 Later Row"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Amount; Integer) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

/// A login that stores what an inserted row holds. The app under test, installed later, subscribes the insert.
codeunit 88721 "LCR7 Later Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure StoresAmount()
    var
        Row: Record "LCR7 Later Row";
    begin
        if not IsolatedStorage.Contains('Amount', DataScope::Module) then begin
            Row."Code" := 'E';
            Row.Insert(true);
            Row.Delete();
            IsolatedStorage.Set('Amount', Format(Row.Amount), DataScope::Module);
        end;
    end;

    procedure Stored(): Text
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('Amount', DataScope::Module, Value) then
            exit('<none>');
        exit(Value);
    end;
}
