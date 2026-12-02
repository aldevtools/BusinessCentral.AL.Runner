// The scans of production code stop at the first `#[cfg(test)]` of a file; a test module in a file of its own starts with one.
#[cfg(test)]
use super::*;
use al_builtins::value::Value;
use al_sema::workspace::AppSource;

/// The Test Runner app's shape, cut down: its two tables, `Test Suite Mgt.`.RunNextTest and a runner codeunit that reads
/// its codeunit from the "Test Method Line" rows (as 130450 does, `TestRunnerMgt.Codeunit.al:25-58`) and stamps the
/// method lines with the clock around each test (`:83-144`), so their rows differ from run to run.
const RUNNER_APP: &str = r#"
table 130450 "Test Method Line"
{
    fields
    {
        field(1; "Test Suite"; Code[10]) { }
        field(2; "Line No."; Integer) { AutoIncrement = true; }
        field(3; "Line Type"; Option) { OptionMembers = "Codeunit","Function"; }
        field(4; "Test Codeunit"; Integer) { }
        field(5; Name; Text[128]) { }
        field(6; "Function"; Text[128]) { }
        field(7; Run; Boolean) { }
        field(8; Result; Option) { OptionMembers = " ",Failure,Success,Skipped; }
        field(10; "Start Time"; DateTime) { }
        field(11; "Finish Time"; DateTime) { }
        field(12; Level; Integer) { }
    }
    keys { key(PK; "Test Suite", "Line No.") { } }
}

table 130451 "AL Test Suite"
{
    fields
    {
        field(1; Name; Code[10]) { }
        field(8; "Test Runner Id"; Integer) { }
    }
    keys { key(PK; Name) { } }
}

codeunit 130456 "Test Suite Mgt."
{
    procedure RunNextTest(var TestMethodLine: Record "Test Method Line"): Boolean
    var
        Suite: Record "AL Test Suite";
    begin
        Suite.Get(TestMethodLine."Test Suite");
        TestMethodLine.Reset();
        TestMethodLine.SetRange("Test Suite", Suite.Name);
        TestMethodLine.SetRange("Line Type", TestMethodLine."Line Type"::Codeunit);
        if not TestMethodLine.FindFirst() then
            exit(false);
        Codeunit.Run(Suite."Test Runner Id", TestMethodLine);
        exit(true);
    end;
}

codeunit 130460 "Rows Runner"
{
    Subtype = TestRunner;
    TableNo = "Test Method Line";
    TestIsolation = Codeunit;

    trigger OnRun()
    begin
        Codeunit.Run(Rec."Test Codeunit");
    end;

    trigger OnBeforeTestRun(CodeunitId: Integer; CodeunitName: Text; FunctionName: Text; FunctionTestPermissions: TestPermissions): Boolean
    var
        L: Record "Test Method Line";
    begin
        if (FunctionName = '') or (FunctionName = 'OnRun') then
            exit(true);
        L.SetRange("Test Codeunit", CodeunitId);
        L.SetRange("Function", FunctionName);
        if L.FindFirst() then begin
            L."Start Time" := CurrentDateTime();
            L.Modify();
        end;
        exit(true);
    end;

    trigger OnAfterTestRun(CodeunitId: Integer; CodeunitName: Text; FunctionName: Text; FunctionTestPermissions: TestPermissions; IsSuccess: Boolean)
    var
        L: Record "Test Method Line";
    begin
        if (FunctionName = '') or (FunctionName = 'OnRun') then
            exit;
        L.SetRange("Test Codeunit", CodeunitId);
        L.SetRange("Function", FunctionName);
        if L.FindFirst() then begin
            L."Finish Time" := CurrentDateTime();
            if IsSuccess then
                L.Result := L.Result::Success
            else
                L.Result := L.Result::Failure;
            L.Modify();
        end;
        Commit();
    end;
}

table 60470 "Spec Row"
{
    fields { field(1; No; Integer) { } }
    keys { key(PK; No) { } }
}
"#;

/// A test codeunit with one test whose body is `body`.
fn test_codeunit(id: u32, body: &str) -> String {
    format!(
        r#"
codeunit {id} "Spec Tests {id}"
{{
    Subtype = Test;

    [Test]
    procedure TheTest()
    var
        L: Record "Test Method Line";
        Row: Record "Spec Row";
        A: BigInteger;
        B: BigInteger;
    begin
        {body}
    end;
}}
"#
    )
}

/// The compiled apps of `src` with the runner app.
fn compiled(src: &str) -> (Arc<Engine>, Lowered) {
    let (ws, l) = al_sema::lower::compile(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("runner.al".into(), RUNNER_APP.into()), ("f.al".into(), src.into())],
        }],
        &Default::default(),
    );
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let engine = Engine::new(l.program.clone(), Vec::new().into_iter().collect());
    (engine, l)
}

fn codeunit(l: &Lowered, id: u32) -> usize {
    object(l, id, al_ir::ObjKind::Codeunit)
}

fn table(l: &Lowered, id: u32) -> usize {
    object(l, id, al_ir::ObjKind::Table)
}

fn object(l: &Lowered, id: u32, kind: al_ir::ObjKind) -> usize {
    (l.program.objects.iter())
        .position(|o| o.id == Some(id) && o.kind == kind)
        .unwrap()
}

