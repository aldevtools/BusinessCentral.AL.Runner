//! `Evaluate` of a filter text into a number (al-runner issue 8219): what the pin corpus:"LT ECF Evaluate Tests" does not
//! reach. The last error after a used result of false is not measured, so reading it refuses, and only on the targets the
//! filter texts were measured on.

use al_builtins::native::Signal;

/// Runs `body` in a procedure with the locals `D` and `T` and the global `G`, and answers its text.
fn run(body: &str) -> Result<String, Signal> {
    let s = format!(
        "codeunit 50101 C {{ var G: Decimal; procedure F() T: Text var D: Decimal; begin D := 7; ClearLastError(); {body} end; }}"
    );
    al_testkit::run_in(&s, "C", "F").map(|v| al_testkit::text(Ok(v)))
}

fn refused(body: &str, reason: &str) {
    match run(body) {
        Err(Signal::Unsupported(why)) => assert!(why.to_string().contains(reason), "{body}: {why}"),
        other => panic!("{body}: {other:?}"),
    }
}

#[test]
fn the_last_error_after_a_used_false_refuses() {
    for read in ["GetLastErrorText()", "GetLastErrorText(true)", "GetLastErrorCode()"] {
        refused(
            &format!("if Evaluate(D, '<300') then; T := {read};"),
            "of an error whose text is not pinned",
        );
    }
}

#[test]
fn clearing_or_replacing_the_last_error_ends_the_refusal() {
    assert_eq!(
        run("if Evaluate(D, '<300') then; ClearLastError(); T := GetLastErrorText();").unwrap(),
        ""
    );
    assert_eq!(
        run("if Evaluate(D, '<300') then; asserterror Error('later'); T := GetLastErrorText();").unwrap(),
        "later"
    );
}

/// `=300` into a Decimal is a text the number reader rejects itself: its last error stays as it was.
#[test]
fn a_text_the_number_reader_rejects_leaves_no_mark() {
    assert_eq!(
        run("if Evaluate(D, '=300') then; T := GetLastErrorText();").unwrap(),
        ""
    );
}

#[test]
fn an_unmeasured_target_or_format_number_keeps_the_refusal() {
    for body in [
        "T := Format(Evaluate(G, '<300'));",
        "T := Format(Evaluate(D, '<300', 0));",
        "T := Format(Evaluate(D, '<300', 9));",
    ] {
        refused(body, "form not pinned by the corpus");
    }
}
