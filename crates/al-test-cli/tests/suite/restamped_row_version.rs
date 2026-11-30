//! Rows the open transaction inserted, sent after another table's rows (al-vm records/row_version_send.rs, assumption
//! `restamped-row-version-at-send`, corpus PR 1740 open; corpus PR 1509, merged, not pinned: session-system/row-version-writes/
//! RowVersionWrites.al:392 InsertTwoTables `row/other` greater): their row version is above the other table's, in a re-read,
//! a RecordRef, the Insert buffer, a find on the field and the rows install code left; a query on the field keeps main's
//! refusal where main refused it and reads the shown values where main ran it (codeunit TQ). Rows that keep main's row
//! version after a row version sent ahead of them (records/row_version_kept.rs) keep main's refusals after main's numbering
//! started: a re-read, a find on the field and a query (`kept_read`, `kept_find`, `kept_query`). A read of the Insert buffer of
//! 2 unsent rows or of a copy gives main's values (`keep_main_numbering`). A Delete, Rename or ModifyAll of a committed row
//! while the table holds an inserted row keeps the refusal of `last_used_row_version`.

use al_testkit::outcomes_in;
use al_testrun::Outcome;

const SRC: &str = r#"
table 69980 "RS Row"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 69981 "RS Other"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 69982 "RS Inst A"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 69983 "RS Inst B"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
query 69988 "RS Other Versions"
{
    elements
    {
        dataitem(Other; "RS Other")
        {
            column(Id; Id) { }
            column(RowVersion; SystemRowVersion) { }
        }
    }
}
query 69984 "RS Versions"
{
    elements
    {
        dataitem(Row; "RS Row")
        {
            column(Id; Id) { }
            column(RowVersion; SystemRowVersion) { }
        }
    }
}
codeunit 69985 Inst
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var A: Record "RS Inst A"; B: Record "RS Inst B";
    begin
        A.Id := 1; A.Name := 'a'; A.Insert();
        B.Id := 1; B.Insert();
        B.Get(1);
        A.FindLast();
    end;
}
codeunit 69986 T
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure TwoTables()
    var Row: Record "RS Row"; Other: Record "RS Other";
    begin
        Row.DeleteAll(); Other.DeleteAll(); Commit();
        Row.Id := 1; Row.Name := 'r'; Row.Insert();
        Other.Id := 1; Other.Insert();
        Other.Get(1);
        Row.FindLast();
    end;

    local procedure AboveOther(V: BigInteger)
    var Other: Record "RS Other";
    begin
        Other.Get(1);
        if V <= Other.SystemRowVersion then Error('not above other');
    end;

    // Main's numbering starts at the read of the Insert buffer of 2 unsent rows; then a Modify of another table takes a
    // row version above the rows.
    local procedure KeptRows()
    var Row: Record "RS Row"; Other: Record "RS Other"; V: BigInteger;
    begin
        Row.DeleteAll(); Other.DeleteAll();
        Other.Id := 1; Other.Insert(); Commit();
        Row.Id := 1; Row.Insert();
        Row.Id := 2; Row.Insert();
        V := Row.SystemRowVersion;
        Other.Name := 'x'; Other.Modify();
    end;

    [Test]
    procedure FieldRead()
    var Row: Record "RS Row"; V: BigInteger;
    begin
        TwoTables();
        Row.Get(1);
        V := Row.SystemRowVersion;
        AboveOther(V);
    end;

    [Test]
    procedure FieldRefRead()
    var Row: Record "RS Row"; RecRef: RecordRef; V: BigInteger;
    begin
        TwoTables();
        RecRef.Open(Database::"RS Row");
        RecRef.FindFirst();
        V := RecRef.Field(Row.FieldNo(SystemRowVersion)).Value;
        AboveOther(V);
    end;

    [Test]
    procedure InsertBufferAfterSend()
    var Row: Record "RS Row"; Other: Record "RS Other"; Row2: Record "RS Row";
    begin
        Row.DeleteAll(); Other.DeleteAll(); Commit();
        Row.Id := 1; Row.Insert();
        Other.Id := 1; Other.Insert(); Other.Get(1);
        Row2.FindFirst();
        AboveOther(Row.SystemRowVersion);
    end;

    [Test]
    procedure ReReadComparedWithZero()
    var Row: Record "RS Row";
    begin
        TwoTables();
        Row.Get(1);
        if not (Row.SystemRowVersion > 0) then Error('not positive');
    end;

    [Test]
    procedure FilterFind()
    var Row: Record "RS Row";
    begin
        TwoTables();
        Row.SetFilter(SystemRowVersion, '>%1', 0);
        Row.FindFirst();
        AboveOther(Row.SystemRowVersion);
    end;

    [Test]
    procedure KeyFind()
    var Row: Record "RS Row";
    begin
        TwoTables();
        Row.SetCurrentKey(SystemRowVersion);
        Row.FindLast();
        AboveOther(Row.SystemRowVersion);
    end;

    [Test]
    procedure QueryColumn()
    var Q: Query "RS Versions";
    begin
        TwoTables();
        Q.Open();
        Q.Read();
        AboveOther(Q.RowVersion);
    end;

    [Test]
    procedure PlainRead()
    var Row: Record "RS Row"; Last: BigInteger;
    begin
        Last := LastUsedRowVersion();
        TwoTables();
        Row.FindFirst();
        if Row.Name <> 'r' then Error('wrong name');
        if LastUsedRowVersion() <= Last then Error('did not grow');
    end;

    [Test]
    procedure InstallRowsRowVersion()
    var A: Record "RS Inst A"; B: Record "RS Inst B";
    begin
        A.Get(1);
        B.Get(1);
        if A.SystemRowVersion <= B.SystemRowVersion then Error('not above other');
    end;

    [Test]
    procedure KeptAheadTwoRows()
    var Row: Record "RS Row"; Other: Record "RS Other"; V: BigInteger;
    begin
        Row.DeleteAll(); Other.DeleteAll();
        Other.Id := 1; Other.Insert(); Commit();
        Row.Id := 1; Row.Insert();
        Other.Name := 'x'; Other.Modify();
        Row.Id := 2; Row.Insert();
        V := Row.SystemRowVersion;
        // Main's numbering: Row 2 above the Modify of Other.
        if V <= Other.SystemRowVersion then Error('not above other');
    end;

    [Test]
    procedure KeptAheadCopy()
    var Row: Record "RS Row"; Copy: Record "RS Row"; Other: Record "RS Other"; V: BigInteger;
    begin
        Row.DeleteAll(); Other.DeleteAll();
        Other.Id := 1; Other.Insert(); Commit();
        Row.Id := 1; Row.Insert();
        Other.Name := 'x'; Other.Modify();
        Copy := Row;
        V := Copy.SystemRowVersion;
        // Main's numbering: the copy holds the Insert's value, below the Modify of Other.
        if V >= Other.SystemRowVersion then Error('not below other');
        Other.Get(1);
        if V >= Other.SystemRowVersion then Error('not below stored other');
    end;

    [Test]
    procedure KeptReRead()
    var Row: Record "RS Row"; V: BigInteger;
    begin
        KeptRows();
        Row.Get(1);
        V := Row.SystemRowVersion;
    end;

    [Test]
    procedure KeptFilterFind()
    var Row: Record "RS Row";
    begin
        KeptRows();
        Row.FindFirst();
        Row.SetFilter(SystemRowVersion, '>%1', 0);
        Row.FindFirst();
    end;

    [Test]
    procedure KeptQuery()
    var Q: Query "RS Versions";
    begin
        KeptRows();
        Q.Open();
        Q.Read();
    end;

    [Test]
    procedure KeptPlainRead()
    var Row: Record "RS Row";
    begin
        KeptRows();
        Row.Get(2);
        if Row.Id <> 2 then Error('wrong row');
    end;

    [Test]
    procedure InstallRowsPlain()
    var A: Record "RS Inst A";
    begin
        A.Get(1);
        if A.Name <> 'a' then Error('wrong install row');
    end;

    [Test]
    procedure DeleteCommittedRow()
    var Row: Record "RS Row"; Committed: Record "RS Row"; Last: BigInteger;
    begin
        Row.DeleteAll(); Row.Id := 1; Row.Insert(); Commit();
        Row.Id := 2; Row.Insert();
        Committed.Id := 1; Committed.Delete();
        Last := LastUsedRowVersion();
    end;

    [Test]
    procedure RenameCommittedRow()
    var Row: Record "RS Row"; Committed: Record "RS Row"; Last: BigInteger;
    begin
        Row.DeleteAll(); Row.Id := 1; Row.Insert(); Commit();
        Row.Id := 2; Row.Insert();
        Committed.Id := 1; Committed.Rename(5);
        Last := LastUsedRowVersion();
    end;

    [Test]
    procedure ModifyAllWithCommittedRow()
    var Row: Record "RS Row"; Last: BigInteger;
    begin
        Row.DeleteAll(); Row.Id := 1; Row.Insert(); Commit();
        Row.Id := 2; Row.Insert();
        Row.ModifyAll(Name, 'y');
        Last := LastUsedRowVersion();
    end;

    [Test]
    procedure DeleteInsertedRow()
    var Row: Record "RS Row"; Last: BigInteger;
    begin
        Row.DeleteAll(); Commit();
        Row.Id := 1; Row.Insert();
        Last := LastUsedRowVersion();
        Row.Delete();
        if LastUsedRowVersion() <= Last then Error('did not grow');
    end;
}
// Own codeunit: no earlier refusal of T skips it.
codeunit 69989 TQ
{
    Subtype = Test;
    TestPermissions = Disabled;

    // RS Other's row is sent before RS Row's: it shows a row version below its stored one, main showed the stored one and
    // ran the query (RS Other holds no row sent after a higher row version).
    [Test]
    procedure QueryOtherSentFirst()
    var Row: Record "RS Row"; Other: Record "RS Other"; Q: Query "RS Other Versions";
    begin
        Row.DeleteAll(); Other.DeleteAll(); Commit();
        Row.Id := 1; Row.Insert();
        Other.Id := 1; Other.Insert();
        Other.Get(1);
        Q.SetFilter(RowVersion, '%1', Other.SystemRowVersion);
        Q.Open();
        if not Q.Read() then Error('no row');
        if Q.RowVersion <> Other.SystemRowVersion then Error('query differs from the record');
    end;

    // A Modify of a committed RS Other row while RS Row holds an unsent row: main ran the query on RS Other.
    [Test]
    procedure QueryModifiedWhileUnsent()
    var Row: Record "RS Row"; Other: Record "RS Other"; Q: Query "RS Other Versions";
    begin
        Row.DeleteAll(); Other.DeleteAll();
        Other.Id := 1; Other.Insert(); Commit();
        Row.Id := 1; Row.Insert();
        Other.Name := 'x'; Other.Modify();
        Other.Get(1);
        Q.Open();
        if not Q.Read() then Error('no row');
        if Q.RowVersion <> Other.SystemRowVersion then Error('query differs from the record');
    end;

    // A read showed RS Row's value a send gave after RS Other's (main refused that read); a read of a copy of a second unsent
    // row then would give the transaction main's numbering: refused.
    [Test]
    procedure CopyReadAfterShownRestampedRow()
    var Row: Record "RS Row"; Other: Record "RS Other"; Copy: Record "RS Row"; V: BigInteger;
    begin
        Row.DeleteAll(); Other.DeleteAll(); Commit();
        Row.Id := 1; Row.Insert();
        Other.Id := 1; Other.Insert();
        Other.Get(1);
        Row.Get(1);
        V := Row.SystemRowVersion;
        Row.Id := 2; Row.Insert();
        Copy := Row;
        V := Copy.SystemRowVersion;
    end;

    // The same after a read of RS Other's value (main ran it): main's numbering from the copy read on, main's values.
    [Test]
    procedure CopyReadAfterShownOtherRow()
    var Row: Record "RS Row"; Other: Record "RS Other"; Copy: Record "RS Row"; V: BigInteger;
    begin
        Row.DeleteAll(); Other.DeleteAll(); Commit();
        Row.Id := 1; Row.Insert();
        Other.Id := 1; Other.Insert();
        Other.Get(1);
        V := Other.SystemRowVersion;
        Row.Id := 2; Row.Insert();
        Copy := Row;
        if Copy.SystemRowVersion <= V then Error('not above other');
    end;
}
codeunit 69987 TT
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A temporary Insert between two unsent rows takes main's value (the counter plus the unsent rows), above row 1.
    [Test]
    procedure TempBetweenUnsentRows()
    var Row1: Record "RS Row"; Row2: Record "RS Row"; Temp: Record "RS Row" temporary; V: BigInteger;
    begin
        Row1.DeleteAll(); Commit();
        Row1.Id := 1; Row1.Insert();
        Temp.Id := 5; Temp.Insert();
        Row2.Id := 2; Row2.Insert();
        V := Row1.SystemRowVersion;
        if Temp.SystemRowVersion <= V then Error('temp not above row 1');
    end;
}
"#;