/// The outcomes of test codeunit `test` run through the runner from `baseline`.
fn run_from(
    engine: &Arc<Engine>,
    l: &Lowered,
    test: u32,
    baseline: Option<&al_vm::Baseline>,
) -> Vec<(String, Outcome)> {
    let mut scratch = Scratch {
        runner: Some(codeunit(l, 130460)),
        ..Scratch::new(crate::host::RunClock::begin())
    };
    run::run_codeunit_core(
        engine,
        l,
        codeunit(l, test),
        baseline,
        TestIsolation::Codeunit,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut Vec::new(),
        &mut scratch,
        None,
        false,
    )
}

/// A baseline whose "Test Method Line" holds `n` lines of an earlier codeunit, as a carry chain hands them on.
fn baseline_with_lines(engine: &Arc<Engine>, l: &Lowered, n: i32) -> al_vm::Baseline {
    let table = table(l, 130450);
    let mut s = Session::new(engine.clone());
    for i in 1..=n {
        s.insert_row(
            table,
            &[
                (1, Value::Text("DEFAULT".to_string().into())),
                (2, Value::Integer(i * 10_000)),
                (4, Value::Integer(60999)),
                (6, Value::Text(format!("Earlier{i}").into())),
            ],
        )
        .expect("a line");
    }
    s.commit_transaction();
    s.capture_baseline()
}

fn pass() -> Vec<(String, Outcome)> {
    vec![("TheTest".to_string(), Outcome::Pass)]
}

// ADR-066 decision 4: a test whose own code reads or writes the Test Runner's rows is not run (on BC the table holds
// the other codeunits' lines too); the runner's own triggers around it read and write them freely.
#[test]
fn a_test_that_reads_the_runner_rows_is_not_run() {
    let (engine, l) = compiled(&test_codeunit(60472, "if L.FindFirst() then;"));
    let out = run_from(&engine, &l, 60472, None);
    assert_eq!(out.len(), 1);
    match &out[0].1 {
        Outcome::NotRun(why) => assert!(why.contains("Test Method Line") && why.contains("ADR-066"), "{why}"),
        other => panic!("{other:?}"),
    }
}

// ADR-083 decision 2: the OnRun that reads the runner's rows is refused, and the tests run after it; a failure names it.
#[test]
fn a_test_codeunit_whose_on_run_reads_the_runner_rows_runs_its_tests_after_it() {
    let src = test_codeunit(60473, "Error('x');").replace(
        "Subtype = Test;",
        "Subtype = Test;\n    trigger OnRun() var S: Record \"AL Test Suite\"; begin if S.IsEmpty() then; end;",
    );
    let (engine, l) = compiled(&src);
    let out = run_from(&engine, &l, 60473, None);
    match &out[0].1 {
        Outcome::Fail(m) => assert!(
            m.starts_with("x\nran after refused OnRun (OnRun:") && m.contains("AL Test Suite"),
            "{m}"
        ),
        other => panic!("{other:?}"),
    }
}

// The SQL counters: the reset runs before any AL code of the unit can read a counter, and AL sees only differences of
// two reads (al-builtins `sqlcount.rs`), so a difference a test takes is the same whatever the reset deleted.
#[test]
fn a_counter_difference_in_a_test_is_the_same_whatever_rows_the_reset_deleted() {
    let body = "A := SessionInformation.SqlStatementsExecuted();
        B := SessionInformation.SqlStatementsExecuted();
        if B - A <> 0 then Error('the counter moved with no work between');
        Row.No := 1;
        Row.Insert();
        Commit();
        A := SessionInformation.SqlStatementsExecuted();
        Row.Get(1);
        B := SessionInformation.SqlStatementsExecuted();
        if not (B > A) then Error('a Get after a Commit sent no statement');";
    let (engine, l) = compiled(&test_codeunit(60478, body));
    let none = run_from(&engine, &l, 60478, None);
    assert_eq!(none, pass());
    for n in [1, 40] {
        let earlier = baseline_with_lines(&engine, &l, n);
        assert_eq!(run_from(&engine, &l, 60478, Some(&earlier)), none, "{n} earlier lines");
    }
}

/// A SingleInstance cache whose setup ask turns on the insert event of "Test Method Line" after its Checked latch (review round
/// 1 of PR 9703), and a test codeunit for the rows.
const TRUE_FOR_ROWS: &str = r#"
codeunit 60479 "Rows Cache"
{
    SingleInstance = true;
    var Checked: Boolean;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if not Checked then
            Checked := true;
        if TableId = Database::"Test Method Line" then
            OnDatabaseInsert := true;
    end;
}
"#;

// While a cache kept through entry partner-login-wrapper-empty-cache is in the session, a setup ask of the Test Runner's
// tables that turns on a database event while that cache's state is read refuses the unit's rows (the wrapper probe
// measured no such answer); with no such cache the same answer writes them as before.
#[test]
fn a_kept_wrapper_cache_session_whose_ask_turns_on_runner_table_events_refuses_the_rows() {
    let src = format!("{TRUE_FOR_ROWS}{}", test_codeunit(60480, ""));
    let (engine, l) = compiled(&src);
    let (runner, test, cache) = (codeunit(&l, 130460), codeunit(&l, 60480), codeunit(&l, 60479));
    let mut plain = Session::new(engine.clone());
    assert!(super::suite_rows::write(&mut plain, runner, test, &[]).is_ok());
    let mut s = kept_session(&engine, &l, cache);
    let why = super::suite_rows::write(&mut s, runner, test, &[])
        .map(|_| ())
        .expect_err("refused");
    assert!(
        why.starts_with("writing the test runner's rows was refused") && why.contains("\"Test Method Line\""),
        "{why}"
    );
}

