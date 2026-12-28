//! A temporary ListPart with OnAfterGetRecord alone, whose rows a procedure fills again inside the OnValidate of its host's
//! page-variable control, or whose own `CurrPage.Update` that procedure asked: the part reads its rows again after the
//! OnValidate, as its open read does (al-runner issue 12354).
//!
//! Measured by corpus PR 3010 (pages/parts/PartReadAfterHostVariableRebuild.al, codeunit 68602 "PAG VR Tests"), the same on
//! BC 27.5, 28.5 and 29.0: `OpenCard_NoUpdate_RereadsTheNewRow`, `OpenCard_ThreeRows_ReadsAllThenTheFirst`,
//! `OpenCard_OneRowBecomesNone_ShowsNoRow`, `OpenCard_KeptRowsNoUpdate_KeepsTheOldFigure`. Assumption
//! `part-reread-after-host-variable-rebuild` until that probe is pinned. A part with OnFindRecord and OnNextRecord is
//! `part_refill_from_host.rs`'s.

use super::part_refill_from_host::{AsksInHostCall, HostRefill, RefillFrom};
use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// Before a control's OnValidate of `host`: the change counter of the store of each part over a temporary table.
    pub(super) fn temporary_part_marks(&mut self, host: &St) -> Vec<(usize, u64)> {
        let parts = host.borrow().parts.clone();
        let mut marks = Vec::new();
        for (idx, part) in &parts {
            if !self.has_source(part) {
                continue;
            }
            let rec = self.page_rec(part);
            if rec.borrow().temporary {
                marks.push((*idx, self.store_changes(&rec)));
            }
        }
        marks
    }

    /// After the OnValidate of control `idx` of `host` returned: each part of the measured shape whose rows it wrote (`marks`,
    /// `temporary_part_marks`) or whose `CurrPage.Update` it asked (`part_updates`) reads them again. `host_refreshed`: the
    /// OnValidate asked for the host's own refresh or saved it; that, and every other shape, keeps main's path.
    pub(super) fn reread_rebuilt_parts(
        &mut self,
        host: &St,
        idx: usize,
        part_updates: &[(usize, bool)],
        marks: &[(usize, u64)],
        host_refreshed: bool,
    ) -> Result<(), Signal> {
        if host_refreshed || !self.rebuild_host_measured(host, idx) {
            return Ok(());
        }
        let parts = host.borrow().parts.clone();
        for (part_idx, part) in &parts {
            let Some(&(_, mark)) = marks.iter().find(|(i, _)| i == part_idx) else {
                continue;
            };
            let asks: Vec<bool> = part_updates
                .iter()
                .filter(|(i, _)| i == part_idx)
                .map(|(_, save)| *save)
                .collect();
            // None, one `Update(false)` or `Update(true)`, or two `Update(false)`: the cells' calls.
            if !matches!(asks[..], [] | [_] | [false, false]) || !self.rebuild_part_measured(host, *part_idx, part) {
                continue;
            }
            let rec = self.page_rec(part);
            if asks.is_empty() && self.store_changes(&rec) == mark {
                continue;
            }
            assume(Assumption::PartRereadAfterHostVariableRebuild);
            self.reread_rebuilt_part(part)?;
        }
        Ok(())
    }

    /// A top-level Card on a stored row it holds no edit of, opened by the test's OpenEdit, trapped at `Page.Run(Id, Rec)` or
    /// trapped at a page variable's `Run()` after SetTableView and SetRecord, control `idx` bound to a page variable, and since
    /// the open only value reads, SetValue and action Invokes of the host and value reads, First and Next of its parts
    /// (`Full_RunVariable_RereadsTheNewRow`, `Full_ActionBeforeSet_RereadsTheNewRow`).
    fn rebuild_host_measured(&self, host: &St, idx: usize) -> bool {
        let engine = self.engine();
        let object = host.borrow().object as usize;
        let card = engine.object_facts[object].page_type == Some(ir::PageType::Card);
        let variable = matches!(page_of(&engine, host).controls[idx].binding, ir::Binding::Var(_));
        let h = host.borrow();
        let calls = super::pinned_shape::tree_calls_all_kept(&h)
            && h.tree_calls.iter().all(|c| match (c.part, c.call) {
                (None, TestCall::Write(_) | TestCall::Read) => true,
                (Some(_), TestCall::Read | TestCall::Page(PageMethod::First | PageMethod::Next)) => true,
                (None, TestCall::Other(PageMethod::Invoke)) => true,
                (_, TestCall::Other(m)) => Self::field_read(m),
                _ => false,
            });
        card && variable
            && h.host.is_none()
            && (h.test_open_edit() || h.trapped_static_run_with_record() || h.trapped_run_after_view_and_record())
            && calls
            && h.cursor == Cursor::Row
            && !h.draft
            && !h.dirty
    }

    /// An open ListPart over a temporary table with OnAfterGetRecord and without OnFindRecord, OnNextRecord and
    /// OnAfterGetCurrRecord and no subscriber, holding no edit and no new line; its control has no Provider and no
    /// SubPageView. Its page extensions add no code the read runs (`extensions_add_no_read_code`).
    fn rebuild_part_measured(&self, host: &St, part_idx: usize, part: &St) -> bool {
        let engine = self.engine();
        let link_measured = page_of(&engine, host).controls[part_idx]
            .part_link
            .as_ref()
            .is_none_or(|l| l.provider.is_none() && l.view.is_none());
        let object = part.borrow().object as usize;
        let page = page_of(&engine, part);
        let list_part = engine.object_facts[object]
            .page_type
            .as_ref()
            .is_some_and(|t| t.lower() == "listpart");
        let triggers = self.declares(part, "onaftergetrecord")
            && ["onfindrecord", "onnextrecord", "onaftergetcurrrecord"]
                .iter()
                .all(|t| !self.declares(part, t));
        let p = part.borrow();
        link_measured
            && list_part
            && triggers
            && Self::extensions_add_no_read_code(&engine, page)
            && !engine.events.any_subscriber_of(object)
            && p.open
            && !p.draft
            && !p.dirty
    }

    /// The page's extensions set no page property and have no page trigger and no subscriber: the triggers the read runs are
    /// the part's own. Their added and modified controls decide nothing in it (`Full_OpenEdit_RereadsTheNewRow`, page
    /// extension 68605 "PAG VR Ext Part Ext": an added field and a `modify` with a trigger).
    fn extensions_add_no_read_code(engine: &crate::Engine, page: &ir::Page) -> bool {
        page.ext_triggers.is_empty()
            && page
                .extensions
                .iter()
                .all(|ext| engine.program.objects[*ext].properties.is_empty() && !engine.events.any_subscriber_of(*ext))
    }

    /// The part reads from the row it stands on as its open read does: below the view's first row it reads that row once
    /// more first and steps back over the rows above it after the window (`OpenCard_OnSecondRow_StaysOnIt`
    /// `R2=202;R2=202;R3=203;R2=202;R1=201;`). A view with no row reads nothing
    /// (`OpenCard_OneRowBecomesNone_ShowsNoRow`).
    fn reread_rebuilt_part(&mut self, part: &St) -> Result<(), Signal> {
        part.borrow_mut().refresh.cancel();
        let rec = self.page_rec(part);
        let used = self.ret_used;
        let view = self.view_rows(&rec, 1);
        self.ret_used = used;
        if view?.is_empty() {
            let fresh = self.initial_fields(rec.borrow().table as usize);
            rec.borrow_mut().fields = fresh;
            let mut p = part.borrow_mut();
            p.cursor = Cursor::None;
            p.window.clear();
            p.window.from_start = false;
            p.stale = false;
            drop(p);
            // A part that takes a new line stands on it (value 0).
            if !self.part_takes_no_line(part) {
                self.part_blank_line(part, 1)?;
            }
            return Ok(());
        }
        let key = self.row_key(&rec)?;
        let below_first = part
            .borrow()
            .window
            .first()
            .is_some_and(|w| !Self::same_key(&w.key, &key));
        {
            let mut p = part.borrow_mut();
            p.window.clear();
            p.stale = false;
            p.landing_first = true;
            p.host_refill = HostRefill::Reading;
        }
        let r = self.read_window_from_row(part, below_first);
        let mut p = part.borrow_mut();
        p.landing_first = false;
        p.window.from_start = true;
        // With more than one row the host's close reads the row the part stands on (`OpenCard_ThreeRows_ReadsAllThenTheFirst`
        // `close` `R2=202;`); with one row it reads nothing.
        p.host_refill = if r.is_ok() && p.window.len() > 1 {
            HostRefill::Done(RefillFrom::Validate, AsksInHostCall::default())
        } else {
            HostRefill::None
        };
        r
    }

    fn read_window_from_row(&mut self, part: &St, below_first: bool) -> Result<(), Signal> {
        if below_first {
            self.page_trigger(part, "onaftergetrecord", vec![])?;
        }
        self.populate_window(part)?;
        if below_first && self.nav_next(part, -1)? {
            let forward = part.borrow_mut().window.take();
            self.read_rows_before_the_first(part, forward, false)?;
        }
        Ok(())
    }
}
