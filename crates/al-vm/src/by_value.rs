//! By-value copies of records and arrays (ADR-010): what a record or array passed by value, or handed to an event,
//! StartSession or a Variant, becomes. Entry: `Session::record_by_value`.

use crate::records::Dispatch;
use crate::{Session, records};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::{RecordState, RtType, Value};
use std::{cell::RefCell, rc::Rc};

impl Session {
    /// The copy a parameter declared `temporary` (or of a TableType = Temporary table) gets of a record handed by value: an
    /// empty table of its own, the current values, no filters, the primary key ascending, no marks (see `call_inner`).
    pub(crate) fn temporary_param_copy(&mut self, rc: &Rc<RefCell<RecordState>>) -> Value {
        let mut st = rc.borrow().copy_as_new_variable();
        records::primary_view(&mut st);
        st.temporary = true;
        st.temp_id = Some(self.new_by_value_temp_id(rc));
        Value::Record(Rc::new(RefCell::new(st)))
    }

    /// The copy a by-value Record parameter gets stands in the session company, also where the caller's record stands in
    /// another one after ChangeCompany (assumption `by-value-session-company`). Measured: a procedure called by name, of a
    /// codeunit or a table; every other callee keeps the caller's company (main). A subscriber's copy takes
    /// `subscriber_view`, which does this itself. A copy of a caller that stands in the session company is not touched.
    pub(crate) fn by_value_session_company(&self, copy: &mut RecordState, callee: usize, dispatch: Dispatch) {
        let kind = self.engine.program.objects[callee].kind;
        if copy.company.is_some()
            && dispatch == Dispatch::Direct
            && matches!(kind, al_ir::ObjKind::Codeunit | al_ir::ObjKind::Table)
        {
            copy.company = None;
            copy.change_company_called = false;
            assume(Assumption::ByValueSessionCompany);
        }
    }

    /// A record passed by value is a copy (ADR-010), of an xRec of a running call with Rec's view now (`pull_xrec_view`). A
    /// temporary record's copy gets an independent, empty table of its own (corpus
    /// record/TestTempTableContracts.al:TempVar_PassedByValue_CallerNotAffected).
    pub(crate) fn record_by_value(&mut self, rc: &Rc<RefCell<RecordState>>) -> Value {
        self.pull_xrec_view(rc);
        let mut st = rc.borrow().copy_as_new_variable();
        // The source of the row, but unmeasured for a copy of a page's Rec (`row_source_carried`).
        st.row_source = self.row_source_carried(rc);
        if st.temporary {
            st.temp_id = Some(self.new_by_value_temp_id(rc));
        }
        // A by-value copy of a record with a key on a Media field answers the primary key as its key (corpus:"W4 Key Tests"/SetCurrentKey_NotStoredFields);
        // the rest stays refused (`records::MEDIA_KEY`).
        if st.unpinned_buffer == Some(crate::records::MEDIA_KEY) {
            st.key = 0;
            st.adhoc = None;
            st.field_descending = 0;
        }
        // A copy of Rec of a page an action opened through `RunPageLink` holds Rec's fields and not the link's filters
        // (testpage/TestActionRunPageLinkFilterGroup.al:292-369, `filters=` in OnOpenPage and OnAfterGetCurrRecord); what else it
        // answers is not pinned (`records::RUN_PAGE_LINK_COPY`). Filters Rec's own code added stay and refuse GetFilters.
        if let Some(link) = st.run_page_link.take() {
            if crate::records::same_filters(&st.filters, &link) {
                st.filters.clear();
            }
            if st
                .unpinned_buffer
                .is_none_or(|w| w == crate::records::RUN_PAGE_LINK_OPEN_FILLED)
            {
                st.unpinned_buffer = Some(if self.pages.run_page_link_opening > 0 {
                    crate::records::RUN_PAGE_LINK_OPEN_COPY
                } else {
                    crate::records::RUN_PAGE_LINK_COPY
                });
            }
        }
        Value::Record(Rc::new(RefCell::new(st)))
    }

    /// [`Session::record_by_value`] for a copy whose SecurityFiltering the corpus does not measure: an event argument, a
    /// record handed to StartSession, a Variant's record, an array element passed by value
    /// (`RecordState::security_filtering_unmeasured_copy`).
    pub(crate) fn record_by_value_unmeasured(&mut self, rc: &Rc<RefCell<RecordState>>) -> Value {
        let v = self.record_by_value(rc);
        if let Value::Record(copy) = &v {
            copy.borrow_mut().security_filtering_unmeasured_copy(&rc.borrow());
            // An event argument, a Variant, an array element: no cell passes a page's row so.
            copy.borrow_mut().row_source = self.row_source_carried(rc);
        }
        v
    }

    /// The by-value copy of `rc` for a parameter of type `param`: a Variant parameter's copy is one whose SecurityFiltering
    /// the corpus does not measure ([`Session::record_by_value_unmeasured`]).
    pub(crate) fn record_by_value_into(&mut self, rc: &Rc<RefCell<RecordState>>, param: &RtType) -> Value {
        if matches!(param, RtType::Variant) {
            let copy = self.record_by_value_unmeasured(rc);
            crate::consistent_marks::page_view_into_variant(rc, &copy);
            copy
        } else {
            self.record_by_value(rc)
        }
    }

    /// An array passed by value is a copy: the callee's writes and Clear do not reach the caller
    /// (corpus:"W5 Clear Tests"/Clear_ArrayPassedByValue). The SecurityFiltering of an array declared with the attribute is
    /// not measured there (corpus:"LT SF Flow"/SF_ArrayAndTemporaryVariable reads its elements only directly).
    pub(crate) fn array_by_value(&mut self, a: &Rc<RefCell<Vec<Value>>>) -> Value {
        let items: Vec<Value> = a
            .borrow()
            .iter()
            .map(|v| match v {
                Value::Record(rc) => {
                    let copy = self.record_by_value_unmeasured(rc);
                    if let (Value::Record(c), true) = (&copy, rc.borrow().security_filtering_array) {
                        c.borrow_mut().security_filtering_not_measured();
                    }
                    copy
                }
                other => other.clone(),
            })
            .collect();
        Value::Array(Rc::new(RefCell::new(items)))
    }
}