// A kept cache whose answer for the runner's tables reads none of its state gives the answer main gives: the rows are
// written.
#[test]
fn a_kept_cache_whose_runner_table_answer_reads_no_state_keeps_the_rows() {
    let src = format!(
        "{}{}",
        TRUE_FOR_ROWS.replace("if not Checked then\n", ""),
        test_codeunit(60480, "")
    );
    let (engine, l) = compiled(&src);
    let (runner, test, cache) = (codeunit(&l, 130460), codeunit(&l, 60480), codeunit(&l, 60479));
    let mut s = kept_session(&engine, &l, cache);
    assert!(super::suite_rows::write(&mut s, runner, test, &[]).is_ok());
}

/// A stand-in of Microsoft's Backup Management that turns on every database event of every table.
const BACKUP: &str = r#"
codeunit 60481 "Backup Stand-in"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        OnDatabaseInsert := true;
        OnDatabaseModify := true;
        OnDatabaseDelete := true;
        OnDatabaseRename := true;
    end;
}
"#;

/// A cache whose setup subscriber reads its state only for its own table and leaves the answer as it gets it.
const QUIET_CACHE: &str = r#"
codeunit 60482 "Quiet Cache"
{
    SingleInstance = true;
    var Checked: Boolean;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId <> Database::"Spec Row" then
            exit;
        if Checked then
            exit;
        Checked := true;
    end;

    procedure IsOn(): Boolean
    begin
        exit(Checked);
    end;
}
"#;

/// A codeunit with no state of its own whose setup subscriber answers from the cache's procedure.
const GETTER: &str = r#"
codeunit 60483 "Cache Reader"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Cache: Codeunit "Quiet Cache";
    begin
        if TableId = Database::"Test Method Line" then
            OnDatabaseDelete := Cache.IsOn();
    end;
}
"#;

/// A session that asked the setup of "Spec Row" (making the single instances) and then marked `cache` kept through entry
/// partner-login-wrapper-empty-cache, as the login does.
fn kept_session(engine: &Arc<Engine>, l: &Lowered, cache: usize) -> Session {
    let mut s = Session::new(engine.clone());
    let spec = table(l, 60470);
    s.ask_database_triggers(spec).expect("asked");
    s.mark_single_assumed(
        cache,
        al_builtins::assumptions::Assumption::PartnerLoginWrapperEmptyCache,
    );
    s
}

// Another app's subscriber that turns on every table's events (as Microsoft's Backup Management may) does not refuse the
// rows of a session with a kept cache that reads none of its state while the runner's tables are asked and written: the
// answer is main's. The same cache reading its state in that ask refuses them.
#[test]
fn a_kept_cache_that_reads_no_state_for_the_runner_tables_keeps_the_rows_next_to_the_backup() {
    let src = format!("{BACKUP}{QUIET_CACHE}{}", test_codeunit(60480, ""));
    let (engine, l) = compiled(&src);
    let (runner, test, cache) = (codeunit(&l, 130460), codeunit(&l, 60480), codeunit(&l, 60482));
    let mut s = kept_session(&engine, &l, cache);
    assert!(super::suite_rows::write(&mut s, runner, test, &[]).is_ok());
    let reads = src.replace("if TableId <> Database::\"Spec Row\" then\n            exit;\n", "");
    assert_ne!(reads, src);
    let (engine, l) = compiled(&reads);
    let mut s = kept_session(&engine, &l, cache);
    let why = super::suite_rows::write(&mut s, runner, test, &[])
        .map(|_| ())
        .expect_err("refused");
    assert!(why.contains("\"Test Method Line\""), "{why}");
}

// An answer for the runner's tables that another subscriber takes from the kept cache's state refuses the rows too.
#[test]
fn a_runner_table_answer_read_from_a_kept_cache_refuses_the_rows() {
    let src =
        format!("{BACKUP}{QUIET_CACHE}{GETTER}{}", test_codeunit(60480, "")).replace("OnDatabaseDelete := true;", "");
    let (engine, l) = compiled(&src);
    let (runner, test, cache) = (codeunit(&l, 130460), codeunit(&l, 60480), codeunit(&l, 60482));
    let mut s = kept_session(&engine, &l, cache);
    let why = super::suite_rows::write(&mut s, runner, test, &[])
        .map(|_| ())
        .expect_err("refused");
    assert!(why.contains("\"Test Method Line\""), "{why}");
}

/// A kept cache whose insert subscriber reads its state before it checks the table (review round 2 of PR 9703).
const INSERT_READER: &str = r#"
codeunit 60484 "Insert Reader Cache"
{
    SingleInstance = true;
    var Disabled: Boolean;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure Inserted(RecRef: RecordRef)
    begin
        if Disabled then
            exit;
        if RecRef.Number <> Database::"Spec Row" then
            exit;
    end;
}
"#;

