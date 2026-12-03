// al-runner issue 9980: codeunits that run after the refused writer ("RC Refused Writer") and write a table. On the BC 27
// corpus run of corpus PR 1783 every codeunit after "LT DO Confirm" wrote Test Method Line. A writer that neither reads
// nor writes what the refused writer can leave writes known rows: a reader of them runs. A writer that reads the refused
// writer's table is refused, and what it wrote is not known either: a reader of that keeps main's refusal.
table 59815 "RC Clean Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59816 "RC Tainted Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 59815 "RC Clean Writer"
{
    // Writes its own table in OnRun (runner 130450 carries it) and touches nothing the refused writer can leave.
    Subtype = Test;

    trigger OnRun()
    var
        Row: Record "RC Clean Row";
    begin
        Row.K := 'CLEAN';
        Row.Insert();
    end;

    [Test]
    procedure C_RunsAfterItsOnRun()
    begin
    end;
}

codeunit 59816 "RC Tainted Writer"
{
    // Reads the refused writer's table in OnRun, then writes its own table from what it read.
    Subtype = Test;

    trigger OnRun()
    var
        Refused: Record "RC Row";
        Row: Record "RC Tainted Row";
    begin
        if Refused.FindFirst() then
            Row.K := Refused.K
        else
            Row.K := 'NONE';
        Row.Insert();
    end;

    [Test]
    procedure R15_RunsAfterReadingTheRefusedTable()
    begin
    end;
}

codeunit 59817 "RC Reader Clean Row"
{
    // Reads the row the clean writer left after the refused writer.
    Subtype = Test;

    [Test]
    procedure R16_SeesTheCleanRow()
    var
        Row: Record "RC Clean Row";
    begin
        Row.Get('CLEAN');
    end;
}

codeunit 59818 "RC Reader Tainted Row"
{
    // Reads what the tainted writer wrote.
    Subtype = Test;

    [Test]
    procedure R17_ReadsTheTaintedRow()
    var
        Row: Record "RC Tainted Row";
    begin
        if Row.FindFirst() then;
    end;
}
