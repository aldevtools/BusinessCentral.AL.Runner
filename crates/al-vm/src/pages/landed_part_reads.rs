//! What a linked ListPart reads between a test filter that left rows and the close of its lookup.
//!
//! A cell `<shape>/<cell>` named here is a cell of that matrix. Part of them is in corpus-pr2922:"LT R3N Steps Tests"
//! (SelectionFilterNoRowRound3Steps.al) as the procedure `R3_<shape>_<cell>`. A shape with the prefix Q, T, UH, UL or UO is in
//! the file and codeunit with `Pairs`, `TwoParts`, `UpdHost`, `UpdPart` or `UpdOther` in place of `Steps`, and its procedure
//! name leaves the prefix out.
//!
//! One rule (the matrix of runner PR 12109, standalone apps on BC 28.5): a read of the row a part stands on is pending exactly while
//! that row is not the one OnAfterGetRecord ran for last (`read_deferred_row`). OK, Cancel, the end or the error of the handler, an
//! action and an Update of the part run it. A move, a value read and a SetValue leave it pending. On an editable part `Last()` leaves
//! a read pending also on the row read last, and the call that saves a typed row runs the read (`landed_part_saved`).
//! `PageState::filter_landed` marks the parts that follow the rule: every part of the host with the measured page facts, from the
//! filter's landing until the close. An Update before any filter reads those parts the same way (`updates_as_landed`).
//! A call the matrix does not hold keeps the count of reads of a landing from `=><` and ends the state (`ends_landing`).

