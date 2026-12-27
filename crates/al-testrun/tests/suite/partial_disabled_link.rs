//! What a codeunit under RequiredTestIsolation = Disabled that ran with a failed test (a partial link of the carry chain,
//! `run.rs` `carry_disabled`) leaves not known for the later codeunits: the tables and stores its own reach can change.
//! The subscribers of the `Global Triggers` database events count only for a table whose setup enables them: BC raises
//! those events for no other one (record/TestTriggerDispatchOrder.al:125-165, events/W4GlobalTriggers.al:322-349), the
//! rule `not_run_link.rs` `note_stopped` has for a codeunit that stopped before its tests.

use super::refused_chain_link::outcome;
use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

/// The setup enables OnDatabaseInsert for "Enabled Row" only. Its subscriber writes through a RecordRef and takes a
/// number, so the full static reach of every codeunit that writes any table holds both.
const APP: &str = r#"
table 51800 "Partial Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51801 "Enabled Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51802 "Whole Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 51800 "Partial Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var Held: Codeunit "Held State";
    begin
        if TableId = Database::"Enabled Row" then OnDatabaseInsert := true;
        {setup}
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure OnInsert(RecRef: RecordRef)
    var Again: RecordRef; N: BigInteger;
    begin
        if NumberSequence.Exists('PDL_EVENT') then N := NumberSequence.Next('PDL_EVENT') else NumberSequence.Insert('PDL_EVENT');
        if N > 1000 then begin Again.Open(RecRef.Number); Again.Insert(); end;
    end;
}
codeunit 51801 "Held State"
{
    SingleInstance = true;
    var Flag: Boolean;
    procedure Raise() begin Flag := true; end;
    procedure Raised(): Boolean begin exit(Flag); end;
}
codeunit 51802 "Bound Setup"
{
    EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"Partial Row" then OnDatabaseInsert := true;
    end;
}
codeunit 51803 "Quiet Session" { trigger OnRun() begin end; }
{more}
codeunit 51810 "Partial Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;
    [Test] procedure PartialFails()
    var R: Record "{table}"; Held: Codeunit "Held State"; Bound: Codeunit "Bound Setup"; Id: Integer;
    begin {before} R.K := 'P'; R.Insert(); Commit(); Error('boom'); end;
}
codeunit 51820 "Whole Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;
    [Test] procedure WholeWrites() var R: Record "Whole Row"; begin R.K := 'W'; R.Insert(); Commit(); end;
}
codeunit 51830 "Sequence Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;
    [Test] procedure SequenceMade() begin NumberSequence.Insert('PDL_WHOLE', 5, 1); Commit(); end;
}
codeunit 51840 "Whole Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;
    [Test] procedure ReadsTheWholeRow() var R: Record "Whole Row"; begin if R.Count() <> 1 then Error('%1 rows', R.Count()); end;
}
codeunit 51841 "Sequence Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;
    [Test] procedure TakesTheNextNumber() var N: BigInteger; begin N := NumberSequence.Next('PDL_WHOLE'); if N <> 5 then Error('%1', N); end;
}
codeunit 51842 "Partial Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;
    [Test] procedure ReadsThePartialRow() var R: Record "{table}"; begin if R.IsEmpty() then; end;
}
"#;

/// A subscriber that writes a row when a started session opens the company, and a reader of its table.
const OPENED: &str = r#"
table 51803 "Opened Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 51804 "Open Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Opened() var R: Record "Opened Row"; begin if CurrentClientType() = ClientType::Background then begin R.K := 'O'; R.Insert(); end; end;
}
codeunit 51843 "Opened Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;
    [Test] procedure ReadsTheOpenedRow() var R: Record "Opened Row"; begin if R.IsEmpty() then; end;
}
"#;

/// The outcomes of [`APP`] on the TestRunnerHub, "Partial Writer" writing `table`.
fn outcomes(table: &str) -> Vec<(String, Outcome)> {
    outcomes_of(table, "", "", "")
}

/// [`outcomes`] with the statements `before` in front of the write of "Partial Writer", `setup` in the trigger setup
/// subscriber and the objects `more`.
fn outcomes_of(table: &str, before: &str, setup: &str, more: &str) -> Vec<(String, Outcome)> {
    let app = APP.replace("{table}", table).replace("{before}", before);
    let app = app.replace("{setup}", setup).replace("{more}", more);
    let opts = RunOptions {
        required_isolation: true,
        strict_order: true,
        ..Default::default()
    };
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), app)],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &opts,
    );
    (rt.results().iter())
        .map(|r| (r.test.clone(), r.outcome.clone()))
        .collect()
}

fn not_run(o: &[(String, Outcome)], test: &str) {
    assert!(
        matches!(outcome(o, test), Outcome::NotRun(m) if m.contains("RequiredTestIsolation = Disabled")),
        "{test}: {o:?}"
    );
}

