// P26: installed after P25; its OnCompanyOpen subscriber is stopped by the runner before it changes anything.
table 53539 "IS R4 P26 Log"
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

codeunit 53540 "IS R4 P26 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        GlobalLanguage(-5);
    end;
}

codeunit 53541 "IS R4 P26 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R4 P26 Log";
    begin
        Log.K := 'p26';
        Log.Insert();
    end;
}
