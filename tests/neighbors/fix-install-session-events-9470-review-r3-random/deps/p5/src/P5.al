// P5: its OnCompanyOpen subscriber moves the session's Random sequence and is stopped by the runner (a language id it
// refuses at run time). Its install code then draws from that sequence.
table 53450 "IS R3 P5 Log"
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

codeunit 53451 "IS R3 P5 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        Randomize(7);
        if Random(100) > 0 then;
        GlobalLanguage(-5);
    end;
}

codeunit 53452 "IS R3 P5 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R3 P5 Log";
    begin
        Log.K := 'p5 ' + Format(Random(1000));
        Log.Insert();
    end;
}
