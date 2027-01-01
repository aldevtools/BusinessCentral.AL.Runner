//! A linked ListPart over the save of its host's edit before an action: which load of the part that save skips, and what the end
//! of the action does about it. Entry points: [`Session::part_stays_over_action_save`] as the save refreshes the host, and
//! [`Session::host_action_ended`].
//!
//! An action on a host with an unsaved edit is served as one on a host without: the save reads nothing of a part that keeps its
//! line. When the save changes the link, the part keeps the old line while the action runs, so code of the action reaches that
//! line (`V HMD1 A K=D1/100 E Z =150`, corpus PR 3185, cells H0.c_1_m_K, H0.c_2_m_K, H2.c_1_m_K and H2.c_2_m_K of the host
//! without row triggers), and as the action ends the part lands by the new link as after a move of the host.
//!
//! What BC shows after an action that ends with an error is not served: the load the save skipped is made up at the next test
//! call ([`Session::load_parts_skipped_over_save`]), and the part is as on main, where the save made it.
//!
//! No cell holds such a part with both row triggers: the save loads it as on main, and the line it held is kept beside it
//! ([`LinkSaved::held`]) for the end of the action.

use super::part_host_update::{LineBeforeAction, UPDATE_IN_ACTION};
use super::part_reload_landing::HeldLine;
use super::parts::LINK_GROUP;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;

/// The link the save before a host action gave a part, when it is not the one of its rows (`PageState::link_saved_before_action`).
#[derive(Clone)]
pub(crate) struct LinkSaved {
    pub(super) filters: Vec<FieldFilter>,
    /// The line the part held when the save loaded it by this link. `None`: the save loaded nothing, or the part landed since.
    held: Option<HeldLine>,
    /// No cell holds how BC reads the part, long before the save ([`Session::part_load_unmeasured`]): it reads as on main as
    /// the action ends ([`Session::part_line_to_land_from`]) and at the next move of the host.
    long_part: bool,
}

/// The load of a part that the save before a host action did not make (`PageState::load_skipped_over_save`).
#[derive(Clone)]
pub(crate) struct SkippedLoad {
    /// How often page code had reached the part by then (`PageState::code_reaches`).
    code_reaches: usize,
    /// The action or the refresh after it loaded the part since: where that load lands decides what the part shows.
    made: bool,
    /// The save changed the link: what the load would have read.
    by_new_link: Option<NewLinkLoad>,
}

/// What the save before an action gave a part it did not load by the new link.
#[derive(Clone)]
struct NewLinkLoad {
    /// The fields of the host's row.
    host_row: Vec<Value>,
    /// The first line of the new link, as stored.
    first_line: Option<Vec<Value>>,
}

