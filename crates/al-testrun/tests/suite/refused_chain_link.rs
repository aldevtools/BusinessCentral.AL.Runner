//! A chain codeunit that was not run as a whole (`corpus.rs` `not_run_link`) holds back only the later codeunits that
//! read what it can leave them. Under runner 130450 (the BC 27 legs, corpus:"LT RQ Codeunit B"/RQ_C11_NextCodeunitSees
//! #else) a codeunit with Codeunit isolation leaves its OnRun trigger's writes and the numbers its tests took
//! (testlibraries the file header of corpus:"LT Y35 A0 Prepare"); its tests' rows are rolled back with it. The
//! BC 27.5 shape of al-runner issue 7343: corpus:"LGN Login Checklist Tests" (codeunit 77323) is refused because
//! Microsoft's login code cannot run here, and held back every later codeunit that read a table its tests name.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, Manifest, RunOptions, SuiteRun};

/// Stands in for System Application's login code, which stops here (the BC 27.5 corpus run reads G/L Entry demo rows).
const DEP: &str = r#"
table 1990 "Guided Experience Item" { fields { field(1; "Object ID"; Integer) { } } keys { key(PK; "Object ID") { Clustered = true; } } }
codeunit 150 "System Initialization"
{
    [IntegrationEvent(false, false)] internal procedure OnAfterLogin() begin end;
}
codeunit 151 "System Initialization Impl."
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure InitCompany()
    var SystemInitialization: Codeunit "System Initialization";
    begin
        SystemInitialization.OnAfterLogin();
    end;
}
codeunit 152 "Login Stops"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure StopsHere()
    begin
        Error('The login code cannot run here.');
    end;
}
codeunit 1990 "Guided Experience"
{
    procedure InsertAssistedSetup(ObjectID: Integer)
    var G: Record "Guided Experience Item";
    begin
        G."Object ID" := ObjectID; G.Insert();
    end;
    procedure Exists(ObjectID: Integer): Boolean
    var G: Record "Guided Experience Item";
    begin
        exit(G.Get(ObjectID));
    end;
}
"#;

/// `on_run` is the body of the refused codeunit's OnRun trigger (`None`: it has none).
fn main_src(on_run: Option<&str>) -> String {
    let trigger = on_run.map_or(String::new(), |b| {
        format!("    trigger OnRun() var R: Record \"Row\"; begin {b} end;\n")
    });
    format!(
        r#"
table 51100 "Row" {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ Clustered = true; }} }} }}
codeunit 51101 "Login Subs"
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure AfterLogin()
    var G: Codeunit "Guided Experience";
    begin
        G.InsertAssistedSetup(51101);
    end;
}}
codeunit 51102 "Sees The Login"
{{
    Subtype = Test;
{trigger}
    [Test]
    procedure ReadsTheLoginRowAndWritesRows()
    var G: Codeunit "Guided Experience"; R: Record "Row";
    begin
        NumberSequence.Insert('OWN51102');
        if NumberSequence.Next('OWN51102') <> 0 then Error('own sequence');
        R.K := 'TEST'; R.Insert();
        if not G.Exists(51101) then Error('no login row');
    end;
}}
codeunit 51103 "Reads Rows Later"
{{
    Subtype = Test;
    [Test]
    procedure SeesNoRow()
    var R: Record "Row";
    begin
        if not R.IsEmpty() then Error('a row is there');
    end;
}}
"#
    )
}

fn app(id: &str, deps: &[&str], src: &str) -> AppSource {
    AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src.into())],
    }
}

fn manifest(p: &str) -> Manifest {
    Manifest {
        unsourced: Default::default(),
        implied_dependencies: Vec::new(),
        propagate_dependencies: None,
        listed_dependencies: None,
        publisher: p.into(),
        version: "1.0.0.0".into(),
        resources: vec![],
        include_source: false,
        target: String::new(),
        logo: None,
        description: None,
        layout_files: Vec::new(),
        id_ranges: Vec::new(),
        translations: false,
        package_data: false,
        package_data_files: Vec::new(),
        web_services: Default::default(),
        translation_files: Vec::new(),
        translation_source: None,
        runtime: None,
        app_json_keys: Vec::new(),
        internals_visible_to: Vec::new(),
        symbols: vec![],
    }
}

fn outcomes(main: &str) -> Vec<(String, Outcome)> {
    outcomes_over(main, DEP)
}

pub(super) fn outcomes_over(main: &str, dep: &str) -> Vec<(String, Outcome)> {
    outcomes_with(main, dep, &RunOptions::default())
}

