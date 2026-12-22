// P39: installed after P38. Its OnCompanyOpen subscriber changes nothing and is stopped by the runner; its install
// trigger writes the row the test reads.
table 53629 "IS R6 P39 Log"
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

codeunit 53630 "IS R6 P39 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Log: Record "IS R6 P39 Log";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        GlobalLanguage(-5);
    end;
}

codeunit 53631 "IS R6 P39 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R6 P39 Log";
    begin
        Log.K := 'p39';
        Log.Insert();
    end;
}
