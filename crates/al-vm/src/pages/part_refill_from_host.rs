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
//! Served for the measured shapes, under assumption `part-refill-from-host-variable` until the probe is pinned
//! (`refill_parts_after_host_validate`): a top-level ListPlus or Card host on a stored row, on a route of the cells
//! (OpenEdit, OpenView, `TestPage.Trap` with `Page.Run(Id, Rec)`, `Page.RunModal` with and without a record); a control
//! bound to a page variable whose OnValidate asked one part's `Update` (one `Update(false)` or `Update(true)`, or two
//! `Update(false)`) and no refresh of the host; an unlinked ListPart over a temporary table, not editable, without
//! insert or delete, with OnFindRecord, OnNextRecord and OnAfterGetRecord and without OnAfterGetCurrRecord, no
//! extension or subscriber; the test's calls since the host opened only value reads and SetValue of the host's controls
//! and value reads and Next of the part. The host's OnAfterGetCurrRecord, close triggers, a second part and an
//! extension's validate triggers of the control are measured. Every other shape keeps main's path: the part is not read
//! again. After a refill the test's calls run as they do after the open read (the cells read nothing at value reads and
//! writes of the host and at Next, Previous, First and Last of the part); the host's Next whose OnAfterGetRecord asks
//! the part's Update refills it again (`refill_part_after_host_next`), and the host's close reads the row the part
//! stands on (`read_refilled_parts_on_close`). After the second read at the open (`part_refill_at_open.rs`), on the cell
//! whose host's moves were measured (probe PR 2118), the host's moves refill the part from the host's OnAfterGetRecord,
//! before the move reads its parts, as the read's asks and its write to the part's rows decide (probe PRs 2126 and 2146;
//! `refill_part_after_host_read`).
//!
//! Entry points: `note_part_update_in_host_validate` (by `pageops.rs` `ask_update_refresh`), `part_updates_in_validate`
//! and `refill_parts_after_host_validate` (by `controls.rs` `refresh_after_validate`), `refill_part_after_host_next` (by
//! `parts.rs` `refresh_parts_asked_by_host`), `refill_part_after_host_read` (by `pages.rs` `page_trigger`),
//! `end_host_move_refills` (by `pageops.rs` `page_method`), `read_refilled_parts_on_close` (by `open/close.rs` `close_with`).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

const ENTRY: Assumption = Assumption::PartRefillFromHostVariable;

/// Where a part stands with a refill asked by its host's control.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum HostRefill {
    #[default]
    None,
    /// The part reads its window for the refill now.
    Reading,
    /// The part was refilled (`refill_part`): its host's close reads the row it stands on (`read_refilled_parts_on_close`)
    /// after the calls of the test the refill's cells measured.
    Done(RefillFrom),
}

/// What asked the refill that left a part `HostRefill::Done`: the cells of each measured other calls after it.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RefillFrom {
    /// The OnValidate of a host control, or the host's Next after it (this module).
    Validate,
    /// The host's OnAfterGetRecord at its open (`part_refill_at_open.rs`), on a cell whose host's moves after it no cell
    /// measured.
    Open,
    /// The same on the cell whose host's moves after it were measured (`part_open_pins.rs` `OpenRead::SecondHostMoves`).
    OpenHostMoves,
    /// `OpenHostMoves`, served by the host's read of the move running now (`refill_part_after_host_read`): refilled, or left
    /// as it stood where its major reads nothing of it. The move's own reads of its parts leave the part alone (`parts.rs`
    /// `sync_parts_with`), and its end makes it `OpenHostMoves` again (`end_host_move_refills`).
    HostMoveRunning,
    /// The open of a part on the row its OnOpenPage left Rec on, and its second read there (`open/part_rec_row.rs`
    /// `open_part_on_moved_rec`, `part_refill_at_open.rs` `reread_moved_rec_part`).
    MovedRec,
    /// `MovedRec`, served by the host's read of the move running now (`part_refill_at_open.rs` `moved_rec_part_after_host_read`):
    /// read again, or left as it stood. As `HostMoveRunning`, the move's own reads of its parts leave it alone and its end
    /// makes it `MovedRec` again.
    MovedRecHostMove,
}

