//! An `Error('')` during a `TestPage` `SetValue` (al-runner issue 10010): the page shapes and value types on which the
//! `SetValue` ends quietly. Entries: `Session::empty_control_error_allowed` (the control's own trigger) and
//! `Session::empty_table_error_ends_quietly` (the validation around it).

use super::*;

/// The value types of a field for which the quiet end was measured (assumption `table-validate-empty-error`).
pub(super) fn measured_value_type(v: &Value) -> bool {
    matches!(
        v,
        Value::Boolean(_) | Value::Text(_) | Value::Code(_) | Value::Integer(_) | Value::Decimal(_) | Value::Date(..)
    )
}

impl Session {
    /// An error with an empty text (`Error('')`) out of a card control's own OnValidate ends the SetValue quietly: the
    /// test goes on, the entry does not stay, the last error has the empty text and code NSValidateField:Dialog, and
    /// the rows the trigger wrote stay (corpus:"LT QI EE Tests"/QI_EE_EmptyValidate_NoAsserterror
    /// QI_EE_EmptyValidate_NoAsserterror). The same on a List and a Worksheet page opened on its own, and on a card part
    /// of a card (testpage/Np4EmptyError.al:200 NP4_EE_ControlValidate_List, :224 _Worksheet, :248
    /// _PartOfCard: the control shows the old value and the stored row keeps it). The same on a ListPart inside a Card
    /// or a Document page (corpus PR 896, corpus:"LT NP4 EE Tests" Y9_EE_ControlValidate_ListPartInCard,
    /// Y9_EE_ControlValidate_DocumentLinePart). A list part in another host and another page type with a repeater
    /// are not pinned. An error of Rec.Validate of another field inside the control's own OnValidate is this case too
    /// and carries no mark: BC is quiet on it (corpus PR 2605 TableValidateEmptyErrorCells.al, `*_via_Via_*`).
    pub(super) fn empty_control_error_allowed(&mut self, st: &St) -> Result<(), Signal> {
        let engine = self.engine();
        let own = &engine.object_facts[st.borrow().object as usize].page_type;
        let host = st.borrow().host.as_ref().map(|(h, _)| h.upgrade());
        let pinned_list = match host {
            None => matches!(own, Some(al_ir::PageType::List | al_ir::PageType::Worksheet)),
            Some(Some(h)) => {
                matches!(own, Some(al_ir::PageType::Other(o)) if o == "listpart")
                    && matches!(
                        engine.object_facts[h.borrow().object as usize].page_type,
                        Some(al_ir::PageType::Card | al_ir::PageType::Document)
                    )
            }
            Some(None) => false,
        };
        if self.is_list(st) && !pinned_list {
            return unsupported(
                "an error with an empty text out of a list control's OnValidate (what the test client does with it is not pinned)",
            );
        }
        Ok(())
    }

