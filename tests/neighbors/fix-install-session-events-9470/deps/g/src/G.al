// G: per-company install code, and an OnCompanyOpen subscriber that fails while G's install code has not run yet.
codeunit 52964 "IS G Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        W: Codeunit "IS Log Write";
    begin
        W.Note('G install per company');
    end;
}

codeunit 52965 "IS G Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        W: Codeunit "IS Log Write";
        Log: Record "IS Log";
    begin
        W.Note('G OnCompanyOpen');
        Log.SetRange(Kind, 'G install per company');
        if Session.GetExecutionContext() = ExecutionContext::Install then
            if Log.IsEmpty() then
                Error('G stops before its install code');
    end;
}
