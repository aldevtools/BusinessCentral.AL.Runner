//! A ListPart's `CurrPage.Update(false)` that the OnValidate of its host's page-variable control asked for: the part reads its
//! rows again after the OnValidate (al-runner issue 10401: Base Application's page 99000887 "Work Center Load", whose View by
//! control calls `SetLines` of its lines part, page 99000888, which empties the part's temporary table, takes the new period
//! type and calls `CurrPage.Update(false)`; the part serves its rows from the Date table in OnFindRecord and OnNextRecord).
//! The runner left the asked refresh unrun, so the part kept the rows of the old period type.
//!
//! Measured by corpus PR 2007 (pages/parts/PartRefillFromHostVariable.al, codeunit 69434 "PAG RH Refill Tests",
//! on BC 27.5, 28.5 and 29.0): after the OnValidate the part reads the row it stands on (`R30`), asks OnFindRecord(`=>`),
//! then reads its window from that row exactly as its open read does after its own Find: on down to 20 rows, the first row
//! again, back up with OnNextRecord(-1) to 20 rows before it, and nothing more without OnAfterGetCurrRecord
//! (`RunModal_LengthTenOnDayThirty_PartShowsNextStart` `U(V/10):10;R30;F(=>)=Y:31;R31;N(1)=1:41;...;R31;N(-1)=-1:21;...;N(-1)=0:1;`,
//! `RunModal_LengthTwoOnDayHundredOfTwoHundred_FullWindows` 20 rows each way). So the refill runs the open read
//! (`rows.rs` `populate_window`) after its `=>`; that read lets a part's short window with rows before it through while
//! `HostRefill::Reading` (`read_rows_before_the_first`).
//!
//! Served only for the measured shape, under assumption `part-refill-from-host-variable` until the probe is pinned: a
//! top-level ListPlus host on a stored row, opened by the test's OpenEdit or run by `Page.RunModal(Id, Rec)` under a
//! ModalPageHandler; a control bound to a page variable whose OnValidate asked one `Update(false)` of the part and no
//! refresh of the host; an unlinked ListPart over a temporary table, not editable, without insert or delete, with
//! OnFindRecord, OnNextRecord and OnAfterGetRecord and without OnAfterGetCurrRecord, no extension or subscriber; the test's
//! calls since the host opened only that control's SetValue and value reads of the part. The same part and ask after other
//! calls is refused; any other part keeps main's path. After a refill the test may read the part's values, move the part
//! once by Next, Previous or First, set the same control again, and OK or Close the host (`refuse_after_host_refill`).
//!
//! Entry points: `note_part_update_in_host_validate` (by `pageops.rs` `ask_update_refresh`), `part_updates_in_validate`
//! and `refill_parts_after_host_validate` (by `controls.rs` `refresh_after_validate`), `refuse_after_host_refill` (by
//! `dirty_step.rs`), `read_refilled_parts_on_close` (by `open/close.rs` `close_with`).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

const ENTRY: Assumption = Assumption::PartRefillFromHostVariable;

/// Where a part stands with a refill asked by its host's control.
#[derive(Debug, Clone, Default)]
pub enum HostRefill {
    #[default]
    None,
    /// The part reads its window for the refill now.
    Reading,
    /// The part was refilled after the OnValidate of a host control.
    Done(Refilled),
}

/// What a refilled part notes for the calls after it.
#[derive(Debug, Clone)]
pub struct Refilled {
    /// The host control whose OnValidate asked for the refill.
    control: usize,
    /// The test moved the part since.
    moved: bool,
    /// A move is measured from the rows the refill read: not after a short first window whose step back stopped at 20 rows.
    moves_measured: bool,
    /// The key of the row the part read last; `None`: the row it stands on.
    last_read: Option<Vec<Value>>,
}

/// The refusal of a call the probe does not make after a refill.
const AFTER_REFILL: &str = "a test call after a ListPart read its rows again for the CurrPage.Update(false) a host control's \
     OnValidate asked for, other than a value read of the part, one Next, Previous or First of the part, SetValue of the same \
     control, OK or Close (not pinned)";

