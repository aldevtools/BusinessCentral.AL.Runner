// Round 28 of al-runner PR 9787 (issue 8993). A FieldRef.CalcSum or a Record.CalcSums the scan cannot decide that sums or
// filters the row version took main's numbering even after AL code saw a noted value, so that row showed two values; it now
// keeps the noted values then, as a read does (`read_send`). The refusal of a sum over a row an earlier transaction's send
// moved read every stored row; it now reads only the rows the call sums.
table 89980 "R28 Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; Amount; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 89981 "R28 Other"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; Amount; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

// A table a FlowField aggregates the row version of keeps main's numbering (row_version_aggregated.rs).
table 89985 "R28 Agg"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 89986 "R28 Holder"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; MaxAgg; BigInteger) { FieldClass = FlowField; CalcFormula = max("R28 Agg".SystemRowVersion); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 89982 "R28 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Clean()
    var Row: Record "R28 Row"; Other: Record "R28 Other";
    begin
        Row.DeleteAll(); Other.DeleteAll(); Commit();
    end;

    procedure FieldSum(var RecRef: RecordRef; FieldNo: Integer): BigInteger
    var FldRef: FieldRef;
    begin
        FldRef := RecRef.Field(FieldNo);
        FldRef.CalcSum();
        exit(FldRef.Value);
    end;

    local procedure OtherSum(FieldNo: Integer; FilterVersion: Boolean): BigInteger
    var Other: Record "R28 Other"; RecRef: RecordRef;
    begin
        if FilterVersion then Other.SetFilter(SystemRowVersion, '>0');
        RecRef.GetTable(Other);
        exit(FieldSum(RecRef, FieldNo));
    end;

    // Other inserted and not sent, Row sent ahead of it by a Get, and Row's row version shown to AL code.
    procedure ShowRowAheadOfUnsentOther(var Rd: Record "R28 Row"): BigInteger
    var Row: Record "R28 Row"; Other: Record "R28 Other";
    begin
        Clean();
        Other.Id := 1; Other.Amount := 5; Other.Insert();
        Row.Id := 1; Row.Insert();
        Rd.Get(1);
        exit(Rd.SystemRowVersion);
    end;

    procedure SameValue(var Rd: Record "R28 Row"; V1: BigInteger)
    begin
        Rd.Get(1);
        if V1 <> Rd.SystemRowVersion then Error('two values: %1 then %2', V1, Rd.SystemRowVersion);
    end;

    [Test]
    procedure ShownThenReread()
    var Rd: Record "R28 Row"; V1: BigInteger;
    begin
        V1 := ShowRowAheadOfUnsentOther(Rd);
        SameValue(Rd, V1);
    end;

    [Test]
    procedure ShownThenFindLastOfUnsentOther()
    var Rd: Record "R28 Row"; Other: Record "R28 Other"; V1: BigInteger;
    begin
        V1 := ShowRowAheadOfUnsentOther(Rd);
        Other.FindLast();
        SameValue(Rd, V1);
    end;

    [Test]
    procedure ShownThenAmountCalcSumOfUnsentOther()
    var Rd: Record "R28 Row"; Other: Record "R28 Other"; V1: BigInteger;
    begin
        V1 := ShowRowAheadOfUnsentOther(Rd);
        if OtherSum(Other.FieldNo(Amount), false) <> 5 then Error('sum');
        SameValue(Rd, V1);
    end;

    [Test]
    procedure ShownThenFilteredCalcSumOfUnsentOther()
    var Rd: Record "R28 Row"; Other: Record "R28 Other"; V1: BigInteger;
    begin
        V1 := ShowRowAheadOfUnsentOther(Rd);
        if OtherSum(Other.FieldNo(Amount), true) <> 5 then Error('sum');
        SameValue(Rd, V1);
    end;

    [Test]
    procedure ShownThenSummedCalcSumOfUnsentOther()
    var Rd: Record "R28 Row"; Other: Record "R28 Other"; V1: BigInteger;
    begin
        V1 := ShowRowAheadOfUnsentOther(Rd);
        OtherSum(Other.FieldNo(SystemRowVersion), false);
        SameValue(Rd, V1);
    end;

    // The other two owners that take main's numbering: a send of a table a FlowField aggregates, and a read of a provisional
    // value no probe measured (two unsent rows, read through the second Insert's buffer).
    [Test]
    procedure ShownThenSendOfAggregatedTable()
    var Row: Record "R28 Row"; Agg: Record "R28 Agg"; Rd: Record "R28 Row"; V1: BigInteger;
    begin
        Clean();
        Agg.DeleteAll(); Commit();
        Agg.Id := 1; Agg.Insert();
        Row.Id := 1; Row.Insert();
        Rd.Get(1);
        V1 := Rd.SystemRowVersion;
        Agg.Get(1);
        SameValue(Rd, V1);
    end;

    [Test]
    procedure ShownThenProvisionalReadOfUnsentOther()
    var Rd: Record "R28 Row"; Other: Record "R28 Other"; V1: BigInteger; X: BigInteger;
    begin
        V1 := ShowRowAheadOfUnsentOther(Rd);
        Other.Id := 2; Other.Insert();
        X := Other.SystemRowVersion;
        SameValue(Rd, V1);
    end;

    // Row 1 sent after Other, so the send gave it another row version than its stored one, in a transaction that ended.
    procedure MoveRowThenCommit(var Row: Record "R28 Row"; var Other: Record "R28 Other")
    begin
        Clean();
        Row.Id := 1; Row.Amount := 5; Row.Insert();
        Other.Id := 1; Other.Insert();
        Other.Get(1);
        Row.Get(1);
        Commit();
    end;

    [Test]
    procedure SumRowVersionFilteredToOtherRow()
    var Row: Record "R28 Row"; Other: Record "R28 Other"; Rd: Record "R28 Row"; RecRef: RecordRef; Sum: BigInteger;
    begin
        MoveRowThenCommit(Row, Other);
        Row.Id := 2; Row.Insert();
        Commit();
        Row.Reset();
        Row.SetRange(Id, 2);
        RecRef.GetTable(Row);
        Sum := FieldSum(RecRef, Row.FieldNo(SystemRowVersion));
        Rd.Get(2);
        if Sum <> Rd.SystemRowVersion then Error('sum differs from the read');
    end;

    // A row-version filter whose result depends on the numbering: the send gave Row a value above Other's.
    [Test]
    procedure EarlierMovedFilteredAboveOther()
    var Row: Record "R28 Row"; Other: Record "R28 Other"; RecRef: RecordRef;
    begin
        MoveRowThenCommit(Row, Other);
        Row.Reset();
        Row.SetFilter(SystemRowVersion, '>%1', Other.SystemRowVersion);
        RecRef.GetTable(Row);
        if FieldSum(RecRef, Row.FieldNo(Amount)) <> 5 then Error('sum %1', FieldSum(RecRef, Row.FieldNo(Amount)));
    end;

}

