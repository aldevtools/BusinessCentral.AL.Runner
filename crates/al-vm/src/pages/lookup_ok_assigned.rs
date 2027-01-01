//! OK of a lookup page that shows no row while its open triggers assigned `CurrPage.Editable`, now or in an earlier run of
//! the same page variable, or while it has `DeleteAllowed = false` (assumption `lookup-ok-open-editable-assigned`, corpus
//! PR 3033, `LookupOkEditableAssigned.al`).

use super::*;
use crate::pages::state::{LeftValue, LookupKind, ModalRun, OpenEditable};

impl Session {
    /// The measured answer for a page opened in lookup mode, `None` for every other shape (which keeps `modal_answer.rs`'s).
    /// The value before OnOpenPage is what an earlier run left, else `Page.Editable(..)` of the page variable, else what OnInit
    /// assigned, else true. OK is there unless that value or the last assignment of OnOpenPage is false. Measured on a page
    /// that is editable, allows an insert and has a plain repeater of its own.
    pub(super) fn lookup_ok_after_open_assignment(&mut self, st: &St, page_type: &str) -> Result<Option<bool>, Signal> {
        let engine = self.engine();
        // A static run over a temporary record is measured, one of a page whose own table is temporary is not.
        let temporary = self.page_rec(st).borrow().temporary;
        let own_temporary =
            temporary && (!st.borrow().static_run_record || self.page_property_true(st, "SourceTableTemporary"));
        let (object, init, open, preset, left) = {
            let s = st.borrow();
            let (init, open) = match s.open_editable {
                OpenEditable::Unset => (None, None),
                OpenEditable::Other => return Ok(None),
                OpenEditable::InOpenPage(on) => (None, Some(on)),
                OpenEditable::Assigned { init, open } => (init, open),
            };
            // Page variable in lookup mode, or `Page.RunModal(Id [, Rec])`; not `RunModal(0, Rec)`, not a TableRelation lookup.
            let run = match s.lookup_kind {
                LookupKind::Variable => s.modal_run == ModalRun::Variable,
                LookupKind::StaticRunModal => !s.lookup_page_from_table && !s.field_run && !own_temporary,
                LookupKind::None | LookupKind::Relation => false,
            };
            let shows_record = s.cursor == Cursor::Row || (s.draft && s.new_by_call);
            let set_later = s.editable_set_after_open || s.editable_set_later.is_some();
            let left = match s.editable_left.value {
                LeftValue::Unassigned => None,
                LeftValue::Assigned(on) if s.editable_preset.is_none() => Some(on),
                LeftValue::Assigned(_) | LeftValue::Unmeasured => return Ok(None),
            };
            if !(run && s.opened_as_lookup()) || shows_record || set_later || s.editable_left.lookup_set_in_init {
                return Ok(None);
            }
            (s.object as usize, init, open, s.editable_preset, left)
        };
        let no_delete = flag_denied(&engine, object, "DeleteAllowed")?;
        if left.is_none() && init.is_none() && open.is_none() && !no_delete {
            return Ok(None);
        }
        // `Page.Editable(true)` is measured on a Worksheet, `DeleteAllowed = false` on a Worksheet and a Card, never both.
        let measured_page = match page_type {
            "worksheet" => preset.is_none() || !no_delete,
            "card" => preset.is_none() || (preset == Some(false) && !no_delete),
            "document" | "listplus" | "" => preset != Some(true) && !no_delete,
            _ => false,
        };
        let extended = !page_of(&engine, st).extensions.is_empty();
        if !measured_page
            || extended
            || flag_denied(&engine, object, "Editable")?
            || flag_denied(&engine, object, "InsertAllowed")?
            || self.own_typable_repeater(st) != Some(true)
            || self.declares(st, "onfindrecord")
            || self.page_view_has_rows(st)
        {
            return Ok(None);
        }
        let before = left.or(preset).or(init).unwrap_or(true);
        Ok(Some(before && open.unwrap_or(true)))
    }
}

/// The refusal of a query whose code raised where this rule changed the answer for OK (`CloseOutcome::refusal_if_query_raises`).
pub(super) fn refuse_raising_query(st: &St) -> Result<(), Signal> {
    match st.borrow().close.refusal_if_query_raises.clone() {
        Some(refusal) => Err(Signal::unsupported(refusal)),
        None => Ok(()),
    }
}
