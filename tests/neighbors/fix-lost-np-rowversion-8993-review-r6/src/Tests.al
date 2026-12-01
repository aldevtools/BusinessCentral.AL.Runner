// Review round 6 of al-runner PR 9787 (issue 8993). A read send of an entry without rows (a transaction that already has main's
// numbering, an earlier FindLast) follows main's rule whatever the numbering did before: the row version sent so far is raised
// to the entry's last value when it is above it, else a new counter value is taken
// (PlTRowVersionValue.al UK_InsertThenModifyOtherTable `findfirst` greater). A read send that takes main's numbering is refused
// after AL code saw a value main refused to show, for a table a FlowField aggregates: the read is refused (review r7).
table 89980 "R6 X"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 89981 "R6 A"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 89982 "R6 B"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 89983 "R6 Flow"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Versioned; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("R6 Flow" where(SystemRowVersion = filter(> 0)));
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 89984 "R6 Other"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 89985 "R6 Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 89980 "R6 Lib"
{
    procedure Clean()
    var
        X: Record "R6 X";
        A: Record "R6 A";
        B: Record "R6 B";
        Flow: Record "R6 Flow";
        Other: Record "R6 Other";
        Row: Record "R6 Row";
    begin
        X.DeleteAll();
        A.DeleteAll();
        B.DeleteAll();
        Flow.DeleteAll();
        Other.DeleteAll();
        Row.DeleteAll();
        B.Id := 1;
        B.Insert();
        Commit();
    end;

    procedure Ins(Id: Integer)
    var
        A: Record "R6 A";
    begin
        A.Id := Id;
        A.Insert();
    end;

    procedure BVersion(): BigInteger
    var
        B: Record "R6 B";
    begin
        B.Get(1);
        exit(B.SystemRowVersion);
    end;
}

// An already main-numbered transaction (an earlier FindLast), Insert A, a Modify of another table, a Get on A's table: main
// takes a new counter value at the Get.
codeunit 89981 "R6 Get After Other Modify"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure MainNumberedGetAfterOtherModify()
    var
        Lib: Codeunit "R6 Lib";
        X: Record "R6 X";
        A: Record "R6 A";
        B: Record "R6 B";
        C: Record "R6 A";
        Last: BigInteger;
    begin
        Lib.Clean();
        X.Id := 1;
        X.Insert();
        X.FindLast();
        Lib.Ins(1);
        B.Get(1);
        B.Name := 'x';
        B.Modify();
        A.Get(1);
        Last := Database.LastUsedRowVersion();
        if Last <> Lib.BVersion() + 1 then
            Error('last used %1 is not the Modify %2 plus one', Last, Lib.BVersion());
        Lib.Ins(2);
        C.Get(2);
        if C.SystemRowVersion <> Last + 1 then
            Error('next insert %1 is not last used %2 plus one', C.SystemRowVersion, Last);
    end;
}

// The Get before the Modify: the entry's last value is above the one sent, so it is the one sent.
codeunit 89982 "R6 Get Before Other Modify"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure MainNumberedGetBeforeOtherModify()
    var
        Lib: Codeunit "R6 Lib";
        X: Record "R6 X";
        A: Record "R6 A";
        B: Record "R6 B";
        Last: BigInteger;
    begin
        Lib.Clean();
        X.Id := 1;
        X.Insert();
        X.FindLast();
        Lib.Ins(1);
        A.Get(1);
        Last := Database.LastUsedRowVersion();
        B.Get(1);
        B.Name := 'x';
        B.Modify();
        if Lib.BVersion() <> Last + 1 then
            Error('Modify %1 is not last used %2 plus one', Lib.BVersion(), Last);
    end;
}

// A table nothing aggregates, no earlier FindLast: the first read send, not main-numbered (the case round 20 served).
codeunit 89983 "R6 Plain Get After Modify"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PlainGetAfterOtherModify()
    var
        Lib: Codeunit "R6 Lib";
        A: Record "R6 A";
        B: Record "R6 B";
        Last: BigInteger;
    begin
        Lib.Clean();
        Lib.Ins(1);
        B.Get(1);
        B.Name := 'x';
        B.Modify();
        A.Get(1);
        Last := Database.LastUsedRowVersion();
        if Last < Lib.BVersion() then
            Error('last used %1 is below the Modify %2', Last, Lib.BVersion());
    end;
}

// AL code read the value of a row main refused to show (Row inserted first, sent after Other's row), then a Get sends a row of a
// table a FlowField aggregates: the FlowField counts the row and the field read shows a row version.
codeunit 89984 "R6 Refused Then Flow Send"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RefusedReadThenFlowSend()
    var
        Lib: Codeunit "R6 Lib";
        Row: Record "R6 Row";
        Flow: Record "R6 Flow";
        Other: Record "R6 Other";
        Rd: Record "R6 Row";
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
        Flow.CalcFields(Versioned);
        if Flow.Versioned <> 1 then
            Error('the FlowField counts %1 rows with a row version', Flow.Versioned);
        if Flow.SystemRowVersion <= 0 then
            Error('the read shows %1', Flow.SystemRowVersion);
    end;
}
