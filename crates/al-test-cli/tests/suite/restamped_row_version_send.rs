//! A read or a Modify of another table sends that table's inserted rows first; the row inserted before them is sent later and
//! gets a row version above theirs (al-vm records/row_version_send.rs, assumption `restamped-row-version-at-send`, corpus PR
//! 1740, merged, not pinned; corpus PR 1613 RowVersionReReadShapes.al `Unbuffered` cells :902, :915, :958). Every re-read and every send next
//! to those cells gives the same order, but a Find('-') send, which no cell measures, keeps main's refusal. A buffer that
//! holds the Insert's value writes as it did on main, also after another buffer modified the sent row: rows and buffers keep
//! main's numbering (`Session::observed_row_version`).

use al_testkit::outcomes_in;
use al_testrun::Outcome;

const SRC: &str = r#"
table 69990 "RN Row"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 69991 "RN Other"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 69992 "RN Trig"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
    trigger OnDelete()
    begin
        Name := 'deleted';
    end;
}
table 69993 "RN Third"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 69994 T
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Clean()
    var Row: Record "RN Row"; Other: Record "RN Other"; Trig: Record "RN Trig"; Third: Record "RN Third";
    begin
        Row.DeleteAll(); Other.DeleteAll(); Trig.DeleteAll(); Third.DeleteAll(); Commit();
    end;

    local procedure Raise(Send: Text)
    var Other: Record "RN Other"; RecRef: RecordRef;
    begin
        Other.Id := 1; Other.Insert();
        case Send of
            'modify': begin Other.Name := 'x'; Other.Modify(); end;
            'get': Other.Get(1);
            'findfirst': Other.FindFirst();
            'findset': Other.FindSet();
            'recref': begin RecRef.Open(Database::"RN Other"); RecRef.FindFirst(); end;
        end;
    end;

    local procedure ReRow(Read: Text): BigInteger
    var Rd: Record "RN Row";
    begin
        case Read of
            'get': Rd.Get(1);
            'findfirst': Rd.FindFirst();
            'findset': Rd.FindSet();
            'findminus': Rd.Find('-');
        end;
        exit(Rd.SystemRowVersion);
    end;

    local procedure AboveOther(V: BigInteger)
    var Other2: Record "RN Other";
    begin
        Other2.Get(1);
        if V <= Other2.SystemRowVersion then Error('not above other');
    end;

    local procedure Shape(Send: Text; Read: Text)
    var Row: Record "RN Row";
    begin
        Clean();
        Row.Id := 1; Row.Insert();
        Raise(Send);
        AboveOther(ReRow(Read));
    end;

    [Test]
    procedure Cell902() begin Shape('modify', 'get'); end;
    [Test]
    procedure Cell915() begin Shape('modify', 'findfirst'); end;
    [Test]
    procedure Cell958() begin Shape('get', 'get'); end;
    [Test]
    procedure ModifyRaise_FindSet() begin Shape('modify', 'findset'); end;
    [Test]
    procedure ModifyRaise_FindMinus() begin Shape('modify', 'findminus'); end;
    [Test]
    procedure FindFirstRaise_Get() begin Shape('findfirst', 'get'); end;
    [Test]
    procedure FindSetRaise_Get() begin Shape('findset', 'get'); end;
    [Test]
    procedure RecRefRaise_Get() begin Shape('recref', 'get'); end;
    [Test]
    procedure GetRaise_FindFirst() begin Shape('get', 'findfirst'); end;

    [Test]
    procedure RowInsertedAfterOther()
    var Row: Record "RN Row"; Other: Record "RN Other";
    begin
        Clean();
        Other.Id := 1; Other.Insert();
        Row.Id := 1; Row.Insert();
        Other.Name := 'x'; Other.Modify();
        AboveOther(ReRow('get'));
    end;

    [Test]
    procedure ThirdInsertBetween()
    var Row: Record "RN Row"; Third: Record "RN Third";
    begin
        Clean();
        Row.Id := 1; Row.Insert();
        Third.Id := 1; Third.Insert();
        Raise('modify');
        AboveOther(ReRow('get'));
    end;

    [Test]
    procedure RowTableHoldsCommittedRow()
    var Row: Record "RN Row";
    begin
        Clean();
        Row.Id := 2; Row.Insert(); Commit();
        Row.Id := 1; Row.Insert();
        Raise('modify');
        AboveOther(ReRow('get'));
    end;

    [Test]
    procedure RowTableRowDeletedBefore()
    var Row: Record "RN Row";
    begin
        Clean();
        Row.Id := 2; Row.Insert(); Commit();
        Row.Delete();
        Row.Id := 1; Row.Insert();
        Raise('modify');
        AboveOther(ReRow('get'));
    end;

    [Test]
    procedure OtherTableHoldsCommittedRow()
    var Row: Record "RN Row"; Other: Record "RN Other";
    begin
        Clean();
        Other.Id := 2; Other.Insert(); Commit();
        Row.Id := 1; Row.Insert();
        Raise('modify');
        AboveOther(ReRow('get'));
    end;

    [Test]
    procedure TrigDeleteAfterOtherModify()
    var Row: Record "RN Trig"; Rd: Record "RN Trig";
    begin
        Clean();
        Row.Id := 1; Row.Insert();
        Raise('modify');
        Rd.Get(1);
        Commit();
        Rd.Name := 'y'; Rd.Modify();
        Row.Delete(true);
    end;

    [Test]
    procedure InsertBufferModifyAfterOtherModify()
    var Row: Record "RN Row"; Rd: Record "RN Row";
    begin
        Clean();
        Row.Id := 1; Row.Insert();
        Raise('modify');
        Rd.Get(1);
        Commit();
        Rd.Name := 'y'; Rd.Modify();
        Row.Name := 'z'; Row.Modify(true);
    end;

    [Test]
    procedure InsertBufferDeleteAfterOtherModify()
    var Row: Record "RN Row"; Rd: Record "RN Row";
    begin
        Clean();
        Row.Id := 1; Row.Insert();
        Raise('modify');
        Rd.Get(1);
        Commit();
        Rd.Name := 'y'; Rd.Modify();
        Row.Delete();
    end;
}
"#;