#[test]
fn rows_sent_after_another_table_show_a_higher_row_version_and_kept_rows_keep_mains_refusals() {
    let out = outcomes_in(SRC, "T");
    let of = |n: &str| out.iter().find(|(t, _)| t == n).map(|(_, o)| o.clone()).unwrap();
    let refused = |t: &str, why: &str| match of(t) {
        Outcome::NotRun(r) => assert!(r.contains(why), "{t}: {r}"),
        other => panic!("{t}: {other:?}"),
    };
    for t in [
        "FieldRead",
        "FieldRefRead",
        "InsertBufferAfterSend",
        "ReReadComparedWithZero",
        "FilterFind",
        "KeyFind",
        "PlainRead",
        "InstallRowsRowVersion",
        "InstallRowsPlain",
        "KeptPlainRead",
        // A read of a provisional value no probe measured gives the transaction main's numbering, Other's Modify included
        // (`keep_main_numbering`): main's values.
        "KeptAheadTwoRows",
        "KeptAheadCopy",
    ] {
        assert!(matches!(of(t), Outcome::Pass), "{t}: {:?}", of(t));
    }
    for t in ["KeptReRead"] {
        refused(t, "SystemRowVersion of a row of RS Row");
    }
    refused(
        "KeptFilterFind",
        "a find filtered or sorted on SystemRowVersion of a table (RS Row)",
    );
    refused("KeptQuery", "a query on SystemRowVersion of a table (RS Row)");
    // A query reads the stored rows in main's numbering: a table with a row that shows another value is refused, as main
    // refused the rows sent after a higher row version (`kept_query`).
    refused("QueryColumn", "a query on SystemRowVersion of a table (RS Row)");
    // Writes of a committed row: main's refusal of `last_used_row_version`.
    for t in ["DeleteCommittedRow", "RenameCommittedRow", "ModifyAllWithCommittedRow"] {
        refused(t, "a Delete, Rename, DeleteAll, ModifyAll or Truncate after an Insert");
    }
    // A Delete of the inserted row itself: the assumption row-version-write-after-insert (RowVersionWrites.al:147).
    assert!(
        matches!(of("DeleteInsertedRow"), Outcome::Pass),
        "{:?}",
        of("DeleteInsertedRow")
    );
}

