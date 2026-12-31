// A manual subscriber of another partner app than the one whose login subscriber binds it and whose codeunit holds it.
codeunit 60920 "LMB Other Publisher"
{
    procedure Raise() Hits: Text
    begin
        OnOther(Hits);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnOther(var Hits: Text)
    begin
    end;
}

codeunit 60921 "LMB Other Sub"
{
    EventSubscriberInstance = Manual;

    var
        Calls: Integer;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"LMB Other Publisher", 'OnOther', '', false, false)]
    local procedure OnOther(var Hits: Text)
    begin
        Calls += 1;
        Hits += 'other' + Format(Calls) + ';';
    end;
}
