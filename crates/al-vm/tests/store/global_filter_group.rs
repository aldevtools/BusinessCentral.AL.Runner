//! A filter set in filter group 1 (the global group) stays on every record of the table for the rest of the
//! session: a later record of the table counts and deletes with it, also after Reset and Clear
//! (corpus:"LT P145 Page Run View"/SfSeed, SfSeed, and the SF_ tests from corpus:"LT P145 Page Run View"/SF_B_NoRecordArgument on).
//! A record that holds no group 1 filter reads the session's for the calls and the filter form
//! corpus:"REC FG1 Other Variable" measured (al-vm `group1_sessions.rs`); every other shape keeps main's
//! refusal (hard rule 4).

use al_testkit::{Built, int};

const SRC: &str = r#"
table 70950 "LT Glob Row"
{
    fields { field(1; No; Integer) { } field(2; Qty; Integer) { } }
    keys { key(PK; No) { } }
}
codeunit 70951 C
{
    procedure Seed()
    var R: Record "LT Glob Row"; I: Integer;
    begin
        for I := 1 to 6 do begin
            R.No := I; R.Qty := I; R.Insert();
        end;
    end;

    procedure SetGlobal(): Integer
    var R: Record "LT Glob Row";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        exit(R.Count());
    end;

    procedure SetAndClearGlobal(): Integer
    var R: Record "LT Glob Row";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        R.FilterGroup(1);
        R.SetRange(Qty);
        R.FilterGroup(0);
        exit(R.Count());
    end;

    procedure CopyAfterHolderTookItBack(): Integer
    var R: Record "LT Glob Row"; Kept: Record "LT Glob Row"; RR: RecordRef;
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 3);
        R.FilterGroup(0);
        RR.GetTable(R);
        RR.SetTable(Kept);
        R.FilterGroup(1);
        R.SetRange(Qty);
        R.FilterGroup(0);
        exit(Kept.Count());
    end;

    procedure CopyFiltersThenHolderTakesBack(): Integer
    var R: Record "LT Glob Row"; Kept: Record "LT Glob Row";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 3);
        R.FilterGroup(0);
        Kept.CopyFilters(R);
        R.FilterGroup(1);
        R.SetRange(Qty);
        R.FilterGroup(0);
        exit(Kept.Count());
    end;

    procedure CountFresh(): Integer
    var R: Record "LT Glob Row";
    begin
        R.Reset();
        exit(R.Count());
    end;

    procedure SetOne(): Integer
    var R: Record "LT Glob Row";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 3);
        R.FilterGroup(0);
        exit(R.Count());
    end;

    procedure ClearByFresh()
    var R: Record "LT Glob Row";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty);
        R.FilterGroup(0);
    end;

    procedure SetOtherByFresh()
    var R: Record "LT Glob Row";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 4);
        R.FilterGroup(0);
    end;

    procedure FindFirstFresh(): Integer
    var R: Record "LT Glob Row";
    begin
        R.FindFirst();
        exit(R.No);
    end;

    procedure SetterAfterFreshTookItBack(): Integer
    var R: Record "LT Glob Row";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 3);
        R.FilterGroup(0);
        ClearByFresh();
        exit(R.Count());
    end;

    procedure SetFilterOnTemporary()
    var R: Record "LT Glob Row" temporary;
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '3');
        R.FilterGroup(0);
    end;

    procedure RefNumber(): Text
    var RR: RecordRef;
    begin
        RR.Open(70950);
        exit(Format(RR.Number()));
    end;

    procedure RefName(): Text
    var RR: RecordRef;
    begin
        RR.Open(70950);
        exit(RR.Name());
    end;

    procedure RefCaption(): Text
    var RR: RecordRef;
    begin
        RR.Open(70950);
        exit(RR.Caption());
    end;

    procedure RefFieldCount(): Text
    var RR: RecordRef;
    begin
        RR.Open(70950);
        exit(Format(RR.FieldCount()));
    end;

    procedure RefFieldExist(): Text
    var RR: RecordRef;
    begin
        RR.Open(70950);
        exit(Format(RR.FieldExist(2)));
    end;

    procedure RefKeyCount(): Text
    var RR: RecordRef;
    begin
        RR.Open(70950);
        exit(Format(RR.KeyCount()));
    end;

    procedure RefIsTemporary(): Text
    var RR: RecordRef;
    begin
        RR.Open(70950);
        exit(Format(RR.IsTemporary()));
    end;

    procedure RefClose()
    var RR: RecordRef;
    begin
        RR.Open(70950);
        RR.Close();
    end;

    procedure CountTemporary(): Integer
    var R: Record "LT Glob Row" temporary;
    begin
        exit(R.Count());
    end;
}
"#;

#[test]
fn the_record_that_set_the_global_filter_counts_with_it() {
    let mut b = Built::from_source(SRC);
    b.run_in("C", "Seed").unwrap();
    assert_eq!(int(b.run_in("C", "SetGlobal")), 4);
}

#[test]
fn a_later_record_of_the_table_reads_the_standing_global_filter() {
    // BC counts 4 here (corpus:"LT P145 Page Run View"/SfSeed, seed_before = 4); corpus PR 2446 measures the form.
    let mut b = Built::from_source(SRC);
    b.run_in("C", "Seed").unwrap();
    b.run_in("C", "SetGlobal").unwrap();
    assert_eq!(int(b.run_in("C", "CountFresh")), 4);
    // An empty temporary record holds no row (corpus PR 2446, the temporary reader).
    assert_eq!(int(b.run_in("C", "CountTemporary")), 0);
}

