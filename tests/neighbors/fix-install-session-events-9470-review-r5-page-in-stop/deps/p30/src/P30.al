// P30: its OnCompanyOpen subscriber gives a Page variable of its own an instance (SetRecord), then is stopped by the
// runner; the page ends with its frame. Its install trigger writes the row the test reads.
table 53591 "IS R5 P30 Log"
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

page 53592 "IS R5 P30 Card"
{
    SourceTable = "IS R5 P30 Log";
    layout
    {
        area(Content)
        {
            field(K; Rec.K) { }
        }
    }
}

codeunit 53593 "IS R5 P30 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Log: Record "IS R5 P30 Log";
        Card: Page "IS R5 P30 Card";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        Card.SetRecord(Log);
        GlobalLanguage(-5);
    end;
}

codeunit 53594 "IS R5 P30 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R5 P30 Log";
    begin
        Log.K := 'p30';
        Log.Insert();
    end;
}
