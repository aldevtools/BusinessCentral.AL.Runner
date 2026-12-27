//! Which read of a company-open subscriber of a started session starts the transaction: one the server's data cache cannot answer
//! ([`al_data::memory::server_cache`]). This module says what each call of a record method was for that cache, whoever made it,
//! and what the answer means for the transaction (corpus PR 2939, assumption `company-open-pending-transaction`).
//!
//! Entry points: `Session::server_read_starts` (called by `transaction_type.rs` after every record method on a database record while
//! the store is followed) and `Session::server_read_unknown` (a set of the transaction type).

use crate::Session;
use crate::recmeta::{ISOLATION_READ_UNCOMMITTED, ISOLATION_REPEATABLE_READ, ISOLATION_UPDLOCK};
use crate::records::Rec;
use crate::transaction_type::{BROWSE, REPORT, SNAPSHOT, TRANSACTION_TYPE_UPDATE_NO_LOCKS, UPDATE};
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use al_data::TableDef;
use al_data::memory::server_cache::{Answer, Kind, Read, View, Write};
use al_data::memory::{Reached, ServerCall};
use std::cell::RefCell;
use std::collections::BTreeMap;
use std::rc::{Rc, Weak};

/// Per table (object index) the record variable whose plain FindSet returned a row last: its `Next` calls read on.
#[derive(Debug, Default)]
pub(crate) struct OpenSets(BTreeMap<u32, Weak<RefCell<RecordState>>>);

impl OpenSets {
    fn is_of(&self, object: u32, rec: &Rec) -> bool {
        (self.0.get(&object)).is_some_and(|set| set.ptr_eq(&Rc::downgrade(rec)))
    }
}

fn is_count_or_end(method: RecordOp) -> bool {
    matches!(method, RecordOp::Count | RecordOp::FindFirst | RecordOp::FindLast)
}

/// Which read `method` is and whether it found a row. `None`: a method, or a form of it, no cell has.
fn kind_of(method: RecordOp, args: &[Value], value: &Value) -> Option<(Kind, bool)> {
    Some(match (method, value) {
        (RecordOp::Count, Value::Integer(n)) => (Kind::Count, *n > 0),
        (RecordOp::IsEmpty, Value::Boolean(empty)) => (Kind::IsEmpty, !empty),
        (RecordOp::Get, Value::Boolean(found)) => (Kind::Get, *found),
        (RecordOp::FindFirst, Value::Boolean(found)) => (Kind::FindFirst, *found),
        (RecordOp::FindLast, Value::Boolean(found)) => (Kind::FindLast, *found),
        (RecordOp::FindSet, Value::Boolean(found)) => (Kind::Set, *found),
        (RecordOp::Find, Value::Boolean(found)) if matches!(args.first(), Some(Value::Text(w)) if w.as_str() == "-") => {
            (Kind::Find, *found)
        }
        _ => return None,
    })
}

impl Session {
    /// The record method `method` on the database record `rec` ended with `done`: notes for the server's data cache what it was.
    /// Whether that decided if the transaction started, which only a subscriber of a started session's company open asks.
    pub(crate) fn server_read_starts(
        &mut self,
        method: RecordOp,
        t: &TableDef,
        rec: &Rec,
        args: &[Value],
        call: ServerCall,
        done: &Result<Value, Signal>,
    ) -> bool {
        let was = self.server_reached(method, t, rec, args, done);
        let reads = matches!(was, Reached::Read(_) | Reached::Next(_) | Reached::OtherRead);
        let answer = self.store.server_call_ends(t, call, was);
        if !(self.background_session && self.opening_company) {
            return false;
        }
        let open = &mut self.tx.open;
        match answer {
            // The subscribers of OnAfterLogin and OnCompanyOpenCompleted: no read of one kept a set of the next one from its effect.
            // A read and a set in one of them has no cell.
            _ if self.started_open.isolated_step => open.read_unknown |= reads,
            Answer::Known(true) => (),
            Answer::Known(false) => open.read_started = true,
            // At another type the reads that started it every time are known (`Session::note_company_open_read`).
            Answer::NotMeasured if self.tx.transaction_type != TRANSACTION_TYPE_UPDATE_NO_LOCKS => return false,
            Answer::NotMeasured => open.read_unknown = true,
        }
        true
    }

    /// Whether a read nobody measured came before a set of the transaction type in such a subscriber: a record method, or anything
    /// else that reached a table.
    pub(crate) fn server_read_unknown(&self) -> bool {
        self.background_session && self.opening_company && (self.tx.open.read_unknown || self.store.take_stray_access())
    }

