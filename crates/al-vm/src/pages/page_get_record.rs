//! `Page.GetRecord`. After a cancelled lookup whose row had left the view it hands back the noted record, under the mark of
//! `records/handed_back.rs` (`modal_answer.rs` `note_left_record`).
//!
//! The case after a TestPage handler cancelled a lookup list that showed no row of a table that has rows: the record
//! holds the values the page's view filters its primary key fields to (corpus:"LT Y68 Pg Tests"/Q3_TestPageHandler_Cancel_NoRow_NonEditableList
//! Q3_TestPageHandler_Cancel_NoRow_NonEditableList: `SetRange("No.", 'ZZ')` gives `no=[ZZ] name=[] rank=0`, corpus master
//! 0d01b0cc). A filter on another field is not carried (corpus:"LT P129 Page Misc"/TV_GetRecord_AfterLookupCancel_FilteredToNoRow
//! TV_GetRecord_AfterLookupCancel_FilteredToNoRow, a filter on Grp gives `grp=`). A Page-typed handler, which opens no page,
//! hands back the blank record (corpus:"LT Y68 Pg Tests"/Q3_PageHandler_LookupOK_NoRow_NonEditableList, corpus:"LT Y68 Pg Tests"/Q3_PageHandler_LookupCancel_NoRow_NonEditableList, corpus:"LT Y68 Pg Tests"/Q3_PageHandler_LookupOK_NoRow_EditableList, corpus:"LT Y68 Pg Tests"/Q3_PageHandler_LookupOK_NoRow_Card, corpus:"LT Y68 Pg Tests"/Q3_PageHandler_LookupOK_RowsInView_NonEditableList).

