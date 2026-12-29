//! OK of a lookup page that shows no row while its open triggers assigned `CurrPage.Editable` (assumption
//! `lookup-ok-open-editable-assigned`, corpus PR 3033, `LookupOkEditableAssigned.al`).

use super::*;
use crate::pages::state::{LookupKind, ModalRun, OpenEditable};

impl Session {
    /// The measured answer, `None` for every other shape (which keeps `modal_answer.rs`'s). The value before OnOpenPage
    /// is `Page.Editable(..)` of the page variable, else what OnInit assigned, else true. OK is there unless that value or
    /// the last assignment of OnOpenPage is false. Measured on a page that is editable, allows an insert and has a plain
    /// repeater of its own.
    pub(super) fn lookup_ok_after_open_assignment(
        &mut self,
        st: &St,
        page_type: &str,
    ) -> Result<Option<bool>, Signal> {
        // Measured over a temporary table with a page variable only.
        let temporary = self.page_rec(st).borrow().temporary;
        let (object, init, open, preset) = {
            let s = st.borrow();
            let (init, open) = match s.open_editable {
                OpenEditable::Unset | OpenEditable::Other => return Ok(None),
                OpenEditable::InOpenPage(on) => (None, Some(on)),
                OpenEditable::Assigned { init, open } => (init, open),
            };
            // Page variable in lookup mode, or `Page.RunModal(Id, Rec)`; not `RunModal(0, Rec)`, not a TableRelation lookup.
            let run = match s.lookup_kind {
                LookupKind::Variable => s.modal_run == ModalRun::Variable,
                LookupKind::StaticRunModal => !s.lookup_page_from_table && !temporary,
                LookupKind::None | LookupKind::Relation => false,
            };
            let shows_record = s.cursor == Cursor::Row || (s.draft && s.new_by_call);
            let set_later = s.editable_set_after_open || s.editable_set_later.is_some() || s.open_editable_forgotten;
            if !(run && s.lookup) || shows_record || set_later {
                return Ok(None);
            }
            (s.object as usize, init, open, s.editable_preset)
        };
        let engine = self.engine();
        let measured_page = match page_type {
            "worksheet" => preset.is_none() || !flag_denied(&engine, object, "DeleteAllowed")?,
            // `Page.Editable(true)` and `DeleteAllowed = false` are measured on a Worksheet only.
            "card" | "document" | "listplus" | "" => {
                preset != Some(true) && !flag_denied(&engine, object, "DeleteAllowed")?
            }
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
        let before = preset.or(init).unwrap_or(true);
        Ok(Some(before && open.unwrap_or(true)))
    }
}
