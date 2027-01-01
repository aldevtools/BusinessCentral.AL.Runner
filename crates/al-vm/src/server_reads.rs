//! Which read of a company-open subscriber of a started session starts the transaction: one the server's data cache cannot answer
//! ([`al_data::memory::server_cache`]). This module says what each call of a record method was for that cache, whoever made it,
//! and what the answer means for the transaction (corpus PR 2939, assumption `company-open-pending-transaction`).
//!
//! Entry points: `Session::server_read_starts` (called by `transaction_type.rs` after every record method on a database record while
//! the store is followed).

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

/// Per table (object index) the record variable whose FindSet returned a row last: its `Next` calls read on.
#[derive(Debug, Default)]
pub(crate) struct OpenSets(BTreeMap<u32, Weak<RefCell<RecordState>>>);

impl OpenSets {
    fn is_of(&self, object: u32, rec: &Rec) -> bool {
        (self.0.get(&object)).is_some_and(|set| set.ptr_eq(&Rc::downgrade(rec)))
    }
}

/// How the server holds the rows of a platform table, as far as a cell of corpus PR 2939 says.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Platform {
    /// It computes them: no read asks the database (Table_* and Virtual_* of INT, DATE, FIELD and ALLOBJ).
    Computed,
    /// No read is answered by the cache, the same one again neither (Table_SESSION, TableRaw_SESSION).
    Live,
    /// Every session reads it (Table_COMPANY, Table_USER, Table_MEDIA).
    Shared,
}

fn platform_table(id: u32) -> Option<Platform> {
    match id {
        // Date, Integer, AllObj, Field.
        2000000007 | 2000000026 | 2000000038 | 2000000041 => Some(Platform::Computed),
        // Active Session.
        2000000110 => Some(Platform::Live),
        // Company, User, Tenant Media.
        2000000006 | 2000000120 | 2000000184 => Some(Platform::Shared),
        _ => None,
    }
}