fn outcomes_with(main: &str, dep: &str, opts: &RunOptions) -> Vec<(String, Outcome)> {
    let rt = CorpusRuntime::try_run_suites_with(
        vec![app("main", &["dep"], main), app("dep", &[], dep)],
        vec![al_sema::AppKind::Workspace, al_sema::AppKind::Dependency],
        &[manifest("Me"), manifest("Microsoft")],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        opts,
    )
    .expect("the run starts");
    let mut o: Vec<_> = rt
        .results()
        .iter()
        .map(|r| (r.test.clone(), r.outcome.clone()))
        .collect();
    o.sort_by(|a, b| a.0.cmp(&b.0));
    o
}

pub(super) fn outcome<'a>(o: &'a [(String, Outcome)], test: &str) -> &'a Outcome {
    &o.iter()
        .find(|(t, _)| t == test)
        .unwrap_or_else(|| panic!("no {test} in {o:?}"))
        .1
}

#[test]
fn a_refused_codeunit_without_on_run_does_not_hold_back_a_reader_of_its_tests_rows() {
    let o = outcomes(&main_src(None));
    assert!(
        matches!(outcome(&o, "ReadsTheLoginRowAndWritesRows"), Outcome::NotRun(m) if m.contains("The login code cannot run here")),
        "{o:?}"
    );
    assert_eq!(outcome(&o, "SeesNoRow"), &Outcome::Pass, "{o:?}");
}

#[test]
fn a_refused_codeunit_whose_on_run_writes_a_table_holds_back_its_readers() {
    let o = outcomes(&main_src(Some("R.K := 'ONRUN'; R.Insert();")));
    assert!(
        matches!(outcome(&o, "ReadsTheLoginRowAndWritesRows"), Outcome::NotRun(_)),
        "{o:?}"
    );
    assert!(
        matches!(outcome(&o, "SeesNoRow"), Outcome::NotRun(m) if m.contains("Sees The Login")),
        "{o:?}"
    );
}

// The numbers the refused codeunit's tests took from a sequence the install code made are not rolled back with it
// (the file header of corpus:"LT Y35 A0 Prepare", C302_B2_TestWritesStorage corpus:"LT Y35 B2 Reads Test"/C302_B2_TestWritesStorage): what it left there is not known.
#[test]
fn a_refused_codeunit_whose_tests_take_numbers_holds_back_a_reader_of_number_sequences() {
    let main = main_src(None)
        .replace(
            "        NumberSequence.Insert('OWN51102');\n        if NumberSequence.Next('OWN51102') <> 0 then Error('own sequence');",
            "        if NumberSequence.Next('SHARED51100') < 0 then Error('shared sequence');",
        )
        .replace(
            "        if not R.IsEmpty() then Error('a row is there');",
            "        if NumberSequence.Next('SHARED51100') <> 0 then Error('a number was taken');",
        )
;
    assert!(main.contains("Next('SHARED51100') < 0") && main.contains("<> 0 then Error('a number was taken')"));
    let dep = format!("{DEP}{}", INSTALLS);
    // ADR-066 amendment 12: by default every test codeunit starts from the baseline's sequence values and nothing is held
    // back for numbers an earlier codeunit took; `--strict-order` keeps BC's order and the hold-back.
    let strict = RunOptions {
        strict_order: true,
        ..RunOptions::default()
    };
    let o = outcomes_with(&main, &dep, &strict);
    assert!(
        matches!(outcome(&o, "SeesNoRow"), Outcome::NotRun(m) if m.contains("Sees The Login")),
        "{o:?}"
    );
}

const INSTALLS: &str = r#"
codeunit 50221 "Installs A Sequence"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany() begin NumberSequence.Insert('SHARED51100'); end;
}
"#;

// The same with the number taken in a message handler of the refused codeunit's test: the handler functions a test names
// are part of what its tests can take (review of al-runner PR 8363).
#[test]
fn a_refused_codeunit_whose_test_takes_numbers_in_a_handler_holds_back_a_reader_of_number_sequences() {
    let main = main_src(None)
        .replace(
            "        NumberSequence.Insert('OWN51102');\n        if NumberSequence.Next('OWN51102') <> 0 then Error('own sequence');",
            "        Message('take');",
        )
        .replace(
            "    [Test]\n    procedure ReadsTheLoginRowAndWritesRows()",
            "    [MessageHandler] procedure Take(T: Text[1024]) begin if NumberSequence.Next('SHARED51100') < 0 then Error('shared sequence'); end;\n    [Test]\n    [HandlerFunctions('Take')]\n    procedure ReadsTheLoginRowAndWritesRows()",
        )
        .replace(
            "        if not R.IsEmpty() then Error('a row is there');",
            "        if NumberSequence.Next('SHARED51100') <> 0 then Error('a number was taken');",
        );
    assert!(main.contains("[HandlerFunctions('Take')]") && main.contains("Message('take')"));
    assert!(main.contains("<> 0 then Error('a number was taken')"));
    let dep = format!("{DEP}{}", INSTALLS);
    let strict = RunOptions {
        strict_order: true,
        ..RunOptions::default()
    };
    let o = outcomes_with(&main, &dep, &strict);
    assert!(
        matches!(outcome(&o, "SeesNoRow"), Outcome::NotRun(m) if m.contains("Sees The Login")),
        "{o:?}"
    );
}

