// Subscribers of the app under test.
codeunit 50650 "NB Cu Aut Subs"
{
    [EventSubscriber(ObjectType::Codeunit, 50600, 'OnIntegration', '', false, false)]
    local procedure IntegrationById(var Collected: Text)
    begin
        Collected += 'AutById;';
    end;

    [EventSubscriber(ObjectType::Codeunit, 50600, 'OnIntegration', '', true, true)]
    local procedure IntegrationSkipTrue(var Collected: Text)
    begin
        Collected += 'AutSkipTrue;';
    end;
}

codeunit 50651 "NB Cu Aut Sender"
{
    [EventSubscriber(ObjectType::Codeunit, 50600, 'OnSender', '', false, false)]
    local procedure SenderById(Sender: Codeunit "NB Cu Pub"; var Collected: Text)
    begin
        Collected += 'AutSender;';
    end;
}

codeunit 50652 "NB Cu Aut Manual"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, 50600, 'OnIntegration', '', false, false)]
    local procedure ManualById(var Collected: Text)
    begin
        Collected += 'AutManual;';
    end;
}

codeunit 50653 "NB Cu Aut Mixed"
{
    [EventSubscriber(ObjectType::Codeunit, 50600, 'OnMixed', '', true, false)]
    local procedure MixedById(var Collected: Text)
    begin
        Collected += 'AutMixed;';
    end;
}

codeunit 50659 "NB Cu Aut Business Served"
{
    [EventSubscriber(ObjectType::Codeunit, 50600, 'OnBusinessServed', '', false, false)]
    local procedure BusinessServedById(var Collected: Text)
    begin
        Collected += 'AutBusinessServed;';
    end;
}

codeunit 50654 "NB Cu Aut Business Sender"
{
    [EventSubscriber(ObjectType::Codeunit, 50600, 'OnBusinessSender', '', false, false)]
    local procedure BusinessSenderById(var Collected: Text)
    begin
        Collected += 'AutBusinessSender;';
    end;
}

codeunit 50655 "NB Cu Aut Global"
{
    [EventSubscriber(ObjectType::Codeunit, 50600, 'OnGlobal', '', false, false)]
    local procedure GlobalById(var Collected: Text)
    begin
        Collected += 'AutGlobal;';
    end;

    [EventSubscriber(ObjectType::Codeunit, 50600, 'OnIsolated', '', false, false)]
    local procedure IsolatedById(var Collected: Text)
    begin
        Collected += 'AutIsolated;';
    end;
}

codeunit 50656 "NB Cu Aut Ms"
{
    [EventSubscriber(ObjectType::Codeunit, 50620, 'OnMs', '', false, false)]
    local procedure MsById(var Collected: Text)
    begin
        Collected += 'AutMs;';
    end;
}

codeunit 50657 "NB Cu Aut Ms Name"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Cu Ms Pub", 'OnMs', '', false, false)]
    local procedure MsByName(var Collected: Text)
    begin
        Collected += 'AutMsName;';
    end;
}

codeunit 50658 "NB Cu Aut Name"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Cu Pub", 'OnName', '', false, false)]
    local procedure ByName(var Collected: Text)
    begin
        Collected += 'AutName;';
    end;
}
