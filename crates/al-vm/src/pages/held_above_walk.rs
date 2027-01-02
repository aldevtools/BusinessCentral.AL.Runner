//! The walk of a ListPart without page extension over the rows of its view above those it holds, on a ListPlus host opened by
//! `Page.RunModal(Id, Rec)` or the test's OpenEdit, and the rules a short refill of it leaves (assumption
//! part-refill-walk-and-first-row, corpus PRs 2926 and 3228, al-runner issue 12767). Entry points: `measured_walk_part` and
//! `move_into_the_window_above` (by `previous_on_top_row_held`, `held_above.rs`), `move_after_window_read` (by
//! `move_from_rows_held_above`), `previous_on_the_first_refilled_row` (by `move_in_client_rows`),
//! `step_back_noting_the_refill` (by the open read) and `part_read_its_first_row_last` (by the refill).
//!
//! Previous on the top row held reads the load of rows above. The first load answers true and stands on the row above; every
//! later one answers false and stays, also when it read rows. A first load that reaches the first row of the view before it is
//! full is the step-up of `previous_on_top_row_held`, which answers false. After a load, First reads the cursor row, the top row
//! held and every row above and stands on the first; Last reads the cursor row, the last row held and every row below and
//! stands on the last; Next onto the last row held reads on; Next and Previous inside the rows held read nothing. Not measured,
//! refused: First or Last from the first or last row held or a second time, Previous on the top row after Last or a read-on,
//! and First, Last or a read-on on a page whose close runs code.

