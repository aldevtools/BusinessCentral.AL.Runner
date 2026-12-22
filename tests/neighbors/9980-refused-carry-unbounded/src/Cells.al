// Review of al-runner PR 10241, finding H1: a test codeunit refused in its OnRun trigger, which inserts a row through a
// RecordRef. The tables its reach names do not bound what it left. Each later codeunit is one cell; head must keep main's
// answer in each (Carried::unbounded).

table 59950 "UB Named Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59951 "UB Ref Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59952 "UB Reader Out"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59953 "UB Blind Out"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59954 "UB Nobody Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 59950 "UB RecRef Writer"
{
    // The refused writer: a Record insert into a named table, a RecordRef insert into another, then a Confirm outside a
    // test method stops it.
    Subtype = Test;

    trigger OnRun()
    var
        Named: Record "UB Named Row";
        Ref: RecordRef;
        F: FieldRef;
    begin
        Named.K := 'NAMED';
        Named.Insert();
        Ref.Open(Database::"UB Ref Row");
        F := Ref.Field(1);
        F.Value := 'REF';
        Ref.Insert();
        Commit();
        if Confirm('go on?') then;
    end;

    [Test]
    procedure W_RunsAfterItsOnRun()
    begin
    end;
}

codeunit 59951 "UB Ref Reader"
{
    // Cell 1, L: reads the RecordRef's table and writes another.
    Subtype = Test;

    trigger OnRun()
    var
        Ref: Record "UB Ref Row";
        Out: Record "UB Reader Out";
    begin
        if Ref.FindFirst() then
            Out.K := Ref.K
        else
            Out.K := 'NONE';
        Out.Insert();
    end;

    [Test]
    procedure L1_ReadsTheRefTableWritesOut()
    begin
    end;
}

codeunit 59952 "UB Blind Writer"
{
    // Cell 2, L: reads nothing, writes a table.
    Subtype = Test;

    trigger OnRun()
    var
        Out: Record "UB Blind Out";
    begin
        Out.K := 'BLIND';
        Out.Insert();
    end;

    [Test]
    procedure L2_ReadsNothingWritesOut()
    begin
    end;
}

codeunit 59953 "UB Reads Reader Out"
{
    // Cell 1, M: reads what the reader of the RecordRef's table wrote. Main: not run.
    Subtype = Test;

    [Test]
    procedure M1_ReadsWhatTheRefReaderWrote()
    var
        Out: Record "UB Reader Out";
    begin
        Out.Get('REF');
    end;
}

codeunit 59954 "UB Reads Blind Out"
{
    // Cell 2, M: reads what the blind writer wrote. Main: not run.
    Subtype = Test;

    [Test]
    procedure M2_ReadsWhatTheBlindWriterWrote()
    var
        Out: Record "UB Blind Out";
    begin
        Out.Get('BLIND');
    end;
}

codeunit 59955 "UB Reads Nobody"
{
    // Cell 4, M: reads a table no link wrote. Main: pass.
    Subtype = Test;

    [Test]
    procedure M4_ReadsATableNoLinkWrote()
    var
        Row: Record "UB Nobody Row";
    begin
        if not Row.IsEmpty() then
            Error('a row is there');
    end;
}
