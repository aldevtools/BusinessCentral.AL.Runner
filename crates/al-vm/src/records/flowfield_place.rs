//! The place `Next` goes on from under a key that starts with a `lookup` FlowField of a Decimal, with or without a sign, when
//! the rows change inside the loop. BC goes on from the values the row was read with while its set of rows is open, also after
//! `CalcFields` changed the buffer. A write asked of the record's own table in the company it reads (also one that is refused or
//! that a rollback takes back), `LockTable` on it, a new filter, a value assigned to the FlowField and `SelectLatestVersion`
//! close the set, and then the FlowField's value in the buffer counts (assumption
//! `flowfield-key-place-of-read`). A write refused for the value it carries is not measured and keeps main's answer
//! (`note_unmeasured_write`). A loop that changes nothing is pinned: corpus:"FFM Ops Tests"/FlowFieldSort_SetCurrentKeyFlowField_RowOrder,
//! corpus:"FFM Ops Tests"/FlowFieldSort_FlowFieldFirstThenStoredField_RowOrder. Entry points: `place_of_read`, `note_key_read`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::flow_key_read::{FlowKeyRead, KeyOrder};

const PLACE_NOT_MEASURED: &str = "Next in the order of a -lookup FlowField from a place that is not measured";

impl Session {
    /// The key values the scan goes on from, in the direction `forward`; `after` are those of the buffer.
    pub(super) fn place_of_read(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        ff: usize,
        forward: bool,
        after: &[Value],
    ) -> Result<Vec<Value>, Signal> {
        // The buffer never holds the value a `-lookup` orders by; a plain `lookup` that is not measured keeps the buffer's place.
        let signed = self.signed_decimal_lookup(t.object as usize, ff);
        let not_measured = || match signed {
            true => unsupported(PLACE_NOT_MEASURED),
            false => Ok(after.to_vec()),
        };
        let (read, filters, order) = {
            let r = rec.borrow();
            (r.flow_key_read.clone(), r.filter_generation.get(), KeyOrder::of(&r))
        };
        let Some(read) = read.filter(|r| r.field == ff && r.order == order && r.place.len() == after.len()) else {
            return not_measured();
        };
        // A write asked of the table, or a lock, in another company than the one the record reads does not close the set.
        let cx = self.cx_for(rec, t)?;
        let own = self.store.asked_since(&cx, t, read.moment);
        let unmeasured_write = self.store.asked_unmeasured_since(&cx, t, read.moment);
        // The looked up table in any company: it only decides whether an answer is marked, or not measured.
        let source = self.schema_calc_table(t, ff);
        let of_source = self.store.tables_changed_since(read.moment).contains(&source);
        // Not measured: a turn of the direction, another key or sort order (above), another row in the buffer, a table that looks into itself,
        // `SelectLatestVersion(Table)`, a write refused for its value.
        if unmeasured_write
            || read.forward != forward
            || read.selects.1 != self.latest_selects.1
            || source == t.object && (own || of_source)
            || !same_values(&read.place[1..], &after[1..])
        {
            return not_measured();
        }
        let held = &after[0];
        let untouched = match signed {
            true => held.unknown().is_some(),
            false => same_values(&read.place[..1], &after[..1]),
        };
        let same_view = !own && read.filters == filters && read.selects == self.latest_selects;
        if !read.by_variable {
            return match untouched && same_view && !of_source {
                true => Ok(read.place),
                false => not_measured(),
            };
        }
        let calculated = read
            .shown
            .as_ref()
            .is_some_and(|v| same_values(std::slice::from_ref(v), &after[..1]));
        let from_read = untouched || (read.in_set && same_view && calculated);
        let as_pinned = match signed {
            true => untouched && same_view && !of_source && read.rollbacks == self.rollbacks,
            false => untouched || !from_read,
        };
        if !as_pinned {
            assume(Assumption::FlowfieldKeyPlaceOfRead);
        }
        Ok(if from_read { read.place } else { after.to_vec() })
    }

