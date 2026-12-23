//! `captureValues` and `iterationTracking` (ADR-030): what a test's code did, as the JSON of AL Runner v2's `execute`.

use al_testrun::events::CapturedAt;
use al_vm::{
    CaptureConfig, ClosedBy, FieldChange, FieldValue, LoadEvent, Rendered, TxEndBy, TxEndEvent, TxEndOp, WriteEvent,
};
use serde_json::{Map, Value, json};
use std::collections::BTreeSet;

fn number(text: &str) -> Value {
    text.parse::<f64>()
        .ok()
        .filter(|f| f.is_finite())
        .and_then(serde_json::Number::from_f64)
        .map_or_else(|| json!(text), Value::Number)
}

fn rendered(v: &Rendered) -> (Value, Option<String>) {
    match v {
        Rendered::Null => (Value::Null, None),
        Rendered::Bool(b) => (json!(b), None),
        Rendered::Int(i) => (json!(i), None),
        Rendered::Num(n) => (number(n), None),
        Rendered::Text(t) => (json!(t), None),
        Rendered::Unrendered(why) => (Value::Null, Some(why.clone())),
    }
}

fn tag(m: &mut Map<String, Value>, base: u32, loop_id: Option<u32>, iteration: Option<u32>) {
    if let (Some(l), Some(i)) = (loop_id, iteration) {
        m.insert("loop".into(), json!(base + l));
        m.insert("iteration".into(), json!(i));
    }
}

/// Where `statement` is: its `file` (as `files` names it), `line` and `column`, the fields of a value, a loop and a
/// tagged message (al-runner issue 9986). Nothing when the statement has no place in a source, or its app no name.
fn place(m: &mut Map<String, Value>, c: &CapturedAt, statement: u32, files: &dyn Fn(usize, &str) -> Option<String>) {
    let Some(loc) = c.locations.get(&statement) else {
        return;
    };
    if let Some(file) = files(loc.app, &loc.file) {
        m.insert("file".into(), json!(file));
        m.insert("line".into(), json!(loc.line));
        m.insert("column".into(), json!(loc.column));
    }
}

/// The operation of a record event, as clients read it (docs/manual/tool-protocol.md, section 4c).
fn operation(w: &WriteEvent) -> String {
    let mut name = w.operation.name().to_string();
    if let Some(first) = name.get_mut(..1) {
        first.make_ascii_lowercase();
    }
    name
}

/// Puts the value `v` under `key`, and why it has none under `error`.
fn put(m: &mut Map<String, Value>, key: &str, error: &str, v: &Rendered) {
    let (value, why) = rendered(v);
    m.insert(key.into(), value);
    if let Some(why) = why {
        m.insert(error.into(), json!(why));
    }
}

fn key_field(f: &FieldValue) -> Value {
    let mut m = Map::new();
    m.insert("id".into(), json!(f.id));
    m.insert("name".into(), json!(f.name));
    put(&mut m, "value", "captureError", &f.value);
    Value::Object(m)
}

fn changed_field(f: &FieldChange) -> Value {
    let mut m = Map::new();
    m.insert("id".into(), json!(f.id));
    m.insert("name".into(), json!(f.name));
    if let Some(v) = &f.before {
        put(&mut m, "before", "captureError", v);
    }
    if let Some(v) = &f.after {
        put(&mut m, "after", "captureError", v);
    }
    Value::Object(m)
}

