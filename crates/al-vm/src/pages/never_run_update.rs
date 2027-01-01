//! `CurrPage.Update` and `SaveRecord` of a Page variable the client does not show (never ran, or its modal page closed): they do
//! nothing (see the arm in `pageops.rs` that calls [`Session::never_run_update`] for the pins), except that `Update(true)` and
//! `Update()` of a page that never ran save a Rec that holds values: a record read from the database is modified, any other is
//! inserted.

use super::open::unopened_row::UnopenedFill;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageOp;
use al_builtins::record_op::RecordOp;

impl Session {
    /// Never ran, `Update(true)` or `Update()` after the page's code set fields of a new record of its source table: BC inserts
    /// the record, through OnInsertRecord and the table's OnInsert, numbered by AutoSplitKey (corpus PR 1133, in the pin since c9aac994,
    /// corpus:"LT R6951 Tests"/UpdateNeverRunPage_NewRecord_UpdateTrue, corpus:"LT R6951 Tests"/UpdateNeverRunPage_NewRecord_UpdateNoArgument
    /// _UpdateNoArgument; issue 6951; the Base Application "Table Filter" page fills its lines this way). Update(false) inserts
    /// nothing (corpus:"LT R6951 Tests"/UpdateNeverRunPage_NewRecord_UpdateFalse _UpdateFalse). With the blank record it does nothing (corpus:"LT BL Unopened CurrPage"
    /// Direct_Part_UpdateTrue), and so does `SaveRecord`.
    pub(super) fn never_run_update(&mut self, method: PageOp, st: &St, args: &[Value]) -> Result<Value, Signal> {
        let saves = method != PageOp::PageSaveRecord && !matches!(args.first(), Some(Value::Boolean(false)));
        if saves && !st.borrow().ran && st.borrow().instance.is_some() && self.has_source(st) {
            let rec = self.page_rec(st);
            crate::records::handed_back::note_read(&rec);
            let table = rec.borrow().table as usize;
            let fresh = self.initial_fields(table);
            // The values of another table's record: BC raises while it saves them, and no cell measures the text.
            let other = st.borrow().unopened_fill == UnopenedFill::OtherTable;
            if other || Self::same_values(&rec.borrow().fields, &fresh) {
                return Ok(Value::Null);
            }
            // Whether the record was read from the database decides, not whether its row exists: a record that only has the key of
            // a stored row is inserted, and the insert raises (al-runner issue 12825).
            let definition = self.table(&rec)?;
            let read = crate::version_entry::held_row(&definition, &rec.borrow().fields).is_some();
            match self.stored_row(&rec)?.filter(|_| read) {
                Some(stored) => self.never_run_modify(st, &rec, &stored)?,
                None => self.never_run_insert(st, &rec, &fresh)?,
            }
        }
        Ok(Value::Null)
    }

    /// The modify of `never_run_update`, of a record read from the database: OnModifyRecord, then the table's OnModify, also with
    /// nothing changed (al-runner issue 12825). Without a change and without either trigger nothing shows that it ran, as in
    /// corpus:"LT BL Unopened CurrPage"/Update_Then_RunModal_Card_HandlerReads (`update-true` = `start end`).
    fn never_run_modify(&mut self, st: &St, rec: &Rec, stored: &[Value]) -> Result<(), Signal> {
        let silent =
            !self.declares_or_ext_declares(st, "onmodifyrecord") && !self.declares_record_trigger(st, &["onmodify"]);
        if silent && Self::same_values(&rec.borrow().fields, stored) {
            return Ok(());
        }
        assume(Assumption::PageVarSetRecordAfterTableview);
        // OnModifyRecord that answers false keeps the row as it is.
        if self.page_trigger_answer(st, "onmodifyrecord", vec![])? != Some(false) {
            self.ret_used = false;
            self.record_op(RecordOp::Modify, rec, &mut [Value::Boolean(true)])?;
        }
        Ok(())
    }

    /// The insert of `never_run_update`, through OnInsertRecord and the table's OnInsert. With AutoSplitKey a line without a
    /// number is 10000 as the first one, whatever rows the table has, and else the line inserted before it + 10000 (BelowxRec
    /// Yes): TableFilterEnumForms.al:424-426 `[P.OnInsertRecord:10000/1 below=No | T.OnInsert:10000/1]`,
    /// `[P.OnInsertRecord:20000/4 below=Yes | T.OnInsert:20000/4]`. Any other first record keeps its key. After an inserted
    /// line only that pinned shape runs, with no row after the two.
    fn never_run_insert(&mut self, st: &St, rec: &Rec, fresh: &[Value]) -> Result<(), Signal> {
        let refused = || {
            unsupported(
                "CurrPage.Update(true) or Update() of a page variable that never ran, over a second new record its code filled, in a \
                 shape the corpus does not pin (no AutoSplitKey, a numbered line, or not after the last line)",
            )
        };
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let split = engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("AutoSplitKey") && is_true(v));
        let t = self.table(rec)?;
        let Some((&last, lead)) = t.keys[0].split_last() else {
            return refused();
        };
        let numbered_here = split && matches!(rec.borrow().fields[last], Value::Integer(0));
        let xrec = self.page_xrec_fields(st);
        let below = !Self::same_values(&xrec, fresh);
        let after = if below {
            let same_lead = lead
                .iter()
                .all(|&k| ops::compare(&xrec[k], &rec.borrow().fields[k]).is_ok_and(|o| o.is_eq()));
            match &xrec[last] {
                Value::Integer(n) if same_lead && numbered_here => *n,
                _ => return refused(),
            }
        } else {
            0
        };
        // The pin has no row at all beside the first line, and none after the line a later one follows.
        let pinned = numbered_here && !self.line_follows(rec, lead, last, after)?;
        if below && !pinned {
            return refused();
        }
        if !pinned {
            assume(Assumption::PageVarSetRecordAfterTableview);
        }
        if numbered_here {
            rec.borrow_mut().fields[last] = Value::Integer(after + 10000);
        }
        if self.page_trigger_answer(st, "oninsertrecord", vec![Value::Boolean(below)])? == Some(false) {
            return unsupported(
                "OnInsertRecord answered false for the insert of CurrPage.Update of a page variable that never ran (not pinned)",
            );
        }
        self.ret_used = false;
        self.record_op(RecordOp::Insert, rec, &mut [Value::Boolean(true)])?;
        self.set_xrec(st);
        Ok(())
    }

    /// Whether the table has a row with `rec`'s values in the key fields `lead` and a number over `after` in `last`.
    fn line_follows(&mut self, rec: &Rec, lead: &[usize], last: usize, after: i32) -> Result<bool, Signal> {
        use al_builtins::filter::{FieldFilter, FilterExpr};
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        {
            let mut p = probe.borrow_mut();
            p.filters.clear();
            p.marked_only = false;
            let equal = lead
                .iter()
                .map(|&k| (k, FilterExpr::Eq(rec.borrow().fields[k].clone())));
            for (field, expr) in equal.chain([(last, FilterExpr::Gt(Value::Integer(after)))]) {
                p.filters.push(FieldFilter {
                    equal_ends: None,
                    lang: al_builtins::filter::filter_language(),
                    field,
                    expr,
                    group: 0,
                });
            }
        }
        let empty = self.record_op(RecordOp::IsEmpty, &probe, &mut [])?;
        Ok(!matches!(empty, Value::Boolean(true)))
    }
}
