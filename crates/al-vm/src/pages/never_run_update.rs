//! `CurrPage.Update` and `SaveRecord` of a Page variable the client does not show (never ran, or its modal page closed): they do
//! nothing (see the arm in `pageops.rs` that calls [`Session::never_run_update`] for the pins), except that `Update(true)` and
//! `Update()` of a page that never ran save a Rec that holds values: a record read from the database is modified, any other is
//! inserted.

use super::open::unopened_row::{Unopened, UnopenedFill, UnopenedSave};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageOp;
use al_builtins::record_op::RecordOp;

/// What a saving Update does to Rec.
enum Save {
    /// The record was read from the database; its stored row.
    Modify(Vec<Value>),
    Insert,
}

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
            match self.unopened_update_save(st, &rec, &fresh)? {
                Some(Save::Modify(stored)) => {
                    st.borrow_mut().unopened.saved = UnopenedSave::Modified;
                    self.never_run_modify(st, &rec, &stored)?;
                }
                Some(Save::Insert) => self.never_run_insert(st, &rec, &fresh, true)?,
                None => {
                    if self.saves_line_page_code_wrote(st, &rec, &fresh)? {
                        if st.borrow().unopened.fill == UnopenedFill::OtherTable {
                            assume(Assumption::PageVarSetRecordAfterTableview);
                        }
                        self.never_run_insert(st, &rec, &fresh, false)?;
                    }
                }
            }
        }
        Ok(Value::Null)
    }

    /// The save the cells measured for Rec, `None` where none did. Whether the record was read from the database decides, not
    /// whether its row exists: a record that only has the key of a stored row is inserted, and the insert raises (al-runner
    /// issue 12825).
    fn unopened_update_save(&mut self, st: &St, rec: &Rec, fresh: &[Value]) -> Result<Option<Save>, Signal> {
        let Unopened { fill, saved } = st.borrow().unopened;
        let measured = fill == UnopenedFill::OwnTable
            && saved != UnopenedSave::Inserted
            && self.saving_update_measured(st, rec)
            && Self::same_values(&self.page_xrec_fields(st), fresh)
            && !self.first_number_taken(st, rec)?;
        if !measured {
            return Ok(None);
        }
        let save = match self.held_id(rec)? {
            None => Some(Save::Insert),
            Some(id) => match self.stored_row_of(rec, id)? {
                Some(stored) => Some(Save::Modify(stored)),
                // The page's table is temporary and the record came from the database, where its row still is
                // (corpus-pr3256:"LT NVU Tests"/TempPage_StoredRow). Any other record without its row is unmeasured.
                None => self.given_row_still_stored(st, rec, id)?.then_some(Save::Insert),
            },
        };
        let trigger = match save {
            Some(Save::Modify(_)) => "onmodifyrecord",
            // No cell inserts after an Update that modified.
            Some(Save::Insert) if saved == UnopenedSave::None => "oninsertrecord",
            _ => return Ok(None),
        };
        Ok(save.filter(|_| self.save_trigger_answers_true(st, trigger)))
    }

    /// The SystemId of the row `rec` was read from or written to, `None` for a record that never held one.
    fn held_id(&self, rec: &Rec) -> Result<Option<[u8; 16]>, Signal> {
        let held = crate::version_entry::held_row(&*self.table(rec)?, &rec.borrow().fields);
        Ok(held.map(|(_, id)| id))
    }

    /// The stored row with `rec`'s primary key, when it is the row `id`: not after the row was deleted or the key changed.
    fn stored_row_of(&mut self, rec: &Rec, id: [u8; 16]) -> Result<Option<Vec<Value>>, Signal> {
        let table = self.table(rec)?;
        let stored = self.stored_row(rec)?;
        Ok(stored.filter(|row| crate::version_entry::system_id_of(&table, row) == Some(id)))
    }

    /// Whether Rec is temporary, SetRecord gave it a record of the database, and the row `id` still has Rec's key there.
    fn given_row_still_stored(&mut self, st: &St, rec: &Rec, id: [u8; 16]) -> Result<bool, Signal> {
        let Some(given) = st.borrow().set_record.clone() else {
            return Ok(false);
        };
        if !rec.borrow().temporary || given.borrow().temporary || given.borrow().table != rec.borrow().table {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(given.borrow().working_copy()));
        probe.borrow_mut().fields = rec.borrow().fields.clone();
        Ok(self.stored_row_of(&probe, id)?.is_some())
    }

    /// Whether nothing can answer false to the save: the page's own trigger `name` is absent, has no `exit` with a value, or has
    /// `exit(true)` as its last statement and no other exit; no page extension declares it and nothing subscribes to its event.
    /// The cells end both triggers with `exit(true)`, and none answers false.
    fn save_trigger_answers_true(&self, st: &St, name: &str) -> bool {
        use al_ir::{Const, Expr, Stmt};
        let object = st.borrow().object as usize;
        let page = page_of(&self.engine, st);
        if page.ext_triggers.iter().any(|(n, _, _)| n == name)
            || self.engine.events.is_subscribed(object, &format!("{name}event"))
        {
            return false;
        }
        let Some(&(_, routine)) = page.triggers.iter().find(|(n, _)| n == name) else {
            return true;
        };
        if self.engine.program.objects[object].routines[routine]
            .ret_local
            .is_some()
        {
            return false;
        }
        let mut body = super::pinned_shape::code_stmts(&self.engine.program, object, routine);
        // The lowering ends a trigger with a return value by an `exit` of its default, unreachable after an `exit`.
        if let [.., Stmt::Exit(Some(_)), Stmt::Exit(Some(_))] = body.as_slice() {
            body.pop();
        }
        if let Some(Stmt::Exit(Some(answer))) = body.last() {
            if !matches!(answer.unconverted(), Expr::Const(Const::Boolean(true))) {
                return false;
            }
            body.pop();
        }
        !body.into_iter().any(|s| super::has_exit(std::slice::from_ref(s)))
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

    /// Whether the line on a page with AutoSplitKey is one no cell measures. No line, numbered or not, of a page whose last key
    /// field has another type than Integer is saved as SetRecord gave it. Of Integer lines, only one without a number that has a
    /// row at or after 10000 beside it is not: the cell has a row before it (corpus-pr3256:"LT NVU Tests"/AutoSplitKey_LineZero).
    fn first_number_taken(&mut self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        let t = self.table(rec)?;
        let Some((&last, lead)) = t.keys[0].split_last() else {
            return Ok(false);
        };
        if !self.declares_auto_split_key(st) {
            return Ok(false);
        }
        let number = rec.borrow().fields[last].clone();
        match number {
            Value::Integer(0) => self.line_follows(rec, lead, last, 9999),
            Value::Integer(_) => Ok(false),
            _ => Ok(true),
        }
    }

    /// Whether `never_run_update` inserts Rec where what the page's own code wrote decides, as if SetRecord had left Rec alone: on
    /// a page or for a save no cell measures (a save after an inserted line, a first line beside one at or after 10000), and
    /// after SetRecord of another table's record, which BC saves in that other table (not served, al-runner issue 12940).
    /// Nothing written, or a row with that key: no save. A page with AutoSplitKey and a line without a number: the insert, into
    /// the page's table. Anything else is refused.
    fn saves_line_page_code_wrote(&mut self, st: &St, rec: &Rec, fresh: &[Value]) -> Result<bool, Signal> {
        if st.borrow().unopened.saved == UnopenedSave::Inserted {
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
            return unsupported(if st.borrow().unopened.fill == UnopenedFill::OwnTable {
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
    fn never_run_modify(&mut self, st: &St, rec: &Rec, stored: &[Value]) -> Result<(), Signal> {
        let silent =
            !self.declares_or_ext_declares(st, "onmodifyrecord") && !self.declares_record_trigger(st, &["onmodify"]);
        if silent && Self::same_values(&rec.borrow().fields, stored) {
            return Ok(());
        }
        assume(Assumption::PageVarSetRecordAfterTableview);
        self.page_trigger_answer(st, "onmodifyrecord", vec![])?;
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
        // Only the pin's later line shows xRec after the insert (its BelowxRec).
        if pinned {
            self.set_xrec(st);
        } else {
            st.borrow_mut().unopened.saved = UnopenedSave::Inserted;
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
