// P23: its OnCompanyOpen subscriber seeds the Random sequence in its install session and runs to its end.
table 53530 "IS R4 P23 Log"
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

codeunit 53531 "IS R4 P23 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        Randomize(5);
    end;
}

codeunit 53532 "IS R4 P23 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R4 P23 Log";
    begin
        Log.K := 'p23';
        Log.Insert();
    end;
}
