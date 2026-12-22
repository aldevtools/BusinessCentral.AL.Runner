//! A ListPart whose `CurrPage.Update(false)` is asked while its host reads its row at the open, before the part's first
//! read, reads its whole view a second time (al-runner issue 10668, open item 2, from 10656; the runner read it once).
//! Served as steps (maintainer's design on al-runner PR 10673, 2026-12-18), under assumption
//! `host-open-read-part-finds-again` until the probes are pinned. Cells: pages/onopenpage-moves-rec/OpenFirstRowWhich.al
//! (corpus PRs 2072, 2157, 2191), the same on BC 27.5, 28.5 and 29.0; line numbers below are of corpus master 4e1ff9528.
//!
//! - **The ask** (:1201 from the host's OnAfterGetRecord, :1322 from a field's source): one `Update(false)` of the part
//!   before its first read (`note_host_row_read_before_parts`). Who asks, and through how many calls, is no part of it.
//! - **The second read** (:1201, :1412): after its open read the part finds `=>` and reads its window, with no
//!   OnAfterGetRecord before the find (`find_part_again_at_open`).
//! - **Field sources run at the host's row read** (:1551, :1580): a later read of the field gives that value and runs
//!   nothing (`field_value_run_at_open`). Once the host read its row again, changed it or its state, or an action or a
//!   write ran (`drop_fields_run_at_open`), the field is main's again: computed when it is read.
//!
//! Served on the test's own OpenView of a Card whose object the session opened before, each time with the test's OpenView,
//! a Card with an unlinked ListPart outside its FactBoxes. The second read: one such part asked, without
//! OnAfterGetCurrRecord, its view inside one window, Rec on its first row. Every other state keeps main's path: no cell
//! shows the session's first open, a linked part, another host type or two asks.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

const ENTRY: Assumption = Assumption::HostOpenReadPartFindsAgain;

impl Session {
    /// The parts of host `st` are about to read at its open: notes which of them had one `Update(false)` asked, and runs the
    /// sources of the host's content fields, which BC computes as the host reads its row (:1551).
    pub(super) fn note_host_row_read_before_parts(&mut self, st: &St) -> Result<(), Signal> {
        let object = st.borrow().object;
        let parts = st.borrow().parts.clone();
        if parts.is_empty() {
            return Ok(());
        }
        // The cells' earlier opens are all the test's OpenView: any other open of the page keeps main's path.
        let view = st.borrow().test_open_view();
        let earlier = self.pages.host_objects_opened.get(&object).copied();
        self.pages
            .host_objects_opened
            .insert(object, view && earlier.unwrap_or(true));
        let opened_before = earlier == Some(true);
        st.borrow_mut().object_opened_before = opened_before;
        if !opened_before || !self.card_open_view_as_opened(st) {
            return Ok(());
        }
        // The measured field cells' host has an unlinked ListPart (:1322); no cell shows a host without one.
        if parts.iter().any(|(idx, part)| self.unlinked_list_part(st, *idx, part)) {
            for (idx, r) in self.fields_computed_at_row_read(st) {
                assume(ENTRY);
                let value = self.control_routine(st, idx, r)?;
                st.borrow_mut().fields_run_at_open.push((idx, value));
            }
        }
        if !st.borrow().fields_run_at_open.is_empty() {
            self.mark_singletons();
            let rec = self.page_rec(st).borrow().fields.to_vec();
            st.borrow_mut().rec_at_fields_run = rec;
        }
        for (_, part) in parts {
            let mut p = part.borrow_mut();
            p.asked_before_first_read = p.updates_asked == 1 && p.refresh.asked_by_update_false();
        }
        Ok(())
    }

    /// The value of control `idx` of `st` when its source ran at the open (`note_host_row_read_before_parts`); `None`, main's
    /// path, for every other control, and once the host read its row again, changed it or left the state it opened in, or an
    /// action or a write could have changed what the source reads (`drop_fields_run_at_open`).
    pub(super) fn field_value_run_at_open(&self, st: &St, idx: usize) -> Option<Value> {
        let value = st
            .borrow()
            .fields_run_at_open
            .iter()
            .find(|(i, _)| *i == idx)
            .map(|(_, v)| v.clone())?;
        // A SetValue that leaves the row as it was keeps the value (:2920), so what was typed is not asked about here.
        let row_changed = !Self::same_values(&st.borrow().rec_at_fields_run, &self.page_rec(st).borrow().fields);
        if row_changed || !self.card_open_view_on_row(st) {
            return None;
        }
        assume(ENTRY);
        Some(value)
    }

    /// `TestAction.Invoke`: the action ends the values kept from the row read, then runs.
    pub(super) fn test_action_invoke(&mut self, st: &St, idx: usize) -> Result<Value, Signal> {
        self.drop_fields_run_at_open(st, None);
        self.action_invoke(st, idx)
    }

    /// The test invokes an action, or sets control `set` of page `st`: the values computed at the open of its host are dropped,
    /// but for a SetValue of a host control that has no trigger (:2920).
    pub(super) fn drop_fields_run_at_open(&self, st: &St, set: Option<usize>) {
        let (root, part) = Self::tree_root(st);
        let plain_set = part.is_none()
            && set.is_some_and(|idx| {
                let engine = self.engine();
                let c = &page_of(&engine, st).controls[idx];
                c.triggers.is_empty() && c.ext_triggers.is_empty()
            });
        if !plain_set {
            root.borrow_mut().fields_run_at_open.clear();
        }
    }

