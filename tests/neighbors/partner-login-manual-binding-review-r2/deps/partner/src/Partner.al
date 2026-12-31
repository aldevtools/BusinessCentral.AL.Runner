// A partner login subscriber binds a manual subscriber that a SingleInstance codeunit keeps in an array (not the pinned
// holder shape) and raises to it during the login; the call writes a row.
table 60900 "LMC Login Row"
{
    fields { field(1; Id; Integer) { } }
}

codeunit 60901 "LMC Publisher"
{
    procedure Raise() Calls: Integer
    begin
        OnProbe(Calls);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnProbe(var Calls: Integer)
    begin
    end;
}

codeunit 60902 "LMC Sub"
{
    EventSubscriberInstance = Manual;

    var
        Count: Integer;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"LMC Publisher", 'OnProbe', '', false, false)]
    local procedure OnProbe(var Calls: Integer)
    var
        Row: Record "LMC Login Row";
    begin
        if Row.Insert() then;
        Count += 1;
        Calls := Count;
    end;
}

codeunit 60903 "LMC Holder"
{
    SingleInstance = true;

    var
        Subs: array[1] of Codeunit "LMC Sub";

    procedure BindAndRaise()
    var
        Publisher: Codeunit "LMC Publisher";
    begin
        if BindSubscription(Subs[1]) then
            Publisher.Raise();
    end;
}

codeunit 60904 "LMC Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure OnAfterLogin()
    var
        Holder: Codeunit "LMC Holder";
    begin
        Holder.BindAndRaise();
    end;
}
