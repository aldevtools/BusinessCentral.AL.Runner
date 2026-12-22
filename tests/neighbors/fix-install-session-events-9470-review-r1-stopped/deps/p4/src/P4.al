// P4: its OnCompanyOpen subscriber draws from the session's Random sequence, which a stop does not set back, and writes a
// row, then is stopped by the runner. Its install code still runs, as on main.
table 53442 "IS R1 P4 Seen"
{
    fields
    {
        field(1; K; Code[20]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

codeunit 53443 "IS R1 P4 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Seen: Record "IS R1 P4 Seen";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        Randomize(7);
        Seen.K := 'SUB';
        if Seen.Insert() then;
        GlobalLanguage(-5);
    end;
}

codeunit 53444 "IS R1 P4 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Seen: Record "IS R1 P4 Seen";
    begin
        Seen.K := 'INSTALL';
        Seen.Insert();
    end;
}