/// One record event (al-runner issue 10894). What does not apply is left out, and a marker is there only when it is true.
fn write_event(w: &WriteEvent, c: &CapturedAt, base: u32, files: &dyn Fn(usize, &str) -> Option<String>) -> Value {
    let mut m = Map::new();
    m.insert("seq".into(), json!(w.seq));
    m.insert("kind".into(), json!("write"));
    m.insert("operation".into(), json!(operation(w)));
    m.insert("ok".into(), json!(w.ok));
    for (name, set) in [
        ("errorDeferred", w.error_deferred),
        ("incomplete", w.incomplete),
        ("byPlatform", w.by_platform),
        ("inDependency", w.in_dependency),
    ] {
        if set {
            m.insert(name.into(), json!(true));
        }
    }
    if let Some(run) = w.run_trigger {
        m.insert("runTrigger".into(), json!(run));
    }
    record_of(&mut m, w.table_id, &w.table_name, w.temporary, &w.key);
    if let Some(fields) = &w.fields {
        m.insert("fields".into(), fields.iter().map(changed_field).collect());
    }
    if let Some(rows) = w.rows {
        m.insert("rows".into(), json!(rows));
    }
    if let Some(variable) = &w.variable {
        m.insert("variableName".into(), json!(variable));
    }
    at_statement(&mut m, &w.scope, w.statement, c, files);
    tag(&mut m, base, w.loop_id, w.iteration);
    Value::Object(m)
}

/// The record of a write or a load event.
fn record_of(m: &mut Map<String, Value>, table_id: Option<u32>, table_name: &str, temporary: bool, key: &[FieldValue]) {
    m.insert("table".into(), json!({"id": table_id, "name": table_name}));
    m.insert("temporary".into(), json!(temporary));
    if !key.is_empty() {
        m.insert("key".into(), key.iter().map(key_field).collect());
    }
}

/// Where a record event happened: its procedure, its statement and the statement's place.
fn at_statement(
    m: &mut Map<String, Value>,
    scope: &Option<String>,
    statement: Option<u32>,
    c: &CapturedAt,
    files: &dyn Fn(usize, &str) -> Option<String>,
) {
    if let Some(scope) = scope {
        m.insert("scopeName".into(), json!(scope));
    }
    if let Some(s) = statement {
        m.insert("statementId".into(), json!(s));
        place(m, c, s, files);
    }
}

/// One load (al-runner issue 10894 part 2). What does not apply is left out, and `inDependency` is there only when it is true.
fn load_event(l: &LoadEvent, c: &CapturedAt, base: u32, files: &dyn Fn(usize, &str) -> Option<String>) -> Value {
    let mut m = Map::new();
    m.insert("seq".into(), json!(l.seq));
    m.insert("kind".into(), json!("load"));
    m.insert("operation".into(), json!("load"));
    m.insert("found".into(), json!(l.found));
    if l.in_dependency {
        m.insert("inDependency".into(), json!(true));
    }
    record_of(&mut m, l.table_id, &l.table_name, l.temporary, &l.key);
    if let Some(variable) = &l.variable {
        m.insert("variableName".into(), json!(variable));
    }
    at_statement(&mut m, &l.scope, l.statement, c, files);
    tag(&mut m, base, l.loop_id, l.iteration);
    Value::Object(m)
}

/// What ended a transaction, as clients read it (docs/manual/tool-protocol.md, section 4c).
fn ended_by(by: TxEndBy) -> &'static str {
    match by {
        TxEndBy::Statement => "statement",
        TxEndBy::GuardedRun => "guardedRun",
        TxEndBy::FailedCommit => "failedCommit",
        TxEndBy::IsolatedEvent => "isolatedEvent",
        TxEndBy::IsolatedSubscriber => "isolatedSubscriber",
        TxEndBy::AssertError => "assertError",
        TxEndBy::Run => "run",
    }
}

/// One transaction end (al-runner issue 10894 part 3). A rollback has `undone`, and `undoneIncomplete` only when it is true.
fn end_event(t: &TxEndEvent, c: &CapturedAt, base: u32, files: &dyn Fn(usize, &str) -> Option<String>) -> Value {
    let mut m = Map::new();
    m.insert("seq".into(), json!(t.seq));
    m.insert("kind".into(), json!("transactionEnd"));
    let rollback = t.operation == TxEndOp::Rollback;
    m.insert("operation".into(), json!(if rollback { "rollback" } else { "commit" }));
    m.insert("by".into(), json!(ended_by(t.by)));
    if rollback {
        m.insert("undone".into(), json!(t.undone));
    }
    if t.undone_incomplete {
        m.insert("undoneIncomplete".into(), json!(true));
    }
    at_statement(&mut m, &t.scope, t.statement, c, files);
    tag(&mut m, base, t.loop_id, t.iteration);
    Value::Object(m)
}