// Under TestIsolation = Disabled the refused codeunit's tests leave their rows too, also those a handler function of the
// test writes: a later reader of the table is held back (review of al-runner PR 8363, probe stor2). Without the write the
// reader runs.
#[test]
fn under_disabled_isolation_a_refused_codeunit_whose_handler_writes_a_table_holds_back_its_readers() {
    let disabled = RunOptions {
        isolation: Some(al_testrun::isolation::TestIsolation::Disabled),
        ..RunOptions::default()
    };
    let own_sequence = "        NumberSequence.Insert('OWN51102');\n        if NumberSequence.Next('OWN51102') <> 0 then Error('own sequence');\n";
    let writes_in_handler = main_src(None)
        .replace(own_sequence, "")
        .replace("        R.K := 'TEST'; R.Insert();", "        Message('write');")
        .replace(
            "    [Test]\n    procedure ReadsTheLoginRowAndWritesRows()",
            "    [MessageHandler] procedure Write(T: Text[1024]) var R: Record \"Row\"; begin R.K := 'HANDLER'; R.Insert(); end;\n    [Test]\n    [HandlerFunctions('Write')]\n    procedure ReadsTheLoginRowAndWritesRows()",
        );
    assert!(
        writes_in_handler.contains("[HandlerFunctions('Write')]") && writes_in_handler.contains("Message('write')")
    );
    let o = outcomes_with(&writes_in_handler, DEP, &disabled);
    assert!(
        matches!(outcome(&o, "SeesNoRow"), Outcome::NotRun(m) if m.contains("Sees The Login")),
        "{o:?}"
    );
    let writes_nothing = writes_in_handler.replace("R.K := 'HANDLER'; R.Insert();", "");
    let o = outcomes_with(&writes_nothing, DEP, &disabled);
    assert_eq!(outcome(&o, "SeesNoRow"), &Outcome::Pass, "{o:?}");
}

/// A test codeunit refused in its OnRun trigger after the trigger made a number sequence: the shape of codeunit
/// "LT DO Confirm" of corpus PR 1783 (not pinned; al-runner issue 9980), whose Confirm outside a test method is refused.
/// What it left in number sequences is not known. A later codeunit whose run makes no NumberSequence call saw nothing of
/// it and runs, also when its static reach names a sequence; one whose run makes such a call is held back. The refused
/// codeunit cannot change isolated storage, so a reader of it runs. Measured 2026-12-26, standalone app on a local BC, the
/// 28 series, minor 5, two equal runs, runner 130450: Contains is false.
const REFUSED_IN_ON_RUN: &str = r#"
codeunit 51110 "Refused In OnRun"
{
    Subtype = Test;
    trigger OnRun()
    begin
        NumberSequence.Insert('ONRUN51110');
        Commit();
        if Confirm('go on?') then;
    end;
    [Test] procedure RunsAfterItsOnRun() begin end;
}
codeunit 51111 "No Storage Call"
{
    Subtype = Test;
    [Test]
    procedure NamesASequenceItNeverCalls()
    var Calls: Boolean;
    begin
        if Calls then
            if NumberSequence.Exists('ONRUN51110') then Error('the sequence is there');
    end;
}
codeunit 51112 "Sequence Call"
{
    Subtype = Test;
    [Test]
    procedure CallsNumberSequence()
    begin
        if NumberSequence.Exists('OTHER51112') then Error('another sequence is there');
    end;
}
codeunit 51113 "Storage Call"
{
    Subtype = Test;
    [Test]
    procedure CallsIsolatedStorage()
    begin
        if IsolatedStorage.Contains('KEY51113', DataScope::Module) then Error('a key is there');
    end;
}
"#;

const NO_DEP: &str = "codeunit 50999 \"Dep Nothing\" { }";

#[test]
fn a_codeunit_refused_after_its_on_run_made_a_sequence_holds_back_only_runs_that_call_sequences() {
    let o = outcomes_over(REFUSED_IN_ON_RUN, NO_DEP);
    assert_eq!(outcome(&o, "NamesASequenceItNeverCalls"), &Outcome::Pass, "{o:?}");
    assert!(
        matches!(outcome(&o, "CallsNumberSequence"), Outcome::NotRun(m) if m.contains("Refused In OnRun")),
        "{o:?}"
    );
    assert_eq!(outcome(&o, "CallsIsolatedStorage"), &Outcome::Pass, "{o:?}");
}

