//! The bases of an interface that extends a list (al-runner issue 9865, corpus pull request 1786 (IxMultiExtends*.al)).

use super::*;

fn ws_of(src: &str) -> Workspace {
    load(vec![app("a", &[], &[("i.al", src)])])
}

fn names(ws: &Workspace, v: Vec<usize>) -> Vec<String> {
    v.into_iter().map(|i| ws.objects[i].name.clone()).collect()
}

fn idx(ws: &Workspace, name: &str) -> usize {
    ws.objects.iter().position(|o| o.name == name).unwrap()
}

#[test]
fn a_diamond_lists_each_base_once_nearest_first() {
    let ws = ws_of(
        "interface Top { } interface Left extends Top { } interface Right extends Top { } \
         interface Both extends Left, Right { }",
    );
    assert_eq!(
        names(&ws, ws.interface_bases(idx(&ws, "Both"))),
        ["Left", "Right", "Top"]
    );
    let family = ws.interface_family(idx(&ws, "Top"));
    assert_eq!(names(&ws, family), ["Top", "Left", "Right", "Both"]);
    assert!(ws.interface_multi_extends(idx(&ws, "Top")));
    assert!(ws.interface_multi_extends(idx(&ws, "Both")));
}

#[test]
fn one_base_is_not_the_multi_base_shape() {
    let ws = ws_of("interface A { } interface B extends A { } interface C extends B { }");
    assert_eq!(names(&ws, ws.interface_bases(idx(&ws, "C"))), ["B", "A"]);
    assert!(!ws.interface_multi_extends(idx(&ws, "C")));
    assert!(!ws.interface_multi_extends(idx(&ws, "A")));
}

#[test]
fn a_cycle_ends_the_list() {
    let ws = ws_of("interface A extends B { } interface B extends A, A { } interface S extends S { }");
    assert_eq!(names(&ws, ws.interface_bases(idx(&ws, "A"))), ["B"]);
    assert_eq!(names(&ws, ws.interface_bases(idx(&ws, "B"))), ["A"]);
    assert!(ws.interface_bases(idx(&ws, "S")).is_empty());
}
