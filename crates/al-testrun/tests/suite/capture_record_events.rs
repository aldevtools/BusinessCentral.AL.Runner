//! Record events (`CaptureConfig::events`, ADR-030 amendment 2026-12-16, al-runner issue 10894): the writes of a test in the
//! order the rows reached the store, with the values the store got. Tooling output (ADR-009), so no corpus test pins it; the
//! values are the ones the runner stores, which the corpus pins.

use super::install_subscriber_by_id::app;
use al_sema::AppKind;
use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun, TestResult};
use al_vm::{CaptureConfig, FieldValue, MAX_RECORD_EVENTS, RecordEvents, Rendered, WriteEvent};

const EVENTS: CaptureConfig = CaptureConfig {
    values: false,
    loops: false,
    events: true,
};
const ALL: CaptureConfig = CaptureConfig {
    values: true,
    loops: true,
    events: true,
};

/// The tables the tests write: `Parcel` logs its changes in triggers, `Stop` relates to it.
const TABLES: &str = r#"
enum 50100 "Parcel State" { value(0; Open) { Caption = 'Still open'; } value(1; Sent) { Caption = 'On its way'; } }
table 50100 Parcel
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; City; Code[20]) { }
        field(3; Weight; Decimal) { }
        field(4; State; Enum "Parcel State") { }
        field(5; Size; Option) { OptionMembers = Small,Large; }
        field(6; Photo; Blob) { }
        field(7; Due; Date) { }
        field(8; Stops; Integer) { FieldClass = FlowField; CalcFormula = count(Stop where("Parcel No." = field("No."))); }
    }
    keys { key(PK; "No.") { } }
    trigger OnInsert() begin Log('insert'); end;
    trigger OnModify() begin Log('modify'); end;
    trigger OnDelete() begin Log('delete'); end;
    local procedure Log(What: Text[20])
    var Entry: Record "Parcel Log";
    begin
        Entry.What := What;
        Entry.Insert();
    end;
}
table 50101 "Parcel Log"
{
    fields { field(1; "Entry No."; Integer) { AutoIncrement = true; } field(2; What; Text[20]) { } }
    keys { key(PK; "Entry No.") { } }
}
table 50102 Stop
{
    fields { field(1; "Line No."; Integer) { } field(2; "Parcel No."; Integer) { TableRelation = Parcel; } }
    keys { key(PK; "Line No.") { } }
}
"#;

fn run_apps(apps: Vec<AppSource>, kinds: Vec<AppKind>, execute: bool, capture: CaptureConfig) -> TestResult {
    let manifests = vec![Default::default(); apps.len()];
    let rt = CorpusRuntime::try_run_suites_with(
        apps,
        kinds,
        &manifests,
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun {
            name: String::new(),
            app: Some(0),
            runner: None,
            driver: None,
        }],
        &RunOptions {
            execute,
            capture,
            ..Default::default()
        },
    )
    .expect("the run starts");
    rt.results()[0].clone()
}

/// The result of a codeunit whose OnRun has the variables `vars` and the statements `body`.
fn run_with(vars: &str, body: &str, capture: CaptureConfig) -> TestResult {
    let code = format!("{TABLES}codeunit 50100 Sender {{ trigger OnRun() var {vars} begin {body} end; }}");
    run_apps(vec![app("a", &[], code)], vec![AppKind::Workspace], true, capture)
}

fn events_of(r: &TestResult) -> &RecordEvents {
    let c = r.captured.as_ref().expect("a capture");
    c.events.as_ref().expect("record events")
}

/// The writes of a run that passes. Every one of them told its row: a path the recorder does not know fails here.
fn writes(vars: &str, body: &str) -> Vec<WriteEvent> {
    let r = run_with(vars, body, EVENTS);
    assert_eq!(r.outcome, Outcome::Pass);
    complete(&r)
}