// The runner's row writes that reach a kept cache's subscriber, which reads its state there, refuse the unit's rows: the
// wrapper probe measured no event on the runner's rows (review round 2 of PR 9703, gap a). The setup ask itself reads no
// kept state.
#[test]
fn runner_row_writes_that_read_a_kept_cache_refuse_the_rows() {
    let src = format!("{BACKUP}{INSERT_READER}{}", test_codeunit(60480, ""));
    let (engine, l) = compiled(&src);
    let (runner, test, cache) = (codeunit(&l, 130460), codeunit(&l, 60480), codeunit(&l, 60484));
    let mut plain = Session::new(engine.clone());
    assert!(super::suite_rows::write(&mut plain, runner, test, &[]).is_ok());
    let mut s = kept_session(&engine, &l, cache);
    let why = super::suite_rows::write(&mut s, runner, test, &[])
        .map(|_| ())
        .expect_err("refused");
    assert!(
        why.starts_with("writing the test runner's rows was refused") && why.contains("Insert Reader Cache"),
        "{why}"
    );
}

/// A setup subscriber that raises an event of its own and answers from a value another codeunit stored there: the
/// subscriber of that event reads the kept cache and stores the value in a third codeunit (review round 2 of PR 9703, gap b).
const RELAY: &str = r#"
codeunit 60485 "Holder"
{
    SingleInstance = true;
    var Held: Boolean;
    procedure Put(V: Boolean)
    begin
        Held := V;
    end;

    procedure Get(): Boolean
    begin
        exit(Held);
    end;
}
codeunit 60486 "Asker"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        H: Codeunit Holder;
    begin
        if TableId <> Database::"Test Method Line" then
            exit;
        OnAsk();
        OnDatabaseInsert := H.Get();
    end;

    [IntegrationEvent(false, false)]
    procedure OnAsk()
    begin
    end;
}
codeunit 60487 "Relay"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Asker, 'OnAsk', '', false, false)]
    local procedure Relay()
    var
        Cache: Codeunit "Quiet Cache";
        H: Codeunit Holder;
    begin
        H.Put(Cache.IsOn());
    end;
}
"#;

// An answer for the runner's tables that turns on an event, asked while a kept cache's state was read anywhere in the ask
// (here by the subscriber of a nested event, which stores the value in another codeunit), refuses the rows.
#[test]
fn a_runner_table_answer_from_a_kept_cache_through_another_codeunit_refuses_the_rows() {
    let src = format!("{QUIET_CACHE}{RELAY}{}", test_codeunit(60480, ""));
    let (engine, l) = compiled(&src);
    let (runner, test, cache) = (codeunit(&l, 130460), codeunit(&l, 60480), codeunit(&l, 60482));
    let mut s = kept_session(&engine, &l, cache);
    let why = super::suite_rows::write(&mut s, runner, test, &[])
        .map(|_| ())
        .expect_err("refused");
    assert!(
        why.contains("\"Test Method Line\"") && why.contains("Quiet Cache"),
        "{why}"
    );
}

// A setup ask of the runner's tables that reads a kept cache's state refuses the rows even when it turns nothing on: the
// count of such asks depends on the test runner (wrapper probe W4), so whatever the ask does with the value is
// unmeasured; on main the same read is refused (review round 3 of PR 9703, HIGH 1). Here the value goes to another
// codeunit (scenario A).
#[test]
fn a_runner_table_ask_that_stores_a_kept_read_elsewhere_and_turns_nothing_on_refuses_the_rows() {
    let relay = RELAY.replace("        OnDatabaseInsert := H.Get();\n", "");
    assert_ne!(relay, RELAY);
    let src = format!("{QUIET_CACHE}{relay}{}", test_codeunit(60480, ""));
    let (engine, l) = compiled(&src);
    let (runner, test, cache) = (codeunit(&l, 130460), codeunit(&l, 60480), codeunit(&l, 60482));
    let mut s = kept_session(&engine, &l, cache);
    let why = super::suite_rows::write(&mut s, runner, test, &[])
        .map(|_| ())
        .expect_err("refused");
    assert!(
        why.contains("\"Test Method Line\"") && why.contains("Quiet Cache"),
        "{why}"
    );
}

/// A kept cache whose setup subscriber reads its latch for every table, turns nothing on and flips another of its globals
/// from it (review round 3 of PR 9703, HIGH 1 scenario B); its OnRun reads the flipped global.
const FLIPPER: &str = r#"
codeunit 60488 "Flip Cache"
{
    SingleInstance = true;
    var
        Checked: Boolean;
        Disabled: Boolean;

    trigger OnRun()
    begin
        if Disabled then
            exit;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if Checked then
            Disabled := not Disabled;
    end;
}
"#;

// A setup ask of the runner's tables that reads a kept cache's state, turns nothing on and leaves the session as it found
// it (no global of any codeunit written, no row, no session state but the setup it caches for the asked table, no live
// manual binding) writes the rows: however often the runner asks, nothing differs (review round 3 of PR 9703, HIGH 1; NP
// Retail's ask of 130450 has this shape, PR body). Here `Checked` is false, so the ask reads it and flips nothing.
#[test]
fn a_runner_table_ask_that_only_reads_a_kept_global_writes_the_rows() {
    let src = format!("{FLIPPER}{}", test_codeunit(60480, ""));
    let (engine, l) = compiled(&src);
    let (runner, test, cache) = (codeunit(&l, 130460), codeunit(&l, 60480), codeunit(&l, 60488));
    let mut s = kept_session(&engine, &l, cache);
    assert_eq!(super::suite_rows::write(&mut s, runner, test, &[]).err(), None);
}

