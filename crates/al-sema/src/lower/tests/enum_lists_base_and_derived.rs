//! The mark, the cast index and the refusals of assumption `enum-lists-base-and-derived-interface` (al-runner issues 10156,
//! 10162): an enum whose `implements` list names a base interface and an interface that extends it, cast to an interface of
//! that list (`lower/enum_lists_both.rs`).
use super::*;

const IFACES: &str = "interface Conn { procedure First(); } interface ConnV2 extends Conn { procedure Second(); } \
    codeunit 50101 Both implements Conn, ConnV2 { procedure First() begin end; procedure Second() begin end; }";

fn lowered(enum_: &str, body: &str) -> Lowered {
    let src = format!(
        "{IFACES} {enum_} codeunit 50102 User {{ procedure Run() var K: Enum Kind; F: Interface Conn; O: Integer; \
         begin {body} end; }}"
    );
    let (_, l) = lower_files(&[("i.al", &src)], false);
    assert!(l.al_diagnostics.is_empty(), "{:?}", l.al_diagnostics);
    l
}

fn reasons(l: &Lowered) -> Vec<String> {
    l.unsupported
        .iter()
        .flatten()
        .flatten()
        .map(|r| format!("{r:?}"))
        .collect()
}

/// The top-level statements of `User.Run`, as debug text, one per statement.
fn top_level(l: &Lowered) -> Vec<String> {
    let o = l.program.objects.iter().position(|o| o.name == "User").unwrap();
    let r = l.program.objects[o]
        .routines
        .iter()
        .position(|r| r.name == "Run")
        .unwrap();
    l.program.objects[o].routines[r]
        .body
        .iter()
        .map(|s| format!("{s:?}"))
        .collect()
}

const NO_VALUES: &str =
    "enum 50100 Kind implements Conn, ConnV2 { Extensible = true; DefaultImplementation = ConnV2 = Both; }";
const LOOP: &str = "foreach O in Enum::Kind.Ordinals() do begin K := Enum::Kind.FromInteger(O); F := K; end;";

/// System Application's `Email Connector` shape in GetAllAccounts: the routine lowers, its outermost statement that holds
/// the cast (the foreach) carries the mark, and the cast is the conversion of an enum with no ordinal (corpus pull request
/// 1886, IxEnumBaseAndDerived.al:682: "Enum does not contain value 0." when it runs).
#[test]
fn lists_both_no_values_marks_the_enclosing_statement_and_casts_as_an_enum_without_ordinals() {
    let l = lowered(NO_VALUES, LOOP);
    assert!(reasons(&l).is_empty(), "{:?}", reasons(&l));
    let top = top_level(&l);
    let assume = top.iter().position(|s| s == "Assume(EnumListsBaseAndDerivedInterface)");
    let foreach = top.iter().position(|s| s.starts_with("Foreach"));
    assert!(matches!((assume, foreach), (Some(a), Some(f)) if a < f), "{top:?}");
    let all = format!("{:?}", l.program.objects);
    assert!(all.contains("EnumImpl {"), "{all}");
    assert!(!all.contains("Refused("), "{all}");
}

/// The cast that runs (IxEnumBaseAndDerived.al:682 at ordinal 0, :719 after FromInteger(7)): served, marked.
#[test]
fn lists_both_no_values_cast_that_runs_is_served_and_marked() {
    for body in ["F := K;", "K := Enum::Kind.FromInteger(7); F := K;"] {
        let l = lowered(NO_VALUES, body);
        let all = format!("{:?}", l.program.objects);
        assert!(reasons(&l).is_empty(), "{body}: {:?}", reasons(&l));
        assert!(
            all.contains("Assume(EnumListsBaseAndDerivedInterface)"),
            "{body}: {all}"
        );
        assert!(all.contains("EnumImpl {") && !all.contains("Refused("), "{body}: {all}");
    }
}

/// The enum into a List or Dictionary of the interface: lowered as on main, so the routine runs and main's run-time
/// refusal of the conversion (al-builtins `ops.rs`) applies only when the statement runs.
#[test]
fn lists_both_no_values_into_a_list_or_dictionary_of_the_base_lowers_as_on_main() {
    for body in ["L.Add(K);", "D.Add(1, K);"] {
        let src = format!(
            "{IFACES} {NO_VALUES} codeunit 50102 User {{ procedure Run() var K: Enum Kind; L: List of [Interface Conn]; \
             D: Dictionary of [Integer, Interface Conn]; begin {body} end; }}"
        );
        let (_, l) = lower_files(&[("i.al", &src)], false);
        assert!(reasons(&l).is_empty(), "{body}: {:?}", reasons(&l));
    }
}

