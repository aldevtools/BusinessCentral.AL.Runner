// P10: its OnCompanyOpen subscriber creates a task and commits it, and is stopped by the runner (a language id it refuses
// at run time). Its install code logs a row.
table 53480 "IS R3 P10 Log"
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

codeunit 53481 "IS R3 P10 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        T: Guid;
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        T := TaskScheduler.CreateTask(Codeunit::"IS R3 P10 Install", 0, true);
        Commit();
        GlobalLanguage(-5);
    end;
}

codeunit 53482 "IS R3 P10 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R3 P10 Log";
    begin
        Log.K := 'p10 install';
        Log.Insert();
    end;
}
