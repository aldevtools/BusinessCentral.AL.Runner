//! `ClearAll()` of a store codeunit that holds itself (`Session::self_tree_as_measured`, assumption
//! clear-all-self-holding-tree, open corpus PR 1672): the refusals of references the probe does not measure. Each
//! refused routine has a twin the probe measures, which runs, so the refusal comes from the one fact that differs.

use crate::clear_shared_codeunit::{assert_refused, run_cell};

// "CSH Self Store", "CSH Self Sess A" and the Subtype Normal owner of ClearSharedCodeunitSelfHold.al (:33-72, :74-116,
// "CSH Self Owner"), cut down.
const SOURCE: &str = "
codeunit 50950 SfStore { var Value: Integer; Myself: Codeunit SfStore;
    procedure Init(ThisIn: Codeunit SfStore) begin Myself := ThisIn; end;
    procedure SetValue(NewValue: Integer) begin Value := NewValue; end;
    procedure GetValue(): Integer begin exit(Value); end;
    procedure SetViaMyself(NewValue: Integer) begin Myself.SetValue(NewValue); end;
    procedure GetViaMyself(): Integer begin exit(Myself.GetValue()); end; }
codeunit 50951 SfSess { SingleInstance = true; var Sale: Codeunit SfStore;
    procedure Reset() begin Clear(Sale); end;
    procedure GetSale(var S: Codeunit SfStore) begin S := Sale; end; }
codeunit 50952 SfOwner { Subtype = Normal; var S: Codeunit SfStore;
    procedure SelfOnly(): Text begin S.Init(S); S.SetValue(42); ClearAll(); exit(Format(S.GetValue())); end;
    procedure VariantLocal(): Text var V: Variant;
    begin S.Init(S); V := S; S.SetValue(42); ClearAll(); exit(Format(S.GetValue())); end;
    procedure NoInitRead(): Text var Sess: Codeunit SfSess;
    begin Sess.Reset(); Sess.GetSale(S); S.SetValue(42); S.GetViaMyself(); ClearAll(); exit(Format(S.GetValue())); end;
    procedure NoInitWritten(): Text var Sess: Codeunit SfSess;
    begin Sess.Reset(); Sess.GetSale(S); S.SetValue(42); S.SetViaMyself(9); ClearAll(); exit(Format(S.GetViaMyself())); end; }
codeunit 50953 T {
    procedure SelfOnly(): Text var O: Codeunit SfOwner; begin exit(O.SelfOnly()); end;
    procedure VariantLocal(): Text var O: Codeunit SfOwner; begin exit(O.VariantLocal()); end;
    procedure NoInitRead(): Text var O: Codeunit SfOwner; begin exit(O.NoInitRead()); end;
    procedure NoInitWritten(): Text var O: Codeunit SfOwner; begin exit(O.NoInitWritten()); end;
}";

const WHY: &str = "a variable or a pair of owner and holder the corpus does not measure holds the instance";

// PlainOwner_NoHolder_ClearAll (ClearSharedCodeunitSelfHold.al:718) runs. A Variant local as the one other holder goes to
// the walk (`walk.rs`): the self link is kept (ClearSharedCodeunitTreeIface.al :244, "Store links (myself, back) ... still
// point at the same store") and a Variant local reads the store reset in place (ClearSharedCodeunitOwnerSlotsCLX.al
// PlainCLX_VariantLocal_Written :868), a flagged pass.
#[test]
fn a_variant_local_holding_the_store_is_served_by_the_walk() {
    assert_eq!(run_cell(SOURCE, "SelfOnly", vec![]).0, "0");
    assert_eq!(run_cell(SOURCE, "VariantLocal", vec![]).0, "0");
}

// The second instance a read through the unassigned self link made, at 0 (SelfSess_NoInit_ClearAll :259), runs; written
// before the ClearAll, no cell measures it.
#[test]
fn a_written_second_instance_of_the_store_refuses() {
    assert_eq!(run_cell(SOURCE, "NoInitRead", vec![]).0, "0");
    assert_refused("NoInitWritten", &run_cell(SOURCE, "NoInitWritten", vec![]).0, WHY);
}
