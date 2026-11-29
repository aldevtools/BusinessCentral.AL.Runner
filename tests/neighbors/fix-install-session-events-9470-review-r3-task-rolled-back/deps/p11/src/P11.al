// P11: its OnCompanyOpen subscriber creates a task it does not commit, and is stopped by the runner (a language id it refuses
// at run time). Its install code logs a row.
table 53484 "IS R3 P11 Log"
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

codeunit 53485 "IS R3 P11 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        T: Guid;
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        T := TaskScheduler.CreateTask(Codeunit::"IS R3 P11 Install", 0, true);
        GlobalLanguage(-5);
    end;
}

codeunit 53486 "IS R3 P11 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R3 P11 Log";
    begin
        Log.K := 'p11 install';
        Log.Insert();
    end;
}
