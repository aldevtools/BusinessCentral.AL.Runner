// P47: its OnCompanyOpen subscriber binds a local manual subscriber, whose instance dies with the subscriber's frame, and
// is stopped by the runner. Its install code raises the event the binding would catch.
table 53661 "IS R7 P47 Log"
{
    DataPerCompany = false;
    fields
    {
        field(1; K; Text[50]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

codeunit 53662 "IS R7 P47 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Log: Record "IS R7 P47 Log";
        S: Codeunit "IS R7 P47 Manual";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        BindSubscription(S);
        GlobalLanguage(-5);
    end;
}

codeunit 53663 "IS R7 P47 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R7 P47 Log";
        P: Codeunit "IS R7 P47 Pinger";
    begin
        P.Ping();
        Log.K := 'p47 install';
        Log.Insert();
    end;
}

codeunit 53664 "IS R7 P47 Manual"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"IS R7 P47 Pinger", 'OnPing', '', false, false)]
    local procedure OnPing()
    var
        Log: Record "IS R7 P47 Log";
    begin
        Log.K := 'p47 caught';
        Log.Insert();
    end;
}

codeunit 53665 "IS R7 P47 Pinger"
{
    [IntegrationEvent(false, false)]
    procedure OnPing()
    begin
    end;

    procedure Ping()
    begin
        OnPing();
    end;
}
