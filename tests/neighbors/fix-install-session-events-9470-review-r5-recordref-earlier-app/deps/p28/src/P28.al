// P28: installed after P27. Its OnCompanyOpen subscriber changes nothing and is stopped by the runner; its install
// trigger writes the row the test reads.
table 53573 "IS R5 P28 Log"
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

codeunit 53574 "IS R5 P28 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        GlobalLanguage(-5);
    end;
}

codeunit 53575 "IS R5 P28 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R5 P28 Log";
    begin
        Log.K := 'p28';
        Log.Insert();
    end;
}
