// P32: its OnCompanyOpen subscriber calls SetTableView on a local report with a local record, then is stopped by the
// runner; both end with its frame. Its install trigger writes the row the test reads.
table 53604 "IS R6 P32 Log"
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

report 53605 "IS R6 P32 Report"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(L; "IS R6 P32 Log") { }
    }
}

codeunit 53606 "IS R6 P32 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Log: Record "IS R6 P32 Log";
        Rpt: Report "IS R6 P32 Report";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        Rpt.SetTableView(Log);
        GlobalLanguage(-5);
    end;
}

codeunit 53607 "IS R6 P32 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R6 P32 Log";
    begin
        Log.K := 'p32';
        Log.Insert();
    end;
}