/// A codeunit's OnRun trigger leaves a known row (runner 130450 carries it); a later codeunit is refused in its OnRun trigger, whose reach
/// writes another table. What the refused codeunit left is not known only in the table its reach writes: a reader of the
/// earlier row runs from the known carry, a reader of the refused codeunit's table is held back (al-runner issue 9980:
/// the BC 27 corpus run of corpus PR 1783, where every codeunit after "LT DO Confirm" read Test Method Line, which the
/// discovery pass before it left).
const KNOWN_THEN_REFUSED: &str = r#"
table 51120 "Known Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51121 "Refused Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 51120 "Known Writer"
{
    Subtype = Test;
    trigger OnRun()
    var R: Record "Known Row";
    begin
        R.K := 'KNOWN'; R.Insert();
    end;
    [Test] procedure WritesTheKnownRow() begin end;
}
codeunit 51121 "Refused Writer"
{
    Subtype = Test;
    trigger OnRun()
    var R: Record "Refused Row";
    begin
        R.K := 'REFUSED'; R.Insert();
        Commit();
        if Confirm('go on?') then;
    end;
    [Test] procedure RunsAfterItsOnRun() begin end;
}
codeunit 51122 "Reads Known"
{
    Subtype = Test;
    [Test]
    procedure SeesTheKnownRow()
    var R: Record "Known Row";
    begin
        R.Get('KNOWN');
    end;
}
codeunit 51123 "Reads Refused"
{
    Subtype = Test;
    [Test]
    procedure ReadsTheRefusedTable()
    var R: Record "Refused Row";
    begin
        if R.Get('REFUSED') then;
    end;
}
"#;

#[test]
fn a_refused_codeunit_holds_back_readers_of_its_own_tables_only_not_of_rows_known_before_it() {
    let o = outcomes_over(KNOWN_THEN_REFUSED, NO_DEP);
    assert_eq!(outcome(&o, "SeesTheKnownRow"), &Outcome::Pass, "{o:?}");
    assert!(
        matches!(outcome(&o, "ReadsTheRefusedTable"), Outcome::NotRun(m) if m.contains("Refused Writer")),
        "{o:?}"
    );
}

/// A codeunit is refused in its OnRun trigger; the codeunits after it run. One of them writes a table without reading
/// what the refused codeunit left: its rows are known, and a reader of them runs (al-runner issue 9980: on the BC 27
/// corpus run of corpus PR 1783 every codeunit after "LT DO Confirm" wrote Test Method Line, which held back every
/// later reader of it). One reads the refused codeunit's table before it writes: its tests are refused, and what it
/// wrote is not known either, so a reader of that is held back.
const RAN_AFTER_REFUSED: &str = r#"
table 51130 "Refused Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51131 "Clean Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51132 "Tainted Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 51130 "Refused Writer"
{
    Subtype = Test;
    trigger OnRun()
    var R: Record "Refused Row";
    begin
        R.K := 'REFUSED'; R.Insert();
        Commit();
        if Confirm('go on?') then;
    end;
    [Test] procedure RunsAfterItsOnRun() begin end;
}
codeunit 51131 "Clean Writer"
{
    Subtype = Test;
    trigger OnRun()
    var R: Record "Clean Row";
    begin
        R.K := 'CLEAN'; R.Insert();
    end;
    [Test] procedure WritesTheCleanRow() begin end;
}
codeunit 51132 "Tainted Writer"
{
    Subtype = Test;
    trigger OnRun()
    var Refused: Record "Refused Row"; R: Record "Tainted Row";
    begin
        if Refused.FindFirst() then R.K := Refused.K else R.K := 'NONE';
        R.Insert();
    end;
    [Test] procedure WritesTheTaintedRow() begin end;
}
codeunit 51133 "Reads Clean"
{
    Subtype = Test;
    [Test]
    procedure SeesTheCleanRow()
    var R: Record "Clean Row";
    begin
        R.Get('CLEAN');
    end;
}
codeunit 51134 "Reads Tainted"
{
    Subtype = Test;
    [Test]
    procedure ReadsTheTaintedTable()
    var R: Record "Tainted Row";
    begin
        if R.FindFirst() then;
    end;
}
"#;

#[test]
fn a_codeunit_run_after_a_refused_one_leaves_known_rows_unless_it_read_what_the_refused_one_left() {
    let o = outcomes_over(RAN_AFTER_REFUSED, NO_DEP);
    assert_eq!(outcome(&o, "SeesTheCleanRow"), &Outcome::Pass, "{o:?}");
    for test in ["WritesTheTaintedRow", "ReadsTheTaintedTable"] {
        assert!(
            matches!(outcome(&o, test), Outcome::NotRun(m) if m.contains("Refused Writer")),
            "{test}: {o:?}"
        );
    }
}

