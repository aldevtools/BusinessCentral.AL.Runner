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
    var R: Record "{table}"; {named} Switch: Record "Switch Row"; Held: Codeunit "Held State"; Bound: Codeunit "Bound Setup"; Id: Integer;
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

/// [`outcomes`] with the statements `before` in front of the write of "Partial Writer" (they may name `Opened`, a record of
/// "Opened Row"), `setup` in the trigger setup subscriber and the objects `more`.
fn outcomes_of(table: &str, before: &str, setup: &str, more: &str) -> Vec<(String, Outcome)> {
    outcomes_in(app_of(table, before, setup, more))
}

fn app_of(table: &str, before: &str, setup: &str, more: &str) -> String {
    let named = if before.contains("Opened.") {
        "Opened: Record \"Opened Row\";"
    } else {
        ""
    };
    let app = APP.replace("{table}", table).replace("{before}", before);
    app.replace("{named}", named)
        .replace("{setup}", setup)
        .replace("{more}", more)
}

fn outcomes_in(app: String) -> Vec<(String, Outcome)> {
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
    var R: Record "Opened Row"; Named: Record "Named Row"; {own} Bound: Codeunit "Bound Setup"; Ref: RecordRef; N, Chain: Integer;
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
    outcomes_in(opened_app(before, open, more))
}

fn opened_app(before: &str, open: &str, more: &str) -> String {
    let own = if open.contains("Own.") {
        "Own: Record \"Partial Row\";"
    } else if open.contains("Step.") {
        "Step: Record \"Step Row\";"
    } else {
        ""
    };
    let objects = NAMED.replace("{own}", own).replace("{open}", open);
    app_of("Partial Row", before, "", &format!("{objects}{more}"))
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

/// A codeunit that starts a session and stops before its tests.
const STOPS: &str = r#"
codeunit 51807 "Stopped Starter"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;
    trigger OnRun() var Id: Integer; begin StartSession(Id, Codeunit::"Quiet Session"); Error('stopped'); end;
    [Test] procedure NeverRuns() begin end;
}
"#;

/// A codeunit that stops before its tests, after the company open of the session it started changed something: the same
/// rule as for a partial one.
#[test]
fn what_an_open_subscriber_changed_for_a_codeunit_that_stopped_refuses_its_later_readers_only() {
    let o = opened_by("", &format!("{CHANGES} {NAMES}"), STOPS);
    assert!(matches!(outcome(&o, "NeverRuns"), Outcome::NotRun(_)), "{o:?}");
    for test in CHANGED_READERS {
        not_run(&o, test);
    }
    for test in NAMED_READERS {
        assert_eq!(outcome(&o, test), &Outcome::Pass, "{test}: {o:?}");
    }
}

/// The outcomes with a company-open subscriber that takes one branch per session, counted in rows of a table of its own: the
/// first session runs `first`, the next one starts two sessions, the first of these runs [`CHANGES`] and the second `sibling`.
/// Those two starts leave the session id in the variable `id`.
fn chained(id: &str, before: &str, first: Option<&str>, sibling: &str, more: &str) -> Vec<(String, Outcome)> {
    let start = format!("if StartSession({id}, Codeunit::\"Quiet Session\") then;");
    let chain = format!("{start} {start}");
    let branches = first.into_iter().chain([&*chain, CHANGES, sibling]);
    let branches: Vec<String> = (branches.enumerate())
        .map(|(i, b)| format!("{i}: begin Step.K := '{i}'; Step.Insert(); Commit(); {b} end;"))
        .collect();
    let open = format!("case Step.Count() of {} end; {NAMES}", branches.join(" "));
    let step =
        r#"table 51806 "Step Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }"#;
    opened_by(before, &open, &format!("{step}{more}"))
}

/// The runner does not serve a company open that sleeps, and undoes the open that started its session.
const NOT_SERVED: &str = "Sleep(1);";

