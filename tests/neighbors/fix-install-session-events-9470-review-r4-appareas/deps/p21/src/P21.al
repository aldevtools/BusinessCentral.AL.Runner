// P21: its OnCompanyOpen subscriber sets the application areas and is stopped by the runner. Its install code
// then logs ApplicationArea().
table 53524 "IS R4 P21 Log"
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

codeunit 53525 "IS R4 P21 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        ApplicationArea('#Suite');
        GlobalLanguage(-5);
    end;
}

codeunit 53526 "IS R4 P21 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R4 P21 Log";
    begin
        Log.K := 'p21 ' + ApplicationArea();
        Log.Insert();
    end;
}
