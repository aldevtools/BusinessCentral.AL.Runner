// P7: the same stopped subscriber as P5's; its install code starts a sequence of its own (Randomize with a seed) before
// it draws.
table 53456 "IS R3 P7 Log"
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

codeunit 53457 "IS R3 P7 Subs"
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

codeunit 53458 "IS R3 P7 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R3 P7 Log";
    begin
        Randomize(3);
        Log.K := 'p7 ' + Format(Random(1000));
        Log.Insert();
    end;
}