// The Rename behind the stop rewrites the related rows itself, so a reader of the related table counts too. This codeunit
// ran to its stop: what it leaves comes from `note_stopped`, not from the reach of a codeunit refused before it started.
const RENAMES_AFTER_THE_STOP: &str = r#"
table 51240 "Renamed Parent" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51241 "Related Row"
{
    fields { field(1; K; Code[20]) { } field(2; P; Code[20]) { TableRelation = "Renamed Parent"; } }
    keys { key(PK; K) { Clustered = true; } }
}
table 51242 "Unrelated Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 51240 "Renames In OnRun"
{
    Subtype = Test;
    trigger OnRun()
    var P: Record "Renamed Parent";
    begin
        if Confirm('go on?') then;
        if P.Get('A') then P.Rename('N');
    end;
    [Test] procedure RunsAfterItsOnRun() begin end;
}
codeunit 51241 "Reads Related"
{
    Subtype = Test;
    [Test] procedure ReadsTheRelatedTable() var R: Record "Related Row"; begin if R.IsEmpty() then; end;
}
codeunit 51242 "Reads Unrelated"
{
    Subtype = Test;
    [Test] procedure ReadsTheUnrelatedTable() var R: Record "Unrelated Row"; begin if R.IsEmpty() then; end;
}
"#;

#[test]
fn a_codeunit_stopped_in_its_on_run_leaves_the_related_rows_of_its_rename() {
    let o = outcomes_over(RENAMES_AFTER_THE_STOP, NO_DEP);
    assert!(
        matches!(outcome(&o, "ReadsTheRelatedTable"), Outcome::NotRun(m) if m.contains("Renames In OnRun")),
        "{o:?}"
    );
    assert_eq!(outcome(&o, "ReadsTheUnrelatedTable"), &Outcome::Pass, "{o:?}");
}

// A Global Triggers OnDatabaseInsert subscriber writes "Event Log" on every insert it is raised for; BC raises it only
// for a table GetDatabaseTableTriggerSetup enabled (record/TestTriggerDispatchOrder.al:125-165, events/W4GlobalTriggers.al:322-349).
const DATABASE_EVENTS: &str = r#"
table 51140 "Quiet Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51141 "Enabled Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51142 "Event Log" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 51140 "Event Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"Enabled Row" then OnDatabaseInsert := true;
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure LogInsert(RecRef: RecordRef)
    var L: Record "Event Log";
    begin
        if RecRef.Number = Database::"Event Log" then exit;
        L.K := RecRef.Number; L.Insert();
    end;
}
codeunit 51141 "Quiet Writer"
{
    Subtype = Test;
    trigger OnRun()
    var R: Record "Quiet Row";
    begin
        if Confirm('go on?') then;
        R.K := 'ONRUN'; R.Insert();
    end;
    [Test] procedure QuietRunsAfterItsOnRun() begin end;
}
codeunit 51142 "Reads Log After Quiet"
{
    Subtype = Test;
    [Test]
    procedure ReadsTheLogAfterAQuietWriter()
    var L: Record "Event Log";
    begin
        if L.IsEmpty() then;
    end;
}
codeunit 51143 "Enabled Writer"
{
    Subtype = Test;
    trigger OnRun()
    var R: Record "Enabled Row";
    begin
        if Confirm('go on?') then;
        R.K := 'ONRUN'; R.Insert();
    end;
    [Test] procedure EnabledRunsAfterItsOnRun() begin end;
}
codeunit 51144 "Reads Log After Enabled"
{
    Subtype = Test;
    [Test]
    procedure ReadsTheLogAfterAnEnabledWriter()
    var L: Record "Event Log";
    begin
        if L.IsEmpty() then;
    end;
}
"#;

#[test]
fn a_codeunit_stopped_in_its_on_run_leaves_the_database_event_writes_only_of_tables_whose_setup_enables_them() {
    let o = outcomes_over(DATABASE_EVENTS, NO_DEP);
    assert_eq!(outcome(&o, "ReadsTheLogAfterAQuietWriter"), &Outcome::Pass, "{o:?}");
    assert!(
        matches!(outcome(&o, "ReadsTheLogAfterAnEnabledWriter"), Outcome::NotRun(m) if m.contains("Enabled Writer")),
        "{o:?}"
    );
}