#[test]
fn a_global_filter_cleared_again_leaves_later_records_answered() {
    // corpus:"LT RcA FilterInfo"/FilterGroup_Filters_Combine_With_AND_Across_Groups clears its group 1 filter before the test ends.
    let mut b = Built::from_source(SRC);
    b.run_in("C", "Seed").unwrap();
    assert_eq!(int(b.run_in("C", "SetAndClearGlobal")), 6);
    assert_eq!(int(b.run_in("C", "CountFresh")), 6);
}

#[test]
fn a_later_record_reads_a_single_value_filter_only_for_the_measured_calls() {
    let mut b = Built::from_source(SRC);
    b.run_in("C", "Seed").unwrap();
    assert_eq!(int(b.run_in("C", "SetOne")), 1);
    assert_eq!(int(b.run_in("C", "CountFresh")), 1);
    // Corpus PR 2446 (FindFirst) and 2583 (a second variable's value replaces the field's filter).
    assert_eq!(int(b.run_in("C", "FindFirstFresh")), 3);
    b.run_in("C", "SetOtherByFresh").unwrap();
    // Taken back by a record that held none: a later record reads every row.
    b.run_in("C", "ClearByFresh").unwrap();
    assert_eq!(int(b.run_in("C", "CountFresh")), 6);
}

// The end of an app's install session: a set made in it is gone, and the table's later calls run through the assumption
// (corpus PR 2583; the clean ends are the al-testrun tests in runtime/group1_sessions_tests.rs). A set made outside an
// install session (the code that builds the company) stays.
#[test]
fn the_end_of_an_install_session_ends_only_the_sets_made_in_one() {
    for (install, rows) in [(false, 4), (true, 6)] {
        let mut b = Built::from_source(SRC);
        b.run_in("C", "Seed").unwrap();
        b.session.set_install_without_client(install);
        b.run_in("C", "SetGlobal").unwrap();
        b.session.set_install_without_client(false);
        b.session.end_group1_install_session();
        al_builtins::assumptions::clear_hits();
        assert_eq!(int(b.run_in("C", "CountFresh")), rows, "{install}");
        assert!(!al_builtins::assumptions::take_hits().is_empty(), "{install}");
    }
}

// The holder took its own set back: a copy that kept the old filter reads the table's empty set, also one CopyFilters made
// (assumption `group-one-filter-forms-other-variable`, the stale-copy cells on a local Business Central). A record that never
// held the filter stays clean.
#[test]
fn a_copy_that_kept_the_filter_after_the_holder_took_it_back_reads_the_empty_set() {
    for copy in ["CopyAfterHolderTookItBack", "CopyFiltersThenHolderTakesBack"] {
        let mut b = Built::from_source(SRC);
        b.run_in("C", "Seed").unwrap();
        al_builtins::assumptions::clear_hits();
        assert_eq!(int(b.run_in("C", copy)), 6, "{copy}");
        let hits = al_builtins::assumptions::take_hits();
        assert!(!hits.is_empty(), "{copy}");
        assert_eq!(int(b.run_in("C", "CountFresh")), 6, "{copy}");
        let hits = al_builtins::assumptions::take_hits();
        assert!(hits.is_empty(), "{copy}: {hits:?}");
    }
}

// An emptied set handed to the next test codeunit's session marks no call there.
#[test]
fn an_emptied_set_moved_to_the_next_session_stays_clean() {
    let mut b = Built::from_source(SRC);
    b.run_in("C", "Seed").unwrap();
    b.run_in("C", "SetAndClearGlobal").unwrap();
    let moved = b.session.take_single_instances();
    b.session.adopt_single_instances(moved);
    al_builtins::assumptions::clear_hits();
    assert_eq!(int(b.run_in("C", "CountFresh")), 6);
    let hits = al_builtins::assumptions::take_hits();
    assert!(hits.is_empty(), "{hits:?}");
}

#[test]
fn a_record_still_holding_the_filter_after_another_took_it_back_reads_the_table_s_set() {
    let mut b = Built::from_source(SRC);
    b.run_in("C", "Seed").unwrap();
    // The set is empty: every row (corpus PR 2583, a setter that holds an old filter).
    assert_eq!(int(b.run_in("C", "SetterAfterFreshTookItBack")), 6);
}

#[test]
fn setfilter_in_group_1_on_a_temporary_record_is_served() {
    // Corpus PR 2583: a temporary record writes the table's set.
    let mut b = Built::from_source(SRC);
    b.run_in("C", "SetFilterOnTemporary").unwrap();
}