/// What an inner session's company open changed counts only while the open around it stands: an open that is undone gives
/// the rows, the numbers and the keys back, so it refuses no later reader, of a partial codeunit or of a stopped one.
#[test]
fn what_an_undone_open_changed_through_an_inner_session_refuses_no_later_reader() {
    for (before, more) in [("", STOPS), (START, "")] {
        let undone = chained("N", before, None, NOT_SERVED, more);
        let refused: Vec<&str> = (CHANGED_READERS.into_iter().chain(NAMED_READERS))
            .filter(|test| outcome(&undone, test) != &Outcome::Pass)
            .collect();
        assert!(refused.is_empty(), "{more}: {refused:?}: {undone:?}");
        // [`NAMES`] is behind `if N <> 0`. With the session id in `N`, the statements `StartSession(N, ...); ... if N <> 0 then
        // begin Named.Insert(); ...` of the open that stands change what it names, too. With the id in `Chain` it names only.
        for (id, named_changed) in [("N", true), ("Chain", false)] {
            let stands = chained(id, before, None, "", more);
            for test in CHANGED_READERS {
                not_run(&stands, test);
            }
            for test in NAMED_READERS {
                if named_changed {
                    not_run(&stands, test);
                } else {
                    assert_eq!(outcome(&stands, test), &Outcome::Pass, "{more}: {test}: {stands:?}");
                }
            }
        }
    }
}

/// The undo of one open leaves what the open of an earlier start changed: that session ended before.
#[test]
fn what_an_earlier_open_changed_counts_after_the_undo_of_a_later_one() {
    let first = CHANGES.replace("R.", "Named.").replace("PDL_OPENED", "PDL_NAMED");
    let o = chained("N", &format!("{START} {START}"), Some(&first), NOT_SERVED, "");
    for test in NAMED_READERS {
        not_run(&o, test);
    }
    for test in CHANGED_READERS {
        assert_eq!(outcome(&o, test), &Outcome::Pass, "{test}: {o:?}");
    }
}

/// A read of "Opened Row", and a read that is refused after [`FAILED`]: what follows it does not run here.
const READS_THEN_REFUSED: &str = "if Opened.IsEmpty() then; if Switch.IsEmpty() then;";

/// A table the partial codeunit only reads stays not known when a company open of a session it can start can write it: here
/// no session started, or its open took another branch. BC ran the whole codeunit, and its open may have written the row.
#[test]
fn a_table_a_partial_codeunit_only_reads_and_a_company_open_can_write_stays_unknown() {
    let refused = format!("{READS_THEN_REFUSED} {START}");
    let other_branch = format!("if Opened.IsEmpty() then; {START}");
    for (before, open, more) in [
        (&refused, "R.K := 'O'; R.Insert();", FAILED),
        (&other_branch, "if N <> 0 then R.Insert();", ""),
        // Through a call, and by a number known only at run time.
        (&other_branch, "if N <> 0 then Codeunit.Run(N);", ""),
    ] {
        let o = opened_by(before, open, more);
        not_run(&o, "ReadsTheOpenedRow");
        assert_eq!(outcome(&o, "ReadsTheNamedRow"), &Outcome::Pass, "{open}: {o:?}");
        assert_eq!(outcome(&o, "ReadsTheWholeRow"), &Outcome::Pass, "{open}: {o:?}");
    }
}

/// It is known when the codeunit can start no session, and when no company open writes a table.
#[test]
fn a_table_a_partial_codeunit_only_reads_is_known_when_no_company_open_can_write_it() {
    for (before, open) in [
        (READS_THEN_REFUSED.to_string(), "R.K := 'O'; R.Insert();"),
        (format!("{READS_THEN_REFUSED} {START}"), "if R.IsEmpty() then;"),
    ] {
        let o = opened_by(&before, open, FAILED);
        not_run(&o, "PartialFails");
        assert_eq!(outcome(&o, "ReadsTheOpenedRow"), &Outcome::Pass, "{open}: {o:?}");
    }
}

/// The same where the full reach bounds the partial codeunit: no database event subscriber writes a table not known.
#[test]
fn a_company_open_with_a_known_reach_counts_for_the_tables_it_can_write_only() {
    for (open, known) in [
        ("if N <> 0 then R.Insert();", false),
        ("if N <> 0 then Named.Insert();", true),
    ] {
        let app = opened_app(&format!("if Opened.IsEmpty() then; {START}"), open, "");
        let o = outcomes_in(app.replace("Again.Open(RecRef.Number); Again.Insert();", ""));
        assert_eq!(outcome(&o, "PartialFails"), &Outcome::Fail("boom".into()), "{o:?}");
        for test in ["ReadsTheNamedRow", "ReadsTheWholeRow"] {
            assert_eq!(outcome(&o, test), &Outcome::Pass, "{open}: {test}: {o:?}");
        }
        match known {
            true => assert_eq!(outcome(&o, "ReadsTheOpenedRow"), &Outcome::Pass, "{open}: {o:?}"),
            false => not_run(&o, "ReadsTheOpenedRow"),
        }
    }
}

