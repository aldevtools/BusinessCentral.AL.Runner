//! A linked ListPart over the save of its host's edit before an action: which load of the part that save skips, and what the end
//! of the action does about it. Entry points: [`Session::part_stays_over_action_save`] as the save refreshes the host, and
//! [`Session::host_action_ended`].
//!
//! When that save loads a part by a link it changed, the part is as on main: nothing lands it as the action ends. What BC
//! shows there is not served yet (issue 12776).

use super::part_host_update::{LineBeforeAction, UPDATE_IN_ACTION};
use super::part_reload_landing::HeldLine;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;

/// What the save before a host action did to a part whose link it changed (`PageState::link_saved_before_action`).
#[derive(Clone)]
pub(crate) enum LinkSaved {
    /// It loaded the part by the new link.
    LoadedBySave,
    /// It did not load the part: these are the new link filters.
    NotLoaded(Vec<FieldFilter>),
}

impl Session {
    /// The host action ended with `r`, which is its answer unless an error ended it after a `CurrPage.Update`
    /// (`LineBeforeAction::UpdateAsked`): refused.
    pub(super) fn host_action_ended(&self, host: &St, r: Result<Value, Signal>) -> Result<Value, Signal> {
        let failed = matches!(&r, Err(Signal::Error(_)));
        let quietly = matches!(&r, Err(Signal::Error(e)) if e.message.is_empty());
        let mut unserved = false;
        let s = host.borrow();
        // A host row trigger that raises in the refresh closes the page, and its parts with it (r9c cell RWorkUpd_HC_P_N).
        for (_, child) in s.parts.iter().chain(&s.closed_parts) {
            let rereads = quietly && self.declares_only_after_get_record(child);
            let mut c = child.borrow_mut();
            // After `Error('')` such a part keeps its line, but BC walks its rows again, so the host's next move does not find
            // from that line: main's answer, the first line (corpus-pr3123:"LT SL E Tests"/R_SE_q). After an error with a text
            // BC reads nothing and the move finds from the line (corpus-pr3123:"LT SL E Tests"/R_SE_e).
            if rereads && c.line_before_action != LineBeforeAction::Unread {
                c.last_row_read = LastRowRead::PassedBy;
            }
            unserved |= std::mem::take(&mut c.line_before_action) == LineBeforeAction::UpdateAsked && failed;
            Self::forget_saved_link(&mut c);
            // A part that nothing loaded since shows that the save did not.
            if c.load_skipped_over_save.take().is_some_and(|skipped| !skipped.made) {
                assume(Assumption::SubformKeepsShownLine);
            }
        }
        if unserved {
            return unsupported(UPDATE_IN_ACTION);
        }
        r
    }

    /// What the save before an action did to a part's link counts for that action alone. After a save that loaded the part the
    /// next move of the host finds from the first line, as on main, not from the line shown.
    fn forget_saved_link(child: &mut PageState) {
        if let Some(LinkSaved::LoadedBySave) = child.link_saved_before_action.take() {
            child.last_row_read = LastRowRead::PassedBy;
        }
    }

    /// The save before an action of `host` ended in an error, so the action does not run and [`Session::host_action_ended`]
    /// does not come.
    pub(super) fn action_save_failed(host: &St) {
        let s = host.borrow();
        for (_, child) in s.parts.iter().chain(&s.closed_parts) {
            Self::forget_saved_link(&mut child.borrow_mut());
        }
    }

    /// The line `child` lands from in this reload.
    pub(super) fn part_line_to_land_from(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
    ) -> Result<Option<HeldLine>, Signal> {
        let held = self.part_held_line(host, control, child)?;
        Ok(held.filter(|_| !Self::stays_as_on_main(child)))
    }

    /// The save before the running action loaded `child` by the link it changed: main's reads until the action ends.
    pub(super) fn stays_as_on_main(child: &St) -> bool {
        matches!(child.borrow().link_saved_before_action, Some(LinkSaved::LoadedBySave))
    }