#[test]
fn every_send_gives_the_row_a_row_version_above_the_rows_sent_before() {
    let out = outcomes_in(SRC, "T");
    let wrong: Vec<_> = out.iter().filter(|(_, o)| !matches!(o, Outcome::Pass)).collect();
    assert_eq!(out.len(), 17);
    // A Find('-') send no cell measures: main's numbering, main's refusal (`Session::read_send`).
    assert!(
        matches!(&wrong[..], [(t, Outcome::NotRun(r))] if t == "ModifyRaise_FindMinus" && r.contains("before a row version sent ahead of it")),
        "{wrong:#?}"
    );
}

/// A query whose rows a send moved: only a query that reads the row version (a column here) runs through the assumption; a
/// query that never reads it gives what main gave (corpus queries/TestQueryOrderAfterWrite.al:138 Top2_ModifyInLoop, a clean
/// pass on main).
const QUERY_SRC: &str = r#"
table 69960 "RQ First"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 69961 "RQ Row"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
query 69962 "RQ Ids"
{
    elements { dataitem(Row; "RQ Row") { column(Id; Id) { } } }
}
query 69963 "RQ Versions"
{
    elements { dataitem(Row; "RQ Row") { column(Id; Id) { } column(RowVersion; SystemRowVersion) { } } }
}
codeunit 69964 "RQ Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Moved()
    var First: Record "RQ First"; Row: Record "RQ Row";
    begin
        First.DeleteAll(); Row.DeleteAll(); Commit();
        First.Id := 1; First.Insert();
        Row.Id := 1; Row.Insert();
        Row.Get(1);
    end;

    [Test]
    procedure QueryWithoutRowVersion()
    var Q: Query "RQ Ids";
    begin
        Moved();
        Q.Open();
        if not Q.Read() then Error('no row');
    end;

    [Test]
    procedure QueryReadsRowVersion()
    var Q: Query "RQ Versions";
    begin
        Moved();
        Q.Open();
        if not Q.Read() then Error('no row');
    end;
}
"#;

#[test]
fn a_query_runs_through_the_assumption_only_when_it_reads_the_row_version() {
    use al_builtins::assumptions::Assumption::RestampedRowVersionAtSend as A;
    let out = al_testkit::outcomes_and_marks_in(QUERY_SRC, "RQ Tests");
    let marked = |name: &str| {
        let (_, outcome, marks) = out.iter().find(|(n, _, _)| n == name).expect("the test ran");
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        marks.contains(&A)
    };
    assert!(!marked("QueryWithoutRowVersion"));
    assert!(marked("QueryReadsRowVersion"));
}

