// A partner dependency app: a publisher codeunit with the event kinds of the probe and without, and subscribers of its own by id and by name.
codeunit 50600 "NB Cu Pub"
{
    procedure Raise(Which: Text): Text
    var
        Collected: Text;
    begin
        case Which of
            'integration':
                OnIntegration(Collected);
            'sender':
                OnSender(Collected);
            'business':
                OnBusiness(Collected);
            'mixed':
                OnMixed(Collected);
            'business served':
                OnBusinessServed(Collected);
            'business sender':
                OnBusinessSender(Collected);
            'name':
                OnName(Collected);
            'global':
                OnGlobal(Collected);
            'isolated':
                OnIsolated(Collected);
        end;
        exit(Collected);
    end;

    [IntegrationEvent(false, false)]
    procedure OnIntegration(var Collected: Text)
    begin
    end;

    [IntegrationEvent(true, false)]
    procedure OnSender(var Collected: Text)
    begin
    end;

    [BusinessEvent(false)]
    procedure OnBusiness(var Collected: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnMixed(var Collected: Text)
    begin
    end;

    [BusinessEvent(false)]
    procedure OnBusinessServed(var Collected: Text)
    begin
    end;

    [BusinessEvent(true)]
    procedure OnBusinessSender(var Collected: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnName(var Collected: Text)
    begin
    end;

    [IntegrationEvent(false, true)]
    procedure OnGlobal(var Collected: Text)
    begin
    end;

    [IntegrationEvent(false, false, true)]
    procedure OnIsolated(var Collected: Text)
    begin
    end;
}

codeunit 50601 "NB Cu Pub Own Subs"
{
    [EventSubscriber(ObjectType::Codeunit, 50600, 'OnIntegration', '', false, false)]
    local procedure ById(var Collected: Text)
    begin
        Collected += 'PubById;';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Cu Pub", 'OnIntegration', '', false, false)]
    local procedure ByName(var Collected: Text)
    begin
        Collected += 'PubByName;';
    end;

    [EventSubscriber(ObjectType::Codeunit, 50600, 'OnSender', '', true, true)]
    local procedure SkipTrue(Sender: Codeunit "NB Cu Pub"; var Collected: Text)
    begin
        Collected += 'PubSkipTrue;';
    end;
}
