// P40: its OnCompanyOpen subscriber writes a Query as CSV into the Blob of a local temporary record, then is stopped by
// the runner; the record ends with its frame. Its install trigger writes the row the test reads.
table 53633 "IS R6 P40 Log"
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

codeunit 53634 "IS R6 P40 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Log: Record "IS R6 P40 Log";
        TB: Record "IS R6 P40 Blob";
        OS: OutStream;
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        TB.B.CreateOutStream(OS);
        Query.SaveAsCsv(Query::"IS R6 P40 Q", OS);
        GlobalLanguage(-5);
    end;
}

codeunit 53635 "IS R6 P40 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R6 P40 Log";
    begin
        Log.K := 'p40';
        Log.Insert();
    end;
}

table 53636 "IS R6 P40 Blob"
{
    TableType = Temporary;
    fields
    {
        field(1; Id; Integer) { }
        field(2; B; Blob) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

query 53637 "IS R6 P40 Q"
{
    elements
    {
        dataitem(L; "IS R6 P40 Log")
        {
            column(K; K) { }
        }
    }
}