/// `seq` on a value or a message, when the request asked for record events too.
fn number_of(m: &mut Map<String, Value>, seq: Option<&u32>) {
    if let Some(seq) = seq {
        m.insert("seq".into(), json!(seq));
    }
}

/// The capture of one test as v2 puts it into a test result: `capturedValues` with `captureValues`, `loops` with
/// `iterationTracking`, and (with `iterationTracking`) `messages`, the tagged `Message` calls. The value of a statement that
/// assigned one field of a record has `field` and `fieldValue` too. Each value and message has
/// the place of its statement, as a loop has. `recordEvents` with `recordEvents`: the writes of records, the loads and the transaction ends
/// in the order of `seq`, and then `seq` on each
/// value and message. Loop ids are `base` and above, so the ids of a response do not repeat.
/// `files` names the files (`coverage::AppFiles::absolute`); `None` leaves a place out.
pub fn json(c: &CapturedAt, cfg: CaptureConfig, base: u32, files: &dyn Fn(usize, &str) -> Option<String>) -> Value {
    let mut out = Map::new();
    let cap = &c.captured;
    if cap.truncated {
        out.insert("capturedValuesTruncated".into(), json!(true));
    }
    let events = c.events.as_ref().filter(|_| cfg.events);
    if let Some(e) = events {
        // What a bound dropped (`al_vm::MAX_RECORD_EVENTS`, one per list): writes, loads, transaction ends.
        let missing = [
            ("recordEventsTruncated", e.truncated),
            ("recordLoadsTruncated", e.loads_truncated),
            ("transactionEndsTruncated", e.ends_truncated),
        ];
        for (name, missing) in missing {
            if missing {
                out.insert(name.into(), json!(true));
            }
        }
        let writes = e.writes.iter().map(|w| (w.seq, write_event(w, c, base, files)));
        let ends = e.ends.iter().map(|t| (t.seq, end_event(t, c, base, files)));
        let loads = e.loads.iter().map(|l| (l.seq, load_event(l, c, base, files)));
        let mut all: Vec<(u32, Value)> = writes.chain(loads).chain(ends).collect();
        all.sort_by_key(|(seq, _)| *seq);
        out.insert("recordEvents".into(), all.into_iter().map(|(_, v)| v).collect());
    }
    if cfg.values {
        let values: Vec<Value> = cap
            .values
            .iter()
            .enumerate()
            .map(|(i, v)| {
                let (value, error) = rendered(&v.value);
                let mut m = Map::new();
                m.insert("scopeName".into(), json!(v.scope));
                m.insert("variableName".into(), json!(v.variable));
                m.insert("value".into(), value);
                m.insert("statementId".into(), json!(v.statement));
                place(&mut m, c, v.statement, files);
                if let Some(e) = error {
                    m.insert("captureError".into(), json!(e));
                }
                if let Some(field) = &v.field {
                    let (value, error) = rendered(&field.value);
                    m.insert("field".into(), json!({"id": field.id, "name": field.name}));
                    m.insert("fieldValue".into(), value);
                    if let Some(e) = error {
                        m.insert("fieldCaptureError".into(), json!(e));
                    }
                }
                tag(&mut m, base, v.loop_id, v.iteration);
                number_of(&mut m, events.and_then(|e| e.value_seq.get(i)));
                Value::Object(m)
            })
            .collect();
        out.insert("capturedValues".into(), json!(values));
    }
    if cfg.loops {
        let loops: Vec<Value> = cap
            .loops
            .iter()
            .map(|l| {
                let mut m = Map::new();
                m.insert("id".into(), json!(base + l.id));
                m.insert("scope".into(), json!(l.scope));
                place(&mut m, c, l.statement, files);
                if let (Some(loc), true) = (c.locations.get(&l.statement), m.contains_key("file")) {
                    m.insert("endLine".into(), json!(loc.end_line));
                }
                m.insert("iterationCount".into(), json!(l.iterations.len()));
                m.insert(
                    "closedBy".into(),
                    json!(match l.closed_by {
                        ClosedBy::Exit => "exit",
                        ClosedBy::ScopeExit => "scopeExit",
                        ClosedBy::Unfinished => "unfinished",
                    }),
                );
                if let Some(p) = l.parent {
                    m.insert("parentLoop".into(), json!(base + p));
                    if let Some(i) = l.parent_iteration {
                        m.insert("parentIteration".into(), json!(i));
                    }
                }
                let passes: Vec<Value> = l
                    .iterations
                    .iter()
                    .enumerate()
                    .map(|(i, statements)| {
                        let lines: BTreeSet<u32> = statements
                            .iter()
                            .filter_map(|s| c.locations.get(s).map(|loc| loc.line))
                            .collect();
                        json!({ "index": i + 1, "statements": statements, "lines": lines })
                    })
                    .collect();
                m.insert("iterations".into(), json!(passes));
                Value::Object(m)
            })
            .collect();
        out.insert("loops".into(), json!(loops));
        let messages: Vec<Value> = cap
            .messages
            .iter()
            .enumerate()
            .map(|(i, msg)| {
                let mut m = Map::new();
                m.insert("text".into(), json!(msg.text));
                m.insert("scopeName".into(), json!(msg.scope));
                if let Some(s) = msg.statement {
                    m.insert("statementId".into(), json!(s));
                    place(&mut m, c, s, files);
                }
                tag(&mut m, base, msg.loop_id, msg.iteration);
                number_of(&mut m, events.and_then(|e| e.message_seq.get(i)));
                Value::Object(m)
            })
            .collect();
        out.insert("messages".into(), json!(messages));
    }
    Value::Object(out)
}