/// Whether a cell has this read of the computed or live platform table `id`, with a filter or without one (corpus PR 2939: the
/// Table_*, TableRaw_* and Virtual_* cells of codeunit 99506). Active Session: Count, IsEmpty, FindFirst and Get. Integer, Date,
/// AllObj and Field: IsEmpty, FindFirst and Get; with a filter also Count, FindSet, Find('-') and FindLast; without one a Count of
/// AllObj and Field only.
fn has_cell(id: u32, held: Platform, kind: Kind, filtered: bool) -> bool {
    match kind {
        Kind::IsEmpty | Kind::FindFirst | Kind::Get => true,
        Kind::Count => held == Platform::Live || filtered || matches!(id, 2000000038 | 2000000041),
        Kind::Set | Kind::Find | Kind::FindLast => held == Platform::Computed && filtered,
        _ => false,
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

/// The row the one filter keeps: a single value on the only field of the primary key.
fn row_of_filter(t: &TableDef, r: &RecordState) -> Option<Vec<Value>> {
    match (&r.filters[..], &t.keys[0][..]) {
        ([f], [key]) if f.field == *key => Some(vec![crate::platform::mat::single_value_of(&f.expr)?]),
        _ => None,
    }
}

impl Session {
    /// The record method `method` on the database record `rec` ended with `done`: notes for the server's data cache what it was.
    /// Whether that decided if the transaction started, which only a subscriber of a started session's OnCompanyOpen asks. `false`:
    /// no cell measured the read, and the list of `Session::note_company_open_read` decides.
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
        let answer = self.store.server_call_ends(t, call, was);
        // No read of a subscriber of OnAfterLogin or OnCompanyOpenCompleted keeps a set of the next one from its effect.
        if !(self.background_session && self.opening_company) || self.started_open.isolated_step {
            return false;
        }
        let open = &mut self.tx.open;
        match answer {
            Answer::Known(answered) => {
                open.read_started |= !answered;
                true
            }
            Answer::NotMeasured => false,
        }
    }

    fn server_reached(
        &mut self,
        method: RecordOp,
        t: &TableDef,
        rec: &Rec,
        args: &[Value],
        done: &Result<Value, Signal>,
    ) -> Reached {
        let id = self.engine.program.objects[t.object as usize].id;
        let platform = id.and_then(platform_table);
        if method.writes() && platform.is_some() {
            return Reached::OtherWrite;
        }
        if method.writes() {
            return Self::server_write(method, t, &rec.borrow(), done);
        }
        if !Self::is_read_call(method) {
            return Reached::Nothing;
        }
        if platform.is_none() && !self.is_table_of_the_cells(t) {
            return Reached::OtherRead;
        }
        let set = self.started_open.sets.is_of(t.object, rec);
        if set && method != RecordOp::Next {
            self.started_open.sets.0.remove(&t.object);
        }
        let view = match platform {
            Some(Platform::Computed) => Self::computed_view(&rec.borrow()),
            _ => self.server_view(method, t, &rec.borrow()),
        };
        let (Some(view), Ok(value)) = (view, done) else {
            return Reached::OtherRead;
        };
        let by_query = matches!(view, View::Plain | View::Filter);
        // The cells of the platform tables read a plain record variable.
        if platform.is_some() && !(by_query && self.is_read_as_in_the_cells(t, &rec.borrow())) {
            return Reached::OtherRead;
        }
        if view == View::Locking {
            // What it read is of no use for a later read, whichever method it was.
            let (kind, filters, key, found) = (Kind::Count, String::new(), None, true);
            return Reached::Read(Read {
                kind,
                view,
                filters,
                key,
                found,
            });
        }
        if let (Some(id), Some(held @ (Platform::Computed | Platform::Live))) = (id, platform) {
            let computed = held == Platform::Computed;
            if method == RecordOp::Next {
                // The VT_*_FN cells: the Next calls of a computed table's FindSet, to its end.
                return match value {
                    Value::Integer(_) if computed && set && args.is_empty() => Reached::Answered(true),
                    _ => Reached::OtherRead,
                };
            }
            return match kind_of(method, args, value) {
                Some((kind, found)) if has_cell(id, held, kind, view == View::Filter) => {
                    if computed && kind == Kind::Set && found {
                        self.started_open.sets.0.insert(t.object, Rc::downgrade(rec));
                    }
                    Reached::Answered(computed)
                }
                _ => Reached::OtherRead,
            };
        }
        let filters = match view {
            View::Filter => format!("{:?}", rec.borrow().filters),
            _ => String::new(),
        };
        if method == RecordOp::Next {
            return match value {
                Value::Integer(steps) if set && by_query && args.is_empty() => {
                    let end = *steps == 0;
                    Reached::Next { filters, end }
                }
                _ => Reached::OtherRead,
            };
        }
        let Some((kind, found)) = kind_of(method, args, value) else {
            return Reached::OtherRead;
        };
        if kind == Kind::Set && found && by_query {
            self.started_open.sets.0.insert(t.object, Rc::downgrade(rec));
        }
        let key = match kind {
            Kind::Get if found => Some(t.primary_key(&rec.borrow().fields)),
            // An omitted key field has its blank value.
            Kind::Get => self.get_key(rec, t, args, false).ok().map(|k| k.pk),
            Kind::FindFirst | Kind::FindLast if view == View::Filter => row_of_filter(t, &rec.borrow()),
            _ => None,
        };
        let read = Read {
            kind,
            view,
            filters,
            key,
            found,
        };
        match platform {
            Some(_) => Reached::SharedRead(read),
            None => Reached::Read(read),
        }
    }

    /// Whether `r` is read as the record variables of the platform tables' cells are: the primary key, no SetLoadFields, RecordRef,
    /// ChangeCompany or lock of the table.
    fn is_read_as_in_the_cells(&self, t: &TableDef, r: &RecordState) -> bool {
        let locked = self.tx.open.locked_tables.iter().any(|l| l.table == t.object);
        let requested = r.load.list.request().is_some() || r.change_company_called;
        r.key == 0 && r.adhoc.is_none() && !self.through_recordref && !requested && !locked
    }

    /// Whether `t` is an app's table that no other app extends: an extension by another app has no cell. A platform table: [`Platform`].
    fn is_table_of_the_cells(&self, t: &TableDef) -> bool {
        let program = &self.engine.program;
        let object = &program.objects[t.object as usize];
        object.id.is_some_and(|id| id < crate::hostvalues::SYSTEM_ID)
            && crate::translations::extensions_of(program, object).all(|e| e.app == object.app)
    }

    fn server_write(method: RecordOp, t: &TableDef, r: &RecordState, done: &Result<Value, Signal>) -> Reached {
        let written = !matches!(done, Err(_) | Ok(Value::Boolean(false)));
        if !written || r.company.is_some() {
            return Reached::OtherWrite;
        }
        let key = t.primary_key(&r.fields);
        match method {
            RecordOp::DeleteAll if r.filters.is_empty() && !r.marked_only => Reached::Write(Write::DeleteAll),
            RecordOp::Insert => Reached::Write(Write::Insert(key)),
            RecordOp::Modify => Reached::Write(Write::Modify(key)),
            RecordOp::Delete => Reached::Write(Write::Delete(key)),
            _ => Reached::OtherWrite,
        }
    }

    /// [`Self::server_view`] of a computed table: the server asks the database for no read of it, so the transaction type does not
    /// count (corpus-pr2655:"LT CTX Tests", Later_B_NU, Later_U_NB, Later_S_NU and Later_R_NU: other apps' subscribers run a Get of
    /// AllObj between the two sets; the other tables and methods: a standalone probe at Update, Snapshot, Browse and Report, BC 28.5).
    fn computed_view(r: &RecordState) -> Option<View> {
        let plain = crate::records::plain_but_a_server_view(r) && !r.marked_only && r.read_isolation.assigned() == 0;
        plain.then_some(if r.filters.is_empty() {
            View::Plain
        } else {
            View::Filter
        })
    }

    /// How the read looked at the table: plain, or one step away from it. `None`: a view no cell has.
    fn server_view(&self, method: RecordOp, t: &TableDef, r: &RecordState) -> Option<View> {
        let isolation = r.read_isolation.assigned();
        let other_key = r.key != 0 || r.adhoc.is_some();
        let locked = self.tx.open.locked_tables.iter().any(|l| l.table == t.object);
        let at = self.tx.transaction_type;
        // Each Lock_ cell of "LT CTX Tests" ran before its Read_ cells and left nothing for them: filtered, marked and at Update too. The read itself
        // locks the table.
        let locks = matches!(isolation, ISOLATION_REPEATABLE_READ | ISOLATION_UPDLOCK);
        if locks
            && !other_key
            && crate::records::plain_but_a_server_view(r)
            && matches!(at, TRANSACTION_TYPE_UPDATE_NO_LOCKS | UPDATE)
        {
            return Some(View::Locking);
        }
        // Measured with a Count, FindFirst and FindLast only (B_LOADF, B_RREF, B_CHCO, B_LOCKT and the C_ cells).
        let by_the_way = r.load.list.request().is_some() || r.change_company_called || locked;
        let through_ref = self.through_recordref && !is_count_or_end(method);
        // Read_FISEMPTY_U and ReadSame_FISEMPTY_U of "LT CTX Tests".
        let own_view = through_ref && !by_the_way && matches!(method, RecordOp::IsEmpty | RecordOp::FindSet);
        if !crate::records::plain_but_a_server_view(r)
            || (by_the_way && !is_count_or_end(method))
            || (through_ref && !own_view)
        {
            return None;
        }
        let steps = [!r.filters.is_empty(), r.marked_only, isolation != 0, other_key];
        let steps = steps.into_iter().filter(|s| *s).count();
        if steps + usize::from(at != TRANSACTION_TYPE_UPDATE_NO_LOCKS) > 1 || (own_view && steps > 0) {
            return None;
        }
        match (isolation, at) {
            (ISOLATION_READ_UNCOMMITTED, _) => Some(View::Mark),
            (1.., _) => None,
            (_, BROWSE) => Some(View::Browse),
            (_, SNAPSHOT) => Some(View::Snapshot),
            // The Get and FindSet cells of "LT CTX Tests" at these types ran before its Read_ cells and left nothing for them.
            (_, UPDATE | REPORT) => {
                matches!(method, RecordOp::Get | RecordOp::FindSet | RecordOp::Next).then_some(View::Locking)
            }
            _ if other_key && method == RecordOp::Count => Some(View::Plain),
            _ if other_key => Some(View::Key),
            _ if r.marked_only => Some(View::Mark),
            _ if !r.filters.is_empty() => Some(View::Filter),
            _ if own_view => Some(View::RecordRef),
            _ => Some(View::Plain),
        }
    }
}
