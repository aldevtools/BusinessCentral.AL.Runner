table 50290 "NBO Log"
{
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; E; Text[30]) { }
    }
    keys { key(PK; Id) { } }
}

codeunit 50290 "NBO A Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Log: Record "NBO Log";
    begin
        Log.E := 'open a';
        Log.Insert();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OnCompleted()
    var
        Log: Record "NBO Log";
    begin
        Log.E := 'completed a';
        Log.Insert();
    end;
}
