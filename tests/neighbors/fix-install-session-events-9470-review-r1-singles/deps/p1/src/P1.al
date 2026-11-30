// P1: the log, a SingleInstance counter and per-company install code that counts once.
table 53405 "IS R1 Log"
{
    DataPerCompany = false;
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; Kind; Text[50]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 53406 "IS R1 Counter"
{
    SingleInstance = true;

    var
        N: Integer;

    procedure Next(): Integer
    begin
        N += 1;
        exit(N);
    end;
}

codeunit 53407 "IS R1 Log Write"
{
    procedure Note(Kind: Text)
    var
        Log: Record "IS R1 Log";
    begin
        Log.Kind := CopyStr(Kind, 1, MaxStrLen(Log.Kind));
        Log.Insert();
    end;
}

codeunit 53408 "IS R1 P1 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Counter: Codeunit "IS R1 Counter";
        W: Codeunit "IS R1 Log Write";
    begin
        W.Note('p1 ' + Format(Counter.Next()));
    end;
}
