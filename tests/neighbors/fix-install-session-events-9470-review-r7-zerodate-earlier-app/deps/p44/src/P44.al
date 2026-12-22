// P44: installed after P43. Its OnCompanyOpen subscriber runs no report and is stopped by the runner; its install
// trigger writes the row the test reads.
table 53651 "IS R7 P44 Log"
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

codeunit 53652 "IS R7 P44 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Log: Record "IS R7 P44 Log";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        GlobalLanguage(-5);
    end;
}

codeunit 53653 "IS R7 P44 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R7 P44 Log";
    begin
        Log.K := 'p44';
        Log.Insert();
    end;
}
