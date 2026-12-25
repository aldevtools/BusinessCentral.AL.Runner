//! `ClearAll()` in a plain owner of a store global that another variable shares while no call has made the instance yet, or
//! while a call that wrote nothing made it (al-runner issue 8912). The pinned corpus measures an instance no call made for
//! every store here when its codeunit implements no interface: ClearSharedCodeunit.al ClearAll_GlobalUnusedIface,
//! ClearSharedCodeunitTempRef.al :382, ClearSharedCodeunitOwnerKinds.al :418 and :684, ClearSharedCodeunitPlusUncalled.al,
//! and ClearSharedCodeunitTwoHolders.al (the wrapper, the 2-D store, the register, the price store). The rest is assumption
//! clear-all-store-owners-and-states (open corpus PR 9999, ClearSharedCodeunitInterfaceStores.al): a store that implements
//! an interface, and the instance a call that wrote nothing made, for the store with one more Integer and those four.

use crate::clear_shared_codeunit::{assert_refused, run_cell, run_marked};
use al_builtins::assumptions::Assumption;

const SOURCE: &str = "
table 50940 URow { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
enum 50941 UKind { value(0; None) { } value(1; Beta) { } }
codeunit 50942 UInt { var N: Integer; procedure Set(V: Integer) begin N := V; end; procedure Touch() begin end; }
codeunit 50943 UClb { var Rows: Record URow temporary; Refs: array[2, 3] of RecordRef; Ints: array[3] of Integer;
    procedure Set(V: Integer) begin Ints[1] := V; end; procedure Touch() begin end; }
codeunit 50944 UPlus { var Rows: Record URow temporary; Refs: array[2, 3] of RecordRef; Ints: array[3] of Integer; N: Integer;
    procedure Set(V: Integer) begin N := V; end; procedure Touch() begin end; }
codeunit 50945 UWrap { var Inner: Codeunit UClb; N: Integer; procedure Set(V: Integer) begin N := V; end; procedure Touch() begin end; }
codeunit 50946 UArr { var Rows: array[2] of Record URow temporary; Refs: array[2] of RecordRef; Ints: array[3] of Integer;
    procedure Set(V: Integer) begin Ints[1] := V; end; procedure Touch() begin end; }
codeunit 50947 UTwoDim { var Rows: array[2, 2] of Record URow temporary; Ints: array[2] of Integer;
    procedure Set(V: Integer) begin Ints[1] := V; end; procedure Touch() begin end; }
codeunit 50948 UReg { TableNo = URow;
    var Rows: Record URow temporary; Rec: Record URow; Dec: Decimal; Flag: Boolean; Cd: Code[20]; Nested: Codeunit UInt;
    procedure Set(V: Integer) begin Dec := V; end; procedure Touch() begin end;
    procedure ShareRows(var T: Record URow temporary) begin T.Copy(Rows, true); end; }
codeunit 50949 UPrice { var T1: Record URow temporary; Kind: Enum UKind; Int: Integer; LblC: Label 'store label', Comment = 'c';
    procedure Set(V: Integer) begin Int := V; end; procedure Touch() begin end; }
interface UFace { procedure Set(V: Integer); }
codeunit 50952 UPlusFace implements UFace { var Rows: Record URow temporary; Refs: array[2, 3] of RecordRef;
    Ints: array[3] of Integer; N: Integer; procedure Set(V: Integer) begin N := V; end; }
codeunit 50953 UFaceOwner { var P: Codeunit UPlusFace;
    procedure SharePlus(var Y: Codeunit UPlusFace) begin Y := P; end;
    procedure ClearAllGlobals() begin ClearAll(); end; }
codeunit 50950 UOwner {
    var I: Codeunit UInt; C: Codeunit UClb; P: Codeunit UPlus; W: Codeunit UWrap; A: Codeunit UArr; D: Codeunit UTwoDim;
        R: Codeunit UReg; Pr: Codeunit UPrice;
    procedure ShareInt(var Y: Codeunit UInt) begin Y := I; end;
    procedure ShareClb(var Y: Codeunit UClb) begin Y := C; end;
    procedure SharePlus(var Y: Codeunit UPlus) begin Y := P; end;
    procedure ShareWrap(var Y: Codeunit UWrap) begin Y := W; end;
    procedure ShareArr(var Y: Codeunit UArr) begin Y := A; end;
    procedure ShareTwoDim(var Y: Codeunit UTwoDim) begin Y := D; end;
    procedure SetReg(var Y: Codeunit UReg) begin R := Y; end;
    procedure SharePrice(var Y: Codeunit UPrice) begin Y := Pr; end;
    procedure ClearAllGlobals() begin ClearAll(); end; }
codeunit 50951 T {
    procedure Int(Mode: Integer): Text var O: Codeunit UOwner; Y: Codeunit UInt;
    begin O.ShareInt(Y); if Mode = 1 then Y.Set(3); if Mode = 2 then Y.Touch(); O.ClearAllGlobals(); exit('done'); end;
    procedure Clb(Mode: Integer): Text var O: Codeunit UOwner; Y: Codeunit UClb;
    begin O.ShareClb(Y); if Mode = 1 then Y.Set(3); if Mode = 2 then Y.Touch(); O.ClearAllGlobals(); exit('done'); end;
    procedure Plus(Mode: Integer): Text var O: Codeunit UOwner; Y: Codeunit UPlus;
    begin O.SharePlus(Y); if Mode = 1 then Y.Set(3); if Mode = 2 then Y.Touch(); O.ClearAllGlobals(); exit('done'); end;
    procedure Wrap(Mode: Integer): Text var O: Codeunit UOwner; Y: Codeunit UWrap;
    begin O.ShareWrap(Y); if Mode = 1 then Y.Set(3); if Mode = 2 then Y.Touch(); O.ClearAllGlobals(); exit('done'); end;
    procedure Arr(Mode: Integer): Text var O: Codeunit UOwner; Y: Codeunit UArr;
    begin O.ShareArr(Y); if Mode = 1 then Y.Set(3); if Mode = 2 then Y.Touch(); O.ClearAllGlobals(); exit('done'); end;
    procedure TwoDim(Mode: Integer): Text var O: Codeunit UOwner; Y: Codeunit UTwoDim;
    begin O.ShareTwoDim(Y); if Mode = 1 then Y.Set(3); if Mode = 2 then Y.Touch(); O.ClearAllGlobals(); exit('done'); end;
    procedure Reg(Mode: Integer): Text var O: Codeunit UOwner; Y: Codeunit UReg; T: Record URow temporary;
    begin O.SetReg(Y); if Mode = 4 then Y.ShareRows(T); if Mode = 1 then Y.Set(3); if Mode = 2 then Y.Touch(); O.ClearAllGlobals(); exit('done'); end;
    procedure Price(Mode: Integer): Text var O: Codeunit UOwner; Y: Codeunit UPrice;
    begin O.SharePrice(Y); if Mode = 1 then Y.Set(3); if Mode = 2 then Y.Touch(); O.ClearAllGlobals(); exit('done'); end;
    procedure PlusFace(Mode: Integer): Text var O: Codeunit UFaceOwner; Y: Codeunit UPlusFace; I: Interface UFace;
    begin O.SharePlus(Y); if Mode = 3 then I := Y; O.ClearAllGlobals(); exit('done'); end;
}
";

/// No call on the store before `ClearAll`.
const NONE: i32 = 0;
/// A call that writes a scalar of the store.
const WRITES: i32 = 1;
/// A call that writes nothing.
const WRITES_NOTHING: i32 = 2;
/// A call that only shares the register's table with a record of the test (`Copy(Rows, true)`): no row, no scalar.
const SHARES_ROWS: i32 = 4;
/// No call; an Interface variable shares the store too.
const INTERFACE: i32 = 3;

/// What `name` of [`SOURCE`] gives with argument `mode` and whether it ran a path of `clear-shared-codeunit`
/// ([`run_cell`]).
fn cell(name: &str, mode: i32) -> (String, bool) {
    run_cell(SOURCE, name, vec![al_builtins::value::Value::Integer(mode)])
}

/// [`cell`], and whether it ran a path of `clear-all-store-owners-and-states`.
fn probed(name: &str, mode: i32) -> (String, bool) {
    let args = vec![al_builtins::value::Value::Integer(mode)];
    run_marked(SOURCE, name, args, Assumption::ClearAllStoreOwnersAndStates)
}

/// The stores whose pinned cells include an instance a call that wrote nothing made.
const PINNED_TOUCHED: [&str; 4] = ["Int", "Clb", "Arr", "Plus"];
/// The stores for which only the probe has such an instance.
const PROBED_TOUCHED: [&str; 4] = ["Wrap", "TwoDim", "Reg", "Price"];

// A call made the shared instance (a scalar written, no row), or none did: one instance, by the pinned cells.
#[test]
fn clear_all_of_a_shared_store_a_call_made_or_none_runs() {
    for name in PINNED_TOUCHED.into_iter().chain(PROBED_TOUCHED) {
        for mode in [WRITES, NONE] {
            assert_eq!(cell(name, mode), ("done".to_string(), true), "{name} {mode}");
            assert!(!probed(name, mode).1, "{name} {mode}");
        }
    }
}

// A call that wrote nothing made the shared instance (ClearAll_PlainOwner_*Store_Touched_* of the probe).
#[test]
fn clear_all_of_a_shared_store_a_call_that_wrote_nothing_made() {
    for name in PINNED_TOUCHED {
        assert_eq!(cell(name, WRITES_NOTHING), ("done".to_string(), true), "{name}");
    }
    for name in PROBED_TOUCHED {
        assert_eq!(probed(name, WRITES_NOTHING), ("done".to_string(), true), "{name}");
    }
}

// The store with one more Integer that implements an interface, no call made: ClearAll_PlainOwner_PlusStore_Uncalled_* of
// the probe, whether an Interface variable or a codeunit variable shares it.
#[test]
fn clear_all_of_an_uncalled_store_that_implements_an_interface_is_the_probes() {
    for mode in [NONE, INTERFACE] {
        assert_eq!(probed("PlusFace", mode), ("done".to_string(), true), "{mode}");
        assert!(!cell("PlusFace", mode).1, "{mode}");
    }
}

// The register's table shared with a record of the test through `Copy(Rows, true)`, and no call wrote a row or a scalar:
// every register cell of corpus PR 1564 calls `MarkReg()` first (ClearSharedCodeunitSetterOwner.al
// TableNoRun_VarSetter_SharedNever :437), so this refuses.
#[test]
fn clear_all_of_a_shared_register_whose_table_is_shared_and_no_call_wrote_refuses() {
    let (answer, _) = cell("Reg", SHARES_ROWS);
    assert_refused(
        "Reg",
        &answer,
        "ClearAll of a global variable that reaches a temporary table that another record shares",
    );
}