#[cfg(test)]
mod tests {
    use super::*;
    use al_builtins::record_op::RecordOp;
    use al_testrun::events::Loc;
    use al_vm::{Captured, LoopRecord, MessageRecord, RecordEvents, ValueRecord};

    fn labels(_: usize, f: &str) -> Option<String> {
        Some(format!("/w/{f}"))
    }

    /// Issue 9985, review: a statement of an app the run cannot name has no place.
    #[test]
    fn a_statement_of_an_app_without_a_name_has_no_place() {
        let both = CaptureConfig {
            values: true,
            loops: true,
            events: false,
        };
        let j = json(&sample(), both, 0, &|_, _| None);
        let v = &j["capturedValues"][0];
        assert!(
            v.get("file").is_none() && v.get("line").is_none() && v.get("column").is_none(),
            "{v}"
        );
        let l = &j["loops"][0];
        assert!(l.get("file").is_none() && l.get("endLine").is_none(), "{l}");
    }

    fn sample() -> CapturedAt {
        let mut locations = std::collections::BTreeMap::new();
        for (id, line) in [(10, 3), (11, 4), (12, 5)] {
            locations.insert(
                id,
                Loc {
                    app: 0,
                    file: "a.al".into(),
                    line,
                    column: 9,
                    end_line: line,
                },
            );
        }
        CapturedAt {
            captured: Captured {
                truncated: false,
                values: vec![
                    ValueRecord {
                        scope: "OnRun".into(),
                        variable: "x".into(),
                        value: Rendered::Num("1.5".into()),
                        field: None,
                        statement: 11,
                        loop_id: Some(0),
                        iteration: Some(2),
                    },
                    ValueRecord {
                        scope: "OnRun".into(),
                        variable: "l".into(),
                        value: Rendered::Unrendered("a List is not rendered yet".into()),
                        field: None,
                        statement: 12,
                        loop_id: None,
                        iteration: None,
                    },
                ],
                loops: vec![LoopRecord {
                    id: 0,
                    scope: "OnRun".into(),
                    statement: 10,
                    parent: None,
                    parent_iteration: None,
                    iterations: vec![vec![11], vec![11, 12]],
                    closed_by: ClosedBy::Exit,
                }],
                messages: vec![MessageRecord {
                    text: "hi".into(),
                    scope: "OnRun".into(),
                    statement: Some(12),
                    loop_id: Some(0),
                    iteration: Some(2),
                }],
            },
            events: None,
            locations,
        }
    }

