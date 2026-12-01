//! The compile errors of interface lists and implementations (`alcodes/interface_extends.rs`). Each shape is a
//! neighbor row of `tests/neighbors/interface-multi-extends*`; the refused ones cannot sit in a neighbor app, because
//! a compile error fails the whole app. The corpus cases are on the probe pull request of the assumption
//! `interface-multi-extends` (and 0050, 0322, 0323 and 1768 for AL0582).

use super::*;

#[test]
fn an_interface_redeclaring_a_member_of_its_base_is_al0867() {
    let src = "interface IB { procedure First(); } interface ID extends IB { procedure First(); }";
    assert_eq!(codes(&[src]), vec!["AL0867".to_string()]);
}

#[test]
fn an_interface_with_another_member_than_its_base_compiles() {
    let src = "interface IB { procedure First(); } interface ID extends IB { procedure Second(); }";
    assert!(codes(&[src]).is_empty());
}

#[test]
fn two_interfaces_extending_each_other_are_al0852() {
    let src = "interface IA extends IB { } interface IB extends IA { }";
    assert_eq!(codes(&[src]), vec!["AL0852".to_string(), "AL0852".to_string()]);
}

#[test]
fn a_base_that_is_a_codeunit_is_al0185() {
    let src = "codeunit 50002 Plain { } interface ID extends Plain { }";
    assert_eq!(codes(&[src]), vec!["AL0185".to_string()]);
}

#[test]
fn a_base_listed_twice_is_al0587() {
    let src = "interface IB { } interface ID extends IB, IB { }";
    assert_eq!(codes(&[src]), vec!["AL0587".to_string()]);
}

#[test]
fn the_same_member_in_two_unrelated_bases_is_al0868() {
    let src = "interface IA { procedure M(); } interface IB { procedure M(); } interface ID extends IA, IB { }";
    assert_eq!(codes(&[src]), vec!["AL0868".to_string(), "AL0868".to_string()]);
}

#[test]
fn a_codeunit_without_the_member_of_its_interface_is_al0582() {
    let src = "interface IM { procedure Do(); } codeunit 50000 Impl implements IM { }";
    assert_eq!(codes(&[src]), vec!["AL0582".to_string()]);
}

#[test]
fn a_codeunit_without_the_member_of_a_base_of_its_interface_is_al0582() {
    let src = "interface IB { procedure Do(); } interface ID extends IB { } codeunit 50000 Impl implements ID { }";
    assert_eq!(codes(&[src]), vec!["AL0582".to_string()]);
}

#[test]
fn a_codeunit_with_the_member_of_a_base_of_its_interface_compiles() {
    let src = "interface IB { procedure Do(); } interface ID extends IB { } codeunit 50000 Impl implements ID { procedure Do(); begin end; }";
    assert!(codes(&[src]).is_empty());
}

// Review round 1 (al-runner PR 9874). Cases 3896-3921 and the run-time files IxMultiExtendsShapes.al, IxMultiExtendsOverloads.al.

#[test]
fn a_member_implemented_with_scope_cloud_internal_other_names_or_a_named_return_compiles() {
    // IxMultiExtendsShapes.al "LT IX Impl Sig": all four implement (BC 27, 28, 29).
    let src = "interface IA { procedure Cloud(): Text; procedure Named(A: Integer): Text; procedure Ret(): Text; procedure Intern(): Text; } \
        codeunit 50000 Impl implements IA { [Scope('Cloud')] procedure Cloud(): Text begin end; procedure Named(B: Integer): Text begin end; \
        procedure Ret() R: Text begin end; internal procedure Intern(): Text begin end; }";
    assert!(codes(&[src]).is_empty(), "{:?}", codes(&[src]));
}

#[test]
fn a_member_implemented_with_scope_onprem_is_not_al0582() {
    // Case 3921 and 1377: AL0922, which this runner does not report; AL0582 would be a wrong code.
    let src = "interface IA { procedure First(): Text; } codeunit 50000 Impl implements IA { [Scope('OnPrem')] procedure First(): Text begin end; }";
    assert!(!codes(&[src]).contains(&"AL0582".to_string()));
}

#[test]
fn a_local_or_try_function_member_is_still_al0582() {
    // Cases 3919 (local, TryFunction without a return value in the interface).
    let local =
        "interface IA { procedure First(); } codeunit 50000 Impl implements IA { local procedure First() begin end; }";
    let tf = "interface IA { procedure First(); } codeunit 50000 Impl implements IA { [TryFunction] procedure First() begin end; }";
    assert_eq!(codes(&[local]), vec!["AL0582".to_string()]);
    assert_eq!(codes(&[tf]), vec!["AL0582".to_string()]);
}

#[test]
fn bases_that_differ_by_var_compile_and_one_base_with_a_var_difference_is_no_al0867() {
    // Case 3902: `First(var A: Integer)` and `First(A: Integer)` in two bases compile (AL0868 does not fire).
    let two = "interface IA { procedure First(var A: Integer): Text; } interface IB { procedure First(A: Integer): Text; } \
        interface ID extends IA, IB { }";
    assert!(codes(&[two]).is_empty(), "{:?}", codes(&[two]));
    // No case measures a redeclaration with another `var`: not reported (main runs it).
    let one =
        "interface IB { procedure First(var A: Integer); } interface ID extends IB { procedure First(A: Integer); }";
    assert!(codes(&[one]).is_empty(), "{:?}", codes(&[one]));
}

#[test]
fn the_same_var_signature_is_still_al0867_and_al0868() {
    let one = "interface IB { procedure First(var A: Integer); } interface ID extends IB { procedure First(var A: Integer); }";
    assert_eq!(codes(&[one]), vec!["AL0867".to_string()]);
    let two = "interface IA { procedure First(var A: Integer); } interface IB { procedure First(var A: Integer); } interface ID extends IA, IB { }";
    assert_eq!(codes(&[two]), vec!["AL0868".to_string(), "AL0868".to_string()]);
}

#[test]
fn only_the_measured_scalar_pairs_are_al0582() {
    // Cases 3917, 3918: Decimal/Integer, Code/Text, Date/DateTime, Boolean/Integer, Integer/Text, Integer/BigInteger.
    for (want, have) in [
        ("Decimal", "Integer"),
        ("Integer", "Decimal"),
        ("Code[20]", "Text"),
        ("Text", "Code[20]"),
        ("Date", "DateTime"),
        ("Boolean", "Integer"),
        ("Integer", "Text"),
        ("Integer", "BigInteger"),
    ] {
        for return_value in [true, false] {
            let (decl, imp) = if return_value {
                (
                    format!("procedure First(): {want};"),
                    format!("procedure First(): {have} begin end;"),
                )
            } else {
                (
                    format!("procedure First(A: {want});"),
                    format!("procedure First(A: {have}) begin end;"),
                )
            };
            let src = format!("interface IA {{ {decl} }} codeunit 50000 Impl implements IA {{ {imp} }}");
            assert_eq!(
                codes(&[&src]),
                vec!["AL0582".to_string()],
                "{want}/{have} return={return_value}"
            );
        }
    }
    // Pairs no case measures are not judged.
    for (want, have) in [
        ("Option", "Integer"),
        ("Guid", "Text"),
        ("Byte", "Integer"),
        ("Char", "Integer"),
        ("Time", "DateTime"),
        ("Duration", "BigInteger"),
    ] {
        let src = format!(
            "interface IA {{ procedure First(): {want}; }} codeunit 50000 Impl implements IA {{ procedure First(): {have} begin end; }}"
        );
        assert!(codes(&[&src]).is_empty(), "{want}/{have}: {:?}", codes(&[&src]));
    }
}