impl Session {
    /// The host action ended with `r`, which is its answer unless an error ended it after a `CurrPage.Update`
    /// (`LineBeforeAction::UpdateAsked`): refused. A part whose link the save before a failed action changed is as on main: the
    /// load that save skipped stays due ([`Session::load_parts_skipped_over_save`]).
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
            let skipped = c.load_skipped_over_save.take();
            let load_due = failed && skipped.as_ref().is_some_and(|s| s.by_new_link.is_some());
            let update_asked = std::mem::take(&mut c.line_before_action) == LineBeforeAction::UpdateAsked;
            // On main the save loaded such a part, and its Update runs.
            unserved |= update_asked && failed && !load_due;
            let saved = c.link_saved_before_action.take();
            let loaded_by_save = saved.as_ref().is_some_and(|l| l.held.is_some());
            // BC kept the old line (corpus PR 3185), so the line shown is not the one its next move finds from. A part
            // that needs a further load keeps main's next move also after an action without an error.
            if failed && loaded_by_save || saved.is_some_and(|l| l.long_part) {
                c.last_row_read = LastRowRead::PassedBy;
            }
            // A part that nothing loaded since shows that the save did not. A due load is main's, unless page code saw the part
            // without it.
            if (skipped.as_ref()).is_some_and(|s| !s.made && (!load_due || s.code_reaches != c.code_reaches)) {
                assume(Assumption::SubformKeepsShownLine);
            }
            if load_due {
                c.load_skipped_over_save = skipped;
            }
        }
        if unserved {
            return unsupported(UPDATE_IN_ACTION);
        }
        r
    }

    /// Before a test call on `st`: the parts of its page tree whose load the save before a failed action skipped
    /// ([`Session::host_action_ended`]) load now, by the row the host had at that save.
    pub(super) fn load_parts_skipped_over_save(&mut self, st: &St) -> Result<(), Signal> {
        let (host, _) = Self::tree_root(st);
        let parts = {
            let h = host.borrow();
            let due = |c: &St| c.borrow().load_skipped_over_save.is_some();
            if h.running_action.is_some() || !h.open || !h.parts.iter().any(|(_, c)| due(c)) {
                return Ok(());
            }
            h.parts.clone()
        };
        let mut loaded = Vec::new();
        for (control, child) in &parts {
            let skipped = child.borrow_mut().load_skipped_over_save.take();
            let Some((made, load)) = skipped.and_then(|s| Some((s.made, s.by_new_link?))) else {
                continue;
            };
            let rec = self.page_rec(&host);
            let shown = std::mem::replace(&mut rec.borrow_mut().fields, load.host_row.into());
            let r = self.sync_part(&host, *control, child);
            rec.borrow_mut().fields = shown;
            r?;
            if let Some(line) = load.first_line.filter(|_| !made) {
                self.show_line_as_it_was(child, &line)?;
            }
            // BC kept the old line (corpus PR 3185), so the line shown is not the one its next move finds from.
            child.borrow_mut().last_row_read = LastRowRead::PassedBy;
            loaded.push(*control);
        }
        self.sync_parts_behind(&host, loaded)
    }

    /// `child` shows `line`, the first line of its view at the save, also when the action or the test wrote to the lines since.
    fn show_line_as_it_was(&mut self, child: &St, line: &[Value]) -> Result<(), Signal> {
        let rec = self.page_rec(child);
        let now = self.stored_row(&rec)?;
        if child.borrow().cursor != Cursor::Row || now.as_ref().is_some_and(|n| Self::same_values(n, line)) {
            return Ok(());
        }
        // A FlowField of the line has its value of now.
        assume(Assumption::SubformKeepsShownLine);
        rec.borrow_mut().fields = line.to_vec().into();
        Ok(())
    }

    /// The line `child` lands from in this reload, and whether that is the line it held before the save of the running action
    /// loaded it by a changed link. Only the first reload after the save takes that line.
    pub(super) fn part_line_to_land_from(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
    ) -> Result<(Option<HeldLine>, bool), Signal> {
        let now = self.part_held_line(host, control, child)?;
        if now.is_none() || Self::stays_as_on_main(child) {
            return Ok((None, false));
        }
        let before_save = (child.borrow_mut().link_saved_before_action.as_mut()).and_then(|l| l.held.take());
        Ok(match before_save {
            Some(held) => (Some(held), true),
            None => (now, false),
        })
    }

    /// The save before the running action left `child` to main's reads ([`LinkSaved::long_part`]).
    pub(super) fn stays_as_on_main(child: &St) -> bool {
        (child.borrow().link_saved_before_action.as_ref()).is_some_and(|saved| saved.long_part)
    }

    /// The save before the running action loaded `child` by the link it changed, and the part did not land since.
    pub(super) fn loaded_by_action_save(child: &St) -> bool {
        (child.borrow().link_saved_before_action.as_ref()).is_some_and(|saved| saved.held.is_some())
    }

    /// The host saved its edit before an action: a part whose link the edit changed lands by the new link after the action, as
    /// after a host move (assumed: line 3 of 1, 3, 5 gives line 4 of 2, 4, 6). Here the parts the save did not load.
    pub(super) fn note_links_saved_before_action(&mut self, host: &St) -> Result<(), Signal> {
        let parts = host.borrow().parts.clone();
        for (control, child) in &parts {
            if child.borrow().link_saved_before_action.is_none()
                && self.part_held_line(host, *control, child)?.is_some()
            {
                let changed = self.link_changed(host, *control, child)?;
                child.borrow_mut().link_saved_before_action = changed.map(|filters| LinkSaved {
                    filters,
                    held: None,
                    long_part: false,
                });
            }
        }
        Ok(())
    }

    /// The rows of `child` have the link the save before the running action of its host gave it.
    pub(super) fn has_link_saved_before_action(&self, child: &St) -> bool {
        let c = child.borrow();
        let Some(saved) = c.link_saved_before_action.as_ref().filter(|s| !s.long_part) else {
            return false;
        };
        let fields: Vec<usize> = saved.filters.iter().map(|f| f.field).collect();
        Self::rows_have_link(&self.page_rec(child), &saved.filters, &fields)
    }

    /// The save of an edit before a host action reads nothing of a part that keeps its line `held`: BC serves the action as one
    /// on a host without an edit (assumed). A part that needs a further load keeps main's reads, and so does one with both row
    /// triggers whose link the save changed; its line is kept for the end of the action.
    pub(super) fn part_stays_over_action_save(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
        held: &HeldLine,
    ) -> Result<bool, Signal> {
        if !host.borrow().saving_before_action {
            return Ok(false);
        }
        let long_part = self.part_load_unmeasured(host, control, child)?;
        let mut by_new_link = None;
        if let Some(filters) = self.link_changed(host, control, child)? {
            // The cells hold a part with OnAfterGetRecord alone and one with neither trigger.
            if long_part || self.declares(child, "onaftergetcurrrecord") {
                // How BC reads this long part is not measured: no held line, main's reads until the next action.
                let held = (!long_part).then(|| held.clone());
                child.borrow_mut().link_saved_before_action = Some(LinkSaved {
                    filters,
                    held,
                    long_part,
                });
                return Ok(false);
            }
            let first_line = self.first_line_by_link(child, filters)?;
            let host_row = self.page_rec(host).borrow().fields.to_vec();
            by_new_link = Some(NewLinkLoad { host_row, first_line });
        } else if long_part {
            return Ok(false);
        }
        // The skipped reads of a part with a row trigger show in what the trigger does; those of another part only in the row
        // the part holds, as the action ends (`host_action_ended`).
        if self.has_row_trigger(child) {
            assume(Assumption::SubformKeepsShownLine);
        } else if by_new_link.is_none() && self.load_changes_nothing(child)? {
            return Ok(true);
        }
        let mut c = child.borrow_mut();
        let code_reaches = c.code_reaches;
        c.load_skipped_over_save = Some(SkippedLoad {
            code_reaches,
            made: false,
            by_new_link,
        });
        Ok(true)
    }

    /// The first line of `child` under the link filters `link`, as stored.
    fn first_line_by_link(&mut self, child: &St, link: Vec<FieldFilter>) -> Result<Option<Vec<Value>>, Signal> {
        let probe = Rc::new(RefCell::new(self.page_rec(child).borrow().working_copy()));
        {
            let mut p = probe.borrow_mut();
            p.filters
                .retain(|f| f.group != LINK_GROUP || !link.iter().any(|l| l.field == f.field));
            p.filters.extend(link);
        }
        if !self.finds(&probe, "-")? {
            return Ok(None);
        }
        self.stored_row(&probe)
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
