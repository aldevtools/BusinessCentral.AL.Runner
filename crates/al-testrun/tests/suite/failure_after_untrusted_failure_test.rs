//! ADR-083 decision 1 (it replaces ADR-064's "not trusted" failure): after a test refused before it started, every later
//! failure of the codeunit is a failure whose last line names that refused test, whatever it reads, also under Function
//! isolation (decision 3). A failed test is no refused step: a later failure names it only through a manual binding it
//! left or the `Random` numbers the later test drew. A failure after a plain failure keeps main's result; a later timeout
//! keeps its own reason.

use al_sema::workspace::AppSource;
use al_testrun::isolation::TestIsolation;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};
use al_testrun::{CaseId, Outcome};

const SRC: &str = r#"
table 50440 "Untrusted Row" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { } } }
table 50441 "Untrusted Other" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { } } }

codeunit 50430 "Untrusted Then Row"
{
    Subtype = Test;
    var
        Ready: Boolean;
    [Test]
    procedure A_RefusedBeforeItSetsReady()
    begin
        Sleep(-1);
        Ready := true;
    end;
    [Test]
    procedure B_ChecksReadyThenInserts()
    var
        R: Record "Untrusted Row";
    begin
        if not Ready then Error('not ready');
        R."No." := 8;
        R.Insert();
    end;
    [Test]
    procedure C_ReadsTheRow()
    var
        R: Record "Untrusted Row";
    begin
        R.Get(8);
    end;
    [Test]
    procedure D_ReadsAnotherTableFails()
    var
        O: Record "Untrusted Other";
    begin
        if O.IsEmpty() then Error('real failure');
    end;
}

codeunit 50431 "Untrusted Then Global"
{
    Subtype = Test;
    var
        Ready: Boolean;
        Done: Boolean;
    [Test]
    procedure A_RefusedBeforeItSetsReady()
    begin
        Sleep(-1);
        Ready := true;
    end;
    [Test]
    procedure B_ChecksReadyThenSetsDone()
    begin
        if not Ready then Error('not ready');
        Done := true;
    end;
    [Test]
    procedure C_ReadsDone()
    begin
        if not Done then Error('done lost');
    end;
}

codeunit 50432 "Trusted Failure Then Row"
{
    Subtype = Test;
    [Test]
    procedure A_FailsBeforeItInserts()
    var
        R: Record "Untrusted Row";
    begin
        Error('real failure');
        R."No." := 9;
        R.Insert();
    end;
    [Test]
    procedure B_ReadsTheRow()
    var
        R: Record "Untrusted Row";
    begin
        R.Get(9);
    end;
}

codeunit 50433 "Untrusted Chain"
{
    Subtype = Test;
    var
        Ready: Boolean;
        Done: Boolean;
        Third: Boolean;
    [Test]
    procedure A_RefusedBeforeItSetsReady()
    begin
        Sleep(-1);
        Ready := true;
    end;
    [Test]
    procedure B_ChecksReadyThenSetsDone()
    begin
        if not Ready then Error('not ready');
        Done := true;
    end;
    [Test]
    procedure C_ReadsDoneThenSetsThird()
    begin
        if not Done then Error('done lost');
        Third := true;
    end;
    [Test]
    procedure D_ReadsThird()
    begin
        if not Third then Error('third lost');
    end;
}

codeunit 50434 "Untrusted Then Random"
{
    Subtype = Test;
    var
        Ready: Boolean;
    [Test]
    procedure A_RefusedBeforeItSetsReady()
    begin
        Sleep(-1);
        Ready := true;
    end;
    [Test]
    procedure B_DrawsThenChecksReady()
    var
        I: Integer;
    begin
        Randomize(5);
        I := Random(10);
        if not Ready then Error('not ready');
    end;
    [Test]
    procedure C_DrawsAndFails()
    var
        I: Integer;
    begin
        I := Random(10);
        Error('real failure');
    end;
}

codeunit 50438 "Untrusted Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnThing()
    begin
    end;
}

codeunit 50439 "Untrusted Subscriber"
{
    EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Untrusted Publisher", 'OnThing', '', false, false)]
    local procedure H()
    begin
    end;
}

codeunit 50435 "Untrusted Then Binding"
{
    Subtype = Test;
    var
        Ready: Boolean;
        Sub: Codeunit "Untrusted Subscriber";
    [Test]
    procedure A_RefusedBeforeItSetsReady()
    begin
        Sleep(-1);
        Ready := true;
    end;
    [Test]
    procedure B_BindsThenChecksReady()
    begin
        BindSubscription(Sub);
        if not Ready then Error('not ready');
        UnbindSubscription(Sub);
    end;
    [Test]
    procedure C_Fails()
    begin
        Error('real failure');
    end;
}

codeunit 50445 "Untrusted Noop"
{
    trigger OnRun()
    begin
    end;
}