impl Session {
    /// Part `st` asked for `CurrPage.Update(save)`: inside a control's OnValidate of its top-level host, the host's running
    /// OnValidate notes it.
    pub(super) fn note_part_update_in_host_validate(st: &St, save: bool) {
        let Some((host, idx)) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, i)| h.upgrade().map(|h| (h, *i)))
        else {
            return;
        };
        let mut h = host.borrow_mut();
        if h.host.is_none()
            && let Some(running) = h.control_onvalidate.as_mut()
        {
            running.part_updates.push((idx, save));
        }
    }

    /// The parts' `CurrPage.Update` calls of the control OnValidate of `st` that just returned without an error.
    pub(super) fn part_updates_in_validate(st: &St) -> Vec<(usize, bool)> {
        let s = st.borrow();
        let ran = s.filters_before_validate.as_ref().and_then(|v| v.ran.as_ref());
        ran.map(|r| r.part_updates.clone()).unwrap_or_default()
    }

    /// After the OnValidate of control `idx` of `host` returned, which asked `part_updates`: each part of the measured shape
    /// reads its rows again (see the module); `host_refreshed`: the OnValidate asked for the host's own refresh or saved it.
    pub(super) fn refill_parts_after_host_validate(
        &mut self,
        host: &St,
        idx: usize,
        part_updates: &[(usize, bool)],
        host_refreshed: bool,
    ) -> Result<(), Signal> {
        let parts = host.borrow().parts.clone();
        for (part_idx, part) in parts {
            let asked: Vec<bool> = part_updates
                .iter()
                .filter(|(p, _)| *p == part_idx)
                .map(|(_, s)| *s)
                .collect();
            if asked.is_empty() || !self.refill_part_shape(host, part_idx, &part) {
                continue;
            }
            if asked != [false] || host_refreshed || !self.refill_host_measured(host, idx, part_idx) {
                return unsupported(
                    "a ListPart that serves its rows from OnFindRecord asked CurrPage.Update in a host control's OnValidate, \
                     on a host, a route, an Update or after test calls the probe does not measure (not pinned)",
                );
            }
            self.refill_part(&part, idx)?;
        }
        Ok(())
    }

    /// The part's shape: an unlinked ListPart over a temporary table that shows no new line, with OnFindRecord, OnNextRecord
    /// and OnAfterGetRecord and without OnAfterGetCurrRecord, no extension or subscriber, open on a stored row it holds no edit
    /// of (`PAG RH Period Part`, page 69431; Base Application's "Work Center Load Lines").
    fn refill_part_shape(&self, host: &St, part_idx: usize, part: &St) -> bool {
        let engine = self.engine();
        let linked = page_of(&engine, host).controls[part_idx]
            .part_link
            .as_ref()
            .is_some_and(|l| !l.entries.is_empty() || l.provider.is_some());
        let object = part.borrow().object as usize;
        let page = page_of(&engine, part);
        let list_part = engine.object_facts[object]
            .page_type
            .as_ref()
            .is_some_and(|t| t.lower() == "listpart");
        let code =
            page.extensions.is_empty() && page.ext_triggers.is_empty() && !engine.events.any_subscriber_of(object);
        let triggers = ["onfindrecord", "onnextrecord", "onaftergetrecord"]
            .iter()
            .all(|t| self.declares(part, t))
            && !self.declares(part, "onaftergetcurrrecord");
        let declared = |name: &str, value: &str| {
            let mut found = engine.program.objects[object]
                .properties
                .iter()
                .filter(|(k, _)| k.eq_ignore_ascii_case(name));
            matches!((found.next(), found.next()), (Some((_, v)), None) if v.trim().eq_ignore_ascii_case(value))
        };
        let properties = declared("sourcetabletemporary", "true")
            && ["editable", "insertallowed", "deleteallowed"]
                .iter()
                .all(|p| declared(p, "false"));
        let p = part.borrow();
        !linked
            && list_part
            && code
            && triggers
            && properties
            && p.open
            && p.cursor == Cursor::Row
            && !p.draft
            && !p.dirty
    }

    /// The host side of the measured shape: a top-level ListPlus page on a stored row, opened by the test's OpenEdit or run by
    /// `Page.RunModal(Id, Rec)` under a ModalPageHandler; control `idx` is bound to a page variable; the test's calls since the
    /// open are SetValue of that control and value reads of part `part_idx`, the running SetValue last.
    fn refill_host_measured(&self, host: &St, idx: usize, part_idx: usize) -> bool {
        let engine = self.engine();
        let object = host.borrow().object as usize;
        let list_plus = engine.object_facts[object].page_type == Some(ir::PageType::ListPlus);
        let variable = matches!(page_of(&engine, host).controls[idx].binding, ir::Binding::Var(_));
        let h = host.borrow();
        let route = h.test_open_edit() || (h.still_as_opened() && h.static_run_modal_with_record());
        // The test's own writes between the calls (`tree_calls_unknown`) are no fact here: the refill asks the part's triggers
        // again, and the probe's handlers take their log between the calls.
        let calls = super::pinned_shape::tree_calls_all_kept(&h)
            && h.tree_calls.iter().all(|c| match (c.part, c.call) {
                (None, TestCall::Write(i)) => i == idx,
                (Some(p), TestCall::Read) => p == part_idx,
                (Some(p), TestCall::Other(m)) => p == part_idx && Self::field_read(m),
                _ => false,
            })
            && h.tree_calls.last().is_some_and(|c| c.part.is_none());
        list_plus && variable && route && calls && h.cursor == Cursor::Row && !h.draft && !h.dirty
    }

    /// Part `part` reads the row it stands on, asks OnFindRecord(`=>`) and reads its window from the row found as its open read
    /// does (see the module).
    fn refill_part(&mut self, part: &St, control: usize) -> Result<(), Signal> {
        assume(ENTRY);
        part.borrow_mut().refresh.cancel();
        self.page_trigger(part, "onaftergetrecord", vec![])?;
        if !self.nav_find(part, "=>")? {
            return unsupported(
                "OnFindRecord('=>') finds no row when a ListPart reads its rows again for a host control's OnValidate (not pinned)",
            );
        }
        {
            let mut p = part.borrow_mut();
            p.window.clear();
            p.stale = false;
            p.landing_first = true;
            p.host_refill = HostRefill::Reading;
        }
        let r = self
            .populate_window(part)
            .and_then(|()| self.row_key(&self.page_rec(part)));
        let mut p = part.borrow_mut();
        p.landing_first = false;
        p.window_from_start = true;
        // An error of the part's triggers ends the refill: no read after it counts as the refill's.
        if r.is_err() {
            p.host_refill = HostRefill::None;
        }
        drop(p);
        let stands_on = r?;
        let mut p = part.borrow_mut();
        // The read ends on the top row it holds (`RunModal_LengthTenOnDayThirty_PartShowsNextStart` `...;R1;N(-1)=0:1;`).
        let last_read = p.window.first().map(|w| w.key.clone());
        let above = p.window.iter().position(|w| Self::same_key(&w.key, &stands_on));
        let moves_measured = p.window_held_above.is_some() || above.is_some_and(|n| n < Self::WINDOW);
        p.host_refill = HostRefill::Done(Refilled {
            control,
            moved: false,
            moves_measured,
            last_read,
        });
        Ok(())
    }

    /// Host `host` closes: a part it refilled reads the row it stands on when it read another row last, as BC's client does at
    /// any close (`RunModal_LengthTenOnDayThirty_PartShowsNextStart` `after` `R31;`, `RunModal_LengthTenThenNext` `R41;`,
    /// `RunModal_LengthTenThenFirst` empty; corpus PR 1823 testpage/PnF06FindListMoves.al
    /// WD_DayHost_RunModal_PartOpen_CloseReadsTheRowItStandsOn `R30;` after the open read). Before the host's close triggers,
    /// whose order against this read is not measured: a host that declares them is refused.
    pub(super) fn read_refilled_parts_on_close(&mut self, host: &St) -> Result<(), Signal> {
        let parts = host.borrow().parts.clone();
        for (_, part) in parts {
            let HostRefill::Done(done) = std::mem::take(&mut part.borrow_mut().host_refill) else {
                continue;
            };
            let stands_on = self.row_key(&self.page_rec(&part))?;
            if done.last_read.is_none_or(|k| Self::same_key(&k, &stands_on)) {
                continue;
            }
            if self.declares(host, "onqueryclosepage") || self.declares(host, "onclosepage") {
                return unsupported(
                    "a host with OnQueryClosePage or OnClosePage closes after its ListPart read its rows again for a host \
                     control's OnValidate (the order of the part's read and those triggers is not measured)",
                );
            }
            self.page_trigger(&part, "onaftergetrecord", vec![])?;
        }
        Ok(())
    }

    /// After a part of the page tree of `st` was refilled, only the calls the probe makes after it are let through (see the
    /// module); `call` is the test's call on `st`.
    pub(super) fn refuse_after_host_refill(&self, st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        let (root, part) = Self::tree_root(st);
        let refilled = root
            .borrow()
            .parts
            .iter()
            .find_map(|(i, c)| match &c.borrow().host_refill {
                HostRefill::Done(done) => Some((*i, done.control, done.moved || !done.moves_measured)),
                _ => None,
            });
        let (Some((refilled, host_control, moved)), Some(call)) = (refilled, call) else {
            return Ok(());
        };
        let on_part = part == Some(refilled);
        let let_through = match call {
            TestCall::Read => on_part,
            TestCall::Other(m) if Self::field_read(m) => on_part,
            // Next and Previous move in the rows the refill read and read nothing (`RunModal_LengthTenThenNext`,
            // `RunModal_LengthTenThenPrevious`, `RunModal_FullWindows_ThenNext` and `_ThenPrevious`: `Next:Yes|41|`); First ends on
            // the row it read last (`RunModal_LengthTenThenFirst` `First:Yes|1|`, `RunModal_FullWindows_ThenFirst` up to `R1;`).
            TestCall::Page(m @ (PageMethod::Next | PageMethod::Previous | PageMethod::First)) if on_part && !moved => {
                if let HostRefill::Done(done) = &mut st.borrow_mut().host_refill {
                    done.moved = true;
                    if m == PageMethod::First {
                        done.last_read = None;
                    }
                }
                true
            }
            TestCall::Write(i) => part.is_none() && i == host_control && !moved,
            TestCall::Page(PageMethod::OK | PageMethod::Close) => part.is_none(),
            // The OK action's Invoke right after `OK()`.
            TestCall::Other(PageMethod::Invoke) => {
                let calls = &root.borrow().tree_calls;
                part.is_none()
                    && calls.len() >= 2
                    && calls[calls.len() - 2].part.is_none()
                    && calls[calls.len() - 2].call == TestCall::Page(PageMethod::OK)
            }
            _ => false,
        };
        if let_through { Ok(()) } else { unsupported(AFTER_REFILL) }
    }
}