// The setup subscriber's static reach is not known (a RecordRef write it never reaches for these tables), and it reads
// "Watched Row" when asked about it. What the ask does when it runs decides: asked from the writer's start state, it
// answers off for "Quiet Row" and reads nothing the writer writes; for "Watched Row" it reads that table, which the
// writer could change before its write; a writer that sets a SingleInstance global could change what the ask reads.
const SETUP_ASK_AT_START: &str = r#"
table 51150 "Quiet Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51151 "Watched Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51152 "Event Log" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 51150 "Ask Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var W: Record "Watched Row"; R: RecordRef;
    begin
        if TableId = Database::"Watched Row" then
            OnDatabaseInsert := not W.IsEmpty();
        if TableId = 0 then begin
            R.Open(TableId);
            R.Insert();
        end;
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure LogInsert(RecRef: RecordRef)
    var L: Record "Event Log";
    begin
        if RecRef.Number = Database::"Event Log" then exit;
        L.K := RecRef.Number; L.Insert();
    end;
}
codeunit 51151 "Counter SI" { SingleInstance = true; var N: Integer; procedure Bump() begin N += 1; end; }
codeunit 51152 "Quiet Writer"
{
    Subtype = Test;
    trigger OnRun()
    var R: Record "Quiet Row";
    begin
        if Confirm('go on?') then;
        R.K := 'ONRUN'; R.Insert();
    end;
    [Test] procedure QuietTest() begin end;
}
codeunit 51153 "Reads Log After Quiet"
{
    Subtype = Test;
    [Test] procedure LogAfterQuiet() var L: Record "Event Log"; begin if L.IsEmpty() then; end;
}
codeunit 51154 "Single Writer"
{
    Subtype = Test;
    trigger OnRun()
    var R: Record "Quiet Row"; C: Codeunit "Counter SI";
    begin
        if Confirm('go on?') then;
        C.Bump();
        R.K := 'SINGLE'; R.Insert();
    end;
    [Test] procedure SingleTest() begin end;
}
codeunit 51155 "Reads Log After Single"
{
    Subtype = Test;
    [Test] procedure LogAfterSingle() var L: Record "Event Log"; begin if L.IsEmpty() then; end;
}
codeunit 51156 "Watched Writer"
{
    Subtype = Test;
    trigger OnRun()
    var R: Record "Watched Row";
    begin
        if Confirm('go on?') then;
        R.K := 'ONRUN'; R.Insert();
    end;
    [Test] procedure WatchedTest() begin end;
}
codeunit 51157 "Reads Log After Watched"
{
    Subtype = Test;
    [Test] procedure LogAfterWatched() var L: Record "Event Log"; begin if L.IsEmpty() then; end;
}
"#;

#[test]
fn a_codeunit_stopped_in_its_on_run_leaves_no_database_event_writes_when_the_setup_asked_at_its_start_is_off() {
    let o = outcomes_over(SETUP_ASK_AT_START, NO_DEP);
    assert_eq!(outcome(&o, "LogAfterQuiet"), &Outcome::Pass, "{o:?}");
    for (reader, writer) in [
        ("LogAfterSingle", "Single Writer"),
        ("LogAfterWatched", "Watched Writer"),
    ] {
        assert!(
            matches!(outcome(&o, reader), Outcome::NotRun(m) if m.contains(writer)),
            "{reader}: {o:?}"
        );
    }
}

/// A Test Runner app whose runner reads its tests from "Test Method Line" rows (al-testrun `suite_rows.rs`): al-runner
/// writes those rows and the "AL Test Suite" row for each codeunit.
const ROW_RUNNER: &str = r#"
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
    fields { field(1; Name; Code[10]) { } field(8; "Test Runner Id"; Integer) { } }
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
codeunit 51190 "Row Runner"
{
    Subtype = TestRunner;
    TableNo = "Test Method Line";
    TestIsolation = Codeunit;
    trigger OnRun()
    begin
        Codeunit.Run(Rec."Test Codeunit");
    end;
}
"#;

/// Under a runner that reads its tests from rows, the run of a codeunit stopped in its OnRun trigger changed the runner's
/// own rows too, which no code of the codeunit writes (the BC 27 corpus run of corpus PR 1783: "LT DO Confirm"). They
/// do not hide that its own writes raise no database event.
#[test]
fn a_codeunit_stopped_in_its_on_run_under_a_row_runner_leaves_no_database_event_writes_when_the_setup_is_off() {
    let opts = RunOptions {
        test_runner: al_testrun::runtime::TestRunner::Codeunit(51190),
        ..RunOptions::default()
    };
    let o = outcomes_with(&format!("{DATABASE_EVENTS}\n{ROW_RUNNER}"), NO_DEP, &opts);
    assert_eq!(outcome(&o, "ReadsTheLogAfterAQuietWriter"), &Outcome::Pass, "{o:?}");
    assert!(
        matches!(outcome(&o, "ReadsTheLogAfterAnEnabledWriter"), Outcome::NotRun(m) if m.contains("Enabled Writer")),
        "{o:?}"
    );
}

