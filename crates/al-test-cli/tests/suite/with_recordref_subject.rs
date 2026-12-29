//! al-runner issue 8082: a RecordRef or a FieldRef as the subject of a `with` statement. The checker accepts both
//! (al-sema `check::tests::with_over_a_recordref_or_a_fieldref`). A RecordRef runs (corpus-pr3073:"WOBFlow"/
//! F24_OtherTypes: `Open` and `Format(Number)` give the table's number; assumption with-any-subject); a FieldRef was
//! not measured, so only the test that reaches it is not run.

use al_test_cli::report::Outcome;

const OBJECTS: &str = "
    table 63130 \"Repro Entry\" { fields { field(1; \"Entry No.\"; Integer) { } field(2; Description; Text[50]) { } }
        keys { key(PK; \"Entry No.\") { } } }
    codeunit 63131 \"Repro With Members\" {
        procedure WithRecordRef() R: Text var RecRef: RecordRef; begin
            with RecRef do begin
                Open(63130);
                R := Format(Number);
                Close();
            end;
        end;
        procedure WithFieldRef(): Text var RecRef: RecordRef; FRef: FieldRef; begin
            RecRef.Open(Database::\"Repro Entry\"); FRef := RecRef.Field(2);
            with FRef do exit(Name());
        end;
        procedure Plain(): Integer begin exit(7); end;
    }
    codeunit 63132 T { Subtype = Test;
        [Test] procedure RecordRefSubject() var C: Codeunit \"Repro With Members\"; begin if C.WithRecordRef() <> '63130' then Error('x'); end;
        [Test] procedure FieldRefSubject() var C: Codeunit \"Repro With Members\"; begin C.WithFieldRef(); end;
        [Test] procedure Other() var C: Codeunit \"Repro With Members\"; begin if C.Plain() <> 7 then Error('x'); end;
    }";

#[test]
fn a_with_over_a_recordref_runs_and_only_the_test_over_a_fieldref_is_not_run() {
    let o = al_testkit::outcomes_in(OBJECTS, "T");
    let get = |n: &str| o.iter().find(|(t, _)| t == n).map(|(_, r)| r.clone()).unwrap();
    assert_eq!(get("RecordRefSubject"), Outcome::Pass, "{o:?}");
    assert!(
        matches!(get("FieldRefSubject"), Outcome::NotRun(why) if why.contains("with on a value of type")),
        "{o:?}"
    );
    assert_eq!(get("Other"), Outcome::Pass);
}