/// A codeunit whose OnRun trigger failed keeps its full reach: every table it names counts when that is not bounded, and
/// only what it writes when it is, as on main.
#[test]
fn a_table_a_stopped_codeunit_only_reads_keeps_the_full_reach() {
    let stops = r#"
codeunit 51807 "Stopped Starter"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;
    trigger OnRun() var Opened: Record "Opened Row"; Own: Record "Partial Row"; Id: Integer;
    begin if Opened.IsEmpty() then; if Id = 0 then Error('stopped'); {then} end;
    [Test] procedure NeverRuns() begin end;
}
"#;
    for (then, known) in [(format!("{START} Own.Insert();"), false), (START.to_string(), true)] {
        let o = opened_by("", "if N <> 0 then R.Insert();", &stops.replace("{then}", &then));
        assert!(matches!(outcome(&o, "NeverRuns"), Outcome::NotRun(_)), "{o:?}");
        let read = outcome(&o, "ReadsTheOpenedRow");
        assert!(matches!(read, Outcome::NotRun(_)) != known, "{then}: {o:?}");
        assert_eq!(outcome(&o, "ReadsTheNamedRow"), &Outcome::Pass, "{then}: {o:?}");
    }
}

/// A partial codeunit that did not reach its Rename, of a parent of each kind of related row. `{objects}` holds the record
/// that is renamed, `{audits}` and `{asks}` name the audit tables ([`renames`]). One codeunit per reader: a test after a
/// refused one of its codeunit is refused with it.
const RENAMES: &str = r#"
table 2000000068 "Record Link" { fields { field(1; "Link ID"; Integer) { } } keys { key(PK; "Link ID") { } } }
table 51850 "Parent" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 51851 "Key Child" { fields { field(1; P; Code[20]) { TableRelation = Parent; } } keys { key(PK; P) { } } }
table 51852 "Field Child" { fields { field(1; N; Integer) { } field(2; P; Code[20]) { TableRelation = Parent; } } keys { key(PK; N) { } } }
table 51853 "Key Audit" { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
table 51854 "Field Audit" { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
table 51855 "No Audit" { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
codeunit 51850 "Row Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"Key Child", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnKeyChild(var Rec: Record "Key Child"; var xRec: Record "Key Child"; RunTrigger: Boolean) var A: Record "Key Audit"; begin if A.Insert() then; end;
    [EventSubscriber(ObjectType::Table, Database::"Field Child", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnFieldChild(var Rec: Record "Field Child"; var xRec: Record "Field Child"; RunTrigger: Boolean) var A: Record "Field Audit"; begin if A.Insert() then; end;
}
{objects}
codeunit 51806 "Partial Renamer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;
    [Test] procedure StopsBeforeTheRename()
    var {audits} Holder: Codeunit Holder;
    begin {asks} Error('stop'); Holder.Renames(); end;
}
codeunit 51846 "Key Audit Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;
    [Test] procedure ReadsKeyAudit() var A: Record "Key Audit"; begin if A.IsEmpty() then; end;
}
codeunit 51847 "Field Audit Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;
    [Test] procedure ReadsFieldAudit() var A: Record "Field Audit"; begin if A.IsEmpty() then; end;
}
codeunit 51848 "No Audit Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;
    [Test] procedure ReadsNoAudit() var A: Record "No Audit"; begin if A.IsEmpty() then; end;
}
"#;

/// The outcomes of [`RENAMES`] with `objects`, its partial codeunit naming the audit tables or not (`named`).
fn renames(objects: &str, named: bool) -> Vec<(String, Outcome)> {
    let (audits, asks) = match named {
        true => (
            r#"KA: Record "Key Audit"; FA: Record "Field Audit"; NA: Record "No Audit";"#,
            "if KA.IsEmpty() and FA.IsEmpty() and NA.IsEmpty() then;",
        ),
        false => ("", ""),
    };
    let more = (RENAMES.replace("{objects}", objects).replace("{audits}", audits)).replace("{asks}", asks);
    outcomes_of("Partial Row", "", "", &more)
}

