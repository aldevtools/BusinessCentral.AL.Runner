//! The compile errors of interface lists and implementations (`alcodes/interface_extends.rs`). Each shape is a
//! neighbor row of `interface-multi-extends*` of runner PR 9874; the refused ones cannot sit in a neighbor app, because
//! a compile error fails the whole app. The corpus cases are on corpus pull request 1786, for the shapes of
//! interface lists (and 0050, 0322, 0323 and 1768 for AL0582).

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

/// Cases 1384, 1752 and 3920: a try function for a member that returns Boolean is AL0831, not AL0582; the text is the
/// cases' text.
#[test]
fn a_try_function_for_a_member_that_returns_boolean_is_al0831() {
    let one = "interface IA { procedure First(): Boolean; } codeunit 50000 Impl implements IA { [TryFunction] procedure First() begin end; }";
    let list = "interface IA { procedure First(): Boolean; } interface IB { procedure Second(): Text; } interface ID extends IA, IB { } \
        codeunit 50000 Impl implements ID { [TryFunction] procedure First() begin end; procedure Second(): Text begin end; }";
    for src in [one, list] {
        assert_eq!(codes(&[src]), vec!["AL0831".to_string()], "{src}");
        let m = messages(src);
        assert!(
            m.iter().any(|t| t == "AL0831 The method 'First' is not supported as the implementation for the interface method because it is a try function."),
            "{m:?}"
        );
    }
}

/// Case 3918: for an interface of a family with a list of bases, another Text or Code length of a parameter or of the
/// return value is AL0582 ("the length counts"), a missing length being its own value.
#[test]
fn another_text_or_code_length_in_a_list_family_is_al0582() {
    for (member, imp) in [
        ("First(): Code[20]", "First(): Code[10]"),
        ("First(): Text[10]", "First(): Text[20]"),
        ("First(): Text", "First(): Text[30]"),
        ("First(): Text[30]", "First(): Text"),
        ("First(A: Text[10]): Text", "First(A: Text): Text"),
    ] {
        let src = format!(
            "interface IA {{ procedure {member}; }} interface IB {{ procedure Second(): Text; }} interface ID extends IA, IB {{ }} \
             codeunit 50000 Impl implements ID {{ procedure {imp} begin end; procedure Second(): Text begin end; }}"
        );
        assert_eq!(codes(&[&src]), vec!["AL0582".to_string()], "{member} / {imp}");
    }
}