// The ask's own effect (`suite_rows.rs` `BeforeAsk::own_effect`): the setup it caches for the asked table (above) and a
// transaction that holds database reads and nothing else, which the step's own Commit closes. NP Retail's asks read
// database rows (PR 9703 round 5).
#[test]
fn a_runner_table_ask_that_reads_a_kept_global_and_database_rows_writes_the_rows() {
    let flipper = FLIPPER
        .replace("Disabled := not Disabled;", "if Row.IsEmpty() then;")
        .replace(
            "    begin\n        if Checked then",
            "    var\n        Row: Record \"Spec Row\";\n    begin\n        if not Checked then",
        );
    assert!(flipper.contains("Row.IsEmpty()") && flipper.contains("var\n        Row:"));
    let src = format!("{flipper}{}", test_codeunit(60480, ""));
    let (engine, l) = compiled(&src);
    let (runner, test, cache) = (codeunit(&l, 130460), codeunit(&l, 60480), codeunit(&l, 60488));
    let mut s = kept_session(&engine, &l, cache);
    assert_eq!(super::suite_rows::write(&mut s, runner, test, &[]).err(), None);
}

// The setups row of the ask's own effect (`suite_rows.rs` `BeforeAsk::own_effect`) holds only when the asked table's
// setup was not cached before the ask and the setups of every other table are as they were (review round 5 of PR 9703,
// LOW 1): a second ask of the same table, or an ask that also caches another table's setup, is not the ask's own.
#[test]
fn the_setups_row_is_the_asks_own_effect_only_for_a_first_ask_of_that_table_alone() {
    let src = format!("{FLIPPER}{}", test_codeunit(60480, ""));
    let (engine, l) = compiled(&src);
    let (lines, suites, cache) = (table(&l, 130450), table(&l, 130451), codeunit(&l, 60488));
    let own = |s: &mut Session, asks: &[usize]| {
        let before = super::suite_rows::BeforeAsk::of(s, lines);
        for &t in asks {
            s.ask_database_triggers(t).expect("asked");
        }
        before.own_effect(s, "events.global_setups")
    };
    let mut s = kept_session(&engine, &l, cache);
    assert!(own(&mut s, &[lines]), "a first ask of the table alone");
    assert!(!own(&mut s, &[lines]), "the table's setup was cached before");
    let mut s = kept_session(&engine, &l, cache);
    assert!(!own(&mut s, &[lines, suites]), "another table's setup changed");
}

/// Codeunits the kept cache's setup subscriber reaches in the variants of
/// `a_runner_table_ask_that_reads_a_kept_global_and_leaves_anything_refuses_the_rows`: an unmarked SingleInstance
/// codeunit with a temporary record, a codeunit that is not SingleInstance, and a manual subscriber a SingleInstance
/// binder keeps bound.
const LEFT_BY_ASK: &str = r#"
codeunit 60490 "Temp Holder"
{
    SingleInstance = true;
    var Temp: Record "Spec Row" temporary;
    procedure Add()
    begin
        Temp.No += 1;
        Temp.Insert();
    end;
}
codeunit 60491 "Plain State"
{
    var N: Integer;
    procedure Bump()
    begin
        N += 1;
    end;
}
codeunit 60492 "Manual Sub"
{
    EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseModify', '', false, false)]
    local procedure Modified(RecRef: RecordRef)
    begin
    end;
}
codeunit 60493 "Binder"
{
    SingleInstance = true;
    var B: Codeunit "Manual Sub";
    trigger OnRun()
    begin
        BindSubscription(B);
    end;
}
codeunit 60494 "Try Loader"
{
    procedure Load()
    begin
        if not TryLoad() then;
    end;

    [TryFunction]
    local procedure TryLoad()
    begin
        Error('Load failed');
    end;
}
codeunit 60495 "Keeper"
{
    SingleInstance = true;
    var Kept: Codeunit "Plain State";
    procedure Keep(P: Codeunit "Plain State")
    begin
        Kept := P;
    end;
}
"#;

