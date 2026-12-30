//! Install code that could not run marks the tables it can write, not the tables it only reads (ADR-083 decision 2,
//! amendment of 2026-12-13). The routine stops at a filter-group-1 statement (scenario s15 of al-runner issue 8115); what it
//! does after the stop is never run, so only its static reach can say what it would have written. A reach that is not
//! known (a run by an id known only at run time, a RecordRef on a table known only at run time) can write any table; only
//! a RecordRef on a run-time table id marks every table. The other unresolved shapes keep main's answer: the tables the
//! reach declares.
use super::app_outcomes_tests::outcomes_and_hits_of_apps;
use super::install_reads_tests::OutcomesAndHitsByName;
use super::*;

/// The app under test: its install trigger stops, and then runs `body` with the locals `vars`. `extra` adds objects.
/// The tests read one table each: `Read Row`, `Write Row`, `Other Row`, and none.
fn app(vars: &str, body: &str, extra: &str) -> String {
    format!(
        "table 60980 \"Read Row\" {{ fields {{ field(1; Code; Code[20]) {{ }} }} keys {{ key(PK; Code) {{ }} }} }}
        table 60981 \"Write Row\" {{ fields {{ field(1; Code; Code[20]) {{ }} }} keys {{ key(PK; Code) {{ }} }} }}
        table 60982 \"Other Row\" {{ fields {{ field(1; Code; Code[20]) {{ }} }} keys {{ key(PK; Code) {{ }} }} }}
        table 60983 \"Stop Row\" {{ fields {{ field(1; Code; Code[20]) {{ }} }} keys {{ key(PK; Code) {{ }} }} }}
        codeunit 60984 Inst {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var Stop: Record \"Stop Row\" temporary; {vars}
            begin Stop.FilterGroup(1); Stop.SetRange(Code, 'A'); Stop.FilterGroup(0); {body} end; }}
        {extra}
        codeunit 60985 T {{ Subtype = Test;
            [Test] procedure ReadsReadRow() var R: Record \"Read Row\"; begin if R.Get('A') then; end;
            [Test] procedure ReadsWriteRow() var R: Record \"Write Row\"; begin if R.Get('A') then; end;
            [Test] procedure ReadsOtherRow() var R: Record \"Other Row\"; begin if R.Get('A') then; end;
            [Test] procedure NoTable() begin end; }}"
    )
}

fn run(a: &str) -> OutcomesAndHitsByName {
    let (o, h) = outcomes_and_hits_of_apps(&[("a", &[], a)], "T");
    OutcomesAndHitsByName { o, h }
}

/// The tests that ran after the refused install code, in the order they are declared.
fn flagged(r: &OutcomesAndHitsByName) -> Vec<&'static str> {
    ["ReadsReadRow", "ReadsWriteRow", "ReadsOtherRow", "NoTable"]
        .into_iter()
        .filter(|t| r.after_install(t))
        .collect()
}

const WRITES: &str = "W: Record \"Write Row\";";
const WRITE: &str = "W.Code := 'A'; if W.Insert() then;";

// A routine that only reads a table cannot make its rows differ from BC's: its readers are clean (ADR-083 amendment).
#[test]
fn a_table_the_refused_routine_only_reads_leaves_its_readers_clean() {
    let r = run(&app("R: Record \"Read Row\";", "if R.Get('A') then;", ""));
    assert_eq!(flagged(&r), Vec::<&str>::new(), "{:?} {:?}", r.o, r.h);
    assert!(r.o.iter().all(|(_, o)| *o == Outcome::Pass), "{:?}", r.o);
}

// A table the routine writes after the stop: its readers ran after the refused step; the other tables stay clean.
#[test]
fn a_table_the_refused_routine_writes_flags_its_readers() {
    let r = run(&app(WRITES, WRITE, ""));
    assert_eq!(flagged(&r), ["ReadsWriteRow"], "{:?} {:?}", r.o, r.h);
}

// The write is in a codeunit the routine calls, in a procedure that calls another (transitive).
#[test]
fn a_write_in_a_called_codeunit_flags_its_readers() {
    let helper = "codeunit 60986 Helper { procedure Go() begin Deeper(); end;
        local procedure Deeper() var W: Record \"Write Row\"; begin W.Code := 'A'; if W.Insert() then; end; }";
    let r = run(&app("H: Codeunit Helper;", "H.Go();", helper));
    assert_eq!(flagged(&r), ["ReadsWriteRow"], "{:?} {:?}", r.o, r.h);
}

// A RecordRef opened on a table id known only at run time can write any table: every table is flagged.
#[test]
fn a_recordref_on_a_run_time_table_id_flags_every_table() {
    let body = "Id := Database::\"Write Row\"; RR.Open(Id); RR.Insert();";
    let r = run(&app("RR: RecordRef; Id: Integer;", body, ""));
    assert_eq!(
        flagged(&r),
        ["ReadsReadRow", "ReadsWriteRow", "ReadsOtherRow"],
        "{:?} {:?}",
        r.o,
        r.h
    );
}

