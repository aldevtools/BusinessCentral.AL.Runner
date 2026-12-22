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
//!   nothing; after the host read its row again, or changed state, the read is refused
//!   (`field_value_run_at_open`), since the source already ran and main's path would run it a second time.
//!
//! Served on the test's own OpenView of a Card whose object the session opened before, a part with no SubPageLink whose
//! Rec stands on the first row of its view. Every other state keeps main's path: no cell shows the session's first open,
//! a linked part, another host type or two asks.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

const ENTRY: Assumption = Assumption::HostOpenReadPartFindsAgain;

impl Session {
    /// The parts of host `st` are about to read at its open: notes which of them had one `Update(false)` asked, and runs the
    /// sources of the host's content fields, which BC computes as the host reads its row (:1551).
    pub(super) fn note_host_row_read_before_parts(&mut self, st: &St) -> Result<(), Signal> {
        let object = st.borrow().object;
        if st.borrow().parts.is_empty() {
            return Ok(());
        }
        let opened_before = !self.pages.host_objects_opened.insert(object);
        st.borrow_mut().object_opened_before = opened_before;
        if !opened_before || !self.card_open_view_as_opened(st) {
            return Ok(());
        }
        for (idx, r) in self.fields_computed_at_row_read(st) {
            assume(ENTRY);
            let value = self.control_routine(st, idx, r)?;
            st.borrow_mut().fields_run_at_open.push((idx, value));
        }
        if !st.borrow().fields_run_at_open.is_empty() {
            let rec = self.page_rec(st).borrow().fields.to_vec();
            st.borrow_mut().rec_at_fields_run = rec;
        }
        let parts = st.borrow().parts.clone();
        for (_, part) in parts {
            let mut p = part.borrow_mut();
            p.asked_before_first_read = p.updates_asked == 1 && p.refresh.asked_by_update_false();
        }
        Ok(())
    }

    /// The value of control `idx` of `st` when its source ran at the open (`note_host_row_read_before_parts`); `None` for
    /// every other control. Refused once the host read its row again or left the state it opened in.
    pub(super) fn field_value_run_at_open(&self, st: &St, idx: usize) -> Result<Option<Value>, Signal> {
        let value = {
            let s = st.borrow();
            let Some((_, value)) = s.fields_run_at_open.iter().find(|(i, _)| *i == idx) else {
                return Ok(None);
            };
            value.clone()
        };
        let row_changed = !Self::same_values(&st.borrow().rec_at_fields_run, &self.page_rec(st).borrow().fields);
        // A SetValue that leaves the row as it was keeps the value (:2920), so what was typed is not asked about here.
        if st.borrow().row_read_since_open_fields || row_changed || !self.card_open_view_on_row(st) {
            return unsupported(
                "reading a TestPage field whose source ran at the open, after the page read its row again or changed state \
                 (al-runner issue 10668)",
            );
        }
        assume(ENTRY);
        Ok(Some(value))
    }

    /// At the end of the open of `st`, before main's refresh of the parts its code asked: each part that had one
    /// `Update(false)` asked before its first read, and none since, reads again from `OnFindRecord('=>')`. `waiting`: the
    /// parts whose refresh was asked before the host read its row; they keep main's path.
    pub(super) fn find_part_again_at_open(&mut self, st: &St, waiting: &[(usize, St)]) -> Result<(), Signal> {
        if !st.borrow().object_opened_before || !self.card_open_view_as_opened(st) {
            return Ok(());
        }
        let parts = st.borrow().parts.clone();
        for (idx, part) in parts {
            if waiting.iter().any(|(_, w)| Rc::ptr_eq(w, &part)) || !self.part_reads_a_second_time(st, idx, &part)? {
                continue;
            }
            assume(ENTRY);
            // A SingleInstance codeunit the part's triggers write keeps what the second read adds after this test.
            for codeunit in self.codeunits_of(&part) {
                self.mark_single_assumed(codeunit, ENTRY);
            }
            part.borrow_mut().refresh.cancel();
            if !self.nav_find(&part, "=>")? {
                return unsupported("the second read at the open of a part whose Update was asked found no row");
            }
            {
                let mut p = part.borrow_mut();
                p.window.clear();
                p.stale = false;
                p.landing_first = true;
            }
            let r = self.populate_window(&part);
            let mut p = part.borrow_mut();
            p.landing_first = false;
            p.window_from_start = true;
            r?;
        }
        Ok(())
    }

    /// Whether part `part` (control `idx` of `st`) is in the measured state after its first read.
    fn part_reads_a_second_time(&mut self, st: &St, idx: usize, part: &St) -> Result<bool, Signal> {
        let object = part.borrow().object as usize;
        let linked = page_of(&self.engine(), st).controls[idx]
            .part_link
            .as_ref()
            .is_some_and(|l| !l.entries.is_empty() || l.view.is_some() || l.provider.is_some());
        {
            let p = part.borrow();
            let asked = p.asked_before_first_read && p.updates_asked == 1 && p.refresh.asked_by_update_false();
            let on_row = p.open && p.cursor == Cursor::Row && !p.draft && !p.dirty;
            if linked || !asked || !on_row {
                return Ok(false);
            }
        }
        if self.engine.object_facts[object].page_type != Some(al_ir::PageType::Other("listpart".into())) {
            return Ok(false);
        }
        let rec = self.page_rec(part);
        let Some(first) = self.view_rows(&rec, 1)?.into_iter().next() else {
            return Ok(false);
        };
        let first = self.table(&rec)?.primary_key(&first);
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

    /// The codeunits the routines and globals of the page `part` runs are declared with.
    fn codeunits_of(&self, part: &St) -> Vec<usize> {
        let engine = self.engine();
        let object = &engine.program.objects[part.borrow().object as usize];
        let locals = object.routines.iter().flat_map(|r| r.locals.iter()).map(|l| &l.ty);
        let mut found: Vec<usize> = locals
            .chain(object.globals.iter().map(|g| &g.ty))
            .filter_map(|ty| match ty {
                al_builtins::value::RtType::Codeunit(c) => Some(*c as usize),
                _ => None,
            })
            .collect();
        found.sort_unstable();
        found.dedup();
        found
    }
}