codeunit 50436 "Untrusted Unknown Reach"
{
    Subtype = Test;
    var
        Ready: Boolean;
    [Test]
    procedure A_RefusedBeforeItSetsReady()
    begin
        Sleep(-1);
        Ready := true;
    end;
    [Test]
    procedure B_ChecksReadyThenRunsById()
    var
        Id: Integer;
    begin
        if not Ready then Error('not ready');
        Id := 50445;
        Codeunit.Run(Id);
    end;
    [Test]
    procedure C_Fails()
    begin
        Error('real failure');
    end;
}

codeunit 50437 "Untrusted Then Timeout"
{
    Subtype = Test;
    var
        Ready: Boolean;
        Done: Boolean;
    [Test]
    procedure A_RefusedBeforeItSetsReady()
    begin
        Sleep(-1);
        Ready := true;
    end;
    [Test]
    procedure B_ChecksReadyThenSetsDone()
    begin
        if not Ready then Error('not ready');
        Done := true;
    end;
    [Test]
    procedure C_WaitsForDone()
    begin
        if not Done then Sleep(5000);
    end;
    [Test]
    procedure D_WaitsForNothing()
    var
        I: Integer;
    begin
        if I = 0 then Sleep(5000);
    end;
}
"#;

fn run() -> CorpusRuntime {
    run_under(RunOptions::default())
}

fn run_under(opts: RunOptions) -> CorpusRuntime {
    CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), SRC.into())],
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

fn outcome(rt: &CorpusRuntime, codeunit: u32, name: &str) -> Outcome {
    rt.first_outcome(&CaseId {
        codeunit,
        name: name.into(),
    })
}

/// The last line names refused test A; `failed` lists the failed tests the line must name as well.
fn names(o: &Outcome, failed: &[&str]) -> bool {
    let Outcome::Fail(m) = o else {
        return false;
    };
    m.contains("\nran after refused test A_RefusedBeforeItSetsReady (")
        && failed.iter().all(|f| m.contains(&format!("failed test {f} (")))
        && failed.is_empty() != m.contains("failed test ")
}

#[test]
fn every_later_failure_names_the_refused_test_whatever_it_reads() {
    let rt = run();
    let a = outcome(&rt, 50430, "A_RefusedBeforeItSetsReady");
    assert!(matches!(&a, Outcome::NotRun(m) if m.contains("Sleep")), "{a:?}");
    for (cu, test) in [
        (50430, "B_ChecksReadyThenInserts"),
        (50430, "C_ReadsTheRow"),
        (50430, "D_ReadsAnotherTableFails"),
        (50431, "B_ChecksReadyThenSetsDone"),
        (50431, "C_ReadsDone"),
        (50433, "C_ReadsDoneThenSetsThird"),
        (50433, "D_ReadsThird"),
        (50436, "C_Fails"),
    ] {
        let o = outcome(&rt, cu, test);
        assert!(names(&o, &[]), "{cu} {test}: {o:?}");
    }
}

#[test]
fn a_failure_after_a_trusted_failure_keeps_its_result() {
    let rt = run();
    let a = outcome(&rt, 50432, "A_FailsBeforeItInserts");
    assert_eq!(a, Outcome::Fail("real failure".into()));
    let b = outcome(&rt, 50432, "B_ReadsTheRow");
    assert!(
        matches!(&b, Outcome::Fail(m) if m.contains("does not exist") && !m.contains("\nran after ")),
        "{b:?}"
    );
}

/// Decision 3 (owner answer 3): under Function isolation the later failure names the refused test too.
#[test]
fn under_function_isolation_a_later_failure_names_the_refused_test_too() {
    let rt = run_under(RunOptions {
        isolation: Some(TestIsolation::Function),
        ..RunOptions::default()
    });
    let c = outcome(&rt, 50430, "C_ReadsTheRow");
    assert!(names(&c, &[]), "{c:?}");
}

/// A later test that draws from the `Random` sequence after a failed test that could draw: its failure also names that
/// failed test (main's draw check, kept as a mark).
#[test]
fn a_draw_after_a_failure_that_draws_names_the_failed_test() {
    let rt = run();
    let c = outcome(&rt, 50434, "C_DrawsAndFails");
    assert!(names(&c, &["B_DrawsThenChecksReady"]), "{c:?}");
}

/// A failed test whose manual binding sits in a global of the test codeunit: the later test starts with it as on BC
/// (`binding-after-failed-test`, corpus PR 1465), so the later failure names only the refused test.
#[test]
fn a_binding_a_failure_left_in_a_global_names_only_the_refused_test() {
    let rt = run();
    let c = outcome(&rt, 50435, "C_Fails");
    assert!(names(&c, &[]), "{c:?}");
}

const LIMIT: &str = "the test used more than the time limit of 1 s";

/// A later timeout keeps its own reason (decision 1: a test refused itself is not run with its own reason).
#[test]
fn a_later_timeout_keeps_its_own_reason() {
    let rt = run_under(RunOptions {
        test_time_limit: Some(std::time::Duration::from_secs(1)),
        ..RunOptions::default()
    });
    for test in ["C_WaitsForDone", "D_WaitsForNothing"] {
        let o = outcome(&rt, 50437, test);
        assert!(
            matches!(&o, Outcome::NotRun(m) if m.starts_with(LIMIT)),
            "{test}: {o:?}"
        );
    }
}