    /// The host saved its edit before an action: a part the save did not load, whose link the edit changed, lands by the new
    /// link after the action, as after a host move (assumed: line 3 of 1, 3, 5 gives line 4 of 2, 4, 6).
    pub(super) fn note_links_saved_before_action(&mut self, host: &St) -> Result<(), Signal> {
        let parts = host.borrow().parts.clone();
        for (control, child) in &parts {
            if child.borrow().link_saved_before_action.is_none()
                && self.part_held_line(host, *control, child)?.is_some()
            {
                let changed = self.link_changed(host, *control, child)?;
                child.borrow_mut().link_saved_before_action = changed.map(LinkSaved::NotLoaded);
            }
        }
        Ok(())
    }

    /// The rows of `child`, which the save before the running action did not load, have the link that save gave it.
    pub(super) fn has_link_saved_before_action(&self, child: &St) -> bool {
        let c = child.borrow();
        let Some(LinkSaved::NotLoaded(filters)) = c.link_saved_before_action.as_ref() else {
            return false;
        };
        let fields: Vec<usize> = filters.iter().map(|f| f.field).collect();
        Self::rows_have_link(&self.page_rec(child), filters, &fields)
    }

    /// The save of an edit before a host action reads nothing of a part that keeps its line: BC serves the action as one on a
    /// host without an edit (assumed). A part whose link the save changed, and one that needs a further load, keep main's
    /// reads.
    pub(super) fn part_stays_over_action_save(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
    ) -> Result<bool, Signal> {
        if !host.borrow().saving_before_action {
            return Ok(false);
        }
        if self.link_changed(host, control, child)?.is_some() {
            child.borrow_mut().link_saved_before_action = Some(LinkSaved::LoadedBySave);
            return Ok(false);
        }
        if self.part_load_unmeasured(host, control, child)? {
            return Ok(false);
        }
        // The skipped reads of a part with a row trigger show in what the trigger does; those of another part only in the row
        // the part holds, as the action ends (`host_action_ended`).
        if self.has_row_trigger(child) {
            assume(Assumption::SubformKeepsShownLine);
        } else if self.load_changes_nothing(child)? {
            return Ok(true);
        }
        let mut c = child.borrow_mut();
        let code_reaches = c.code_reaches;
        c.load_skipped_over_save = Some(SkippedLoad {
            code_reaches,
            made: false,
        });
        Ok(true)
    }

    /// Whether a load of `child`, a part without a row trigger whose link did not change, would leave it as it is: it shows the
    /// first line of its view as that line is stored.
    fn load_changes_nothing(&mut self, child: &St) -> Result<bool, Signal> {
        if child.borrow().cursor != Cursor::Row {
            return Ok(false);
        }
        let rec = self.page_rec(child);
        let shown = rec.borrow().fields.to_vec();
        let stored = self
            .stored_row(&rec)?
            .is_some_and(|row| Self::same_values(&row, &shown));
        Ok(stored && self.rows_from(&rec, -1, 2)?.len() == 1)
    }

    /// [`Session::page_control`] of a part whose page is taken for its `Update` alone ([`updates_a_page`]): the call reads
    /// nothing of the part back, so code has not seen it without a load the save skipped. A procedure of the part that calls
    /// `CurrPage.Update` is an ordinary reach.
    pub(crate) fn updated_part_page(&mut self, page: Value, control: usize) -> Result<Value, Signal> {
        let part = self.page_control(page, control, true)?;
        if let Value::TestPage(p) = &part
            && let Some(skipped) = into_st(p.clone()).borrow_mut().load_skipped_over_save.as_mut()
        {
            skipped.code_reaches += 1;
        }
        Ok(part)
    }

    /// `child` loads now: a load the save before the running action skipped shows no longer, unless page code reached the part
    /// before this one.
    pub(super) fn note_part_loads(child: &St) {
        let mut c = child.borrow_mut();
        let code_reaches = c.code_reaches;
        if let Some(skipped) = c.load_skipped_over_save.as_mut().filter(|s| !s.made) {
            skipped.made = true;
            if skipped.code_reaches != code_reaches {
                assume(Assumption::SubformKeepsShownLine);
            }
        }
    }
}

/// The save before the running host action loaded nothing of a part (`PageState::load_skipped_over_save`).
#[derive(Clone)]
pub(crate) struct SkippedLoad {
    /// How often page code had reached the part by then (`PageState::code_reaches`).
    code_reaches: usize,
    /// The action or the refresh after it loaded the part since: where that load lands decides what the part shows.
    made: bool,
}
