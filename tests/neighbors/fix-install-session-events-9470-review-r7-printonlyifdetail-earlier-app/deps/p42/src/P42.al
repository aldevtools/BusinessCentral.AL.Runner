// P42: installed after P41. Its OnCompanyOpen subscriber runs no report and is stopped by the runner; its install
// trigger writes the row the test reads.
table 53643 "IS R7 P42 Log"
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

codeunit 53644 "IS R7 P42 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Log: Record "IS R7 P42 Log";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        GlobalLanguage(-5);
    end;
}

codeunit 53645 "IS R7 P42 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R7 P42 Log";
    begin
        Log.K := 'p42';
        Log.Insert();
    end;
}