use super::held_above_close::CloseCode;
use super::*;
use crate::pages::part_refill_from_host::HostRefill;
use crate::pages::state::{HeldAbove, PreviousOnTopRow, Walk};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// Whether `st` is a ListPart without page extension, ascending, on a ListPlus host without one, opened by a route of the cells
    /// (`Page.RunModal(Id, Rec)`, or the test's OpenEdit) and not moved or switched since.
    fn cell_route_part(&self, st: &St) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let s = st.borrow();
        let host = s.host.as_ref().and_then(|(h, _)| h.upgrade());
        let route = host.is_some_and(|host| {
            let extended = !page_of(&engine, &host).extensions.is_empty();
            let h = host.borrow();
            let list_plus = engine.object_facts[h.object as usize].page_type == Some(al_ir::PageType::ListPlus);
            // A host move refills the part by another path than the control's OnValidate, which no cell walks after.
            h.still_as_opened()
                && (h.static_run_modal_with_record() || h.test_open_edit())
                && !h.host_moved
                && list_plus
                && !extended
        });
        let shape = page.extensions.is_empty()
            && page.ext_triggers.is_empty()
            && engine.object_facts[s.object as usize].page_type_lower() == "listpart";
        drop(s);
        // No cell walks a descending view.
        route && shape && {
            let rec = self.page_rec(st);
            let rec = rec.borrow();
            rec.ascending && rec.field_descending == 0
        }
    }

    /// `cell_route_part`, with the close code of the tree in a measured shape: none, over the rows of the open read or of a host
    /// control's refill (corpus PR 3228 `Close_Long_*_Previous21_*` and `_Previous39_*`, `Walk_*`); or, over a refill's rows
    /// only, the own close triggers of the host or of the part (`HostTriggers_*`, `PartTrigger_*`).
    pub(super) fn measured_walk_part(&mut self, st: &St) -> bool {
        self.cell_route_part(st)
            && match self.close_code_shape(st, true) {
                Some(CloseCode::None) => true,
                Some(CloseCode::Measured) => st.borrow().refilled_by_validate,
                None => false,
            }
    }

    /// Previous on the top row a part holds, with a load of rows above it read into `new_rows`: the part holds them above the
    /// rows it held, answers true and stands on the row just above the one it stood on (corpus-pr2926:"PAG RFW Moves Tests"
    /// /Plain_RunModal_UpdateOnly_WalkPastTopRow `P1:81 P1:80 P1:79 ... P1:61` over `N(-1)=-1:79;R79;...;N(-1)=-1:60;R60;`, then
    /// Next `Yes|62` reads nothing; corpus PR 3228 `Walk_*_OneWindow_*`, `HostTriggers_*_OneWindow_*`; the open read's rows,
    /// `Close_Long_*_Previous21_*` `79{-79..60;}`).
    pub(super) fn move_into_the_window_above(
        &mut self,
        st: &St,
        mut new_rows: Vec<WindowRow>,
        held: HeldAbove,
    ) -> Result<(), Signal> {
        assume(Assumption::PartRefillWalkAndFirstRow);
        let at = new_rows.len() - 1;
        let (shown, stored) = {
            let mut s = st.borrow_mut();
            new_rows.append(&mut s.window.take());
            s.window.set_rows(new_rows);
            s.window_held_above = Some(HeldAbove {
                rows: s.window.len(),
                top_read_last: true,
                walk: Some(Walk::default()),
                ..held
            });
            (s.window[at].shown.clone(), s.window[at].stored.clone())
        };
        self.page_rec(st).borrow_mut().fields = shown.into();
        self.set_xrec_fields(st, stored);
        let close_code = self.close_code_around_previous_on_top_row(st)? == CloseCode::Measured;
        if let Some(walk) = st.borrow_mut().window_held_above.as_mut().and_then(|h| h.walk.as_mut()) {
            walk.close_code = close_code;
        }
        Self::keep_close_read(st);
        Ok(())
    }

    /// Close reads the row stood on when the part read another row last, before any close code
    /// (`rows_held_above_read_at_close`; corpus PR 3228: "The close triggers of the host or of the part run after the close has
    /// read its row"). Called after each read of the walk.
    fn keep_close_read(st: &St) {
        let mut s = st.borrow_mut();
        let triggers_run = s.triggers_run;
        if let Some(h) = s.window_held_above.as_mut() {
            h.previous_on_top_row = Some(PreviousOnTopRow::SteppedUp {
                left_on: 0,
                triggers_run,
            });
        }
    }

    /// A move after Previous read a window above the rows a part held (the module header).
    pub(super) fn move_after_window_read(
        &mut self,
        st: &St,
        how: PageMethod,
        held: HeldAbove,
        walk: Walk,
        at: Option<usize>,
    ) -> Result<Option<bool>, Signal> {
        // No cell runs close code after a read other than Previous's.
        let quiet = !walk.close_code;
        let between = |at: usize| at > 0 && at + 1 < held.rows && held.top_read_last && !walk.reached_first && quiet;
        match (how, at) {
            (PageMethod::Next, Some(at)) if at + 2 < held.rows || (at + 2 == held.rows && held.at_end) => Ok(None),
            (PageMethod::Next, Some(at)) if at + 2 == held.rows && quiet => {
                assume(Assumption::PartRefillWalkAndFirstRow);
                let moved = self.next_onto_last_row_held(st, at + 1)?;
                Self::keep_close_read(st);
                Ok(Some(moved))
            }
            (PageMethod::Previous, Some(at)) if at > 0 => Ok(None),
            (PageMethod::Previous, Some(0)) if walk.reached_first => Ok(Some(false)),
            (PageMethod::Previous, Some(0)) if held.top_read_last => {
                self.previous_into_a_later_window(st, held).map(|()| Some(false))
            }
            (PageMethod::First, Some(at)) if between(at) => self.first_after_window_read(st, at, held).map(Some),
            (PageMethod::Last, Some(at)) if between(at) => self.last_after_window_read(st, at, held).map(Some),
            _ => unsupported(format!(
                "{how}() after Previous on the top row a part held read a window above it (not pinned)"
            )),
        }
    }

    /// A later load above the rows held: it is held, and Previous answers false and stays on its row (corpus PR 3228
    /// `Walk_*_TargetDay209_*` `!210{-209..190;}`, `_TwentyOneRowsAboveHeld_*` `!2{-1..1;N(-1)=0:1;}`,
    /// `_TwentyRowsAboveHeld_*` `!1{N(-1)=0:1;}`).
    fn previous_into_a_later_window(&mut self, st: &St, held: HeldAbove) -> Result<(), Signal> {
        assume(Assumption::PartRefillWalkAndFirstRow);
        let mut new_rows = self.step_up_from_the_rows_held(st, 0, held, true)?;
        let walk = held.walk.unwrap_or_default();
        let at = new_rows.len();
        let (shown, stored) = {
            let mut s = st.borrow_mut();
            new_rows.append(&mut s.window.take());
            s.window.set_rows(new_rows);
            s.window_held_above = Some(HeldAbove {
                rows: s.window.len(),
                walk: Some(Walk {
                    reached_first: !is_a_load(at),
                    ..walk
                }),
                ..held
            });
            (s.window[at].shown.clone(), s.window[at].stored.clone())
        };
        self.page_rec(st).borrow_mut().fields = shown.into();
        self.set_xrec_fields(st, stored);
        Self::keep_close_read(st);
        Ok(())
    }

    /// First after a window read, from a row between the top and last rows held: the cursor row, the top row held, then every
    /// row above, and it stands on the first row (corpus PR 3228 `Walk_*_OneWindow_First_*` `R229;R210;-209..1;N(-1)=0:1;`).
    fn first_after_window_read(&mut self, st: &St, at: usize, held: HeldAbove) -> Result<bool, Signal> {
        assume(Assumption::PartRefillWalkAndFirstRow);
        let mut new_rows = self.step_up_from_the_rows_held(st, at, held, false)?;
        if new_rows.is_empty() {
            return unsupported("First() after a window read with no row above the rows held (not pinned)");
        }
        let (shown, stored) = {
            let mut s = st.borrow_mut();
            new_rows.append(&mut s.window.take());
            s.window.set_rows(new_rows);
            s.window_held_above = Some(HeldAbove {
                rows: s.window.len(),
                walk: held.walk.map(|w| Walk {
                    reached_first: true,
                    ..w
                }),
                ..held
            });
            (s.window[0].shown.clone(), s.window[0].stored.clone())
        };
        self.page_rec(st).borrow_mut().fields = shown.into();
        self.set_xrec_fields(st, stored);
        Self::keep_close_read(st);
        Ok(true)
    }

    /// Last after a window read: the cursor row, the last row held, then OnNextRecord(1) and each row until it answers 0, and it
    /// stands on the last row (corpus PR 3228 `Walk_*_OneWindow_Last_*` `R229;R269;+270..400;N(1)=0:400;`).
    fn last_after_window_read(&mut self, st: &St, at: usize, held: HeldAbove) -> Result<bool, Signal> {
        assume(Assumption::PartRefillWalkAndFirstRow);
        let rec = self.page_rec(st);
        self.read_held_row(st, at)?;
        self.read_held_row(st, held.rows - 1)?;
        let mut new_rows = Vec::new();
        while self.nav_next(st, 1)? {
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            new_rows.push(WindowRow {
                key,
                stored,
                shown: rec.borrow().fields.to_vec(),
            });
        }
        let (shown, stored) = {
            let mut s = st.borrow_mut();
            s.window.append(&mut new_rows);
            let rows = s.window.len();
            s.window_held_above = Some(HeldAbove {
                rows,
                at_end: true,
                top_read_last: false,
                ..held
            });
            (s.window[rows - 1].shown.clone(), s.window[rows - 1].stored.clone())
        };
        rec.borrow_mut().fields = shown.into();
        self.set_xrec_fields(st, stored);
        Self::keep_close_read(st);
        Ok(true)
    }

    /// `open_read_steps_back`, and for a part's refill whose view ended inside the window (`ended`) or with its last row
    /// (corpus PR 3228 `ShortRefill_*_20Rows_FromFirstRow_*`) and whose OnNextRecord(-1) answered 0: the rows `keys` it holds
    /// are the view from its first row, as after a step back to it (`ShortRefill_*_1Rows_*`, `_FromFirstRow_*`).
    pub(super) fn step_back_noting_the_refill(
        &mut self,
        st: &St,
        moved_open: bool,
        ended: bool,
        keys: &[WindowRow],
    ) -> Result<bool, Signal> {
        let stepped_back = self.open_read_steps_back(st, moved_open)?;
        let asked = !st.borrow().landed_from_view_start && self.declares(st, "onnextrecord");
        let mut s = st.borrow_mut();
        let ended = ended || (fills_a_load(keys.len()) && !s.window.end_left_open());
        if ended && !stepped_back && asked && matches!(s.host_refill, HostRefill::Reading) {
            s.refill_read_back_to_first = keys.first().map(|w| (keys.len(), w.key.clone()));
        }
        Ok(stepped_back)
    }

    /// Whether `part`, on a route of the cells and not refilled yet, stands on the first row it holds, with no row of the view
    /// read above it, OnAfterGetRecord ran for that row last, and the refilling call left its table empty (the cells' new length
    /// deletes the rows): its refill then reads no row before OnFindRecord (corpus PR 3228 `ShortRefill_*_FromFirstRow_*`
    /// `U(V/200):1;F(=>)=Y:1;R1;`).
    pub(super) fn part_read_its_first_row_last(&mut self, part: &St) -> Result<bool, Signal> {
        if !self.cell_route_part(part) || !(self.declares(part, "onfindrecord") && self.declares(part, "onnextrecord"))
        {
            return Ok(false);
        }
        let rec = self.page_rec(part);
        if self.stored_rows_passing(&rec, Vec::new())? != 0 {
            return Ok(false);
        }
        let key = self.row_key(&rec)?;
        let s = part.borrow();
        let first = !s.refilled_by_validate
            && s.window.from_start
            && s.window_held_above.is_none()
            && s.window.first().is_some_and(|w| Self::same_key(&w.key, &key))
            && s.agr_row.as_ref().is_some_and(|k| Self::same_key(k, &key));
        if first {
            assume(Assumption::PartRefillWalkAndFirstRow);
        }
        Ok(first)
    }

    /// Previous on the first row a part holds after a host control's refill that holds its view from the first row, the view's
    /// end read or no window filled: it answers false and asks the part nothing (corpus-pr2926:"PAG RFW Moves Tests"
    /// /Plain_RunModal_RefillFewerRows_ThenPrevious `05_P = No|1|10|3|` and its OpenEdit cell; corpus PR 3228 `ShortRefill_*`,
    /// `HostTriggers_*_ShortRefill_*`, `PartTrigger_*_ShortRefill_*`).
    pub(super) fn previous_on_the_first_refilled_row(&mut self, st: &St, how: PageMethod) -> Result<bool, Signal> {
        let top = {
            let s = st.borrow();
            let refilled = how == PageMethod::Previous
                && s.refilled_by_validate
                && s.refill_read_back_to_first.as_ref().is_some_and(|(len, top)| {
                    *len == s.window.len() && s.window.first().is_some_and(|w| Self::same_key(&w.key, top))
                });
            refilled.then(|| s.window.first().map(|w| w.key.clone())).flatten()
        };
        let Some(top) = top else {
            return Ok(false);
        };
        if !self.measured_walk_part(st) {
            return Ok(false);
        }
        let at_top = Self::same_key(&top, &self.row_key(&self.page_rec(st))?);
        if at_top {
            assume(Assumption::PartRefillWalkAndFirstRow);
        }
        Ok(at_top)
    }
}