// The setup subscriber fills a SingleInstance cache while it is asked, as Base App's "Change Log Management" and "Server
// Setting Impl." do. The scratch session that asks is discarded; what the ask answers decides.
const SETUP_FILLS_A_CACHE: &str = r#"
table 51160 "Quiet Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51161 "Enabled Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51162 "Event Log" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 51160 "Setup Cache"
{
    SingleInstance = true;
    var Filled: Boolean;
    procedure Fill() begin Filled := true; end;
}
codeunit 51161 "Cache Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var C: Codeunit "Setup Cache";
    begin
        C.Fill();
        if TableId = Database::"Enabled Row" then OnDatabaseInsert := true;
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure LogInsert(RecRef: RecordRef)
    var L: Record "Event Log";
    begin
        if RecRef.Number = Database::"Event Log" then exit;
        L.K := RecRef.Number; L.Insert();
    end;
}
codeunit 51162 "Quiet Writer"
{
    Subtype = Test;
    trigger OnRun()
    var R: Record "Quiet Row";
    begin
        if Confirm('go on?') then;
        R.K := 'ONRUN'; R.Insert();
    end;
    [Test] procedure QuietCacheTest() begin end;
}
codeunit 51163 "Reads Log After Quiet"
{
    Subtype = Test;
    [Test] procedure LogAfterQuietCache() var L: Record "Event Log"; begin if L.IsEmpty() then; end;
}
codeunit 51164 "Enabled Writer"
{
    Subtype = Test;
    trigger OnRun()
    var R: Record "Enabled Row";
    begin
        if Confirm('go on?') then;
        R.K := 'ONRUN'; R.Insert();
    end;
    [Test] procedure EnabledCacheTest() begin end;
}
codeunit 51165 "Reads Log After Enabled"
{
    Subtype = Test;
    [Test] procedure LogAfterEnabledCache() var L: Record "Event Log"; begin if L.IsEmpty() then; end;
}
"#;

#[test]
fn a_setup_that_fills_a_single_instance_cache_while_asked_still_answers_for_a_stopped_codeunit() {
    let o = outcomes_over(SETUP_FILLS_A_CACHE, NO_DEP);
    assert_eq!(outcome(&o, "LogAfterQuietCache"), &Outcome::Pass, "{o:?}");
    assert!(
        matches!(outcome(&o, "LogAfterEnabledCache"), Outcome::NotRun(m) if m.contains("Enabled Writer")),
        "{o:?}"
    );
}

/// A codeunit is refused in its OnRun trigger, which inserts a row through a RecordRef: the tables it names do not bound
/// what it left (`Carried::unbounded`, review of al-runner PR 10241, finding H1). A link after it that read nothing of
/// those tables still wrote from a state that is not known, so a reader of what that link wrote keeps main's answer:
/// held back. A reader of a table no link wrote runs, as on main.
const UNBOUNDED_REFUSED: &str = r#"
table 51170 "Named Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51171 "Ref Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51172 "Reader Out" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51173 "Blind Out" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 51174 "Nobody Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 51170 "RecRef Writer"
{
    Subtype = Test;
    trigger OnRun()
    var R: Record "Named Row"; Ref: RecordRef; F: FieldRef;
    begin
        R.K := 'NAMED'; R.Insert();
        Ref.Open(Database::"Ref Row");
        F := Ref.Field(1); F.Value := 'REF'; Ref.Insert();
        Commit();
        if Confirm('go on?') then;
    end;
    [Test] procedure RecRefRunsAfterItsOnRun() begin end;
}
codeunit 51171 "Reads Ref Writes Out"
{
    Subtype = Test;
    trigger OnRun()
    var Ref: Record "Ref Row"; R: Record "Reader Out";
    begin
        if Ref.FindFirst() then R.K := Ref.K else R.K := 'NONE';
        R.Insert();
    end;
    [Test] procedure ReaderWritesOut() begin end;
}
codeunit 51172 "Blind Writer"
{
    Subtype = Test;
    trigger OnRun()
    var R: Record "Blind Out";
    begin
        R.K := 'BLIND'; R.Insert();
    end;
    [Test] procedure BlindWritesOut() begin end;
}
codeunit 51173 "Reads Reader Out"
{
    Subtype = Test;
    [Test]
    procedure ReadsWhatTheRefReaderWrote()
    var R: Record "Reader Out";
    begin
        if R.FindFirst() then;
    end;
}
codeunit 51174 "Reads Blind Out"
{
    Subtype = Test;
    [Test]
    procedure ReadsWhatTheBlindWriterWrote()
    var R: Record "Blind Out";
    begin
        if R.FindFirst() then;
    end;
}
codeunit 51175 "Reads Nobody"
{
    Subtype = Test;
    [Test]
    procedure ReadsATableNoLinkWrote()
    var R: Record "Nobody Row";
    begin
        if R.IsEmpty() then;
    end;
}
"#;

