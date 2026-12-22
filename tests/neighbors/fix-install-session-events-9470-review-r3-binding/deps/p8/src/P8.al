// P8: its OnCompanyOpen subscriber binds a manual subscriber whose instance a reference cycle keeps alive, and is stopped
// by the runner. Its install code raises the event the binding catches.
table 53459 "IS R3 P8 Log"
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

codeunit 53460 "IS R3 P8 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        S: Codeunit "IS R3 P8 Manual";
        H: Codeunit "IS R3 P8 Holder";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        S.SetHolder(H);
        H.SetSub(S);
        BindSubscription(S);
        GlobalLanguage(-5);
    end;
}

codeunit 53461 "IS R3 P8 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R3 P8 Log";
        P: Codeunit "IS R3 P8 Pinger";
    begin
        P.Ping();
        Log.K := 'p8 install';
        Log.Insert();
    end;
}

codeunit 53462 "IS R3 P8 Manual"
{
    EventSubscriberInstance = Manual;

    var
        H: Codeunit "IS R3 P8 Holder";

    procedure SetHolder(NewH: Codeunit "IS R3 P8 Holder")
    begin
        H := NewH;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"IS R3 P8 Pinger", 'OnPing', '', false, false)]
    local procedure OnPing()
    var
        Log: Record "IS R3 P8 Log";
    begin
        Log.K := 'p8 caught';
        Log.Insert();
    end;
}

codeunit 53463 "IS R3 P8 Holder"
{
    var
        S: Codeunit "IS R3 P8 Manual";

    procedure SetSub(NewS: Codeunit "IS R3 P8 Manual")
    begin
        S := NewS;
    end;
}

codeunit 53464 "IS R3 P8 Pinger"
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