// The same ask that, besides the read, turns on an event or leaves anything behind refuses the rows: what it leaves
// depends on how often the runner asks, which the wrapper probe did not measure (W4). On main the read itself is refused.
#[test]
fn a_runner_table_ask_that_reads_a_kept_global_and_leaves_anything_refuses_the_rows() {
    for (body, bind) in [
        ("OnDatabaseInsert := true;", false),
        ("OnDatabaseRename := true;", false),
        ("Disabled := not Disabled;", false),
        ("Plain.Bump();", false),
        ("Holder.Add();", false),
        ("Row.No := Row.Count() + 1; Row.Insert();", false),
        ("WorkDate(CalcDate('<+1D>', WorkDate()));", false),
        ("if Random(10) = 0 then;", false),
        (
            "if TableId = Database::\"Test Method Line\" then begin Row.FilterGroup(1); Row.SetRange(No, 1); end;",
            false,
        ),
        ("exit;", true),
        // The session field table (al-vm `stop_left.rs` `BeforeCode`): a caught error leaves the last error, a sent
        // notification the notifications sent (review round 4 of PR 9703, HIGH 1).
        ("Loader.Load();", false),
        ("Note.Message('x'); Note.Send();", false),
        // The rest of the stamp: the session language, number sequences, isolated storage, a SingleInstance global that
        // holds a codeunit instance a call made (assumption clear-shared-codeunit).
        ("GlobalLanguage(1031);", false),
        (
            "if not NumberSequence.Exists('NSX') then NumberSequence.Insert('NSX');",
            false,
        ),
        ("IsolatedStorage.Set('K', 'V');", false),
        ("Keeper.Keep(Plain);", false),
        // The ask's own effect is two rows and only these (`suite_rows.rs` `BeforeAsk::own_effect`): a transaction that
        // holds a lock and no row write, and database reads beside another changed row of the table, refuse.
        ("Row.LockTable();", false),
        ("if Row.IsEmpty() then; Loader.Load();", false),
        // An ended transaction (`suite_rows.rs` `BeforeAsk::ended`): a Commit on a clear transaction, and one after
        // database reads, which leaves the open transaction's line as it was (review round 5 of PR 9703, HIGH 1).
        ("Commit();", false),
        ("if Row.IsEmpty() then; Commit();", false),
        ("CurrentTransactionType(TransactionType::Snapshot);", false),
        ("LockTimeout(false);", false),
    ] {
        // Only the runner's first table: the session's own asks before the step (`kept_session`) run none of it.
        let only_runner = format!("if TableId = Database::\"Test Method Line\" then begin {body} end;");
        let flipper = FLIPPER
            .replace("Disabled := not Disabled;", &only_runner)
            .replace(
                "    begin\n        if Checked then",
                "    var\n        Plain: Codeunit \"Plain State\";\n        Holder: Codeunit \"Temp Holder\";\n        Row: Record \"Spec Row\";\n        Loader: Codeunit \"Try Loader\";\n        Keeper: Codeunit Keeper;\n        Note: Notification;\n    begin\n        if not Checked then",
            );
        assert!(flipper.contains("Plain State") && flipper.contains(body), "{body}");
        let src = format!("{flipper}{LEFT_BY_ASK}{}", test_codeunit(60480, ""));
        let (engine, l) = compiled(&src);
        let (runner, test, cache) = (codeunit(&l, 130460), codeunit(&l, 60480), codeunit(&l, 60488));
        let mut s = kept_session(&engine, &l, cache);
        if bind {
            assert!(s.run_codeunit_by_id(60493).is_ok());
        }
        let why = super::suite_rows::write(&mut s, runner, test, &[])
            .map(|_| ())
            .expect_err(body);
        assert!(
            why.contains("\"Test Method Line\"") && why.contains("read the state of Flip Cache"),
            "{body}: {why}"
        );
    }
}

/// A kept cache whose setup subscriber (or, with `{insert}` swapped in, its insert subscriber) writes its state before
/// it checks the table and reads none of it there; its OnRun reads that state (review round 3 of PR 9703, HIGH 2).
const WRITER: &str = r#"
codeunit 60489 "Write Cache"
{
    SingleInstance = true;
    var
        Disabled: Boolean;
        Saved: Record "Spec Row";
        Temp: Record "Spec Row" temporary;

    trigger OnRun()
    begin
        if Disabled then
            exit;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Fresh: Record "Spec Row";
    begin
        {setup}
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure Inserted(RecRef: RecordRef)
    begin
        {insert}
    end;

    [IntegrationEvent(false, false)]
    procedure OnSet(var D: Boolean)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnSetCalling(var D: Boolean)
    begin
    end;

    [TryFunction]
    local procedure TrySetCalling()
    begin
        OnSetCalling(Disabled);
    end;
}
codeunit 60496 "Setter"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Write Cache", 'OnSet', '', false, false)]
    local procedure Set(var D: Boolean)
    begin
        D := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Write Cache", 'OnSetCalling', '', false, false)]
    local procedure SetCalling(var D: Boolean)
    begin
        D := true;
        Touch();
        Error('Set failed');
    end;

    local procedure Touch()
    begin
    end;
}
"#;

/// A session with the kept cache `WRITER` whose setup does `setup` and whose insert subscriber does `insert` (next to the
/// Backup stand-in, so the runner's rows reach it), and the unit's runner and test codeunit.
fn writer_session(setup: &str, insert: &str) -> (Session, usize, usize) {
    let cache = WRITER.replace("{setup}", setup).replace("{insert}", insert);
    let src = format!("{BACKUP}{cache}{}", test_codeunit(60480, ""));
    let (engine, l) = compiled(&src);
    let (runner, test) = (codeunit(&l, 130460), codeunit(&l, 60480));
    let mut s = kept_session(&engine, &l, codeunit(&l, 60489));
    assert!(s.run_codeunit_by_id(60489).is_ok(), "a read of a kept cache is served");
    (s, runner, test)
}

