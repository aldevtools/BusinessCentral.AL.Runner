// P37: installed after P36. Its OnCompanyOpen subscriber changes nothing and is stopped by the runner; its install
// trigger writes the row the test reads.
table 53622 "IS R6 P37 Log"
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

codeunit 53623 "IS R6 P37 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Log: Record "IS R6 P37 Log";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        GlobalLanguage(-5);
    end;
}

codeunit 53624 "IS R6 P37 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R6 P37 Log";
    begin
        Log.K := 'p37';
        Log.Insert();
    end;
}