fn complete(r: &TestResult) -> Vec<WriteEvent> {
    let e = events_of(r);
    assert!(!e.truncated);
    assert!(e.writes.iter().all(|w| !w.incomplete), "{:#?}", e.writes);
    assert!(e.writes.is_sorted_by_key(|w| w.seq), "{:#?}", e.writes);
    e.writes.clone()
}

fn shown(v: &Rendered) -> String {
    match v {
        Rendered::Null => "null".into(),
        Rendered::Bool(b) => b.to_string(),
        Rendered::Int(i) => i.to_string(),
        Rendered::Num(n) => n.clone(),
        Rendered::Text(t) => format!("'{t}'"),
        Rendered::Unrendered(_) => "?".into(),
    }
}

/// `Modify Parcel[1] City:''>'OSLO'`; a write that failed has `failed`, one with a count `rows=N`.
fn line(w: &WriteEvent) -> String {
    let key: Vec<String> = w.key.iter().map(|k| shown(&k.value)).collect();
    let mut s = format!("{:?} {}[{}]", w.operation, w.table_name, key.join(","));
    if !w.ok {
        s += " failed";
    }
    for f in w.fields.iter().flatten() {
        let side = |v: &Option<Rendered>| v.as_ref().map(shown).unwrap_or_default();
        s += &format!(" {}:{}>{}", f.name, side(&f.before), side(&f.after));
    }
    if let Some(n) = w.rows {
        s += &format!(" rows={n}");
    }
    s
}

fn lines(w: &[WriteEvent]) -> Vec<String> {
    w.iter().map(line).collect()
}

#[test]
fn a_write_has_its_key_its_changed_fields_and_the_statement() {
    let w = writes(
        "P: Record Parcel;",
        "P.\"No.\" := 1; P.City := 'OSLO'; P.Insert(); P.Weight := 2.5; P.Modify(); P.Modify(); P.Delete();",
    );
    assert_eq!(
        lines(&w),
        [
            "Insert Parcel[1] City:>'OSLO'",
            "Modify Parcel[1] Weight:0>2.5",
            "Modify Parcel[1]",
            "Delete Parcel[1] City:'OSLO'> Weight:2.5>",
        ]
    );
    for e in &w {
        assert!(e.ok && !e.temporary && !e.by_platform && !e.in_dependency && !e.error_deferred, "{e:?}");
        assert_eq!((e.table_id, e.run_trigger), (Some(50100), Some(false)));
        assert_eq!((e.scope.as_deref(), e.variable.as_deref()), (Some("OnRun"), Some("P")));
    }
    assert_eq!(
        w[0].key,
        [FieldValue {
            id: 1,
            name: "No.".into(),
            value: Rendered::Int(1),
        }]
    );
    assert_eq!(w[1].fields.as_ref().unwrap()[0].id, 3);
    let mut statements: Vec<u32> = w.iter().map(|e| e.statement.unwrap()).collect();
    statements.dedup();
    assert_eq!(statements.len(), 4, "each write has its own statement");
    // The recorder has a place for each of them.
    let r = run_with("P: Record Parcel;", "P.\"No.\" := 1; P.Insert();", EVENTS);
    let c = r.captured.as_ref().unwrap();
    assert!(c.locations.contains_key(&events_of(&r).writes[0].statement.unwrap()));
}

/// The number is taken when the row reaches the store: the writes of a trigger that runs before it come first.
#[test]
fn the_writes_of_a_trigger_come_before_the_write_they_run_in() {
    let w = writes(
        "P: Record Parcel;",
        "P.\"No.\" := 1; P.Insert(true); P.Weight := 1; P.Modify(true); P.Delete(true);",
    );
    assert_eq!(
        lines(&w),
        [
            "Insert Parcel Log[1] What:>'insert'",
            "Insert Parcel[1]",
            "Insert Parcel Log[2] What:>'modify'",
            "Modify Parcel[1] Weight:0>1",
            "Insert Parcel Log[3] What:>'delete'",
            "Delete Parcel[1] Weight:1>",
        ]
    );
    assert_eq!((w[0].scope.as_deref(), w[0].variable.as_deref()), (Some("Log"), Some("Entry")));
    assert_eq!((w[1].run_trigger, w[0].run_trigger), (Some(true), Some(false)));
}