// A write of a kept cache's state with no read of it, in the setup ask of the runner's tables or in a subscriber their
// rows reach, changes what the cache holds by a count the probe did not measure: the rows are written as on main, and the
// cache is refused from then on, as main refuses every read of it (review round 3 of PR 9703, HIGH 2 scenarios C and D).
#[test]
fn a_kept_cache_written_by_the_runner_table_ask_or_rows_is_refused_from_then_on() {
    for (setup, insert) in [
        ("Disabled := true;", ""),
        ("ClearAll();", ""),
        ("Saved := Fresh;", ""),
        ("", "Disabled := true;"),
    ] {
        let (mut s, runner, test) = writer_session(setup, insert);
        assert!(
            super::suite_rows::write(&mut s, runner, test, &[]).is_ok(),
            "{setup} {insert}"
        );
        let why = s.run_codeunit_by_id(60489).expect_err("refused");
        assert!(
            why.describe().contains("Write Cache"),
            "{setup} {insert}: {}",
            why.describe()
        );
    }
}

// A record method on a kept cache's temporary record global in a subscriber the runner's rows reach reads that global:
// the rows are refused (review round 3 of PR 9703, HIGH 2).
#[test]
fn a_record_method_on_a_kept_temporary_record_in_the_runner_rows_refuses_them() {
    let (mut s, runner, test) = writer_session("", "Temp.DeleteAll();");
    let why = super::suite_rows::write(&mut s, runner, test, &[])
        .map(|_| ())
        .expect_err("refused");
    assert!(why.contains("Write Cache"), "{why}");
}

/// [`kept_session`], with `cache` marked as the login marks a cache kept through entry partner-login-enum-list-cache.
fn enum_list_session(engine: &Arc<Engine>, l: &Lowered, cache: usize) -> Session {
    let mut s = Session::new(engine.clone());
    let spec = (l.program.objects.iter())
        .position(|o| o.id == Some(60470) && o.kind == al_ir::ObjKind::Table)
        .unwrap();
    s.ask_database_triggers(spec).expect("asked");
    s.mark_single_assumed_in_test(cache, al_builtins::assumptions::Assumption::PartnerLoginEnumListCache);
    s
}

// Review round 1 of PR 9727, H2: a cache kept through entry partner-login-enum-list-cache meets the runner's rows as the
// wrapper entry's does, and its probe measured no reader there either. A setup ask that reads it and turns on an event,
// and an insert subscriber that reads it on the runner's rows, refuse the rows; an ask that reads it and leaves nothing
// gives the same session however often the runner asks, so the rows are written (the rule of every entry of
// `partner_login::ROW_STEP_KEPT`, `suite_rows::write`).
#[test]
fn a_kept_enum_list_cache_read_while_the_runner_rows_are_written_refuses_them_unless_the_ask_left_nothing() {
    let refuses = |src: String, cache: u32, what: &str| {
        let (engine, l) = compiled(&src);
        let (runner, test) = (codeunit(&l, 130460), codeunit(&l, 60480));
        let mut s = enum_list_session(&engine, &l, codeunit(&l, cache));
        let why = super::suite_rows::write(&mut s, runner, test, &[]).expect_err("refused");
        assert!(
            why.contains(what) && why.contains("partner-login-enum-list-cache"),
            "{why}"
        );
    };
    refuses(
        format!("{TRUE_FOR_ROWS}{}", test_codeunit(60480, "")),
        60479,
        "\"Test Method Line\"",
    );
    refuses(
        format!("{BACKUP}{INSERT_READER}{}", test_codeunit(60480, "")),
        60484,
        "Insert Reader Cache",
    );
    let (engine, l) = compiled(&format!("{FLIPPER}{}", test_codeunit(60480, "")));
    let (runner, test) = (codeunit(&l, 130460), codeunit(&l, 60480));
    let mut s = enum_list_session(&engine, &l, codeunit(&l, 60488));
    assert_eq!(super::suite_rows::write(&mut s, runner, test, &[]).err(), None);
}

// A kept read served in the ask of 130450 flags the unit's tests even when a later write of the runner's rows refuses the
// cache: `write` gives the entry whose read it served, and `Steps::before` assumes it next to the entries still held
// (review round 4 of PR 9703, MED 1). The ask of 130451 reads nothing and turns on inserts; the insert subscriber writes
// the cache with no read.
#[test]
fn a_served_kept_read_is_given_back_after_the_rows_refuse_the_cache() {
    let setup = "if TableId = Database::\"Test Method Line\" then begin if Disabled then; end else if TableId = Database::\"AL Test Suite\" then OnDatabaseInsert := true;";
    let cache = WRITER
        .replace("{setup}", setup)
        .replace("{insert}", "Disabled := true;");
    let src = format!("{cache}{}", test_codeunit(60480, ""));
    let (engine, l) = compiled(&src);
    let (runner, test, cache) = (codeunit(&l, 130460), codeunit(&l, 60480), codeunit(&l, 60489));
    let mut s = kept_session(&engine, &l, cache);
    let (_, served) = super::suite_rows::write(&mut s, runner, test, &[]).expect("rows written");
    let entry = al_builtins::assumptions::Assumption::PartnerLoginWrapperEmptyCache;
    assert!(!s.holds_single_assumed(entry), "the insert write refused the cache");
    assert_eq!(served, vec![entry]);
}