/// The partial codeunit does not name the audit tables. BC raises no event for the related rows of a Rename in the session
/// company, and main asked no related row's subscriber: what only such a subscriber writes refuses a reader when an
/// earlier codeunit changed it (then it is in the carry), never otherwise. A carried table that nothing of the partial
/// codeunit can write stays known.
#[test]
fn what_only_a_related_rows_subscriber_writes_refuses_a_reader_only_when_the_carry_holds_it() {
    for (company, switch) in [
        ("the session company", ""),
        ("another company", "if P.ChangeCompany('OTHER') then;"),
    ] {
        for (wrote, writes) in [(false, ""), (true, "KA.Insert(); FA.Insert(); NA.Insert(); Commit();")] {
            let objects = format!(
                r#"codeunit 51851 Helper {{ var P: Record Parent;
                procedure Switch() begin {switch} end;
                procedure Renames() begin P.Rename('B'); end; }}
                codeunit 51852 Holder {{ SingleInstance = true; var H: Codeunit Helper;
                procedure Switch() begin H.Switch(); end;
                procedure Renames() begin H.Renames(); end; }}
                codeunit 51805 "Earlier Whole" {{ Subtype = Test; TestPermissions = Disabled; RequiredTestIsolation = Disabled;
                [Test] procedure RunsWhole()
                var KA: Record "Key Audit"; FA: Record "Field Audit"; NA: Record "No Audit"; Holder: Codeunit Holder;
                begin Holder.Switch(); {writes} end; }}"#
            );
            let o = renames(&objects, false);
            let shape = format!("{company}, written before: {wrote}");
            assert_eq!(outcome(&o, "RunsWhole"), &Outcome::Pass, "{shape}: {o:?}");
            assert_eq!(
                outcome(&o, "StopsBeforeTheRename"),
                &Outcome::Fail("stop".into()),
                "{shape}: {o:?}"
            );
            for test in ["ReadsKeyAudit", "ReadsFieldAudit"] {
                match wrote {
                    true => not_run(&o, test),
                    false => assert_eq!(outcome(&o, test), &Outcome::Pass, "{shape}, {test}"),
                }
            }
            assert_eq!(outcome(&o, "ReadsNoAudit"), &Outcome::Pass, "{shape}");
        }
    }
}

/// Which company the renamed record names is not asked: an earlier codeunit can have left another one in any object that
/// outlives it. What only the related rows' subscribers write stays not known, and a table they do not write is known.
#[test]
fn a_rename_a_partial_codeunit_did_not_reach_leaves_what_the_related_rows_subscribers_write_unknown() {
    let helper = r#"codeunit 51851 Helper { var P: Record Parent;
        procedure Switch() begin P.ChangeCompany('OTHER'); end;
        procedure Renames() begin P.Rename('B'); end; }"#;
    let held_instance = r#"codeunit 51852 Holder { SingleInstance = true; var H: Codeunit Helper;
        procedure Switch() begin H.Switch(); end;
        procedure Renames() begin H.Renames(); end; }"#;
    let bound = r#"codeunit 51853 Bound { EventSubscriberInstance = Manual; var P: Record Parent;
        procedure Switch() begin P.ChangeCompany('OTHER'); end;
        [EventSubscriber(ObjectType::Codeunit, Codeunit::Holder, 'OnRenames', '', false, false)]
        local procedure Renames() begin P.Rename('B'); end; }
        codeunit 51852 Holder { SingleInstance = true; var B: Codeunit Bound;
        procedure Switch() begin B.Switch(); BindSubscription(B); end;
        procedure Renames() begin OnRenames(); end;
        [IntegrationEvent(false, false)] local procedure OnRenames() begin end; }"#;
    let table_global = r#"table 51856 Carrier { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } var P: Record Parent;
        procedure Switch() begin P.ChangeCompany('OTHER'); end;
        procedure Renames() begin P.Rename('B'); end; }
        codeunit 51852 Holder { SingleInstance = true; var C: Record Carrier;
        procedure Switch() begin C.Switch(); end;
        procedure Renames() begin C.Renames(); end; }"#;
    // The own reach is not measured when it writes a global of a manual subscriber: every table the codeunit names counts.
    for (shape, objects, measured) in [
        ("helper", format!("{helper}\n{held_instance}"), true),
        ("manual subscriber", bound.to_string(), false),
        ("table global", table_global.to_string(), true),
    ] {
        let o = renames(&objects, true);
        assert_eq!(
            outcome(&o, "StopsBeforeTheRename"),
            &Outcome::Fail("stop".into()),
            "{shape}: {o:?}"
        );
        for test in ["ReadsKeyAudit", "ReadsFieldAudit"] {
            let read = outcome(&o, test);
            assert!(matches!(read, Outcome::NotRun(_)), "{shape}, {test}: {read:?}");
        }
        let control = outcome(&o, "ReadsNoAudit");
        assert_eq!(control == &Outcome::Pass, measured, "{shape}: {control:?}");
    }
}

