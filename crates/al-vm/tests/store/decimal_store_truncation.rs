//! The SQL `decimal(38,20)` column behind a Decimal field of a database table cuts a value toward zero after 20 decimals,
//! while the record that was written keeps its own value. Assumption `decimal-column-cuts-twenty-places` (corpus pull request
//! 1427, RcAGetFind.al:749-842 there, not in the pinned corpus): every stored Decimal field, for every writer and every filter
//! read of AL code. "DS Row" holds its Decimal field in a plain key, "DS Decimal Key" in its primary key, "DS Plain" in no key.

use al_builtins::assumptions::{Assumption, clear_hits, take_hits};
use al_builtins::native::Signal;
use al_testkit::{int, text};

const TRANSFER: &str = r#"
table 69964 "DS Source" { fields { field(1; Id; Integer) { } field(2; Amt; Decimal) { } } keys { key(PK; Id) { } key(ByAmt; Amt) { } } }
table 69965 "DS Target"
{
    fields { field(1; Dc; Decimal) { } field(2; Id; Integer) { } field(3; Nk; Decimal) { } }
    keys { key(PK; Dc, Id) { } }
}
codeunit 69966 T
{
    procedure Copy()
    var S: Record "DS Source"; D: Record "DS Target"; DT: DataTransfer;
    begin
        S.Id := 1; S.Insert();
        DT.SetTables(Database::"DS Source", Database::"DS Target");
        DT.AddFieldValue(S.FieldNo(Id), D.FieldNo(Id));
        DT.AddConstantValue(0.0000000000123456789199999999, D.FieldNo(Dc));
        DT.AddConstantValue(0.0000000000123456789199999999, D.FieldNo(Nk));
        DT.CopyRows();
    end;

    procedure CopyFiltered(): Integer
    var S: Record "DS Source"; D: Record "DS Target"; DT: DataTransfer;
    begin
        S.Id := 1; S.Amt := 0.0000000000123456789199999999; S.Insert();
        DT.SetTables(Database::"DS Source", Database::"DS Target");
        DT.AddFieldValue(S.FieldNo(Id), D.FieldNo(Id));
        DT.AddSourceFilter(S.FieldNo(Amt), '=%1', 0.0000000000123456789199999999);
        DT.CopyRows();
        exit(D.Count());
    end;

    procedure Walk(): Integer
    var D: Record "DS Target"; Steps: Integer;
    begin
        D.FindSet();
        repeat
            Steps += 1;
        until (D.Next() = 0) or (Steps = 3);
        exit(Steps);
    end;
}
"#;

