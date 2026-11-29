// P25: its install code sets a filter in filter group 1, which ends with its install session
// (G1sInstallSessionTests.al:55-63).
table 53536 "IS R4 P25 Log"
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

codeunit 53537 "IS R4 P25 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        exit;
    end;
}

codeunit 53538 "IS R4 P25 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R4 P25 Log";
    begin
        Log.FilterGroup(1);
        Log.SetRange(K, 'x');
    end;
}
