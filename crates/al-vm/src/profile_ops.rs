//! The record operations of a profiled run as structured data (al-runner issue 10781): per statement that made the
//! call and per distinct shape of the call, what the operation was, on which table, with which filters, key, loaded
//! fields and lock, and how often. This is tooling output beside the call tree (`profile.rs`), not BC behavior
//! (ADR-009): it reads the record's state as it is and changes none of it. There is no SQL text: the database is in
//! memory.
//!
//! Collected only while the profiler runs (`Session::record_op_profiled` -> `Session::note_op`); the profiler off
//! costs nothing. [`Session::take_profile`] resolves the plain indexes to names (`Session::resolve_ops`) and puts
//! the list in `ProfileTree::ops`; field positions become field ids and names there.
//!
//! A shape names the filtered fields and groups, not the filter values: a loop over many values is one entry. With
//! [`Session::profile_filter_values`] the values are part of the shape, as the text `GetFilter` writes at the call
//! (`None` where that text is not measured).
//!
//! Entry points: [`OpStat`], `Session::note_op`, `Session::resolve_ops`.

use crate::Session;
use crate::profile::ProfFrame;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use std::collections::HashMap;
use std::sync::Arc;

/// A field by its id and name.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct FieldName {
    pub id: u32,
    pub name: String,
}

/// A filter on a field as the call saw it.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct OpFilter {
    pub field: FieldName,
    pub group: i32,
    /// `None` unless filter values were asked for; then the filter as `GetFilter` writes it at the call, or
    /// `Some(None)` when that text is not available for this filter.
    pub text: Option<Option<String>>,
}

/// One distinct shape of one record operation at one statement, with how often it ran.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct OpStat {
    /// The routine that made the call.
    pub frame: ProfFrame,
    /// The statement position id (`Program::positions`) running in `frame`; `al_ir::NO_POS` when there is none.
    pub pos: u32,
    /// The name of the test that was running ([`Session::profile_test`]); `None` outside a test.
    pub test: Option<Arc<str>>,
    pub op: RecordOp,
    /// Object index of the table (`Program::objects`) and its name.
    pub table_object: u32,
    pub table: String,
    pub temporary: bool,
    pub count: u64,
    /// The time of the calls: exact (instrumentation) or sampled.
    pub ns: u64,
    /// Rows the calls returned or changed, where the call tells (a Get, Find*, Insert, Modify, Delete that
    /// answered true and a Next that moved: one row; Count: its answer). `None` for the calls that do not (FindSet, ModifyAll, DeleteAll).
    pub rows: Option<u64>,
    pub filters: Vec<OpFilter>,
    pub key: Vec<FieldName>,
    /// False when the record (`Ascending(false)`) or a field of the key (`SetAscending`) runs descending.
    pub ascending: bool,
    /// `SetLoadFields`; `None` = all fields.
    pub load_fields: Option<Vec<FieldName>>,
    /// The fields of a CalcFields or CalcSums.
    pub calc_fields: Vec<FieldName>,
    /// `FindSet(true)`.
    pub for_update: bool,
    /// The record's `ReadIsolation`: `Default`, `ReadUncommitted`, `ReadCommitted`, `RepeatableRead` or `UpdLock`.
    pub read_isolation: &'static str,
    /// The `RunTrigger` argument of Insert, Modify, Delete, ModifyAll and DeleteAll (false when not given).
    pub run_trigger: Option<bool>,
    /// The field `ModifyAll` sets.
    pub modify_all_field: Option<FieldName>,
}

/// What distinguishes the shapes of one operation at one statement: the record's view and the call's arguments, as
/// positions (names come when the profile is taken).
#[derive(PartialEq, Eq, Hash)]
struct Shape {
    /// Field position, filter group and, when asked for, the filter text; ordered by group and field.
    filters: Vec<(usize, i32, Option<Option<String>>)>,
    key: usize,
    adhoc: Option<(usize, Vec<usize>)>,
    ascending: bool,
    load: Option<Vec<usize>>,
    calc: Vec<usize>,
    for_update: bool,
    isolation: i32,
    run_trigger: Option<bool>,
    modify_all_field: Option<usize>,
}

