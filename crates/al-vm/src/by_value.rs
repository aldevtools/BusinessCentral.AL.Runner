//! By-value copies of records and arrays (ADR-010): what a record or array passed by value, or handed to an event,
//! StartSession or a Variant, becomes. Entry: `Session::record_by_value`.

use crate::{Session, records};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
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

    /// A by-value parameter copy stands in the session company, also where the caller's record stands in another one
    /// after ChangeCompany (assumption `by-value-session-company`): `bound` is what `call_inner` bound to a by-value
    /// parameter, `param` its declared type: a record or an array of records. It has the view of a fresh record (no filters, the primary key
    /// ascending, no marks), and a field the caller did not load is loaded with the default of its type. Exceptions: `Codeunit.Run` hands the record itself and no parameter, and a subscriber's
    /// copy (`subscriber`) has its own rule, `subscriber_view`. A copy of a caller in the session company is not touched,
    /// and neither is a record that stands elsewhere without an AL `ChangeCompany`.
    /// A `Variant` parameter is not touched either: what was measured of it (`RecordRef.GetTable`) drops the company anyway.
    /// The assumption is recorded where the move can be seen ([`Session::note_session_company_use`]), not at the hand-off:
    /// field reads answer the same in either company. A partial buffer is the exception, its unloaded fields read other
    /// values from here on.
    pub(crate) fn by_value_session_company(
        &mut self,
        bound: &Value,
        param: &RtType,
        subscriber: bool,
    ) -> Result<(), Signal> {
        if subscriber {
            return Ok(());
        }
        match (bound, param) {
            (Value::Record(rc), RtType::Record(..)) => self.copy_into_session_company(rc),
            (Value::Array(a), RtType::Array(_, e)) if matches!(**e, RtType::Record(..)) => {
                a.borrow().iter().try_for_each(|v| match v {
                    Value::Record(rc) => self.copy_into_session_company(rc),
                    _ => Ok(()),
                })
            }
            _ => Ok(()),
        }
    }

    fn copy_into_session_company(&mut self, copy: &Rc<RefCell<RecordState>>) -> Result<(), Signal> {
        // Only AL's ChangeCompany was measured. A record the platform itself puts in another company (company copy) keeps it.
        let changed = {
            let c = copy.borrow();
            c.company.is_some() && c.change_company_called
        };
        if !changed {
            return Ok(());
        }
        let partial = copy.borrow().load.partial;
        if partial {
            let table = self.table(copy)?;
            crate::partial::default_unloaded_fields(&table, &mut copy.borrow_mut());
        }
        let mut st = copy.borrow_mut();
        st.company = None;
        st.change_company_called = false;
        records::primary_view(&mut st);
        if partial {
            assume(Assumption::ByValueSessionCompany);
        } else {
            st.moved_to_session_company = true;
        }
        Ok(())
    }

    /// Records `by-value-session-company` when the record method `method` on `rec` can see that a copy moved into the
    /// session company: every method but those that answer from the field values and the table's names alone, on such a
    /// copy, and one that takes the view or the links of such a copy given as its argument.
    pub(crate) fn note_session_company_use(&self, method: RecordOp, rec: &Rc<RefCell<RecordState>>, args: &[Value]) {
        use RecordOp::*;
        let own = rec.borrow().moved_to_session_company
            && !matches!(
                method,
                FieldNo
                    | FieldName
                    | FieldCaption
                    | FieldActive
                    | FieldError
                    | TestField
                    | TableName
                    | TableCaption
                    | IsTemporary
                    | RecordId
                    | Init
                    | TransferFields
            );
        let source = matches!(method, Copy | CopyFilters | CopyLinks)
            && matches!(args.first(), Some(Value::Record(s)) if s.borrow().moved_to_session_company);
        if own || source {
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
