//! `CurrPage.Update` and `SaveRecord` of a Page variable the client does not show (never ran, or its modal page closed): they do
//! nothing (see the arm in `pageops.rs` that calls [`Session::never_run_update`] for the pins), except that `Update(true)` and
//! `Update()` of a page that never ran save a Rec that holds values: a record read from the database is modified, any other is
//! inserted.

use super::open::unopened_row::UnopenedFill;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageOp;
use al_builtins::record_op::RecordOp;
use al_builtins::value::RecordState;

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
            if Self::same_values(&rec.borrow().fields, &fresh) {
                return Ok(Value::Null);
            }
            let other_table = st.borrow().unopened_fill != UnopenedFill::OwnTable;
            let measured = !other_table
                && self.saving_update_measured(st, &rec)
                && Self::same_values(&self.page_xrec_fields(st), &fresh)
                && !self.first_number_taken(st, &rec)?;
            if !measured {
                if self.saves_line_page_code_wrote(st, &rec, &fresh)? {
                    if other_table {
                        assume(Assumption::PageVarSetRecordAfterTableview);
                    }
                    self.never_run_insert(st, &rec, &fresh, false)?;
                }
                return Ok(Value::Null);
            }
            // Whether the record was read from the database decides, not whether its row exists: a record that only has the key of
            // a stored row is inserted, and the insert raises (al-runner issue 12825).
            let definition = self.table(&rec)?;
            let read = crate::version_entry::held_row(&definition, &rec.borrow().fields).is_some();
            match self.stored_row(&rec)?.filter(|_| read) {
                Some(stored) => self.never_run_modify(st, &rec, &stored, &fresh)?,
                None => self.never_run_insert(st, &rec, &fresh, true)?,
            }
        }
        Ok(Value::Null)
    }

    /// Whether the cells measured what a saving Update does to a record of the page's own table: a Card or List page with no
    /// property beside these, not locked by code or a lookup, over a record of this company
    /// (corpus pull request 3207 and the observe runs of `page-var-setrecord-after-tableview`).
    fn saving_update_measured(&self, st: &St, rec: &Rec) -> bool {
        const PROPS: &[(&str, Option<&str>)] = &[
            ("PageType", Some("Card")),
            ("PageType", Some("List")),
            ("SourceTable", None),
            ("SourceTableTemporary", None),
            ("AutoSplitKey", None),
            ("ApplicationArea", None),
            ("UsageCategory", None),
            ("Caption", None),
        ];
        let s = st.borrow();
        let locked = s.editable_off || s.lookup;
        !locked
            && !rec.borrow().change_company_called
            && super::read_only_host_part::page_props_measured(&self.engine, s.object as usize, PROPS)
    }

    /// Whether a line without a number on a page with AutoSplitKey has a row at or after number 10000 beside it, which no cell
    /// measures. The cell has a row before it (corpus-pr3256:"LT NVU Tests"/AutoSplitKey_LineZero).
    fn first_number_taken(&mut self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        let t = self.table(rec)?;
        let Some((&last, lead)) = t.keys[0].split_last() else {
            return Ok(false);
        };
        let numbers_it = self.declares_auto_split_key(st) && matches!(rec.borrow().fields[last], Value::Integer(0));
        Ok(numbers_it && self.line_follows(rec, lead, last, 9999)?)
    }

    /// A page trigger answered false to the save, which no cell measures: Rec is as before the trigger, and what the page's own
    /// code wrote decides, as without the assumption. Where that inserts, its trigger's false is refused.
    fn save_answered_false(&mut self, st: &St, rec: &Rec, fresh: &[Value], before: RecordState) -> Result<(), Signal> {
        {
            let mut rec = rec.borrow_mut();
            rec.fields = before.fields;
            rec.buffer_assumption = before.buffer_assumption;
        }
        if self.saves_line_page_code_wrote(st, rec, fresh)? {
            return unsupported(
                "OnInsertRecord answered false for the insert of CurrPage.Update of a page variable that never ran (not pinned)",
            );
        }
        Ok(())
    }

    /// The state of Rec before a page trigger that may answer false, with its mark.
    fn before_trigger(rec: &Rec) -> RecordState {
        let rec = rec.borrow();
        let mut before = rec.working_copy();
        before.buffer_assumption = rec.buffer_assumption.clone();
        before
    }

    /// Whether `never_run_update` inserts Rec where what the page's own code wrote decides, as if SetRecord had left Rec alone: on
    /// a page or for a save no cell measures (a save after an inserted line, a first line beside one at or after 10000), and
    /// after SetRecord of another table's record, which BC saves in that other table (not served, al-runner issue 12940).
    /// Nothing written, or a row with that key: no save. A page with AutoSplitKey and a line without a number: the insert, into
    /// the page's table. Anything else is refused.
    fn saves_line_page_code_wrote(&mut self, st: &St, rec: &Rec, fresh: &[Value]) -> Result<bool, Signal> {
        if st.borrow().unopened_fill == UnopenedFill::SavedNew {
            return unsupported(
                "CurrPage.Update(true) or Update() of a page variable that never ran, after an Update that inserted its record \
                 (not pinned)",
            );
        }
        let saved_before = !Self::same_values(&self.page_xrec_fields(st), fresh);
        if saved_before && self.row_exists(rec)? {
            return Ok(false);
        }
        let written = Self::fields_page_code_wrote(&rec.borrow(), fresh);
        if Self::same_values(&written, fresh) {
            return Ok(false);
        }
        let last = self.table(rec)?.keys[0].last().copied();
        let no_number = |fields: &[Value]| last.is_some_and(|k| matches!(fields[k], Value::Integer(0)));
        let (numbers_it, rec_numbered) = (no_number(&written), !no_number(&rec.borrow().fields));
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        probe.borrow_mut().fields = written.into();
        if self.row_exists(&probe)? {
            return Ok(false);
        }
        if !(numbers_it && self.declares_auto_split_key(st)) {
            return unsupported(if st.borrow().unopened_fill == UnopenedFill::OwnTable {
                "CurrPage.Update(true) or Update() of a page variable that never ran, over a new record its code filled, in a shape \
                 the corpus does not pin (no AutoSplitKey or a numbered line, on a page no cell measures)"
            } else {
                "CurrPage.Update(true) or Update() of a page variable that never ran, over a record of another table that its code \
                 changed (BC saves it in the other table)"
            });
        }
        // The number came with the other table's record: BC modifies or inserts that line in the other table.
        Ok(!rec_numbered)
    }

    /// Whether the page declares AutoSplitKey.
    pub(in crate::pages) fn declares_auto_split_key(&self, st: &St) -> bool {
        self.engine.program.objects[st.borrow().object as usize]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("AutoSplitKey") && is_true(v))
    }

    /// The modify of `never_run_update`, of a record read from the database: OnModifyRecord, then the table's OnModify, also with
    /// nothing changed (al-runner issue 12825). Without a change and without either trigger nothing shows that it ran, as in
    /// corpus:"LT BL Unopened CurrPage"/Update_Then_RunModal_Card_HandlerReads (`update-true` = `start end`).
    fn never_run_modify(&mut self, st: &St, rec: &Rec, stored: &[Value], fresh: &[Value]) -> Result<(), Signal> {
        let silent =
            !self.declares_or_ext_declares(st, "onmodifyrecord") && !self.declares_record_trigger(st, &["onmodify"]);
        if silent && Self::same_values(&rec.borrow().fields, stored) {
            return Ok(());
        }
        assume(Assumption::PageVarSetRecordAfterTableview);
        let before = Self::before_trigger(rec);
        if self.page_trigger_answer(st, "onmodifyrecord", vec![])? == Some(false) {
            return self.save_answered_false(st, rec, fresh, before);
        }
        self.ret_used = false;
        self.record_op(RecordOp::Modify, rec, &mut [Value::Boolean(true)])?;
        Ok(())
    }

    /// The insert of `never_run_update`, through OnInsertRecord and the table's OnInsert. With AutoSplitKey a line without a
    /// number is 10000 as the first one, whatever rows the table has, and else the line inserted before it + 10000 (BelowxRec
    /// Yes): TableFilterEnumForms.al:424-426 `[P.OnInsertRecord:10000/1 below=No | T.OnInsert:10000/1]`,
    /// `[P.OnInsertRecord:20000/4 below=Yes | T.OnInsert:20000/4]`. Any other first record keeps its key. Where the cells do not
    /// measure the save (`measured` false, see [`Self::never_run_update`]), so after an inserted line too, nothing else runs
    /// than the pinned shape, with no row after the two, as before.
    fn never_run_insert(&mut self, st: &St, rec: &Rec, fresh: &[Value], measured: bool) -> Result<(), Signal> {
        let refused = || {
            unsupported(
                "CurrPage.Update(true) or Update() of a page variable that never ran, over a new record its code filled, in a shape \
                 the corpus does not pin (no AutoSplitKey, a numbered line, or not after the last line)",
            )
        };
        let split = self.declares_auto_split_key(st);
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
        let floor = if below { after } else { i32::MIN };
        let pinned = numbered_here && !self.line_follows(rec, lead, last, floor)?;
        if !measured && !pinned {
            return refused();
        }
        if !pinned {
            assume(Assumption::PageVarSetRecordAfterTableview);
        }
        let before = Self::before_trigger(rec);
        if numbered_here {
            rec.borrow_mut().fields[last] = Value::Integer(after + 10000);
        }
        if self.page_trigger_answer(st, "oninsertrecord", vec![Value::Boolean(below)])? == Some(false) {
            return self.save_answered_false(st, rec, fresh, before);
        }
        self.ret_used = false;
        self.record_op(RecordOp::Insert, rec, &mut [Value::Boolean(true)])?;
        self.set_xrec(st);
        if !pinned {
            st.borrow_mut().unopened_fill = UnopenedFill::SavedNew;
        }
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
