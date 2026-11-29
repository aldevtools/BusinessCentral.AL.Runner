// P22: its OnCompanyOpen subscriber starts code coverage logging and is stopped by the runner. Its install code
// then logs CodeCoverageLog().
table 53527 "IS R4 P22 Log"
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

codeunit 53528 "IS R4 P22 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        CodeCoverageLog(true);
        GlobalLanguage(-5);
    end;
}

codeunit 53529 "IS R4 P22 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R4 P22 Log";
    begin
        Log.K := 'p22 ' + Format(CodeCoverageLog());
        Log.Insert();
    end;
}
