// P24: installed after P23; its OnCompanyOpen subscriber seeds the sequence again without a draw and is stopped by
// the runner. Its install code then draws.
table 53533 "IS R4 P24 Log"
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

codeunit 53534 "IS R4 P24 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        Randomize(7);
        GlobalLanguage(-5);
    end;
}

codeunit 53535 "IS R4 P24 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R4 P24 Log";
    begin
        Log.K := 'p24 ' + Format(Random(1000));
        Log.Insert();
    end;
}