/// What a trigger changes on the record is in the row, so it is in the event: the values are the stored ones.
#[test]
fn the_fields_are_those_of_the_stored_row() {
    let code = r#"
table 50110 Crate { fields { field(1; Id; Integer) { } field(2; Label; Code[10]) { } field(3; Total; Decimal) { } }
    trigger OnInsert() begin Label := 'by trigger'; end; }
codeunit 50110 Filler { trigger OnRun() var C: Record Crate; begin C.Id := 1; C.Total := 3; C.Insert(true); end; }
"#;
    let r = run_apps(vec![app("a", &[], code.into())], vec![AppKind::Workspace], true, EVENTS);
    assert_eq!(r.outcome, Outcome::Pass);
    assert_eq!(lines(&complete(&r)), ["Insert Crate[1] Label:>'BY TRIGGER' Total:>3"]);
}

#[test]
fn a_failed_write_is_an_event_without_fields() {
    let w = writes(
        "P: Record Parcel; Ok: Boolean;",
        "P.\"No.\" := 1; P.Insert(); P.City := 'ROMA'; Ok := P.Insert(); P.\"No.\" := 2; Ok := P.Modify(); Ok := P.Delete();",
    );
    assert_eq!(
        lines(&w),
        [
            "Insert Parcel[1]",
            "Insert Parcel[1] failed",
            "Modify Parcel[2] failed",
            "Delete Parcel[2] failed",
        ]
    );
    assert!(w[1..].iter().all(|e| e.fields.is_none() && !e.error_deferred), "{w:#?}");
    // In its statement form the error ends the test; the event is there.
    let r = run_with("P: Record Parcel;", "P.\"No.\" := 2; P.Modify();", EVENTS);
    assert!(matches!(r.outcome, Outcome::Fail(_)), "{:?}", r.outcome);
    assert_eq!(lines(&complete(&r)), ["Modify Parcel[2] failed"]);
}

