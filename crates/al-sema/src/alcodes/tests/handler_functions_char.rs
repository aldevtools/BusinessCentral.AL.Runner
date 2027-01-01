//! al-runner issue 11790: a one-character `[HandlerFunctions]` argument is a Char literal, AL0133 (must-not-compile
//! 6220-handlerfunctions-one-character of corpus PR 2816; the other routines in cases 6221 and 6222 of corpus PR 2831). Every other length
//! is a Text.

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
    for arg in ["'M'", "' '", "','", "''''", "'é'", "@'M'", "/* c */ 'M'", "'M', 'Mm'"] {
        assert_eq!(al0133(&format!("[HandlerFunctions({arg})]")), expected, "{arg}");
    }
    assert_eq!(al0133("[handlerfunctions('M')]"), expected);
}

// alc 16.2, 17.0 and 18.0 give no AL0133 for these.
#[test]
fn other_arguments_are_not_al0133() {
    for arg in ["'Mm'", "'M,Mm'", "''", "''''''", "'😀'", "'Mm', 'M'"] {
        assert!(al0133(&format!("[HandlerFunctions({arg})]")).is_empty(), "{arg}");
    }
    assert!(al0133("[Obsolete('M')]").is_empty());
    assert!(al0133("[EventSubscriber(ObjectType::Codeunit, Codeunit::C, 'E', '', false, false)]").is_empty());
}

// Cases 6221 and 6222 of corpus PR 2831: the attribute is judged wherever it stands.
#[test]
fn the_argument_is_judged_on_every_routine() {
    let test = "Subtype = Test;";
    let hf = "[HandlerFunctions('M')]";
    let proc = "procedure P() begin end;";
    for (src, count) in [
        (
            format!(
                "codeunit 50000 C {{ {test} [Test] {hf} [TransactionModel(TransactionModel::AutoRollback)] {proc} }}"
            ),
            1,
        ),
        (format!("codeunit 50000 C {{ {test} [Test] {hf} local {proc} }}"), 1),
        (format!("codeunit 50000 C {{ {test} {hf} internal {proc} }}"), 1),
        (
            format!("codeunit 50000 C {{ {test} {hf} trigger OnRun() begin end; }}"),
            1,
        ),
        (format!("codeunit 50000 C {{ {test} [Test] {hf} {hf} {proc} }}"), 2),
        (format!("codeunit 50000 C {{ {hf} {proc} }}"), 1),
        (
            format!("table 50000 T {{ fields {{ field(1; K; Integer) {{ }} }} {hf} {proc} }}"),
            1,
        ),
        (format!("page 50000 P {{ {hf} {proc} }}"), 1),
        (format!("interface I {{ {hf} procedure P(); }}"), 1),
        (format!("controladdin A {{ {hf} procedure P(); }}"), 1),
    ] {
        let ws = load(&[&src]);
        let found = check_workspace(&ws).iter().filter(|d| d.code == "AL0133").count();
        assert_eq!(found, count, "{src}");
    }
}
