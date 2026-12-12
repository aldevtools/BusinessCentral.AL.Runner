//! SetValue after New() on a trapped Card whose part shows rows of the blank link key.
//!
//! A static `Page.Run(Id, Rec)` opens the Card and `Trap()` catches it. The draft must have a stored source table and each
//! part must be an unextended ListPart without subscribers, linked by one field to the entire host primary key. Validation
//! on the blank-key draft may change only the typed field. Saving the draft must assign a nonblank key.
//!
//! The single-part case has no page or control triggers. A host field read and Close can follow SetValue
//! (corpus:"PAG TrappedCardBlankP Tests"/SetValueOnNewCardWithBlankLinkedRows). The two-part case declares OnNewRecord and OnAfterGetCurrRecord on
//! the Card and OnAfterGetCurrRecord on the parts. A second non-key edit that moves focus saves the draft and relinks
//! both parts before that edit is validated (corpus PR 1797, TestField_SetValue_SavedCardWithRelinkedParts).

use super::*;
use al_builtins::page_op::PageMethod;

/// The refusal of a call on a new, unsaved host whose part shows rows of the blank key.
pub(super) fn blank_part_host_refusal<T>(m: PageMethod) -> Result<T, Signal> {
    unsupported(format!(
        "TestField.{m} on a new, unsaved host whose part shows rows of the blank key (not pinned)"
    ))
}

impl Session {
    /// The local multi-part Card path: AL opened the host with Page.Run(Id, Rec), and the test trapped it.
    pub(in crate::pages) fn trapped_card_with_linked_parts(&self, st: &St) -> bool {
        let page = st.borrow();
        page.caught_by_trap
            && page.trapped_run == Some(super::page_run_close::PageRunCall::StaticWithRecord)
            && !page.modal
            && page.host.is_none()
            && page.parts.len() == 2
            && page.hidden_parts.is_empty()
            && page.parts.iter().all(|(control, part)| {
                self.measured_new_empty_part_shape(part) && self.measured_new_part_link(st, *control)
            })
            && effective_prop(&self.engine(), page.object as usize, "SourceTableView").is_ok_and(|v| v.is_none())
            && self.engine.object_facts[page.object as usize].page_type == Some(ir::PageType::Card)
            && self.declares(st, "onnewrecord")
            && self.declares(st, "onaftergetcurrrecord")
    }

    /// The unsaved draft created by TestPage.New on that trapped host.
    pub(super) fn trapped_linked_card_draft(&self, st: &St) -> bool {
        let page = st.borrow();
        page.draft
            && !page.draft_from_open
            && !page.draft_stored
            && page.new_by_call
            && self.trapped_card_with_linked_parts(st)
    }

