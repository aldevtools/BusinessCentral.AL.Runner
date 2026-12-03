//! The mark and the run-time refusal of assumption `enum-lists-base-and-derived-interface` (al-runner issues 10156, 10162):
//! an enum whose `implements` list names a base interface and an interface that extends it, assigned to the base.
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

/// Not measured by corpus pull request 1886: the enum into a List or Dictionary of the interface.
#[test]
fn lists_both_no_values_into_a_list_or_dictionary_of_the_base_is_refused() {
    for body in ["L.Add(K);", "D.Add(1, K);"] {
        let src = format!(
            "{IFACES} {NO_VALUES} codeunit 50102 User {{ procedure Run() var K: Enum Kind; L: List of [Interface Conn]; \
             D: Dictionary of [Integer, Interface Conn]; begin {body} end; }}"
        );
        let (_, l) = lower_files(&[("i.al", &src)], false);
        assert!(
            reasons(&l)
                .iter()
                .any(|r| r.contains("not measured (assumption enum-lists-base-and-derived-interface)")),
            "{body}: {:?}",
            reasons(&l)
        );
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

/// Not measured: the enum and its interfaces in another app than the cast (System Application's own cast is in its app).
#[test]
fn lists_both_no_values_cast_in_another_app_is_refused() {
    use super::interface_multi_extends::{OTHER_APP_KINDS, lower_apps};
    use crate::workspace::AppKind;
    let user = "codeunit 50102 User { procedure Run() var K: Enum Kind; F: Interface Conn; begin F := K; end; }";
    let dep = format!("{IFACES} {NO_VALUES}");
    for kind in OTHER_APP_KINDS {
        let l = lower_apps(&[("main", &["dep"], user, AppKind::Workspace), ("dep", &[], &dep, kind)]);
        assert!(
            reasons(&l).iter().any(|r| r.contains("across apps")),
            "{kind:?}: {:?}",
            reasons(&l)
        );
    }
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

/// A value without an implementation of the base: main's static refusal stays, and nothing is marked.
#[test]
fn lists_both_with_a_value_of_the_derived_interface_only_keeps_mains_refusal() {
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
