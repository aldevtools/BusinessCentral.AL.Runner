// P29: its OnCompanyOpen subscriber copies a RecordRef into a local of its own (RR2 := RR1), then is stopped by the
// runner; both handles end with its frame. Its install trigger writes the row the test reads.
table 53581 "IS R5 P29 Log"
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

codeunit 53582 "IS R5 P29 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        RR1: RecordRef;
        RR2: RecordRef;
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        RR1.Open(Database::"IS R5 P29 Log");
        RR2 := RR1;
        GlobalLanguage(-5);
    end;
}

codeunit 53583 "IS R5 P29 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R5 P29 Log";
    begin
        Log.K := 'p29';
        Log.Insert();
    end;
}