    /// Al-runner issue 10894: a record event, and `seq` on what else the test line has.
    #[test]
    fn a_record_event_has_its_shape_and_the_values_and_messages_their_numbers() {
        let mut c = sample();
        c.events = Some(RecordEvents {
            loads: Vec::new(),
            loads_truncated: false,
            writes: vec![WriteEvent {
                seq: 1,
                operation: RecordOp::Modify,
                ok: true,
                error_deferred: false,
                incomplete: false,
                run_trigger: Some(true),
                table_id: Some(50100),
                table_name: "Event Row".into(),
                temporary: false,
                by_platform: false,
                in_dependency: false,
                key: vec![FieldValue {
                    id: 1,
                    name: "No.".into(),
                    value: Rendered::Text("A1".into()),
                }],
                fields: Some(vec![FieldChange {
                    id: 2,
                    name: "Amount".into(),
                    before: Some(Rendered::Num("0".into())),
                    after: Some(Rendered::Num("2.5".into())),
                }]),
                rows: None,
                scope: Some("OnRun".into()),
                variable: Some("R".into()),
                statement: Some(11),
                loop_id: Some(0),
                iteration: Some(2),
            }],
            ends: Vec::new(),
            value_seq: vec![0, 2],
            message_seq: vec![3],
            truncated: false,
            ends_truncated: false,
        });
        let all = CaptureConfig {
            values: true,
            loops: true,
            events: true,
        };
        let j = json(&c, all, 7, &labels);
        assert_eq!(
            j["recordEvents"],
            json!([{
                "seq": 1, "kind": "write", "operation": "modify", "ok": true, "runTrigger": true,
                "table": {"id": 50100, "name": "Event Row"}, "temporary": false,
                "key": [{"id": 1, "name": "No.", "value": "A1"}],
                "fields": [{"id": 2, "name": "Amount", "before": 0.0, "after": 2.5}],
                "scopeName": "OnRun", "variableName": "R", "statementId": 11,
                "file": "/w/a.al", "line": 4, "column": 9, "loop": 7, "iteration": 2
            }])
        );
        assert_eq!(
            (&j["capturedValues"][1]["seq"], &j["messages"][0]["seq"]),
            (&json!(2), &json!(3))
        );
        let off = json(&c, CaptureConfig { events: false, ..all }, 7, &labels);
        assert!(
            off.get("recordEvents").is_none() && off["capturedValues"][1].get("seq").is_none(),
            "{off}"
        );
    }

    /// Al-runner issue 10894 part 3: a transaction end in `recordEvents`, in the order of `seq`. A rollback
    /// has `undone`, and `undoneIncomplete` only when the bound dropped some of the writes it undid (maintainer, answer 4); a
    /// commit has neither.
    #[test]
    fn a_transaction_end_has_its_shape_and_its_place_in_the_order() {
        use al_vm::{TxEndBy, TxEndEvent, TxEndOp};
        let end = |seq, operation, by, undone: Vec<u32>, undone_incomplete| TxEndEvent {
            seq,
            operation,
            by,
            undone,
            undone_incomplete,
            scope: Some("OnRun".into()),
            statement: Some(12),
            loop_id: Some(0),
            iteration: Some(2),
        };
        let mut c = sample();
        c.events = Some(RecordEvents {
            ends: vec![
                end(0, TxEndOp::Commit, TxEndBy::Statement, vec![], false),
                end(2, TxEndOp::Rollback, TxEndBy::AssertError, vec![1], true),
            ],
            truncated: true,
            ..Default::default()
        });
        let events = CaptureConfig {
            values: false,
            loops: false,
            events: true,
        };
        let j = json(&c, events, 7, &labels);
        assert_eq!(
            j["recordEvents"],
            json!([
                {"seq": 0, "kind": "transactionEnd", "operation": "commit", "by": "statement",
                 "scopeName": "OnRun", "statementId": 12, "file": "/w/a.al", "line": 5, "column": 9, "loop": 7, "iteration": 2},
                {"seq": 2, "kind": "transactionEnd", "operation": "rollback", "by": "assertError",
                 "undone": [1], "undoneIncomplete": true,
                 "scopeName": "OnRun", "statementId": 12, "file": "/w/a.al", "line": 5, "column": 9, "loop": 7, "iteration": 2}
            ])
        );
        // Ends past their own bound are missing: the line says so apart from the writes (maintainer, issue 10894, the
        // bound).
        c.events = Some(RecordEvents {
            ends_truncated: true,
            ..Default::default()
        });
        let j = json(&c, events, 7, &labels);
        assert_eq!(j["transactionEndsTruncated"], json!(true));
        assert!(j.get("recordEventsTruncated").is_none(), "{j}");
        let names: Vec<Value> = [
            TxEndBy::Statement,
            TxEndBy::GuardedRun,
            TxEndBy::IsolatedEvent,
            TxEndBy::Run,
            TxEndBy::AssertError,
            TxEndBy::FailedCommit,
            TxEndBy::IsolatedSubscriber,
        ]
        .into_iter()
        .map(|by| {
            c.events = Some(RecordEvents {
                ends: vec![end(0, TxEndOp::Rollback, by, vec![], false)],
                ..Default::default()
            });
            json(&c, events, 7, &labels)["recordEvents"][0]["by"].clone()
        })
        .collect();
        assert_eq!(
            names,
            [
                "statement",
                "guardedRun",
                "isolatedEvent",
                "run",
                "assertError",
                "failedCommit",
                "isolatedSubscriber"
            ]
        );
    }

