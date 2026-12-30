dotnet
{
    assembly("mscorlib")
    {
        type("System.Exception"; NbExc) { }
        type("System.Type"; NbType) { }
    }
}

table 77260 "NB Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { }
    }
}

codeunit 77261 "NB Static"
{
}

codeunit 77262 "NB Static Single"
{
    SingleInstance = true;
}

codeunit 77263 "NB Manual"
{
    EventSubscriberInstance = Manual;
}

codeunit 77264 "NB Manual Single"
{
    EventSubscriberInstance = Manual;
    SingleInstance = true;
}

codeunit 77265 "NB Publisher"
{
    procedure Raise()
    begin
        OnPing();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPing()
    begin
    end;
}

codeunit 77266 "NB Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Publisher", 'OnPing', '', false, false)]
    local procedure OnPing()
    var
        Static: Codeunit "NB Static";
    begin
        if BindSubscription(Static) then
            Error('true');
    end;
}

codeunit 77267 "NB Runner"
{
    trigger OnRun()
    var
        Row: Record "NB Row";
        Static: Codeunit "NB Static";
    begin
        Row.Id := 1;
        Row.Insert();
        if BindSubscription(Static) then
            Error('true');
    end;
}