/// Not measured: a family with a default member.
#[test]
fn lists_both_no_values_in_a_family_with_default_members_is_refused() {
    let src = "interface Conn { procedure First(); procedure Opt(): Integer begin exit(1); end; } \
        interface ConnV2 extends Conn { procedure Second(); } \
        codeunit 50101 Both implements Conn, ConnV2 { procedure First() begin end; procedure Second() begin end; } \
        enum 50100 Kind implements Conn, ConnV2 { Extensible = true; DefaultImplementation = ConnV2 = Both; } \
        codeunit 50102 User { procedure Run() var K: Enum Kind; F: Interface Conn; begin F := K; end; }";
    let (_, l) = lower_files(&[("i.al", src)], false);
    assert!(
        reasons(&l).iter().any(|r| r.contains("default members")),
        "{:?}",
        reasons(&l)
    );
}

/// The enum and its interfaces in another app than the cast (System Application's layout): served and marked as in one
/// app (IxEnumCrossApp.al:80, the enum in app A, the cast in the test app).
#[test]
fn lists_both_no_values_cast_in_another_app_is_served() {
    use super::interface_multi_extends::{OTHER_APP_KINDS, lower_apps};
    use crate::workspace::AppKind;
    let user = "codeunit 50102 User { procedure Run() var K: Enum Kind; F: Interface Conn; begin F := K; end; }";
    let dep = format!("{IFACES} {NO_VALUES}");
    for kind in OTHER_APP_KINDS {
        let l = lower_apps(&[("main", &["dep"], user, AppKind::Workspace), ("dep", &[], &dep, kind)]);
        let all = format!("{:?}", l.program.objects);
        let refused: Vec<String> = reasons(&l)
            .into_iter()
            .filter(|r| !r.contains("no code reached it"))
            .collect();
        assert!(refused.is_empty(), "{kind:?}: {refused:?}");
        assert!(
            all.contains("Assume(EnumListsBaseAndDerivedInterface)"),
            "{kind:?}: {all}"
        );
    }
}

/// Enumextensions of the enum in three apps: not measured (IxEnumCrossApp.al has two), so main's refusal stays.
#[test]
fn lists_both_with_enumextensions_in_three_apps_keeps_mains_refusal() {
    use super::interface_multi_extends::lower_apps;
    use crate::workspace::AppKind::{Dependency, Workspace};
    let dep = format!("{IFACES} {NO_VALUES}");
    let ext = |n: u32| {
        format!("enumextension {n} Ext{n} extends Kind {{ value({n}; V{n}) {{ Implementation = ConnV2 = Both; }} }}")
    };
    let (x1, x2, x3) = (ext(50201), ext(50202), ext(50203));
    let user = "codeunit 50102 User { procedure Run() var K: Enum Kind; F: Interface Conn; begin F := K; end; }";
    let l = lower_apps(&[
        ("main", &["dep", "x1", "x2", "x3"], user, Workspace),
        ("dep", &[], &dep, Dependency),
        ("x1", &["dep"], &x1, Dependency),
        ("x2", &["dep"], &x2, Dependency),
        ("x3", &["dep"], &x3, Dependency),
    ]);
    assert!(
        reasons(&l).iter().any(|r| r.contains("three or more apps")),
        "{:?}",
        reasons(&l)
    );
}

/// The cast index of a served cast, as debug text of the `EnumImpl` expression.
fn cast_index(l: &Lowered) -> Vec<String> {
    let all = format!("{:?}", l.program.objects);
    all.match_indices("cast_index: ")
        .map(|(i, _)| all[i + 12..].split([' ', '}', ',']).next().unwrap_or("").to_string())
        .collect()
}

/// A value that implements the base: main's conversion, clean (a flag there is a lost pass).
#[test]
fn lists_both_with_a_value_that_implements_the_base_is_not_flagged() {
    let valued = "enum 50100 Kind implements Conn, ConnV2 { Extensible = true; \
        value(0; A) { Implementation = Conn = Both, ConnV2 = Both; } }";
    let l = lowered(valued, "F := K;");
    let all = format!("{:?}", l.program.objects);
    assert!(reasons(&l).is_empty(), "{:?}", reasons(&l));
    assert!(!all.contains("EnumListsBaseAndDerivedInterface"), "{all}");
    assert!(!all.contains("Refused("), "{all}");
}