// A read in the row step of an instance marked by an entry that is not a kept login cache's is main's (the step does not
// refuse it), and its mark reaches every test of the unit, which runs on what the step read: the hits of the step are
// handed to the tests, not cleared before each test (runner issue 9740).
#[test]
fn an_entry_a_read_in_the_row_step_marks_flags_the_tests_of_the_unit() {
    let src = format!("{FLIPPER}{}", test_codeunit(60480, ""));
    let (engine, l) = compiled(&src);
    let (runner, test, cache) = (codeunit(&l, 130460), codeunit(&l, 60480), codeunit(&l, 60488));
    let mut s = Session::new(engine.clone());
    s.ask_database_triggers(table(&l, 60470)).expect("asked");
    let entry = al_builtins::assumptions::Assumption::ClearSharedCodeunit;
    s.mark_single_assumed(cache, entry);
    al_builtins::assumptions::clear_hits();
    let (_, served) = super::suite_rows::write(&mut s, runner, test, &[]).expect("rows written");
    assert!(served.contains(&entry), "{served:?}");
}

// A kept global handed as the `var` argument of its own event in the ask, which the subscriber writes, refuses the rows
// (handing it on reads it) and the cache from then on: the write-back after the event (al-vm `dispatch.rs`), and, when
// the subscriber calls a procedure and then fails, only the alias write-back before that call (al-vm `interp.rs`), each
// note the write (review round 4 of PR 9703, LOW 3).
#[test]
fn a_kept_global_written_back_through_its_own_event_in_the_ask_is_refused_from_then_on() {
    for setup in ["OnSet(Disabled);", "if not TrySetCalling() then;"] {
        let (mut s, runner, test) = writer_session(setup, "");
        let why = super::suite_rows::write(&mut s, runner, test, &[])
            .map(|_| ())
            .expect_err(setup);
        assert!(why.contains("read the state of Write Cache"), "{setup}: {why}");
        let why = s.run_codeunit_by_id(60489).expect_err("refused");
        assert!(
            why.describe().contains("wrote the state of Write Cache"),
            "{setup}: {}",
            why.describe()
        );
    }
}

/// A kept cache of a Dictionary and a List (the shape of the reporter's license cache, al-runner issue 9977) whose setup
/// subscriber reads them for every table with `{read}` and then does `{change}`; `Helper` is a codeunit it holds that is
/// not SingleInstance, whose own List no stamp of a SingleInstance global shows.
const DICT_CACHE: &str = r#"
codeunit 60497 "Dict Cache"
{
    SingleInstance = true;
    var
        Memo: Dictionary of [Integer, Boolean];
        Seen: List of [Integer];
        Helper: Codeunit "Dict Helper";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        On: Boolean;
        N: Integer;
        Keys: List of [Integer];
    begin
        {read}
        {change}
    end;
}
codeunit 60498 "Dict Helper"
{
    var
        Noted: List of [Integer];

    procedure Has(TableId: Integer): Boolean
    begin
        exit(Noted.Contains(TableId));
    end;

    procedure Note(TableId: Integer)
    begin
        Noted.Add(TableId);
    end;
}
"#;

/// The reads of [`DICT_CACHE`] that change no item: every List and Dictionary method that leaves its receiver's items.
const DICT_READS: &str = "if Memo.ContainsKey(1) then if Memo.Get(1) then; if Memo.Get(2, On) then; Keys := Memo.Keys(); \
     if Memo.Values().Count() = Memo.Count() then; if Seen.Contains(3) then; if Seen.IndexOf(3) = Seen.LastIndexOf(3) then; \
     if Seen.Count() > 0 then if Seen.Get(1, N) then if Seen.Get(1) = N then; Keys := Seen.GetRange(1, 0); \
     Seen.GetRange(1, 0, Keys); if Helper.Has(TableId) then;";

// The setup ask of the runner's tables reads the kept Dictionary and List with methods that change none of their items:
// the builtin hands the receiver back as the same handle, which writes nothing (al-vm `interp.rs` `put_global`), so the
// ask left nothing and the rows are written. A method that changes the items (`Add`, `Set`, `Remove`), on the cache or on
// a codeunit it holds, still writes a global and refuses the rows (al-runner issue 9977).
#[test]
fn a_runner_table_ask_that_reads_a_kept_dictionary_without_changing_it_writes_the_rows() {
    let session = |change: &str| {
        let cache = DICT_CACHE.replace("{read}", DICT_READS).replace("{change}", change);
        let (engine, l) = compiled(&format!("{cache}{}", test_codeunit(60480, "")));
        let (runner, test) = (codeunit(&l, 130460), codeunit(&l, 60480));
        let mut s = Session::new(engine.clone());
        s.ask_database_triggers(table(&l, 60470)).expect("asked");
        s.mark_single_assumed_in_test(
            codeunit(&l, 60497),
            al_builtins::assumptions::Assumption::PartnerLoginRelayMemo,
        );
        (s, runner, test)
    };
    let (mut s, runner, test) = session("");
    assert_eq!(super::suite_rows::write(&mut s, runner, test, &[]).err(), None);
    for change in [
        "Memo.Add(TableId, true);",
        "Memo.Set(1, true);",
        "if Memo.Remove(60470) then;",
        "Seen.Add(TableId);",
        "Helper.Note(TableId);",
    ] {
        let (mut s, runner, test) = session(change);
        let why = super::suite_rows::write(&mut s, runner, test, &[])
            .map(|_| ())
            .expect_err(change);
        assert!(
            why.contains("\"Test Method Line\"") && why.contains("Dict Cache"),
            "{change}: {why}"
        );
    }
}
