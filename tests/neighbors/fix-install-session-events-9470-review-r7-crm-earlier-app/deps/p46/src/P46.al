// P46: installed after P45. Its OnCompanyOpen subscriber touches no CRM table and is stopped by the runner; its install
// trigger writes the row the test reads.
table 53657 "IS R7 P46 Log"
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

codeunit 53658 "IS R7 P46 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Log: Record "IS R7 P46 Log";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        GlobalLanguage(-5);
    end;
}

codeunit 53659 "IS R7 P46 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R7 P46 Log";
    begin
        Log.K := 'p46';
        Log.Insert();
    end;
}
