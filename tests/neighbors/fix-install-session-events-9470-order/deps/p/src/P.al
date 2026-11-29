// P: a Company Triggers subscriber that writes its own log in an install session; no dependency path to Q.
table 52970 "IS Order Log"
{
    DataPerCompany = false;
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; Kind; Text[60]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 52971 "IS P Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Log: Record "IS Order Log";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        Log.Kind := 'P OnCompanyOpen';
        Log.Insert();
    end;
}
