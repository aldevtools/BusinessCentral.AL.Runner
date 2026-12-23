//! An isolated event's subscriber that fails (al-runner issue 10987, al-vm `isolated_commit.rs`), in the shapes that need a test run: under
//! TransactionModel::None, where the subscriber has a transaction that the test body does not have (corpus PR 2466,
//! IsolatedSubscriberMoreCommits.al, "TxB Ic Tests", cells N1 and N5 and their controls), and with a session the subscriber starts
//! (corpus PR 2455, IsolatedSubscriberRunCommits.al, "TxB Run Session Tests", S1 to S3). The answer is the last error, then the rows.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::isolation::TestIsolation;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const OBJECTS: &str = r#"
table 50790 "OT Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 50791 "OT Publisher"
{
    procedure Raise(Cell: Code[10])
    begin
        OnCell(Cell);
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnCell(Cell: Code[10])
    begin
    end;
}
codeunit 50792 "OT Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"OT Publisher", 'OnCell', '', false, false)]
    local procedure OnCell(Cell: Code[10])
    var
        Row: Record "OT Row";
        SessionId: Integer;
    begin
        if Cell = 'S2' then begin
            Row.Id := 10;
            Row.Insert();
            Commit();
        end;
        case Cell of
            'N1', 'KN1':
                Codeunit.Run(Codeunit::"OT X30");
            'S1', 'S2', 'S3':
                StartSession(SessionId, Codeunit::"OT X30", CompanyName());
        end;
        Row.Id := 20;
        Row.Insert();
        if Cell in ['N1', 'N5', 'S1', 'S2'] then
            Error('fails');
    end;
}
codeunit 50793 "OT X30"
{
    trigger OnRun()
    var
        Row: Record "OT Row";
    begin
        Row.Id := 30;
        Row.Insert();
    end;
}
codeunit 50794 "OT Seeder"
{
    trigger OnRun()
    var
        Row: Record "OT Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
    end;
}
codeunit 50795 "OT Tests"
{
    Subtype = Test;

    local procedure Check(Cell: Code[10]; Expected: Text)
    var
        Row: Record "OT Row";
        Publisher: Codeunit "OT Publisher";
        Got: Text;
    begin
        if not Codeunit.Run(Codeunit::"OT Seeder") then
            Error('not seeded: %1', GetLastErrorText());
        ClearLastError();
        Publisher.Raise(Cell);
        Got := GetLastErrorText() + ':';
        if Row.FindSet() then
            repeat
                Got += ' ' + Format(Row.Id);
            until Row.Next() = 0;
        if Got <> Expected then
            Error('expected %1, got %2', Expected, Got);
    end;

    [Test] [TransactionModel(TransactionModel::None)] procedure N1() begin Check('N1', 'fails: 1'); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure KN1() begin Check('KN1', ': 1 20 30'); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N5() begin Check('N5', 'fails: 1'); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure KN5() begin Check('KN5', ': 1 20'); end;
    // The TryFunction's result is used: the try refuses the subscriber's write and the event swallows that error (corpus PR 2514, T6).
    [Test] [TransactionModel(TransactionModel::None)]
    procedure TryN5()
    var
        Row: Record "OT Row";
    begin
        if not Codeunit.Run(Codeunit::"OT Seeder") then
            Error('not seeded: %1', GetLastErrorText());
        if not TryRaise('KN5') then
            Error('the TryFunction returned false');
        if Row.Count() <> 1 then
            Error('%1 rows', Row.Count());
        if GetLastErrorCode() <> 'TryFunctionWrite' then
            Error('%1', GetLastErrorCode());
    end;
    [TryFunction]
    local procedure TryRaise(Cell: Code[10]) var Publisher: Codeunit "OT Publisher"; begin Publisher.Raise(Cell); end;
    [Test] procedure S1() begin Check('S1', 'fails: 1 30'); end;
    [Test] procedure S2() begin Check('S2', 'fails: 1 10 30'); end;
    [Test] procedure S3() begin Check('S3', ': 1 20 30'); end;
}
"#;

fn run(allow_write_in_try_functions: bool) -> CorpusRuntime {
    let opts = RunOptions {
        isolation: Some(TestIsolation::Disabled),
        allow_write_in_try_functions,
        ..Default::default()
    };
    CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), OBJECTS.to_string())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &opts,
    )
}

/// Where writes in a TryFunction are allowed, the used try changes nothing: the subscriber writes in its own transaction (corpus PR 2533,
/// TryWriteEvents.al, W1). `TryN5` expects the refusal of the default mode, so its failure says the row is there.
#[test]
fn issue_11124_a_used_try_that_may_write_keeps_the_subscribers_own_transaction() {
    let rt = run(true);
    let results = rt.results();
    let r = results.iter().find(|r| r.test == "TryN5").expect("TryN5");
    assert_eq!(r.outcome, Outcome::Fail("2 rows".into()));
    let flagged = (r.assumptions.iter()).any(|a| a.info().id == "isolated-subscriber-own-transaction");
    assert!(flagged, "{:?}", r.assumptions);
}

#[test]
fn issue_10987_an_isolated_subscriber_has_its_own_transaction_and_keeps_a_sessions_commit() {
    let rt = run(false);
    let mut wrong = Vec::new();
    for (cell, id) in [
        ("N1", Some("isolated-subscriber-own-transaction")),
        ("KN1", Some("isolated-subscriber-own-transaction")),
        ("N5", Some("isolated-subscriber-own-transaction")),
        ("KN5", Some("isolated-subscriber-own-transaction")),
        ("TryN5", Some("isolated-subscriber-own-transaction")),
        ("S1", Some("isolated-subscriber-commit-kept")),
        ("S2", Some("isolated-subscriber-commit-kept")),
        ("S3", None),
    ] {
        let results = rt.results();
        let r = results.iter().find(|r| r.test == cell).expect(cell);
        let ids: Vec<&str> = r
            .assumptions
            .iter()
            .map(|a| a.info().id)
            .filter(|i| i.starts_with("isolated-subscriber-"))
            .collect();
        if r.outcome != Outcome::Pass || ids != id.into_iter().collect::<Vec<_>>() {
            wrong.push(format!("{cell}: {:?} {ids:?}", r.outcome));
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}
