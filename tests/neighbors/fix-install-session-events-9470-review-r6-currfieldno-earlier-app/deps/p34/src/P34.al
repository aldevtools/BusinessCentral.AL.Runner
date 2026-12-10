// P34: installed after P33. Its OnCompanyOpen subscriber changes nothing and is stopped by the runner; its install
// trigger writes the row the test reads.
table 53612 "IS R6 P34 Log"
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

codeunit 53613 "IS R6 P34 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Log: Record "IS R6 P34 Log";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        GlobalLanguage(-5);
    end;
}

codeunit 53614 "IS R6 P34 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R6 P34 Log";
    begin
        Log.K := 'p34';
        Log.Insert();
    end;
}
