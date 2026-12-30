//! An isolated event's subscriber that commits and then raises (al-runner issue 10987, al-vm `isolated_commit.rs`).
//!
//! The rule: the error undoes the subscriber's writes since the last Commit, and every Commit is durable (corpus PR
//! 2400, `TransactionEndShapes.al`, `CommitThenError_RowsAfterTheEvent`; corpus PR 2405 (merged, not yet pinned),
//! corpus-pr2405:"TxB Event Tests", `IsolatedCommitBoundaries.al`, the H cells, reproduced in `isolated_subscriber_cells.rs`), served under
//! the assumption `isolated-subscriber-commit-kept`. The shapes here are the first ones the runner met; a write of a
//! demo table inside the subscriber is the one shape no cell reaches and keeps the answer from before, the store as it
//! was when the subscriber started, with no mark.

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

// Two commits: both are durable, the row after the second is undone (the rule; corpus PR 2405 (merged, not yet pinned)
// Session_StartSession_TwoCommitsThenError_BothCommittedRowsStay for a session).
#[test]
fn two_commits_then_an_error_keep_both_commits() {
    let (got, hits) = run("TwoCommits");
    assert_eq!(got, "YesYesNo2 fails");
    assert!(marked(&hits), "{hits:?}");
}

// The Commit() in a procedure the subscriber calls: the same as in its body (corpus PR 2405 (merged, not yet pinned) H1b-H1d).
#[test]
fn a_commit_in_a_called_procedure_keeps_the_committed_row() {
    let (got, hits) = run("CommitInACalledProcedure");
    assert_eq!(got, "YesNoNo1 fails");
    assert!(marked(&hits), "{hits:?}");
}

// An asserterror inside the subscriber after its commit undoes nothing committed; the error then undoes rows 2 and 3.
#[test]
fn a_rollback_after_the_commit_keeps_the_committed_row() {
    let (got, hits) = run("RollbackAfterTheCommit");
    assert_eq!(got, "YesNoNo1 fails");
    assert!(marked(&hits), "{hits:?}");
}

// The commit in the subscriber of an isolated event raised inside another isolated subscriber is durable for the outer
// one too (corpus PR 2405 (merged, not yet pinned) IsolatedEvent_Commit_NestedInnerCommitsThenFails_InnerCommittedRowStays): row 1 stays after both errors.
#[test]
fn a_commit_in_a_nested_isolated_event_stays_after_the_outer_error() {
    let (got, hits) = run("NestedIsolatedEvent");
    assert_eq!(got, "YesNoNo1 fails");
    assert!(marked(&hits), "{hits:?}");
}

/// Table `Demo` is a demo table (`Engine::demo_tables`); codeunit `D` commits row 1 of `Demo` as the caller and raises the
/// isolated event of `DPub`, whose subscriber writes `Demo` (`Shape` 1) or not (`Shape` 2), or raises a nested isolated event
/// after its commit whose subscriber writes `Demo` and fails (`Shape` 3), commits, inserts row 20 of `Row` and raises. Each routine returns rows 2 and 3 of `Demo` and rows 10 and 20 of `Row`.
const DEMO: &str = r#"
table 50300 Row { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { } } }
table 50301 Demo { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { } } }
codeunit 50200 DPub
{
    [IntegrationEvent(false, false, true)] local procedure OnIsolated(Shape: Integer) begin end;
    procedure Raise(Shape: Integer) begin OnIsolated(Shape); end;
    [IntegrationEvent(false, false, true)] local procedure OnInner() begin end;
    procedure RaiseInner() begin OnInner(); end;
}
codeunit 50201 DSubs
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::DPub, 'OnIsolated', '', false, false)]
    local procedure Work(Shape: Integer)
    var D: Record Demo; R: Record Row; P: Codeunit DPub;
    begin
        if Shape = 1 then begin D."No." := 2; D.Insert(); end;
        R."No." := 10; R.Insert();
        Commit();
        if Shape = 1 then begin D."No." := 3; D.Insert(); end;
        if Shape = 3 then P.RaiseInner();
        R."No." := 20; R.Insert();
        Error('fails');
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::DPub, 'OnInner', '', false, false)]
    local procedure Inner()
    var D: Record Demo;
    begin
        D."No." := 3; D.Insert();
        Error('inner fails');
    end;
}
codeunit 50100 D
{
    procedure Run(Shape: Integer): Text
    var P: Codeunit DPub; D: Record Demo; R: Record Row;
    begin
        D."No." := 1; D.Insert(); Commit();
        P.Raise(Shape);
        exit(Format(D.Get(2)) + Format(D.Get(3)) + Format(R.Get(10)) + Format(R.Get(20)));
    end;
    procedure DemoWrittenInside(): Text begin exit(Run(1)); end;
    procedure DemoWrittenBeforeOnly(): Text begin exit(Run(2)); end;
    procedure DemoWrittenInRolledBackInner(): Text begin exit(Run(3)); end;
}"#;

/// Routine `routine` of `D` with table `Demo` a demo table.
fn run_demo(routine: &str) -> (String, Vec<Assumption>) {
    let l = al_testkit::compile(DEMO);
    let mut engine = al_testkit::engine(&l);
    let t = l.program.objects.iter().position(|o| o.name == "Demo").unwrap();
    std::sync::Arc::get_mut(&mut engine).unwrap().demo_tables.insert(t);
    let oi = l.program.objects.iter().position(|o| o.name == "D").unwrap();
    let ri = l.program.objects[oi]
        .routines
        .iter()
        .position(|r| r.name == routine)
        .unwrap();
    let mut s = al_vm::Session::new(engine.clone());
    let inst = s.instance(oi);
    take_hits();
    let got = text(s.call(oi, ri, inst, vec![]).map(|(v, _)| v));
    (got, take_hits())
}

// Review of al-runner PR 10992, HIGH 5: no cell reaches the runner's demo-table bookkeeping. A subscriber that writes a demo
// table the caller wrote before (the table already marked when it starts) keeps the answer from before: its error puts back
// the store from its start, so neither demo row 2 (before its Commit) nor row 10 stays. No mark.
#[test]
fn a_demo_table_written_inside_the_subscriber_keeps_the_answer_from_before() {
    let (got, hits) = run_demo("DemoWrittenInside");
    assert_eq!(got, "NoNoNoNo");
    assert!(!marked(&hits), "{hits:?}");
}

// The same when the demo write is a nested isolated subscriber's that its own error already undid: putting the store back for the
// inner one does not make the outer one forget the write.
#[test]
fn a_demo_table_written_in_a_nested_subscriber_that_failed_keeps_the_answer_from_before() {
    let (got, hits) = run_demo("DemoWrittenInRolledBackInner");
    assert_eq!(got, "NoNoNoNo");
    assert!(!marked(&hits), "{hits:?}");
}

// The caller's demo write before the raise is no write inside the subscriber: the rule serves it (row 10 committed stays).
#[test]
fn a_demo_table_written_by_the_caller_only_follows_the_rule() {
    let (got, hits) = run_demo("DemoWrittenBeforeOnly");
    assert_eq!(got, "NoNoYesNo");
    assert!(marked(&hits), "{hits:?}");
}