/// A DefaultImplementation of the base with no value: main's conversion, clean.
#[test]
fn lists_both_with_a_default_of_the_base_is_not_flagged() {
    let default = "enum 50100 Kind implements Conn, ConnV2 { Extensible = true; \
        DefaultImplementation = Conn = Both, ConnV2 = Both; }";
    let l = lowered(default, LOOP);
    assert!(!format!("{:?}", l.program.objects).contains("EnumListsBaseAndDerivedInterface"));
}

/// A value with an implementation of the derived interface only (AL0596 in BC, must-not-compile 3926): refused.
#[test]
fn lists_both_with_a_value_of_the_derived_interface_only_is_refused() {
    let valued = "enum 50100 Kind implements Conn, ConnV2 { Extensible = true; \
        value(0; A) { Implementation = ConnV2 = Both; } }";
    let l = lowered(valued, "F := K;");
    assert!(
        reasons(&l)
            .iter()
            .any(|r| r.contains("has no implementation of interface")),
        "{:?}",
        reasons(&l)
    );
}

/// Lists both, no implementation entry at all and no value (C5 `LT IXB NoImpl`, IxEnumOtherInterface.al:620): main's
/// conversion gives the rule's "Enum does not contain value N.", clean.
#[test]
fn lists_both_with_no_entry_keeps_mains_clean_conversion() {
    let bare = "enum 50100 Kind implements Conn, ConnV2 { Extensible = true; }";
    let l = lowered(bare, LOOP);
    let all = format!("{:?}", l.program.objects);
    assert!(reasons(&l).is_empty(), "{:?}", reasons(&l));
    assert!(!all.contains("EnumListsBaseAndDerivedInterface"), "{all}");
    assert_eq!(cast_index(&l), ["None"]);
}

/// Lists only the derived interface, no implementation entry: main ran the conversion clean; the pinned refusal (header
/// of IxMultiExtends.al) has an implementation of the derived interface, so main's result stays.
#[test]
fn lists_derived_only_with_no_entry_keeps_mains_clean_conversion() {
    let bare = "enum 50100 Kind implements ConnV2 { Extensible = true; }";
    let l = lowered(bare, LOOP);
    assert!(reasons(&l).is_empty(), "{:?}", reasons(&l));
}

/// Lists both, an UnknownValueImplementation of the derived interface only (C4 `LT IXB UnknownDer`,
/// IxEnumOtherInterface.al:388): main refused; served, marked on the outermost statement, "Unable to cast" at index 0, and
/// at index 1 with the derived interface listed first (:443).
#[test]
fn lists_both_with_an_unknown_value_implementation_of_the_derived_interface_casts_at_its_list_position() {
    for (list, index) in [("Conn, ConnV2", "Some(0)"), ("ConnV2, Conn", "Some(1)")] {
        let unknown = format!(
            "enum 50100 Kind implements {list} {{ Extensible = true; UnknownValueImplementation = ConnV2 = Both; }}"
        );
        let l = lowered(&unknown, LOOP);
        assert!(reasons(&l).is_empty(), "{list}: {:?}", reasons(&l));
        assert!(
            top_level(&l)
                .iter()
                .any(|s| s == "Assume(EnumListsBaseAndDerivedInterface)"),
            "{list}"
        );
        assert_eq!(cast_index(&l), [index], "{list}");
    }
}

/// A DefaultImplementation of the base and an UnknownValueImplementation of the derived interface (C4d
/// `LT IXB DefBaseUnknownDer`, IxEnumOtherInterface.al:565): main ran it and raised "Enum does not contain value N."; the
/// rule raises "Unable to cast" at index 0. No mark at lowering: the VM marks the run when the cast raises it, so a cast of
/// an ordinal with a value stays clean.
#[test]
fn a_default_of_the_base_with_an_unknown_value_implementation_of_the_derived_casts_at_index_0() {
    let e = "enum 50100 Kind implements Conn, ConnV2 { Extensible = true; DefaultImplementation = Conn = Both; \
        UnknownValueImplementation = ConnV2 = Both; }";
    let l = lowered(e, "O := 1; F := K;");
    assert!(reasons(&l).is_empty(), "{:?}", reasons(&l));
    assert_eq!(cast_index(&l), ["Some(0)"]);
    assert!(!format!("{:?}", l.program.objects).contains("Assume(EnumListsBaseAndDerivedInterface)"));
}

