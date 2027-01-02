//! What a codeunit under RequiredTestIsolation = Disabled that ran with a failed test (a partial link of the carry chain,
//! `run.rs` `carry_disabled`) leaves not known for the later codeunits: the tables and stores its full reach can change, with
//! the subscribers of the `Global Triggers` database events, and what the company opens of its started sessions changed.

use super::refused_chain_link::outcome;
use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

/// A subscriber of a database event that writes through a RecordRef and takes a number: the full reach of every codeunit
/// that writes any table then holds both. [`APP`] has an empty one.
const WIDE_EVENT: &str = "if NumberSequence.Exists('PDL_EVENT') then N := NumberSequence.Next('PDL_EVENT') else NumberSequence.Insert('PDL_EVENT'); if N > 1000 then begin Again.Open(RecRef.Number); Again.Insert(); end;";
const EVENT: &str = "/* the body of the database event subscriber */";

/// The setup enables OnDatabaseInsert for "Enabled Row" only.
const APP: &str = r#"
table 51800 "Partial Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51801 "Enabled Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51802 "Whole Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51805 "Switch Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 51800 "Partial Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"Enabled Row" then OnDatabaseInsert := true;
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure OnInsert(RecRef: RecordRef)
    var Again: RecordRef; N: BigInteger;
    begin
        /* the body of the database event subscriber */
    end;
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
    var R: Record "Partial Row"; {named} Switch: Record "Switch Row"; Id: Integer;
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
    [Test] procedure ReadsThePartialRow() var R: Record "Partial Row"; begin if R.IsEmpty() then; end;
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

/// The outcomes of [`APP`] on the TestRunnerHub, with the statements `before` in front of the write of "Partial Writer"
/// (they may name `Opened`, a record of "Opened Row") and the objects `more`.
fn outcomes_of(before: &str, more: &str) -> Vec<(String, Outcome)> {
    outcomes_in(app_of(before, more))
}

