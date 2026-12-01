// Review round 8 of al-runner PR 9787 (issue 8993). The commits the runner makes itself after AL code (the end of a test, the commit
// after a declared OnRun) send the pending rows like a Commit; in the refused state (a read already showed the noted value of a row main
// refused to show) that send is refused, so the test is not run. Before: the commit dropped the send and the next test read main's value.
table 89990 "R8 Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 89991 "R8 Flow"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(3; Data; Integer) { }
        field(2; Versioned; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("R8 Flow" where(SystemRowVersion = filter(> 0)));
        }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 89992 "R8 Other"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 89993 "R8 Plain"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 89990 "R8 Lib"
{
    procedure Clean()
    var
        Row: Record "R8 Row";
        Flow: Record "R8 Flow";
        Other: Record "R8 Other";
        Plain: Record "R8 Plain";
    begin
        Row.DeleteAll();
        Flow.DeleteAll();
        Other.DeleteAll();
        Plain.DeleteAll();
        Commit();
    end;
}

// AL code read the value of a row main refused to show (Row inserted first, sent after Other's row), then a Get sends a row of a
table 89996 "R8 Carry"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; V; BigInteger) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 89997 "R8 Across Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_BuildRefusedStateNoCommit()
    var
        Lib: Codeunit "R8 Lib";
        Row: Record "R8 Row";
        Flow: Record "R8 Flow";
        Other: Record "R8 Other";
        Rd: Record "R8 Row";
        Carry: Record "R8 Carry";
        V: BigInteger;
    begin
        Lib.Clean();
        Carry.DeleteAll();
        Commit();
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
        Carry.Id := 1;
        Carry.V := V;
        Carry.Insert();
    end;

    [Test]
    procedure B_FlowRowAboveCarried()
    var
        Flow: Record "R8 Flow";
        Carry: Record "R8 Carry";
    begin
        Carry.Get(1);
        Flow.Get(1);
        if Flow.SystemRowVersion <= Carry.V then
            Error('flow row %1 not above row %2', Flow.SystemRowVersion, Carry.V);
    end;
}

codeunit 89998 "R8 OnRun Across"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    var
        Lib: Codeunit "R8 Lib";
        Row: Record "R8 Row";
        Flow: Record "R8 Flow";
        Other: Record "R8 Other";
        Rd: Record "R8 Row";
        Carry: Record "R8 Carry";
    begin
        Lib.Clean();
        Carry.DeleteAll();
        Commit();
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
        Carry.Id := 1;
        Carry.V := Rd.SystemRowVersion;
        Carry.Insert();
    end;

    [Test]
    procedure B_FlowRowAboveCarriedByOnRun()
    var
        Flow: Record "R8 Flow";
        Carry: Record "R8 Carry";
    begin
        Carry.Get(1);
        Flow.Get(1);
        if Flow.SystemRowVersion <= Carry.V then
            Error('flow row %1 not above row %2', Flow.SystemRowVersion, Carry.V);
    end;
}

// Control (the lowest id, so it runs before the codeunits that are refused): a test that touches no row version runs on both binaries, so the two runs are compared.
codeunit 89995 "R8 Control Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure C_PlainInsertCommits()
    var
        Plain: Record "R8 Plain";
    begin
        Plain.DeleteAll();
        Plain.Id := 1;
        Plain.Insert();
        Plain.Get(1);
    end;
}
