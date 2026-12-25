//! By-value copies of records and arrays (ADR-010): what a record or array passed by value, or handed to an event,
//! StartSession or a Variant, becomes. Entry: `Session::record_by_value`.

use crate::{Session, ops, records};
use al_builtins::native::Signal;
use al_builtins::value::{RecordState, RtType, Value};
use std::{cell::RefCell, rc::Rc};

impl Session {
    /// The copy a parameter declared `temporary` (or of a TableType = Temporary table) gets of a record handed by value: an
    /// empty table of its own, the current values, no filters, the primary key ascending, no marks (see `call_inner`).
    pub(crate) fn temporary_param_copy(&mut self, rc: &Rc<RefCell<RecordState>>) -> Value {
        let mut st = rc.borrow().copy_as_new_variable();
        records::primary_view(&mut st);
        records::default_read_isolation(&mut st);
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
        // The callee's getter does not answer UpdLock after the caller's FindSet(true) (`A_Validate_Proc_HelperCodeunit_FindSetForUpdateLoop`,
        // corpus PR 2060: `copy` iso=Default, `caller after` UpdLock).
        st.read_isolation.forget_find_for_update();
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
        let copy = Rc::new(RefCell::new(st));
        self.note_xrec_copy(rc, &copy);
        Value::Record(copy)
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

    /// A record a procedure returns does not answer UpdLock after a `FindSet(true)`
    /// (corpus-pr2621:"LT FSU Read Isolation Tests"). Only a record with that note is copied; every other one is handed
    /// back as before.
    pub(crate) fn returned_record(ret: &Option<RtType>, value: Value) -> Value {
        match value {
            Value::Record(rc)
                if matches!(ret, Some(RtType::Record(..))) && rc.borrow().read_isolation.found_for_update() =>
            {
                let mut st = rc.borrow().clone();
                st.read_isolation.forget_find_for_update();
                Value::Record(Rc::new(RefCell::new(st)))
            }
            other => {
                al_builtins::xml::note_handed(&other);
                other
            }
        }
    }

    /// The value a parameter of type `param` gets where `call_inner` has no other rule: a handle is the caller's own object.
    /// An OutStream handed by value is a copy (`dotnet::unstamp_out_stream`), and an XML name table or namespace manager
    /// notes the step (`xml::note_handed`).
    pub(crate) fn argument(v: Value, param: &RtType, by_var: bool) -> Result<Value, Signal> {
        if !by_var && matches!(v, Value::Library(al_builtins::library_kind::LibraryKind::OutStream, _)) {
            crate::dotnet::unstamp_out_stream(&v);
        }
        al_builtins::xml::note_handed(&v);
        ops::convert_plain(v, param)
    }

    /// The copy of `rc` a Variant takes: assigned to a Variant, or handed to a Variant parameter of a procedure or an
    /// event. It alone keeps what ReadIsolation answers after `FindSet(true)` (corpus-pr2621:"LT FSU Read Isolation Tests").
    pub(crate) fn record_into_variant(&mut self, rc: &Rc<RefCell<RecordState>>) -> Value {
        let v = self.record_by_value_unmeasured(rc);
        if let Value::Record(copy) = &v {
            copy.borrow_mut().read_isolation = rc.borrow().read_isolation;
        }
        v
    }

    /// The by-value copy of `rc` for a parameter of type `param`: a Variant parameter's copy is one whose SecurityFiltering
    /// the corpus does not measure ([`Session::record_by_value_unmeasured`]).
    pub(crate) fn record_by_value_into(&mut self, rc: &Rc<RefCell<RecordState>>, param: &RtType) -> Value {
        if matches!(param, RtType::Variant) {
            let copy = self.record_into_variant(rc);
            crate::consistent_marks::page_view_into_variant(rc, &copy);
            copy
        } else {
            self.record_by_value(rc)
        }
    }

    /// An array passed by value is a copy: the callee's writes and Clear do not reach the caller
    /// (corpus:"W5 Clear Tests"/Clear_ArrayPassedByValue). The SecurityFiltering of an array declared with the attribute is
    /// not measured there (corpus:"LT SF Flow"/SF_ArrayAndTemporaryVariable reads its elements only directly).
    pub(crate) fn array_by_value(&mut self, a: &Rc<RefCell<Vec<Value>>>, ty: &RtType) -> Value {
        // An element of an array of a Json type is a new object on the same node; an array of Variant keeps the object
        // (al-builtins `json/var.rs`).
        let json = crate::json_vars::is_json_array(ty);
        let variants = matches!(ty, RtType::Array(_, item) if matches!(**item, RtType::Variant));
        let items: Vec<Value> = a
            .borrow()
            .iter()
            .map(|v| match v {
                Value::Record(rc) => {
                    let copy = if variants {
                        self.record_into_variant(rc)
                    } else {
                        self.record_by_value_unmeasured(rc)
                    };
                    if let (Value::Record(c), true) = (&copy, rc.borrow().security_filtering_array) {
                        c.borrow_mut().security_filtering_not_measured();
                    }
                    copy
                }
                other if json => al_builtins::json::array_element_copy(other),
                other => other.clone(),
            })
            .collect();
        let copy = Rc::new(RefCell::new(items));
        if al_builtins::shared_elements::is_shared_array(ty) {
            al_builtins::shared_elements::note_copy(a, &copy);
        }
        let copy = Value::Array(copy);
        al_builtins::xml::note_handed(&copy);
        copy
    }
}