    /// At the end of the open of `st`, before main's refresh of the parts its code asked: the one part that had one
    /// `Update(false)` asked before its first read, and none since, reads again from `OnFindRecord('=>')`. `waiting`: the
    /// parts whose refresh was asked before the host read its row; they keep main's path.
    pub(super) fn find_part_again_at_open(&mut self, st: &St, waiting: &[(usize, St)]) -> Result<(), Signal> {
        if !st.borrow().object_opened_before || !self.card_open_view_as_opened(st) {
            return Ok(());
        }
        let mut asked = st.borrow().parts.clone();
        asked.retain(|(_, p)| p.borrow().asked_before_first_read);
        // No cell shows two parts asked at one open.
        let [(idx, part)] = &asked[..] else {
            return Ok(());
        };
        if waiting.iter().any(|(_, w)| Rc::ptr_eq(w, part)) || !self.part_reads_a_second_time(st, *idx, part)? {
            return Ok(());
        }
        assume(ENTRY);
        // A find that answers no row leaves the refresh asked, for main's path.
        if !self.nav_find(part, "=>")? {
            return Ok(());
        }
        part.borrow_mut().refresh.cancel();
        {
            let mut p = part.borrow_mut();
            p.window.clear();
            p.stale = false;
            p.landing_first = true;
        }
        let r = self.populate_window(part);
        {
            let mut p = part.borrow_mut();
            p.landing_first = false;
            p.window_from_start = true;
        }
        // A SingleInstance codeunit the read writes keeps what it adds after this test.
        self.mark_singletons();
        r
    }

    /// Marks every SingleInstance codeunit of the session: the runs above may have written any of them, through any call.
    fn mark_singletons(&mut self) {
        let codeunits: Vec<usize> = self.singletons.keys().copied().collect();
        for codeunit in codeunits {
            self.mark_single_assumed(codeunit, ENTRY);
        }
    }

    /// Whether part control `idx` of `st` holds a ListPart with no SubPageLink, view or Provider, outside the FactBoxes.
    fn unlinked_list_part(&self, st: &St, idx: usize, part: &St) -> bool {
        let object = part.borrow().object as usize;
        let engine = self.engine();
        let control = &page_of(&engine, st).controls[idx];
        let linked = control
            .part_link
            .as_ref()
            .is_some_and(|l| !l.entries.is_empty() || l.view.is_some() || l.provider.is_some());
        !linked
            && !control.factbox
            && engine.object_facts[object].page_type == Some(al_ir::PageType::Other("listpart".into()))
    }

    /// Whether part `part` (control `idx` of `st`) is in the measured state after its first read.
    fn part_reads_a_second_time(&mut self, st: &St, idx: usize, part: &St) -> Result<bool, Signal> {
        {
            let p = part.borrow();
            let asked = p.updates_asked == 1 && p.refresh.asked_by_update_false();
            let on_row = p.open && p.cursor == Cursor::Row && !p.draft && !p.dirty;
            if !asked || !on_row {
                return Ok(false);
            }
        }
        // No cell shows the second read of a part with OnAfterGetCurrRecord, or with rows past the window.
        if !self.unlinked_list_part(st, idx, part) || self.declares(part, "onaftergetcurrrecord") {
            return Ok(false);
        }
        let rec = self.page_rec(part);
        let rows = self.view_rows(&rec, Self::WINDOW)?;
        if rows.len() >= Self::WINDOW {
            return Ok(false);
        }
        let Some(first) = rows.first() else {
            return Ok(false);
        };
        let first = self.table(&rec)?.primary_key(first);
        Ok(Self::same_key(&self.row_key(&rec)?, &first))
    }

    /// Host `st` is a Card the test opened with OpenView, still as opened, on a row, with no draft and nothing typed.
    fn card_open_view_as_opened(&self, st: &St) -> bool {
        self.card_open_view_on_row(st) && !st.borrow().dirty
    }

    /// The same, whatever was typed.
    fn card_open_view_on_row(&self, st: &St) -> bool {
        let s = st.borrow();
        self.engine.object_facts[s.object as usize].page_type == Some(al_ir::PageType::Card)
            && s.test_open_view()
            && s.still_as_opened()
            && s.cursor == Cursor::Row
            && !s.draft
    }

    /// The content fields of host `st` whose source is a call, outside a repeater, with no `Visible` on them or a group
    /// around them: (control, routine).
    fn fields_computed_at_row_read(&self, st: &St) -> Vec<(usize, usize)> {
        let engine = self.engine();
        let controls = &page_of(&engine, st).controls;
        let plain = |mut at: usize| loop {
            let c = &controls[at];
            if c.kind == ir::ControlKind::Repeater || c.props.iter().any(|(n, _)| n == "visible") {
                break false;
            }
            match c.parent {
                Some(p) => at = p,
                None => break true,
            }
        };
        controls
            .iter()
            .enumerate()
            .filter_map(|(i, c)| match c.binding {
                ir::Binding::Expr(r) if c.kind == ir::ControlKind::Field && c.expr_call && !c.factbox && plain(i) => {
                    Some((i, r))
                }
                _ => None,
            })
            .collect()
    }
}
