//! A ListPart whose `CurrPage.Update(false)` is asked while its host reads its row at the open, before the part's first
//! read, reads its whole view a second time (al-runner issue 10668, open item 2, from 10656; the runner read it once).
//! Served as steps (maintainer's design on al-runner PR 10673, 2026-12-18), under assumption
//! `host-open-read-part-finds-again` until the probes are pinned. Cells: pages/onopenpage-moves-rec/OpenFirstRowWhich.al
//! (corpus PRs 2072, 2157, 2191), the same on BC 27.5, 28.5 and 29.0; line numbers below are of corpus master 4e1ff9528.
//!
//! - **The ask** (:1201, from the host's OnAfterGetRecord): one `Update(false)` of the part
//!   before its first read (`note_host_row_read_before_parts`). Who asks, and through how many calls, is no part of
//!   it. An ask from a field's source (:1322) is not served: field sources run when read.
//! - **The second read** (:1201, :1412): after its open read the part finds `=>` and reads its window, with no
//!   OnAfterGetRecord before the find (`find_part_again_at_open`).
//!
//! Served on the test's own OpenView of a Card whose object the session opened before, each time with the test's OpenView:
//! one unlinked ListPart outside the FactBoxes asked, without OnAfterGetCurrRecord, its view inside one window, Rec on its
//! first row. Every other state keeps main's path: no cell shows the session's first open, a linked part, another host type
//! or two asks. Field sources of the host run when read, as on main (al-runner PR 10673).

use super::*;
use al_builtins::assumptions::{Assumption, assume};

const ENTRY: Assumption = Assumption::HostOpenReadPartFindsAgain;

impl Session {
    /// The parts of host `st` are about to read at its open: notes which of them had one `Update(false)` asked.
    pub(super) fn note_host_row_read_before_parts(&mut self, st: &St) {
        let object = st.borrow().object;
        let parts = st.borrow().parts.clone();
        if parts.is_empty() {
            return;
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
            return;
        }
        for (_, part) in parts {
            let mut p = part.borrow_mut();
            p.asked_before_first_read = p.updates_asked == 1 && p.refresh.asked_by_update_false();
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
        // A SingleInstance codeunit the read writes keeps what it adds after this test.
        self.marking_single_writes(ENTRY, |s| s.read_part_again(part))
    }

    /// Finds `=>` in `part` and reads its window. A find that answers no row leaves the refresh asked, for main's path.
    fn read_part_again(&mut self, part: &St) -> Result<(), Signal> {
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
        let mut p = part.borrow_mut();
        p.landing_first = false;
        p.window.from_start = true;
        r
    }

    /// Whether part control `idx` of `st` holds a ListPart with no SubPageLink, view or Provider, outside the FactBoxes.
    pub(super) fn unlinked_list_part(&self, st: &St, idx: usize, part: &St) -> bool {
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
        if !self.unlinked_list_part(st, idx, part) || self.declares_or_ext_declares(part, "onaftergetcurrrecord") {
            return Ok(false);
        }
        let rec = self.page_rec(part);
        self.on_first_row_of_one_load(&rec)
    }

    /// Whether `rec` is on the first row of its view, and the view does not fill one load of rows.
    pub(super) fn on_first_row_of_one_load(&mut self, rec: &Rec) -> Result<bool, Signal> {
        let rows = self.view_rows(rec, load_size())?;
        if fills_a_load(rows.len()) {
            return Ok(false);
        }
        let Some(first) = rows.first() else {
            return Ok(false);
        };
        let first = self.table(rec)?.primary_key(first);
        Ok(Self::same_key(&self.row_key(rec)?, &first))
    }

    /// Host `st` is a Card the test opened with OpenView, still as opened, on a row, with no draft and nothing typed.
    fn card_open_view_as_opened(&self, st: &St) -> bool {
        let s = st.borrow();
        self.engine.object_facts[s.object as usize].page_type == Some(al_ir::PageType::Card)
            && s.test_open_view()
            && s.still_as_opened()
            && s.cursor == Cursor::Row
            && !s.draft
            && !s.dirty
    }
}
