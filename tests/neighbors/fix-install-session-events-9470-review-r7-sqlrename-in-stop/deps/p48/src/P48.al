// P48: its OnCompanyOpen subscriber renames a local record to a Date its SQL column cannot hold; the platform's error
// stops it (record/filters/SqlDateFloor1753.al:2468-2500). The renamed record dies with the subscriber's frame.
table 53667 "IS R7 P48 Log"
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

table 53668 "IS R7 P48 Date Key"
{
    DataPerCompany = false;
    fields
    {
        field(1; Dk; Date) { }
        field(2; V; Integer) { }
    }
    keys
    {
        key(PK; Dk) { Clustered = true; }
    }
}

codeunit 53669 "IS R7 P48 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Log: Record "IS R7 P48 Log";
        D: Record "IS R7 P48 Date Key";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        D.Dk := 20240102D;
        D.Insert();
        D.Get(20240102D);
        D.Rename(17530102D);
    end;
}

codeunit 53670 "IS R7 P48 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Log: Record "IS R7 P48 Log";
    begin
        Log.K := 'p48';
        Log.Insert();
    end;
}
