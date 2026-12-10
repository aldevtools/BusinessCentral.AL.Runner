// al-runner issue 9980, the shape of the BC 27 corpus run of corpus PR 1783: a codeunit before the refused writer left
// known rows (there: the discovery pass and Test Method Line; here: the OnRun trigger of a codeunit, which runner 130450 carries). The refused
// writer's reach writes only "RC Row", so the known rows stay known: a reader of them runs from the carry.
table 59790 "RC Known Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 59790 "RC Known Writer"
{
    Subtype = Test;

    trigger OnRun()
    var
        Row: Record "RC Known Row";
    begin
        Row.K := 'KNOWN';
        Row.Insert();
    end;

    [Test]
    procedure K_RunsAfterItsOnRun()
    begin
    end;
}

codeunit 59814 "RC Reader Known Row"
{
    // Reads the row the codeunit before the refused writer left.
    Subtype = Test;

    [Test]
    procedure R14_SeesTheKnownRow()
    var
        Row: Record "RC Known Row";
    begin
        Row.Get('KNOWN');
    end;
}
