//! The text `ClearAll()` refuses with when a global codeunit instance holds temporary rows in a shape the corpus does not
//! pin (`Session::temp_rows_refusal`, al-runner issue 9901): after the common text it names the owner and its kind, the
//! global, the store it holds, each temporary table with rows (by name) and its row count, and why the cell is not
//! measured. The bound store goes through the same text (`clear_all_bound_globals`). A diagnostic only (ADR-009): which
//! shapes refuse does not change.

use crate::clear_shared_codeunit::run_cell;

const SOURCE: &str = "
table 51960 TwRow { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
table 51961 TwAux { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
codeunit 51962 TwPub { [IntegrationEvent(false, false)] procedure OnPing() begin end; }
codeunit 51963 TwOnly { EventSubscriberInstance = Manual; var TempRow: Record TwRow temporary; Lbl: Label 'x', Locked = true;
    procedure Fill() begin TempRow.No := 1; TempRow.Insert(); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::TwPub, 'OnPing', '', false, false)]
    local procedure OnPing() begin end; }
codeunit 51964 TwTwo { var TempRow: Record TwRow temporary; TempAux: Record TwAux temporary; Lbl: Label 'x', Locked = true;
    procedure Fill() begin TempRow.No := 1; TempRow.Insert(); TempRow.No := 2; TempRow.Insert();
        TempAux.No := 1; TempAux.Insert(); end; }
codeunit 51965 TwTableNoOwner { TableNo = TwRow; var Log: Codeunit TwOnly;
    trigger OnRun() begin end;
    procedure Unbound() begin Log.Fill(); ClearAll(); end;
    procedure Bound() begin Log.Fill(); BindSubscription(Log); ClearAll(); end; }
codeunit 51966 TwPlainOwner { var Store: Codeunit TwTwo;
    procedure Run() begin Store.Fill(); ClearAll(); end; }
codeunit 51967 TwArrayOwner { var Stores: array[3] of Codeunit TwOnly;
    procedure Run() begin Stores[1].Fill(); Stores[3].Fill(); ClearAll(); end; }
codeunit 51968 T {
    procedure TableNoUnbound(): Text var O: Codeunit TwTableNoOwner; begin O.Unbound(); exit('ran'); end;
    procedure TableNoBound(): Text var O: Codeunit TwTableNoOwner; begin O.Bound(); exit('ran'); end;
    procedure PlainTwoTables(): Text var O: Codeunit TwPlainOwner; begin O.Run(); exit('ran'); end;
    procedure ArrayElements(): Text var O: Codeunit TwArrayOwner; begin O.Run(); exit('ran'); end; }
";

const COMMON: &str = "refused: ClearAll of a global codeunit variable whose instance holds temporary rows, in a shape the \
                      corpus does not pin: ";

fn refusal(cell: &str) -> String {
    run_cell(SOURCE, cell, vec![]).0
}

// A store with a Label with a property under the owner with a TableNo (the buffer alone runs since corpus
// ClearAllTempStoreOwnerTests.al TableNoTemp_Procedure :60 and TableNoTemp_Bound_Procedure :465), not bound and bound by BindSubscription (the example of issue 9901): one text, from one owner.
#[test]
fn the_refusal_names_the_tableno_owner_its_global_store_table_and_why() {
    let named = "owner \"TwTableNoOwner\" (a TableNo codeunit), global \"Log\" holds \"TwOnly\", temporary table \"TwRow\" \
                 holds 1 row; global \"Lbl\" of \"TwOnly\" is a Label with a property, a kind the corpus does not pin \
                 (depth 0)";
    assert_eq!(refusal("TableNoUnbound"), format!("{COMMON}{named}"));
    assert_eq!(refusal("TableNoBound"), format!("{COMMON}{named}"));
}

// Two tables with rows are named in the order of their names, each with its row count.
#[test]
fn the_refusal_names_each_table_by_name_with_its_rows() {
    let got = refusal("PlainTwoTables");
    let named = "owner \"TwPlainOwner\" (a plain codeunit), global \"Store\" holds \"TwTwo\", temporary table \"TwAux\" \
                 holds 1 row, temporary table \"TwRow\" holds 2 rows; ";
    assert!(got.starts_with(&format!("{COMMON}{named}")), "{got}");
}

// A global array names the store of each element whose table holds rows, with its tables.
#[test]
fn the_refusal_of_an_array_names_the_store_of_each_element_with_rows() {
    let got = refusal("ArrayElements");
    let named = "owner \"TwArrayOwner\" (a plain codeunit), global \"Stores\" holds \"TwOnly\" in element 1, temporary \
                 table \"TwRow\" holds 1 row, \"TwOnly\" in element 3, temporary table \"TwRow\" holds 1 row; ";
    assert!(got.starts_with(&format!("{COMMON}{named}")), "{got}");
}
