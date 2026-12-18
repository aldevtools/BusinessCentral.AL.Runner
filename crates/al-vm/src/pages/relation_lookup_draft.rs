//! A TableRelation lookup from the new row of a List (assumption relation-lookup-close-list: corpus PR 2059,
//! CemLookupTests.al `ListFieldNewRow_*`; corpus PR 2114, CemLookupBarePageTests.al `ListFieldBareNewRow_*`; the rows of
//! `relation_lookup_cells.rs` with `draft`). The control's key was typed with SetValue and the row is not stored: a confirmed
//! pick goes into the draft row and stores nothing, so the stored rows stay as they were and the field shows the value
//! (`value=N1 ... (1 rows)`); the page stores the row when the List closes, with the value
//! (`I-listy  N1; Q-listy OK; C-listy;`). A Cancel in the handler stores the row, blank, when the lookup page is asked to close
//! (`value= | I-listy  ; | Y1=start Y9= (2 rows)`; on the plain page `I-list ; T-ins R9 ; Q-codes LookupOK;`). Returns and Close()
//! leave the draft as it was (corpus-pr2114:"CEM Lookup Bare Draft Tests" `ListFieldNewRowEnd_*`).
//! Owner of: the entry fact of a new row (`relation_new_row_typed`), the origin's OnInsertRecord and table triggers the cells ran
//! (`OriginInsert`, `relation_draft_origin_code_is`), the write into the draft (`relation_pick_into_draft`), the store at Cancel
//! (`relation_cancel_stores_draft`) and the error codes of the two stores (`relation_draft_save_error`). The close action, the
//! write-back of an existing row and the errors are `relation_lookup_close.rs`.

use super::relation_lookup_cells::{Cell, CodePage, GO1, PO};
use super::relation_lookup_close::RelationClose;
use super::relation_lookup_page::bodies_are;
use super::state::FailedStore;
use super::*;
use al_builtins::page_op::PageMethod;

/// The OnInsertRecord of the List a new row's lookup starts from, as the cells ran it: the Cancel stores the row inside the lookup,
/// so its body and its table's OnInsert run there (corpus-pr2114:"CEM Lookup Bare Draft Tests" `ListFieldBareNewRowInsErr_*`,
/// `ListFieldBareNewRowInsSet_*`, `ListFieldNewRowEnd_Lookup_HandlerCancel_Closed`; fixtures CemFixtures.al "CEM List", "CEM Row",
/// CemLookupBarePageTests.al "CEM List Y", "CEM List Y E", "CEM List Y S", "CEM Row Y").
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum OriginInsert {
    /// "CEM List": logs the name; its table "CEM Row" logs in OnInsert and OnModify.
    Log,
    /// "CEM List Y" and "CEM List Y E" (the log codeunit raises): logs name and Ref; its table has no trigger.
    LogRef,
    /// "CEM List Y S": logs name and Ref, then sets the field Name; its table has no trigger.
    SetsName,
    /// "CEM List Y T": logs name and Ref, then by the kind a SingleInstance switch codeunit holds sets the field Name or exits false;
    /// its table's OnInsert logs and by the same kind raises an error or sets Name (corpus-pr2114:"CEM Lookup Matrix Change Tests"
    /// `ListFieldBareNewRow{None,PageInsertError,PageInsertSetsName,PageInsertFalse,TableInsertError,TableInsertSetsName}_*`).
    Switch,
}

