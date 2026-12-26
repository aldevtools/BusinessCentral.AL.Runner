//! What a linked ListPart reads between a test filter that left rows and the close of its lookup.
//!
//! A cell `<shape>/<cell>` named here is a cell of that matrix. Part of them is in corpus-pr2922:"LT R3N Steps Tests"
//! (SelectionFilterNoRowRound3Steps.al) as the procedure `R3_<shape>_<cell>`. A shape with the prefix Q, T, UH, UL or UO is in
//! the file and codeunit with `Pairs`, `TwoParts`, `UpdHost`, `UpdPart` or `UpdOther` in place of `Steps`, and its procedure
//! name leaves the prefix out.
//!
//! One rule (the matrices of runner PR 12109, standalone apps on BC 28.5; round 4 groups a to e are the shapes S*, B*, C*, D* and E*, N* is
//! a plain open): a read of the row a part stands on is pending while that row is not the one OnAfterGetRecord ran for last
//! (`read_deferred_row`) or `PageState::row_unread` says so. The state holds from the open of the host on, for every part with the page
//! facts of `linked_part_of_lookup`, until the close or a call the matrix does not hold (`ends_landing`).
//!
//! - It comes from a landing that reads forward from `-` (P3R/F_Z_OK_3), from the open of a descending part with find triggers, which
//!   steps back from the last row of its view (NDP3R/OK_3 `OK[2R1]`), from a move, and from `Last()` (`landed_part_after_last`).
//! - OK, Cancel, the end or the error of the handler, an action and an Update of the part run it. So does the call that leaves a row the
//!   test typed in (`landed_part_saved`). A value read, a SetValue and `Previous()` on the first row leave it.
//! - A Cancel asks for the row with `=`, an action and an Update with `=>`, in a descending view `=<` (DDP3R/M2_OK_3). A part sorted by
//!   another key than the primary key reads its row once more before it asks (SAP3R/F_Z_CA_1 `CA[R1 F=:11 R1]`).
//! - A load that is full holds no end: `Last()` asks for it (`read_end_of_load`).

