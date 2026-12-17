//! `captureValues` and `iterationTracking` (ADR-030): what a test's code did, as the JSON of AL Runner v2's `execute`.

use al_testrun::events::CapturedAt;
use al_vm::{CaptureConfig, ClosedBy, Rendered};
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

/// The capture of one test as v2 puts it into a test result: `capturedValues` with `captureValues`, `loops` with
/// `iterationTracking`, and (with `iterationTracking`) `messages`, the tagged `Message` calls. The value of a statement that
/// assigned one field of a record has `field` and `fieldValue` too. Each value and message has
/// the place of its statement, as a loop has. Loop ids are `base` and above, so the ids of a response do not repeat.
/// `files` names the files (`coverage::AppFiles::absolute`); `None` leaves a place out.
pub fn json(c: &CapturedAt, cfg: CaptureConfig, base: u32, files: &dyn Fn(usize, &str) -> Option<String>) -> Value {
    let mut out = Map::new();
    let cap = &c.captured;
    if cap.truncated {
        out.insert("capturedValuesTruncated".into(), json!(true));
    }
    if cfg.values {
        let values: Vec<Value> = cap
            .values
            .iter()
            .map(|v| {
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
            .map(|msg| {
                let mut m = Map::new();
                m.insert("text".into(), json!(msg.text));
                m.insert("scopeName".into(), json!(msg.scope));
                if let Some(s) = msg.statement {
                    m.insert("statementId".into(), json!(s));
                    place(&mut m, c, s, files);
                }
                tag(&mut m, base, msg.loop_id, msg.iteration);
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
    use al_testrun::events::Loc;
    use al_vm::{Captured, LoopRecord, MessageRecord, ValueRecord};

    fn labels(_: usize, f: &str) -> Option<String> {
        Some(format!("/w/{f}"))
    }

    /// Issue 9985, review: a statement of an app the run cannot name has no place.
    #[test]
    fn a_statement_of_an_app_without_a_name_has_no_place() {
        let both = CaptureConfig {
            values: true,
            loops: true,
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
            locations,
        }
    }

    #[test]
    fn values_loops_and_messages_have_the_shape_of_v2_and_ids_start_at_the_base() {
        let both = CaptureConfig {
            values: true,
            loops: true,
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
            },
            0,
            &labels,
        );
        assert!(loops.get("loops").is_some() && loops.get("capturedValues").is_none());
    }
}
