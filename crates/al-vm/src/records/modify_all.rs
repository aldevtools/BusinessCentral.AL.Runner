//! `ModifyAll`: one field and value pair, or (runtime 30.0) 2 to 5 pairs written together.
//!
//! Several pairs run through the assumption `modifyall-several-pairs`: one pass over the rows, each row gets every
//! value and then one `Modify`. A temporary record, a platform table, RecordRef, a primary key, SystemId,
//! AutoIncrement or audit field in a pair, and a value its field cannot take are not measured and are not run.

use super::*;
use crate::recmeta::{cannot_change_value_text, error};
use crate::records::same_dep_cell::{BulkRow, BulkServe};

/// The first id of the platform's own tables.
const FIRST_SYSTEM_TABLE: u32 = 2_000_000_000;

/// The RunTrigger argument of a `ModifyAll`: the odd last argument after the pairs.
pub fn run_trigger_arg<T>(args: &[T]) -> Option<&T> {
    args.last().filter(|_| args.len() % 2 == 1)
}

impl Session {
    /// `ModifyAll(Field, Value [, Field, Value ...] [, RunTrigger])`: every row passing the filters, as they stand when
    /// the call starts, gets the value through `Modify(RunTrigger)`; the buffer is left alone
    /// (corpus record/TestRecordModify.al:87-170, TestTriggerContracts.al:123-146).
    pub(crate) fn modify_all(&mut self, rec: &Rec, t: &TableDef, args: &[Value]) -> Result<Value, Signal> {
        let of_al = self.take_write_of_al(crate::state::WriteOfAl::ModifyAll);
        let run = run_trigger_arg(args).is_some_and(|v| ops::truthy(v).unwrap_or(false));
        let at = self.note_modify_all_write(rec, t, run);
        let r = self.modify_all_noted(rec, t, args, of_al);
        self.note_bulk_end(at);
        r
    }