// Record.CalcSums forms, one per codeunit: main refuses them, and a refusal ends the rest of its codeunit.
codeunit 89983 "R28 Record Shown Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ShownThenRecordCalcSumsFilteredOfUnsentOther()
    var T: Codeunit "R28 Tests"; Rd: Record "R28 Row"; Other: Record "R28 Other"; V1: BigInteger;
    begin
        V1 := T.ShowRowAheadOfUnsentOther(Rd);
        Other.SetFilter(SystemRowVersion, '>0');
        Other.CalcSums(Amount);
        if Other.Amount <> 5 then Error('sum');
        T.SameValue(Rd, V1);
    end;
}

codeunit 89984 "R28 Record Earlier Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure EarlierMovedFilteredAboveOtherRecordCalcSums()
    var T: Codeunit "R28 Tests"; Row: Record "R28 Row"; Other: Record "R28 Other";
    begin
        T.MoveRowThenCommit(Row, Other);
        Row.Reset();
        Row.SetFilter(SystemRowVersion, '>%1', Other.SystemRowVersion);
        Row.CalcSums(Amount);
        if Row.Amount <> 5 then Error('sum %1', Row.Amount);
    end;
}

codeunit 89987 "R28 Moved Sum Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Refused on main (kept_read, the stored value it refuses to show) and on head (MovedSum): no row in differences.tsv.
    [Test]
    procedure SumRowVersionFilteredToMovedRow()
    var T: Codeunit "R28 Tests"; Row: Record "R28 Row"; Other: Record "R28 Other"; Rd: Record "R28 Row"; RecRef: RecordRef; Sum: BigInteger;
    begin
        T.MoveRowThenCommit(Row, Other);
        Row.Id := 2; Row.Insert();
        Commit();
        Row.Reset();
        Row.SetRange(Id, 1);
        RecRef.GetTable(Row);
        Sum := T.FieldSum(RecRef, Row.FieldNo(SystemRowVersion));
        Rd.Get(1);
        if Sum <> Rd.SystemRowVersion then Error('sum differs from the read');
    end;
}
