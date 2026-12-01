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
        field(3; Data; Integer) { }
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

// Review round 23: the other sends of an aggregated table's rows in the state a read showed the noted value of a row main
// refused to show. Each test builds that state (Row sent after Other's row, read through Rd), then sends the pending Flow rows
// through another entry; main refuses at the first read of Row, and the head refuses the send too, never serving the Flow rows
// below the value read.
codeunit 89994 "R7 Commit Then Flow Get"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CommitThenFlowGet()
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
        Flow.Id := 2;
        Flow.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.Get(1);
        Rd.Get(1);
        V := Rd.SystemRowVersion;
        Commit();
        Flow.Get(1);
        if Flow.SystemRowVersion <= V then
            Error('flow row %1 not above row %2', Flow.SystemRowVersion, V);
    end;
}

codeunit 89995 "R7 Modify Then Flow Get"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ModifyCommittedRowThenFlowGet()
    var
        Lib: Codeunit "R7 Lib";
        Row: Record "R7 Row";
        Flow: Record "R7 Flow";
        G: Record "R7 Flow";
        Other: Record "R7 Other";
        Rd: Record "R7 Row";
        V: BigInteger;
    begin
        Lib.Clean();
        G.Id := 1;
        G.Insert();
        Commit();
        G.Get(1);
        Row.Id := 1;
        Row.Insert();
        Flow.Id := 2;
        Flow.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.Get(1);
        Rd.Get(1);
        V := Rd.SystemRowVersion;
        G.Data := 7;
        G.Modify();
        Flow.Get(2);
        if Flow.SystemRowVersion <= V then
            Error('flow row %1 not above row %2', Flow.SystemRowVersion, V);
    end;
}

codeunit 89996 "R7 Rename Then Flow Get"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RenameThenFlowGet()
    var
        Lib: Codeunit "R7 Lib";
        Row: Record "R7 Row";
        Flow: Record "R7 Flow";
        G: Record "R7 Flow";
        Other: Record "R7 Other";
        Rd: Record "R7 Row";
        V: BigInteger;
    begin
        Lib.Clean();
        G.Id := 1;
        G.Insert();
        Commit();
        G.Get(1);
        Row.Id := 1;
        Row.Insert();
        Flow.Id := 2;
        Flow.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.Get(1);
        Rd.Get(1);
        V := Rd.SystemRowVersion;
        G.Rename(5);
        Flow.Get(2);
        if Flow.SystemRowVersion <= V then
            Error('flow row %1 not above row %2', Flow.SystemRowVersion, V);
    end;
}
