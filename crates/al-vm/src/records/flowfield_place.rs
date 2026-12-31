//! The place `Next` goes on from under a key that starts with a `lookup` FlowField of a Decimal, with or without a sign, when
//! the rows change inside the loop. BC goes on from the values the row was read with while its set of rows is open, also after
//! `CalcFields` changed the buffer. A stored write of the record's own table in the company it reads (also one that a rollback
//! takes back), a set-based `ModifyAll` or `DeleteAll` that finds no row, the measured refusals of a write, `LockTable` on
//! the table, a new filter, a value assigned to the FlowField and `SelectLatestVersion` close the set, and then the
//! FlowField's value in the buffer counts (assumption `flowfield-key-place-of-read`). A row-by-row one over no row leaves it
//! open (`bulk_over_no_row_closes`). A write that ends in any other error is not measured and keeps main's answer
//! (`note_write_end`). A loop that changes nothing is pinned:
//! corpus:"FFM Ops Tests"/FlowFieldSort_SetCurrentKeyFlowField_RowOrder,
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
    /// and may be stored is not decided yet. A write noted here closes the set of rows of a loop, stored or not; how a write
    /// that fails after it counts is decided by [`Self::note_write_end`].
    pub(crate) fn note_write_asked(&mut self, rec: &Rec, t: &TableDef) {
        if !rec.borrow().temporary
            && let Ok(cx) = self.cx_for(rec, t)
        {
            self.store.note_asked(&cx, t);
        }
    }

    /// Called once, with the result `r` of the writing record method `method` that began at the store moment `since`: what
    /// its end does to the set of rows of a loop beyond the rows it stored, so an error, or a bulk write that may have found
    /// no row. Only measured causes close the set or keep it open. Every other end leaves the loop unmeasured, which keeps
    /// main's answer.
    pub(super) fn note_write_end(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        args: &[Value],
        r: &Result<Value, Signal>,
        since: u64,
    ) {
        let Ok(t) = self.table(rec) else { return };
        let asked = match r {
            // AL code of a trigger or subscriber raised it. Measured: an `Error` of the table's own OnModify trigger leaves
            // the set open (corpus PR 2876 `FlowFieldSort_LoopOverSharedTable_TriggerRaisesBeforeTheWrite_KeepsTheReadPlace`).
            Err(Signal::Error(e)) if !e.frames().is_empty() => {
                let own_on_modify = method == RecordOp::Modify
                    && e.code == "Dialog"
                    && e.frames().last().is_some_and(|f| {
                        f.object == t.object && self.table_trigger(&t, "OnModify") == Some(f.routine as usize)
                    });
                if own_on_modify {
                    return;
                }
                false
            }
            // `ModifyAll` of a primary key field leaves the set open (corpus PR 2876).
            Err(Signal::Error(e))
                if method == RecordOp::ModifyAll
                    && e.code == "DB:Ok"
                    && arg_pos(args, 0).is_ok_and(|p| t.keys[0].contains(&p)) =>
            {
                return;
            }
            // The measured refusals of the write itself close the set.
            Err(Signal::Error(e)) => [
                "DB:RecordExists",
                "DB:RecordNotFound",
                "DB:RecordChanged",
                changed_system_id::CHANGED_SYSTEM_ID_CODE,
            ]
            .contains(&e.code.as_str()),
            // A `ModifyAll` or `DeleteAll` that wrote a row has closed the set with that write.
            Ok(_) if matches!(method, RecordOp::ModifyAll | RecordOp::DeleteAll) => {
                match self.bulk_over_no_row_closes(method, rec, &t, args, since) {
                    Some(true) => true,
                    Some(false) => return,
                    None => false,
                }
            }
            // `Truncate` is not measured, with or without rows.
            Ok(_) if method == RecordOp::Truncate => false,
            // An Insert of a date out of range raises only at the next access.
            Ok(_)
                if method == RecordOp::Insert
                    && self.tx.open.deferred_insert.as_ref().is_some_and(|d| {
                        d.table == t.object as usize && matches!(d.kind, insert_buffer::DeferredKind::SqlRange(_))
                    }) =>
            {
                false
            }
            _ => return,
        };
        if asked {
            self.note_write_asked(rec, &t);
        } else if !rec.borrow().temporary
            && let Ok(cx) = self.cx_for(rec, &t)
        {
            self.store.note_asked_unmeasured(&cx, &t);
        }
    }

    /// What a successful `ModifyAll` or `DeleteAll` that began at `since` adds to the set of rows of a loop. Over no row,
    /// BC sends one set statement, which closes it, or goes row by row and finds nothing, which leaves it open:
    /// [`Self::bulk_goes_by_row_known`] says which (corpus PR 2876 `FlowFieldSort_NextInLoop_...OfNoRow...`:
    /// `_TakesTheCalculatedPlace` the set statement, `_KeepsTheReadPlace` each row-by-row route).
    /// `Some(false)` also where there is nothing to add: a row was written, a temporary record, a table without a Decimal
    /// `lookup` FlowField. `None`, main's answer: MarkedOnly, a route that depends on a database trigger setup nobody
    /// asked yet (asking here would run AL code after the write), and a DeleteAll that only a table extension's Media
    /// field makes go row by row (no cell).
    fn bulk_over_no_row_closes(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        t: &TableDef,
        args: &[Value],
        since: u64,
    ) -> Option<bool> {
        let marked_only = {
            let r = rec.borrow();
            if r.temporary {
                return Some(false);
            }
            r.marked_only
        };
        // The route is read only where such a loop can be.
        let schema = self.engine.program.objects[t.object as usize].table.as_ref()?;
        if !(0..schema.fields.len()).any(|f| self.decimal_lookup(t.object as usize, f))
            || self
                .cx_for(rec, t)
                .is_ok_and(|cx| self.store.asked_since(&cx, t, since))
        {
            return Some(false);
        }
        if marked_only {
            return None;
        }
        let engine = self.engine.clone();
        let own = |i: usize| {
            let declared = engine.program.objects[t.object as usize].table.as_ref()?.fields[i].declared_in;
            Some(declared.is_none_or(|o| o == t.object))
        };
        self.bulk_goes_by_row_known(t, method, args, |i| own(i) == Some(true))
            .map(|by_row| !by_row)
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