// A RecordRef opened on a constant table id names its table (main's resolution, `write_reach::tables_changed_or_loaded`): only
// that table is flagged.
#[test]
fn a_recordref_on_a_constant_table_id_flags_only_its_table() {
    let body = "RR.Open(Database::\"Write Row\"); RR.Insert();";
    let r = run(&app("RR: RecordRef;", body, ""));
    assert_eq!(flagged(&r), ["ReadsWriteRow"], "{:?} {:?}", r.o, r.h);
}

// `NavApp.LoadPackageData` with a constant table id loads that table; with an id known only at run time the load is a write
// whose table the analysis does not name, and main's answer stays: the tables the reach declares (marking every table
// refused a whole BC 27 pass, `install::written_over`).
#[test]
fn load_package_data_names_its_table_only_when_the_id_is_constant() {
    let r = run(&app("", "NavApp.LoadPackageData(Database::\"Write Row\");", ""));
    assert_eq!(flagged(&r), ["ReadsWriteRow"], "{:?} {:?}", r.o, r.h);
    let r = run(&app(
        "Id: Integer; D: Record \"Other Row\";",
        "Id := Database::\"Write Row\"; NavApp.LoadPackageData(Id);",
        "",
    ));
    assert_eq!(flagged(&r), ["ReadsOtherRow"], "{:?} {:?}", r.o, r.h);
}

// A codeunit run by a constant id is not among the calls the analysis follows (`Lowered::calls_into`), so what its OnRun
// writes is not named: main's answer stays, the tables the reach declares.
#[test]
fn a_codeunit_run_by_a_constant_id_keeps_mains_answer() {
    let helper = "codeunit 60986 Helper { trigger OnRun() var W: Record \"Write Row\"; begin W.Code := 'A'; if W.Insert() then; end; }";
    let r = run(&app(
        "O: Record \"Other Row\";",
        "Codeunit.Run(Codeunit::Helper);",
        helper,
    ));
    assert_eq!(flagged(&r), ["ReadsOtherRow"], "{:?} {:?}", r.o, r.h);
}

// A codeunit run by an id known only at run time is a call the analysis cannot resolve: main's answer stays.
#[test]
fn a_codeunit_run_by_a_run_time_id_keeps_mains_answer() {
    let r = run(&app(
        "Id: Integer; O: Record \"Other Row\";",
        "Id := Codeunit::Helper; Codeunit.Run(Id);",
        HELPER_NOTHING,
    ));
    assert_eq!(flagged(&r), ["ReadsOtherRow"], "{:?} {:?}", r.o, r.h);
}

const HELPER_NOTHING: &str = "codeunit 60986 Helper { trigger OnRun() begin end; }";

/// A publisher codeunit the routine calls and a subscriber of its event; `subscriber_body` runs in the subscriber.
fn raised(subscriber_body: &str) -> String {
    format!(
        "codeunit 60986 Publisher {{ procedure Raise() begin OnSomething(); end;
            [IntegrationEvent(false, false)] local procedure OnSomething() begin end; }}
        codeunit 60987 Subscriber {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::Publisher, 'OnSomething', '', false, false)]
            local procedure Handle() var W: Record \"Write Row\"; R: Record \"Read Row\"; begin {subscriber_body} end; }}"
    )
}

// The routine raises an event whose subscriber writes a table: that table is flagged.
#[test]
fn a_write_in_a_subscriber_of_an_event_the_routine_raises_flags_its_readers() {
    let r = run(&app(
        "P: Codeunit Publisher;",
        "P.Raise();",
        &raised("W.Code := 'A'; if W.Insert() then;"),
    ));
    assert_eq!(flagged(&r), ["ReadsWriteRow"], "{:?} {:?}", r.o, r.h);
}

// A subscriber that only reads writes nothing: its tables stay clean.
#[test]
fn a_subscriber_that_only_reads_leaves_its_readers_clean() {
    let r = run(&app(
        "P: Codeunit Publisher;",
        "P.Raise();",
        &raised("if R.Get('A') then;"),
    ));
    assert_eq!(flagged(&r), Vec::<&str>::new(), "{:?} {:?}", r.o, r.h);
}

// A table trigger the routine runs with an Insert writes a table the routine's own code never names (the trigger is a
// routine the static calls do not list).
#[test]
fn a_write_in_a_table_trigger_the_routine_runs_flags_its_readers() {
    let trigger = "table 60988 \"Trigger Row\" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { } }
        trigger OnInsert() var W: Record \"Write Row\"; begin W.Code := 'A'; if W.Insert() then; end; }";
    let body = "TR.Code := 'A'; if TR.Insert(true) then;";
    let r = run(&app("TR: Record \"Trigger Row\";", body, trigger));
    assert_eq!(flagged(&r), ["ReadsWriteRow"], "{:?} {:?}", r.o, r.h);
}