const SRC: &str = r#"
table 69960 "DS Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { }
    }
    keys { key(PK; Id) { } key(ByAmount; Amount) { } }
}
table 69961 "DS Decimal Key"
{
    fields
    {
        field(1; Amount; Decimal) { }
    }
    keys { key(PK; Amount) { } }
}
table 69963 "DS Plain"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { }
    }
    keys { key(PK; Id) { } }
}
table 69967 "DS Unique"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { }
        field(3; Info; Integer) { }
    }
    keys { key(PK; Id) { } key(ByAmount; Amount) { Unique = true; } }
}
codeunit 69962 C
{
    procedure ModifyOwnRowOfAUniqueKey(): Text
    var R: Record "DS Unique";
    begin
        R.Id := 1; R.Amount := 0.0000000000123456789199999999; R.Insert();
        R.Info := 1;
        exit(Format(R.Modify()));
    end;

    procedure InsertThenGet(): Text
    var R: Record "DS Row"; G: Record "DS Row"; s: Text;
    begin
        R.Id := 1; R.Amount := 1000 / 3600000; R.Insert();
        G.Get(1);
        s := Format(G.Amount = 0.00027777777777777777);
        s += ',' + Format(R.Amount = 1000 / 3600000);
        s += ',' + Format(R.Amount = G.Amount);
        R.Id := 2; R.Amount := -1000 / 3600000; R.Insert();
        G.Get(2);
        s += ',' + Format(G.Amount = -0.00027777777777777777);
        R.Id := 3; R.Amount := 0.000000000000000000019; R.Insert();
        G.Get(3);
        s += ',' + Format(G.Amount = 0.00000000000000000001);
        R.Id := 4; R.Amount := 0.00012345678901234567891; R.Insert();
        G.Get(4);
        s += ',' + Format(G.Amount = 0.00012345678901234567);
        exit(s);
    end;

    procedure ModifyThenGet(): Text
    var R: Record "DS Row"; G: Record "DS Row";
    begin
        R.Id := 1; R.Insert();
        R.Amount := 1000 / 3600000; R.Modify();
        G.Get(1);
        exit(Format(G.Amount = 0.00027777777777777777));
    end;

    procedure FilterCounts(): Text
    var R: Record "DS Row"; Full: Decimal; Cut: Decimal; s: Text;
    begin
        Full := 1000 / 3600000; Cut := 0.00027777777777777777;
        R.Id := 1; R.Amount := Full; R.Insert();
        R.SetRange(Amount, Full); s := Format(R.Count());
        R.SetRange(Amount, Cut); s += Format(R.Count());
        R.SetFilter(Amount, '<%1', Full); s += Format(R.Count());
        R.SetFilter(Amount, '>%1', Cut); s += Format(R.Count());
        R.SetRange(Amount, Cut, Full); s += Format(R.Count());
        exit(s);
    end;

    procedure FindThroughCutFilter(): Text
    var R: Record "DS Row"; s: Text;
    begin
        R.Id := 1; R.Amount := 1000 / 3600000; R.Insert();
        R.SetRange(Amount, 1000 / 3600000);
        s := Format(R.FindSet()) + Format(R.FindLast()) + Format(R.IsEmpty());
        R.DeleteAll();
        R.Reset();
        exit(s + Format(R.IsEmpty()));
    end;

    procedure DecimalKeyFilter(): Text
    var R: Record "DS Decimal Key"; s: Text;
    begin
        R.Amount := 1000 / 3600000; R.Insert();
        R.SetRange(Amount, 1000 / 3600000);
        s := Format(R.Count()) + Format(R.IsEmpty()) + Format(R.FindFirst()) + Format(R.FindSet());
        R.SetFilter(Amount, '>=%1', 1000 / 3600000);
        exit(s + Format(R.FindFirst()));
    end;

    procedure FindFirstThroughCutFilter(): Text
    var R: Record "DS Row";
    begin
        R.Id := 1; R.Amount := 1000 / 3600000; R.Insert();
        R.SetRange(Amount, 1000 / 3600000);
        exit(Format(R.FindFirst()));
    end;

    procedure NoKeyFieldHoldsTwenty(): Text
    var R: Record "DS Plain"; G: Record "DS Plain";
    begin
        R.Id := 1; R.Amount := 0.0000000000123456789199999999; R.Insert();
        G.Get(1);
        exit(Format(G.Amount = 0.00000000001234567891));
    end;

    procedure DecimalKeyKeepsValue(): Text
    var R: Record "DS Decimal Key";
    begin
        R.Amount := 1000 / 3600000; R.Insert();
        exit(Format(R.Get(1000 / 3600000)));
    end;
}
"#;

fn run(routine: &str) -> Result<al_builtins::value::Value, Signal> {
    al_testkit::run_in(SRC, "C", routine)
}

// RcAGetFind.al:749-778 (open corpus PR 1427): 1000/3600000 reads back as 0.00027777777777777777, -1000/3600000 as -0.00027777777777777777,
// 0.000000000000000000019 as 0.00000000000000000001, 0.00012345678901234567891 as 0.00012345678901234567; the record that
// was inserted keeps its own value.
#[test]
fn insert_cuts_a_decimal_to_twenty_places() {
    clear_hits();
    assert_eq!(text(run("InsertThenGet")), "Yes,Yes,No,Yes,Yes,Yes");
    assert!(take_hits().contains(&Assumption::DecimalColumnCutsTwentyPlaces));
}

// RcAGetFind.al:780-799 (open corpus PR 1427).
#[test]
fn modify_cuts_a_decimal_to_twenty_places() {
    clear_hits();
    assert_eq!(text(run("ModifyThenGet")), "Yes");
    assert!(take_hits().contains(&Assumption::DecimalColumnCutsTwentyPlaces));
}

