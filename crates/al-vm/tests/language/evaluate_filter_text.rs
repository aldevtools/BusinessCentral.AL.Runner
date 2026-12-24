//! `Evaluate` of a filter text into a number (al-runner issue 8219): which calls run through the assumption
//! `evaluate-number-filter-texts` and which stay refused. The values are pinned by corpus:"LT ECF Evaluate Tests" and measured by
//! corpus PR 2740.

use al_builtins::assumptions::{Assumption, clear_hits, take_hits};
use al_builtins::native::Signal;

/// Runs `body` in a procedure with the locals `D`, `A` and `T`, the value parameter `V` and the global `G`, and answers its text
/// and whether it ran through the assumption.
fn run(body: &str) -> (Result<String, Signal>, bool) {
    let s = format!(
        "codeunit 50101 C {{ var G: Decimal; \
         procedure F(): Text var X: array[2] of Decimal; begin exit(P(X)); end; \
         local procedure P(V: array[2] of Decimal) T: Text var D: Decimal; A: array[2] of Decimal; \
         begin D := 7; ClearLastError(); {body} end; }}"
    );
    clear_hits();
    let answer = al_testkit::run_in(&s, "C", "F").map(|v| al_testkit::text(Ok(v)));
    (answer, take_hits().contains(&Assumption::EvaluateNumberFilterTexts))
}

#[track_caller]
fn answers(body: &str, text: &str, marked: bool) {
    let (answer, hit) = run(body);
    assert_eq!((answer.expect(body).as_str(), hit), (text, marked), "{body}");
}

#[test]
fn a_pinned_text_into_a_pinned_target_runs_without_the_mark() {
    answers("T := Format(Evaluate(D, '<300')) + Format(D);", "No7", false);
    answers(
        "asserterror Evaluate(D, '<300'); T := GetLastErrorText();",
        "The value \"<300\" can't be evaluated into type Decimal.",
        false,
    );
}

#[test]
fn another_text_or_target_marks_the_assumption() {
    for call in [
        "Evaluate(D, '<5')",
        "Evaluate(D, '>')",
        "Evaluate(G, '<300')",
        "Evaluate(A[1], '<300')",
    ] {
        answers(&format!("T := Format({call});"), "No", true);
    }
}

/// The pin does not read the last error a used result of false leaves; corpus PR 2740 does (`NumberTexts_Local`).
#[test]
fn only_a_reader_of_the_last_error_marks_a_pinned_call() {
    for read in ["GetLastErrorText()", "GetLastErrorCode()"] {
        answers(&format!("if Evaluate(D, '<300') then; T := {read};"), "", true);
    }
    answers(
        "asserterror Error('earlier'); if Evaluate(D, '<300') then; T := GetLastErrorText();",
        "earlier",
        true,
    );
    answers(
        "if Evaluate(D, '<300') then; ClearLastError(); T := GetLastErrorText();",
        "",
        false,
    );
    answers(
        "if Evaluate(D, '<300') then; asserterror Error('later'); T := GetLastErrorText();",
        "later",
        false,
    );
}

/// `=300` into a Decimal is a text the number reader rejects itself: main's answer stays.
#[test]
fn a_text_the_number_reader_rejects_leaves_no_mark() {
    answers("if Evaluate(D, '=300') then; T := GetLastErrorText();", "", false);
}

#[test]
fn an_unmeasured_target_text_or_format_number_keeps_the_refusal() {
    for call in [
        "Evaluate(V[1], '<300')",
        "Evaluate(D, '<300', 0)",
        "Evaluate(D, '<300', 9)",
        "Evaluate(D, '< 300')",
        "Evaluate(D, '<+300')",
    ] {
        match run(&format!("T := Format({call});")) {
            (Err(Signal::Unsupported(why)), false) => {
                assert!(why.to_string().contains("not pinned by the corpus"), "{call}: {why}")
            }
            other => panic!("{call}: {other:?}"),
        }
    }
}
