//! An isolated event's subscriber that commits and then raises (al-runner issue 10987, al-vm `isolated_commit.rs`).
//!
//! The measured shape: corpus PR 2400, `TransactionEndShapes.al`, `CommitThenError_RowsAfterTheEvent` (the committed row
//! stays, the row after the `Commit()` is rolled back, the caller sees no error; BC 27.5, 28.5 and 29.0), served under the
//! assumption `isolated-subscriber-commit-kept`. The other shapes here are not measured and keep the answer from before:
//! the store as it was when the subscriber started (corpus:"Test Isolated Event Sub Error"), with no mark.

use al_builtins::assumptions::{Assumption, take_hits};
use al_testkit::text;

/// Codeunit `C` runs `Raise(Shape)` of `Pub`, whose isolated event `Subs` handles; each routine reads rows 1 to 3 of
/// `Row` afterwards, the count and the last error.
const ISO: &str = r#"
table 50300 Row { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { } } }
codeunit 50200 Pub
{
    [IntegrationEvent(false, false, true)] local procedure OnIsolated(Shape: Integer) begin end;
    [IntegrationEvent(false, false, true)] local procedure OnInner() begin end;
    procedure Raise(Shape: Integer) begin OnIsolated(Shape); end;
    procedure RaiseInner() begin OnInner(); end;
}
codeunit 50201 Subs
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnIsolated', '', false, false)]
    local procedure Work(Shape: Integer)
    var P: Codeunit Pub;
    begin
        case Shape of
            1, 2:
                begin
                    Put(1); Commit(); Put(2);
                    if Shape = 1 then Error('fails');
                end;
            3:
                begin
                    Put(1); Commit(); Put(2); Commit(); Put(3);
                    Error('fails');
                end;
            4:
                begin
                    Put(1); CommitHere(); Put(2);
                    Error('fails');
                end;
            5:
                begin
                    Put(1); Commit(); Put(2);
                    asserterror Error('inner');
                    Put(3);
                    Error('fails');
                end;
            6:
                begin
                    P.RaiseInner();
                    Put(3);
                    Error('fails');
                end;
        end;
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnInner', '', false, false)]
    local procedure Inner()
    begin
        Put(1); Commit(); Put(2);
        Error('inner fails');
    end;
    local procedure Put(No: Integer) var R: Record Row; begin R."No." := No; R.Insert(); end;
    local procedure CommitHere() begin Commit(); end;
}
codeunit 50100 C
{
    procedure Run(Shape: Integer): Text
    var P: Codeunit Pub; R: Record Row;
    begin
        R.DeleteAll(); Commit(); ClearLastError();
        P.Raise(Shape);
        exit(Format(R.Get(1)) + Format(R.Get(2)) + Format(R.Get(3)) + Format(R.Count()) + ' ' + GetLastErrorText());
    end;
    procedure CommitThenError(): Text begin exit(Run(1)); end;
    procedure CommitNoError(): Text begin exit(Run(2)); end;
    procedure TwoCommits(): Text begin exit(Run(3)); end;
    procedure CommitInACalledProcedure(): Text begin exit(Run(4)); end;
    procedure RollbackAfterTheCommit(): Text begin exit(Run(5)); end;
    procedure NestedIsolatedEvent(): Text begin exit(Run(6)); end;
}"#;

fn run(routine: &str) -> (String, Vec<Assumption>) {
    take_hits();
    let got = text(al_testkit::run_in(ISO, "C", routine));
    (got, take_hits())
}

fn marked(hits: &[Assumption]) -> bool {
    hits.contains(&Assumption::IsolatedSubscriberCommitKept)
}

// corpus PR 2400, CommitThenError_RowsAfterTheEvent: row 1 stays, row 2 is rolled back, the last error is the
// subscriber's; a flagged answer.
#[test]
fn a_commit_then_an_error_keeps_the_committed_row() {
    let (got, hits) = run("CommitThenError");
    assert_eq!(got, "YesNoNo1 fails");
    assert!(marked(&hits), "{hits:?}");
}

// corpus PR 2400, CommitNoError_RowsAfterTheEvent (the control): both rows, no error, and no restore to mark.
#[test]
fn a_commit_without_an_error_keeps_both_rows_unmarked() {
    let (got, hits) = run("CommitNoError");
    assert_eq!(got, "YesYesNo2 ");
    assert!(!marked(&hits), "{hits:?}");
}

// Not measured: a second commit. The answer from before, every row of the subscriber undone.
#[test]
fn two_commits_then_an_error_keep_the_answer_from_before() {
    let (got, hits) = run("TwoCommits");
    assert_eq!(got, "NoNoNo0 fails");
    assert!(!marked(&hits), "{hits:?}");
}

// Not measured: the Commit() in a procedure the subscriber calls.
#[test]
fn a_commit_in_a_called_procedure_keeps_the_answer_from_before() {
    let (got, hits) = run("CommitInACalledProcedure");
    assert_eq!(got, "NoNoNo0 fails");
    assert!(!marked(&hits), "{hits:?}");
}

// Not measured: a rollback (an asserterror) inside the subscriber after its commit.
#[test]
fn a_rollback_after_the_commit_keeps_the_answer_from_before() {
    let (got, hits) = run("RollbackAfterTheCommit");
    assert_eq!(got, "NoNoNo0 fails");
    assert!(!marked(&hits), "{hits:?}");
}

// Not measured: the commit in the subscriber of an isolated event raised inside another isolated subscriber.
#[test]
fn a_commit_in_a_nested_isolated_event_keeps_the_answer_from_before() {
    let (got, hits) = run("NestedIsolatedEvent");
    assert_eq!(got, "NoNoNo0 fails");
    assert!(!marked(&hits), "{hits:?}");
}
