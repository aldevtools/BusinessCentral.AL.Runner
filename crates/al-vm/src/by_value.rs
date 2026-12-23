//! By-value copies of records and arrays (ADR-010): what a record or array passed by value, or handed to an event,
//! StartSession or a Variant, becomes. Entry: `Session::record_by_value`.

use crate::{Session, records};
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

    /// What an element becomes in a copy of its array, for both makers of such a copy: an array passed by value and
    /// `CopyArray`. A record is a by-value copy, so the copy's Get, filters, Modify and Delete leave the source element as it
    /// was and a temporary element's copy has an empty table (al-runner issue 11229, measured on local arrays and on the
    /// array a procedure returns; corpus:"W5 Clear Tests"/Clear_ArrayPassedByValue for the by-value array). The
    /// SecurityFiltering of an element declared with the attribute is not measured in a copy (corpus:"LT SF Flow"/SF_ArrayAndTemporaryVariable
    /// reads its elements only directly). Every other element is the value itself.
    pub(crate) fn array_element_copy(&mut self, v: &Value) -> Value {
        match v {
            Value::Record(rc) => {
                let copy = self.record_by_value_unmeasured(rc);
                if let (Value::Record(c), true) = (&copy, rc.borrow().security_filtering_array) {
                    c.borrow_mut().security_filtering_not_measured();
                }
                copy
            }
            other => other.clone(),
        }
    }

    /// An array passed by value is a copy: the callee's writes and Clear do not reach the caller
    /// (corpus:"W5 Clear Tests"/Clear_ArrayPassedByValue). Each element: [`Session::array_element_copy`].
    pub(crate) fn array_by_value(&mut self, a: &Rc<RefCell<Vec<Value>>>) -> Value {
        let items: Vec<Value> = a.borrow().iter().map(|v| self.array_element_copy(v)).collect();
        Value::Array(Rc::new(RefCell::new(items)))
    }
}