    fn server_reached(
        &mut self,
        method: RecordOp,
        t: &TableDef,
        rec: &Rec,
        args: &[Value],
        done: &Result<Value, Signal>,
    ) -> Reached {
        if method.writes() {
            return Self::server_write(method, t, &rec.borrow(), done);
        }
        if !Self::is_read_call(method) {
            return Reached::Nothing;
        }
        let set = self.started_open.sets.is_of(t.object, rec);
        if set && method != RecordOp::Next {
            self.started_open.sets.0.remove(&t.object);
        }
        let (Some(view), Ok(value)) = (self.server_view(method, t, &rec.borrow()), done) else {
            return Reached::OtherRead;
        };
        if view == View::Locking {
            // What it read is of no use for a later read, whichever method it was.
            let (kind, key, found) = (Kind::Count, None, true);
            return Reached::Read(Read { kind, view, key, found });
        }
        if method == RecordOp::Next {
            return match value {
                Value::Integer(steps) if set && view == View::Plain && args.is_empty() => Reached::Next(*steps == 0),
                _ => Reached::OtherRead,
            };
        }
        let Some((kind, found)) = kind_of(method, args, value) else {
            return Reached::OtherRead;
        };
        if kind == Kind::Set && found && view == View::Plain {
            self.started_open.sets.0.insert(t.object, Rc::downgrade(rec));
        }
        let key = match kind {
            Kind::Get if found => Some(t.primary_key(&rec.borrow().fields)),
            Kind::Get => self.key_not_found(t, args),
            _ => None,
        };
        Reached::Read(Read { kind, view, key, found })
    }

    /// The key a Get that found no row asked for: one value per key field.
    fn key_not_found(&mut self, t: &TableDef, args: &[Value]) -> Option<Vec<Value>> {
        let fields = &t.keys[0];
        let whole = args.len() == fields.len();
        let values = args.iter().zip(fields.iter());
        whole
            .then(|| {
                values
                    .map(|(v, &f)| self.get_key_value(v, &t.fields[f].ty).ok())
                    .collect()
            })
            .flatten()
    }

    fn server_write(method: RecordOp, t: &TableDef, r: &RecordState, done: &Result<Value, Signal>) -> Reached {
        let written = !matches!(done, Err(_) | Ok(Value::Boolean(false)));
        if !written || r.company.is_some() {
            return Reached::OtherWrite;
        }
        let key = t.primary_key(&r.fields);
        match method {
            RecordOp::Insert => Reached::Write(Write::Insert(key)),
            RecordOp::Modify => Reached::Write(Write::Modify(key)),
            RecordOp::Delete => Reached::Write(Write::Delete(key)),
            _ => Reached::OtherWrite,
        }
    }

    /// How the read looked at the table: plain, or one step away from it. `None`: a view no cell has.
    fn server_view(&self, method: RecordOp, t: &TableDef, r: &RecordState) -> Option<View> {
        let isolation = r.read_isolation.assigned();
        let other_key = r.key != 0 || r.adhoc.is_some();
        let locked = self.tx.open.locked_tables.iter().any(|l| l.table == t.object);
        // Measured with a Count, FindFirst and FindLast only (B_LOADF, B_RREF, B_CHCO, B_LOCKT and the C_ cells).
        let by_the_way = r.load.list.request().is_some() || self.through_recordref || r.change_company_called || locked;
        if !crate::records::plain_but_a_server_view(r) || (by_the_way && !is_count_or_end(method)) {
            return None;
        }
        let at = self.tx.transaction_type;
        let steps = [
            !r.filters.is_empty(),
            r.marked_only,
            isolation != 0,
            other_key,
            at != TRANSACTION_TYPE_UPDATE_NO_LOCKS,
        ];
        if steps.into_iter().filter(|s| *s).count() > 1 {
            return None;
        }
        match (isolation, at) {
            (ISOLATION_REPEATABLE_READ | ISOLATION_UPDLOCK, _) => Some(View::Locking),
            (ISOLATION_READ_UNCOMMITTED, _) => Some(View::Other),
            (1.., _) => None,
            (_, BROWSE) => Some(View::Browse),
            (_, SNAPSHOT) => Some(View::Snapshot),
            // The Get and FindSet cells of "LT CTX Tests" at these types ran before its Read_ cells and left nothing for them.
            (_, UPDATE | REPORT) => {
                matches!(method, RecordOp::Get | RecordOp::FindSet | RecordOp::Next).then_some(View::Locking)
            }
            _ if other_key => match method {
                RecordOp::Count => Some(View::Plain),
                RecordOp::FindFirst | RecordOp::FindLast => Some(View::Other),
                _ => None,
            },
            _ if r.marked_only || !r.filters.is_empty() => Some(View::Other),
            _ => Some(View::Plain),
        }
    }
}
