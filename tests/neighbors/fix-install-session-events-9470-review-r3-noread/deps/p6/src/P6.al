// P6: the same stopped subscriber as P5's; its install code does not read Random.
table 53453 "IS R3 P6 Log"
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

codeunit 53454 "IS R3 P6 Subs"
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

codeunit 53455 "IS R3 P6 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R3 P6 Log";
    begin
        Log.K := 'p6 install';
        Log.Insert();
    end;
}