    /// Whether an `Error('')` of a `SetValue` on a control bound to a field of `Rec`, raised outside the control's own
    /// trigger, ends the `SetValue` quietly. `measured_raiser`: the validation raised it (the table, a validate event
    /// subscriber, a page extension trigger) and the value's type is a measured one (`measured_value_type`).
    ///
    /// Out of the table field's OnValidate of a control bound to a field of Rec, on a control without its own OnValidate,
    /// it ends the SetValue quietly as well, on a List and a Card, directly and after a Confirm answered No: the test goes
    /// on, the last error has the empty text and code NSValidateField:Dialog, the control shows the old value and the
    /// stored row keeps it (corpus:"LT QI EE Tests"/QZ_EE_TableValidate_ConfirmNo_List_NoAsserterror, corpus:"LT QI EE Tests"/QZ_EE_TableValidate_ConfirmNo_List_Asserterror _Asserterror,
    /// corpus:"LT QI EE Tests"/QZ_EE_TableValidate_Direct_List_NoAsserterror _Direct_List_NoAsserterror, corpus:"LT QI EE Tests"/QZ_EE_TableValidate_Direct_Card_NoAsserterror _Direct_Card_NoAsserterror). The same on a ListPart inside a Card, where a
    /// later edit of the control is stored (corpus:"LT Y13 PV Tests"/Y13_PV_TableValidateEmptyError_ListPartInCard, corpus master).
    /// The other shapes of such an error (table trigger, validate event subscriber of the table or the page, extension
    /// trigger): with a
    /// control OnValidate, and on a Worksheet, a Document, a ListPart in a Document and a CardPart in a Card
    /// (assumption `table-validate-empty-error`). Not served: a Document or CardPart row that New() started and no key was
    /// typed on. BC has inserted it before the validation and the runner has not (al-runner issue 11425).
    pub(super) fn empty_table_error_ends_quietly(
        &mut self,
        st: &St,
        own_onvalidate: bool,
        measured_raiser: bool,
        stored_before: Result<Option<Vec<Value>>, Signal>,
    ) -> Result<bool, Signal> {
        let engine = self.engine();
        let page_type = |s: &St| engine.object_facts[s.borrow().object as usize].page_type.clone();
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let own = page_type(st);
        let part = |kind: &str| matches!(&own, Some(al_ir::PageType::Other(o)) if o == kind);
        let pinned_shape = match &host {
            None => matches!(own, Some(al_ir::PageType::List | al_ir::PageType::Card)),
            Some(h) => h.borrow().host.is_none() && part("listpart") && page_type(h) == Some(al_ir::PageType::Card),
        };
        if pinned_shape && !own_onvalidate {
            return Ok(true);
        }
        let measured_shape = match &host {
            None => matches!(
                own,
                Some(
                    al_ir::PageType::List
                        | al_ir::PageType::Card
                        | al_ir::PageType::Worksheet
                        | al_ir::PageType::Document
                )
            ),
            Some(h) if h.borrow().host.is_none() => match page_type(h) {
                Some(al_ir::PageType::Card) => part("listpart") || part("cardpart"),
                Some(al_ir::PageType::Document) => part("listpart"),
                _ => false,
            },
            Some(_) => false,
        };
        if !(measured_raiser && measured_shape) {
            return Ok(false);
        }
        let inserts_at_new = matches!(own, Some(al_ir::PageType::Document)) || part("cardpart");
        let unsaved_new = inserts_at_new && {
            let s = st.borrow();
            s.draft && s.draft_from_new
        };
        if unsaved_new && !self.key_typed_since_draft_start(st)? {
            return Ok(false);
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TableValidateEmptyError);
        self.note_row_written_under_page(st, stored_before?)?;
        Ok(true)
    }

    /// The stored image of the page's current row before a validation, for `note_row_written_under_page`; the page's own
    /// buffer is no substitute, it holds the edits the page has not saved. None where the next save of a row the
    /// validation wrote is not refused: a top-level List's control with its own OnValidate, where BC saves over the write
    /// (corpus PR 2605, cell `List_SelfModOwn_Stored`). The read is not one AL code makes and is not counted.
    pub(super) fn stored_before_validation(
        &mut self,
        st: &St,
        own_onvalidate: bool,
    ) -> Result<Option<Vec<Value>>, Signal> {
        let top_list = st.borrow().host.is_none()
            && matches!(
                self.engine.object_facts[st.borrow().object as usize].page_type,
                Some(al_ir::PageType::List)
            );
        if (own_onvalidate && top_list) || !self.has_source(st) {
            return Ok(None);
        }
        self.stored_image(st)
    }

    fn stored_image(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let pk = table.primary_key(&rec.borrow().fields);
        let cx = self.cx_for(&rec, &table)?;
        (self.store_for(&rec)?.get(&cx, &table, &pk)).map_err(|e| Signal::unsupported(format!("{e}")))
    }

    /// The page has read the current row from the store, so a validation's write is no longer under it
    /// (`note_row_written_under_page`), nor a row its insert trigger found stored (`PageState::stored_before_insert`).
    pub(super) fn drop_row_written_under_page(st: &St) {
        let mut s = st.borrow_mut();
        s.row_written_under_page = None;
        s.stored_before_insert.clear();
    }

    /// Notes a current row that the validation wrote (`Rec.Modify`) before its `Error('')`. The stored row keeps the write
    /// and the page holds the row as before, so BC refuses the page's next save of it, "... some information on the page is
    /// not up-to-date" (probe cells `*_tab_Flag_mod_Stored_Edit`, which save again after the error, run on a local BC for
    /// corpus PR 2605). Where and with which error code BC raises it is not measured, so that save is refused
    /// (`save_row_outcome`).
    fn note_row_written_under_page(&mut self, st: &St, stored_before: Option<Vec<Value>>) -> Result<(), Signal> {
        let Some(before) = stored_before else {
            return Ok(());
        };
        if self
            .stored_image(st)?
            .is_some_and(|row| !Self::same_stored_images(&row, &before))
        {
            let rec = self.page_rec(st);
            st.borrow_mut().row_written_under_page = Some(self.row_key(&rec)?);
        }
        Ok(())
    }
}
