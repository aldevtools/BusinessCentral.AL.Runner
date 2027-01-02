//! The reason `ClearAll()` gives when it refuses a store global whose instance another variable shares
//! (`Session::clear_all_in_place`): after the common text, it names the store codeunit, and the global kind, the nesting
//! or the (owner, holding) cell the corpus does not pin, so a reader finds which store blocks a test without a debugger.
//! A diagnostic only (ADR-009): which shapes refuse does not change.

use crate::clear_shared_codeunit::{assert_refused, run_cell};

const SOURCE: &str = "
table 50900 WyRow { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
codeunit 50901 WyByte { var B: Byte; N: Integer;
    procedure Bump() begin N += 1; end;
    procedure Get(): Integer begin exit(N); end; }
codeunit 50902 WyOuter { var Inner: Codeunit WyInner; N: Integer;
    procedure Bump() begin N += 1; end;
    procedure Get(): Integer begin exit(N); end; }
codeunit 50903 WyInner { var F: DateFormula; }
codeunit 50904 WyA { var B: Codeunit WyB; N: Integer;
    procedure Bump() begin N += 1; end;
    procedure Get(): Integer begin exit(N); end; }
codeunit 50905 WyB { var A: Codeunit WyA; T: Text; }
codeunit 50906 WyKinds { var N: Integer; T: Text;
    procedure Bump() begin N += 1; end;
    procedure Get(): Integer begin exit(N); end; }
codeunit 50926 WyTnInner { TableNo = WyRow; var N: Integer; trigger OnRun() begin end; }
codeunit 50907 WyTableNo { TableNo = WyRow; var N: Integer; Inner: Codeunit WyTnInner;
    trigger OnRun() begin end;
    procedure Bump() begin N += 1; end;
    procedure Get(): Integer begin exit(N); end; }
interface WyFace { procedure Get(): Integer; }
codeunit 50908 WyByteLeaf implements WyFace { var B: Byte; N: Integer;
    procedure Get(): Integer begin exit(N); end; }
codeunit 50909 WyFaceStore { var N: Integer; F: Interface WyFace;
    procedure Bump() var L: Codeunit WyByteLeaf; begin F := L; N += 1; end;
    procedure Get(): Integer begin exit(N); end; }
codeunit 50916 WyJson { var N: Integer; J: JsonObject;
    procedure Get(): Integer begin exit(N); end; }
codeunit 50917 WyRef { var N: Integer; R: RecordRef;
    procedure Get(): Integer begin exit(N); end; }
codeunit 50918 WyLabel { var N: Integer; L: Label 'x', Comment = 'c';
    procedure Bump() begin N += 1; end;
    procedure Get(): Integer begin exit(N); end; }
codeunit 50919 WyLocked { var N: Integer; L: Label 'x', Locked = true;
    procedure Bump() begin N += 1; end;
    procedure Get(): Integer begin exit(N); end; }
codeunit 50910 OByte { var S: Codeunit WyByte;
    procedure Shared(): Text var X: Codeunit WyByte; begin X := S; X.Bump(); ClearAll(); exit(Format(S.Get())); end; }
codeunit 50911 OOuter { var S: Codeunit WyOuter;
    procedure Shared(): Text var X: Codeunit WyOuter; begin X := S; X.Bump(); ClearAll(); exit(Format(S.Get())); end; }
codeunit 50912 OCycle { var S: Codeunit WyA;
    procedure Shared(): Text var X: Codeunit WyA; begin X := S; X.Bump(); ClearAll(); exit(Format(S.Get())); end; }
codeunit 50913 OUnwritten { var S: Codeunit WyKinds;
    procedure Shared(): Text var X: Codeunit WyKinds; begin X := S; X.Get(); ClearAll(); exit(Format(S.Get())); end; }
codeunit 50914 OSingle { SingleInstance = true; var S: Codeunit WyKinds;
    procedure Shared(): Text var X: Codeunit WyKinds; begin X := S; X.Bump(); ClearAll(); exit(Format(S.Get())); end; }
codeunit 50915 OTableNo { var S: Codeunit WyTableNo;
    procedure Shared(): Text var X: Codeunit WyTableNo; begin X := S; X.Bump(); ClearAll(); exit(Format(S.Get())); end; }
codeunit 50921 OFace { var S: Codeunit WyFaceStore;
    procedure Shared(): Text var X: Codeunit WyFaceStore; begin X := S; X.Bump(); ClearAll(); exit(Format(S.Get())); end; }
codeunit 50922 OJson { var S: Codeunit WyJson;
    procedure Shared(): Text var X: Codeunit WyJson; begin X := S; X.Get(); ClearAll(); exit(Format(S.Get())); end; }
codeunit 50923 ORef { var S: Codeunit WyRef;
    procedure Shared(): Text var X: Codeunit WyRef; begin X := S; X.Get(); ClearAll(); exit(Format(S.Get())); end; }
codeunit 50924 OLabel { var S: Codeunit WyLabel;
    procedure Shared(): Text var X: Codeunit WyLabel; begin X := S; X.Bump(); ClearAll(); exit(Format(S.Get())); end; }
codeunit 50925 OLocked { var S: Codeunit WyLocked;
    procedure Shared(): Text var X: Codeunit WyLocked; begin X := S; X.Bump(); ClearAll(); exit(Format(S.Get())); end; }
codeunit 50927 WyOuterByte { var Inner: Codeunit WyByte; N: Integer;
    procedure Bump() begin Inner.Bump(); N += 1; end;
    procedure Get(): Integer begin exit(N); end; }
codeunit 50928 OOuterByte { var S: Codeunit WyOuterByte;
    procedure Shared(): Text var X: Codeunit WyOuterByte; begin X := S; X.Bump(); ClearAll(); exit(Format(S.Get())); end; }
codeunit 50929 WyFaceUsed { var N: Integer; F: Interface WyFace;
    procedure Bump() var L: Codeunit WyByteLeaf; begin F := L; F.Get(); N += 1; end;
    procedure Get(): Integer begin exit(N); end; }
codeunit 50930 OFaceUsed { var S: Codeunit WyFaceUsed;
    procedure Shared(): Text var X: Codeunit WyFaceUsed; begin X := S; X.Bump(); ClearAll(); exit(Format(S.Get())); end; }
codeunit 50920 T {
    procedure NestedByteShared(): Text var O: Codeunit OOuterByte; begin exit(O.Shared()); end;
    procedure FaceUsedShared(): Text var O: Codeunit OFaceUsed; begin exit(O.Shared()); end;
    procedure ByteShared(): Text var O: Codeunit OByte; begin exit(O.Shared()); end;
    procedure NestedShared(): Text var O: Codeunit OOuter; begin exit(O.Shared()); end;
    procedure CycleShared(): Text var O: Codeunit OCycle; begin exit(O.Shared()); end;
    procedure UnwrittenShared(): Text var O: Codeunit OUnwritten; begin exit(O.Shared()); end;
    procedure SingleShared(): Text var O: Codeunit OSingle; begin exit(O.Shared()); end;
    procedure TableNoShared(): Text var O: Codeunit OTableNo; begin exit(O.Shared()); end;
    procedure FaceShared(): Text var O: Codeunit OFace; begin exit(O.Shared()); end;
    procedure JsonShared(): Text var O: Codeunit OJson; begin exit(O.Shared()); end;
    procedure RefShared(): Text var O: Codeunit ORef; begin exit(O.Shared()); end;
    procedure LabelShared(): Text var O: Codeunit OLabel; begin exit(O.Shared()); end;
    procedure LockedShared(): Text var O: Codeunit OLocked; begin exit(O.Shared()); end;
}";

/// Asserts that `name` of [`SOURCE`] refuses with the common text followed by each part of `parts`.
fn refused_naming(name: &str, parts: &[&str]) {
    let got = run_cell(SOURCE, name, vec![]).0;
    assert_refused(
        name,
        &got,
        "ClearAll of a global codeunit variable whose instance another variable shares, in a shape the corpus does not \
         pin: ",
    );
    for part in parts {
        assert!(got.contains(part), "{name}: {got} lacks {part}");
    }
}

#[test]
fn a_global_kind_outside_the_list_is_named() {
    refused_naming(
        "ByteShared",
        &[
            "store \"WyByte\"",
            "owner \"OByte\"",
            "global \"B\" of \"WyByte\" is a Byte",
            "depth 0",
        ],
    );
}

#[test]
fn a_nested_store_names_the_codeunit_and_its_depth() {
    refused_naming(
        "NestedByteShared",
        &[
            "store \"WyOuterByte\"",
            "global \"B\" of \"WyByte\" is a Byte",
            "depth 1",
        ],
    );
}

// A DateFormula two levels down, and an Interface global holding an instance no call made, are reset in place (assumption
// clear-all-shared-instance; issue 12493 third set A09, U-cells, second set C34).
#[test]
fn a_date_formula_or_an_uncalled_interface_instance_is_no_refusal() {
    for name in ["NestedShared", "FaceShared"] {
        assert_eq!(run_cell(SOURCE, name, vec![]).0, "0", "{name}");
    }
}

// Assumption clear-all-shared-instance: types that name each other while no instance reaches itself, nothing written (C06),
// a SingleInstance owner (C07), and an untouched JsonObject or RecordRef (C10 of the second set) all read the reset.
#[test]
fn a_shape_the_shared_instance_rule_measures_is_no_refusal() {
    for name in [
        "CycleShared",
        "UnwrittenShared",
        "SingleShared",
        "JsonShared",
        "RefShared",
    ] {
        assert_eq!(run_cell(SOURCE, name, vec![]).0, "0", "{name}");
    }
}

#[test]
fn a_tableno_store_is_named() {
    refused_naming(
        "TableNoShared",
        &["store \"WyTableNo\"", "codeunit \"WyTnInner\" has a TableNo", "depth 1"],
    );
}

#[test]
fn a_label_with_a_property_is_named() {
    refused_naming(
        "LabelShared",
        &[
            "store \"WyLabel\"",
            "global \"L\" of \"WyLabel\" is a Label with a property",
        ],
    );
    refused_naming(
        "LockedShared",
        &[
            "store \"WyLocked\"",
            "global \"L\" of \"WyLocked\" is a Label with a property",
        ],
    );
}

#[test]
fn an_interface_holding_an_unmeasured_codeunit_is_named() {
    refused_naming(
        "FaceUsedShared",
        &[
            "store \"WyFaceUsed\"",
            "an Interface global holds an instance of a codeunit that is no store",
        ],
    );
}