/// The other-variable shapes of al-runner issue 7586 item 3 that corpus:"REC FG1 Other Variable" did not measure: each flips one
/// fact of a measured shape. The cells of issue 12500 measured them.
const OTHER: &str = r#"
table 70960 "LT G1 Plain"
{
    fields { field(1; Id; Integer) { } field(2; Tag; Integer) { } }
    keys { key(PK; Id) { } }
}
table 70961 "LT G1 Subscribed"
{
    fields { field(1; Id; Integer) { } field(2; Tag; Integer) { } }
    keys { key(PK; Id) { } }
}
codeunit 70962 "LT G1 Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"LT G1 Subscribed", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure OnBeforeDelete(var Rec: Record "LT G1 Subscribed"; RunTrigger: Boolean)
    begin
    end;
}
codeunit 70963 G
{
    local procedure Seed()
    var P: Record "LT G1 Plain"; S: Record "LT G1 Subscribed"; I: Integer;
    begin
        for I := 1 to 4 do begin
            P.Id := I; P.Tag := I mod 2; P.Insert();
            S.Id := I; S.Tag := I mod 2; S.Insert();
        end;
    end;

    local procedure SetTag()
    var A: Record "LT G1 Plain";
    begin
        A.FilterGroup(1); A.SetRange(Tag, 1); A.FilterGroup(0);
    end;

    procedure Control(): Integer
    var B: Record "LT G1 Plain"; N: Integer;
    begin
        Seed(); SetTag();
        if B.FindSet() then
            repeat N += 1; until B.Next() = 0;
        exit(B.Count() * 10 + N);
    end;

    procedure GroupZeroFilter(): Integer
    var B: Record "LT G1 Plain";
    begin
        Seed(); SetTag(); B.SetRange(Id, 1, 4); exit(B.Count());
    end;

    procedure FilterBeforeTheSet(): Integer
    var B: Record "LT G1 Plain";
    begin
        Seed(); B.SetRange(Id, 1, 4); SetTag(); exit(B.Count());
    end;

    procedure GroupTwoFilter(): Integer
    var B: Record "LT G1 Plain";
    begin
        Seed(); SetTag(); B.FilterGroup(2); B.SetRange(Id, 1, 4); B.FilterGroup(0); exit(B.Count());
    end;

    procedure GroupZeroFilterDeleteAll(): Integer
    var B: Record "LT G1 Plain";
    begin
        Seed(); SetTag(); B.SetRange(Id, 1, 2); B.DeleteAll(); exit(0);
    end;

    procedure MarkedOnly(): Integer
    var B: Record "LT G1 Plain";
    begin
        Seed(); SetTag(); B.MarkedOnly(true); exit(B.Count());
    end;

    procedure Descending(): Integer
    var B: Record "LT G1 Plain";
    begin
        Seed(); SetTag(); B.Ascending(false); B.FindSet(); exit(B.Id);
    end;

    procedure OtherKey(): Integer
    var B: Record "LT G1 Plain";
    begin
        Seed(); SetTag(); B.SetCurrentKey(Tag); exit(B.Count());
    end;

    procedure ReadInGroupTwo(): Integer
    var B: Record "LT G1 Plain";
    begin
        Seed(); SetTag(); B.FilterGroup(2); exit(B.Count());
    end;

    procedure DeleteAllTrue(): Integer
    var B: Record "LT G1 Plain";
    begin
        Seed(); SetTag(); B.DeleteAll(true); exit(0);
    end;

    procedure InsertTrue(): Integer
    var B: Record "LT G1 Plain";
    begin
        Seed(); SetTag(); B.Id := 9; B.Tag := 2; B.Insert(true); exit(0);
    end;

    procedure ModifyAllTrue(): Integer
    var B: Record "LT G1 Plain";
    begin
        Seed(); SetTag(); B.ModifyAll(Tag, 7, true); exit(0);
    end;

    procedure DeleteAllSubscribed(): Integer
    var A: Record "LT G1 Subscribed"; B: Record "LT G1 Subscribed";
    begin
        Seed(); A.FilterGroup(1); A.SetRange(Tag, 1); A.FilterGroup(0); B.DeleteAll(); exit(0);
    end;

    procedure NextTwo(): Integer
    var B: Record "LT G1 Plain";
    begin
        Seed(); SetTag(); B.FindSet(); exit(B.Next(2));
    end;

    procedure FindSetForUpdate(): Integer
    var B: Record "LT G1 Plain";
    begin
        Seed(); SetTag(); B.FindSet(true); exit(B.Id);
    end;

    procedure KeyFieldFilter(): Integer
    var A: Record "LT G1 Plain"; B: Record "LT G1 Plain";
    begin
        Seed(); A.FilterGroup(1); A.SetRange(Id, 1); A.FilterGroup(0); exit(B.Count());
    end;

    procedure TemporarySetterDeleteAll(): Integer
    var T: Record "LT G1 Plain" temporary; B: Record "LT G1 Plain";
    begin
        Seed(); T.FilterGroup(1); T.SetRange(Tag, 1); T.FilterGroup(0); B.DeleteAll(); exit(0);
    end;

    procedure TemporarySetterRecordRefCount(): Integer
    var T: Record "LT G1 Plain" temporary; Other: RecordRef;
    begin
        Seed(); T.FilterGroup(1); T.SetRange(Tag, 1); T.FilterGroup(0);
        Other.Open(Database::"LT G1 Plain"); exit(Other.Count());
    end;

    procedure RecordRefSetterTemporaryCount(): Integer
    var Setter: RecordRef; TagRef: FieldRef; T: Record "LT G1 Plain" temporary;
    begin
        Seed(); Setter.Open(Database::"LT G1 Plain"); Setter.FilterGroup(1); TagRef := Setter.Field(2); TagRef.SetRange(1);
        Setter.FilterGroup(0); T.Id := 1; T.Tag := 1; T.Insert(); exit(T.Count());
    end;

    procedure RecordRefSetterDeleteAll(): Integer
    var Setter: RecordRef; TagRef: FieldRef; B: Record "LT G1 Plain";
    begin
        Seed(); Setter.Open(Database::"LT G1 Plain"); Setter.FilterGroup(1); TagRef := Setter.Field(2); TagRef.SetRange(1);
        Setter.FilterGroup(0); B.DeleteAll(); exit(0);
    end;

    procedure RefMetadata(): Text
    var RR: RecordRef;
    begin
        Seed(); SetTag(); RR.Open(Database::"LT G1 Plain");
        exit(RR.Name() + ' ' + Format(RR.FieldCount()) + ' ' + Format(RR.FieldExist(2)) + ' ' + Format(RR.Count()));
    end;

    procedure RefFieldExistOtherNumber(): Text
    var RR: RecordRef;
    begin
        Seed(); SetTag(); RR.Open(Database::"LT G1 Plain");
        exit(Format(RR.FieldExist(1)));
    end;

    procedure RefCurrentCompany(): Text
    var RR: RecordRef;
    begin
        Seed(); SetTag(); RR.Open(Database::"LT G1 Plain");
        exit(RR.CurrentCompany());
    end;

    procedure RefMetadataTemporarySetter(): Text
    var T: Record "LT G1 Plain" temporary; RR: RecordRef;
    begin
        Seed(); T.FilterGroup(1); T.SetRange(Tag, 1); T.FilterGroup(0);
        RR.Open(Database::"LT G1 Plain");
        exit(RR.Name());
    end;

    procedure RefMetadataRecordRefSetter(): Text
    var Setter: RecordRef; TagRef: FieldRef; RR: RecordRef;
    begin
        Seed(); Setter.Open(Database::"LT G1 Plain"); Setter.FilterGroup(1); TagRef := Setter.Field(2); TagRef.SetRange(1);
        Setter.FilterGroup(0);
        RR.Open(Database::"LT G1 Plain");
        exit(RR.Name());
    end;

    procedure RefMetadataInGroupTwo(): Text
    var RR: RecordRef;
    begin
        Seed(); SetTag(); RR.Open(Database::"LT G1 Plain"); RR.FilterGroup(2);
        exit(RR.Name());
    end;

    procedure RefRecordIdAfterFindFirst(): Text
    var RR: RecordRef;
    begin
        Seed(); SetTag(); RR.Open(Database::"LT G1 Plain"); RR.FindFirst();
        exit(Format(RR.RecordId()));
    end;

    procedure SetInsideFindSetLoop(): Integer
    var B: Record "LT G1 Plain";
    begin
        Seed(); B.FindSet(); SetTag(); B.Next(); exit(B.Id);
    end;

    local procedure Ids(): Integer
    var B: Record "LT G1 Plain"; N: Integer;
    begin
        if B.FindSet() then
            repeat N := N * 10 + B.Id; until B.Next() = 0;
        exit(N);
    end;

    procedure HolderSetView(): Integer
    var A: Record "LT G1 Plain";
    begin
        Seed(); A.FilterGroup(1); A.SetRange(Tag, 1); A.SetView('where(Id=filter(2..4))'); A.FilterGroup(0);
        exit(Ids() * 10 + A.Count());
    end;

    procedure HolderEmptyView(): Integer
    var A: Record "LT G1 Plain";
    begin
        Seed(); A.FilterGroup(1); A.SetRange(Tag, 1); A.SetView(''); A.FilterGroup(0); exit(Ids() * 10 + A.Count());
    end;

    procedure HolderSetRecFilter(): Integer
    var A: Record "LT G1 Plain";
    begin
        Seed(); A.FilterGroup(1); A.SetRange(Tag, 1); A.Get(3); A.SetRecFilter(); A.FilterGroup(0); exit(Ids());
    end;

    procedure ReaderSetView(): Integer
    var R: Record "LT G1 Plain";
    begin
        Seed(); SetTag(); R.FilterGroup(1); R.SetView('where(Id=filter(2..4))'); R.FilterGroup(0); exit(Ids());
    end;

    procedure NoSetSetView(): Integer
    var A: Record "LT G1 Plain";
    begin
        Seed(); A.FilterGroup(1); A.SetView('where(Id=filter(2..4))'); A.FilterGroup(0); exit(Ids());
    end;

    procedure NoSetSetRecFilter(): Integer
    var A: Record "LT G1 Plain";
    begin
        Seed(); A.Get(2); A.FilterGroup(1); A.SetRecFilter(); A.FilterGroup(0); exit(Ids());
    end;

    procedure NoSetRefSetView(): Integer
    var RR: RecordRef;
    begin
        Seed(); RR.Open(Database::"LT G1 Plain"); RR.FilterGroup(1); RR.SetView('where(Id=filter(2..4))');
        RR.FilterGroup(0); exit(Ids());
    end;

    procedure NoSetCopyFilter(): Integer
    var O: Record "LT G1 Subscribed"; A: Record "LT G1 Plain";
    begin
        Seed(); O.SetRange(Id, 2, 4); A.FilterGroup(1); O.CopyFilter(Id, A.Id); A.FilterGroup(0); exit(Ids());
    end;

    procedure HolderCopyFilter(): Integer
    var O: Record "LT G1 Subscribed"; A: Record "LT G1 Plain";
    begin
        Seed(); O.SetRange(Id, 2, 4); A.FilterGroup(1); A.SetRange(Tag, 1); O.CopyFilter(Id, A.Id); A.FilterGroup(0);
        exit(Ids());
    end;

    procedure ReaderCopyFilter(): Integer
    var O: Record "LT G1 Subscribed"; R: Record "LT G1 Plain";
    begin
        Seed(); SetTag(); O.SetRange(Id, 2, 4); R.FilterGroup(1); O.CopyFilter(Id, R.Id); R.FilterGroup(0); exit(Ids());
    end;

    procedure UnfilteredCopyFilter(): Integer
    var O: Record "LT G1 Subscribed"; R: Record "LT G1 Plain";
    begin
        Seed(); SetTag(); R.FilterGroup(1); O.CopyFilter(Tag, R.Tag); R.FilterGroup(0); exit(Ids());
    end;

    local procedure View(var A: Record "LT G1 Plain")
    begin
        Seed(); A.FilterGroup(1); A.SetView('where(Id=filter(2..4))'); A.FilterGroup(0);
    end;

    procedure ViewThenOtherSetRange(): Integer
    var A: Record "LT G1 Plain"; B: Record "LT G1 Plain";
    begin
        View(A); B.FilterGroup(1); B.SetRange(Tag, 1); B.FilterGroup(0); exit(Ids() * 10 + B.Count());
    end;

    procedure ViewThenOtherSetFilter(): Integer
    var A: Record "LT G1 Plain"; B: Record "LT G1 Plain";
    begin
        View(A); B.FilterGroup(1); B.SetFilter(Tag, '%1', 1); B.FilterGroup(0); exit(Ids() * 10 + B.Count());
    end;

    procedure ViewThenOtherTakesBack(): Integer
    var A: Record "LT G1 Plain"; B: Record "LT G1 Plain";
    begin
        View(A); B.FilterGroup(1); B.SetRange(Id); B.FilterGroup(0); exit(Ids() * 10 + A.Count());
    end;

    procedure ViewThenOtherRefSetRange(): Integer
    var A: Record "LT G1 Plain"; RR: RecordRef; F: FieldRef;
    begin
        View(A); RR.Open(Database::"LT G1 Plain"); RR.FilterGroup(1); F := RR.Field(2); F.SetRange(1); RR.FilterGroup(0);
        exit(Ids() * 10 + RR.Count());
    end;

    procedure ViewCopiedThenTakenBack(): Integer
    var A: Record "LT G1 Plain"; B: Record "LT G1 Plain"; C: Record "LT G1 Plain";
    begin
        View(A); C.Copy(A); A.FilterGroup(1); A.SetRange(Id); A.FilterGroup(0);
        B.FilterGroup(1); B.SetRange(Tag, 1); B.FilterGroup(0); exit(Ids() * 10 + A.Count());
    end;

    procedure ViewOfTwoThenOtherTakesOneBack(): Integer
    var A: Record "LT G1 Plain"; B: Record "LT G1 Plain";
    begin
        Seed(); A.FilterGroup(1); A.SetView('where(Id=filter(2..4),Tag=const(1))'); A.FilterGroup(0);
        B.FilterGroup(1); B.SetRange(Tag); B.FilterGroup(0); exit(Ids() * 10 + B.Count());
    end;

    procedure TruncateUnderOneInteger(): Integer
    var R: Record "LT G1 Plain";
    begin
        Seed(); SetTag(); R.Truncate(); exit(Left());
    end;

    procedure TruncateUnderOneIntegerView(): Integer
    var A: Record "LT G1 Plain"; R: Record "LT G1 Plain";
    begin
        Seed(); A.FilterGroup(1); A.SetView('where(Tag=filter(1))'); A.FilterGroup(0); R.Truncate(); exit(Left());
    end;

    procedure TruncateUnderAnIntegerList(): Integer
    var A: Record "LT G1 Plain"; R: Record "LT G1 Plain";
    begin
        Seed(); A.FilterGroup(1); A.SetFilter(Tag, '1|5'); A.FilterGroup(0); R.Truncate(); exit(Left());
    end;

    local procedure Left() N: Integer
    var R: Record "LT G1 Plain"; I: Integer;
    begin
        for I := 1 to 4 do if R.Get(I) then N := N * 10 + I;
    end;
}
"#;

