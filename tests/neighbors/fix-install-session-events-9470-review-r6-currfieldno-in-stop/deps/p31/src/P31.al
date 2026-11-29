// P31: its OnCompanyOpen subscriber sets CurrFieldNo on a local record, then is stopped by the runner; the record
// ends with its frame. Its install trigger writes the row the test reads.
table 53600 "IS R6 P31 Log"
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

    // CurrFieldNo is set by assignment in table code on the implicit Rec.
    procedure MarkField()
    begin
        CurrFieldNo := 1;
    end;
}

codeunit 53601 "IS R6 P31 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Log: Record "IS R6 P31 Log";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        Log.MarkField();
        GlobalLanguage(-5);
    end;
}

codeunit 53602 "IS R6 P31 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R6 P31 Log";
    begin
        Log.K := 'p31';
        Log.Insert();
    end;
}