use super::pinned_shape::TestCall;
use super::state::row_block::fills_a_load;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// The parts of the page tree of `st` that follow the rule, first part first.
    fn landed_parts(&self, st: &St) -> Result<Vec<St>, Signal> {
        let (host, _) = Self::tree_root(st);
        if !host.borrow().lookup {
            return Ok(Vec::new());
        }
        let h = host.borrow();
        let mut landed = Vec::new();
        for (_, part) in h.parts.iter().chain(h.hidden_parts.iter()) {
            if self.is_landed_part(part)? {
                landed.push(part.clone());
            }
        }
        Ok(landed)
    }

    /// Whether `st` is a part on a stored row that follows the rule.
    pub(super) fn is_landed_part(&self, st: &St) -> Result<bool, Signal> {
        let (host, control) = Self::tree_root(st);
        let Some(control) = control else { return Ok(false) };
        Ok(Self::on_stored_row(st) && self.lookup_part_reads(&host, st, control)?)
    }

    /// The page facts of the rule, on a host whose test made no call that ends it.
    pub(super) fn lookup_part_reads(&self, host: &St, part: &St, control: usize) -> Result<bool, Signal> {
        let ended = host.borrow().lookup_reads_ended || host.borrow().tree_calls_unknown;
        Ok(!ended && self.linked_part_of_lookup(host, part, control)?)
    }

    fn on_stored_row(part: &St) -> bool {
        let p = part.borrow();
        p.open && p.cursor == Cursor::Row && !p.draft
    }

    /// OnAfterGetRecord for the row `part` stands on, a read main does not make.
    fn read_row(&mut self, part: &St) -> Result<(), Signal> {
        assume(Assumption::LinkedPartFilterLanding);
        self.page_trigger(part, "onaftergetrecord", vec![]).map(|_| ())
    }

    /// The pending read of `part`. The new line of an editable part leaves none (P1E/F_NEXT_ERR_1).
    fn read_pending_row(&mut self, part: &St) -> Result<(), Signal> {
        if !Self::on_stored_row(part) {
            return Ok(());
        }
        let read_last = part.borrow().agr_row.clone();
        let stands_on = self.row_key(&self.page_rec(part))?;
        let moved = read_last.is_some_and(|k| !Self::same_key(&k, &stands_on));
        match moved || part.borrow().row_unread {
            true => self.read_row(part),
            false => Ok(()),
        }
    }

    fn editable_part(&self, part: &St) -> Result<bool, Signal> {
        Ok(!flag_denied(&self.engine(), part.borrow().object as usize, "Editable")?)
    }

    /// Whether the rows `part` holds are one full load whose end it does not know.
    fn load_without_end(&self, part: &St) -> bool {
        let full = fills_a_load(part.borrow().window.len()) && !part.borrow().window.eof;
        full && self.declares(part, "onfindrecord")
    }

    /// A part whose load holds the whole view asks for its end: the first row and the last row held are read, then OnNextRecord(1)
    /// answers No (P3R/F_LAST_OK_20 `LAST=1[R1 R20 N1=0:20]`). No read of the row it stands on is pending then (SDP3E/F_Z_OK_20 `OK[]`).
    fn read_end_of_load(&mut self, part: &St) -> Result<(), Signal> {
        let rec = self.page_rec(part);
        let stood_on = rec.borrow().fields.clone();
        let ends = {
            let p = part.borrow();
            [p.window.first(), p.window.last()].map(|w| w.map(|w| w.stored.clone()))
        };
        for row in ends.into_iter().flatten() {
            rec.borrow_mut().fields = row.into();
            self.read_row(part)?;
        }
        let more = self.nav_next(part, 1)?;
        rec.borrow_mut().fields = stood_on;
        let stands_on = self.row_key(&rec)?;
        let mut p = part.borrow_mut();
        p.window.eof = !more;
        p.window.whole = !more && (p.window.from_start || p.find_window_at_view_start);
        p.window.read_to_end = !more;
        p.agr_row = Some(stands_on);
        Ok(())
    }

    /// A filter landed the part `st`. An editable part in a descending view of another key asks for the end of a full load at once
    /// (SDP3E/F_Z_OK_20 `F[F-:17 R7 ... >16 R7 R16 N1=0:16]`); a read-only part does not (SDP3R/F_Z_OK_20).
    pub(super) fn landed_part_after_filter(&mut self, st: &St) -> Result<(), Signal> {
        let other_key_down = {
            let rec = self.page_rec(st);
            let r = rec.borrow();
            r.key != 0 && !r.ascending
        };
        if other_key_down && self.is_landed_part(st)? && self.load_without_end(st) && self.editable_part(st)? {
            self.read_end_of_load(st)?;
        }
        Ok(())
    }

    /// `Last()` on the part `st` starts; whether the part follows the rule. A full load asks for its end first.
    pub(super) fn landed_part_before_last(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.is_landed_part(st)? {
            return Ok(false);
        }
        let asks = self.load_without_end(st);
        if asks {
            self.read_end_of_load(st)?;
        }
        Ok(asks || self.editable_part(st)?)
    }

    /// The part `st` saved the row the test typed in: a call that goes to a row runs its pending read with the save
    /// (QP3E/F_PSET_NEXT_OK_3 `NEXT=1[R1]`, F_PSET_F2_OK_3 `F*[R1 F-:11 ...]`, BP3E/F_LAST_PSET_GTK1_OK_2 `GTK1=1[R2]`). `First()` and
    /// `Previous()` on the first row leave it (F_PSET_FIRST_OK_3 `FIRST=1[] OK[R1]`), and so does the save of an Update the host's
    /// OnValidate asked for (ULP1R/F_NEXT_M3_OK_3).
    pub(super) fn landed_part_saved(&mut self, st: &St) -> Result<(), Signal> {
        use PageMethod as M;
        if !self.is_landed_part(st)? {
            return Ok(());
        }
        let (host, _) = Self::tree_root(st);
        let call = host.borrow().tree_calls.last().map(|c| c.call);
        let goes_to_a_row = match call {
            Some(TestCall::Page(M::Next | M::Last | M::GoToKey) | TestCall::Other(M::SetFilter)) => true,
            Some(TestCall::Page(M::First | M::Previous)) => !self.landed_part_on_first_row(st)?,
            _ => false,
        };
        match goes_to_a_row {
            true => self.read_pending_row(st),
            false => Ok(()),
        }
    }

    /// The row `part` stands on, asked for with `=` where the part declares OnFindRecord.
    fn read_row_asked_for(&mut self, part: &St) -> Result<(), Signal> {
        if !Self::on_stored_row(part) {
            return Ok(());
        }
        if self.page_rec(part).borrow().key != 0 {
            self.read_row(part)?;
        }
        if !self.declares(part, "onfindrecord") || self.nav_find(part, "=")? {
            self.read_row(part)?;
        }
        Ok(())
    }

    /// OK, the end and the error of the handler run the pending reads, the last part first (TP3R/F_G_OK_3 `2R1 R1`).
    pub(super) fn read_rows_filter_left(&mut self, st: &St) -> Result<(), Signal> {
        let landed = self.landed_parts(st)?;
        landed.iter().rev().try_for_each(|part| self.read_pending_row(part))
    }

    /// The page closes with `action`. A Cancel ends one part before the next: the pending read, then the row once more
    /// (TP3R/F_G_CA_3 `R1 F=:11 R1 2R1 2F=:11 2R1`), wherever the part stands (P3R/F_NEXT_CA_2 `F=:12 R2`).
    pub(super) fn landed_parts_at_close(&mut self, st: &St, action: &str) -> Result<(), Signal> {
        if action == "Cancel" {
            for part in self.landed_parts(st)? {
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
        for part in self.landed_parts(st)? {
            part.borrow_mut().server_lag = None;
            part.borrow_mut().row_unread = false;
        }
        Self::end_landings(st);
        Ok(())
    }

    fn end_landings(st: &St) {
        Self::tree_root(st).0.borrow_mut().lookup_reads_ended = true;
    }

    /// The test's call `call` on the page of `st` starts. An action of the host runs the pending read of every part, an action of a
    /// part its own alone (TP3R/F_G_PACT_OK_3).
    pub(super) fn landed_parts_before_call(&mut self, st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        let Some(call) = call else { return Ok(()) };
        let landed = self.landed_parts(st)?;
        if landed.is_empty() {
            return Ok(());
        }
        if call == TestCall::Other(PageMethod::Invoke) {
            let own = self.is_landed_part(st)?;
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
            // Only a landing from `-` left out the read main makes; the open of a descending part keeps main's reads.
            for part in landed.iter().rev().filter(|p| p.borrow().find_window_at_view_start) {
                self.read_pending_row(part)?;
            }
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

    /// Whether `call` is none of the matrix. On a full load without its end Caption, `GoToKey`, a `Next()` off the load and, where the
    /// view holds more than the load, `Last()` read at the call in ways the runner does not follow (P3R/F_PC_OK_20, F_GTK_OK_20).
    fn ends_landing(&mut self, st: &St, landed: &[St], call: TestCall) -> Result<bool, Signal> {
        use PageMethod as M;
        let full = landed.iter().any(|p| self.load_without_end(p));
        let own = self.is_landed_part(st)?;
        Ok(match call {
            TestCall::Read | TestCall::Write(_) | TestCall::Page(M::Filter | M::OK | M::Cancel) => false,
            TestCall::Other(M::SetFilter | M::Editable | M::Enabled | M::Visible) => false,
            TestCall::Other(M::Caption) => full,
            TestCall::Other(m) => !Self::field_read(m),
            TestCall::Page(M::First | M::Previous) => !own,
            TestCall::Page(M::Next) => !own || (full && self.on_last_row_held(st)?),
            TestCall::Page(M::GoToKey) => !own || full,
            TestCall::Page(M::Last) => !own || (full && self.view_row_count(st)? as usize != st.borrow().window.len()),
            TestCall::Page(_) => true,
        })
    }

    /// Whether `st` stands on the last row of its window.
    fn on_last_row_held(&mut self, st: &St) -> Result<bool, Signal> {
        let last = st.borrow().window.last().map(|w| w.key.clone());
        let stands_on = self.row_key(&self.page_rec(st))?;
        Ok(last.is_some_and(|k| Self::same_key(&k, &stands_on)))
    }

    /// Whether the part `st` stands on the first row of its view: `Previous()` answers No there and asks
    /// OnNextRecord nothing.
    pub(super) fn landed_part_on_first_row(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.is_landed_part(st)? {
            return Ok(false);
        }
        let key = {
            let s = st.borrow();
            if !(s.find_window_at_view_start || s.window.from_start) {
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

    /// Whether the part `part` follows the rule and read again from the row it stands on: the pending read, OnFindRecord(`=>`, in a descending view `=<`), the rows
    /// from there on, then the rows above it, which leaves the read of its own row pending again (QP3R/F_NEXT_HACT_OK_3). After an
    /// action of the host and after an Update of the host or the part (UHP3R/F_M2_OK_3, ULP3R/F_M2_OK_3).
    pub(super) fn landed_part_reads_again(&mut self, part: &St) -> Result<bool, Signal> {
        if !self.is_landed_part(part)? {
            return Ok(false);
        }
        self.read_again_from_its_row(part)
    }

    fn read_again_from_its_row(&mut self, part: &St) -> Result<bool, Signal> {
        if part.borrow().dirty {
            return Ok(false);
        }
        assume(Assumption::LinkedPartFilterLanding);
        self.read_pending_row(part)?;
        let which = if self.page_rec(part).borrow().ascending {
            "=>"
        } else {
            "=<"
        };
        self.read_part_from_its_row(part, which)?;
        let mut p = part.borrow_mut();
        p.find_window_at_view_start = true;
        p.refresh.cancel();
        Ok(true)
    }

    /// The own action of the part `st` ran. A part that follows the rule reads its row and then its rows again, with an Update in the
    /// action or without, with OnFindRecord or without (P3R/F_PACT_OK_3, P1R/F_PACT_OK_3, UHP3R/F_PUPD_OK_3); true then.
    pub(super) fn landed_part_after_own_action(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.is_landed_part(st)? {
            return Ok(false);
        }
        // On the only row of a part without OnFindRecord the action read it already (P1R/F_PACT_OK_1 `R1 pAct R1 R1`).
        let read_by_action = !self.declares(st, "onfindrecord") && st.borrow().window.len() == 1;
        if !read_by_action {
            self.read_row(st)?;
        }
        self.landed_part_reads_again(st)
    }

    /// The refresh of the host `st` after its own action starts: a part the action asked for an Update reads its row once more,
    /// before any part reads again (UOP3R/F_HUPD_OK_3 `hUpd 2F=:11 2R1 F=>:11`).
    pub(super) fn landed_parts_asked_in_action(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().host.is_some() || st.borrow().running_action.is_none() {
            return Ok(());
        }
        for part in self.landed_parts(st)? {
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
        for part in self.landed_parts(st)? {
            if part.borrow().refresh.asked_by_update() {
                self.read_again_from_its_row(&part)?;
            }
        }
        Ok(())
    }

    /// The host hands its row to the part `part`, whose link stays the same: true when the part follows the rule, which then says
    /// what is read. The host's action and an Update in the OnValidate of a page variable read again. The save of the host's row
    /// before the action (QP3R/F_SFLD_HACT_OK_3) and the same value in the linked field (QP3R/F_SLNK_SLNK_OK_3) read nothing.
    pub(super) fn landed_part_keeps_link(&mut self, host: &St, part: &St) -> Result<bool, Signal> {
        if !self.is_landed_part(part)? {
            return Ok(false);
        }
        let (call, on_host) = match host.borrow().tree_calls.last() {
            Some(c) => (Some(c.call), c.part.is_none()),
            None => (None, false),
        };
        // The index is one of the host's controls only when the call was made on the host.
        let updated = on_host
            && matches!(call, Some(TestCall::Write(i))
                if matches!(page_of(&self.engine(), host).controls[i].binding, ir::Binding::Var(_)));
        let reads = match call {
            Some(TestCall::Write(_)) => updated,
            _ => host.borrow().running_action.is_some() && !host.borrow().action_saves_first,
        };
        Ok(!reads || self.read_again_from_its_row(part)?)
    }
}