/// A read whose send no cell measures (a FindLast here; corpus PR 1740 measures Get, FindSet, IsEmpty and Count sends, corpus PR
/// 1613 FindFirst) gives the open transaction main's numbering (`Session::read_send`): the read of the moved row
/// keeps main's refusal. After a read showed a sent value main showed otherwise, the read sends as the measured reads do, so
/// the value AL code saw stays; after a read main refused, the read is refused.
const UNMEASURED_SRC: &str = r#"
table 69950 "RU Row"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 69951 "RU Other"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 69952 "RU Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Clean()
    var Row: Record "RU Row"; Other: Record "RU Other";
    begin
        Row.DeleteAll(); Other.DeleteAll(); Commit();
    end;

    [Test]
    procedure FindLastSends()
    var Row: Record "RU Row"; Other: Record "RU Other"; V: BigInteger;
    begin
        Clean();
        Row.Id := 1; Row.Insert();
        Other.Id := 1; Other.Insert(); Other.Name := 'x'; Other.Modify();
        Row.FindLast();
        V := Row.SystemRowVersion;
    end;

    [Test]
    procedure FindLastAfterShownOtherValue()
    var Row: Record "RU Row"; Other: Record "RU Other"; Rd: Record "RU Row"; V: BigInteger;
    begin
        Clean();
        Row.Id := 1; Row.Insert();
        Other.Id := 1; Other.Insert();
        Other.Get(1);
        V := Other.SystemRowVersion;
        Row.Id := 2; Row.Insert();
        Rd.FindLast();
        if Rd.SystemRowVersion <= V then Error('not above other');
        Other.Get(1);
        if Other.SystemRowVersion <> V then Error('other read again as another value');
    end;

    [Test]
    procedure FindLastAfterShownRestampedRow()
    var Row: Record "RU Row"; Other: Record "RU Other"; Rd: Record "RU Row"; V: BigInteger;
    begin
        Clean();
        Row.Id := 1; Row.Insert();
        Other.Id := 1; Other.Insert();
        Other.Get(1);
        Rd.Get(1);
        V := Rd.SystemRowVersion;
        Row.Id := 2; Row.Insert();
        Rd.FindLast();
    end;
}
"#;

#[test]
fn a_read_whose_send_no_cell_measures_gives_mains_numbering() {
    let out = outcomes_in(UNMEASURED_SRC, "RU Tests");
    let of = |name: &str| {
        out.iter()
            .find(|(n, _)| n == name)
            .map(|(_, o)| o.clone())
            .expect("the test ran")
    };
    match of("FindLastSends") {
        Outcome::NotRun(r) => assert!(r.contains("before a row version sent ahead of it"), "{r}"),
        other => panic!("{other:?}"),
    }
    assert!(
        matches!(of("FindLastAfterShownOtherValue"), Outcome::Pass),
        "{:?}",
        of("FindLastAfterShownOtherValue")
    );
    match of("FindLastAfterShownRestampedRow") {
        Outcome::NotRun(r) => assert!(r.contains("a FindLast of RU Row that sends rows"), "{r}"),
        other => panic!("{other:?}"),
    }
}

/// A FlowField min, max or lookup and a CalcSums over SystemRowVersion keep main's stored value: no corpus cell measures what
/// BC's SQL aggregate returns after a send (review of PR 9787 round 2). Before BC 29 they differ from a Record field read of a
/// sent row (main's numbering against the sent value), as the neighbor app fix-lost-np-rowversion-8993-review-r3 shows. When
/// CalcFields is the first read of the table it takes main's numbering (`Session::read_send`), head and main give one result
/// (neighbor app r3 `CalcFieldsFirstThenGet`).
const FLOWFIELD_SRC: &str = r#"
table 69940 "RF Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 69941 "RF Other"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; MaxVersion; BigInteger) { FieldClass = FlowField; CalcFormula = max("RF Other".SystemRowVersion); }
        field(4; MinVersion; BigInteger) { FieldClass = FlowField; CalcFormula = min("RF Other".SystemRowVersion); }
        field(5; LookupVersion; BigInteger) { FieldClass = FlowField; CalcFormula = lookup("RF Other".SystemRowVersion where(Id = field(Id))); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 69942 "RF Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Clean()
    var Row: Record "RF Row"; Other: Record "RF Other";
    begin
        Row.DeleteAll(); Other.DeleteAll(); Commit();
    end;

    local procedure Check(var Other: Record "RF Other"; V: BigInteger)
    begin
        Other.CalcFields(MaxVersion, MinVersion, LookupVersion);
        if Other.MaxVersion <> V then Error('max differs from the read');
        if Other.MinVersion <> V then Error('min differs from the read');
        if Other.LookupVersion <> V then Error('lookup differs from the read');
    end;

    [Test]
    procedure OtherSentFirst()
    var Row: Record "RF Row"; Other: Record "RF Other";
    begin
        Clean();
        Row.Id := 1; Row.Insert();
        Other.Id := 1; Other.Insert();
        Other.Get(1);
        Check(Other, Other.SystemRowVersion);
    end;

    [Test]
    procedure ModifiedWhileUnsent()
    var Row: Record "RF Row"; Other: Record "RF Other";
    begin
        Clean();
        Other.Id := 1; Other.Insert(); Commit();
        Row.Id := 1; Row.Insert();
        Other.Name := 'x'; Other.Modify();
        Other.Get(1);
        Check(Other, Other.SystemRowVersion);
    end;

    [Test]
    procedure CalcFieldsFirstThenGet()
    var Row: Record "RF Row"; Other: Record "RF Other";
    begin
        Clean();
        Row.Id := 1; Row.Insert();
        Other.Id := 1; Other.Insert();
        Other.CalcFields(MaxVersion);
        Other.Get(1);
        if Other.MaxVersion <> Other.SystemRowVersion then Error('max differs from the read');
    end;

    [Test]
    procedure CalcSumsOfSentValue()
    var Row: Record "RF Row"; Other: Record "RF Other"; V: BigInteger;
    begin
        Clean();
        Row.Id := 1; Row.Insert();
        Other.Id := 1; Other.Insert();
        Other.Id := 2; Other.Insert();
        Other.Get(1);
        V := Other.SystemRowVersion;
        Other.Get(2);
        V += Other.SystemRowVersion;
        Other.CalcSums(SystemRowVersion);
        if Other.SystemRowVersion <> V then Error('sum differs from the read');
    end;
}
"#;

