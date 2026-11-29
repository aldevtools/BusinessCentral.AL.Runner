// P20: its OnCompanyOpen subscriber catches an error and is stopped by the runner (a language id it refuses at run
// time). Its install code then logs GetLastErrorText.
table 53520 "IS R4 P20 Log"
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

codeunit 53521 "IS R4 P20 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        if not Codeunit.Run(Codeunit::"IS R4 P20 Failer") then;
        GlobalLanguage(-5);
    end;
}

codeunit 53522 "IS R4 P20 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R4 P20 Log";
    begin
        Log.K := 'p20 ' + GetLastErrorText();
        Log.Insert();
    end;
}

codeunit 53523 "IS R4 P20 Failer"
{
    trigger OnRun()
    begin
        Error('boom');
    end;
}