impl OriginInsert {
    /// The triggers of the origin's table and their texts: "CEM Row" logs in OnInsert and OnModify (CemFixtures.al), "CEM Row Y" has
    /// none.
    fn table_triggers(self) -> &'static [(&'static str, &'static str)] {
        match self {
            OriginInsert::Log => &[
                (
                    "oninsert",
                    "var «V»: Codeunit \"«L»\"; begin «V».Add(((('T-ins ' + Rec.\"Code\") + ' ') + Rec.\"Name\")); if (Rec.\"Name\" = 'FAILINS') then begin Error('CEM table insert refused'); end; end",
                ),
                (
                    "onmodify",
                    "var «V»: Codeunit \"«L»\"; begin «V».Add(((('T-mod ' + Rec.\"Code\") + ' ') + Rec.\"Name\")); if (Rec.\"Name\" = 'FAILMOD') then begin Error('CEM table modify refused'); end; end",
                ),
            ],
            OriginInsert::LogRef | OriginInsert::SetsName => &[],
            OriginInsert::Switch => &[(
                "oninsert",
                "var «V»: Codeunit \"«L»\"; «X»: Codeunit \"CEM Draft Switch\"; begin «V».Add(((((('T-insyT ' + Rec.\"Code\") + ' ') + Rec.\"Name\") + ' ') + Rec.\"Ref\")); case «X».Kind() of 'err': begin Error('CEM table insert refused'); end; 'set': begin Rec.\"Name\" := 'set-by-table-insert'; end; end; end",
            )],
        }
    }

    /// The text of the OnInsertRecord body (`routine_text`, name slots as `Names`).
    fn text(self) -> &'static str {
        match self {
            OriginInsert::Log => "begin «V».InsRec('«a»', Rec.\"Name\"); exit(true); end",
            OriginInsert::LogRef => "begin «V».InsRec('«a»', ((Rec.\"Name\" + ' ') + Rec.\"Ref\")); exit(true); end",
            OriginInsert::Switch => {
                "begin «V».InsRec('«a»', ((Rec.\"Name\" + ' ') + Rec.\"Ref\")); case «X».Kind() of 'lset': begin Rec.\"Name\" := 'set-by-page-insert'; end; 'false': begin exit(false); end; end; exit(true); end"
            }
            OriginInsert::SetsName => {
                "begin «V».InsRec('«a»', ((Rec.\"Name\" + ' ') + Rec.\"Ref\")); Rec.\"Name\" := 'set-by-insert'; exit(true); end"
            }
        }
    }
}

impl Session {
    /// Whether `st`, the List the lookup starts from, stands on a new row whose key was typed and that is not stored, with no
    /// stored row of that key: the state every cell with `draft` measured (`List.New(); List."Code".SetValue('Y9');
    /// List.Ref.Lookup()`). A new row of another state (key untyped, key of a stored row, on another page) keeps the earlier path.
    pub(super) fn relation_new_row_typed(&mut self, st: &St) -> Result<bool, Signal> {
        let new_row = {
            let s = st.borrow();
            s.draft && !s.draft_stored && s.dirty && s.cursor == Cursor::NewLine && s.host.is_none()
        };
        if !new_row || !self.key_typed_since_draft_start(st)? {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        Ok(self.stored_row(&rec)?.is_none())
    }

    /// Whether the origin List `st`'s OnInsertRecord reads as one the row's cell measured (`Cell::insert`), and its table `table`
    /// has the triggers that go with it, each as the fixtures write it, calling the log codeunit as theirs do.
    pub(super) fn relation_draft_origin_code_is(&self, st: &St, table: usize, cell: &Cell) -> bool {
        Self::relation_draft_origin_kind(self, st, table, cell).is_some()
    }

    /// The kind of `cell.insert` the origin List `st` is (`relation_draft_origin_code_is`).
    pub(super) fn relation_draft_origin_kind(&self, st: &St, table: usize, cell: &Cell) -> Option<OriginInsert> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let (_, r) = *page_of(&engine, st)
            .triggers
            .iter()
            .find(|(n, _)| n == "oninsertrecord")?;
        cell.insert.iter().copied().find(|kind| {
            let table_texts = kind.table_triggers();
            let names: Vec<&str> = table_texts.iter().map(|(n, _)| *n).collect();
            let mut want = vec![(object, r, kind.text().to_string())];
            for (name, text) in table_texts {
                let at = engine.program.objects[table]
                    .routines
                    .iter()
                    .position(|x| x.name.eq_ignore_ascii_case(name));
                match at {
                    Some(at) => want.push((table, at, text.to_string())),
                    None => return false,
                }
            }
            self.table_code_is(table, &names) && bodies_are(&engine, &want)
        })
    }

    /// The confirmed `value` into the draft row of control `idx`, with no validation, no insert and no trigger (the control has
    /// none: `relation_origin`). `false` when the value is of another type than the control's field: the caller writes it as
    /// before (the cells have Code fields of one length).
    pub(super) fn relation_pick_into_draft(&mut self, st: &St, idx: usize, source: &RtType, value: Value) -> bool {
        let engine = self.engine();
        let ir::Binding::Field(pos) = page_of(&engine, st).controls[idx].binding else {
            return false;
        };
        if self.control_field(st, idx).is_none_or(|f| f.ty != *source) {
            return false;
        }
        self.page_rec(st).borrow_mut().fields[pos] = value;
        true
    }

    /// The origin List of a lookup page `related` that has a cell of a new row (`Cell::draft`).
    fn relation_draft_owner(related: &St) -> Option<St> {
        let r = related.borrow();
        r.relation_cell
            .is_some_and(|c| c.draft)
            .then(|| r.relation_draft_owner.clone())
            .flatten()
    }

