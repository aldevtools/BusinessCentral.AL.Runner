// Neighbor of fix round 4 of assumption sequence-committed-before-failure (al-testrun isolation/failed_test.rs
// committed_after_insert), shape Y5 of review round 3: a stand-in codeunit 130302 whose OnRun only reads a row. The runner runs it between the tests
// (al-testrun runtime/runner_reset.rs), so it runs for every test codeunit of this app; no cell has it. Refused on BC 27
// and 28, as on main; on BC 29 the cells of assumption sequence-after-failed-test answer, as on main.
table 52900 "Y Row"
{
    fields
    {
        field(1; K; Code[30]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

table 52901 "Y Log"
{
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; Note; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

codeunit 130302 "Set State Test Run"
{
    // Stand-in written from the runner's behavior (it runs codeunit 130302 by id before each test), not from Microsoft's source.
    trigger OnRun()
    var
        R: Record "Y Row";
    begin
        if R.Get('Y5') then;
    end;
}

codeunit 52900 "Y5 Set State Reads"
{
    Subtype = Test;

    // The insert, a Record write and a temporary Record, then Commit() in the body (SqEarlierCommit.al EC).
    [Test]
    procedure A_InsertsCommits()
    var
        R: Record "Y Row";
        T: Record "Y Row" temporary;
    begin
        NumberSequence.Insert('Y5', 1, 1);
        NumberSequence.Next('Y5');
        R.K := 'A1';
        R.Insert();
        T.K := 'TEMP';
        T.Insert();
        Commit();
    end;

    [Test]
    procedure B_WritesFails()
    var
        R: Record "Y Row";
    begin
        R.K := 'B1';
        R.Insert();
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        if not NumberSequence.Exists('Y5') then
            Error('OBS missing');
        Error('OBS cur=%1 next=%2', NumberSequence.Current('Y5'), NumberSequence.Next('Y5'));
    end;
}