/// An UnknownValueImplementation of the base itself (UnkBase, IxEnumCrossApp.al:522): the base gets it, main's clean
/// conversion; the derived interface casts at index 1.
#[test]
fn an_unknown_value_implementation_of_the_base_serves_the_base_and_casts_the_derived() {
    let e = "enum 50100 Kind implements Conn, ConnV2 { Extensible = true; UnknownValueImplementation = Conn = Both; }";
    let l = lowered(e, "F := K;");
    assert!(reasons(&l).is_empty(), "{:?}", reasons(&l));
    assert_eq!(cast_index(&l), ["None"]);
    assert!(!format!("{:?}", l.program.objects).contains("EnumListsBaseAndDerivedInterface"));
    let src = format!(
        "{IFACES} {e} codeunit 50102 User {{ procedure Run() var K: Enum Kind; G: Interface ConnV2; begin G := K; end; }}"
    );
    let (_, l) = lower_files(&[("i.al", &src)], false);
    assert!(reasons(&l).is_empty(), "{:?}", reasons(&l));
    assert_eq!(cast_index(&l), ["Some(1)"]);
}

/// "Unable to cast" at a list position past 2: not measured (IxEnumOtherInterface.al:498 measures 2). Main refused the
/// first enum (refusal kept); main ran the second (main's conversion kept, clean, no cast index).
#[test]
fn a_cast_at_list_position_3_keeps_mains_result() {
    let more = "interface X1 { procedure P1(); } interface X2 { procedure P2(); } interface X3 { procedure P3(); } \
        codeunit 50103 Xs implements X1, X2, X3 { procedure P1() begin end; procedure P2() begin end; procedure P3() begin end; }";
    let refused = format!(
        "{more} enum 50100 Kind implements X1, X2, X3, Conn, ConnV2 {{ Extensible = true; UnknownValueImplementation = ConnV2 = Both; }}"
    );
    let l = lowered(&refused, "F := K;");
    assert!(
        reasons(&l).iter().any(|r| r.contains("at list position 3")),
        "{:?}",
        reasons(&l)
    );
    let kept = format!(
        "{more} enum 50100 Kind implements X1, X2, X3, Conn, ConnV2 {{ Extensible = true; DefaultImplementation = Conn = Both; \
         UnknownValueImplementation = ConnV2 = Both; }}"
    );
    let l = lowered(&kept, "F := K;");
    assert!(reasons(&l).is_empty(), "{:?}", reasons(&l));
    assert_eq!(cast_index(&l), ["None"]);
    assert!(!format!("{:?}", l.program.objects).contains("EnumListsBaseAndDerivedInterface"));
}

/// System Application's `Email Connector` shape: an unrelated interface in the list with its own DefaultImplementation
/// (C1 `LT IXB EmptyOther`, IxEnumOtherInterface.al:126): main refused; served, "Enum does not contain value N.".
#[test]
fn lists_both_and_an_unrelated_interface_with_its_default_is_served() {
    let other = "interface Rate { procedure Limit(); } codeunit 50104 R implements Rate { procedure Limit() begin end; } \
        enum 50100 Kind implements Conn, ConnV2, Rate { Extensible = true; DefaultImplementation = Rate = R, ConnV2 = Both; }";
    let l = lowered(other, LOOP);
    assert!(reasons(&l).is_empty(), "{:?}", reasons(&l));
    assert!(
        top_level(&l)
            .iter()
            .any(|s| s == "Assume(EnumListsBaseAndDerivedInterface)")
    );
    assert_eq!(cast_index(&l), ["None"]);
}

/// A list with the base and a grandchild interface but not the interface between them: no cell of corpus pull request
/// 1886 lists such a family, so main's result stays (refused where main refused, else main's conversion, unmarked).
#[test]
fn a_list_without_the_middle_interface_keeps_mains_result() {
    let grand = "interface Mid extends Conn { procedure M(); } interface Grand extends Mid { procedure G(); } \
        codeunit 50105 G implements Grand { procedure First() begin end; procedure M() begin end; procedure G() begin end; }";
    let refused = format!(
        "{grand} enum 50100 Kind implements Conn, Grand {{ Extensible = true; DefaultImplementation = Grand = G; }}"
    );
    let l = lowered(&refused, "F := K;");
    assert!(!reasons(&l).is_empty());
    assert!(!format!("{:?}", l.program.objects).contains("EnumListsBaseAndDerivedInterface"));
    let kept = format!(
        "{grand} enum 50100 Kind implements Conn, Grand {{ Extensible = true; DefaultImplementation = Conn = Both; \
         UnknownValueImplementation = Grand = G; }}"
    );
    let l = lowered(&kept, "F := K;");
    assert!(reasons(&l).is_empty(), "{:?}", reasons(&l));
    assert_eq!(cast_index(&l), ["None"]);
    assert!(!format!("{:?}", l.program.objects).contains("EnumListsBaseAndDerivedInterface"));
}