    /// Notes on the origin List `st` that a lookup in a mode of its cell ran from its new row (every such mode: a return, OK and
    /// Close() too): the page stores the draft row when it closes.
    pub(super) fn relation_note_draft_lookup(related: &St) {
        if let Some(st) = Self::relation_draft_owner(related).filter(|_| Self::pinned_origin(related).is_some()) {
            st.borrow_mut().relation_draft_looked_up = true;
        }
    }

    /// Notes on the origin List of a lookup `related` from a new row that it had a handler error, a veto or an error out of its
    /// close (a mark of its own, read once by `relation_draft_extra_at_close`). After a Cancel whose store failed, any of these
    /// refuses (a raising store is served in the four single-step modes only).
    pub(super) fn relation_note_draft_extra(related: &St, returned: bool) -> Result<(), Signal> {
        let Some(st) = Self::relation_draft_owner(related) else {
            return Ok(());
        };
        let extra = !returned || {
            let r = related.borrow();
            r.relation_vetoed || r.close.refused_or_handled()
        };
        if extra {
            st.borrow_mut().relation_draft_extra = true;
            if related.borrow().relation_draft_error.is_some() {
                return unsupported(
                    "a handler error, a veto or an error of the close after a Cancel whose store of the new row failed (raising store, not measured)",
                );
            }
        }
        Ok(())
    }

    /// The marks `(looked_up, extra)` the close of List `st` reads once (`relation_draft_looked_up_at_close` and the mark of
    /// `relation_note_draft_extra`).
    pub(super) fn relation_draft_marks_at_close(st: &St) -> (bool, bool) {
        let extra = {
            let mut s = st.borrow_mut();
            std::mem::take(&mut s.relation_draft_extra) && s.draft
        };
        (Self::relation_draft_looked_up_at_close(st), extra)
    }

    /// Whether the close of List `st` stores a draft row a relation lookup ran from (the mark is read once).
    pub(super) fn relation_draft_looked_up_at_close(st: &St) -> bool {
        let mut s = st.borrow_mut();
        std::mem::take(&mut s.relation_draft_looked_up) && s.draft
    }

    /// An AL error out of the close that stores such a draft row (OnInsertRecord or the table's OnInsert raised) comes out as
    /// TestWrapped, after a return, OK and Close() (corpus-pr2114:"CEM Lookup Bare Draft Tests"
    /// `ListFieldBareNewRowInsErr_Lookup_Rows3HandlerOkFirstRow_NoError`; "CEM Lookup Matrix Change Tests"
    /// `ListFieldBareNewRow{PageInsertError,TableInsertError}_Lookup_Rows3Handler{Returns,OkFirstRow,Close}_Error`).
    ///
    /// A store that raises after a lookup with a handler error, a veto or an error out of its close (`extra`) is refused: the cells
    /// measure a raising store after a return, OK, Cancel and Close() only (`relation_draft_extra`).
    pub(super) fn relation_draft_save_error((looked_up, extra): (bool, bool), e: Signal) -> Signal {
        match e {
            Signal::Error(x) if extra && x.code == "Dialog" => unsupported::<()>(
                "a store of a new row that raises, after a lookup with a handler error, a veto or an error of the close (not measured)",
            )
            .unwrap_err(),
            Signal::Error(mut x) if looked_up && x.code == "Dialog" => {
                x.code = "TestWrapped".into();
                Signal::Error(x)
            }
            other => other,
        }
    }

    /// What a List answers after the store of its new row failed inside a lookup's Cancel (`relation_failed_store`, readers: this
    /// fn by `test_control_op` and `test_page_op`, `close_after_failed_lookup_store`, `closes_at_test_end`): the cells read the
    /// field and close the List (plain origin) only, so every other call is refused.
    pub(super) fn refuse_after_failed_lookup_store(
        &self,
        st: &St,
        method: PageMethod,
        control: Option<usize>,
    ) -> Result<(), Signal> {
        let read_ok = match st.borrow().relation_failed_store {
            None => return Ok(()),
            Some(FailedStore::Silent { field, also }) => {
                method == PageMethod::Value && control.is_some() && (control == Some(field) || control == also)
            }
            Some(FailedStore::Other { field, also }) => {
                method == PageMethod::Value && control.is_some() && (control == Some(field) || control == also)
            }
        };
        if read_ok {
            return Ok(());
        }
        unsupported(format!(
            "TestPage.{method} on a List after a failed write of a lookup (only the read of the lookup's field is measured)"
        ))
    }