/// A write that fails and is trapped inside another write leaves the outer one as it is: each result belongs to its own call.
#[test]
fn a_trapped_failure_inside_a_write_does_not_mark_the_outer_one() {
    let code = format!(
        r#"{TABLES}
codeunit 50101 "Parcel Watch"
{{
    [EventSubscriber(ObjectType::Table, Database::Parcel, 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record Parcel; var xRec: Record Parcel; RunTrigger: Boolean)
    var S: Record Stop;
    begin
        S."Line No." := 1;
        if not S.Insert() then;
    end;
}}
codeunit 50100 Sender
{{
    trigger OnRun()
    var P: Record Parcel; S: Record Stop;
    begin
        S."Line No." := 1;
        S.Insert();
        P."No." := 1;
        P.Insert();
        P.Weight := 2;
        P.Modify();
    end;
}}"#
    );
    let r = run_apps(vec![app("a", &[], code)], vec![AppKind::Workspace], true, EVENTS);
    assert_eq!(r.outcome, Outcome::Pass);
    let w = complete(&r);
    assert_eq!(
        lines(&w),
        [
            "Insert Stop[1]",
            "Insert Parcel[1]",
            "Insert Stop[1] failed",
            "Modify Parcel[1] Weight:0>2",
        ]
    );
    assert!(w.iter().all(|e| !e.error_deferred), "{w:#?}");
    assert_eq!((w[2].scope.as_deref(), w[3].scope.as_deref()), (Some("BeforeModify"), Some("OnRun")));
}

/// A duplicate Insert in its statement form into a table without a Blob: BC raises its error at the next access of the table or the
/// Commit (`records/insert_buffer.rs`). The row never arrives, which the event says at once.
const TWICE: &str = "S.\"Line No.\" := 1; S.Insert(); S.Insert();";

#[test]
fn an_insert_whose_error_comes_out_later_is_marked() {
    let r = run_with("S: Record Stop;", &format!("{TWICE} Commit();"), EVENTS);
    assert!(matches!(r.outcome, Outcome::Fail(_)), "{:?}", r.outcome);
    let w = complete(&r);
    assert_eq!(lines(&w), ["Insert Stop[1]", "Insert Stop[1] failed"]);
    assert_eq!((w[0].error_deferred, w[1].error_deferred), (false, true));
}

#[test]
fn an_insert_whose_error_had_not_come_out_when_the_test_ends_is_marked() {
    let r = run_with("S: Record Stop;", TWICE, EVENTS);
    let w = complete(&r);
    assert_eq!(lines(&w), ["Insert Stop[1]", "Insert Stop[1] failed"]);
    assert!(w[1].error_deferred, "{w:#?}");
}

/// The rows of a Rename: the old key, the new one in the fields, and the rows that follow it as writes of the platform.
#[test]
fn a_rename_has_the_old_key_and_the_rows_that_follow_it() {
    let w = writes(
        "P: Record Parcel; S: Record Stop;",
        "P.\"No.\" := 1; P.Insert(); S.\"Line No.\" := 10; S.\"Parcel No.\" := 1; S.Insert(); P.Rename(5);",
    );
    assert_eq!(
        lines(&w[2..]),
        ["Rename Parcel[1] No.:1>5", "Modify Stop[10] Parcel No.:1>5"]
    );
    assert_eq!((w[2].by_platform, w[3].by_platform), (false, true));
    assert_eq!((w[2].run_trigger, w[3].run_trigger), (None, None));
    assert_eq!((w[2].variable.as_deref(), w[3].variable.as_deref()), (Some("P"), None));
    assert_eq!(w[2].statement, w[3].statement);
}

/// A write of many rows is one event with its count; its number is the one it starts with, so the writes of its triggers follow.
#[test]
fn a_write_of_many_rows_is_one_event_with_a_count() {
    const THREE: &str = "for i := 1 to 3 do begin P.\"No.\" := i; P.Insert(); end;";
    let w = writes(
        "P: Record Parcel; i: Integer;",
        &format!("{THREE} P.SetFilter(\"No.\", '<3'); P.ModifyAll(Weight, 4, true); P.DeleteAll(); P.Reset(); P.DeleteAll(true);"),
    );
    assert_eq!(
        lines(&w[3..]),
        [
            "ModifyAll Parcel[] Weight:>4 rows=2",
            "Insert Parcel Log[1] What:>'modify'",
            "Insert Parcel Log[2] What:>'modify'",
            "DeleteAll Parcel[] rows=2",
            "DeleteAll Parcel[] rows=1",
            "Insert Parcel Log[3] What:>'delete'",
        ]
    );
    assert_eq!((w[3].run_trigger, w[6].run_trigger), (Some(true), Some(false)));
    let w = writes("P: Record Parcel; i: Integer;", &format!("{THREE} P.Truncate();"));
    assert_eq!(line(&w[3]), "Truncate Parcel[] rows=3");
    assert_eq!(w[3].run_trigger, None);
}

#[test]
fn a_temporary_record_is_marked() {
    let w = writes("P: Record Parcel temporary;", "P.\"No.\" := 1; P.Insert(); P.DeleteAll();");
    assert_eq!(lines(&w), ["Insert Parcel[1]", "DeleteAll Parcel[] rows=1"]);
    assert!(w.iter().all(|e| e.temporary));
}

/// The variable is named when the statement itself calls one write method on a variable.
#[test]
fn the_variable_is_named_only_when_it_is_certain() {
    let code = format!(
        "{TABLES}codeunit 50100 Sender {{ var G: Record Parcel; trigger OnRun() var P: Record Stop; S: Record Stop; R: RecordRef; \
         begin G.\"No.\" := 1; if G.Insert() then begin P.\"Line No.\" := 1; if P.Insert() then; end; \
         P.\"Line No.\" := 2; S.\"Line No.\" := 3; if P.Insert() and S.Insert() then; \
         R.Open(Database::Stop); R.Field(1).Value := 4; R.Insert(); end; }}"
    );
    let r = run_apps(vec![app("a", &[], code)], vec![AppKind::Workspace], true, EVENTS);
    assert_eq!(r.outcome, Outcome::Pass);
    let w = complete(&r);
    let names: Vec<_> = w.iter().map(|e| e.variable.as_deref()).collect();
    assert_eq!(names, [Some("G"), Some("P"), None, None, None]);
    assert!(w.iter().all(|e| !e.by_platform), "{w:#?}");
}

/// A field's value looks as it does in `fieldValue` of `capturedValues`, so a client can compare the two.
#[test]
fn the_values_look_as_those_of_captured_values() {
    let r = run_with(
        "P: Record Parcel;",
        "P.\"No.\" := 1; P.City := 'lima'; P.Weight := 1.50; P.State := P.State::Sent; P.Size := P.Size::Large; P.Due := 20260131D; P.Insert();",
        ALL,
    );
    assert_eq!(r.outcome, Outcome::Pass);
    let values = &r.captured.as_ref().unwrap().captured.values;
    let w = complete(&r);
    let fields = w[0].fields.as_ref().unwrap();
    assert_eq!(fields.len(), 5);
    for f in fields {
        let assigned = values.iter().filter_map(|v| v.field.as_ref()).find(|a| a.id == f.id);
        assert_eq!(Some(&assigned.unwrap().value), f.after.as_ref(), "{}", f.name);
    }
    assert_eq!(
        lines(&w),
        ["Insert Parcel[1] City:>'LIMA' Weight:>1.5 State:>'Sent' Size:>'Large' Due:>'2026-01-31'"]
    );
}

#[test]
fn a_blob_is_named_and_its_content_is_not_there() {
    let w = writes(
        "P: Record Parcel; S: OutStream;",
        "P.\"No.\" := 1; P.Insert(); P.Photo.CreateOutStream(S); S.WriteText('secret'); P.Modify();",
    );
    assert_eq!(line(&w[1]), "Modify Parcel[1] Photo:?>?");
    assert!(!format!("{w:?}").contains("secret"));
}

/// One counter numbers the values, the messages and the writes, so a client can put them in one order.
#[test]
fn values_messages_and_writes_share_one_order() {
    let r = run_with(
        "S: Record Stop; i: Integer;",
        "for i := 1 to 2 do begin S.\"Line No.\" := i; S.Insert(); Message('%1', i); end;",
        ALL,
    );
    assert_eq!(r.outcome, Outcome::Pass);
    let c = &r.captured.as_ref().unwrap().captured;
    let e = events_of(&r);
    assert_eq!((c.values.len(), c.messages.len()), (e.value_seq.len(), e.message_seq.len()));
    let mut all: Vec<u32> = e.writes.iter().map(|w| w.seq).collect();
    all.extend(&e.value_seq);
    all.extend(&e.message_seq);
    all.sort_unstable();
    assert_eq!(all, (0..all.len() as u32).collect::<Vec<_>>());
    // The value a statement leaves in the record comes after the write the statement did, and both before the message.
    for (w, message) in e.writes.iter().zip(&e.message_seq) {
        let value = c.values.iter().position(|v| v.statement == w.statement.unwrap() && v.iteration == w.iteration);
        let value = e.value_seq[value.unwrap()];
        assert!(w.seq < value && value < *message, "{w:?} {value} {message}");
    }
    let passes: Vec<_> = e.writes.iter().map(|w| (w.loop_id, w.iteration)).collect();
    assert_eq!(passes, [(Some(0), Some(1)), (Some(0), Some(2))]);
}

/// A write in a dependency has the statement of the app under test that led there.
#[test]
fn a_write_in_a_dependency_is_marked_and_placed_at_the_call() {
    let lib = format!(
        "{TABLES}codeunit 50150 Depot {{ procedure Add() var S: Record Stop; begin S.\"Line No.\" := 1; S.Insert(); end; }}"
    );
    let test = "codeunit 50100 Sender { trigger OnRun() var D: Codeunit Depot; begin D.Add(); end; }";
    let r = run_apps(
        vec![app("test", &["lib"], test.into()), app("lib", &[], lib)],
        vec![AppKind::Workspace, AppKind::Dependency],
        true,
        EVENTS,
    );
    assert_eq!(r.outcome, Outcome::Pass);
    let w = complete(&r);
    assert_eq!(lines(&w), ["Insert Stop[1]"]);
    assert!(w[0].in_dependency && !w[0].by_platform, "{w:#?}");
    assert_eq!((w[0].scope.as_deref(), w[0].variable.as_deref()), (Some("OnRun"), None));
    assert!(w[0].statement.is_some());
}

#[test]
fn a_page_that_saves_its_row_is_a_write_of_the_platform() {
    let code = format!(
        r#"{TABLES}
page 50100 "Stop Card" {{ PageType = Card; SourceTable = Stop;
    layout {{ area(Content) {{ field(Line; Rec."Line No.") {{ }} field(Parcel; Rec."Parcel No.") {{ }} }} }} }}
codeunit 50100 "Stop Tests" {{ Subtype = Test;
    [Test] procedure NewStop() var Card: TestPage "Stop Card"; P: Record Parcel;
    begin P."No." := 3; P.Insert(); Card.OpenNew(); Card.Line.SetValue(7); Card.Parcel.SetValue(3); Card.OK().Invoke(); end; }}"#
    );
    let r = run_apps(vec![app("a", &[], code)], vec![AppKind::Workspace], false, EVENTS);
    assert_eq!(r.outcome, Outcome::Pass);
    let w = complete(&r);
    let page: Vec<&WriteEvent> = w.iter().filter(|e| e.table_name == "Stop").collect();
    assert!(!page.is_empty() && page.iter().all(|e| e.by_platform && e.variable.is_none()), "{w:#?}");
    assert!(!w[0].by_platform, "{w:#?}");
}

/// A write that is rolled back later stays in the list: it took place.
#[test]
fn a_write_rolled_back_later_stays() {
    let w = writes(
        "S: Record Stop;",
        "S.\"Line No.\" := 1; asserterror begin S.Insert(); Error('undone'); end;",
    );
    assert_eq!(lines(&w), ["Insert Stop[1]"]);
    assert!(w[0].ok);
}

/// The recorder changes nothing a test sees: the SQL counters of `SessionInformation` count the same with it and without it.
#[test]
fn recording_changes_no_counter_al_reads() {
    let body = "S0 := SessionInformation.SqlStatementsExecuted(); R0 := SessionInformation.SqlRowsRead(); \
        P.\"No.\" := 1; P.Insert(); P.Weight := 1; P.Modify(); P.Rename(2); P.Delete(); P.DeleteAll(); \
        Message('%1 %2', SessionInformation.SqlStatementsExecuted() - S0, SessionInformation.SqlRowsRead() - R0);";
    let vars = "P: Record Parcel; S0: BigInteger; R0: BigInteger;";
    let (off, on) = (
        run_with(vars, body, CaptureConfig::default()),
        run_with(vars, body, EVENTS),
    );
    assert_eq!(off.outcome, on.outcome);
    assert_eq!(off.messages, on.messages);
}

#[test]
fn without_the_flag_there_are_no_events_and_with_it_the_list_has_an_end() {
    let vars = "S: Record Stop temporary; i: Integer;";
    let body = format!(
        "for i := 1 to {} do begin S.\"Line No.\" := i; S.Insert(); end;",
        MAX_RECORD_EVENTS + 1
    );
    let values = CaptureConfig {
        events: false,
        ..ALL
    };
    let off = run_with("S: Record Stop;", "S.Insert();", values);
    assert!(off.captured.unwrap().events.is_none());
    let on = run_with(vars, &body, EVENTS);
    assert_eq!(on.outcome, Outcome::Pass);
    let e = events_of(&on);
    assert!(e.truncated && e.writes.len() == MAX_RECORD_EVENTS);
}
