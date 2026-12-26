//! The view Business Central gives a by-value copy that keeps nothing of the caller's view (`fresh_copy`, the one table of
//! what such a copy holds), and the copy that moves into the session company after ChangeCompany
//! (`Session::by_value_session_company`).

use super::{
    Rec, default_read_isolation, keep_loaded_without, normal_field, primary_view, session_table_view, values_otherwise,
    view_mark,
};
use crate::Session;
use crate::records::View;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, RtType, Value};
use al_ir::ObjKind;

/// What the copy drops and keeps of `st`: no filters outside filter group 1, filter group 0, the primary key ascending, no
/// marks, MarkedOnly off, ReadIsolation Default, no SetAutoCalcFields and no SetLoadFields request. Filters in group 1
/// stay. Cells of corpus PR 2591 (aldevtools/BusinessCentral.AL.Language.Tests, open), record/filters/ByValueCompanyState.al,
/// for a caller in another company and in the session company (`Group1`: `g0={} g1={Id: 2..4}`; `AutoCalc`: `auto=0`), and
/// ByValueCompanyRoutes.al (a field the caller did not load is loaded).
pub(crate) fn fresh_copy(st: &mut RecordState) {
    fresh_but_request(st);
    st.load.list.replace(None);
}

/// [`fresh_copy`] without the SetLoadFields request, for a copy whose request [`drop_load_request`] drops.
pub(super) fn fresh_but_request(st: &mut RecordState) {
    let kept = st.filters.iter().filter(|f| f.group == 1).cloned().collect();
    primary_view(st);
    st.filters = kept;
    default_read_isolation(st);
    drop_auto_calc(st);
}

/// A by-value copy does not take its caller's SetAutoCalcFields. A row read of it rests on `by-value-record-no-auto-calc`
/// (`RecordState::auto_calc_dropped`).
pub(crate) fn drop_auto_calc(st: &mut RecordState) {
    if !st.auto_calc.is_empty() {
        st.auto_calc.clear();
        st.auto_calc_dropped = true;
    }
}

/// A copy [`Session::record_copy_measured`] or [`Session::other_event_measured`] names does not take its caller's
/// SetLoadFields request. What reads the request or the fields the copy then fetches rests on `by-value-record-copy`
/// (`LoadList::left_request`, `LoadState::loaded_without`).
pub(super) fn drop_load_request(st: &mut RecordState) {
    st.load.list.leave_with_caller();
}

/// Gives `later`, the copy an event argument gets before a subscriber after the first one, everything but the row of
/// `first`, the copy of the subscriber before. What a subscriber does to the caller's record beside its field values and
/// loaded fields is not in the next copy (`tests/neighbors/by-value-record-copy`, tests `Event_*_Filter`, `_FilterGroups`,
/// `_Key`, `_Marks`, `_Company` and `Changed_*`), so the view of `later` rests on what the first copy's rests on.
///
/// Without assumption `by-value-record-copy` `later` is the first copy again: its other field values and loaded fields are
/// marked for the uses that read them (`load_without.rs`).
pub(crate) fn keep_first_copy(first: &RecordState, later: &mut RecordState) {
    View::of(first).put(later);
    later.company = first.company.clone();
    later.change_company_called = first.change_company_called;
    later.moved_to_session_company = first.moved_to_session_company;
    later.run_page_link = first.run_page_link.clone();
    later.read_isolation = first.read_isolation;
    later.security_filtering = first.security_filtering;
    later.security_filtering_unpinned = first.security_filtering_unpinned;
    later.auto_calc = first.auto_calc.clone();
    later.auto_calc_dropped = first.auto_calc_dropped;
    later.load.list = first.load.list.clone();
    later.view_assumptions = first.view_assumptions.clone();
    if later.unpinned_buffer.is_none_or(view_mark) && first.unpinned_buffer.is_none_or(view_mark) {
        later.unpinned_buffer = first.unpinned_buffer;
    }
    let otherwise = values_otherwise(first, later);
    later.fields.set_otherwise(otherwise);
    keep_loaded_without(&first.load, later);
}

