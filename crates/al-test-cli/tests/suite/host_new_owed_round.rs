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

/// A second `New()` after an action keeps the line the part showed before the first as xRec (probe cell M_Doc_ProcNewKey).
#[test]
fn a_second_new_after_an_action_keeps_the_line_of_before() {
    let what = "        P.OpenEdit();\n        P.New();\n        Log.Reset();\n        P.\"No.\".SetValue('N1');\n        Expect(6);\n";
    assert_eq!(FIXTURE.matches(what).count(), 1);
    let with = "        Line.\"Head No.\" := 'H1';\n        Line.\"Line No.\" := 10000;\n        Line.Insert();\n        \
        P.OpenEdit();\n        P.New();\n        P.Look.Invoke();\n        P.New();\n        Log.Reset();\n        \
        P.\"No.\".SetValue('N1');\n        foreach Step in Log.Take().Split(';') do\n            \
        if Step.StartsWith('N[') then\n                Rounds += Step;\n        \
        if Rounds <> 'N[H1]N[]N[H1]N[H1]N[]N[H1]' then\n            Error('got %1', Rounds);\n";
    let header = "    procedure EditRowNewKeyHasBlankXRec()\n    var\n        P: TestPage \"HNO Doc\";\n";
    assert_eq!(FIXTURE.matches(header).count(), 1);
    let vars = "        Line: Record \"HNO Line\";\n        Step: Text;\n        Rounds: Text;\n";
    let src = FIXTURE.replace(header, &format!("{header}{vars}")).replace(what, with);
    all_pass(run_with_deps(&[], &src));
}

/// A part with OnFindRecord on a host that went to a key before `New()`: the runner gives its OnFindRecord another xRec than
/// BC already, so the part keeps its refusal (probe cells DO_FC_empty, DO_FC_twice).
#[test]
fn a_find_record_part_after_the_host_went_to_a_key_refuses_at_new() {
    let trigger = "    trigger OnNewRecord(BelowxRec: Boolean)\n    begin\n        Log.Add('N[' + xRec.\"Head No.\" + ']');\n    end;\n\n    trigger OnAfterGetCurrRecord()";
    assert_eq!(FIXTURE.matches(trigger).count(), 1);
    let find =
        "    trigger OnFindRecord(Which: Text): Boolean\n    begin\n        exit(Rec.Find(Which));\n    end;\n\n";
    let open = "        P.OpenEdit();\n        P.New();\n        Log.Reset();\n        P.\"No.\".SetValue('N1');\n";
    assert_eq!(FIXTURE.matches(open).count(), 1);
    let moved = "        P.OpenEdit();\n        P.GoToKey('H1');\n        P.New();\n        Log.Reset();\n        P.\"No.\".SetValue('N1');\n";
    let src = FIXTURE
        .replace(trigger, &format!("{find}{trigger}"))
        .replace(open, moved);
    let outcomes = run_with_deps(&[], &src);
    assert!(
        outcomes.iter().any(|(name, o)| name.contains("EditRowNewKey")
            && matches!(o, Outcome::NotRun(why) if why.contains("host runs New()"))),
        "{outcomes:?}"
    );
}

/// The host facts the pass is not served for keep the refusal (`serves_host_new`; probe cells DO_CU_ok0, DO_CU_miss0,
/// DO_CU_dup0, LI_CU_afterHA0): DelayedInsert, a GoToKey that found no row, a `New()` that stays on the line whose insert
/// failed, and a List whose new line had an action.
#[test]
fn a_host_the_pass_is_not_measured_for_refuses() {
    let page = "PageType = Document;\n    SourceTable = \"HNO Head\";";
    let delayed = format!("{page}\n    DelayedInsert = true;");
    let list = page.replace("Document", "List");
    let open = "        P.OpenEdit();\n        P.New();\n        Log.Reset();\n        P.\"No.\".SetValue('N1');\n";
    assert!(FIXTURE.contains(page) && FIXTURE.matches(open).count() == 1);
    for (host, before_new, after_new) in [
        (delayed.as_str(), "", ""),
        (page, "if P.GoToKey('ZZ') then;", ""),
        (page, "", "P.\"No.\".SetValue('H1'); P.New();"),
        (list.as_str(), "", "P.Look.Invoke(); P.New();"),
    ] {
        let steps = open.replace("P.New();", &format!("{before_new} P.New(); {after_new}"));
        let src = FIXTURE.replacen(page, host, 1).replace(open, &steps);
        let outcomes = run_with_deps(&[], &src);
        assert!(
            outcomes.iter().any(|(name, o)| name.contains("EditRowNewKey")
                && matches!(o, Outcome::NotRun(why) if why.contains("host runs New()"))),
            "{steps}: {outcomes:?}"
        );
    }
}

/// Visible() of a part's field swallows the error of the insert it makes; the refusal names the failed insert, not a false
/// from OnInsertRecord.
#[test]
fn a_swallowed_insert_error_is_named_as_a_failed_insert() {
    let (card, plus) = (
        "PageType = Document;\n    SourceTable = \"HNO Head\";",
        "PageType = ListPlus;\n    SourceTable = \"HNO Head\";",
    );
    let key = "        key(PK; \"No.\") { Clustered = true; }\n    }\n}";
    let insert = "\n    trigger OnInsert()\n    begin\n        TestField(Name);\n    end;\n}";
    let open = "        P.OpenEdit();\n        P.New();\n        Log.Reset();\n        P.\"No.\".SetValue('N1');\n";
    let read = "        P.OpenEdit();\n        P.New();\n        P.Lines.Description.Visible();\n";
    assert!(FIXTURE.contains(card) && FIXTURE.contains(open) && FIXTURE.matches(key).count() >= 1);
    let src = FIXTURE
        .replacen(card, plus, 1)
        .replacen(key, &format!("{}{insert}", &key[..key.len() - 2]), 1)
        .replace(open, read);
    let outcomes = run_with_deps(&[], &src);
    assert!(
        outcomes.iter().any(|(name, o)| name.contains("EditRowNewKey")
            && matches!(o, Outcome::NotRun(why) if why.contains("a failed insert of the host's new row"))),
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
