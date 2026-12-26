//! The records a page refuses to open on, before it takes their view.

use super::*;

impl Session {
    /// - A record that is no temporary one handed to a Card whose source table is temporary by `Page.Run(Id, Rec)` or
    ///   `Page.RunModal(Id, Rec)`: the page's Rec stops being temporary, OnOpenPage reads `temp=No` and counts the table, the page
    ///   shows the stored row, steps through the table and writes to it, also when the record is filtered to no row
    ///   (corpus:"LT Y61 Stored Rec To Temp Card"/G617b_PageRunModalIdRec_Rename, corpus:"LT Y61 Stored Rec To Temp Card"/G617b_PageRunIdRec_TrapTestPage_CountAndStep
    ///   G617b_PageRunIdRec_TrapTestPage_CountAndStep, corpus:"LT Y61 Stored Rec To Temp Card"/G617b_RecordFilteredToNoRow). The same record handed by `SetRecord` of a
    ///   Page variable leaves a Card or NavigatePage temporary and empty: OnOpenPage reads the record's fields, the page shows a blank
    ///   row (corpus:"LT Y61 Stored Rec To Temp Card"/G617b_SetRecord_RunModal_Agree, corpus:"LT Y61 Stored Rec To Temp Card"/G617b_SetRecord_StoredRow_Delete _StoredRow_Delete, corpus:"LT Y61 Stored Rec To Temp Card"/G617b_NavigatePage_SetRecord_RunModal_Agree). Other
    ///   page types handed a stored row are refused (not pinned).
    /// - A record keyed on a FlowField whose value depends on the row (`records::FLOWFIELD_KEY`): the record's own finds
    ///   order its rows by the FlowField (records/flowfield_key.rs), the order a page shows them in is not pinned.
    /// - A by-value copy whose view is not pinned (`records/by_value_view.rs` `by_value_view_handed`), handed by Page.Run,
    ///   RunModal, SetRecord or SetTableView.
    pub(super) fn page_record_refusal(
        &mut self,
        st: &St,
        record: Option<&Rec>,
        has_source: bool,
    ) -> Result<(), Signal> {
        let Some(r) = record.filter(|_| has_source) else {
            return Ok(());
        };
        // The page shows the record it is given, by its key.
        crate::records::note_values_taken(&r.borrow(), None);
        if let Err(e) = self.by_value_view_handed(r, || "a page opened on a record".into()) {
            self.mark_closed(st);
            return Err(e);
        }
        if r.borrow().unpinned_buffer == Some(crate::records::FLOWFIELD_KEY) {
            self.mark_closed(st);
            return unsupported(
                "a page opened on a record keyed on a FlowField whose value depends on the row (the order the page shows is not pinned)",
            );
        }
        let page_temp = self.page_rec(st).borrow().temporary;
        if !page_temp || r.borrow().temporary {
            return Ok(());
        }
        if self.is_list(st) {
            if self.temp_list_shows_stored_row(st, r)? {
                let rec = self.page_rec(st);
                let mut rec = rec.borrow_mut();
                rec.temporary = false;
                rec.temp_id = None;
            }
            return Ok(());
        }
        let page_type = self.engine.object_facts[st.borrow().object as usize].page_type.clone();
        let by_set_record = st.borrow().set_record.as_ref().is_some_and(|s| Rc::ptr_eq(s, r));
        // A Card a TestPage's Trap() took from a Page variable keeps its temporary source as well (cells ST_{T,LT}_* of corpus
        // PR 2701).
        let trapped = self.is_card(st)
            && (st.borrow().trapped_set_record.as_ref()).is_some_and(|(given, _)| Rc::ptr_eq(given, r));
        match (page_type, by_set_record || trapped) {
            (Some(al_ir::PageType::Card), false) => {
                let rec = self.page_rec(st);
                let mut rec = rec.borrow_mut();
                rec.temporary = false;
                rec.temp_id = None;
            }
            (Some(al_ir::PageType::Card | al_ir::PageType::NavigatePage), true) => {}
            _ if self.stored_row(r)?.is_some() => {
                self.mark_closed(st);
                return unsupported(
                    "a stored record handed to a page whose source table is temporary, other than a Card or a NavigatePage by SetRecord (not pinned)",
                );
            }
            _ => {}
        }
        Ok(())
    }

    /// A NavigatePage over a temporary table, handed a record by SetRecord of a Page variable, that finds no row when it opens: after
    /// OnOpenPage (which read the record's fields) its Rec is the blank record, an action's Modify looks for `Code=''`
    /// (corpus:"LT Y61 Stored Rec To Temp Card"/G617b_NavigatePage_SetRecord_RunModal_Agree). Pinned for a page without
    /// OnNewRecord and OnAfterGetCurrRecord (whether they run there is not); `false` for those.
    pub(in crate::pages) fn empty_temp_navigate_page_by_set_record(&self, st: &St) -> bool {
        let navigate = matches!(
            self.engine.object_facts[st.borrow().object as usize].page_type,
            Some(al_ir::PageType::NavigatePage)
        );
        navigate
            && st.borrow().host.is_none()
            && st.borrow().set_record.is_some()
            && self.has_source(st)
            && self.page_rec(st).borrow().temporary
            && !self.declares(st, "onnewrecord")
            && !self.declares(st, "onaftergetcurrrecord")
    }
}