fn in_other(proc_name: &str) -> i32 {
    let mut b = Built::from_source(OTHER);
    int(b.run_in("G", proc_name))
}

/// `proc_name` answers `want`, and the run is flagged (assumption `group-one-set-every-call` or one of the older rules).
fn flagged_in_other(proc_name: &str, want: i32) {
    al_builtins::assumptions::clear_hits();
    assert_eq!(in_other(proc_name), want, "{proc_name}");
    assert!(!al_builtins::assumptions::take_hits().is_empty(), "{proc_name}");
}

// The view leaves rows 2 to 4 (field Id); the other variable filters Tag = 1, which leaves rows 1 and 3 on its own.
#[test]
fn a_filter_of_another_variable_joins_a_set_of_views() {
    for (p, want) in [
        ("ViewThenOtherSetRange", 31),    // cells O_View_SRother_*
        ("ViewThenOtherSetFilter", 31),   // cells O_View_SFother_*
        ("ViewThenOtherRefSetRange", 31), // cell T_RefSRother
        // The view has a filter on Id and on Tag; SetRange(Tag) takes back that one only.
        ("ViewOfTwoThenOtherTakesOneBack", 2343), // cell T_RecRemove
    ] {
        flagged_in_other(p, want);
    }
}

// Truncate deletes the rows of a set on a stored Integer field, rows 1 and 3, whatever the filter's form (cells T_Range_B,
// T_View_B, X_IntList_B).
#[test]
fn truncate_of_another_variable_deletes_the_rows_of_an_integer_set() {
    flagged_in_other("TruncateUnderOneInteger", 24);
    flagged_in_other("TruncateUnderOneIntegerView", 24);
    flagged_in_other("TruncateUnderAnIntegerList", 24);
}

