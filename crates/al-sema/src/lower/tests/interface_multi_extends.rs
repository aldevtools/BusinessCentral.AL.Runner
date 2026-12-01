//! The flagged-pass mark of assumption `interface-multi-extends` (al-runner issue 9865).
use super::*;

const IFACES: &str = "interface IFirst { procedure First(); } interface ISecond { procedure Second(); } \
    interface IBoth extends IFirst, ISecond { } interface IOne extends IFirst { }";

fn user(body: &str) -> String {
    format!(
        "codeunit 50101 Impl implements IBoth {{ procedure First() begin end; procedure Second() begin end; }} \
         codeunit 50102 User {{ procedure Run() var B: Interface IBoth; F: Interface IFirst; O: Interface IOne; begin {body} end; }}"
    )
}

fn assumes(l: &Lowered) -> bool {
    format!("{:?}", l.program.objects).contains("Assume(InterfaceMultiExtends)")
}

#[test]
fn a_call_a_conversion_and_a_test_through_a_multi_base_interface_are_flagged() {
    for body in ["B.Second();", "F := B;", "F := B; if F is IBoth then;"] {
        let (_, l) = lower_files(&[("i.al", IFACES), ("u.al", &user(body))], false);
        assert!(l.al_diagnostics.is_empty(), "{body}: {:?}", l.al_diagnostics);
        assert!(assumes(&l), "{body}");
    }
}

#[test]
fn a_single_base_interface_keeps_mains_unflagged_result() {
    // Its own interfaces, apart from the multi-base ones: a base shared with one (IFirst here) is the family's.
    let single = "interface ISole { procedure First(); } interface IOne extends ISole { } \
        codeunit 50101 Impl implements IOne { procedure First() begin end; } \
        codeunit 50102 User { procedure Run() var O: Interface IOne; S: Interface ISole; begin S := O; O.First(); end; }";
    let (_, l) = lower_files(&[("i.al", single)], false);
    assert!(l.al_diagnostics.is_empty(), "{:?}", l.al_diagnostics);
    assert!(!assumes(&l));
}

/// An enum that implements a derived interface, assigned to a base interface variable, compiles but BC cannot publish
/// the app (header of corpus pull request 1786): the procedure is refused, with one base and with a list of bases.
#[test]
fn an_enum_of_a_derived_interface_assigned_to_a_base_is_refused() {
    for derived in [
        "interface IDer extends IFirst { }",
        "interface IDer extends IFirst, ISecond { }",
    ] {
        let src = format!(
            "{IFACES} {derived} codeunit 50101 Impl implements IDer {{ procedure First() begin end; procedure Second() begin end; }} \
             enum 50100 Kind implements IDer {{ Extensible = true; value(0; A) {{ Implementation = IDer = Impl; }} }} \
             codeunit 50102 User {{ procedure Run() var K: Enum Kind; F: Interface IFirst; begin F := K; end; }}"
        );
        let (_, l) = lower_files(&[("i.al", &src)], false);
        let reasons: Vec<String> = l
            .unsupported
            .iter()
            .flatten()
            .flatten()
            .map(|r| format!("{r:?}"))
            .collect();
        assert!(
            reasons.iter().any(|r| r.contains("cannot publish")),
            "{derived}: {reasons:?}"
        );
    }
}