/// A store the partial codeunit only reads, once it changed the other one: not known when a company open can change it.
#[test]
fn a_sequence_a_partial_codeunit_only_reads_and_a_company_open_can_take_stays_unknown() {
    let changes = "IsolatedStorage.Set('PDL_OWN', 'P');";
    let reads = "if NumberSequence.Exists('PDL_OPENED') then;";
    let open = "if N <> 0 then NumberSequence.Insert('PDL_OPENED');";
    for (before, known) in [
        (format!("{changes} {reads} {START}"), false),
        (format!("{changes} {reads}"), true),
        (format!("{changes} {START}"), true),
    ] {
        let o = opened_by(&before, open, "");
        match known {
            true => assert_eq!(outcome(&o, "ReadsTheOpenedSequence"), &Outcome::Pass, "{before}: {o:?}"),
            false => not_run(&o, "ReadsTheOpenedSequence"),
        }
        not_run(&o, "ReadsTheOpenedKey");
    }
}

/// The trigger setup enables OnDatabaseInsert for "Asked Row" when "Switch Row" has a row, and "Earlier Partial" stops before
/// `{earlier}`, which may be what writes that row. It does not name "Switch Row". Then "Asking Partial" inserts an "Asked Row".
const ASKED: &str = r#"
table 51860 "Asked Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 51861 "Source Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 51862 "Source Child" { fields { field(1; P; Code[20]) { TableRelation = "Source Row"; } } keys { key(PK; P) { } } }
table 51863 "Plain Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
codeunit 51860 "Switch Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"Source Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnSource(var Rec: Record "Source Row"; RunTrigger: Boolean) var S: Record "Switch Row"; begin if S.Insert() then; end;
    [EventSubscriber(ObjectType::Table, Database::"Source Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnSourceModify(var Rec: Record "Source Row"; var xRec: Record "Source Row"; RunTrigger: Boolean) var S: Record "Switch Row"; begin if S.Modify() then; end;
    [EventSubscriber(ObjectType::Table, Database::"Source Child", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnChild(var Rec: Record "Source Child"; var xRec: Record "Source Child"; RunTrigger: Boolean) var S: Record "Switch Row"; begin if S.Insert() then; end;
}
codeunit 51806 "Earlier Partial"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;
    {earlier onrun}
    [Test] procedure StopsEarly() var Plain: Record "Plain Row"; {variable} begin {stop} {earlier} end;
}
codeunit 51807 "Asking Partial"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;
    {onrun}
    [Test] procedure AsksTheSetup() var Asked: Record "Asked Row"; begin if Asked.Insert() then; Commit(); Error('asked'); end;
}
codeunit 51849 "Switch Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;
    [Test] procedure ReadsTheSwitch() var S: Record "Switch Row"; begin if S.IsEmpty() then; end;
}
"#;