// SetRange(Field) that takes back the last filter of a set only views made keeps the runner's old answer: every variable
// has its own filters again, and the run has no mark.
#[test]
fn a_filter_taken_back_ends_a_set_of_views() {
    for (p, want) in [("ViewThenOtherTakesBack", 12343), ("ViewCopiedThenTakenBack", 132)] {
        al_builtins::assumptions::clear_hits();
        assert_eq!(in_other(p), want, "{p}");
        assert_eq!(al_builtins::assumptions::take_hits(), [], "{p}");
    }
}

// Issue 12500, second cells: every call that sets a filter in filter group 1 writes the table's one set, whichever variable
// it is. Rows 1 to 4; the set Tag = 1 leaves 1 and 3; a third variable reads.
#[test]
fn a_view_or_a_copied_filter_in_group_1_writes_the_table_s_set() {
    for (p, want) in [
        ("HolderSetView", 31),          // cell C6HolderSetView; the holder counts one row too
        ("HolderEmptyView", 132),       // SetView('') changes nothing
        ("HolderSetRecFilter", 3),      // cell C6HolderSetRecFilter
        ("ReaderSetView", 3),           // the same by a variable that does not hold the set
        ("NoSetSetView", 234),          // cell C6NoSetSetView
        ("NoSetSetRecFilter", 2),       // cell C6NoSetSetRecFilter
        ("NoSetRefSetView", 234),       // cell C6NoSetRefSetView
        ("NoSetCopyFilter", 234),       // cell C5NoSetSame
        ("HolderCopyFilter", 3),        // cell C5HolderTarget
        ("ReaderCopyFilter", 3),        // cell C5SameTable
        ("UnfilteredCopyFilter", 1234), // cell C5SetFieldFromUnfiltered
    ] {
        flagged_in_other(p, want);
    }
}

