// P38: its install code catches, with Codeunit.Run, the duplicate-key error of an Insert that comes out at the next read
// of the table.
table 53626 "IS R6 P38 Log"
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

codeunit 53627 "IS R6 P38 Dup"
{
    trigger OnRun()
    var
        Log: Record "IS R6 P38 Log";
    begin
        Log.K := 'dup';
        Log.Insert();
        Log.K := 'dup';
        Log.Insert();
        Log.FindFirst();
    end;
}

codeunit 53628 "IS R6 P38 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        Commit();
        if not Codeunit.Run(Codeunit::"IS R6 P38 Dup") then;
    end;
}
