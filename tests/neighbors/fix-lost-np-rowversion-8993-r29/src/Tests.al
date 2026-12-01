// Round 29 of al-runner PR 9787 (issue 8993). After a read showed a noted row version, a CalcSums or FieldRef.CalcSum of the
// row version added the stored values while the reads showed the noted ones; a sum of two rows matched neither. Under
// assumption restamped-row-version-at-send (corpus PR 1740, merged, not pinned) BC's sum of the column is the sum of the
// values the reads show. Each test is in its own codeunit, so a refusal ends no other.
table 77990 "R29 Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 77991 "R29 Other"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

// A table a Record.CalcSums of the program sums the row version of, on a record whose declared type says it.
table 77992 "R29 Summed"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

// A table whose own procedure sums its row version through its implicit Rec: the scan decides it, so the table keeps main's
// numbering (same result on main and head).
table 77993 "R29 Self"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }

    procedure SumVersions(): BigInteger
    begin
        CalcSums(SystemRowVersion);
        exit(SystemRowVersion);
    end;
}

codeunit 77994 "R29 Lib"
{
    procedure Clean()
    var Row: Record "R29 Row"; Other: Record "R29 Other"; Sm: Record "R29 Summed"; Sf: Record "R29 Self";
    begin
        Row.DeleteAll(); Other.DeleteAll(); Sm.DeleteAll(); Sf.DeleteAll(); Commit();
    end;

    procedure FieldSum(var RecRef: RecordRef; FieldNo: Integer): BigInteger
    var FldRef: FieldRef;
    begin
        FldRef := RecRef.Field(FieldNo);
        FldRef.CalcSum();
        exit(FldRef.Value);
    end;

    // Other 1 inserted and not sent, then Row 1 and Row 2; a Get sends the rows ahead of Other.
    procedure TwoRowsAheadOfUnsentOther()
    var Row: Record "R29 Row"; Other: Record "R29 Other";
    begin
        Clean();
        Other.Id := 1; Other.Insert();
        Row.Id := 1; Row.Insert();
        Row.Id := 2; Row.Insert();
    end;

    procedure RowSum(IdFilter: Text): BigInteger
    var Row: Record "R29 Row"; RecRef: RecordRef;
    begin
        if IdFilter <> '' then Row.SetFilter(Id, IdFilter);
        RecRef.GetTable(Row);
        exit(FieldSum(RecRef, Row.FieldNo(SystemRowVersion)));
    end;

    procedure Check(Sum: BigInteger; Reads: BigInteger)
    begin
        if Sum <> Reads then Error('reads %1, sum %2', Reads, Sum);
    end;

    procedure SummedCalcSums(var Sm: Record "R29 Summed"): BigInteger
    begin
        Sm.CalcSums(SystemRowVersion);
        exit(Sm.SystemRowVersion);
    end;
}

codeunit 77995 "R29 Two Rows Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ShownTwoRowsThenRowSumEqualsReads()
    var L: Codeunit "R29 Lib"; Rd: Record "R29 Row"; V1: BigInteger; V2: BigInteger;
    begin
        L.TwoRowsAheadOfUnsentOther();
        Rd.Get(1); V1 := Rd.SystemRowVersion;
        Rd.Get(2); V2 := Rd.SystemRowVersion;
        L.Check(L.RowSum(''), V1 + V2);
    end;
}

codeunit 77996 "R29 Two Other Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ShownThenTwoOtherSumEqualsReads()
    var L: Codeunit "R29 Lib"; Row: Record "R29 Row"; Other: Record "R29 Other"; Rd: Record "R29 Row"; RecRef: RecordRef; Sum: BigInteger; V1: BigInteger;
    begin
        L.Clean();
        Other.Id := 1; Other.Insert();
        Other.Id := 2; Other.Insert();
        Row.Id := 1; Row.Insert();
        Rd.Get(1); V1 := Rd.SystemRowVersion;
        Other.Reset();
        RecRef.GetTable(Other);
        Sum := L.FieldSum(RecRef, Other.FieldNo(SystemRowVersion));
        Other.Get(1); V1 := Other.SystemRowVersion;
        Other.Get(2);
        L.Check(Sum, V1 + Other.SystemRowVersion);
    end;
}