#[test]
fn a_reader_with_no_filter_of_its_own_reads_the_shared_filter_for_the_measured_calls() {
    // corpus:"REC FG1 Other Variable"/Fresh1, corpus:"REC FG1 Other Variable"/Group1_OtherVariable_CountGetDeleteAll: two rows of four, by Count and by a FindSet loop.
    let mut b = Built::from_source(OTHER);
    assert_eq!(int(b.run_in("G", "Control")), 22);
}

#[test]
fn a_reader_with_a_filter_or_view_of_its_own_reads_the_set_too() {
    // Issue 12500, cells Group2, Marks (no row is marked), Ascending and SetCurrentKey.
    for (p, want) in [
        ("GroupTwoFilter", 2),
        ("MarkedOnly", 0),
        ("Descending", 3),
        ("OtherKey", 2),
    ] {
        flagged_in_other(p, want);
    }
}

#[test]
fn a_reader_in_another_current_filter_group_reads_the_set() {
    // Issue 12500, cell Group2.
    flagged_in_other("ReadInGroupTwo", 2);
}

#[test]
fn a_shared_write_with_run_trigger_is_served() {
    // Corpus PR 2583: the writes with their trigger argument.
    for (p, want) in [("DeleteAllTrue", 0), ("InsertTrue", 0), ("ModifyAllTrue", 0)] {
        assert_eq!(in_other(p), want, "{p}");
    }
}

#[test]
fn a_reader_s_own_group0_filter_applies_on_top_of_the_set() {
    // Corpus PR 2583: the reader's own filters in group 0.
    for (p, want) in [
        ("GroupZeroFilter", 2),
        ("FilterBeforeTheSet", 2),
        ("GroupZeroFilterDeleteAll", 0),
    ] {
        assert_eq!(in_other(p), want, "{p}");
    }
}

#[test]
fn a_shared_write_on_a_table_with_an_event_subscriber_is_served() {
    // Corpus PR 2583: the subscriber's Rec sees the set.
    assert_eq!(in_other("DeleteAllSubscribed"), 0);
}

#[test]
fn a_shared_read_with_other_arguments_reads_the_set() {
    // Issue 12500, cells NextStep and FindSetUpdate: one step is left in the set after its first row.
    flagged_in_other("NextTwo", 1);
    flagged_in_other("FindSetForUpdate", 1);
}

#[test]
fn a_shared_filter_on_the_one_integer_primary_key_is_served() {
    // Corpus PR 2583.
    assert_eq!(in_other("KeyFieldFilter"), 1);
}

