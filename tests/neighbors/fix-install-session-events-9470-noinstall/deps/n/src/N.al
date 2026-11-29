// N: a partner dependency app with per-company install code and its own OnCompanyOpen subscriber. The app under test has
// no install code, so nothing else asks for the dependency apps' Company Triggers subscribers to be compiled.
table 52982 "IS NI Log"
{
    DataPerCompany = false;
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; Kind; Text[50]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 52983 "IS NI Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS NI Log";
    begin
        Log.Kind := 'install';
        Log.Insert();
    end;
}

codeunit 52984 "IS NI Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Log: Record "IS NI Log";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        Log.Kind := 'open';
        Log.Insert();
    end;
}