#[test]
fn a_partial_disabled_codeunit_leaves_what_later_whole_ones_wrote_known() {
    let o = outcomes("Partial Row");
    assert_eq!(outcome(&o, "PartialFails"), &Outcome::Fail("boom".into()), "{o:?}");
    assert_eq!(outcome(&o, "ReadsTheWholeRow"), &Outcome::Pass, "{o:?}");
    assert_eq!(outcome(&o, "TakesTheNextNumber"), &Outcome::Pass, "{o:?}");
    // What the partial one wrote itself stays not known.
    not_run(&o, "ReadsThePartialRow");
}

#[test]
fn a_partial_disabled_codeunit_that_raises_a_database_event_leaves_every_table_and_sequence_unknown() {
    let o = outcomes("Enabled Row");
    assert_eq!(outcome(&o, "PartialFails"), &Outcome::Fail("boom".into()), "{o:?}");
    for test in ["ReadsTheWholeRow", "TakesTheNextNumber", "ReadsThePartialRow"] {
        not_run(&o, test);
    }
}

/// The later whole codeunits' readers run (`known`) or are refused, and the partial one's own table stays not known.
fn assert_later(o: &[(String, Outcome)], known: bool) {
    assert_eq!(outcome(o, "PartialFails"), &Outcome::Fail("boom".into()), "{o:?}");
    for test in ["ReadsTheWholeRow", "TakesTheNextNumber"] {
        match known {
            true => assert_eq!(outcome(o, test), &Outcome::Pass, "{o:?}"),
            false => not_run(o, test),
        }
    }
    not_run(o, "ReadsThePartialRow");
}

/// The session a partial codeunit starts opens the company first: what its subscribers can write is not known either.
#[test]
fn a_started_session_of_a_partial_disabled_codeunit_leaves_what_its_company_open_can_write_unknown() {
    let started = "StartSession(Id, Codeunit::\"Quiet Session\");";
    let o = outcomes_of("Partial Row", started, "", OPENED);
    assert_later(&o, true);
    not_run(&o, "ReadsTheOpenedRow");
    // Without a started session the open of the codeunit's own session leaves nothing (`not_run_link.rs`).
    let o = outcomes_of("Partial Row", "", "", OPENED);
    assert_later(&o, true);
    assert_eq!(outcome(&o, "ReadsTheOpenedRow"), &Outcome::Pass, "{o:?}");
}

/// The trigger setup enables OnDatabaseInsert for "Partial Row" when `condition` holds.
fn enabled_when(condition: &str) -> String {
    format!("if TableId = Database::\"Partial Row\" then if {condition} then OnDatabaseInsert := true;")
}

/// A fresh session answers the trigger setup without what the partial codeunit set in its own: a SingleInstance global it
/// wrote and the transaction type it chose count when the setup reads them, and leave nothing when it does not.
#[test]
fn session_state_a_partial_disabled_codeunit_set_counts_only_when_the_trigger_setup_reads_it() {
    for (set, read) in [
        ("Held.Raise();", "Held.Raised()"),
        (
            "CurrentTransactionType(TransactionType::UpdateNoLocks);",
            "CurrentTransactionType() = TransactionType::UpdateNoLocks",
        ),
    ] {
        assert_later(&outcomes_of("Partial Row", set, "", ""), true);
        assert_later(&outcomes_of("Partial Row", set, &enabled_when(read), ""), false);
    }
}

/// A trigger setup the partial codeunit bound itself is not in a fresh session: its events count as raised.
#[test]
fn a_trigger_setup_a_partial_disabled_codeunit_bound_keeps_the_full_reach() {
    assert_later(&outcomes_of("Partial Row", "BindSubscription(Bound);", "", ""), false);
}

/// Two rows only a company-open subscriber names, a table for its log, and a reader of each. `{open}` is the body of the
/// subscriber, which runs in a started session only.
const NAMED: &str = r#"
table 51803 "Opened Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51804 "Named Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 51804 "Open Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Opened()
    var R: Record "Opened Row"; Named: Record "Named Row"; {own} Bound: Codeunit "Bound Setup"; Ref: RecordRef; N: Integer;
    begin
        if CurrentClientType() <> ClientType::Background then exit;
        {open}
    end;
}
codeunit 51843 "Opened Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;
    [Test] procedure ReadsTheOpenedRow() var R: Record "Opened Row"; begin if R.IsEmpty() then; end;
}
codeunit 51844 "Named Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;
    [Test] procedure ReadsTheNamedRow() var R: Record "Named Row"; begin if R.IsEmpty() then; end;
}
"#;

/// The guard of the subscriber of [`NAMED`].
const BACKGROUND_ONLY: &str = "if CurrentClientType() <> ClientType::Background then exit;";
const START: &str = "StartSession(Id, Codeunit::\"Quiet Session\");";
/// A run by an id known only at run time: the reach of a routine that holds it is not followed.
const NOT_FOLLOWED: &str = "if N <> 0 then Codeunit.Run(N);";

/// [`outcomes_of`] with the statements `before` in the partial codeunit and `open` in the company-open subscriber, which
/// declares a record of the partial codeunit's table when `open` uses it (a declared record is in the reach).
fn opened_by(before: &str, open: &str) -> Vec<(String, Outcome)> {
    outcomes_of("Partial Row", before, "", &named_by(open))
}