// corpus-pr2547:"Dec Key Unique Tests"/AfterInsert_MarkPositionModifyDelete: the row a Modify rewrites is not its own duplicate, although
// the variable holds more decimals than the row.
#[test]
fn modify_of_a_row_with_a_long_unique_value_is_no_duplicate() {
    assert_eq!(text(run("ModifyOwnRowOfAUniqueKey")), "Yes");
}

// RcAGetFind.al:801-842 (open corpus PR 1427): equal_full 1, equal_cut 1, less_full 0, greater_cut 0, range_cut_full 1.
#[test]
fn count_compares_filter_values_cut() {
    assert_eq!(text(run("FilterCounts")), "11001");
}

// corpus-pr2547:"Dec Key Plain Key Tests"/Read_SetRange_28Decimals: every statement compares the filter value cut and sees the row.
#[test]
fn a_plain_key_field_compares_the_filter_cut_in_every_statement() {
    clear_hits();
    assert_eq!(text(run("FindThroughCutFilter")), "YesYesNoYes");
    assert!(take_hits().contains(&Assumption::DecimalColumnCutsTwentyPlaces));
}

// corpus-pr2547:"Dec Key PK Tests"/Read_SetRange_28Decimals: one value on the whole primary key is compared cut by a set statement and as
// given by a statement that fetches rows; every other filter form is compared cut.
#[test]
fn one_value_on_the_whole_primary_key_fetches_nothing() {
    clear_hits();
    assert_eq!(text(run("DecimalKeyFilter")), "1NoNoNoYes");
    assert!(take_hits().contains(&Assumption::DecimalColumnCutsTwentyPlaces));
}

// DataTransfer stored the long constant uncut while Next starts from the cut key, so a walk found the same row again and never ended
// (assumption `decimal-column-cuts-twenty-places`, DataTransfer constants). The walk stops at three steps.
#[test]
fn a_walk_over_rows_data_transfer_wrote_ends() {
    let mut b = al_testkit::Built::from_source(TRANSFER);
    b.session.set_install_scope(true);
    b.run_in("T", "Copy").unwrap();
    b.session.set_install_scope(false);
    assert_eq!(int(b.run_in("T", "Walk")), 1);
}

// The DataTransfer cell table in the description of corpus PR 2981, CopyRows_SourceFilter_SecondaryKey: a source filter `=%1` with
// 28 decimals on a field alone in a secondary key without properties copies the row written from that value.
#[test]
fn a_long_data_transfer_filter_on_a_plain_key_field_copies_the_row() {
    let mut b = al_testkit::Built::from_source(TRANSFER);
    b.session.set_install_scope(true);
    assert_eq!(int(b.run_in("T", "CopyFiltered")), 1);
}

// RcAGetFind.al Record_SetFilter_HighScaleDecimal_UsesStoredPrecision: FindFirst reads the filter value cut as Count does.
#[test]
fn find_first_compares_filter_values_cut() {
    clear_hits();
    assert_eq!(text(run("FindFirstThroughCutFilter")), "Yes");
    assert!(take_hits().contains(&Assumption::DecimalColumnCutsTwentyPlaces));
}

// corpus PR 2655 DecimalKeyCutStoredValue.al:39-66 (`Insert_EveryColumnKeyOrNotHoldsTwentyDecimals`, column `NoKey`): the inserted
// 0.0000000000123456789199999999 reads back as 0.00000000001234567891 from a field no key holds.
#[test]
fn a_field_no_key_holds_is_cut_too() {
    clear_hits();
    assert_eq!(text(run("NoKeyFieldHoldsTwenty")), "Yes");
    assert!(take_hits().contains(&Assumption::DecimalColumnCutsTwentyPlaces));
}

// RcAGetFind.al Record_Get_HighScaleDecimalKey_UsesStoredPrecision: a Decimal primary key is stored cut and looked up cut.
#[test]
fn decimal_primary_key_serves_insert_and_get() {
    clear_hits();
    assert_eq!(text(run("DecimalKeyKeepsValue")), "Yes");
    assert!(take_hits().contains(&Assumption::DecimalColumnCutsTwentyPlaces));
}