    /// `modify_all` inside its notes for the stale-buffer rule.
    fn modify_all_noted(&mut self, rec: &Rec, t: &TableDef, args: &[Value], of_al: bool) -> Result<Value, Signal> {
        let several = args.len() >= 4;
        if several {
            let r = rec.borrow();
            if r.temporary || self.table_id(t).is_none_or(|id| id >= FIRST_SYSTEM_TABLE) {
                return unsupported(
                    "ModifyAll of several fields on a temporary record or a platform table (not measured)",
                );
            }
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ModifyallSeveralPairs);
        }
        let mut writes: Vec<(usize, Value)> = Vec::new();
        for pair in args.chunks_exact(2) {
            let pos = arg_pos(pair, 0)?;
            let system_id = t.fields[pos].id == 2_000_000_000;
            if several && t.keys[0].contains(&pos) {
                return unsupported("ModifyAll of several fields with a primary key field (not measured)");
            }
            if several && self.auto_increment_field(t)? == Some(pos) {
                return unsupported("ModifyAll of several fields with an AutoIncrement field (not measured)");
            }
            if system_id {
                // Wording after the pinned fragment: corpus:"Test Record SystemId"/Record_Modify_AfterGet_KeepsOriginalSystemId, corpus:"Test Record SystemId"/Record_ModifyAll_OnSystemId_Fails, docs/probes-needed.md.
                // corpus:"Probe System Field Stamps"/SystemId_Duplicate_And_ModifyAll_Texts (SystemId_Duplicate_And_ModifyAll_Texts).
                return Err(error(cannot_change_value_text("SystemId", &self.caption(t)), "Dialog"));
            }
            // Every value is converted before the first row is written. With several pairs the error of a value that does
            // not convert is measured only with its end state, not with what ran before it, so it is not run.
            let value = match ops::convert(pair[1].clone(), &t.fields[pos].ty) {
                Err(_) if several => {
                    return unsupported(
                        "ModifyAll of several fields with a value its field cannot take (not measured)",
                    );
                }
                v => v?,
            };
            writes.push((pos, value));
        }
        let run_trigger = match run_trigger_arg(args) {
            Some(v) => ops::truthy(v)?,
            None => false,
        };
        let mut rows = Vec::new();
        let (key, mut after) = (rec.borrow().key, None);
        while let Some(row) = self.scan(rec, t, true, after.take())? {
            after = Some(al_data::position(t, key, &row));
            rows.push(row);
        }
        // The checks of one pair: several pairs hold none of these fields.
        let (pos, value) = (writes[0].0, writes[0].1.clone());
        // A field of the primary key is refused (corpus:"LT DbT Transactions"/ModifyAll_PrimaryKeyField, two rows, names as
        // captions). Over no rows, and for a name that differs from its caption, the text is not pinned.
        if t.keys[0].contains(&pos) {
            let (field, table) = (t.fields[pos].name.clone(), t.name.clone());
            if rows.is_empty() || self.field_caption(t, pos) != field || self.caption(t) != table {
                return unsupported(
                    "ModifyAll on a primary key field with no rows or with a caption (error text not pinned)",
                );
            }
            return Err(error(
                format!(
                    "The MODIFYALL function cannot be used on the {field} field in the {table} table because it is part of the primary key."
                ),
                "DB:Ok",
            ));
        }
        // An AutoIncrement field outside the key cannot be changed (corpus:"Test AutoInc Counter Edge"/AutoInc_NonKeyField_ModifyAll_BQ, two rows, names as
        // captions). Over no rows, and for a name that differs from its caption, the text is not pinned.
        if self.auto_increment_field(t)? == Some(pos) {
            let (field, table) = (t.fields[pos].name.clone(), t.name.clone());
            if rows.is_empty() || self.field_caption(t, pos) != field || self.caption(t) != table {
                return unsupported(
                    "ModifyAll on an AutoIncrement field with no rows or with a caption (error text not pinned)",
                );
            }
            return Err(error(cannot_change_value_text(&field, &table), "DB:Ok"));
        }
        self.modify_all_audit_field(rec, t, pos, &rows, &value, args)?;
        // One fresh set of table globals for all rows, not the caller's (ADR-021 decision 6; corpus
        // probe TableGlobals_ModifyAll_WhatTheTriggersAndSubscribersSee).
        let shared = al_builtins::value::TableGlobals::new_shared();
        // Without triggers run, modify-event subscribers and database triggers, ModifyAll writes every row, also a row that has the
        // value already: its SystemModifiedAt changes (corpus:"LT RcB Triggers"/ModifyAll_Equal_Value_Rows_BQ,
        // `row1StampChangedFalse`), while ModifyAll(.., true) leaves such a row as a Modify does (`row1StampChanged`). A declared
        // OnBeforeModifyEvent or OnAfterModifyEvent subscriber, bound or not, makes it write row by row: a row that has the value
        // keeps SystemModifiedAt and SystemRowVersion (record/crud/ModifyWithoutChange.al:318-365, a manual
        // subscriber not bound in QD_ModifyAll_SameValue_NoSubscriber, bound in the After and Before cases).
        let declared = |ev: &str| self.engine.events.is_subscribed(t.object as usize, ev);
        let bulk = !run_trigger
            && !rec.borrow().temporary
            && !declared("onbeforemodifyevent")
            && !declared("onaftermodifyevent")
            && !self.global_enabled(t, crate::globaltriggers::GlobalOp::Modify)?;
        if several {
            self.several_pairs_state(rec, t, &rows, &writes, bulk)?;
        }
        // Several pairs write no Date or DateTime field (al-sema `several_pairs_field`), so no value of theirs is one its
        // SQL column cannot hold.
        self.modify_all_sql_range(rec, t, pos, &value, (of_al, bulk, rows.is_empty()))?;
        if !bulk && !rec.borrow().temporary && !self.through_recordref {
            crate::version_entry::note_modify_all_by_row(&mut self.tx.write_counts);
        }
        let outer = std::mem::replace(&mut self.bulk_modify, bulk);
        let r = self.modify_all_rows(rec, rows, &writes, (run_trigger, of_al), shared);
        self.bulk_modify = outer;
        r
    }

    /// The run-time facts of the assumption `modifyall-several-pairs`, all of them measured (al-runner issue 10437: its
    /// shapes S1 to S8 and its repro): at least one row, no MarkedOnly, no global Modify trigger, and, when the rows are
    /// written by one `Modify` each with events or triggers (`!bulk`), no row that holds every value already. The bulk
    /// form over such rows is the repro's. The facts known before the run are in al-sema `several_pairs_field`.
    fn several_pairs_state(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        rows: &[Vec<Value>],
        writes: &[(usize, Value)],
        bulk: bool,
    ) -> Result<(), Signal> {
        let holds = |row: &Vec<Value>| {
            writes
                .iter()
                .all(|(pos, value)| ops::compare(&row[*pos], value).is_ok_and(|o| o.is_eq()))
        };
        let measured = !rows.is_empty()
            && !rec.borrow().marked_only
            && (bulk || !rows.iter().any(holds))
            && !self.global_enabled(t, crate::globaltriggers::GlobalOp::Modify)?;
        if !measured {
            return unsupported(
                "ModifyAll of several fields over no row, under MarkedOnly, with global triggers, or with triggers or events over a row that holds the values (not measured)",
            );
        }
        Ok(())
    }

    fn modify_all_rows(
        &mut self,
        rec: &Rec,
        rows: Vec<Vec<Value>>,
        writes: &[(usize, Value)],
        (run_trigger, of_al): (bool, bool),
        shared: al_builtins::value::TableGlobals,
    ) -> Result<Value, Signal> {
        let row_of_al = of_al && run_trigger;
        // In the placement of `records/same_dep_cell.rs` each row's record, or only its xRec, has the primary key as its
        // current key (`Session::same_dep_bulk_row`). A bulk write raises no event and runs no trigger.
        let serve = if of_al && !self.bulk_modify {
            let t = self.engine.tables[rec.borrow().table as usize].clone().expect("table");
            self.same_dep_bulk_row(&t, &rec.borrow(), BulkRow::ModifyAll, (rows.len(), run_trigger))?
        } else {
            BulkServe::Main
        };
        // That placement is measured for one pair.
        if writes.len() > 1 && serve != BulkServe::Main {
            return unsupported("ModifyAll of several fields on a table of the calling dependency app (not measured)");
        }
        for mut row in rows {
            // ModifyAll(Field, 00:00:00) over a row whose Field is held past the day: whether it writes 00:00:00 is not probed.
            if writes
                .iter()
                .any(|(pos, value)| crate::sqltime::is_rolled(&row[*pos]) && matches!(value, Value::Time(1)))
            {
                return unsupported("ModifyAll of 00:00:00 into a Time field a row holds as 23:59:59.999 (not probed)");
            }
            // The record of each row holds what it reads: a Time held past the day reads 00:00:00 (`sqltime::read_back`), which the
            // Modify below keeps as stored when the field is not the one set (`sqltime::keep_rolled`, ModifyAll's own read).
            let rolled_read = row.iter().any(crate::sqltime::is_rolled).then(|| {
                let t = self.engine.tables[rec.borrow().table as usize].clone().expect("table");
                (al_builtins::value::RolledReadBy::ModifyAll, t.primary_key(&row))
            });
            crate::sqltime::read_back(&mut row);
            for (pos, value) in writes {
                row[*pos] = value.clone();
            }
            let copy = {
                let r = rec.borrow();
                RecordState {
                    fields: row.into(),
                    // The caller's filters and current key stay: the Rec and xRec of the modify events show them (corpus
                    // corpus:"LT K12 XRec Modify Event"/Y7408_Matrix_ModifyFalse_ModifyAll_Rename#'ModifyAll(true) under a filter' `ModifyAll(true) under a filter`, al-runner issue 7408).
                    filters: r.filters.clone(),
                    marks: Vec::new(),
                    marked_only: false,
                    position: None,
                    last_modify: None,
                    failed_insert: None,
                    row_origin: None,
                    version_entry: Default::default(),
                    own_read: Default::default(),
                    rolled_read: al_builtins::value::RolledRead(rolled_read),
                    probed_source: Default::default(),
                    by_value_ref_source: Default::default(),
                    globals: shared.share(),
                    // The scanned row is whole: a partial load of the variable is not the copy's (al-runner issue 6654).
                    load: Default::default(),
                    ..r.clone()
                }
            };
            let mut copy = copy;
            if serve == BulkServe::Row {
                copy.key = 0;
            }
            let copy = Rc::new(RefCell::new(copy));
            // ModifyAll(.., true) of AL code on a Record variable modifies each row as its own Modify (`records/sql_range.rs`).
            if row_of_al {
                self.tx.write_of_al = Some(crate::state::WriteOfAl::ModifyAllRow);
            }
            let outer = std::mem::replace(&mut self.modify_all_pk_xrec, serve == BulkServe::XRecKey);
            let r = self.record_op(RecordOp::Modify, &copy, &mut [Value::Boolean(run_trigger)]);
            self.modify_all_pk_xrec = outer;
            self.tx.write_of_al = None;
            r?;
        }
        Ok(Value::Null)
    }
}
