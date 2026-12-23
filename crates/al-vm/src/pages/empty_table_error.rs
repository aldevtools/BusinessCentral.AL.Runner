//! An `Error('')` out of the table's validation during a `TestPage` `SetValue` (al-runner issue 10010): the page shapes and
//! value types on which the `SetValue` ends quietly. Entry: `Session::empty_table_error_ends_quietly`.

use super::*;

/// The value types of a field for which the quiet end was measured (assumption `table-validate-empty-error`).
pub(super) fn measured_value_type(v: &Value) -> bool {
    matches!(
        v,
        Value::Boolean(_) | Value::Text(_) | Value::Code(_) | Value::Integer(_) | Value::Decimal(_) | Value::Date(..)
    )
}

impl Session {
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
    /// trigger): with
    /// a control OnValidate, and on a Worksheet, a Document, a ListPart in a Document and a CardPart in a Card
    /// (assumption `table-validate-empty-error`). Not served: a Document or CardPart row that New() started and no key was
    /// typed on. BC has inserted it before the validation and the runner has not (al-runner's own issue for that insert).
    pub(super) fn empty_table_error_ends_quietly(
        &mut self,
        st: &St,
        own_onvalidate: bool,
        measured_raiser: bool,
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
        Ok(true)
    }
}