/// Where a call came from and what it was: the routine, the statement, the test, the operation and the table.
#[derive(Clone, Copy, PartialEq, Eq, Hash)]
pub(crate) struct Site {
    pub frame: ProfFrame,
    pub pos: u32,
    /// Index into `Ops::tests`.
    pub test: Option<u32>,
    pub op: RecordOp,
    pub table: u32,
    pub temporary: bool,
}

struct Agg {
    /// The place of this shape among those of its site, in the order they first ran.
    at: usize,
    count: u64,
    ns: u64,
    rows: Option<u64>,
}

/// The collected operations of a session.
#[derive(Default)]
pub(crate) struct Ops {
    /// Filter values are part of each shape ([`Session::profile_filter_values`]).
    filter_values: bool,
    /// The names of the tests that ran, and which of them runs now.
    tests: Vec<Arc<str>>,
    pub(crate) running: Option<u32>,
    by_site: HashMap<Site, HashMap<Shape, Agg>>,
    /// The order the sites first ran, so the list is the same on every run.
    order: Vec<Site>,
}

/// The rows a call returned or changed, where its answer tells.
fn rows_of(op: RecordOp, answer: &Result<Value, al_builtins::native::Signal>) -> Option<u64> {
    use RecordOp::*;
    match (op, answer) {
        (
            Get | GetBySystemId | Find | FindFirst | FindLast | Insert | Modify | Delete | Rename,
            Ok(Value::Boolean(b)),
        ) => Some(u64::from(*b)),
        // `Next` answers the steps it made; a move in either direction gives one row.
        (Next, Ok(Value::Integer(n))) => Some(u64::from(*n != 0)),
        // A statement form of Insert, Modify and Delete answers nothing; it ran without an error, so it changed one row.
        (Insert | Modify | Delete | Rename, Ok(_)) => Some(1),
        (Count | CountApprox, Ok(Value::Integer(n))) => Some((*n).max(0) as u64),
        _ => None,
    }
}

impl Session {
    /// Makes the filter values part of the record operations of the running profile.
    pub fn profile_filter_values(&mut self) {
        if let Some(p) = self.coverage.profiler.as_deref_mut() {
            p.ops.filter_values = true;
        }
    }

    /// The test that runs from here on, by the name its result gets (`None`: no test runs). The host that runs the
    /// tests says so: a data-driven case has a name no frame on the call stack carries.
    pub fn profile_test(&mut self, name: Option<&str>) {
        if let Some(p) = self.coverage.profiler.as_deref_mut() {
            p.ops.running = name.map(|n| {
                p.ops.tests.push(n.into());
                (p.ops.tests.len() - 1) as u32
            });
        }
    }

    /// A record operation just ran at `site` and took `ns`.
    pub(crate) fn note_op(
        &mut self,
        site: Site,
        rec: &RecordState,
        args: &[Value],
        ns: u64,
        answer: &Result<Value, al_builtins::native::Signal>,
    ) {
        let Some(filter_values) = self.coverage.profiler.as_deref().map(|p| p.ops.filter_values) else {
            return;
        };
        let shape = self.op_shape(site.op, rec, args, filter_values);
        let rows = rows_of(site.op, answer);
        let Some(p) = self.coverage.profiler.as_deref_mut() else {
            return;
        };
        let shapes = p.ops.by_site.entry(site).or_insert_with(|| {
            p.ops.order.push(site);
            HashMap::new()
        });
        let at = shapes.len();
        let agg = shapes.entry(shape).or_insert(Agg {
            at,
            count: 0,
            ns: 0,
            rows: None,
        });
        agg.count += 1;
        agg.ns += ns;
        if let Some(n) = rows {
            *agg.rows.get_or_insert(0) += n;
        }
    }