    /// The answer of `test_page_op` on a List whose store failed at a lookup's Cancel: `Close()` by `close_after_failed_lookup_store`,
    /// every other call but the field read refused. `None`: no such state.
    pub(super) fn answer_after_failed_lookup_store(
        &mut self,
        st: &St,
        name: PageMethod,
    ) -> Result<Option<Value>, Signal> {
        if name == PageMethod::Close {
            return self.close_after_failed_lookup_store(st).transpose();
        }
        self.refuse_after_failed_lookup_store(st, name, None)?;
        Ok(None)
    }

    /// `TestPage.Close()` of a List whose store failed at a lookup's Cancel: the plain origin closes with no trigger and no store
    /// (corpus-pr2114:"CEM Lookup Matrix NewRow Tests" `closeAfter = ok`, `logAfterClose` empty); another origin is refused. `None`:
    /// no such state.
    pub(super) fn close_after_failed_lookup_store(&mut self, st: &St) -> Option<Result<Value, Signal>> {
        let kind = st.borrow().relation_failed_store?;
        match kind {
            FailedStore::Other { .. } => Some(unsupported(
                "TestPage.Close() of a List after a failed write of a lookup (not measured on this origin)",
            )),
            FailedStore::Silent { .. } => {
                Self::clear_failed_store(st);
                self.mark_closed(st);
                Some(Ok(Value::Null))
            }
        }
    }

    /// The failed store is over: the page closes with nothing left to store.
    fn clear_failed_store(st: &St) {
        let mut s = st.borrow_mut();
        s.relation_failed_store = None;
        s.dirty = false;
        s.draft = false;
    }

    /// A List left open at the end of the test after a failed write of a lookup (`FailedStore`): `Silent` runs nothing, so the
    /// page is skipped (`Some(false)`); another is refused. `None`: no such state.
    pub(super) fn failed_lookup_store_at_test_end(st: &St) -> Result<Option<bool>, Signal> {
        let kind = st.borrow().relation_failed_store;
        match kind {
            None => Ok(None),
            Some(FailedStore::Silent { .. }) => Ok(Some(false)),
            Some(FailedStore::Other { .. }) => unsupported(
                "a List left open at the end of the test after a failed write of a lookup (not measured on this origin)",
            ),
        }
    }

    /// The kind of raised store of the origin List `st` of lookup `related`: the plain page's origin and the switched bare origin
    /// (`OriginInsert::Switch`) are the measured ones, a field read of the lookup's field, a `Close()` that runs nothing and a test
    /// end that runs nothing; another origin is `Other`.
    fn relation_failed_store_kind(&mut self, st: &St, related: &St) -> FailedStore {
        let (Some(cell), Some(field)) = (related.borrow().relation_cell, related.borrow().relation_draft_field) else {
            return FailedStore::Other {
                field: usize::MAX,
                also: None,
            };
        };
        let Ok(rec_table) = self.table(&self.page_rec(st)) else {
            return FailedStore::Other {
                field: usize::MAX,
                also: None,
            };
        };
        let switched =
            self.relation_draft_origin_kind(st, rec_table.object as usize, cell) == Some(OriginInsert::Switch);
        // The second read the cells measure is the control bound to the table field `Name`, with no trigger of its own, of an
        // extension or on the field (corpus-pr2114:"CEM Lookup Bare Draft Tests" `ListFieldBareNewRowInsErr_Lookup_Rows3HandlerCancel_NoError`).
        let engine = self.engine();
        let name = page_of(&engine, st).controls.iter().enumerate().position(|(i, c)| {
            c.triggers.is_empty()
                && c.ext_triggers.is_empty()
                && self.control_field(st, i).is_some_and(|f| {
                    f.name.eq_ignore_ascii_case("Name")
                        && f.on_validate.is_none()
                        && f.ext_before_validate.is_empty()
                        && f.ext_after_validate.is_empty()
                })
        });
        match cell.page {
            CodePage::Plain => FailedStore::Silent { field, also: None },
            CodePage::Bare if switched => FailedStore::Silent { field, also: name },
            CodePage::Bare => FailedStore::Other { field, also: name },
            _ => FailedStore::Other { field, also: None },
        }
    }

