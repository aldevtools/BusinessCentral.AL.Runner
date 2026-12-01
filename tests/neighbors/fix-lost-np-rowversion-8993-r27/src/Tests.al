// Round 27 of al-runner PR 9787 (issue 8993). One FieldRef.CalcSum anywhere in the program (NP Retail's
// RPDataJoinBufferMgt.Codeunit.al:179) gave every table main's numbering, so no send was served and NP won nothing back.
// Now such a call is checked when it runs: when it sums or filters the row version of a table with an unsent or moved row of
// the open transaction it takes main's numbering first (refused when that numbering is refused); a sum of the row version
// over a row an earlier transaction's send moved is refused, a filter on it compares the shown values as a find's does; every
// other call sums as before, and the sends of other tables give their values.
table 89970 "R27 Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; Amount; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 89971 "R27 Other"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 89972 "R27 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Clean()
    var Row: Record "R27 Row"; Other: Record "R27 Other";
    begin
        Row.DeleteAll(); Other.DeleteAll(); Commit();
    end;

    local procedure SumOf(FieldNo: Integer; FilterVersion: Boolean; Temp: Boolean): BigInteger
    var Row: Record "R27 Row"; TempRow: Record "R27 Row" temporary; RecRef: RecordRef; FldRef: FieldRef;
    begin
        if Temp then begin
            TempRow.Id := 1; TempRow.Amount := 5; TempRow.Insert();
            RecRef.GetTable(TempRow);
        end else begin
            if FilterVersion then Row.SetFilter(SystemRowVersion, '>0');
            RecRef.GetTable(Row);
        end;
        FldRef := RecRef.Field(FieldNo);
        FldRef.CalcSum();
        exit(FldRef.Value);
    end;

    local procedure RowSentAfterOther(var Row: Record "R27 Row"; var Other: Record "R27 Other")
    begin
        Clean();
        Row.Id := 1; Row.Amount := 5; Row.Insert();
        Other.Id := 1; Other.Insert();
        Other.Get(1);
        Row.Get(1);
    end;

    [Test]
    procedure RowSentLaterIsHigher()
    var Row: Record "R27 Row"; Other: Record "R27 Other";
    begin
        RowSentAfterOther(Row, Other);
        if Row.SystemRowVersion <= Other.SystemRowVersion then Error('row not above other');
    end;

    [Test]
    procedure CalcSumOfAmountAfterSend()
    var Row: Record "R27 Row"; Other: Record "R27 Other";
    begin
        RowSentAfterOther(Row, Other);
        if SumOf(2, false, false) <> 5 then Error('sum');
    end;

    [Test]
    procedure CalcSumOfMovedRowVersion()
    var Row: Record "R27 Row"; Other: Record "R27 Other"; Sum: BigInteger;
    begin
        RowSentAfterOther(Row, Other);
        Sum := SumOf(Row.FieldNo(SystemRowVersion), false, false);
        Row.Get(1);
        if Sum <> Row.SystemRowVersion then Error('sum differs from the read');
    end;

    [Test]
    procedure CalcSumFilteredOnMovedRowVersion()
    var Row: Record "R27 Row"; Other: Record "R27 Other";
    begin
        RowSentAfterOther(Row, Other);
        if SumOf(2, true, false) <> 5 then Error('sum');
    end;

    [Test]
    procedure CalcSumOfUnsentRowVersion()
    var Row: Record "R27 Row"; Sum: BigInteger;
    begin
        Clean();
        Row.Id := 1; Row.Insert();
        Sum := SumOf(Row.FieldNo(SystemRowVersion), false, false);
        Row.Get(1);
        if Sum <> Row.SystemRowVersion then Error('sum differs from the read');
    end;

    [Test]
    procedure CalcSumAfterShownRestampedRow()
    var Row: Record "R27 Row"; Other: Record "R27 Other"; Rd: Record "R27 Row"; V: BigInteger;
    begin
        Clean();
        Row.Id := 1; Row.Insert();
        Other.Id := 1; Other.Insert();
        Other.Get(1);
        Rd.Get(1);
        V := Rd.SystemRowVersion;
        Row.Id := 2; Row.Insert();
        SumOf(Row.FieldNo(SystemRowVersion), false, false);
    end;

    [Test]
    procedure FindLastAfterMovedRowThenRead()
    var Row: Record "R27 Row"; Other: Record "R27 Other"; Rd: Record "R27 Row";
    begin
        RowSentAfterOther(Row, Other);
        Rd.Id := 2; Rd.Insert();
        Rd.FindLast();
        Row.Get(1);
        if Row.SystemRowVersion < Other.SystemRowVersion then Error('main''s value shown');
    end;

    [Test]
    procedure CalcSumOfRowMovedInAnEarlierTransaction()
    var Row: Record "R27 Row"; Other: Record "R27 Other";
    begin
        RowSentAfterOther(Row, Other);
        Commit();
        if SumOf(2, true, false) <> 5 then Error('sum');
    end;

    // The one refusal of a sum over a row an earlier transaction moved: Row's stored row version is the value main refuses to
    // show of that row (row_version_kept.rs kept_read), below Other's; the send gave Row a higher one (RowSentLaterIsHigher).
    // Main refuses this test too, so it has no row in differences.tsv.
    [Test]
    procedure CalcSumOfRowVersionMovedInAnEarlierTransaction()
    var Row: Record "R27 Row"; Other: Record "R27 Other";
    begin
        RowSentAfterOther(Row, Other);
        Commit();
        Other.Get(1);
        if SumOf(Row.FieldNo(SystemRowVersion), false, false) >= Other.SystemRowVersion then Error('main''s numbering');
    end;

    [Test]
    procedure CalcSumOfRowVersionNoInsert()
    var Row: Record "R27 Row";
    begin
        Clean();
        SumOf(Row.FieldNo(SystemRowVersion), false, false);
    end;

    [Test]
    procedure CalcSumOfTemporaryRowVersion()
    var Row: Record "R27 Row"; Other: Record "R27 Other";
    begin
        RowSentAfterOther(Row, Other);
        SumOf(Row.FieldNo(SystemRowVersion), false, true);
    end;

    [Test]
    procedure RecordCalcSumsFilteredOnMovedRowVersionNextTransaction()
    var Row: Record "R27 Row"; Other: Record "R27 Other";
    begin
        RowSentAfterOther(Row, Other);
        Commit();
        Row.Reset();
        Row.SetFilter(SystemRowVersion, '>0');
        Row.CalcSums(Amount);
        if Row.Amount <> 5 then Error('sum');
    end;
}
