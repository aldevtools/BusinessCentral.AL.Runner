// Each app of this neighbor app notes its install in this log (ADR-082 decision 3).
table 73400 "IORP Log"
{
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; Who; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

codeunit 73401 "IORP Hub"
{
    procedure Note(Who: Text)
    var
        Log: Record "IORP Log";
    begin
        Log.Init();
        Log.Who := CopyStr(Who, 1, 30);
        Log.Insert();
    end;
}
