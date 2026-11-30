// P27: its install code copies a RecordRef by assignment (RR2 := RR1); both handles end with the install code.
table 53570 "IS R5 P27 Log"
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

codeunit 53571 "IS R5 P27 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        exit;
    end;
}

codeunit 53572 "IS R5 P27 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        RR1: RecordRef;
        RR2: RecordRef;
    begin
        RR1.Open(Database::"IS R5 P27 Log");
        RR2 := RR1;
    end;
}
