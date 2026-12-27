//! A `Message` or `Confirm` in a Codeunit.Run whose result the OnRun of a test codeunit uses (assumption
//! `unhandled-ui-in-test-onrun`; the local reading in the file header of corpus:"LT DO Msg" and corpus:"LT DO Confirm",
//! `codeunits/run-onrun/DiscoveryOnRun.al`:35-38): the Run returns false and the error text is the one of an unhandled
//! dialog in a test method. Every other dialog outside a test method stays refused.

use super::refused_chain_link::{outcome, outcomes_over};
use al_testrun::Outcome;

const NO_DEP: &str = "codeunit 50999 \"Dep Nothing\" { }";

/// What `Try.Run()` of a codeunit that raises `dialog` gives in the OnRun of a test codeunit, and in a test method.
fn source(dialog: &str, guarded: bool) -> String {
    let call = if guarded { "Ok := Try.Run();" } else { "Try.Run();" };
    format!(
        r#"
table 52100 "Seen" {{ fields {{ field(1; K; Code[10]) {{ }} field(2; Info; Text[250]) {{ }} }} keys {{ key(PK; K) {{ Clustered = true; }} }} }}
codeunit 52101 "Try Dialog"
{{
    trigger OnRun()
    begin
        {dialog}
    end;
    procedure Answer(): Boolean begin exit(Reply); end;
    var Reply: Boolean;
}}
codeunit 52102 "Dialog In OnRun"
{{
    Subtype = Test;
    trigger OnRun()
    var Row: Record "Seen"; Try: Codeunit "Try Dialog"; Ok: Boolean;
    begin
        ClearLastError();
        {call}
        Row.K := 'RESULT';
        Row.Info := Format(Ok) + '|' + Format(Try.Answer()) + '|' + GetLastErrorText() + '|' + GetLastErrorCode();
        Row.Insert();
    end;
    [Test]
    procedure Reads()
    var Row: Record "Seen";
    begin
        Row.Get('RESULT');
        if Row.Info <> 'No|No|{expected}|MissingUIHandler' then Error(Row.Info);
    end;
}}
"#,
        dialog = dialog,
        call = call,
        expected = "EXPECTED"
    )
}

#[test]
fn a_message_in_a_guarded_run_of_the_on_run_is_an_unhandled_dialog_the_run_returns_false_for() {
    let src = source("Message('G message');", true).replace("EXPECTED", "Unhandled UI: Message G message");
    let o = outcomes_over(&src, NO_DEP);
    assert_eq!(outcome(&o, "Reads"), &Outcome::Pass, "{o:?}");
}

#[test]
fn a_confirm_in_a_guarded_run_of_the_on_run_is_an_unhandled_dialog_and_the_answer_stays_no() {
    let src =
        source("Reply := Confirm('H confirm?', true);", true).replace("EXPECTED", "Unhandled UI: Confirm H confirm?");
    let o = outcomes_over(&src, NO_DEP);
    assert_eq!(outcome(&o, "Reads"), &Outcome::Pass, "{o:?}");
}

#[test]
fn a_strmenu_in_a_guarded_run_of_the_on_run_is_an_unhandled_dialog_with_the_options_only() {
    let src = source("if StrMenu('a,b', 1, 'pick') > 0 then;", true).replace("EXPECTED", "Unhandled UI: StrMenu a,b");
    let o = outcomes_over(&src, NO_DEP);
    assert_eq!(outcome(&o, "Reads"), &Outcome::Pass, "{o:?}");
}

/// Neighbors that stay refused: a run whose result nobody uses (the local reading is that such a codeunit gets no result).
#[test]
fn a_dialog_in_an_unguarded_run_stays_refused() {
    for (dialog, guarded) in [
        ("Message('G message');", false),
        ("Reply := Confirm('H confirm?', true);", false),
        ("if StrMenu('a,b') > 0 then;", false),
    ] {
        let o = outcomes_over(&source(dialog, guarded).replace("EXPECTED", "x"), NO_DEP);
        assert!(
            matches!(outcome(&o, "Reads"), Outcome::NotRun(_) | Outcome::Fail(_)),
            "{dialog} (guarded {guarded}): {o:?}"
        );
        assert!(
            format!("{o:?}").contains("outside a test method"),
            "{dialog} (guarded {guarded}): {o:?}"
        );
    }
}