#[test]
fn every_setter_and_reader_kind_shares_the_set() {
    // Corpus PR 2583: Record, temporary Record and RecordRef, each as setter and reader.
    for (p, want) in [
        ("TemporarySetterDeleteAll", 0),
        ("TemporarySetterRecordRefCount", 2),
        ("RecordRefSetterDeleteAll", 0),
    ] {
        assert_eq!(in_other(p), want, "{p}");
    }
}

#[test]
fn an_insert_on_a_temporary_record_is_served() {
    // Issue 12500, cell T_Insert.
    flagged_in_other("RecordRefSetterTemporaryCount", 1);
}

#[test]
fn next_reads_the_set_made_after_the_find_set() {
    // Issue 12500, cell C4BeforeFindSet: from row 1 to row 3, the next one of the set.
    flagged_in_other("SetInsideFindSetLoop", 3);
}

// Issue 12500, cells RRMeta and RRMisc: a RecordRef metadata call answers the same under a set of another filter form
// (SetFilter('>=3')).
#[test]
fn a_record_ref_metadata_call_answers_under_another_filter_form() {
    // One fresh session per call: each call is the first RecordRef call after the filter is set.
    for proc_name in [
        "RefNumber",
        "RefName",
        "RefCaption",
        "RefFieldCount",
        "RefFieldExist",
        "RefKeyCount",
        "RefIsTemporary",
    ] {
        let mut plain = Built::from_source(SRC);
        plain.run_in("C", "Seed").unwrap();
        let want = al_testkit::text(plain.run_in("C", proc_name));
        let mut b = Built::from_source(SRC);
        b.run_in("C", "Seed").unwrap();
        b.run_in("C", "SetGlobal").unwrap();
        assert_eq!(al_testkit::text(b.run_in("C", proc_name)), want, "{proc_name}");
    }
}

// Corpus pull request 1525, recordref-fieldref/RecordRefMetadataGlobalFilter.al (assumption `recordref-metadata-global-filter`):
// a RecordRef answers its metadata and reads on a table whose filter group 1 a Record variable set, and the run is flagged.
#[test]
fn a_record_ref_answers_the_measured_metadata_calls_flagged_while_a_record_s_global_filter_stands() {
    let mut b = Built::from_source(OTHER);
    al_builtins::assumptions::clear_hits();
    let v = b.run_in("G", "RefMetadata");
    assert_eq!(al_testkit::text(v), "LT G1 Plain 2 Yes 2");
    assert!(!al_builtins::assumptions::take_hits().is_empty());
}

// Issue 12500, cells RRMeta, RRMisc and Group2: whichever variable set the filter, and in whichever group the RecordRef stands.
#[test]
fn a_record_ref_metadata_call_answers_for_every_setter_and_group() {
    for (p, want) in [
        ("RefFieldExistOtherNumber", "Yes"),
        ("RefMetadataTemporarySetter", "LT G1 Plain"),
        ("RefMetadataRecordRefSetter", "LT G1 Plain"),
        ("RefMetadataInGroupTwo", "LT G1 Plain"),
    ] {
        let mut b = Built::from_source(OTHER);
        assert_eq!(al_testkit::text(b.run_in("G", p)), want, "{p}");
    }
    Built::from_source(OTHER).run_in("G", "RefCurrentCompany").unwrap();
}

/// A record that set a filter in group 1 on a FlowField, handed by value. Rows 1 to 4; the parent of rows 1 and 3 has Tag 1.
const FLOW_SET: &str = r#"
table 70970 "LT G1 Parent"
{
    fields { field(1; Id; Integer) { } field(2; Tag; Integer) { } }
    keys { key(PK; Id) { } }
}
table 70971 "LT G1 Child"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Par; Integer) { }
        field(3; ParTag; Integer) { FieldClass = FlowField; CalcFormula = lookup("LT G1 Parent".Tag where(Id = field(Par))); }
        field(4; HasPar; Boolean) { FieldClass = FlowField; CalcFormula = exist("LT G1 Parent" where(Id = field(Par), Tag = const(1))); }
    }
    keys { key(PK; Id) { } }
}
codeunit 70972 G
{
    local procedure Seed()
    var P: Record "LT G1 Parent"; C: Record "LT G1 Child"; I: Integer;
    begin
        for I := 1 to 4 do begin
            P.Id := I; P.Tag := I mod 2; P.Insert();
            C.Id := I; C.Par := I; C.Insert();
        end;
    end;

    local procedure Rows(): Integer
    var C: Record "LT G1 Child";
    begin
        exit(C.Count());
    end;

    local procedure Reads(X: Record "LT G1 Child"): Integer
    begin
        exit(X.Count());
    end;

    local procedure Adds(X: Record "LT G1 Child"): Integer
    begin
        X.FilterGroup(1); X.SetRange(Id, 2, 4); X.FilterGroup(0);
        exit(X.Count());
    end;

    local procedure TakesBack(X: Record "LT G1 Child"): Integer
    begin
        X.FilterGroup(1); X.SetRange(ParTag); X.FilterGroup(0);
        exit(X.Count());
    end;

    local procedure RefReads(X: Record "LT G1 Child"): Integer
    var RR: RecordRef;
    begin
        RR.GetTable(X);
        exit(RR.Count());
    end;

    procedure LookupReads(): Integer
    var A: Record "LT G1 Child"; N: Integer;
    begin
        Seed(); A.FilterGroup(1); A.SetRange(ParTag, 1); A.FilterGroup(0);
        N := Reads(A); exit(N * 10 + Rows());
    end;

    procedure LookupAdds(): Integer
    var A: Record "LT G1 Child"; N: Integer;
    begin
        Seed(); A.FilterGroup(1); A.SetRange(ParTag, 1); A.FilterGroup(0);
        N := Adds(A); exit(N * 10 + Rows());
    end;

    procedure LookupTakesBack(): Integer
    var A: Record "LT G1 Child"; N: Integer;
    begin
        Seed(); A.FilterGroup(1); A.SetRange(ParTag, 1); A.FilterGroup(0);
        N := TakesBack(A); exit(N * 10 + Rows());
    end;

    procedure LookupRefReads(): Integer
    var A: Record "LT G1 Child"; N: Integer;
    begin
        Seed(); A.FilterGroup(1); A.SetRange(ParTag, 1); A.FilterGroup(0);
        N := RefReads(A); exit(N * 10 + Rows());
    end;

    procedure ExistReads(): Integer
    var A: Record "LT G1 Child";
    begin
        Seed(); A.FilterGroup(1); A.SetRange(HasPar, true); A.FilterGroup(0);
        exit(Reads(A));
    end;
}
"#;