    /// Whether SetValue of control `index` is the measured edit of the module doc.
    pub(super) fn trapped_card_blank_part_set_value(&self, st: &St, index: usize) -> Result<bool, Signal> {
        let engine = self.engine();
        let page = st.borrow();
        let object = page.object as usize;
        if !page.caught_by_trap
            || page.trapped_run != Some(super::page_run_close::PageRunCall::StaticWithRecord)
            || page.modal
            || !page.draft
            || page.draft_from_open
            || page.draft_stored
            || engine.object_facts[object].page_type != Some(ir::PageType::Card)
            || effective_prop(&engine, object, "DelayedInsert")?
                .is_some_and(|value| value.trim().eq_ignore_ascii_case("true"))
        {
            return Ok(false);
        }
        let single_part = page.parts.len() == 1;
        let follows_draft_edit = page.trapped_blank_part_edit;
        let moves_focus = page.focus_in_row && page.focus.is_some_and(|focus| focus != index);
        drop(page);

        let layout = page_of(&engine, st);
        if (follows_draft_edit && (single_part || !moves_focus))
            || (!single_part && !self.trapped_linked_card_draft(st))
            || !self.trapped_card_blank_part_shape(st, single_part)?
        {
            return Ok(false);
        }
        let ir::Binding::Field(field) = layout.controls[index].binding else {
            return Ok(false);
        };
        let rec = self.page_rec(st)?;
        let table = self.table(&rec)?;
        if table.keys[0].contains(&field) {
            return Ok(false);
        }
        if !single_part {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::LocalTrappedLinkedCardSetValue);
        }
        st.borrow_mut().trapped_blank_part_edit = true;
        Ok(true)
    }

    /// Common checks for the blank-key edit and the saved two-part Card that follows it.
    pub(super) fn trapped_card_blank_part_shape(&self, st: &St, single_part: bool) -> Result<bool, Signal> {
        let engine = self.engine();
        let layout = page_of(&engine, st);
        let rec = self.page_rec(st)?;
        let table = self.table(&rec)?;
        let host_triggers_match = if single_part {
            layout.triggers.is_empty()
        } else {
            layout
                .triggers
                .iter()
                .all(|(name, _)| matches!(name.as_str(), "onnewrecord" | "onaftergetcurrrecord"))
        };
        if !host_triggers_match
            || !layout.controls.iter().all(|control| control.triggers.is_empty())
            || !self.unextended_unsubscribed(st)
            || rec.borrow().temporary
        {
            return Ok(false);
        }
        Ok(st.borrow().parts.iter().all(|(control, part)| {
            engine.object_facts[part.borrow().object as usize].page_type_lower() == "listpart"
                && self.unextended_unsubscribed(part)
                && (single_part
                    || page_of(&engine, part)
                        .triggers
                        .iter()
                        .all(|(name, _)| name == "onaftergetcurrrecord"))
                && layout.controls[*control].part_link.as_ref().is_some_and(|link| {
                    link.provider.is_none()
                        && link.view.is_none()
                        && matches!(link.entries.as_slice(), [ir::LinkEntry::Field(_, host)] if table.keys[0] == [*host])
                })
        }))
    }

    /// After the measured SetValue of control `index`: in the issue's repro its validation changed only the typed field, and
    /// the key stayed blank. Validation code that changed another field or the key (a table field trigger, a subscriber) is
    /// not measured: it keeps the refusal. `before` is Rec before the SetValue.
    pub(super) fn trapped_card_blank_part_validated(
        &self,
        st: &St,
        index: usize,
        before: Option<&[Value]>,
    ) -> Result<(), Signal> {
        if !st.borrow().trapped_blank_part_edit {
            return Ok(());
        }
        let ir::Binding::Field(typed) = page_of(&self.engine(), st).controls[index].binding else {
            return blank_part_host_refusal(PageMethod::SetValue);
        };
        let rec = self.page_rec(st)?;
        let table = self.table(&rec)?;
        let after = rec.borrow().fields.clone();
        let mut kept = before.is_some_and(|before| {
            before.len() == after.len()
                && before.iter().zip(&after).enumerate().all(|(i, (b, a))| {
                    i == typed || Self::same_values(std::slice::from_ref(b), std::slice::from_ref(a))
                })
        });
        for &k in &table.keys[0] {
            kept &= crate::recmeta::is_blank(&after[k])?;
        }
        if kept {
            Ok(())
        } else {
            blank_part_host_refusal(PageMethod::SetValue)
        }
    }

    /// After the draft is saved: its OnInsert gave the new Card a key that is not blank, so the
    /// part no longer shows the blank-key rows. A Card stored under the blank key still shows them, which is not measured:
    /// it keeps the refusal.
    pub(super) fn trapped_card_blank_part_saved(&self, st: &St) -> Result<(), Signal> {
        if !std::mem::take(&mut st.borrow_mut().trapped_blank_part_edit) {
            return Ok(());
        }
        let rec = self.page_rec(st)?;
        let table = self.table(&rec)?;
        let mut blank_key = true;
        for &k in &table.keys[0] {
            blank_key &= crate::recmeta::is_blank(&rec.borrow().fields[k])?;
        }
        if blank_key {
            return blank_part_host_refusal(PageMethod::SetValue);
        }
        Ok(())
    }
}