codeunit 77997 "R29 Aggregated Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ShownThenAggregatedTwoRowsSumEqualsReads()
    var L: Codeunit "R29 Lib"; Row: Record "R29 Row"; Sm: Record "R29 Summed"; S2: Record "R29 Summed"; Rd: Record "R29 Row"; V1: BigInteger; V2: BigInteger;
    begin
        L.Clean();
        Sm.Id := 1; Sm.Insert();
        Sm.Id := 2; Sm.Insert();
        Row.Id := 1; Row.Insert();
        Rd.Get(1); V1 := Rd.SystemRowVersion;
        S2.Get(1); V1 := S2.SystemRowVersion;
        S2.Get(2); V2 := S2.SystemRowVersion;
        Sm.Reset();
        L.Check(L.SummedCalcSums(Sm), V1 + V2);
    end;
}

codeunit 77998 "R29 Self Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The Record.CalcSums form of ShownTwoRowsThenRowSumEqualsReads, through the table's implicit Rec.
    [Test]
    procedure ShownTwoRowsThenRecordCalcSumsEqualsReads()
    var L: Codeunit "R29 Lib"; Other: Record "R29 Other"; Sf: Record "R29 Self"; Rd: Record "R29 Self"; V1: BigInteger; V2: BigInteger;
    begin
        L.Clean();
        Other.Id := 1; Other.Insert();
        Sf.Id := 1; Sf.Insert();
        Sf.Id := 2; Sf.Insert();
        Rd.Get(1); V1 := Rd.SystemRowVersion;
        Rd.Get(2); V2 := Rd.SystemRowVersion;
        Sf.Reset();
        L.Check(Sf.SumVersions(), V1 + V2);
    end;
}

codeunit 77999 "R29 One Row Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ShownThenRowSumEqualsShown()
    var L: Codeunit "R29 Lib"; Row: Record "R29 Row"; Other: Record "R29 Other"; Rd: Record "R29 Row"; V1: BigInteger;
    begin
        L.Clean();
        Other.Id := 1; Other.Insert();
        Row.Id := 1; Row.Insert();
        Rd.Get(1); V1 := Rd.SystemRowVersion;
        L.Check(L.RowSum(''), V1);
    end;

    // Row 2's noted value is Row 1's stored one: the read of the sum shows it as it is (`summed_row_versions`), not mapped as
    // Row 1's row version.
    [Test]
    procedure ShownThenOneRowSumEqualsOtherRowsStored()
    var L: Codeunit "R29 Lib"; Rd: Record "R29 Row"; V2: BigInteger;
    begin
        L.TwoRowsAheadOfUnsentOther();
        Rd.Get(2); V2 := Rd.SystemRowVersion;
        L.Check(L.RowSum('2'), V2);
    end;
}

codeunit 77989 "R29 Load After Sum Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A row read into the buffer that holds the sum clears the mark: Row 1's stored value equals the sum of Row 2, and the
    // read of Row 1 after it shows Row 1's noted value.
    [Test]
    procedure SumThenLoadRowWhoseStoredEqualsSum()
    var L: Codeunit "R29 Lib"; Rd: Record "R29 Row"; RecRef: RecordRef; V1: BigInteger; V2: BigInteger;
    begin
        L.TwoRowsAheadOfUnsentOther();
        Rd.Get(1); V1 := Rd.SystemRowVersion;
        Rd.Get(2); V2 := Rd.SystemRowVersion;
        Rd.Reset();
        Rd.SetRange(Id, 2);
        RecRef.GetTable(Rd);
        L.Check(L.FieldSum(RecRef, Rd.FieldNo(SystemRowVersion)), V2);
        RecRef.Field(Rd.FieldNo(Id)).SetRange(1);
        RecRef.FindFirst();
        L.Check(RecRef.Field(Rd.FieldNo(SystemRowVersion)).Value, V1);
    end;
}
