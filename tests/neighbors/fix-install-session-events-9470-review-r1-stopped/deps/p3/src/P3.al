// P3: its OnCompanyOpen subscriber writes a table of its own, commits a row and an isolated storage key, switches the
// language and WorkDate, and is stopped by the runner (a language id it refuses at run time) with no set-back. Its install
// code writes a row with the language and whether it sees the key.
table 53415 "IS R1 P3 Seen"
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

codeunit 53416 "IS R1 P3 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Seen: Record "IS R1 P3 Seen";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        Seen.K := 'SUB';
        if Seen.Insert() then;
        Seen.K := 'COMMITTED';
        if Seen.Insert() then;
        IsolatedStorage.Set('IS R1 P3 Key', 'v');
        Commit();
        GlobalLanguage(1031);
        WorkDate(20300105D);
        GlobalLanguage(-5);
    end;
}

table 53418 "IS R1 P3 Log"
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

codeunit 53417 "IS R1 P3 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R1 P3 Log";
    begin
        Log.K := 'p3 install language ' + Format(GlobalLanguage()) + ' key ' + Format(IsolatedStorage.Contains('IS R1 P3 Key'));
        Log.Insert();
    end;
}
