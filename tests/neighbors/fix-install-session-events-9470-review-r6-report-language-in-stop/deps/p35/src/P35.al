// P35: its OnCompanyOpen subscriber sets the language of a local report, then is stopped by the runner; the report
// ends with its frame. Its install trigger writes the row the test reads.
table 53616 "IS R6 P35 Log"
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

report 53617 "IS R6 P35 Report"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(L; "IS R6 P35 Log") { }
    }
}

codeunit 53618 "IS R6 P35 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Rpt: Report "IS R6 P35 Report";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        Rpt.Language(1031);
        GlobalLanguage(-5);
    end;
}

codeunit 53619 "IS R6 P35 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R6 P35 Log";
    begin
        Log.K := 'p35';
        Log.Insert();
    end;
}
