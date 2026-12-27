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
table 51805 "Switch Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 51800 "Partial Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var Held: Codeunit "Held State"; Switch: Record "Switch Row";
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
    var R: Record "{table}"; Switch: Record "Switch Row"; Held: Codeunit "Held State"; Bound: Codeunit "Bound Setup"; Id: Integer;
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

/// The session a partial codeunit starts opens the company first: what its subscribers wrote is not known either.
#[test]
fn a_started_session_of_a_partial_disabled_codeunit_leaves_what_its_company_open_wrote_unknown() {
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

/// Two tables, two sequences and two keys that only a company-open subscriber names, and a reader of each. `{open}` is the body of the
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
codeunit 51845 "OpenedSequence Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;
    [Test] procedure ReadsTheOpenedSequence() begin if NumberSequence.Exists('PDL_OPENED') then; end;
}
codeunit 51846 "OpenedKey Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;
    [Test] procedure ReadsTheOpenedKey() begin if IsolatedStorage.Contains('PDL_OPENED') then; end;
}
codeunit 51847 "NamedSequence Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;
    [Test] procedure ReadsTheNamedSequence() begin if NumberSequence.Exists('PDL_NAMED') then; end;
}
codeunit 51848 "NamedKey Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;
    [Test] procedure ReadsTheNamedKey() begin if IsolatedStorage.Contains('PDL_NAMED') then; end;
}
"#;

const START: &str = "StartSession(Id, Codeunit::\"Quiet Session\");";
/// What the subscriber names behind a condition that does not hold, and what it changes.
const NAMES: &str = "if N <> 0 then begin Named.Insert(); NumberSequence.Insert('PDL_NAMED'); IsolatedStorage.Set('PDL_NAMED', 'O'); end;";
const CHANGES: &str =
    "R.K := 'O'; R.Insert(); NumberSequence.Insert('PDL_OPENED'); IsolatedStorage.Set('PDL_OPENED', 'O');";
/// The readers of what [`NAMES`] and [`CHANGES`] hold.
const NAMED_READERS: [&str; 3] = ["ReadsTheNamedRow", "ReadsTheNamedSequence", "ReadsTheNamedKey"];
const CHANGED_READERS: [&str; 3] = ["ReadsTheOpenedRow", "ReadsTheOpenedSequence", "ReadsTheOpenedKey"];
/// A codeunit before the partial one in the chain, which leaves a row and is run as a whole.
const FIRST: &str = r#"
codeunit 51809 "First Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;
    [Test] procedure FirstWrites() var R: Record "Enabled Row"; begin if R.IsEmpty() then; end;
}
"#;

/// The outcomes with the statements `before` in the partial codeunit, `open` in the company-open subscriber and the
/// objects `more`.
fn opened_by(before: &str, open: &str, more: &str) -> Vec<(String, Outcome)> {
    let own = if open.contains("Own.") {
        "Own: Record \"Partial Row\";"
    } else {
        ""
    };
    let objects = NAMED.replace("{own}", own).replace("{open}", open);
    outcomes_of("Partial Row", before, "", &format!("{objects}{more}"))
}

/// What a company-open subscriber of a started session names and did not change refuses no later reader (issue 12163),
/// whether a session ran it or not, and whatever else its reach holds: a run by an id known only at run time, a table of
/// the partial codeunit, session state that ends with the session.
#[test]
fn what_an_open_subscriber_names_but_does_not_change_refuses_no_later_reader() {
    let not_reached = format!("if Id <> 0 then {START}");
    for (before, open) in [
        (START, NAMES.to_string()),
        (&not_reached, format!("{NAMES} {CHANGES}")),
        (START, format!("if N <> 0 then Codeunit.Run(N); {NAMES}")),
        (START, format!("if not Own.IsEmpty() then {NAMES}")),
        (START, format!("BindSubscription(Bound); WorkDate(20260101D); {NAMES}")),
    ] {
        let o = opened_by(before, &open, "");
        assert_later(&o, true);
        for test in NAMED_READERS.iter().chain(&CHANGED_READERS) {
            assert_eq!(outcome(&o, test), &Outcome::Pass, "{open}: {test}: {o:?}");
        }
    }
}

/// What it changed counts, table by table, sequence by sequence and key by key, wherever the partial codeunit is in the
/// chain.
#[test]
fn what_an_open_subscriber_changed_refuses_its_later_readers_only() {
    for more in ["", FIRST] {
        let o = opened_by(START, &format!("{CHANGES} {NAMES}"), more);
        assert_later(&o, true);
        for test in CHANGED_READERS {
            not_run(&o, test);
        }
        for test in NAMED_READERS {
            assert_eq!(outcome(&o, test), &Outcome::Pass, "{test}: {o:?}");
        }
    }
}

/// A table its reach does not name counts too when it changed it.
#[test]
fn a_table_an_open_subscriber_changed_without_naming_it_refuses_its_later_reader() {
    let unnamed = "Ref.Open(51803); Ref.Field(1).Value := 'O'; Ref.Insert(); if N <> 0 then Ref.Open(N);";
    let o = opened_by(START, unnamed, "");
    assert_later(&o, true);
    not_run(&o, "ReadsTheOpenedRow");
}

/// A codeunit before the partial one in the chain that fails too: the row it left is not known.
const FAILED: &str = r#"
codeunit 51808 "Switch Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;
    [Test] procedure SwitchFails() var Switch: Record "Switch Row"; begin Switch.K := 'S'; Switch.Insert(); Commit(); Error('switch'); end;
}
"#;

/// A partial codeunit that read what an earlier one left not known can have changed what its own reach names, on any
/// branch, and nothing else.
#[test]
fn a_partial_disabled_codeunit_that_read_an_unknown_row_leaves_its_own_reach_unknown_only() {
    let o = outcomes_of("Partial Row", "if Switch.IsEmpty() then;", "", FAILED);
    for test in ["PartialFails", "ReadsThePartialRow"] {
        not_run(&o, test);
    }
    for test in ["ReadsTheWholeRow", "TakesTheNextNumber"] {
        assert_eq!(outcome(&o, test), &Outcome::Pass, "{test}: {o:?}");
    }
}

/// Whether the writes of a partial codeunit raise a database event is not known when the trigger setup reads a row an
/// earlier codeunit left not known, also when its own run stopped before the first write.
#[test]
fn a_trigger_setup_that_reads_an_unknown_row_keeps_the_full_reach() {
    let stopped = "if Id = 0 then Error('boom');";
    assert_later(&outcomes_of("Partial Row", stopped, "", FAILED), true);
    assert_later(
        &outcomes_of("Partial Row", stopped, &enabled_when("Switch.Count() > 1"), FAILED),
        false,
    );
}

/// A codeunit that stops before its tests, after the company open of the session it started changed something: the same
/// rule as for a partial one.
#[test]
fn what_an_open_subscriber_changed_for_a_codeunit_that_stopped_refuses_its_later_readers_only() {
    let stops = r#"
codeunit 51807 "Stopped Starter"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;
    trigger OnRun() var Id: Integer; begin StartSession(Id, Codeunit::"Quiet Session"); Error('stopped'); end;
    [Test] procedure NeverRuns() begin end;
}
"#;
    let o = opened_by("", &format!("{CHANGES} {NAMES}"), stops);
    assert!(matches!(outcome(&o, "NeverRuns"), Outcome::NotRun(_)), "{o:?}");
    for test in CHANGED_READERS {
        not_run(&o, test);
    }
    for test in NAMED_READERS {
        assert_eq!(outcome(&o, test), &Outcome::Pass, "{test}: {o:?}");
    }
}
