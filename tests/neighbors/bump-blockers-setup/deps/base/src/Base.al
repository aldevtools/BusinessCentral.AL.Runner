table 50101 "NB Seen"
{
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; E; Text[100]) { }
    }
    keys { key(PK; Id) { } }
}

table 50150 "NB Base Arm"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}

// A higher codeunit id than the subscriber of the app that depends on this one.
codeunit 50159 "NB Base Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Arm: Record "NB Base Arm";
        Seen: Record "NB Seen";
    begin
        if Arm.Get(1) then begin
            Seen.E := 'base';
            Seen.Insert();
        end;
    end;
}
