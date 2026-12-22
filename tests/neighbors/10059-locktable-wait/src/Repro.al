// The reporter's repro (al-runner issue 10059, by SShadowS), unchanged but for the ids.
table 50590 "LTT Row"
{
    fields
    {
        field(1; K; Integer) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 50591 "LTT Tests"
{
    Subtype = Test;

    [Test]
    procedure LockTableWaitVersion()
    var
        Row: Record "LTT Row";
        Row2: Record "LTT Row";
    begin
        Row.DeleteAll();
        Row.Init();
        Row.K := 1;
        Row.Insert();
        Row2.LockTable(true, true);
        Error('MEASURED found=%1', Row2.Get(1));
    end;
}
