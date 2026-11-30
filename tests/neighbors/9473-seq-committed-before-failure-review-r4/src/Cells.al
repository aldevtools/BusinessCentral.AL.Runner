// Neighbor of review round 4 of assumption sequence-committed-before-failure (al-vm sequence_start/side_code.rs
// runner_app): codeunit 131006 of an app with the id of Microsoft's Permissions Mock, which the runner runs around each
// test. The cells read the same with Permissions Mock installed on local BCs 27.5, 28.5 and 29.0 (probe re-run of
// 2026-11-30 at corpus 73d16905c): served on BC 27 and 28 (main refuses); on BC 29 main's sequence-after-failed-test
// answers the same.
table 53200 "PM Row"
{
    fields { field(1; K; Code[30]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 53200 "PM Earlier Commit"
{
    Subtype = Test;

    [Test]
    procedure A_InsertsCommits()
    var
        R: Record "PM Row";
    begin
        NumberSequence.Insert('PMEC', 1, 1);
        NumberSequence.Next('PMEC');
        R.K := 'B1';
        R.Insert();
        Commit();
    end;

    [Test]
    procedure B_WritesFails()
    var
        R: Record "PM Row";
    begin
        R.K := 'C1';
        R.Insert();
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS cur=%1 next=%2', NumberSequence.Current('PMEC'), NumberSequence.Next('PMEC'));
    end;
}