impl Session {
    /// A by-value parameter copy stands in the session company, also where the caller's record stands in another one
    /// after ChangeCompany (assumption `by-value-session-company`): `bound` is what `call_inner` bound to a by-value
    /// parameter, `param` its declared type: a record or an array of records. It has the view of [`fresh_copy`], and in a
    /// table of one company a field the caller did not load is loaded with the default of its type; a table with
    /// DataPerCompany = false keeps the caller's buffer. Exceptions: a `var` parameter holds the
    /// caller's record, and a subscriber's copy in a parameter that is not temporary has its own rule, `subscriber_view`. `Codeunit.Run` hands the record itself
    /// and no parameter, and a CRM table keeps main's answer. A copy of a caller in the session company is not touched, and neither is a record that stands elsewhere
    /// without an AL `ChangeCompany`.
    /// A `Variant` parameter is not touched either: what was measured of it (`RecordRef.GetTable`) drops the company anyway.
    /// The assumption is recorded where the move can be seen ([`Session::note_session_company_use`],
    /// [`Session::note_session_company_handed`]), not at the call: field reads answer the same in either company. A partial
    /// buffer is the exception, its unloaded fields read other values from here on.
    pub(crate) fn by_value_session_company(
        &mut self,
        bound: &Value,
        param: &RtType,
        by_var: bool,
        subscriber: bool,
    ) -> Result<(), Signal> {
        let own_rule = subscriber && !matches!(bound, Value::Record(rc) if rc.borrow().temporary);
        if by_var || own_rule {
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

    fn copy_into_session_company(&mut self, copy: &Rec) -> Result<(), Signal> {
        // Only AL's ChangeCompany was measured. A record the platform itself puts in another company (company copy) keeps it.
        let changed = {
            let c = copy.borrow();
            c.company.is_some() && c.change_company_called && !c.crm
        };
        if !changed {
            return Ok(());
        }
        let table = self.table(copy)?;
        let defaulted = *copy.borrow().load.partial.noted() && table.per_company;
        let mut st = copy.borrow_mut();
        if defaulted {
            crate::partial::default_unloaded_fields(&table, &mut st);
            assume(Assumption::ByValueSessionCompany);
        }
        st.company = None;
        st.change_company_called = false;
        fresh_copy(&mut st);
        st.moved_to_session_company = true;
        Ok(())
    }

    /// Records `by-value-session-company` when the record method `method` on `rec` can see that a copy moved into the
    /// session company: every method but those that answer from the field values and the table's names alone, on such a
    /// copy, and one that takes the view or the links of such a copy given as its argument.
    pub(crate) fn note_session_company_use(&self, method: RecordOp, rec: &Rec, args: &[Value]) {
        use RecordOp::*;
        let own = !matches!(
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
        if own {
            self.note_session_company_handed(rec);
        }
        if matches!(method, Copy | CopyFilters | CopyLinks)
            && let Some(Value::Record(source)) = args.first()
        {
            self.note_session_company_handed(source);
        }
    }

    /// Records `by-value-session-company` when `rec`, a copy that moved into the session company, is handed to code that
    /// reads its view or its company: `by_value_view_into_ref` (RecordRef.GetTable and every hand-off of
    /// `by_value_view_handed`) and GetUrl with a Record.
    pub(crate) fn note_session_company_handed(&self, rec: &Rec) {
        if rec.borrow().moved_to_session_company {
            assume(Assumption::ByValueSessionCompany);
        }
    }

    /// Whether `call` hands a record of the session company (`s`) from a codeunit to a codeunit's procedure called by name,
    /// with a view the S cells of corpus PR 2591 measure, each fact by equality: every filter on a Normal field in filter
    /// group 0, 1, 2 or 10, the caller standing in group 0, 2 or 10, no ad hoc key, no SetLoadFields, no SetAutoCalcFields
    /// outside the measured shape (`measured_auto_calc`), and ascending, or with no filter Ascending(false) as well
    /// (`S_NF_AscLevel`). Any declared key, field sorted descending by SetAscending, mark, MarkedOnly or ReadIsolation. BC
    /// gives the parameter [`fresh_copy`] (assumption `by-value-session-company`).
    pub(super) fn session_caller_fresh(&self, callee: usize, direct: bool, s: &RecordState) -> bool {
        let objects = &self.engine.program.objects;
        let table = objects[s.table as usize].table.as_ref();
        direct
            && objects[callee].kind == ObjKind::Codeunit
            && self
                .frames
                .last()
                .is_some_and(|&o| objects[o].kind == ObjKind::Codeunit)
            && s.filters
                .iter()
                .all(|f| matches!(f.group, 0 | 1 | 2 | 10) && normal_field(table, f.field))
            && matches!(s.filter_group, 0 | 2 | 10)
            && s.adhoc.is_none()
            && (s.ascending || s.filters.is_empty())
            && s.load.list.request_noted().is_none()
            && (s.auto_calc.is_empty() || self.measured_auto_calc(s))
    }

    /// The facts [`Session::record_copy_measured`] and [`Session::other_event_measured`] share: a record of an application
    /// table with no unpinned buffer mark, every filter on a Normal field in filter group 0, 2 or 4.
    fn measured_table_and_filters(&self, s: &RecordState) -> bool {
        let table = self.engine.program.objects[s.table as usize].table.as_ref();
        self.application_table(s.table as usize)
            && s.unpinned_buffer.is_none()
            && s.filters
                .iter()
                .all(|f| matches!(f.group, 0 | 2 | 4) && normal_field(table, f.field))
    }

    /// Whether a copy of `s` for a procedure called by name or through an interface is one the cells of assumption
    /// `by-value-record-copy` measure (`tests/neighbors/by-value-record-copy`, tests `*_StoredToStored` and
    /// `*_TemporaryToStored`): Business Central gives it [`fresh_copy`]. The object of the procedure is no fact: the cells
    /// `<kind>_Load*` and `<kind>_AutoCalc*` have the same answers for a codeunit, an interface, a table, a page, a report,
    /// their extensions, an XmlPort and a query, and `Prepared_<kind>_*` have a filter, key, order and marks for the last three.
    /// Each fact by equality: a record of an application table in the session
    /// company with no page link; every filter on a Normal field in filter group 0, 2 or 4, the caller standing in one of
    /// them. Its key (the primary, a declared or an ad hoc one), order, marks, MarkedOnly, SetAutoCalcFields, SetLoadFields and
    /// ReadIsolation are no facts: cells have each (`Load_*` and `Key*` of the same app for SetLoadFields and an ad hoc key).
    pub(super) fn record_copy_measured(&self, s: &RecordState) -> bool {
        self.measured_table_and_filters(s) && session_table_view(s) && matches!(s.filter_group, 0 | 2 | 4)
    }

    /// Whether `s`, handed to a by-value Record parameter of an event of a page, a report, their extensions, an XmlPort or a
    /// query, is a record the cells `Event_<kind>_*` and `Prepared_<kind>Event_*` (the
    /// record prepared before the raise) of assumption `by-value-record-copy` measure: Business Central gives
    /// each subscriber the view of [`fresh_copy`], as for a codeunit's event. Each fact by equality: a stored record of an
    /// application table, of the session company or after ChangeCompany, with no page link; every filter on a Normal field in
    /// filter group 0, 2 or 4, the caller standing in group 0; the primary or a declared key; ReadIsolation Default. Its
    /// order, marks, MarkedOnly, SetAutoCalcFields and SetLoadFields are no facts.
    pub(super) fn other_event_measured(&self, s: &RecordState) -> bool {
        self.measured_table_and_filters(s)
            && !s.temporary
            && !s.crm
            && s.run_page_link.is_none()
            && s.filter_group == 0
            && s.adhoc.is_none()
            && s.read_isolation.assigned() == 0
    }

    /// Whether `st`, the copy of a temporary record for a stored parameter, holds the view of the measured cell
    /// (`S_Temp_ToStored` of corpus PR 2591): the facts of [`Session::session_caller_fresh`] with filters, marks and
    /// MarkedOnly on and a field sorted descending, in the session company with no page link.
    pub(super) fn temporary_marked_fresh(&self, callee: usize, direct: bool, st: &RecordState) -> bool {
        !st.filters.is_empty()
            && st.marked_only
            && !st.marks.is_empty()
            && st.field_descending != 0
            && st.company.is_none()
            && st.run_page_link.is_none()
            && self.session_caller_fresh(callee, direct, st)
    }
}
