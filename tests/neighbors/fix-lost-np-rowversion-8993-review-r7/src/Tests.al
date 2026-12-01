// Review round 7 of al-runner PR 9787 (issue 8993). A read send of a table a FlowField aggregates, after AL code read the noted
// value of a row main refused to show, keeps main's refusal (the row sent later shows below what BC gives it otherwise). The row
// version sent after a send that takes main's numbering is raised, not lowered (`LastUsedRowVersion`, the next Insert).
table 89990 "R7 Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 89991 "R7 Flow"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Versioned; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("R7 Flow" where(SystemRowVersion = filter(> 0)));
        }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 89992 "R7 Other"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 89993 "R7 Plain"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 89990 "R7 Lib"
{
    procedure Clean()
    var
        Row: Record "R7 Row";
        Flow: Record "R7 Flow";
        Other: Record "R7 Other";
        Plain: Record "R7 Plain";
    begin
        Row.DeleteAll();
        Flow.DeleteAll();
        Other.DeleteAll();
        Plain.DeleteAll();
        Commit();
    end;
}

// AL code read the value of a row main refused to show (Row inserted first, sent after Other's row), then a Get sends a row of a
// table a FlowField aggregates: main refuses the first read; the head does not serve the Flow row an unnoted value.
codeunit 89991 "R7 Refused Then Flow Send"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RefusedReadThenFlowSend()
    var
        Lib: Codeunit "R7 Lib";
        Row: Record "R7 Row";
        Flow: Record "R7 Flow";
        Other: Record "R7 Other";
        Rd: Record "R7 Row";
        V: BigInteger;
    begin
        Lib.Clean();
        Row.Id := 1;
        Row.Insert();
        Flow.Id := 1;
        Flow.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.Get(1);
        Rd.Get(1);
        V := Rd.SystemRowVersion;
        Flow.Get(1);
        if Flow.SystemRowVersion <= V then
            Error('flow row %1 not above row %2', Flow.SystemRowVersion, V);
        if Flow.SystemRowVersion = V then
            Error('flow row %1 equals row %2', Flow.SystemRowVersion, V);
    end;
}

// Two tables, one with a FlowField over its own row version: Get of the plain one, then Get of the aggregated one (moved, takes
// main's numbering). The counter and the next Insert read as main's.
codeunit 89992 "R7 Interleaved"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure InterleavedTwoTablesGetBThenGetF()
    var
        Lib: Codeunit "R7 Lib";
        F: Record "R7 Flow";
        B: Record "R7 Plain";
        N: Record "R7 Plain";
        Start: BigInteger;
        Last: BigInteger;
    begin
        Lib.Clean();
        Start := Database.LastUsedRowVersion();
        F.Id := 1;
        F.Insert();
        B.Id := 1;
        B.Insert();
        F.Id := 2;
        F.Insert();
        B.Id := 2;
        B.Insert();
        B.Get(1);
        F.Get(1);
        Last := Database.LastUsedRowVersion();
        if Last <> Start + 5 then
            Error('last %1 start %2', Last, Start);
        N.Id := 3;
        N.Insert();
        N.Get(3);
        if N.SystemRowVersion <> Last + 1 then
            Error('next insert %1 is not last %2 plus one', N.SystemRowVersion, Last);
    end;
}
