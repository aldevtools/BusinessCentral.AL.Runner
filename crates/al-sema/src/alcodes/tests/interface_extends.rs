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
