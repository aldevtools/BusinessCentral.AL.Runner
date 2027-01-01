//! The rounds a part that shows no row owes after TestPage.New() of its host (al-runner issue 12042, `owed_round.rs` in
//! al-vm). The pinned corpus has no case with these values yet, so the fixture holds the measured ones.

use crate::user_reports::{all_pass, run_with_deps};
use al_test_cli::report::Outcome;

const FIXTURE: &str = include_str!("../fixtures/host-new-owed-round.al");

#[test]
fn part_without_a_row_has_a_blank_line_of_before_and_a_typed_name_runs_it_twice() {
    all_pass(run_with_deps(&[], FIXTURE));
}

/// A part without a link is not of the owed-round shape: `New()` refills it as before, and so keeps its refusal.
#[test]
fn a_part_without_a_link_keeps_the_refusal_at_new() {
    let link = "part(Lines; \"HNO Lines\") { ApplicationArea = All; SubPageLink = \"Head No.\" = field(\"No.\"); }";
    assert_eq!(FIXTURE.matches(link).count(), 1);
    let src = FIXTURE.replace(link, "part(Lines; \"HNO Lines\") { ApplicationArea = All; }");
    let outcomes = run_with_deps(&[], &src);
    assert!(
        outcomes.iter().any(|(name, o)| name.contains("EditRowNewKey")
            && matches!(o, Outcome::NotRun(why) if why.contains("host runs New()"))),
        "{outcomes:?}"
    );
}

/// What BC runs for the part when the host moves off the row of `New()` is measured and not implemented (runner issue 12803): a
/// move after a typed key keeps the refusal the part had without this module.
#[test]
fn a_move_after_a_typed_key_refuses() {
    let what = "        P.\"No.\".SetValue('N1');\n        Expect(6);\n";
    assert_eq!(FIXTURE.matches(what).count(), 1);
    let src = FIXTURE.replace(what, "        P.\"No.\".SetValue('N1');\n        P.Next();\n");
    let outcomes = run_with_deps(&[], &src);
    assert!(
        outcomes.iter().any(|(name, o)| name.contains("EditRowNewKey")
            && matches!(o, Outcome::NotRun(why) if why.contains("host runs New()"))),
        "{outcomes:?}"
    );
}

/// A second `New()` reads the part as it stands: BC does not store a line typed into it at that `New()` (probe cells
/// DO_CU_line, LI_CU_line), which is not implemented, so the part keeps its refusal.
#[test]
fn a_second_new_after_a_typed_part_line_refuses() {
    let what = "        P.\"No.\".SetValue('N1');\n        Expect(6);\n";
    assert_eq!(FIXTURE.matches(what).count(), 1);
    let line = "        P.Lines.Description.SetValue('x');\n        P.New();\n";
    let src = FIXTURE.replace(what, &format!("{what}{line}"));
    let outcomes = run_with_deps(&[], &src);
    assert!(
        outcomes.iter().any(|(name, o)| name.contains("EditRowNewKey")
            && matches!(o, Outcome::NotRun(why) if why.contains("host runs New()"))),
        "{outcomes:?}"
    );
}

/// Only host reads and Close are measured after the two rounds of a typed name: an action of the host refuses.
#[test]
fn a_call_after_the_rounds_of_a_typed_name_refuses() {
    let what = "        Expect(2);\n        Log.Reset();\n";
    assert_eq!(FIXTURE.matches(what).count(), 1);
    let src = FIXTURE.replace(what, "        Expect(2);\n        P.Look.Invoke();\n");
    let outcomes = run_with_deps(&[], &src);
    assert!(
        outcomes
            .iter()
            .any(|(_, o)| matches!(o, Outcome::NotRun(why) if why.contains("host runs New()"))),
        "{outcomes:?}"
    );
}