/// The objects of [`opened_by`]: the company-open subscriber with the body `open`.
fn named_by(open: &str) -> String {
    let own = if open.contains("Own.") {
        "Own: Record \"Partial Row\";"
    } else {
        ""
    };
    NAMED.replace("{own}", own).replace("{open}", open)
}

/// A subscriber whose reach does not name what it writes (a run by an id, a RecordRef) counts by what it changed in this run
/// only: later readers of other tables and sequences run, whether a session the codeunit started ran it or not (issue 12163).
#[test]
fn an_open_subscriber_that_does_not_name_what_it_writes_refuses_no_reader_of_another_table() {
    let writes = format!("{NOT_FOLLOWED} R.K := 'O'; R.Insert(); if N <> 0 then Named.Insert();");
    let o = opened_by(START, &writes);
    assert_later(&o, true);
    not_run(&o, "ReadsTheOpenedRow");
    assert_eq!(outcome(&o, "ReadsTheNamedRow"), &Outcome::Pass, "{o:?}");
    // The codeunit can start a session and did not.
    let o = opened_by(&format!("if Id <> 0 then {START}"), &writes);
    assert_later(&o, true);
    assert_eq!(outcome(&o, "ReadsTheOpenedRow"), &Outcome::Pass, "{o:?}");
    // The table it changed is named nowhere.
    let unnamed = "Ref.Open(51803); Ref.Field(1).Value := 'O'; Ref.Insert(); if N <> 0 then Ref.Open(N);";
    let o = opened_by(START, unnamed);
    assert_later(&o, true);
    not_run(&o, "ReadsTheOpenedRow");
}

/// A subscriber that names a table the partial codeunit writes counts by its reach when that is followed, else by what it
/// changed.
#[test]
fn an_open_subscriber_that_names_a_table_of_the_partial_codeunit_counts_by_its_reach() {
    let names = "if not Own.IsEmpty() then if Named.Insert() then;";
    let o = opened_by(START, names);
    assert_later(&o, true);
    not_run(&o, "ReadsTheNamedRow");
    assert_eq!(outcome(&o, "ReadsTheOpenedRow"), &Outcome::Pass, "{o:?}");
    assert_later(&opened_by(START, &format!("{names} {NOT_FOLLOWED}")), true);
}

/// What ends with the started session (a bound subscriber, the work date) does not keep a subscriber from being followed:
/// every table it names counts, changed or not.
#[test]
fn an_open_subscriber_that_changes_only_its_own_session_is_followed() {
    let o = opened_by(
        START,
        "BindSubscription(Bound); WorkDate(20260101D); if N <> 0 then Named.Insert();",
    );
    assert_later(&o, true);
    not_run(&o, "ReadsTheNamedRow");
    assert_eq!(outcome(&o, "ReadsTheOpenedRow"), &Outcome::Pass, "{o:?}");
}

/// A started session's execution context is Normal: a subscriber that leaves at once in every context but Install or
/// Upgrade names nothing. One that leaves in the Normal context only, or after another statement, is judged by its reach.
#[test]
fn an_open_subscriber_that_leaves_at_once_outside_install_names_nothing() {
    let later = |guard: &str, names_nothing: bool| {
        let objects = named_by("if N <> 0 then Named.Insert();").replace(BACKGROUND_ONLY, guard);
        let o = outcomes_of("Partial Row", START, "", &objects);
        assert_later(&o, true);
        match names_nothing {
            true => assert_eq!(outcome(&o, "ReadsTheNamedRow"), &Outcome::Pass, "{guard}: {o:?}"),
            false => not_run(&o, "ReadsTheNamedRow"),
        }
    };
    for context in ["Install", "Upgrade"] {
        let guard = format!("if Session.GetExecutionContext() <> ExecutionContext::{context} then exit;");
        later(&guard, true);
        later(&format!("N := 0; {guard}"), false);
    }
    later(
        "if Session.GetExecutionContext() <> ExecutionContext::Normal then exit;",
        false,
    );
}

/// A company-open subscriber of a started session renames: the tables a Rename rewrites count as written too, so a
/// reader of a related table stays not known although the run changed no row of it.
#[test]
fn a_rename_of_an_open_subscriber_leaves_the_related_tables_unknown() {
    let o = outcomes_of("Partial Row", START, "", RENAMING);
    assert_later(&o, true);
    not_run(&o, "ReadsTheRelatedRow");
}

/// A subscriber that renames a row of "Renamed Row" when a started session opens the company, and a reader of the table
/// that relates to it.
const RENAMING: &str = r#"
table 51804 "Renamed Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51805 "Related Row"
{
    fields { field(1; K; Code[20]) { } field(2; Head; Code[20]) { TableRelation = "Renamed Row"; } }
    keys { key(PK; K) { Clustered = true; } }
}
codeunit 51805 "Renaming Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Opened() var R: Record "Renamed Row"; begin if R.Get('A') then R.Rename('B'); end;
}
codeunit 51844 "Related Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;
    [Test] procedure ReadsTheRelatedRow() var R: Record "Related Row"; begin if R.IsEmpty() then; end;
}
"#;
