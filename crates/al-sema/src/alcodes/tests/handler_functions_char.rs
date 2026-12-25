//! al-runner issue 11790: a one-character `[HandlerFunctions]` argument is a Char literal, AL0133 (must-not-compile
//! 6220-handlerfunctions-one-character of corpus PR 2816). Every other length is a Text.

use super::*;

fn al0133(attr: &str) -> Vec<String> {
    let src = format!("codeunit 50000 C {{ Subtype = Test; [Test] {attr} procedure P() begin end; }}");
    let ws = load(&[&src]);
    check_workspace(&ws)
        .into_iter()
        .filter(|d| d.code == "AL0133")
        .map(|d| d.message)
        .collect()
}

#[test]
fn a_one_character_handler_functions_argument_is_al0133() {
    let expected = vec!["Argument 1: cannot convert from 'Char' to 'Text'".to_string()];
    for arg in ["'M'", "' '", "','", "''''", "'é'", "@'M'", "/* c */ 'M'"] {
        assert_eq!(al0133(&format!("[HandlerFunctions({arg})]")), expected, "{arg}");
    }
    assert_eq!(al0133("[handlerfunctions('M')]"), expected);
}

// alc 16.2, 17.0 and 18.0 give no AL0133 for these, except `'M', 'Mm'`: it also gives AL0238, and no corpus case
// holds it, so an attribute with two arguments is not judged.
#[test]
fn other_arguments_are_not_al0133() {
    for arg in ["'Mm'", "'M,Mm'", "''", "''''''", "'😀'", "'Mm', 'M'", "'M', 'Mm'"] {
        assert!(al0133(&format!("[HandlerFunctions({arg})]")).is_empty(), "{arg}");
    }
    assert!(al0133("[Obsolete('M')]").is_empty());
    assert!(al0133("[EventSubscriber(ObjectType::Codeunit, Codeunit::C, 'E', '', false, false)]").is_empty());
}

// alc gives AL0133 for these too, but case 6220 holds none of them, so they stay as they were.
#[test]
fn unmeasured_routines_are_not_judged() {
    let test = "Subtype = Test;";
    let hf = "[HandlerFunctions('M')]";
    for src in [
        format!("codeunit 50000 C {{ {hf} procedure P() begin end; }}"),
        format!("codeunit 50000 C {{ Subtype = Install; {hf} procedure P() begin end; }}"),
        format!("table 50000 T {{ fields {{ field(1; K; Integer) {{ }} }} {hf} procedure P() begin end; }}"),
        format!("codeunit 50000 C {{ {test} [Test] {hf} local procedure P() begin end; }}"),
        format!("codeunit 50000 C {{ {test} {hf} trigger OnRun() begin end; }}"),
        format!("codeunit 50000 C {{ {test} [Test] {hf} {hf} procedure P() begin end; }}"),
        format!(
            "codeunit 50000 C {{ {test} [Test] {hf} [TransactionModel(TransactionModel::AutoRollback)] procedure P() begin end; }}"
        ),
    ] {
        let ws = load(&[&src]);
        assert!(check_workspace(&ws).iter().all(|d| d.code != "AL0133"), "{src}");
    }
}
