table 50150 "NB Log"
{
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; E; Text[50]) { }
    }
    keys { key(PK; Id) { } }
}

// A higher codeunit id than the subscriber of the app that depends on this one.
codeunit 50159 "NB Base Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Log: Record "NB Log";
    begin
        Log.E := 'base';
        Log.Insert();
    end;
}