// Issue 12500, cells C8Callee, C8CalleeGroup1Add, C8CalleeTakeBack and C8GetTable under the lookup set: the callee's record
// and a third variable read the table's one set. Cell W_V_FExist: the holder of a set on an Exist FlowField, by value.
#[test]
fn the_holder_of_a_lookup_set_handed_by_value_keeps_the_table_s_set() {
    for (p, want) in [
        ("LookupReads", 22),
        ("LookupAdds", 11),
        ("LookupTakesBack", 44),
        ("LookupRefReads", 22),
        ("ExistReads", 2),
    ] {
        al_builtins::assumptions::clear_hits();
        let mut b = Built::from_source(FLOW_SET);
        assert_eq!(int(b.run_in("G", p)), want, "{p}");
        assert!(!al_builtins::assumptions::take_hits().is_empty(), "{p}");
    }
}

const TRIGGERED_VIEW: &str = r#"
table 50190 "LT G1 Triggered" { fields { field(1; Id; Integer) { } field(2; Tag; Integer) { } } keys { key(PK; Id) { } } }
codeunit 50191 "LT G1 Trigger Setup"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId <> Database::"LT G1 Triggered" then exit;
        OnDatabaseModify := true;
        OnDatabaseDelete := true;
    end;
}
codeunit 50192 G
{
    local procedure View()
    var A: Record "LT G1 Triggered"; I: Integer;
    begin
        for I := 1 to 4 do begin A.Id := I; A.Insert(); end;
        A.FilterGroup(1); A.SetView('where(Id=filter(2..3))'); A.FilterGroup(0);
    end;

    procedure Deletes() N: Integer
    var B: Record "LT G1 Triggered"; I: Integer;
    begin
        View(); B.DeleteAll(); B.DeleteAll();
        for I := 1 to 4 do if B.Get(I) then N := N * 10 + I;
    end;

    procedure NoRows(): Integer
    var A: Record "LT G1 Triggered"; B: Record "LT G1 Triggered";
    begin
        A.FilterGroup(1); A.SetView('where(Id=filter(2..3))'); A.FilterGroup(0);
        B.DeleteAll(); B.ModifyAll(Tag, 1);
        exit(1);
    end;

    procedure Modifies() N: Integer
    var B: Record "LT G1 Triggered"; I: Integer;
    begin
        View(); B.ModifyAll(Tag, 1); B.ModifyAll(Tag, 2);
        for I := 1 to 4 do begin B.Get(I); N := N * 10 + B.Tag; end;
    end;
}
"#;

// A set only views made: the first and every later DeleteAll and ModifyAll of another variable write its rows only, with the
// table's global database trigger on too.
#[test]
fn delete_all_and_modify_all_read_a_set_of_views_with_the_database_trigger_on() {
    for (p, want) in [("Deletes", 14), ("Modifies", 220)] {
        al_builtins::assumptions::clear_hits();
        let mut b = Built::from_source(TRIGGERED_VIEW);
        assert_eq!(int(b.run_in("G", p)), want, "{p}");
        assert!(!al_builtins::assumptions::take_hits().is_empty(), "{p}");
    }
}

// A table with no row has nothing for the set to filter: the delete and the modify are not marked.
#[test]
fn delete_all_under_a_set_of_views_on_a_table_with_no_row_is_not_marked() {
    al_builtins::assumptions::clear_hits();
    let mut b = Built::from_source(TRIGGERED_VIEW);
    assert_eq!(int(b.run_in("G", "NoRows")), 1);
    assert!(al_builtins::assumptions::take_hits().is_empty());
}

// Issue 12500, cell C9RefRecordId.
#[test]
fn a_record_ref_record_id_after_a_read_is_the_first_row_of_the_set() {
    let mut b = Built::from_source(OTHER);
    let id = al_testkit::text(b.run_in("G", "RefRecordIdAfterFindFirst"));
    assert_eq!(id, "LT G1 Plain: 1");
}