use super::*;
use crate::records::WholeWriter;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// `Page.GetRecord(Rec)`: the page's Rec, or for a page that closed on no row the record the cases below pin.
    pub(super) fn page_get_record(&mut self, st: &St, args: &[Value]) -> Result<Value, Signal> {
        // A variable an error cleared stands on no row: GetRecord builds the page and hands back its blank record. Pinned where
        // the failed page stood on no row either, over an empty table and over one whose rows the view hides
        // (corpus:"LT P129 Page Misc"/P129_GetRecord_AfterRunModalCancelledOnEmptyTable, corpus:"GRL PageVar Close Tests"/PageVar_Hidden_NonKey_New_TpOK);
        // otherwise it is the assumption.
        // So does the first GetRecord after a run released the form (R3_row_*_setrec_then_getrec).
        // The mark of a noted record says itself which fields another rule answered.
        if st.borrow().selection_assumed.is_some() {
            self.note_released_use(st);
        } else {
            self.note_unpinned_next_use(st);
        }
        if self.is_released(st) {
            self.construct_page(st)?;
        }
        if st.borrow().cleared_by_error && !st.borrow().ran {
            self.construct_page(st)?;
            if !st.borrow().opened_on_no_row {
                self.note_cleared_read(st);
            }
        }
        // GetRecord alone, or after SetTableView, builds the page and hands back what its OnInit left in Rec.
        let built_here = st.borrow().instance.is_none() && self.hands_back_unopened_rec(st);
        if built_here {
            // An OnInit that raises fails the test here, so the error is the assumption's too.
            if let Err(raised) = self.construct_unopened(st) {
                if !self.is_unopened_card(st) && matches!(raised, Signal::Error(_)) {
                    return unsupported("Page.GetRecord of a page that never ran (not pinned)");
                }
                assume(Assumption::PageVarSetRecordAfterTableview);
                return Err(raised);
            }
        }
        let (Some(Value::Record(dst)), Some(inst)) = (args.first(), st.borrow().instance.clone()) else {
            return unsupported("Page.GetRecord of a page that never ran (not pinned)");
        };
        let object = st.borrow().object as usize;
        let Some(slot) = self.engine.program.objects[object].rec_slot else {
            return unsupported("Page.GetRecord of a page without a source table (not pinned)");
        };
        let Value::Record(src) = inst.borrow().globals[slot].clone() else {
            return unsupported("Page.GetRecord: the page's Rec is no record");
        };
        if src.borrow().table != dst.borrow().table {
            return unsupported("Page.GetRecord into a record of another table (not pinned)");
        }
        // A lookup the test cancelled after its row had left the view (`note_left_record`).
        let left = {
            let s = st.borrow();
            s.selection.clone().zip(s.selection_assumed.clone())
        };
        if let Some((fields, earlier)) = left {
            let mut written = dst.borrow_mut();
            self.replace_record_fields(dst, &mut written, fields.clone().into(), WholeWriter::Page);
            crate::records::handed_back::mark_differing(&mut written, &fields, &earlier);
            return Ok(Value::Null);
        }
        crate::records::write_call_xrec::note_buffer_read(&src, None);
        if st.borrow().cursor != Cursor::Row {
            // A page that ran over a table with no row at all hands back the blank record, whatever the record held
            // (corpus:"LT P129 Page Misc"/P129_GetRecord_AfterRunModalCancelledOnEmptyTable,
            // _AfterRunModalOkOnEmptyTable, _PageTypedHandlerOnEmptyTable: `id=0|grp=|qty=0`). So does a list with no
            // Editable property that closed on no row of a table that has rows, after OK, LookupOK, LookupCancel and
            // SetRecord of a row (P129PageMisc.al:675-818 on corpus master, TV_GetRecord_*_FilteredToNoRow). Other pages
            // on no row of a table that has rows, and a page on its new-row line, are not pinned.
            // A page that never ran hands back the record SetRecord gave it (corpus:"LT NeverRan SetRecord":
            // P182b_HostNeverRan_PartSetRecord, `id=7 name=seven`).
            // Only a part is pinned: a Page variable's SetRecord before a typed handler ran it is not (PageVariable_LookupMode_HandlerSetRecord_Cancel).
            // A Page variable that never ran hands back its Rec, with what page code wrote there (al-runner issue 12825).
            if built_here || (Self::holds_assumed_rec(&src) && self.hands_back_unopened_rec(st)) {
                assume(Assumption::PageVarSetRecordAfterTableview);
                self.replace_page_record(dst, &src);
                return Ok(Value::Null);
            }
            let given = st
                .borrow()
                .set_record
                .clone()
                .filter(|_| !st.borrow().ran && st.borrow().host.is_some());
            if let Some(given) = given.filter(|g| g.borrow().table == dst.borrow().table) {
                self.replace_page_record(dst, &given);
                return Ok(Value::Null);
            }
            let initial = self.initial_fields(dst.borrow().table as usize);
            // What a served open over an empty view left counts as the blank Rec main read there, when no measured rule
            // (`empty_open_get_record`) answers: so after OK on no row raised in the handler GetRecord hands back the blank
            // record (corpus PR 1882 at db4db9015, GetRecordPageVarCloseKinds.al PageVar_Empty_KeyFg0_Val_TpOK `Quote////`).
            let src_blank = self.reads_as_blank(st, &src);
            // After a Page-typed handler called SetRecord, GetRecord hands back that record, for LookupOK and Cancel
            // (corpus:"LT THR Tests"/PageVariable_LookupMode_HandlerSetRecord_LookupOK, corpus:"LT THR Tests"/PageVariable_LookupMode_HandlerSetRecord_Cancel PageVariable_LookupMode_HandlerSetRecord_*;
            // a SetTableView view does not bound the page's Rec, corpus:"LT THR Tests"/SettableView_ThenAssignRecOutsideView).
            // So does an empty temporary Card or NavigatePage handed a record by SetRecord (`empty_temp_card_by_set_record`).
            if st.borrow().handler_set_record || self.empty_temp_card_by_set_record(st, &src)? {
                self.replace_page_record(dst, &src);
                return Ok(Value::Null);
            }
            if let Some(fields) = self.empty_open_get_record(st, &src)? {
                self.replace_record_fields(dst, &mut dst.borrow_mut(), fields.into(), WholeWriter::Page);
                return Ok(Value::Null);
            }
            if let Some(fields) = self.cancelled_lookup_key_fields(st, &src)? {
                self.replace_record_fields(dst, &mut dst.borrow_mut(), fields.into(), WholeWriter::Page);
                return Ok(Value::Null);
            }
            if let Some(fields) = self.landed_values(st, &src) {
                assume(Assumption::BlankRecordKeyFilter);
                self.replace_record_fields(dst, &mut dst.borrow_mut(), fields.into(), WholeWriter::Page);
                return Ok(Value::Null);
            }
            if !src_blank && self.hands_back_unopened_rec(st) {
                assume(Assumption::PageVarSetRecordAfterTableview);
                self.replace_page_record(dst, &src);
                return Ok(Value::Null);
            }
            let pinned_no_row = st.borrow().cursor == Cursor::None && self.plain_list_with_rows(st);
            if !src_blank && !pinned_no_row {
                if !self.modal_record_rule(st) || self.unmeasured_set_record(st) {
                    return unsupported(
                        "Page.GetRecord of a page that closed on no row of a table that has rows (not pinned)",
                    );
                }
                assume(Assumption::ModalBuiltinOkCancelShapes);
            }
            self.replace_record_fields(dst, &mut dst.borrow_mut(), initial, WholeWriter::Page);
            return Ok(Value::Null);
        }
        // Served on a Card without a repeater, which keeps the current row (corpus PR 2985, LT MXS Close Matrix: PageLookup_V,
        // _TS_MH, _SA_MH and _SR_MH, hosts 1 to 4, the Cards). Every other page is refused (runner issue 12511): with a
        // repeater BC hands back another row. One answer of main is kept: where a trigger had answered false before a
        // subscriber's error, a page without a repeater gives the current row. A trigger's false answer alone does not set
        // the mark and keeps the current row, also with a repeater, where that is wrong.
        let ended = st.borrow().close.part_error_ended_ok();
        if let Some(after_refusal) = ended {
            // A page that declares no PageType is a Card.
            let card = matches!(self.page_type(st), None | Some(al_ir::PageType::Card));
            if self.has_own_repeater(st) || !(card || after_refusal) {
                return unsupported(
                    "Page.GetRecord after a part's error or veto at the OK, of a page other than a Card without a repeater (not pinned)",
                );
            }
        }
        self.replace_page_record(dst, &src);
        Ok(Value::Null)
    }

    /// Puts the buffer of `src` into the record `dst`, as a page hands it to another record variable.
    pub(super) fn replace_page_record(&mut self, dst: &Rec, src: &Rec) {
        // Read before the write, which ends the mark when `dst` is `src`.
        let (fields, mark) = {
            let src = src.borrow();
            (src.fields.clone(), src.buffer_assumption.clone())
        };
        self.replace_record_fields(dst, &mut dst.borrow_mut(), fields, WholeWriter::Page);
        let as_read = al_builtins::marks::Transfer::PageGetRecord;
        al_builtins::value::RecordState::copy_buffer_marks(dst, src, as_read);
        Self::carry_past_end(&mut dst.borrow_mut(), mark);
    }

    /// The fields GetRecord hands back in that case, or `None` when the case does not apply: a Page variable (not the static
    /// Page.RunModal) of a list page that opened, closed with LookupCancel, whose Rec is blank and whose filters are all
    /// single values on primary key fields.
    pub(super) fn cancelled_lookup_key_fields(&mut self, st: &St, src: &Rec) -> Result<Option<Vec<Value>>, Signal> {
        if !self.reads_as_blank(st, src) {
            return Ok(None);
        }
        self.cancelled_lookup_filter_keys(st, src)
    }

    /// Whether GetRecord reads the page's Rec `src` as the blank record: it is blank, or it still holds what a served open
    /// over an empty view left (`empty_open_left_in`) or what the filtered landing put there (`blank_filled_rec`).
    fn reads_as_blank(&mut self, st: &St, src: &Rec) -> bool {
        let filled = st.borrow().blank_filled_rec.clone();
        self.is_blank_row(src)
            || Self::empty_open_left_in(st, src)
            || filled.is_some_and(|l| !l.main_lands && Self::same_values(&src.borrow().fields, &l.values))
    }

    /// The values of the filtered landing, where no code changed Rec since, after a RunModal that ended with OK: the test's OK,
    /// `CurrPage.Close()` in an action or in OnNewRecord, a handler that leaves the page open, an error held before the OK
    /// (corpus PR 3259, six pages). A lookup does not land here, so main's answer stays. After `Page.Run` GetRecord gives the blank record of a new page.
    fn landed_values(&mut self, st: &St, src: &Rec) -> Option<Vec<Value>> {
        let landed = st.borrow().blank_filled_rec.clone()?;
        if st.borrow().result.as_deref() != Some("OK") {
            return None;
        }
        let unchanged = if landed.on_rec {
            Self::same_values(&src.borrow().fields, &landed.values)
        } else {
            self.is_blank_row(src)
        };
        unchanged.then_some(landed.values)
    }

    /// `cancelled_lookup_key_fields` whatever the Rec holds: the blank record with the single key values of `src`'s filters.
    pub(super) fn cancelled_lookup_filter_keys(&mut self, st: &St, src: &Rec) -> Result<Option<Vec<Value>>, Signal> {
        {
            let s = st.borrow();
            if !s.ran || s.lookup_kind == LookupKind::StaticRunModal || s.result.as_deref() != Some("LookupCancel") {
                return Ok(None);
            }
        }
        if !self.is_list_page(st) {
            return Ok(None);
        }
        let table = src.borrow().table as usize;
        let t = self.table(src)?;
        let filters = src.borrow().filters.clone();
        if filters.is_empty() {
            return Ok(None);
        }
        let mut fields = self.initial_fields(table);
        for f in &filters {
            let value = crate::platform::mat::single_value_of(&f.expr);
            match value {
                Some(v) if f.group == 0 && t.keys[0].contains(&f.field) => fields[f.field] = v,
                _ => return Ok(None),
            }
        }
        Ok(Some(fields.into_vec()))
    }
}