/// No case measures a length difference for an interface without a list in its family: it keeps compiling (main).
#[test]
fn another_text_length_without_a_list_family_keeps_compiling() {
    let src = "interface IA { procedure First(A: Text[10]): Text; } codeunit 50000 Impl implements IA { procedure First(A: Text): Text begin end; }";
    assert!(codes(&[src]).is_empty(), "{:?}", codes(&[src]));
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

/// Must-not-compile 3922, 3923 and 3924: the bases are of a dependency app (the internals fixture app). The members are
/// compared as in one app when the family has a list of bases.
#[test]
fn the_members_of_a_list_family_are_compared_across_a_dependency_app() {
    let dep = "interface RA { procedure MA(): Text; } interface RB { procedure MB(): Text; } \
        enum 60000 K { } interface FL extends RA, RB { procedure MT(var A: Text[20]); procedure MK(A: Enum K); }";
    for (src, expected) in [
        (
            "interface X extends RA, RB { } codeunit 50000 I implements X { procedure MA(): Text begin end; }",
            vec!["AL0582"],
        ),
        (
            "codeunit 50000 I implements FL { procedure MA(): Text begin end; procedure MT(var A: Text[20]) begin end; procedure MK(A: Enum K) begin end; }",
            vec!["AL0582"],
        ),
        (
            "interface L { procedure MA(): Text; } interface X extends RA, L { }",
            vec!["AL0868", "AL0868"],
        ),
        (
            "interface L { procedure ML(): Text; } interface X extends RA, L { procedure MA(): Text; }",
            vec!["AL0867"],
        ),
        ("interface Y extends FL { procedure MB(): Text; }", vec!["AL0867"]),
        ("interface Y extends FL { procedure MB(A: Text): Text; }", vec![]),
        (
            "interface Y extends FL { procedure MT(var A: Text[20]); }",
            vec!["AL0867"],
        ),
        // The text `Enum K` may name an enum of each app.
        (
            "enum 50001 K { } interface Y extends FL { procedure MK(A: Enum K); }",
            vec![],
        ),
        (
            "codeunit 50000 I implements FL { procedure MA(): Text begin end; procedure MB(): Text begin end; \
             procedure MT(var A: Text[20]) begin end; procedure MK(A: Enum K) begin end; }",
            vec![],
        ),
    ] {
        assert_eq!(codes_with_dependency(&[src], Some(dep)), expected, "{src}");
    }
}

/// One base of a dependency app and no list in the family: no case measures it, so the members are not compared.
#[test]
fn the_members_of_one_base_of_a_dependency_app_are_not_compared() {
    let dep = "interface RA { procedure MA(): Text; }";
    for src in [
        "interface Y extends RA { procedure MA(): Text; }",
        "codeunit 50000 I implements RA { }",
    ] {
        assert!(codes_with_dependency(&[src], Some(dep)).is_empty(), "{src}");
    }
}

/// Must-not-compile 3930 to 3934 of the open probe (assumption `interface-list-of-other-app`): across a dependency app the
/// types are compared, an object by what its name or number means in its own file.
#[test]
fn the_parameter_types_of_a_member_declared_again_are_compared_across_a_dependency_app() {
    let dep = "table 60000 Row { } table 60001 Other { } codeunit 60000 Tool { } enum 60000 Color { } interface Q { } page 60000 Card { } ";
    let same = [
        ("Option", "Option"),
        ("DateFormula", "DateFormula"),
        ("RecordId", "RecordId"),
        ("InStream", "InStream"),
        ("List of [Text]", "List of [Text]"),
        ("array[3] of Integer", "array[3] of Integer"),
        ("Text[10]", "Text[10]"),
        ("Record Row", "Record Row"),
        ("Record Row", "Record 60000"),
        ("Record Row", "Record \"ROW\""),
        ("Record Row temporary", "Record Row temporary"),
        ("Codeunit Tool", "Codeunit 60000"),
        ("Enum Color", "Enum Color"),
        ("Interface Q", "Interface Q"),
        ("List of [Interface Q]", "List of [Interface Q]"),
    ];
    let other = [
        ("Option", "Integer"),
        ("List of [Text]", "List of [Integer]"),
        ("array[3] of Integer", "array[4] of Integer"),
        ("Text[10]", "Text[20]"),
        ("Record Row", "Record Other"),
        ("Record Row", "Record Row temporary"),
    ];
    let codes = |a: &str, b: &str, of: &str| {
        let root = format!("{dep} interface RA {{ procedure M(P: {a}); }}");
        let src = match of {
            "list" => format!("interface L {{ procedure ML(); }} interface X extends RA, L {{ procedure M(P: {b}); }}"),
            _ => format!("interface L {{ procedure M(P: {b}); }} interface X extends RA, L {{ }}"),
        };
        codes_with_dependency(&[&src], Some(&root))
    };
    for (a, b) in same {
        assert_eq!(codes(a, b, "list"), ["AL0867"], "{a} | {b}");
        assert_eq!(codes(a, b, "base"), ["AL0868", "AL0868"], "{a} | {b}");
    }
    for (a, b) in other {
        assert!(codes(a, b, "list").is_empty(), "{a} | {b}");
        assert!(codes(a, b, "base").is_empty(), "{a} | {b}");
    }
    // `RootOfOtherApp_MemberWithPageDeclaredAgain` compiles; case 3934 does not.
    assert!(codes("Page Card", "Page Card", "list").is_empty());
    assert!(codes("array[2] of Page Card", "array[2] of Page Card", "list").is_empty());
    assert_eq!(codes("Page Card", "Page Card", "base"), ["AL0868", "AL0868"]);
}

/// Case 3935: in one app the object counts too, and a `Page` parameter is no exception.
#[test]
fn a_member_declared_again_with_its_object_named_by_number_is_reported() {
    let src = "table 50000 MyRow { fields { field(1; A; Integer) { } } keys { } } page 50000 MyCard { } interface RA { procedure Take(P: Record MyRow); procedure Open(P: Page MyCard); } interface RB { } \
        interface X extends RA, RB { procedure Take(P: Record 50000); procedure Open(P: Page MyCard); }";
    assert_eq!(codes_with_dependency(&[src], None), ["AL0867", "AL0867"]);
}
