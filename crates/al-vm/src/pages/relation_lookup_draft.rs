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

use super::relation_lookup_cells::Cell;
use super::relation_lookup_close::RelationClose;
use super::relation_lookup_page::bodies_are;
use super::*;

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
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let Some((_, r)) = page_of(&engine, st)
            .triggers
            .iter()
            .find(|(n, _)| n == "oninsertrecord")
        else {
            return false;
        };
        cell.insert.iter().any(|kind| {
            let table_texts = kind.table_triggers();
            let names: Vec<&str> = table_texts.iter().map(|(n, _)| *n).collect();
            let mut want = vec![(object, *r, kind.text().to_string())];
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

    /// Whether the close of List `st` stores a draft row a relation lookup ran from (the mark is read once).
    pub(super) fn relation_draft_looked_up_at_close(st: &St) -> bool {
        let mut s = st.borrow_mut();
        std::mem::take(&mut s.relation_draft_looked_up) && s.draft
    }

    /// An AL error out of the close that stores such a draft row (OnInsertRecord or the table's OnInsert raised) comes out as
    /// TestWrapped, after a return, OK and Close() (corpus-pr2114:"CEM Lookup Bare Draft Tests"
    /// `ListFieldBareNewRowInsErr_Lookup_Rows3HandlerOkFirstRow_NoError`; "CEM Lookup Matrix Change Tests"
    /// `ListFieldBareNewRow{PageInsertError,TableInsertError}_Lookup_Rows3Handler{Returns,OkFirstRow,Close}_Error`).
    pub(super) fn relation_draft_save_error(looked_up: bool, e: Signal) -> Signal {
        match e {
            Signal::Error(mut x) if looked_up && x.code == "Dialog" => {
                x.code = "TestWrapped".into();
                Signal::Error(x)
            }
            other => other,
        }
    }

    /// An error of the handler after a Cancel whose store of the new row failed (or exited false) is not measured: which of the two
    /// errors the lookup ends with is not pinned. Refused (`lookup_through_page`).
    pub(super) fn relation_refuse_error_after_failed_store(related: &St) -> Result<(), Signal> {
        if related.borrow().relation_draft_error.is_some() {
            return unsupported(
                "an error of the handler after a Cancel whose store of the new row failed (not measured)",
            );
        }
        Ok(())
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
                // OnInsertRecord exited false: nothing is stored and the lookup ends with TestValidation (corpus-pr2114:"CEM Lookup Matrix Change Tests"
                // `ListFieldBareNewRowPageInsertFalse_Lookup_Rows3HandlerCancel_Error`, its text not read).
                Ok(()) if st.borrow().draft => {
                    related.borrow_mut().relation_draft_error =
                        Some(Signal::Error(Box::new(al_builtins::native::unpinned_text_error(
                            "TestValidation",
                            "the text of the error at the Cancel of a new row whose OnInsertRecord exits false",
                        ))));
                    Ok(())
                }
                // An AL error of OnInsertRecord or of the table's OnInsert comes out of the lookup as TestValidation, the draft not
                // stored (corpus-pr2114:"CEM Lookup Bare Draft Tests" `ListFieldBareNewRowInsErr_Lookup_Rows3HandlerCancel_NoError`).
                // The origin List then answers as a page whose save failed: a field read, and a Close that runs no trigger and stores
                // nothing (corpus-pr2114:"CEM Lookup Matrix NewRow Tests" `ListFieldNew{RowPageInsertRaises,RowTableInsertRaises}_
                // Lookup_HandlerCancel_Error` `closeAfter = ok`, `logAfterClose = ` empty, `rowsAfterClose`).
                Err(Signal::Error(mut e)) if e.code == "Dialog" => {
                    st.borrow_mut().close.insert_failed_at_lookup_cancel();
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