use super::pinned_shape::TestCall;
use super::state::row_block::fills_a_load;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// The parts of the page tree of `st` that follow the rule, first part first.
    fn landed_parts(st: &St) -> Vec<St> {
        let (host, _) = Self::tree_root(st);
        let h = host.borrow();
        let parts = h.parts.iter().chain(h.hidden_parts.iter()).map(|(_, p)| p);
        parts.filter(|p| p.borrow().filter_landed).cloned().collect()
    }

    /// A filter landed the part `st` on a row: from now on the parts of its host follow the rule, also one no filter touched
    /// (UOP3R/F_M2_CA_3 `2F=:11 2R1`).
    pub(super) fn mark_landed_parts(&mut self, st: &St) -> Result<(), Signal> {
        let (host, _) = Self::tree_root(st);
        let parts: Vec<(usize, St)> = {
            let h = host.borrow();
            h.parts.iter().chain(h.hidden_parts.iter()).cloned().collect()
        };
        for (control, part) in parts {
            if Self::on_stored_row(&part) && self.linked_part_of_lookup(&host, &part, control)? {
                part.borrow_mut().filter_landed = true;
            }
        }
        Ok(())
    }

    fn on_stored_row(part: &St) -> bool {
        let p = part.borrow();
        p.open && p.cursor == Cursor::Row && !p.draft
    }

    /// The pending read of `part`. The new line of an editable part leaves none (P1E/F_NEXT_ERR_1).
    fn read_pending_row(&mut self, part: &St) -> Result<(), Signal> {
        if !Self::on_stored_row(part) {
            return Ok(());
        }
        let unread = part.borrow().last_row_unread;
        if unread {
            return self.page_trigger(part, "onaftergetrecord", vec![]).map(|_| ());
        }
        self.read_deferred_row(part)
    }

    /// `Last()` answered Yes on the part `st`. On an editable part the row it stands on is read again later, also the row read last
    /// (P3E/F_LAST_OK_3 `LAST=1[] OK[R3]`, P1E/F_LAST_OK_1); on a read-only part it is not (P3R/F_LAST_OK_3 `OK[]`).
    pub(super) fn landed_part_after_last(&mut self, st: &St) -> Result<(), Signal> {
        let landed = st.borrow().filter_landed && Self::on_stored_row(st);
        if landed && !flag_denied(&self.engine(), st.borrow().object as usize, "Editable")? {
            st.borrow_mut().last_row_unread = true;
        }
        Ok(())
    }

    /// The part `st` saved the row the test typed in. `Next()`, `Last()` and a filter run its pending read with the save
    /// (QP3E/F_PSET_NEXT_OK_3 `NEXT=1[R1]`, F_PSET_LAST_OK_3, F_PSET_F2_OK_3 `F*[R1 F-:11 ...]`). `First()` on the first row leaves it
    /// (F_PSET_FIRST_OK_3 `FIRST=1[] OK[R1]`), and so does the save of an Update the host's OnValidate asked for (ULP1R/F_NEXT_M3_OK_3).
    pub(super) fn landed_part_saved(&mut self, st: &St) -> Result<(), Signal> {
        use PageMethod as M;
        let (host, _) = Self::tree_root(st);
        let call = host.borrow().tree_calls.last().map(|c| c.call);
        let leaves = matches!(
            call,
            Some(TestCall::Page(M::Next | M::Last) | TestCall::Other(M::SetFilter))
        );
        if leaves && st.borrow().filter_landed {
            self.read_pending_row(st)?;
        }
        Ok(())
    }

    /// The row `part` stands on, asked for with `=` where the part declares OnFindRecord.
    fn read_row_asked_for(&mut self, part: &St) -> Result<(), Signal> {
        if Self::on_stored_row(part) && (!self.declares(part, "onfindrecord") || self.nav_find(part, "=")?) {
            self.page_trigger(part, "onaftergetrecord", vec![])?;
        }
        Ok(())
    }

    /// OK, the end and the error of the handler run the pending reads, the last part first (TP3R/F_G_OK_3 `2R1 R1`).
    pub(super) fn read_rows_filter_left(&mut self, st: &St) -> Result<(), Signal> {
        let landed = Self::landed_parts(st);
        landed.iter().rev().try_for_each(|part| self.read_pending_row(part))
    }

    /// The page closes with `action`. A Cancel ends one part before the next: the pending read, then the row once more
    /// (TP3R/F_G_CA_3 `R1 F=:11 R1 2R1 2F=:11 2R1`), wherever the part stands (P3R/F_NEXT_CA_2 `F=:12 R2`).
    pub(super) fn landed_parts_at_close(&mut self, st: &St, action: &str) -> Result<(), Signal> {
        if action == "Cancel" {
            for part in Self::landed_parts(st) {
                // The value the test typed is saved before the row is read again (P3R/F_PSET_CA_1 `saved=1/0/1`).
                self.save_row(&part)?;
                self.read_pending_row(&part)?;
                self.read_row_asked_for(&part)?;
            }
        } else {
            self.read_rows_filter_left(st)?;
        }
        // The close hands the server the row the part stands on, also when nothing is read there: the selection after a `Next` onto
        // the row read last names that row (P1R/F_NEXT_OK_2 `sel{Line No.: 2}`), not the one `server_row_lag.rs` keeps while the page is open.
        for part in Self::landed_parts(st) {
            part.borrow_mut().server_lag = None;
            part.borrow_mut().last_row_unread = false;
        }
        Self::end_landings(st);
        Ok(())
    }

    fn end_landings(st: &St) {
        let landed = Self::landed_parts(st);
        landed.iter().for_each(|p| p.borrow_mut().filter_landed = false);
    }

    /// The test's call `call` on the page of `st` starts. An action of the host runs the pending read of every part, an action of a
    /// part its own alone (TP3R/F_G_PACT_OK_3).
    pub(super) fn landed_parts_before_call(&mut self, st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        let Some(call) = call else { return Ok(()) };
        let landed = Self::landed_parts(st);
        if landed.is_empty() {
            return Ok(());
        }
        if call == TestCall::Other(PageMethod::Invoke) {
            let own = st.borrow().filter_landed;
            let due = landed.iter().filter(|p| !own || Rc::ptr_eq(p, st));
            return match Self::invokes_close(st) {
                true => Ok(()),
                false => due.cloned().try_for_each(|part| self.read_pending_row(&part)),
            };
        }
        // A SetValue of the host leaves the row the test typed in a part, which BC reads then (QP3E/F_PSET_M_OK_3 `M[R1 hVal]`).
        if matches!(call, TestCall::Write(_)) && st.borrow().host.is_none() {
            for part in landed.iter().filter(|p| p.borrow().dirty) {
                self.read_pending_row(part)?;
            }
        }
        if self.ends_landing(st, &landed, call)? {
            self.read_rows_filter_left(st)?;
            Self::end_landings(st);
        }
        Ok(())
    }

    /// Whether the test's Invoke that starts is the one of `OK()` or `Cancel()` of the host.
    fn invokes_close(st: &St) -> bool {
        let (host, _) = Self::tree_root(st);
        let h = host.borrow();
        matches!(&h.tree_calls[..], [.., button, invoke]
            if invoke.part.is_none() && matches!(button.call, TestCall::Page(PageMethod::OK | PageMethod::Cancel)))
    }

    /// Whether `call` is none of the matrix. On a load that is full Caption, `Last()`, `GoToKey` and a `Next()` off the load read at
    /// the call, in ways the runner does not follow (P3R/F_PC_OK_20, F_LAST_OK_20, F_GTK_OK_20).
    fn ends_landing(&mut self, st: &St, landed: &[St], call: TestCall) -> Result<bool, Signal> {
        use PageMethod as M;
        let full = landed.iter().any(|p| fills_a_load(p.borrow().window.len()));
        let own = st.borrow().filter_landed;
        Ok(match call {
            TestCall::Read | TestCall::Write(_) | TestCall::Page(M::Filter | M::OK | M::Cancel) => false,
            TestCall::Other(M::SetFilter | M::Editable | M::Enabled | M::Visible) => false,
            TestCall::Other(M::Caption) => full,
            TestCall::Other(m) => !Self::field_read(m),
            TestCall::Page(M::First | M::Previous) => !own,
            TestCall::Page(M::Next) => !own || (full && self.on_last_row_held(st)?),
            TestCall::Page(M::Last | M::GoToKey) => !own || full,
            TestCall::Page(_) => true,
        })
    }

    /// Whether `st` stands on the last row of its window.
    fn on_last_row_held(&mut self, st: &St) -> Result<bool, Signal> {
        let last = st.borrow().window.last().map(|w| w.key.clone());
        let stands_on = self.row_key(&self.page_rec(st))?;
        Ok(last.is_some_and(|k| Self::same_key(&k, &stands_on)))
    }

    /// Whether the part `st` stands on the first row of the view a filter landed it on: `Previous()` answers No there and asks
    /// OnNextRecord nothing.
    pub(super) fn landed_part_on_first_row(&mut self, st: &St) -> Result<bool, Signal> {
        let key = {
            let s = st.borrow();
            if !s.filter_landed
                || !(s.find_window_at_view_start || s.window.from_start)
                || s.cursor != Cursor::Row
                || s.draft
            {
                return Ok(false);
            }
            s.window.first().map(|w| w.key.clone())
        };
        let stands_on = self.row_key(&self.page_rec(st))?;
        let first = key.is_some_and(|k| Self::same_key(&k, &stands_on));
        if first {
            assume(Assumption::LinkedPartFilterLanding);
        }
        Ok(first)
    }

    /// Whether the part `part` follows the rule and read again from the row it stands on: the pending read, OnFindRecord(`=>`), the rows
    /// from there on, then the rows above it, which leaves the read of its own row pending again (QP3R/F_NEXT_HACT_OK_3). After an
    /// action of the host and after an Update of the host or the part (UHP3R/F_M2_OK_3, ULP3R/F_M2_OK_3).
    pub(super) fn landed_part_reads_again(&mut self, part: &St) -> Result<bool, Signal> {
        if !part.borrow().filter_landed {
            return Ok(false);
        }
        self.read_again_from_its_row(part)
    }

    fn read_again_from_its_row(&mut self, part: &St) -> Result<bool, Signal> {
        if !Self::on_stored_row(part) || part.borrow().dirty {
            return Ok(false);
        }
        assume(Assumption::LinkedPartFilterLanding);
        self.read_pending_row(part)?;
        self.read_part_from_its_row(part, "=>")?;
        let mut p = part.borrow_mut();
        p.find_window_at_view_start = true;
        p.refresh.cancel();
        Ok(true)
    }

    /// The own action of the part `st` ran. A part that follows the rule reads its row and then its rows again, with an Update in the
    /// action or without, with OnFindRecord or without (P3R/F_PACT_OK_3, P1R/F_PACT_OK_3, UHP3R/F_PUPD_OK_3); true then.
    pub(super) fn landed_part_after_own_action(&mut self, st: &St) -> Result<bool, Signal> {
        if !st.borrow().filter_landed {
            return Ok(false);
        }
        // In another key than the primary key `read_part_from_its_row` reads the row first itself, and on the only row of a part without
        // OnFindRecord the action did (P1R/F_PACT_OK_1 `R1 pAct R1 R1`).
        let read_by_action = !self.declares(st, "onfindrecord") && st.borrow().window.len() == 1;
        if Self::on_stored_row(st) && self.page_rec(st).borrow().key == 0 && !read_by_action {
            self.page_trigger(st, "onaftergetrecord", vec![])?;
        }
        self.landed_part_reads_again(st)
    }

    /// The refresh of the host `st` after its own action starts: a part the action asked for an Update reads its row once more,
    /// before any part reads again (UOP3R/F_HUPD_OK_3 `hUpd 2F=:11 2R1 F=>:11`).
    pub(super) fn landed_parts_asked_in_action(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().host.is_some() || st.borrow().running_action.is_none() {
            return Ok(());
        }
        for part in Self::landed_parts(st) {
            if part.borrow().refresh.asked_by_update() {
                self.read_row_asked_for(&part)?;
                part.borrow_mut().refresh.cancel();
            }
        }
        Ok(())
    }

    /// The SetValue `call` of a control of the host `st` ran: each part its OnValidate asked for an Update reads again. The other
    /// parts keep their pending read (ULP3R/F_M2_OK_3, UOP3R/F_M2_OK_3 `M2[hVal 2F=>:11 2R1 ...] OK[R1]`).
    pub(super) fn landed_parts_after_write(&mut self, st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        if st.borrow().host.is_some() || !matches!(call, Some(TestCall::Write(_))) {
            return Ok(());
        }
        let parts = st.borrow().parts.clone();
        for (control, part) in parts {
            if part.borrow().refresh.asked_by_update() && self.updates_as_landed(st, &part, control)? {
                self.read_again_from_its_row(&part)?;
            }
        }
        Ok(())
    }

    /// Whether the part `part` (control `control` of `host`) reads as the rule says at an Update in the host's OnValidate: a part a
    /// filter landed, and before any filter a part with the measured page facts (UHP3R/M2_F_OK_3, ULP3R/M2_F_OK_3, UOP3R/M2_F_OK_3
    /// `M2[hVal 2F=>:11 2R1 ...]`), after the calls of those cells.
    fn updates_as_landed(&self, host: &St, part: &St, control: usize) -> Result<bool, Signal> {
        if part.borrow().filter_landed {
            return Ok(true);
        }
        let cells = Self::calls_of_lookup_cells(page_of(&self.engine(), host), &host.borrow().tree_calls);
        Ok(cells && self.linked_part_of_lookup(host, part, control)?)
    }

    /// The host hands its row to the part `part`, whose link stays the same: true when the part follows the rule, which then says
    /// what is read. The host's action and an Update in the OnValidate of a page variable read again. The save of the host's row
    /// before the action (QP3R/F_SFLD_HACT_OK_3) and the same value in the linked field (QP3R/F_SLNK_SLNK_OK_3) read nothing.
    pub(super) fn landed_part_keeps_link(&mut self, host: &St, part: &St, control: usize) -> Result<bool, Signal> {
        let (call, on_host) = match host.borrow().tree_calls.last() {
            Some(c) => (Some(c.call), c.part.is_none()),
            None => (None, false),
        };
        // The index is one of the host's controls only when the call was made on the host.
        let updated = on_host
            && matches!(call, Some(TestCall::Write(i))
                if matches!(page_of(&self.engine(), host).controls[i].binding, ir::Binding::Var(_)));
        if !part.borrow().filter_landed && !(updated && self.updates_as_landed(host, part, control)?) {
            return Ok(false);
        }
        let reads = match call {
            Some(TestCall::Write(_)) => updated,
            _ => host.borrow().running_action.is_some() && !host.borrow().action_saves_first,
        };
        Ok(!reads || self.read_again_from_its_row(part)?)
    }
}