#[test]
fn a_table_a_flowfield_aggregates_keeps_mains_numbering() {
    let target = al_version::Target::for_bc(al_version::BcVersion::parse("28.5").unwrap());
    let out = al_testkit::outcomes_in_with(FLOWFIELD_SRC, "RF Tests", |e| e.target = Some(target));
    let of = |name: &str| {
        out.iter()
            .find(|(n, _)| n == name)
            .map(|(_, o)| o.clone())
            .expect("the test ran")
    };
    // RF Other has a FlowField and a CalcSums over its row version, so its rows keep main's numbering: the field read, the
    // FlowField and the CalcSums show the same stored value, as on main (review r3 of PR 9787, BC 27 and 28 passed on main).
    for name in ["OtherSentFirst", "ModifiedWhileUnsent", "CalcSumsOfSentValue"] {
        assert!(matches!(of(name), Outcome::Pass), "{name}: {:?}", of(name));
    }
    // CalcFields before any Get: main's FlowField reads 0 here and the Get shows the stored value; head gives main's result.
    assert!(
        matches!(of("CalcFieldsFirstThenGet"), Outcome::Fail(ref r) if r.contains("max differs from the read")),
        "{:?}",
        of("CalcFieldsFirstThenGet")
    );
}

/// A `FieldRef.CalcSum` anywhere in the program (NP Retail's RPDataJoinBufferMgt.Codeunit.al:179) does not give every table
/// main's numbering: the call is checked when it runs (`Session::calc_sums_reads_moved`). A send of a table no FlowField or
/// decided CalcSums aggregates gives its measured values (RowVersionWrites.al:392 InsertTwoTables `row/other` greater). A
/// CalcSum or CalcSums that sums or filters the row version of a table with an unsent or moved row of the open transaction
/// takes main's numbering first, so it shows main's stored value, and a later read of a row main refused to show (sent after
/// a higher row version) keeps main's refusal, as after any other switch to main's numbering; a sum of the row version whose
/// rows, after the call's filters, include a row an earlier transaction's send moved is refused (issue 9859); a filter on it
/// compares the shown values, as a find's does; one over another field sums as before.
const UNDECIDED_SRC: &str = r#"
table 69945 "RD Row"
{
    fields { field(1; Id; Integer) { } field(2; Amount; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 69946 "RD Other"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 69947 "RD Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Clean()
    var Row: Record "RD Row"; Other: Record "RD Other";
    begin
        Row.DeleteAll(); Other.DeleteAll(); Commit();
    end;

    local procedure SumOf(FieldNo: Integer; FilterVersion: Boolean): BigInteger
    var Row: Record "RD Row"; RecRef: RecordRef; FldRef: FieldRef;
    begin
        if FilterVersion then Row.SetFilter(SystemRowVersion, '>0');
        RecRef.GetTable(Row);
        FldRef := RecRef.Field(FieldNo);
        FldRef.CalcSum();
        exit(FldRef.Value);
    end;

    local procedure RowSentAfterOther(var Row: Record "RD Row"; var Other: Record "RD Other")
    begin
        Clean();
        Row.Id := 1; Row.Amount := 5; Row.Insert();
        Other.Id := 1; Other.Insert();
        Other.Get(1);
        Row.Get(1);
    end;

    [Test]
    procedure RowSentLaterIsHigher()
    var Row: Record "RD Row"; Other: Record "RD Other";
    begin
        RowSentAfterOther(Row, Other);
        if Row.SystemRowVersion <= Other.SystemRowVersion then Error('row not above other');
    end;

    [Test]
    procedure CalcSumOfAmount()
    var Row: Record "RD Row"; Other: Record "RD Other";
    begin
        RowSentAfterOther(Row, Other);
        if SumOf(2, false) <> 5 then Error('sum');
    end;

    [Test]
    procedure CalcSumOfMovedRowVersion()
    var Row: Record "RD Row"; Other: Record "RD Other"; Sum: BigInteger;
    begin
        RowSentAfterOther(Row, Other);
        Sum := SumOf(Row.FieldNo(SystemRowVersion), false);
        Row.Get(1);
        if Sum <> Row.SystemRowVersion then Error('sum differs from the read');
        if Row.SystemRowVersion >= Other.SystemRowVersion then Error('not main''s numbering');
    end;

    [Test]
    procedure CalcSumFilteredOnMovedRowVersion()
    var Row: Record "RD Row"; Other: Record "RD Other";
    begin
        RowSentAfterOther(Row, Other);
        if SumOf(2, true) <> 5 then Error('sum');
    end;

    [Test]
    procedure CalcSumOfUnsentRowVersion()
    var Row: Record "RD Row"; Sum: BigInteger;
    begin
        Clean();
        Row.Id := 1; Row.Insert();
        Sum := SumOf(Row.FieldNo(SystemRowVersion), false);
        Row.Get(1);
        if Sum <> Row.SystemRowVersion then Error('sum differs from the read');
    end;

    [Test]
    procedure FindLastAfterMovedRowThenRead()
    var Row: Record "RD Row"; Other: Record "RD Other"; Rd: Record "RD Row";
    begin
        RowSentAfterOther(Row, Other);
        Rd.Id := 2; Rd.Insert();
        Rd.FindLast();
        Row.Get(1);
        if Row.SystemRowVersion < Other.SystemRowVersion then Error('main''s value shown');
    end;

    [Test]
    procedure CalcSumOfRowMovedInAnEarlierTransaction()
    var Row: Record "RD Row"; Other: Record "RD Other";
    begin
        RowSentAfterOther(Row, Other);
        Commit();
        if SumOf(2, true) <> 5 then Error('sum');
    end;

    [Test]
    procedure CalcSumOfRowVersionMovedInAnEarlierTransaction()
    var Row: Record "RD Row"; Other: Record "RD Other";
    begin
        RowSentAfterOther(Row, Other);
        Commit();
        Other.Get(1);
        if SumOf(Row.FieldNo(SystemRowVersion), false) >= Other.SystemRowVersion then Error('main''s numbering');
    end;
}
"#;

#[test]
fn an_undecided_calc_sum_takes_mains_numbering_or_refuses_at_its_call() {
    let out = outcomes_in(UNDECIDED_SRC, "RD Tests");
    let of = |name: &str| {
        out.iter()
            .find(|(n, _)| n == name)
            .map(|(_, o)| o.clone())
            .expect("the test ran")
    };
    for name in [
        "RowSentLaterIsHigher",
        "CalcSumOfAmount",
        "CalcSumFilteredOnMovedRowVersion",
        "CalcSumOfUnsentRowVersion",
        "CalcSumOfRowMovedInAnEarlierTransaction",
    ] {
        assert!(matches!(of(name), Outcome::Pass), "{name}: {:?}", of(name));
    }
    // A read after main's numbering of a row main refused to show (sent after a higher row version) keeps main's refusal.
    for name in ["CalcSumOfMovedRowVersion", "FindLastAfterMovedRowThenRead"] {
        match of(name) {
            Outcome::NotRun(r) => assert!(r.contains("before a row version sent ahead of it"), "{name}: {r}"),
            other => panic!("{name}: {other:?}"),
        }
    }
    // Summing the row version of a row an earlier transaction's send moved: main sums its stored value, the value main refuses
    // to show of that row (`kept_read`); refused.
    match of("CalcSumOfRowVersionMovedInAnEarlierTransaction") {
        Outcome::NotRun(r) => assert!(r.contains("an earlier transaction's send"), "{r}"),
        other => panic!("{other:?}"),
    }
}