#[test]
fn a_query_main_ran_shows_the_observed_row_versions_and_a_switch_after_a_shown_value_main_refused_refuses() {
    let out = outcomes_in(SRC, "TQ");
    let of = |n: &str| out.iter().find(|(t, _)| t == n).map(|(_, o)| o.clone()).unwrap();
    for t in [
        "QueryOtherSentFirst",
        "QueryModifiedWhileUnsent",
        "CopyReadAfterShownOtherRow",
    ] {
        assert!(matches!(of(t), Outcome::Pass), "{t}: {:?}", of(t));
    }
    match of("CopyReadAfterShownRestampedRow") {
        Outcome::NotRun(r) => assert!(r.contains("SystemRowVersion of a row of RS Row"), "{r}"),
        other => panic!("{other:?}"),
    }
}

#[test]
fn a_temporary_insert_between_unsent_rows_takes_mains_row_version() {
    let out = outcomes_in(SRC, "TT");
    assert!(
        matches!(&out[..], [(t, Outcome::Pass)] if t == "TempBetweenUnsentRows"),
        "{out:?}"
    );
}

/// A Rename that modifies a related row of another table while a third table holds an unsent row: the related row takes
/// the counter plus one, main gave it the counter plus the unsent row plus one, so a read of it runs through the entry.
const RENAME_SRC: &str = r#"
table 69990 "RS Unsent"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 69991 "RS Parent"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 69992 "RS Child"
{
    fields { field(1; Id; Integer) { } field(2; ParentId; Integer) { TableRelation = "RS Parent".Id; } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 69993 TR
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ChildOfRenamedParentRead()
    var U: Record "RS Unsent"; P: Record "RS Parent"; C: Record "RS Child"; V: BigInteger;
    begin
        U.DeleteAll(); P.DeleteAll(); C.DeleteAll();
        P.Id := 1; P.Insert(); C.Id := 1; C.ParentId := 1; C.Insert(); Commit();
        U.Id := 1; U.Insert();
        P.Get(1); P.Rename(2);
        C.Get(1);
        if C.ParentId <> 2 then Error('not renamed');
        V := C.SystemRowVersion;
    end;
}
"#;

#[test]
fn a_related_row_a_rename_modifies_while_rows_are_unsent_is_read_through_the_entry() {
    use al_builtins::assumptions::Assumption;
    let out = al_testkit::outcomes_and_marks_in(RENAME_SRC, "TR");
    assert!(
        matches!(&out[..], [(t, Outcome::Pass, m)] if t == "ChildOfRenamedParentRead"
            && m.contains(&Assumption::RestampedRowVersionAtSend)),
        "{out:?}"
    );
}