/// The trigger setup ask of a partial codeunit counts only when it reads no table an earlier codeunit can have left otherwise
/// than BC's run of it did: also one that no codeunit changed or names, such as a table only a subscriber writes. A reader of
/// that table still runs, as on main.
#[test]
fn a_trigger_setup_that_reads_a_table_an_earlier_partial_codeunit_can_have_written_keeps_the_full_reach() {
    const STOP: &str = "trigger OnRun() begin Error('stopped'); end;";
    let setup = "if TableId = Database::\"Asked Row\" then if not Switch.IsEmpty() then OnDatabaseInsert := true;";
    const SOURCE: &str = "Source: Record \"Source Row\";";
    for (variable, earlier, known) in [
        (SOURCE, "Source.Insert();", false),
        (SOURCE, "Source.Rename('B');", false),
        (SOURCE, "Source.Modify();", false),
        // It can have written any table.
        ("Any: RecordRef;", "Any.Open(StrLen(Plain.K) + 1); Any.Modify();", false),
        // Nothing it can run writes the switch.
        ("", "Plain.Insert();", true),
        // Nor here, but a record variable brings the subscribers of its table's events into a reach (`written.rs` `slot`):
        // main's answer stays.
        (SOURCE, "Plain.Insert();", false),
    ] {
        for (earlier_onrun, onrun) in [("", ""), ("", STOP), (STOP, "")] {
            let more = ASKED
                .replace("{earlier onrun}", earlier_onrun)
                .replace("{variable}", variable)
                .replace("{stop}", "if Plain.K = '' then Error('early');")
                .replace("{onrun}", onrun)
                .replace("{earlier}", earlier);
            let o = outcomes_of("Partial Row", "", setup, &more);
            let shape = format!("{variable} {earlier} [{earlier_onrun}] [{onrun}]: {o:?}");
            assert_ne!(outcome(&o, "StopsEarly"), &Outcome::Pass, "{shape}");
            assert_ne!(outcome(&o, "AsksTheSetup"), &Outcome::Pass, "{shape}");
            // When either codeunit stopped before its tests the full reach stays, as on main.
            let counts = known && earlier_onrun.is_empty() && onrun.is_empty();
            for test in ["ReadsTheWholeRow", "TakesTheNextNumber"] {
                assert_eq!(outcome(&o, test) == &Outcome::Pass, counts, "{test}: {shape}");
            }
            // What a codeunit that stopped before its tests can write is in the carry (`not_run_link.rs`), what a partial one
            // can write without naming it is not, nor what a write through a RecordRef can reach (main's answer too).
            let reader = outcome(&o, "ReadsTheSwitch");
            let in_the_carry = !earlier_onrun.is_empty() && variable == SOURCE;
            assert_eq!(reader == &Outcome::Pass, !in_the_carry, "{shape}");
        }
    }
}

/// A codeunit that ran to its end, but from what an earlier one left not known or after a refused step, can have taken
/// another branch than in BC: the trigger setup may not read what its other branches write either.
#[test]
fn a_trigger_setup_that_reads_a_table_a_codeunit_after_an_unknown_state_can_have_written_keeps_the_full_reach() {
    const FIRST: &str = r#"
codeunit 51805 "Leaves Plain Rows"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;
    {first onrun}
    [Test] procedure LeavesARow() var Plain: Record "Plain Row"; begin Plain.Insert(); Commit(); {end} end;
}
"#;
    // Refused while it runs, so its reach stays known.
    const REFUSED: &str = "trigger OnRun() begin Sleep(-1); end;";
    let setup = "if TableId = Database::\"Asked Row\" then if not Switch.IsEmpty() then OnDatabaseInsert := true;";
    for (first_onrun, end, middle_runs) in [("", "Error('early');", false), (REFUSED, "", true)] {
        for (variable, other_branch, known) in [
            ("Source: Record \"Source Row\";", "Source.Insert();", false),
            ("", "exit;", true),
        ] {
            let first = FIRST.replace("{first onrun}", first_onrun).replace("{end}", end);
            let more = ASKED
                .replace("{earlier onrun}", "")
                .replace("{variable}", variable)
                .replace("{stop}", "if Plain.Count() > 5 then")
                .replace("{onrun}", "")
                .replace("{earlier}", other_branch);
            let o = outcomes_of("Partial Row", "", setup, &(first + &more));
            let shape = format!("[{first_onrun}] {other_branch}: {o:?}");
            assert_eq!(outcome(&o, "LeavesARow") == &Outcome::Pass, middle_runs, "{shape}");
            assert_eq!(outcome(&o, "StopsEarly") == &Outcome::Pass, middle_runs, "{shape}");
            assert_ne!(outcome(&o, "AsksTheSetup"), &Outcome::Pass, "{shape}");
            assert_eq!(outcome(&o, "ReadsTheWholeRow") == &Outcome::Pass, known, "{shape}");
        }
    }
}