    /// Notes the row of the key values `place` that the running record method reads in the order of the FlowField `ff`.
    pub(super) fn note_key_read(&mut self, rec: &Rec, t: &TableDef, ff: usize, forward: bool, place: &[Value]) {
        if !self.decimal_lookup(t.object as usize, ff) {
            return;
        }
        let by = |m: RecordOp| self.is_al_record_call(m, rec);
        let in_set = by(RecordOp::FindSet) || by(RecordOp::Next);
        let found = by(RecordOp::FindFirst) || by(RecordOp::FindLast) || by(RecordOp::Find);
        let mut r = rec.borrow_mut();
        r.flow_key_read = Some(FlowKeyRead {
            field: ff,
            place: place.to_vec(),
            forward,
            by_variable: (in_set || found) && !r.temporary,
            in_set,
            shown: None,
            filters: r.filter_generation.get(),
            order: KeyOrder::of(&r),
            moment: self.store.moment(),
            selects: self.latest_selects,
            rollbacks: self.rollbacks,
        });
    }

    /// Before the record method `method`: one that can load a row by anything but the scan of the FlowField's key ends what
    /// the variable remembers of that scan, so a loop that goes on afterwards keeps the buffer's place, or refuses.
    pub(super) fn drop_key_read(method: RecordOp, rec: &Rec) {
        use RecordOp::{ChangeCompany, Find, FindFirst, FindLast, FindSet, Get, GetBySystemId, Init, Next};
        let mut r = rec.borrow_mut();
        let Some(read) = &r.flow_key_read else { return };
        let drop = match method {
            Init | Get | GetBySystemId | Find | FindFirst | FindLast | FindSet | ChangeCompany => true,
            Next => read.order != KeyOrder::of(&r),
            _ => false,
        };
        if drop {
            r.flow_key_read = None;
        }
    }

    /// Notes that a write of `rec`'s table is asked of the database: its triggers have run, and whether the write finds a row
    /// and may be stored is not decided yet. A write that is refused closes the set of rows of a loop as one that is stored
    /// does; a trigger that raises first leaves it open. `ModifyAll` and `DeleteAll` note each row they write.
    pub(crate) fn note_write_asked(&mut self, rec: &Rec, t: &TableDef) {
        if !rec.borrow().temporary
            && let Ok(cx) = self.cx_for(rec, t)
        {
            self.store.note_asked(&cx, t);
        }
    }

    /// The outcome of a check of the row that al-vm makes before the triggers, or before [`Self::note_write_asked`]: BC makes
    /// it in the write, so a write it refuses was asked.
    pub(crate) fn asked_if_refused<T>(&mut self, rec: &Rec, t: &TableDef, r: Result<T, Signal>) -> Result<T, Signal> {
        if r.is_err() {
            self.note_write_asked(rec, t);
        }
        r
    }

    /// Notes a write of `rec`'s table that is refused for the value it carries: a value its column cannot hold, an
    /// AutoIncrement field, `ModifyAll` of SystemId or of an audit field. Whether BC closes the set of rows of a loop for
    /// such a write is not measured, so a loop that meets one keeps main's answer.
    pub(crate) fn note_unmeasured_write(&mut self, rec: &Rec, t: &TableDef) {
        if !rec.borrow().temporary
            && let Ok(cx) = self.cx_for(rec, t)
        {
            self.store.note_asked_unmeasured(&cx, t);
        }
    }

    /// [`Self::note_unmeasured_write`] for a check that can refuse such a write.
    pub(crate) fn unmeasured_if_refused<T>(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        r: Result<T, Signal>,
    ) -> Result<T, Signal> {
        if r.is_err() {
            self.note_unmeasured_write(rec, t);
        }
        r
    }

    fn schema_calc_table(&self, t: &TableDef, ff: usize) -> u32 {
        let schema = self.engine.program.objects[t.object as usize]
            .table
            .as_ref()
            .expect("table");
        schema.fields[ff].calc.as_ref().expect("a FlowField").table as u32
    }
}

fn same_values(a: &[Value], b: &[Value]) -> bool {
    a.iter()
        .zip(b)
        .all(|(x, y)| ops::compare(x, y).is_ok_and(|o| o == std::cmp::Ordering::Equal))
}
