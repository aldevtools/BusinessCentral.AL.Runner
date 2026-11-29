// P9: its OnCompanyOpen subscriber calls Hyperlink, a builtin outside the runner's kept list, and is stopped. Its install
// code logs a row.
table 53466 "IS R3 P9 Log"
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

codeunit 53467 "IS R3 P9 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        Hyperlink('https://example.com');
        GlobalLanguage(-5);
    end;
}

codeunit 53468 "IS R3 P9 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R3 P9 Log";
    begin
        Log.K := 'p9 install';
        Log.Insert();
    end;
}
