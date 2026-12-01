// Review round 5 of al-runner PR 9787 (issue 8993). A FlowField or CalcSums over SystemRowVersion reads the stored value, so
// a table one of them can read keeps main's numbering (al-vm records/row_version_aggregated.rs); a table none can read
// gets the value a send gives (assumption restamped-row-version-at-send, corpus PR 1740, merged, not pinned). R5 Plain is read by no
// FlowField and no CalcSums: its value after a send is the served one. R5 Flow has a min FlowField over its row version, R5 Summed is summed by a CalcSums of the program.
table 89970 "R5 Row"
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

table 89971 "R5 Plain"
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

table 89972 "R5 Flow"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; MinVersion; BigInteger)
        {
            FieldClass = FlowField;
            CalcFormula = min("R5 Flow".SystemRowVersion);
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 89973 "R5 Summed"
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

codeunit 89970 "R5 Plain Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Clean()
    var
        Row: Record "R5 Row";
        Plain: Record "R5 Plain";
        Flow: Record "R5 Flow";
        Summed: Record "R5 Summed";
    begin
        Row.DeleteAll();
        Plain.DeleteAll();
        Flow.DeleteAll();
        Summed.DeleteAll();
        Commit();
    end;

    // R5 Row is inserted first, the table under test second; the Get of the second sends its row first, so its value is
    // below the Row's. Main stamped at the Insert: the second table is above the first.
    [Test]
    procedure PlainSentBelowFirstInserted()
    var
        Row: Record "R5 Row";
        Plain: Record "R5 Plain";
        V: BigInteger;
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Plain.Id := 1;
        Plain.Insert();
        Plain.Get(1);
        V := Plain.SystemRowVersion;
        Row.Get(1);
        if V > Row.SystemRowVersion then
            Error('sent value above the row inserted first');
    end;

    // A CalcSums of a field that is no row version does not keep main's numbering for R5 Row.
    [Test]
    procedure RowCalcSumsOfIdKeepsServed()
    var
        Row: Record "R5 Row";
        Plain: Record "R5 Plain";
        V: BigInteger;
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Plain.Id := 1;
        Plain.Insert();
        Plain.Get(1);
        V := Plain.SystemRowVersion;
        Row.CalcSums(Id);
        Row.Get(1);
        if V > Row.SystemRowVersion then
            Error('sent value above the row inserted first');
    end;
}

// Own codeunit: main refuses the tests of R5 Plain Tests, and a refusal skips the later tests of its codeunit.
codeunit 89971 "R5 Flow Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Clean()
    var
        Row: Record "R5 Row";
        Plain: Record "R5 Plain";
        Flow: Record "R5 Flow";
        Summed: Record "R5 Summed";
    begin
        Row.DeleteAll();
        Plain.DeleteAll();
        Flow.DeleteAll();
        Summed.DeleteAll();
        Commit();
    end;

    [Test]
    procedure FlowMinOfSentValue()
    var
        Row: Record "R5 Row";
        Flow: Record "R5 Flow";
        V: BigInteger;
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Flow.Id := 1;
        Flow.Insert();
        Flow.Get(1);
        V := Flow.SystemRowVersion;
        Flow.CalcFields(MinVersion);
        if Flow.MinVersion <> V then
            Error('min differs from the read');
    end;

    // CalcFields first, then Get: the first send takes main's numbering in main and in head.
    [Test]
    procedure FlowCalcFieldsFirstThenGet()
    var
        Row: Record "R5 Row";
        Flow: Record "R5 Flow";
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Flow.Id := 1;
        Flow.Insert();
        Flow.CalcFields(MinVersion);
        Flow.Get(1);
        if Flow.MinVersion <> Flow.SystemRowVersion then
            Error('min differs from the read');
    end;

    [Test]
    procedure FlowMinOfModifiedRow()
    var
        Row: Record "R5 Row";
        Flow: Record "R5 Flow";
        V: BigInteger;
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Flow.Id := 1;
        Flow.Insert();
        Flow.Get(1);
        Flow.Modify();
        Flow.Get(1);
        V := Flow.SystemRowVersion;
        Flow.CalcFields(MinVersion);
        if Flow.MinVersion <> V then
            Error('min differs from the read');
    end;

    [Test]
    procedure SummedTableCalcSumsOfTwoSentValues()
    var
        Row: Record "R5 Row";
        Summed: Record "R5 Summed";
        V: BigInteger;
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Summed.Id := 1;
        Summed.Insert();
        Summed.Id := 2;
        Summed.Insert();
        Summed.Get(1);
        V := Summed.SystemRowVersion;
        Summed.Get(2);
        V += Summed.SystemRowVersion;
        Summed.CalcSums(SystemRowVersion);
        if Summed.SystemRowVersion <> V then
            Error('sum differs from the read');
    end;
}
