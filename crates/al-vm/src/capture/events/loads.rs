//! The loads of the record events (ADR-030 amendment 2026-12-22, al-runner issue 10894 part 2): one event per `Get`, `Find`,
//! `FindFirst`, `FindLast`, `FindSet`, `Next` and `GetBySystemId` that AL code runs, on a Record or a RecordRef, with whether it
//! loaded a row and its primary key.
//!
//! Three hooks, each at the end of the call: `Session::record_op_of_al` (`cap_al_end`), `Session::recordref_get` and the
//! `GetBySystemId` arm of a RecordRef (`refs.rs`), which call their read without `record_op_of_al` (`cap_load`). The runtime's
//! own reads (pages, report dataitems, FlowFields) pass none of them.

use super::{FieldValue, room};
use crate::Session;
use crate::permission_bulk_no_match::RecordCaller;
use crate::records::Rec;
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{LibraryValue, Value};
use al_data::TableDef;
use std::ops::ControlFlow;

/// One load of a record, or one try that loaded nothing.
#[derive(Debug, Clone, PartialEq)]
pub struct LoadEvent {
    pub seq: u32,
    /// The call loaded a row into the record: it answered neither `false` nor 0 and raised no error.
    pub found: bool,
    pub table_id: Option<u32>,
    pub table_name: String,
    pub temporary: bool,
    /// The innermost running routine belongs to a dependency: the place is the statement of the app under test that led there.
    pub in_dependency: bool,
    /// The primary key of the row loaded; of a `Get` that found nothing, the key it asked for. Empty for any other call that
    /// found nothing.
    pub key: Vec<FieldValue>,
    pub scope: Option<String>,
    /// The variable the statement calls the method on.
    pub variable: Option<String>,
    /// The statement: its position id.
    pub statement: Option<u32>,
    pub loop_id: Option<u32>,
    pub iteration: Option<u32>,
}

/// Whether `op` loads a row into its record.
pub(super) fn loads(op: RecordOp) -> bool {
    matches!(
        op,
        RecordOp::Get
            | RecordOp::Find
            | RecordOp::FindFirst
            | RecordOp::FindLast
            | RecordOp::FindSet
            | RecordOp::Next
            | RecordOp::GetBySystemId
    )
}

impl Session {
    /// The call `method` of AL code on `rec` ended with `result` (`Session::record_op_of_al`): what `cap_al_write` announced is
    /// over, and a load is an event.
    #[inline]
    pub(crate) fn cap_al_end(&mut self, method: RecordOp, rec: &Rec, args: &[Value], result: &Result<Value, Signal>) {
        if self.capture.is_some() {
            self.cap_al_write_end();
            self.cap_load(method, rec, args, result);
        }
    }

    /// AL code ran the load `method` on `rec`, which answered `result`.
    #[inline]
    pub(crate) fn cap_load(&mut self, method: RecordOp, rec: &Rec, args: &[Value], result: &Result<Value, Signal>) {
        if self.capture.is_some() && loads(method) {
            self.cap_loaded(method, rec, args, result);
        }
    }

    /// `RecordRef.GetBySystemId`, which reads without `record_op_of_al`: its permission check, the read and its load event.
    /// A denied read is an event too, as on a Record.
    pub(crate) fn recordref_get_by_system_id(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        args: &[Value],
    ) -> Result<Value, Signal> {
        let allowed = match self.permission_checks() {
            true => self.permission_gate_record(RecordOp::GetBySystemId, rec, args, RecordCaller::RecordRef),
            false => Ok(()),
        };
        let got = allowed.and_then(|()| self.get_by_system_id(rec, t, args, RecordCaller::RecordRef));
        self.read_lookup_key_values(RecordOp::GetBySystemId, rec, args, &got)?;
        self.cap_load(RecordOp::GetBySystemId, rec, args, &got);
        got
    }

    #[cold]
    #[inline(never)]
    fn cap_loaded(&mut self, method: RecordOp, rec: &Rec, args: &[Value], result: &Result<Value, Signal>) {
        if self.recorder().is_none() {
            return;
        }
        let Ok(t) = self.table(rec) else { return };
        let found = !matches!(result, Err(_) | Ok(Value::Boolean(false) | Value::Integer(0)));
        let temporary = rec.borrow().temporary;
        let key = match (found, method) {
            (true, _) => match rec.try_borrow() {
                Ok(st) => self.cap_key(&t, &st.fields),
                Err(_) => Vec::new(),
            },
            (false, RecordOp::Get) => self.cap_asked_key(&t, rec, args),
            (false, _) => Vec::new(),
        };
        let engine = self.engine.clone();
        let Some(object) = engine.program.objects.get(t.object as usize) else {
            return;
        };
        let Some(c) = self.capture.as_mut() else { return };
        let here = super::Here::of(c);
        let Some(r) = c.events.as_mut() else { return };
        let seq = r.number();
        // A bound of their own, so a read loop pushes no write out of the list.
        if !room(&r.out.loads, &mut r.out.loads_truncated) {
            return;
        }
        let variable = match here.in_dependency {
            true => None,
            false => r.variable_at(&engine, &here, super::Called::Load),
        };
        r.out.loads.push(LoadEvent {
            seq,
            found,
            table_id: object.id,
            table_name: object.name.clone(),
            temporary,
            in_dependency: here.in_dependency,
            key,
            scope: here.scope,
            variable,
            statement: here.statement,
            loop_id: here.loop_id,
            iteration: here.iteration,
        });
    }

    /// The key a `Get(args)` of `rec` that loaded nothing asked for, built as the Get builds it (`get_record_id_key`,
    /// `get_key`). Empty when it names no key of the table: a RecordId of another table, more values than the key has
    /// fields, or a value that does not convert.
    fn cap_asked_key(&mut self, t: &TableDef, rec: &Rec, args: &[Value]) -> Vec<FieldValue> {
        let ControlFlow::Continue(from_id) = self.get_record_id_key(t, args) else {
            return Vec::new();
        };
        let args = from_id.as_deref().unwrap_or(args);
        let Some(primary) = t.keys.first() else {
            return Vec::new();
        };
        // An empty RecordId that the Get passed on is no key value.
        let empty_id = |v: &Value| matches!(v, Value::Library(_, l) if matches!(&*l.borrow(), LibraryValue::Empty));
        if args.len() > primary.len() || args.iter().any(empty_id) {
            return Vec::new();
        }
        let Ok(key) = self.get_key(rec, t, args, from_id.is_some()) else {
            return Vec::new();
        };
        (primary.iter().zip(&key.pk))
            .filter_map(|(&i, v)| self.cap_field(t.fields.get(i)?, v))
            .collect()
    }
}