    #[test]
    fn values_loops_and_messages_have_the_shape_of_v2_and_ids_start_at_the_base() {
        let both = CaptureConfig {
            values: true,
            loops: true,
            events: false,
        };
        let j = json(&sample(), both, 7, &labels);
        assert_eq!(
            j["capturedValues"][0],
            json!({"scopeName":"OnRun","variableName":"x","value":1.5,"statementId":11,"file":"/w/a.al","line":4,"column":9,"loop":7,"iteration":2})
        );
        assert_eq!(
            j["capturedValues"][1],
            json!({"scopeName":"OnRun","variableName":"l","value":null,"statementId":12,"file":"/w/a.al","line":5,"column":9,"captureError":"a List is not rendered yet"})
        );
        let l = &j["loops"][0];
        assert_eq!(
            (
                l["id"].clone(),
                l["file"].clone(),
                l["line"].clone(),
                l["iterationCount"].clone(),
                l["closedBy"].clone()
            ),
            (json!(7), json!("/w/a.al"), json!(3), json!(2), json!("exit"))
        );
        assert_eq!(
            l["iterations"][1],
            json!({"index": 2, "statements": [11, 12], "lines": [4, 5]})
        );
        assert_eq!(
            j["messages"][0],
            json!({"text":"hi","scopeName":"OnRun","statementId":12,"file":"/w/a.al","line":5,"column":9,"loop":7,"iteration":2})
        );
    }

    #[test]
    fn a_statement_without_a_place_gives_its_record_no_position() {
        let mut c = sample();
        c.locations.remove(&12);
        let both = CaptureConfig {
            values: true,
            loops: true,
            events: false,
        };
        let j = json(&c, both, 0, &labels);
        assert_eq!(
            j["capturedValues"][1],
            json!({"scopeName":"OnRun","variableName":"l","value":null,"statementId":12,"captureError":"a List is not rendered yet"})
        );
        assert_eq!(
            j["messages"][0],
            json!({"text":"hi","scopeName":"OnRun","statementId":12,"loop":0,"iteration":2})
        );
        assert_eq!(j["capturedValues"][0]["line"], 4);
    }

    #[test]
    fn only_what_was_asked_for_is_there() {
        let values = json(
            &sample(),
            CaptureConfig {
                values: true,
                loops: false,
                events: false,
            },
            0,
            &labels,
        );
        assert!(
            values.get("capturedValues").is_some() && values.get("loops").is_none() && values.get("messages").is_none()
        );
        let loops = json(
            &sample(),
            CaptureConfig {
                values: false,
                loops: true,
                events: false,
            },
            0,
            &labels,
        );
        assert!(loops.get("loops").is_some() && loops.get("capturedValues").is_none());
    }
}