    fn op_shape(&self, op: RecordOp, r: &RecordState, args: &[Value], filter_values: bool) -> Shape {
        let int = |v: &Value| match v {
            Value::Integer(p) => Some(*p as usize),
            _ => None,
        };
        let flag = |i: usize| match args.get(i) {
            Some(Value::Boolean(b)) => Some(*b),
            _ => None,
        };
        let table = self.engine.tables.get(r.table as usize).and_then(Option::as_ref);
        // Writing a filter's text is not the test's own call: it must not mark the test as passed through an assumption.
        let marks = filter_values.then(al_builtins::assumptions::take_hit_bits);
        let mut filters: Vec<_> = r
            .filters
            .iter()
            .map(|f| {
                let text = filter_values.then(|| table.and_then(|t| self.filter_get_text(t, f, false).ok()));
                (f.field, f.group, text)
            })
            .collect();
        if let Some(marks) = marks {
            al_builtins::assumptions::take_hit_bits();
            al_builtins::assumptions::add_hit_bits(marks);
        }
        filters.sort_by_key(|f| (f.1, f.0));
        Shape {
            filters,
            key: r.key,
            adhoc: r.adhoc.clone(),
            ascending: r.ascending && r.field_descending == 0,
            load: r.load.list.request_noted().cloned(),
            calc: if matches!(op, RecordOp::CalcFields | RecordOp::CalcSums) {
                args.iter().filter_map(int).collect()
            } else {
                Vec::new()
            },
            for_update: op == RecordOp::FindSet && flag(0) == Some(true),
            isolation: r.read_isolation.assigned(),
            run_trigger: match op {
                RecordOp::Insert | RecordOp::Modify | RecordOp::Delete | RecordOp::DeleteAll => {
                    Some(flag(0).unwrap_or(false))
                }
                RecordOp::ModifyAll => Some(flag(2).unwrap_or(false)),
                _ => None,
            },
            modify_all_field: if op == RecordOp::ModifyAll {
                args.first().and_then(int)
            } else {
                None
            },
        }
    }

    /// The collected operations with names, in the order their statements first ran.
    pub(crate) fn resolve_ops(&self, ops: Ops) -> Vec<OpStat> {
        let tables = &self.engine.tables;
        let def = |t: u32| tables.get(t as usize).and_then(Option::as_ref);
        let field = |t: u32, p: usize| FieldName {
            id: def(t).and_then(|d| d.fields.get(p)).map_or(0, |f| f.id),
            name: def(t)
                .and_then(|d| d.fields.get(p))
                .map_or_else(|| format!("field #{p}"), |f| f.name.clone()),
        };
        let mut out = Vec::new();
        let Ops {
            mut by_site,
            order,
            tests,
            ..
        } = ops;
        for site in order {
            let table = def(site.table).map_or_else(|| format!("table #{}", site.table), |d| d.name.clone());
            let mut shapes: Vec<(Shape, Agg)> = by_site.remove(&site).unwrap_or_default().into_iter().collect();
            shapes.sort_by_key(|(_, a)| a.at);
            for (s, a) in shapes {
                let key_fields: Vec<usize> = match s.adhoc {
                    Some((i, fields)) if i == s.key => fields,
                    _ => def(site.table)
                        .and_then(|d| d.keys.get(s.key))
                        .cloned()
                        .unwrap_or_default(),
                };
                out.push(OpStat {
                    frame: site.frame,
                    pos: site.pos,
                    test: site.test.and_then(|i| tests.get(i as usize).cloned()),
                    op: site.op,
                    table_object: site.table,
                    table: table.clone(),
                    temporary: site.temporary,
                    count: a.count,
                    ns: a.ns,
                    rows: a.rows,
                    filters: s
                        .filters
                        .into_iter()
                        .map(|(at, group, text)| OpFilter {
                            field: field(site.table, at),
                            group,
                            text,
                        })
                        .collect(),
                    key: key_fields.iter().map(|&p| field(site.table, p)).collect(),
                    ascending: s.ascending,
                    load_fields: s.load.map(|l| l.iter().map(|&p| field(site.table, p)).collect()),
                    calc_fields: s.calc.iter().map(|&p| field(site.table, p)).collect(),
                    for_update: s.for_update,
                    read_isolation: isolation_name(s.isolation),
                    run_trigger: s.run_trigger,
                    modify_all_field: s.modify_all_field.map(|p| field(site.table, p)),
                });
            }
        }
        out
    }
}

/// The members of the platform's `ReadIsolation` option, by index.
fn isolation_name(i: i32) -> &'static str {
    match i {
        1 => "ReadUncommitted",
        2 => "ReadCommitted",
        3 => "RepeatableRead",
        4 => "UpdLock",
        _ => "Default",
    }
}