#[test]
fn after_a_refused_codeunit_that_writes_through_a_record_ref_what_later_links_wrote_is_not_known() {
    let o = outcomes_over(UNBOUNDED_REFUSED, NO_DEP);
    for test in ["ReadsWhatTheRefReaderWrote", "ReadsWhatTheBlindWriterWrote"] {
        assert!(
            matches!(outcome(&o, test), Outcome::NotRun(m) if m.contains("RecRef Writer")),
            "{test}: {o:?}"
        );
    }
    assert_eq!(outcome(&o, "ReadsATableNoLinkWrote"), &Outcome::Pass, "{o:?}");
}

/// One codeunit stopped in its OnRun trigger before it inserts into "Asked Row" (`writer`: the trigger's statements
/// before the insert), a `GetDatabaseTableTriggerSetup` subscriber that answers for "Asked Row" (`setup`: its body), and
/// a reader of the log the database event subscriber writes. A Company Triggers subscriber writes "Login Row" and binds
/// the manual subscriber that "Holder" keeps.
fn setup_ask_cell(setup: &str, writer: &str) -> String {
    format!(
        r#"
table 51180 "Asked Row" {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ Clustered = true; }} }} }}
table 51181 "Login Row" {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ Clustered = true; }} }} }}
table 51182 "Event Log" {{ fields {{ field(1; K; Integer) {{ }} }} keys {{ key(PK; K) {{ Clustered = true; }} }} }}
codeunit 51180 "Ask Subscribers"
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var Login: Record "Login Row"; Plain: Codeunit "Plain Holder";
    begin
        if TableId = Database::"Asked Row" then begin {setup} end;
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure LogInsert(RecRef: RecordRef)
    var L: Record "Event Log";
    begin
        if RecRef.Number = Database::"Event Log" then exit;
        L.K := RecRef.Number; L.Insert();
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure AtLogin()
    var Login: Record "Login Row"; H: Codeunit "Holder";
    begin
        if Login.IsEmpty() then begin Login.K := 'LOGIN'; Login.Insert(); end;
        H.BindIt();
    end;
}}
codeunit 51181 "Plain Holder" {{ var N: Integer; procedure Bump() begin N += 1; end; }}
codeunit 51182 "Bound Setup"
{{
    EventSubscriberInstance = Manual;
    var Enabled: Boolean;
    procedure Enable() begin Enabled := true; end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if (TableId = Database::"Asked Row") and Enabled then OnDatabaseInsert := true;
    end;
}}
codeunit 51183 "Holder"
{{
    SingleInstance = true;
    var B: Codeunit "Bound Setup"; Bound: Boolean;
    procedure BindIt() begin if not Bound then Bound := BindSubscription(B); end;
    procedure GetBound(var X: Codeunit "Bound Setup") begin X := B; end;
}}
codeunit 51184 "Asked Writer"
{{
    Subtype = Test;
    trigger OnRun()
    var R: Record "Asked Row"; H: Codeunit "Holder"; X: Codeunit "Bound Setup";
    begin
        {writer}
        if Confirm('go on?') then;
        R.K := 'ONRUN'; R.Insert();
    end;
    [Test] procedure AskedTest() begin end;
}}
codeunit 51185 "Reads Log"
{{
    Subtype = Test;
    [Test] procedure LogAfterTheAskedWriter() var L: Record "Event Log"; begin if L.IsEmpty() then; end;
}}
"#
    )
}

/// The scratch ask stands in for the run session's setup ask, so it is watched as a test of the run session is (review
/// of al-runner PR 10241, finding H2): a setup answer made from a row a Company Triggers subscriber wrote is not taken
/// as the writer's. A setup that writes a global of an instance that is not SingleInstance is not taken either (finding
/// L2), nor is the ask when the writer's own reach writes a global of a manual subscriber a SingleInstance codeunit keeps
/// bound (finding H2: BC asks the bound instance, whose global the writer changed). A setup that reads nothing of these
/// is taken: the reader of the log runs.
#[test]
fn the_setup_asked_for_a_codeunit_stopped_in_its_on_run_is_watched_as_its_run_session_is() {
    let not_run = |setup: &str, writer: &str| {
        let o = outcomes_over(&setup_ask_cell(setup, writer), NO_DEP);
        matches!(outcome(&o, "LogAfterTheAskedWriter"), Outcome::NotRun(m) if m.contains("Asked Writer"))
    };
    assert!(!not_run("", ""), "control: the setup reads nothing");
    assert!(
        not_run("OnDatabaseInsert := Login.IsEmpty();", ""),
        "reads the login's row"
    );
    assert!(
        not_run("Plain.Bump();", ""),
        "writes a global that is not SingleInstance"
    );
    assert!(
        not_run("", "H.GetBound(X); X.Enable();"),
        "enables the bound subscriber"
    );
}