    /// The pick of a lookup from a List failed with TestValidation: the origin List then runs nothing at its `Close()` when it is
    /// the measured failure: the handler's GoToKey to C2 and OK (`GO1`) from a blank field of the plain page over OpenEdit or
    /// OpenView, C2 gone from the table when OK was invoked, deleted before the GoToKey, between it and the OK, or before a second
    /// GoToKey to it (corpus-pr2114:"CEM Lookup Matrix Edge Tests" `ListField*_Lookup_Rows*HandlerC2DeletedBeforeGoToKey_Ok_Error`
    /// `logAfterClose` empty; "CEM Lookup Matrix Read Tests" `*DeleteC2GoToC2ReadDescription_Ok_Error`, `*GoToC2DeleteC2_Ok_Error`,
    /// `*GoToC2DeleteC2GoToC2Again_Ok_Error`), or the pair of a missing key (C9) and then C2 with C2 deleted before the first call and OK
    /// (`PO`, `relation_miss_then_c2`: corpus-pr2114:"CEM Lookup Read Matrix Tests" `*MissThenGoToC2DeletedC2_Ok_NoError`); any other
    /// failed pick keeps the path the runner had.
    pub(super) fn relation_note_failed_pick(&mut self, st: &St, related: &St, idx: usize, e: &Signal) {
        let Signal::Error(x) = e else { return };
        let Some(cell) = related
            .borrow()
            .relation_cell
            .filter(|c| !c.draft && x.code == "TestValidation")
        else {
            return;
        };
        let gone = {
            let picked = self.page_rec(related);
            self.stored_row(&picked).is_ok_and(|r| r.is_none())
        };
        // The calls were a GoToKey to C2 (`GO1`), or a missing key (C9) and then C2, in that order (`PO`, :1830 of
        // corpus-pr2114:"CEM Lookup Read Matrix Tests" `ListField_Lookup_Rows2HandlerMissThenGoToC2DeletedC2_Ok_NoError`). Any other order is no cell.
        let went_ok = matches!(Self::served_mode(related), Some((_, Some((_, mode)))) if mode == GO1 || (mode == PO && Self::relation_miss_then_c2(related)));
        let gone_at_ok = !related.borrow().relation_pick_present;
        if cell.is_plain_blank_view() && went_ok && gone && gone_at_ok {
            st.borrow_mut().relation_failed_store = Some(FailedStore::Silent { field: idx, also: None });
        }
    }

    /// A Cancel the handler invoked on the lookup page of a new row stores the row, with the field blank, when the page is asked to
    /// close: before OnQueryClosePage of the lookup page, inside the lookup (corpus-pr2114:"CEM Lookup Bare Tests"
    /// `ListFieldBareNewRow_Lookup_Rows3HandlerCancel_NoError` `value= | I-listy  ; | Y1=start Y9= (2 rows)`; "CEM Lookup Bare Draft
    /// Tests" `ListFieldNewRowEnd_Lookup_HandlerCancel_Closed` `I-list ; T-ins R9 ; Q-codes LookupOK; C-codes;`).
    pub(super) fn relation_cancel_stores_draft(&mut self, related: &St) -> Result<(), Signal> {
        let owner = Self::relation_draft_owner(related)
            .filter(|_| related.borrow().relation_close == Some(RelationClose::Cancel));
        match owner {
            Some(st) if Self::pinned_origin(related).is_some() => match self.save_row(&st) {
                // OnInsertRecord exited false: the corpus measures the lookup ending with TestValidation
                // (corpus-pr2114:"CEM Lookup Matrix Change Tests" `ListFieldBareNewRowPageInsertFalse_Lookup_Rows3HandlerCancel_Error`),
                // but not what the origin List does afterwards (close, test end): the whole shape is refused.
                Ok(()) if st.borrow().draft => unsupported(
                    "a Cancel of a lookup from a new row whose OnInsertRecord exits false (the List after it is not served)",
                ),
                // An AL error of OnInsertRecord or of the table's OnInsert comes out of the lookup as TestValidation, the draft not
                // stored (corpus-pr2114:"CEM Lookup Bare Draft Tests" `ListFieldBareNewRowInsErr_Lookup_Rows3HandlerCancel_NoError`).
                // The origin List then has a state of its own (`relation_failed_store`): a field read, and on the plain origin a Close
                // that runs no trigger and stores nothing (corpus-pr2114:"CEM Lookup Matrix NewRow Tests"
                // `ListFieldNew{RowPageInsertRaises,RowTableInsertRaises}_Lookup_HandlerCancel_Error` `closeAfter = ok`).
                Err(Signal::Error(mut e)) if e.code == "Dialog" => {
                    let kind = self.relation_failed_store_kind(&st, related);
                    st.borrow_mut().relation_failed_store = Some(kind);
                    e.code = "TestValidation".into();
                    related.borrow_mut().relation_draft_error = Some(Signal::Error(e));
                    Ok(())
                }
                other => other,
            },
            _ => Ok(()),
        }
    }
}