fn app_of(before: &str, more: &str) -> String {
    let named = if before.contains("Opened.") {
        "Opened: Record \"Opened Row\";"
    } else {
        ""
    };
    let app = APP.replace("{before}", before).replace("{named}", named);
    app.replace("{more}", more)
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

/// The full reach counts, with the subscribers of the database events of every table, also of one whose setup enables none.
#[test]
fn a_partial_disabled_codeunit_keeps_its_full_reach() {
    assert_later(&outcomes_of("", ""), true);
    assert_later(&outcomes_in(app_of("", "").replace(EVENT, WIDE_EVENT)), false);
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
    let o = outcomes_of(started, OPENED);
    assert_later(&o, true);
    not_run(&o, "ReadsTheOpenedRow");
    // Without a started session the open of the codeunit's own session leaves nothing (`not_run_link.rs`).
    let o = outcomes_of("", OPENED);
    assert_later(&o, true);
    assert_eq!(outcome(&o, "ReadsTheOpenedRow"), &Outcome::Pass, "{o:?}");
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
    app_of(before, &format!("{objects}{more}"))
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

/// A key that an earlier whole codeunit set stays known after an open that changed another key.
#[test]
fn a_key_of_an_earlier_whole_codeunit_stays_known_after_an_open_that_changed_another_one() {
    let whole = FIRST.replace("if R.IsEmpty() then;", "IsolatedStorage.Set('PDL_NAMED', 'W');");
    let o = opened_by(START, "IsolatedStorage.Set('PDL_OPENED', 'O');", &whole);
    assert_eq!(outcome(&o, "FirstWrites"), &Outcome::Pass, "{o:?}");
    not_run(&o, "ReadsTheOpenedKey");
    assert_eq!(outcome(&o, "ReadsTheNamedKey"), &Outcome::Pass, "{o:?}");
}

/// `TaskScheduler.CanCreateTask` leaves nothing, so a partial codeunit that calls it leaves the stores known.
#[test]
fn a_partial_disabled_codeunit_that_asks_for_tasks_leaves_the_stores_known() {
    assert_later(&outcomes_of("if TaskScheduler.CanCreateTask() then;", ""), true);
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

/// A codeunit that stops before its tests, after the company open of the session it started changed something: the later
/// readers keep the answer they had before a partial codeunit's reach was bounded. No partial codeunit names the tables. The
/// stores were held back: "Partial Writer" fails and "Sequence Writer" changes one.
#[test]
fn what_an_open_subscriber_changed_for_a_codeunit_that_stopped_refuses_no_reader_of_its_tables_alone() {
    let o = opened_by("", &format!("{CHANGES} {NAMES}"), STOPS);
    assert!(matches!(outcome(&o, "NeverRuns"), Outcome::NotRun(_)), "{o:?}");
    for test in ["ReadsTheOpenedRow", "ReadsTheNamedRow"] {
        assert_eq!(outcome(&o, test), &Outcome::Pass, "{test}: {o:?}");
    }
    for test in ["ReadsTheOpenedSequence", "ReadsTheOpenedKey"] {
        not_run(&o, test);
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

/// A whole codeunit that makes a sequence, and one with id `id` that only reads the opened row and fails.
fn whole_and_reading(id: u32) -> String {
    let whole = FIRST.replace("if R.IsEmpty() then;", "NumberSequence.Insert('PDL_FIRST');");
    format!(
        r#"{whole}
codeunit {id} "Opened Namer"
{{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;
    [Test] procedure ReadsAndFails() var Opened: Record "Opened Row"; begin if Opened.IsEmpty() then; Error('reads'); end;
}}
"#
    )
}

/// After a codeunit that stopped, what its sessions' company opens can change refuses the later readers where the other
/// codeunits of the chain refused them before the reach of a partial one was bounded: the tables a partial one names, in
/// either order, and the stores once one changed. Also what this run undid: BC's run of the open left it (the 28 series,
/// tests/neighbors/bump-partial-bound-stopped).
#[test]
fn what_the_open_of_a_stopped_codeunit_can_change_refuses_the_readers_a_partial_one_refused() {
    for id in [51806, 51811] {
        let more = format!("{}{STOPS}", whole_and_reading(id));
        for o in [
            opened_by("", &format!("{CHANGES} {NAMES}"), &more),
            chained("N", "", None, NOT_SERVED, &more),
        ] {
            assert!(matches!(outcome(&o, "NeverRuns"), Outcome::NotRun(_)), "{o:?}");
            for test in CHANGED_READERS {
                not_run(&o, test);
            }
            assert_eq!(outcome(&o, "ReadsTheNamedRow"), &Outcome::Pass, "{id}: {o:?}");
        }
        // An open that can not write the table leaves it known.
        let o = opened_by("", NAMES, &more);
        assert_eq!(outcome(&o, "ReadsTheOpenedRow"), &Outcome::Pass, "{id}: {o:?}");
    }
}

/// The same after a codeunit that ran, whole or in part, and whose started session's open was undone here: BC's run of that
/// open wrote the row and set the key (the 28 series, tests/neighbors/bump-partial-bound-undone).
#[test]
fn what_an_undone_open_can_change_refuses_the_readers_a_partial_one_refused() {
    const WHOLE_STARTER: &str = r#"
codeunit 51807 "Whole Starter"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;
    [Test] procedure Starts() var Id: Integer; begin StartSession(Id, Codeunit::"Quiet Session"); end;
}
"#;
    let open = format!("{CHANGES} {NOT_SERVED}");
    for (before, starter) in [("", WHOLE_STARTER), (START, "")] {
        let more = format!("{}{starter}", whole_and_reading(51806));
        let o = opened_by(before, &open, &more);
        for test in CHANGED_READERS {
            not_run(&o, test);
        }
    }
}

/// The same when that codeunit is the first link of the chain and changed a store itself: no earlier link widens what it
/// left, and a reader right after it is held back as on main. BC keeps the key (the 28 series,
/// tests/neighbors/bump-partial-bound-undone-first). With no store changed nothing is held back, as on main.
#[test]
fn what_an_undone_open_can_change_counts_for_the_reader_after_the_first_link() {
    const EARLY: &str = r#"
codeunit 51811 "Early Key Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;
    [Test] procedure ReadsTheKeyEarly() begin if IsolatedStorage.Contains('PDL_OPENED') then; end;
}
"#;
    let undone = format!("{CHANGES} {NOT_SERVED}");
    let own = format!("NumberSequence.Insert('PDL_OWN'); {START}");
    let o = opened_by(&own, &undone, EARLY);
    not_run(&o, "ReadsTheKeyEarly");
    let o = opened_by(START, &undone, EARLY);
    assert_eq!(outcome(&o, "ReadsTheKeyEarly"), &Outcome::Pass, "{o:?}");
    // An open that stands and can not change isolated storage leaves it known.
    let o = opened_by(&own, "R.K := 'O'; R.Insert();", EARLY);
    assert_eq!(outcome(&o, "ReadsTheKeyEarly"), &Outcome::Pass, "{o:?}");
}

/// A stopped codeunit that reaches StartSession through a call, and one that runs an id known only at run time, hold the
/// rows back like one that starts the session itself: the last one starts none here, which its static reach can not tell
/// (the 28 series, tests/neighbors/bump-partial-bound-stopped-calls).
#[test]
fn a_stopped_codeunit_that_may_start_a_session_through_a_call_holds_the_rows_back() {
    const STARTER: &str = r#"
codeunit 51805 "Session Starter" { trigger OnRun() var Id: Integer; begin StartSession(Id, Codeunit::"Quiet Session"); end; }
"#;
    for call in [
        "Codeunit.Run(Codeunit::\"Session Starter\");",
        "Id := Codeunit::\"Session Starter\"; Codeunit.Run(Id);",
        "Id := Codeunit::\"Quiet Session\"; Codeunit.Run(Id);",
    ] {
        let more = format!("{}{STARTER}{}", whole_and_reading(51806), STOPS.replace(START, call));
        assert!(more.contains(call));
        let o = opened_by("", &format!("{CHANGES} {NAMES}"), &more);
        assert!(matches!(outcome(&o, "NeverRuns"), Outcome::NotRun(_)), "{o:?}");
        not_run(&o, "ReadsTheOpenedRow");
    }
}

/// What an inner session's company open changed counts only while the open around it stands: an open that is undone gives
/// the rows, the numbers and the keys back, so it refuses no later reader where no partial codeunit names its tables.
#[test]
fn what_an_undone_open_changed_through_an_inner_session_refuses_no_later_reader() {
    let undone = chained("N", START, None, NOT_SERVED, "");
    for test in ["ReadsTheOpenedRow", "ReadsTheNamedRow"] {
        assert_eq!(outcome(&undone, test), &Outcome::Pass, "{test}: {undone:?}");
    }
    // BC keeps the stores of the undone open (the 28 series, tests/neighbors/bump-partial-bound-undone): held back, as on main.
    for test in (CHANGED_READERS.into_iter().chain(NAMED_READERS)).filter(|t| !t.ends_with("Row")) {
        not_run(&undone, test);
    }
    // [`NAMES`] is behind `if N <> 0`. With the session id in `N`, the statements `StartSession(N, ...); ... if N <> 0 then
    // begin Named.Insert(); ...` of the open that stands change what it names, too. With the id in `Chain` it names only.
    for (id, named_changed) in [("N", true), ("Chain", false)] {
        let stands = chained(id, START, None, "", "");
        for test in CHANGED_READERS {
            not_run(&stands, test);
        }
        for test in NAMED_READERS {
            if named_changed {
                not_run(&stands, test);
            } else {
                assert_eq!(outcome(&stands, test), &Outcome::Pass, "{test}: {stands:?}");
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
    // BC keeps the stores of the undone open (the 28 series, tests/neighbors/bump-partial-bound-undone): held back, as on main.
    assert_eq!(outcome(&o, "ReadsTheOpenedRow"), &Outcome::Pass, "{o:?}");
    not_run(&o, "ReadsTheOpenedSequence");
    not_run(&o, "ReadsTheOpenedKey");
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

/// A company open whose reach is known counts for the tables it can write only.
#[test]
fn a_company_open_with_a_known_reach_counts_for_the_tables_it_can_write_only() {
    for (open, known) in [
        ("if N <> 0 then R.Insert();", false),
        ("if N <> 0 then Named.Insert();", true),
    ] {
        let o = opened_by(&format!("if Opened.IsEmpty() then; {START}"), open, "");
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
        let app = opened_app("", "if N <> 0 then R.Insert();", &stops.replace("{then}", &then));
        let o = outcomes_in(app.replace(EVENT, WIDE_EVENT));
        assert!(matches!(outcome(&o, "NeverRuns"), Outcome::NotRun(_)), "{o:?}");
        let read = outcome(&o, "ReadsTheOpenedRow");
        assert!(matches!(read, Outcome::NotRun(_)) != known, "{then}: {o:?}");
        assert_eq!(outcome(&o, "ReadsTheNamedRow"), &Outcome::Pass, "{then}: {o:?}");
    }
}

/// A partial codeunit that did not reach its Rename, of a parent of each kind of related row. `{objects}` holds the record
/// that is renamed ([`renames`]). One codeunit per reader: a test after a refused one of its codeunit is refused with it.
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
    var KA: Record "Key Audit"; FA: Record "Field Audit"; NA: Record "No Audit"; Holder: Codeunit Holder;
    begin if KA.IsEmpty() and FA.IsEmpty() and NA.IsEmpty() then; Error('stop'); Holder.Renames(); end;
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

/// The outcomes of [`RENAMES`] with `objects`.
fn renames(objects: &str) -> Vec<(String, Outcome)> {
    outcomes_of("", &RENAMES.replace("{objects}", objects))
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
    // The Rename is in the company open of a session the codeunit can start.
    let open = r#"codeunit 51852 Holder { procedure Renames() var Id: Integer; begin StartSession(Id, Codeunit::"Quiet Session"); end;
        [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
        local procedure Opened() var P: Record Parent; begin if SessionId() = -1 then P.Rename('B'); end; }"#;
    for (shape, objects) in [
        ("helper", format!("{helper}\n{held_instance}")),
        ("manual subscriber", bound.to_string()),
        ("table global", table_global.to_string()),
        ("company open", open.to_string()),
    ] {
        let o = renames(&objects);
        assert_eq!(
            outcome(&o, "StopsBeforeTheRename"),
            &Outcome::Fail("stop".into()),
            "{shape}: {o:?}"
        );
        for test in ["ReadsKeyAudit", "ReadsFieldAudit"] {
            let read = outcome(&o, test);
            assert!(matches!(read, Outcome::NotRun(_)), "{shape}, {test}: {read:?}");
        }
        assert_eq!(outcome(&o, "ReadsNoAudit"), &Outcome::Pass, "{shape}");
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
        (format!("{changes} Commit(); {START}"), true),
        // The start is refused here (an uncommitted write): BC's run of it may have opened a company.
        (format!("{changes} {START}"), false),
    ] {
        let o = opened_by(&before, open, "");
        match known {
            true => assert_eq!(outcome(&o, "ReadsTheOpenedSequence"), &Outcome::Pass, "{before}: {o:?}"),
            false => not_run(&o, "ReadsTheOpenedSequence"),
        }
        not_run(&o, "ReadsTheOpenedKey");
    }
}

/// A codeunit that ran whole set `KEPT_K`, which is followed to the next codeunit. `{open}` is the company open of the
/// sessions, which al-runner undoes; `{own}`, `{later}` and `{reader}` place the StartSession.
const FOLLOWED_KEY: &str = r#"
table 51860 "Kept Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 51860 "Kept Quiet" { trigger OnRun() begin end; }
codeunit 51861 "Kept Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Opened() var R: Record "Kept Row";
    begin
        if CurrentClientType() <> ClientType::Background then exit;
        {open}
    end;
}
codeunit 51862 "Kept Setter"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;
    [Test] procedure Sets() var Id: Integer; begin IsolatedStorage.Set('KEPT_K', 'a'); Commit(); {own} end;
}
codeunit 51863 "Kept Later"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;
    [Test] procedure Later() var Id: Integer; begin {later} end;
}
codeunit 51864 "Kept Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;
    [Test] procedure Reads() var Id: Integer; W: Record "Kept Written"; begin W.K := '1'; W.Insert(); Commit(); {reader} if IsolatedStorage.Contains('KEPT_K') then; end;
    [Test] procedure WritesAfter() var W: Record "Kept Written"; begin W.K := '2'; W.Insert(); end;
}
table 51865 "Kept Written" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 51865 "Kept Written Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;
    [Test] procedure TheRowsAreThere() var W: Record "Kept Written"; begin W.Get('1'); W.Get('2'); end;
}
"#;

/// An undone open that can change isolated storage leaves no key followed: BC's run of it kept what it set, also where
/// al-runner stopped before the statement (measured on the 28 series, tests/neighbors/bump-partial-bound-undone-first). The
/// start is in the codeunit that set the key, in a later one, and in the reader itself, whose rows stay known (the same
/// series, tests/neighbors/bump-partial-bound-undone-reader). Only a codeunit under Disabled isolation can start a session.
#[test]
fn an_undone_open_that_can_change_isolated_storage_leaves_no_key_followed() {
    const STARTS: &str = "StartSession(Id, Codeunit::\"Kept Quiet\");";
    // The open stops at a key with a trailing space beside a stored one, which al-runner refuses: its Set never runs here.
    const SETS_THE_KEY: &str = "if IsolatedStorage.Contains('KEPT_K ') then; IsolatedStorage.Set('KEPT_K', 'b');";
    let reads = |open: &str, own: &str, later: &str, reader: &str| {
        let app = FOLLOWED_KEY.replace("{open}", open).replace("{own}", own);
        let o = outcomes_in(app.replace("{later}", later).replace("{reader}", reader));
        assert_eq!(outcome(&o, "Sets"), &Outcome::Pass, "{o:?}");
        assert_eq!(outcome(&o, "Later"), &Outcome::Pass, "{o:?}");
        // The reader runs to its end before its tests are refused: what it wrote stays known to the later codeunits.
        assert_eq!(outcome(&o, "TheRowsAreThere"), &Outcome::Pass, "{o:?}");
        outcome(&o, "Reads").clone()
    };
    for (own, later, reader) in [(STARTS, "", ""), ("", STARTS, ""), ("", "", STARTS)] {
        let read = reads(SETS_THE_KEY, own, later, reader);
        assert!(
            matches!(read, Outcome::NotRun(_)),
            "own {own:?}, later {later:?}, reader {reader:?}: {read:?}"
        );
        // An open that can not change isolated storage, undone too, leaves the key followed to the later codeunits. In the
        // reader itself any undone open refuses the key: there the reach is not asked.
        let read = reads("Sleep(1); if R.IsEmpty() then R.Insert();", own, later, reader);
        assert_eq!(
            matches!(read, Outcome::NotRun(_)),
            !reader.is_empty(),
            "own {own:?}, later {later:?}, reader {reader:?}: {read:?}"
        );
    }
}