/// What a host's OnAfterGetRecord did to the rows of a part's temporary table (`part_rows_since`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum PartRows {
    /// Nothing was written to it.
    Kept,
    /// It holds no row now (the cells' procedure: `Rec.DeleteAll()`).
    Emptied,
    /// Any other write, or rows the store does not measure.
    Written,
}

impl HostRefill {
    /// The host's read of the move running now served the part (`RefillFrom::HostMoveRunning`).
    pub(super) fn refilled_in_running_move(self) -> bool {
        matches!(
            self,
            HostRefill::Done(RefillFrom::HostMoveRunning | RefillFrom::MovedRecHostMove)
        )
    }
}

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

    /// After the OnValidate of control `idx` of `host` returned, which asked `part_updates`: the one part that asked reads its
    /// rows again when its shape, its asks and the host are measured (see the module); `host_refreshed`: the OnValidate asked
    /// for the host's own refresh or saved it. Any other part, host, route or ask keeps main's path: the part is not read again.
    pub(super) fn refill_parts_after_host_validate(
        &mut self,
        host: &St,
        idx: usize,
        part_updates: &[(usize, bool)],
        host_refreshed: bool,
    ) -> Result<(), Signal> {
        let Some(&(part_idx, _)) = part_updates.first() else {
            return Ok(());
        };
        // One part asked: a second part that asked nothing is not read again (`RunModal_TwoPartHost_LengthTen_OtherPartNotRead`);
        // when two parts ask, the order of their reads is not measured.
        let asks: Vec<bool> = part_updates.iter().map(|(_, save)| *save).collect();
        if host_refreshed || part_updates.iter().any(|(p, _)| *p != part_idx) || !Self::asks_measured(&asks) {
            return Ok(());
        }
        let Some(part) = host
            .borrow()
            .parts
            .iter()
            .find(|(i, _)| *i == part_idx)
            .map(|(_, c)| c.clone())
        else {
            return Ok(());
        };
        if self.refill_part_shape(host, part_idx, &part) && self.refill_host_measured(host, idx, part_idx) {
            self.refill_part(&part, RefillFrom::Validate)?;
        }
        Ok(())
    }

    /// The part's `CurrPage.Update` calls the cells make, in order: one `Update(false)`, one `Update(true)`, which refills as
    /// `Update(false)`, and two `Update(false)`, which refill once (`RunModal_UpdateTrue_RefillsAsUpdateFalse`,
    /// `RunModal_TwoUpdates_RefillsOnce` and their OpenEdit cells: `U(S/10):10;R30;F(=>)=Y:31;...`). Three or more, or saves
    /// mixed with refreshes, are not measured.
    fn asks_measured(asks: &[bool]) -> bool {
        matches!(asks, [_] | [false, false])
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

    /// The host side of the measured shape: a top-level ListPlus or Card page on a stored row it holds no edit of, opened on a
    /// route of the cells (`opened_by_a_validate_cell_route`: OpenEdit, OpenView, `TestPage.Trap` with `Page.Run(Id, Rec)`,
    /// `Page.RunModal` with and without a record), control `idx` bound to a page variable; the test's calls since the open are
    /// value reads and SetValue of the host's controls, value reads and Next of part `part_idx`, the running SetValue last
    /// (`..._HostReadBeforeSet_SameRefill`, `..._HostWriteBeforeSet_SameRefill`, `..._PartNextBeforeSet_RefillReadsTheRowItStandsOn`).
    /// The host's OnAfterGetCurrRecord, OnQueryClosePage and OnClosePage, a second part and a page extension's OnBeforeValidate
    /// and OnAfterValidate of the control are measured (`..._CurrHost_LengthTen_HostCurrRecordNotAsked`, `_CloseHost_`,
    /// `_TwoPartHost_`, `_ExtHost_LengthTen_RefillAfterOnAfterValidate`).
    fn refill_host_measured(&self, host: &St, idx: usize, part_idx: usize) -> bool {
        let engine = self.engine();
        let object = host.borrow().object as usize;
        let page_type = matches!(
            engine.object_facts[object].page_type,
            Some(ir::PageType::ListPlus | ir::PageType::Card)
        );
        let variable = matches!(page_of(&engine, host).controls[idx].binding, ir::Binding::Var(_));
        let h = host.borrow();
        // The test's own writes between the calls (`tree_calls_unknown`) are no fact here: the refill asks the part's triggers
        // again, and the probe's handlers take their log between the calls.
        let calls = super::pinned_shape::tree_calls_all_kept(&h)
            && h.tree_calls.iter().all(|c| match (c.part, c.call) {
                (None, TestCall::Write(_) | TestCall::Read) => true,
                (None, TestCall::Other(m)) => Self::field_read(m),
                (Some(p), TestCall::Read | TestCall::Page(PageMethod::Next)) => p == part_idx,
                (Some(p), TestCall::Other(m)) => p == part_idx && Self::field_read(m),
                _ => false,
            })
            && h.tree_calls.last().is_some_and(|c| c.part.is_none());
        page_type
            && variable
            && h.opened_by_a_validate_cell_route()
            && calls
            && h.cursor == Cursor::Row
            && !h.draft
            && !h.dirty
    }

    /// The host moved by Next and its OnAfterGetRecord asked for the Update of part `part`, which a host control's OnValidate
    /// refilled before: the part reads its rows again as after that OnValidate (`OpenEdit_HostNextAfterSet_HostReadRefillsThePart`
    /// `hostnext` `Yes|31|U(G/10):1;R31;F(=>)=Y:31;R31;N(1)=1:41;...`), not as its open read (main's path, `parts.rs`
    /// `refresh_parts_asked_by_host`). Measured on a ListPlus host the test opened with OpenEdit or ran by `Page.RunModal(Id, Rec)`
    /// (`RunModal_HostNextAfterSet_HostReadRefillsThePart`, the same reads); `true` when it read.
    pub(super) fn refill_part_after_host_next(
        &mut self,
        host: &St,
        part_idx: usize,
        part: &St,
    ) -> Result<bool, Signal> {
        let measured = {
            let h = host.borrow();
            let object = h.object as usize;
            self.engine().object_facts[object].page_type == Some(ir::PageType::ListPlus)
                && h.still_as_opened()
                && (h.test_open_edit() || h.static_run_modal_with_record())
                && h.tree_calls
                    .last()
                    .is_some_and(|c| c.part.is_none() && c.call == TestCall::Page(PageMethod::Next))
        };
        // After the second read at the open, the host's read itself refills the part (`refill_part_after_host_read`).
        if part.borrow().host_refill != HostRefill::Done(RefillFrom::Validate)
            || !measured
            || !self.refill_part_shape(host, part_idx, part)
        {
            return Ok(false);
        }
        self.refill_part(part, RefillFrom::Validate)?;
        Ok(true)
    }

    /// The host's OnAfterGetRecord, run by a move of the test after the second read at the open, asked the part's `Update`
    /// again: the part reads the row it stands on, asks OnFindRecord(`=>`) and reads its window as after the open, before
    /// anything else of the move (probe PR 2118 pages/parts/PartOpenReadsTwiceAfterCalls.al, the same on each supported
    /// major: `OpenEdit_HostNextTwice_ThenClose` `Next` `Yes|B|30|U(G);R30;F(=>)=Y:30;W30;` and again to C,
    /// `OpenEdit_HostFirst_ThenClose`, `OpenEdit_HostLast_ThenClose`, `OpenEdit_HostGoToRecordSameRow_ThenClose`,
    /// `OpenEdit_HostNextThenGoToRecord_ThenClose` `GoToRecord(A)` the same once; a GoToRecord to the next row reads the host
    /// twice and the part after each, `OpenEdit_HostGoToRecordSecondRow_ThenClose`
    /// `Yes|B|30|U(G);R30;F(=>)=Y:30;W30;U(G);R30;F(=>)=Y:30;W30;`, and so does GoToKey, `OpenEdit_HostGoToKey_ThenClose`; a
    /// GoToRecord to a row the table does not hold answers No after three, `OpenEdit_HostGoToRecordMissingRow_ThenClose`
    /// `No|A|30|` and the same three times; Previous, First and Last after a Next once each,
    /// `OpenEdit_HostNextThenPrevious_ThenClose`; Next on the last row answers No and reads nothing,
    /// `OpenEdit_HostNextOnLastRow_ThenClose` `No|A|30|`; probe PR 2050 `OpenEdit_TwoHostRows_HostNextRefillsThePart`).
    /// Only on the cell the moves were measured on and after the calls they made (`part_refill_at_open.rs`
    /// `after_open_calls_measured`); otherwise main's path runs, and a close that then finds the part as a refill left it
    /// refuses (`read_refilled_parts_on_close`).
    /// `before`: `host_read_part_marks` taken before the host's OnAfterGetRecord ran.
    pub(super) fn refill_part_after_host_read(&mut self, host: &St, before: &[(usize, u64)]) -> Result<(), Signal> {
        let parts = Self::parts_served_by_host_moves(host);
        let asked = host.borrow_mut().open_read_asks.take_from_host_move_read();
        let moving = host.borrow().calls_after_open.last_is_host_move();
        if moving {
            self.moved_rec_part_after_host_read(host, &asked)?;
        }
        if parts.is_empty() || !moving || !Self::after_open_calls_measured(host, RefillFrom::OpenHostMoves) {
            return Ok(());
        }
        for (idx, part) in &parts {
            let asks: Vec<bool> = (asked.iter())
                .filter(|(p, _)| p == idx)
                .map(|(_, save)| *save)
                .collect();
            // The asks of the move's own read, on the part as the cells left it: one `Update(false)`
            // (`OpenEdit_HostNextTwice_ThenClose`); one, two or three `Update(false)` or `Update(true)`, with the
            // part's rows emptied or kept and the part on its open row or moved by its Next, refill once per host read
            // on each move the cells made (probe PR 2126 pages/parts/PartOpenReadsTwiceShapes.al
            // `OpenEdit_TwoHostRows_HostNextAsksUpdateTrue`, `..AsksTwoUpdates`, `..KeepsRows` `Next`
            // `Yes|B|30|U(G);R30;F(=>)=Y:30;W30;`, `close` `R30;`; probe PR 2146
            // pages/parts/PartOpenReadsTwiceAfterCalls.al, the same on each supported major,
            // `OpenEdit_<move>_Asks<asks>_ThenClose` and their `_KeepsRows` and `OpenEdit_PartNextThen<move>_` cells:
            // `OpenEdit_HostGoToRecordSecondRow_AsksThreeUpdateTrue_ThenClose` `GoToRecord(B)`
            // `Yes|B|30|U(G);R30;F(=>)=Y:30;W30;U(G);R30;F(=>)=Y:30;W30;`,
            // `OpenEdit_PartNextThenHostNext_AsksTwoUpdateTrue_KeepsRows_ThenClose` `Next`
            // `Yes|B|31|U(G);R31;F(=>)=Y:31;W31;`, `close` `R31;`). How many asks is no shape. Asks that mix
            // `Update(true)` and `Update(false)` were not measured (no cell's procedure makes them): main's path runs,
            // and the move's reads of its parts read the part as on main. With the rows kept the asks read as above on
            // every host move the cells made (probe PR 2158 `OpenEdit_<move>_Asks{UpdateTrue,TwoUpdates}_KeepsRows_ThenClose`,
            // the same on each supported major). With no ask, a read that kept the part's rows reads nothing of the part on
            // each supported major and on every move, and the move's reads of its parts leave it alone too (probe PR 2146
            // `OpenEdit_HostGoToRecordSecondRow_AsksNoUpdate_KeepsRows_ThenClose` `GoToRecord(B)` `Yes|B|30|U(G);U(G);`,
            // `close` `R30;`; probe PR 2158 `OpenEdit_<move>_AsksNoUpdate_KeepsRows_ThenClose`, `OpenEdit_HostGoToKey_..`
            // `GoToKey(B)` `Yes|B|30|U(G);U(G);`, `OpenEdit_HostGoToRecordSameRow_..` `GoToRecord(A)` `Yes|A|30|U(G);`,
            // `OpenEdit_HostPrevious_..` `No|A|30|`); one that emptied them refills it or reads nothing as the major
            // decides (`al_version::host_move_refills_emptied_part`, probe PR 2126 `..AsksNoUpdate`, probe PR 2146
            // `OpenEdit_<move>_AsksNoUpdate_ThenClose`). Any other write to the part's rows (no cell's procedure makes
            // one) was not measured either.
            let rows = self.part_rows_since(part, before.iter().find(|(i, _)| i == idx).map(|(_, mark)| *mark));
            let refills = match (&asks[..], rows) {
                (_, PartRows::Written) => None,
                ([], PartRows::Kept) => Some(false),
                ([], PartRows::Emptied) => Some(self.emptied_part_refills()),
                ([save, ..], _) if asks.iter().all(|s| s == save) && part.borrow().refresh.asked() => Some(true),
                _ => None,
            };
            match refills {
                Some(true) if self.refill_part_shape(host, *idx, part) => {
                    self.refill_part(part, RefillFrom::HostMoveRunning)?;
                }
                Some(false) if self.refill_part_shape(host, *idx, part) => {
                    part.borrow_mut().host_refill = HostRefill::Done(RefillFrom::HostMoveRunning);
                }
                _ => host.borrow_mut().calls_after_open.mark_unmeasured(),
            }
        }
        Ok(())
    }

    /// Whether a host move refills its part when the host's read asked no `Update` of it and emptied its rows, on this target's
    /// major (`al_version::host_move_refills_emptied_part`); a major no run measured takes the nearest measured one's answer,
    /// as a flagged pass.
    fn emptied_part_refills(&self) -> bool {
        let target = self.engine.target.as_ref();
        let major = target.map_or(29, |t| t.bc.major);
        al_builtins::assumptions::inherited_in(target, al_version::host_move_refills_emptied_part(major))
    }

    /// The parts of top-level page `host` that its moves' reads serve (`refill_part_after_host_read`): refilled by the second
    /// read at the open, on the cell whose host moves were measured.
    fn parts_served_by_host_moves(host: &St) -> Vec<(usize, St)> {
        let h = host.borrow();
        if h.host.is_some() {
            return Vec::new();
        }
        (h.parts.iter())
            .filter(|(_, p)| {
                matches!(
                    p.borrow().host_refill,
                    HostRefill::Done(RefillFrom::OpenHostMoves | RefillFrom::HostMoveRunning)
                )
            })
            .cloned()
            .collect()
    }

    /// Before the OnAfterGetRecord of `host` runs: the change counter of the store of each part its moves serve, for
    /// `part_rows_since`. Empty for any other page.
    pub(super) fn host_read_part_marks(&mut self, host: &St) -> Vec<(usize, u64)> {
        (Self::parts_served_by_host_moves(host).iter())
            .map(|(idx, part)| (*idx, self.store_changes(&self.page_rec(part))))
            .collect()
    }

    /// What the host's read did to the rows of `part`'s temporary table since `before` (its store's change counter then).
    fn part_rows_since(&mut self, part: &St, before: Option<u64>) -> PartRows {
        let rec = self.page_rec(part);
        let Some(before) = before else {
            return PartRows::Written;
        };
        if self.store_changes(&rec) == before {
            return PartRows::Kept;
        }
        let table = rec.borrow().table;
        match self.store_for(&rec) {
            Ok(store) if !store.has_rows(table) => PartRows::Emptied,
            _ => PartRows::Written,
        }
    }

    /// The test's move of `host` ended: a part its read refilled (`refill_part_after_host_read`) stands as after the open.
    pub(super) fn end_host_move_refills(host: &St) {
        for (_, part) in &host.borrow().parts {
            let mut p = part.borrow_mut();
            p.host_refill = match p.host_refill {
                HostRefill::Done(RefillFrom::HostMoveRunning) => HostRefill::Done(RefillFrom::OpenHostMoves),
                HostRefill::Done(RefillFrom::MovedRecHostMove) => HostRefill::Done(RefillFrom::MovedRec),
                other => other,
            };
            // A read the move asked and no refresh answered (a move that stayed) is no read of a later move.
            p.moved_reread_pending = false;
        }
    }

    /// Part `part` reads the row it stands on, asks OnFindRecord(`=>`) and reads its window from the row found as its open read
    /// does; when `=>` finds nothing it asks `=><` as its open read does and reads from there
    /// (`..._FindForwardFindsNothing_FindsAsTheOpenRead` `R30;F(=>)=N:30;F(=><)=Y:21;R21;N(1)=1:31;...`); when that finds
    /// nothing too, the part shows no row. `from`: what asked the refill.
    pub(super) fn refill_part(&mut self, part: &St, from: RefillFrom) -> Result<(), Signal> {
        part.borrow_mut().refresh.cancel();
        self.page_trigger(part, "onaftergetrecord", vec![])?;
        self.refill_part_from_find(part, from)
    }

    /// `refill_part` after its read of the row the part stands on: OnFindRecord(`=>`), and `=><` when that finds nothing,
    /// then the window from the row found.
    pub(super) fn refill_part_from_find(&mut self, part: &St, from: RefillFrom) -> Result<(), Signal> {
        assume(ENTRY);
        part.borrow_mut().refresh.cancel();
        if !self.nav_find(part, "=>")? && !self.nav_find(part, "=><")? {
            // Neither finds a row: the part shows none, and its host's close reads nothing
            // (`RunModal_FindFindsNothing_PartShowsNoRow` `||U(V/10):10;R30;F(=>)=N:30;F(=><)=N:30;`, `after` empty).
            let rec = self.page_rec(part);
            let fresh = self.initial_fields(rec.borrow().table as usize);
            rec.borrow_mut().fields = fresh;
            let mut p = part.borrow_mut();
            p.cursor = Cursor::None;
            p.window.clear();
            p.window_from_start = false;
            p.stale = false;
            // A refill before it (the second read at the open, `part_refill_at_open.rs`) left nothing for the close to read.
            p.host_refill = HostRefill::None;
            return Ok(());
        }
        {
            let mut p = part.borrow_mut();
            p.window.clear();
            p.stale = false;
            p.landing_first = true;
            p.host_refill = HostRefill::Reading;
        }
        let r = self.populate_window(part);
        let mut p = part.borrow_mut();
        p.landing_first = false;
        p.window_from_start = true;
        // An error of the part's triggers ends the refill: no read after it counts as the refill's.
        p.host_refill = if r.is_ok() {
            HostRefill::Done(from)
        } else {
            HostRefill::None
        };
        r
    }

    /// Host `host` closes: a part it refilled reads the row it stands on when its OnAfterGetRecord ran for another row last
    /// (`agr_row`), as BC's client does at any close (`RunModal_LengthTenOnDayThirty_PartShowsNextStart` `after` `R31;`,
    /// `RunModal_LengthTenThenNext` `R41;`, `RunModal_LengthTenThenFirst` empty, `RunModal_NextTwiceAfterSet_MovesInTheRowsRead`
    /// `R51;`; corpus PR 1823 testpage/PnF06FindListMoves.al WD_DayHost_RunModal_PartOpen_CloseReadsTheRowItStandsOn `R30;`
    /// after the open read). Before the host's OnQueryClosePage and OnClosePage
    /// (`RunModal_CloseHost_LengthTen_PartReadsBeforeTheCloseTriggers` `R31;Q;K;`). The parts the second read at the open refilled
    /// (`part_refill_at_open.rs`) read here too. A top-level list that read nothing since its open stepped back reads the row it
    /// stands on at its own close in `held_above_quiet_close.rs` (runner PR 10507): another page, another rule.
    pub(super) fn read_refilled_parts_on_close(&mut self, host: &St) -> Result<(), Signal> {
        let mut parts = host.borrow().parts.clone();
        // Parts opened on the row their OnOpenPage left Rec on read from the last part to the first (probe PR 2173
        // pages/parts/PartOpenOnMovedRecCalls.al `OpenEdit_TwoParts_NoAsk_HostNext_ThenClose` `close` `Q2;P2;`; probe PR 2186
        // pages/parts/PartOpenMovedRecPartCounts.al `OpenEdit_ListPlus_{3,4}ListParts_NoAsk_HostNext` `close` `S2;Q2;P2;` and
        // `V2;S2;Q2;P2;`, `OpenEdit_{Card,Document,Worksheet}_2ListParts_NoAsk_HostNext` `Q2;P2;`, the same on each supported
        // major); the sets of parts of `moved_rec_parts.rs` only, and then only after nothing but one host Next.
        let refilled = |p: &St| match p.borrow().host_refill {
            HostRefill::Done(from) => Some(from),
            _ => None,
        };
        let moved_rec_parts = parts
            .iter()
            .filter(|(_, p)| matches!(refilled(p), Some(RefillFrom::MovedRec | RefillFrom::MovedRecHostMove)))
            .count();
        let multi_calls_measured = moved_rec_parts < 2 || Self::moved_rec_set_calls_measured(host);
        if parts
            .iter()
            .filter_map(|(_, p)| refilled(p))
            .all(|f| matches!(f, RefillFrom::MovedRec | RefillFrom::MovedRecHostMove))
        {
            parts.reverse();
        }
        // A Worksheet host with one or two such parts reads its own row after theirs at the close, and asks their Update again
        // there (probe PR 2186 `OpenEdit_Worksheet_2ListParts_AskUpdateFalse_HostNext` `close` `Q2;P2;U(G1);U(G2);`; probe PR 2173
        // `OpenEdit_SheetHost_UpdateFalse_HostNext_ThenClose` `close` `P2;U(G);`); it asks nothing when the host asks nothing
        // (`..._NoAsk_HostNext` `close` `Q2;P2;`, the host's read logs nothing), after one host Next and nothing else
        // (`moved_rec_set_calls_measured`).
        let worksheet_reads_its_row = matches!(moved_rec_parts, 1 | 2)
            && Self::moved_rec_set_calls_measured(host)
            && matches!(
                self.engine.object_facts[host.borrow().object as usize].page_type,
                Some(al_ir::PageType::Worksheet)
            );
        for (_, part) in parts {
            let HostRefill::Done(from) = std::mem::take(&mut part.borrow_mut().host_refill) else {
                continue;
            };
            // After the second read at the open, only the calls the cells made (review of runner PR 10509, round 2, H5, and
            // round 3: probe PR 2118). A part opened on the row its OnOpenPage left Rec on reads nothing more after any other
            // call, as on main, where nothing refilled it (review of runner PR 10543, round 6, HIGH 4: no refusal main did
            // not have).
            let moved_rec = matches!(from, RefillFrom::MovedRec | RefillFrom::MovedRecHostMove);
            if moved_rec && (!Self::after_open_calls_measured(host, from) || !multi_calls_measured) {
                continue;
            }
            if from != RefillFrom::Validate && !Self::after_open_calls_measured(host, from) {
                return unsupported(
                    "the close of a host after the second read of its part at the open and calls of the test no cell made (not pinned)",
                );
            }
            // The part the host's OnValidate moved Rec of reads the row the client stands on (`PageState::client_row`).
            let client_row = part.borrow_mut().client_row.take();
            if let Some(row) = client_row {
                self.page_rec(&part).borrow_mut().fields = row.into();
            }
            let stands_on = self.row_key(&self.page_rec(&part))?;
            if part
                .borrow()
                .agr_row
                .as_ref()
                .is_none_or(|k| Self::same_key(k, &stands_on))
            {
                continue;
            }
            self.page_trigger(&part, "onaftergetrecord", vec![])?;
        }
        if worksheet_reads_its_row {
            self.page_trigger(host, "onaftergetrecord", vec![])?;
        }
        Ok(())
    }
}
