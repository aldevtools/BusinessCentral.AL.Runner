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
//! - It comes from a landing that reads forward from `-` (P3R/F_Z_OK_3), from a move, and from `Last()` (`row_unread`). BC also leaves
//!   one from the open of a descending part that steps back over rows (NDP3R/OK_3 `OK[2R1]`): that open read is refused (`rows.rs`).
//! - OK, Cancel, the end or the error of the handler, an action and an Update of the part run it. So does the call that leaves a row the
//!   test typed in (`landed_part_saved`). A value read, a SetValue and `Previous()` on the first row leave it.
//! - A Cancel asks for the row with `=`, an action and an Update with `=>`, in a descending view `=<` (DDP3R/M2_OK_3). A part sorted by
//!   another key than the primary key reads its row once more before it asks (SAP3R/F_Z_CA_1 `CA[R1 F=:11 R1]`).
//! - A SetValue on a linking field: the part finds its row with `=><` from the row its client read last (`link_finds_part_from`).
//! - A load that is full holds no end: `landed_part_loads.rs` has the loads after it.

use super::pinned_shape::TestCall;
use super::state::row_block::{LoadRows, fills_a_load};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// How far a lookup host is in the rule of this module.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum LookupReads {
    #[default]
    Followed,
    /// The test's OK or Cancel ran the pending reads; the close saves the row the test typed next. The next call ends it.
    Closing,
    /// The host's own `CurrPage.Update` was asked from the OnValidate of a control that is not bound to a page variable. No
    /// cell measures that: the rule ends where the parts would read, or at the next call.
    Ending,
    /// The page closed, or the test made a call the matrix does not hold.
    Ended,
}

impl Session {
    /// The parts of the page tree of `st` that follow the rule, first part first.
    fn landed_parts(&self, st: &St) -> Vec<St> {
        let (host, _) = Self::tree_root(st);
        let h = host.borrow();
        if !h.lookup {
            return Vec::new();
        }
        let parts = h.parts.iter().chain(h.hidden_parts.iter());
        parts
            .map(|(_, part)| part)
            .filter(|p| self.is_landed_part(p))
            .cloned()
            .collect()
    }

    /// Whether `st` is a part on a stored row that follows the rule.
    pub(super) fn is_landed_part(&self, st: &St) -> bool {
        Self::on_stored_row(st) && self.follows_lookup_rule(st)
    }

    /// Whether `st` is a part that follows the rule, also while its open reads the rows.
    pub(super) fn follows_lookup_rule(&self, st: &St) -> bool {
        let (host, control) = Self::tree_root(st);
        control.is_some_and(|control| self.lookup_part_reads(&host, st, control))
    }

    /// The page facts of the rule, on a host whose test made no call that ends it.
    pub(super) fn lookup_part_reads(&self, host: &St, part: &St, control: usize) -> bool {
        let follows = matches!(host.borrow().lookup_reads, LookupReads::Followed | LookupReads::Ending)
            && !host.borrow().tree_calls_unknown;
        follows && self.linked_part_of_lookup(host, part, control)
    }

    fn on_stored_row(part: &St) -> bool {
        let p = part.borrow();
        p.open && p.cursor == Cursor::Row && !p.draft
    }

    /// OnAfterGetRecord for the row `part` stands on, a read main does not make.
    pub(super) fn read_row(&mut self, part: &St) -> Result<(), Signal> {
        assume(Assumption::LinkedPartFilterLanding);
        self.page_trigger(part, "onaftergetrecord", vec![]).map(|_| ())
    }

    /// The pending read of `part`. The new line of an editable part leaves none (P1E/F_NEXT_ERR_1).
    pub(super) fn read_pending_row(&mut self, part: &St) -> Result<(), Signal> {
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

    pub(super) fn editable_part(&self, part: &St) -> Result<bool, Signal> {
        Ok(!flag_denied(&self.engine(), part.borrow().object as usize, "Editable")?)
    }

    /// Whether the rows `part` holds are one full load whose end it does not know.
    fn load_without_end(&self, part: &St) -> bool {
        let full = fills_a_load(part.borrow().window.len()) && !part.borrow().window.eof;
        full && self.declares(part, "onfindrecord")
    }

    /// A filter landed the part `st`: the client selects its row.
    pub(super) fn landed_part_after_filter(&mut self, st: &St) -> Result<(), Signal> {
        if self.is_landed_part(st) {
            self.select_row_landed_on(st)?;
            // An ascending part keeps its first load (FAP2E/G_SEL2_OK_21).
            let descending = !self.page_rec(st).borrow().ascending;
            if descending && self.declares(st, "onfindrecord") && self.next_load_due(st, true)? {
                self.read_next_load(st, true, LoadRows::ALoad)?;
            }
        }
        Ok(())
    }

    /// `Last()` on the part `st` starts: a full load asks for its end first. Whether the row it goes to stays unread: on an editable
    /// part (BAP1E/LAST2_SEL2_OK_21 `SEL2[2R21 2R21 2sel`, not editable BAP1R/LAST2_SEL2_OK_21 `SEL2[2R21 2sel`).
    pub(super) fn landed_part_before_last(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.is_landed_part(st) {
            return Ok(false);
        }
        if self.load_without_end(st) || self.rows_past_load(st, true)? {
            self.read_next_load(st, true, LoadRows::ToEnd)?;
        }
        self.editable_part(st)
    }

    /// The part `st` saved the row the test typed in: a call that goes to a row runs its pending read with the save
    /// (QP3E/F_PSET_NEXT_OK_3 `NEXT=1[R1]`, F_PSET_F2_OK_3 `F*[R1 F-:11 ...]`, BP3E/F_LAST_PSET_GTK1_OK_2 `GTK1=1[R2]`). `First()` and
    /// `Previous()` on the first row leave it (F_PSET_FIRST_OK_3 `FIRST=1[] OK[R1]`), and so does the save of an Update the host's
    /// OnValidate asked for (ULP1R/F_NEXT_M3_OK_3).
    pub(super) fn landed_part_saved(&mut self, st: &St) -> Result<(), Signal> {
        use PageMethod as M;
        let (host, _) = Self::tree_root(st);
        let reads = host.borrow().lookup_reads;
        if reads == LookupReads::Closing || (reads == LookupReads::Followed && Self::invokes_close(st)) {
            return self.parts_before_read_saved_row(&host, st);
        }
        if !self.is_landed_part(st) {
            return Ok(());
        }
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

    /// The test's OK or Cancel saved the row it typed in the part `saved`, whose pending read runs with the save. Then each part before
    /// it over the same table that holds the row reads it, its own row once, asked for with `=` (NAPP3E/PSET2_OK_3 `OK[F=:11 R1]`),
    /// another row once more before it asks, and then its own (NDPP1E/PSET2_OK_3 `OK[R3 R3 R1]`, KDPP3E/G_PSET2_OK_3
    /// `OK[2R3 R3 F=:13 R3 R1]`).
    fn parts_before_read_saved_row(&mut self, host: &St, saved: &St) -> Result<(), Signal> {
        let parts = host.borrow().parts.clone();
        let Some(at) = parts.iter().position(|(_, p)| Rc::ptr_eq(p, saved)) else {
            return Ok(());
        };
        if !self.linked_part_of_lookup(host, saved, parts[at].0) {
            return Ok(());
        }
        self.read_pending_row(saved)?;
        let saved = self.page_rec(saved);
        let (row, key) = (saved.borrow().fields.clone(), self.row_key(&saved)?);
        for (control, part) in &parts[..at] {
            let rec = self.page_rec(part);
            let same_view = {
                let (r, s, p) = (rec.borrow(), saved.borrow(), part.borrow());
                r.table == s.table
                    && !r.temporary
                    && !s.temporary
                    && r.ascending
                    && r.key == 0
                    && !p.dirty
                    && p.window.iter().any(|w| Self::same_key(&w.key, &key))
            };
            if !same_view || !Self::on_stored_row(part) || !self.linked_part_of_lookup(host, part, *control) {
                continue;
            }
            let own = std::mem::replace(&mut rec.borrow_mut().fields, row.clone());
            let own_key = self.table(&rec)?.primary_key(&own);
            if Self::same_key(&own_key, &key) {
                self.read_row_asked_for(part)?;
                continue;
            }
            self.read_row(part)?;
            self.read_row_asked_for(part)?;
            rec.borrow_mut().fields = own;
            self.read_row(part)?;
        }
        Ok(())
    }

    /// Whether the test's last call wrote a control of `host`, with `part` among its visible parts.
    pub(super) fn host_field_written(host: &St, part: &St) -> bool {
        let h = host.borrow();
        matches!(h.tree_calls.last(), Some(c) if c.part.is_none() && matches!(c.call, TestCall::Write(_)))
            && h.parts.iter().any(|(_, p)| Rc::ptr_eq(p, part))
    }

    /// The SetValue that runs on a linking field of `host` changes the view of `part`: the row its client read last, from which it
    /// finds its row in the new view (`landed_part_from_row`). A client that reads no more from there than the row it stands on
    /// has no read pending. None: the part does not follow the rule.
    pub(super) fn link_finds_part_from(&mut self, host: &St, part: &St) -> Result<Option<Vec<Value>>, Signal> {
        let control = Self::tree_root(part).1;
        let follows = host.borrow().lookup_reads == LookupReads::Followed && !host.borrow().tree_calls_unknown;
        if !Self::host_field_written(host, part)
            || !Self::on_stored_row(part)
            || !(follows && control.is_some_and(|c| self.linked_lookup_page_facts(host, part, c)))
            || self.view_row_count(part)? == 0
        {
            return Ok(None);
        }
        let stands_on = self.page_rec(part).borrow().fields.to_vec();
        let p = part.borrow();
        let read_last = p
            .agr_row
            .as_ref()
            .and_then(|k| p.window.iter().find(|w| Self::same_key(&w.key, k)));
        Ok(Some(read_last.map_or(stands_on, |row| row.stored.clone())))
    }

    /// The part `part` finds its row in its new view with `=><` from `row` and reads the rows around it; the read of the row it stands
    /// on stays pending after a read upward (NDPP1E/SLNK_OK_3 `SLNK[... 2R51 2R52 2R100] OK[2R51]`).
    pub(super) fn landed_part_from_row(&mut self, part: &St, row: Vec<Value>) -> Result<(), Signal> {
        assume(Assumption::LinkedPartFilterLanding);
        self.page_rec(part).borrow_mut().fields = row.into();
        self.read_part_from_its_row(part, "=><")
    }

    /// The open of `st` steps back over the rows above the one it lands on: a part does it by this rule, a page by the corpus.
    pub(super) fn part_steps_back_at_open(st: &St) {
        if st.borrow().host.is_some() {
            assume(Assumption::LinkedPartFilterLanding);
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
        let landed = self.landed_parts(st);
        landed.iter().rev().try_for_each(|part| self.read_pending_row(part))
    }

    /// The page closes with `action`. A Cancel ends one part before the next: the pending read, then the row once more
    /// (TP3R/F_G_CA_3 `R1 F=:11 R1 2R1 2F=:11 2R1`), wherever the part stands (P3R/F_NEXT_CA_2 `F=:12 R2`).
    pub(super) fn landed_parts_at_close(&mut self, st: &St, action: &str) -> Result<(), Signal> {
        let landed = self.landed_parts(st);
        if action == "Cancel" {
            // Each value the test typed is saved before a row is read again (P3R/F_PSET_CA_1 `saved=1/0/1`, NDPP1E/PSET2_CA_3
            // `CA[R3 R3 R1 R1 2R3]`).
            landed.iter().try_for_each(|part| self.save_row(part).map(|_| ()))?;
            for part in self.landed_parts(st) {
                self.read_pending_row(&part)?;
                self.read_row_asked_for(&part)?;
            }
        } else {
            self.read_rows_filter_left(st)?;
        }
        // The close hands the server the row the part stands on, also when nothing is read there: the selection after a `Next` onto
        // the row read last names that row (P1R/F_NEXT_OK_2 `sel{Line No.: 2}`), not the one `server_row_lag.rs` keeps while the page is open.
        for part in self.landed_parts(st) {
            let mut p = part.borrow_mut();
            (p.server_lag, p.row_unread) = (None, false);
        }
        let closing = !landed.is_empty() && Self::invokes_close(st);
        Self::tree_root(st).0.borrow_mut().lookup_reads = match closing {
            true => LookupReads::Closing,
            false => LookupReads::Ended,
        };
        Ok(())
    }

    /// The rule ends for the whole page tree of `st`, from here on every part reads as on main. A landing from `-` left out a read main
    /// makes, so each part with such a landing runs its pending read first, the last part first; the open of a descending part keeps
    /// main's reads.
    fn end_landings(&mut self, st: &St) -> Result<(), Signal> {
        for part in self.landed_parts(st).iter().rev() {
            if part.borrow().find_window_at_view_start {
                self.read_pending_row(part)?;
            }
        }
        Self::tree_root(st).0.borrow_mut().lookup_reads = LookupReads::Ended;
        Ok(())
    }

    /// The test's call `call` on the page of `st` starts. An action of the host runs the pending read of every part, an action of a
    /// part its own alone (TP3R/F_G_PACT_OK_3).
    pub(super) fn landed_parts_before_call(&mut self, st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        let Some(call) = call else { return Ok(()) };
        if matches!(
            Self::tree_root(st).0.borrow().lookup_reads,
            LookupReads::Closing | LookupReads::Ending
        ) {
            self.end_landings(st)?;
        }
        Self::selection_before_call(st, call, Self::invokes_close(st));
        if call == TestCall::Other(PageMethod::Invoke) && self.on_new_line_after_only_row(st) {
            return self.read_row(st);
        }
        let landed = self.landed_parts(st);
        if landed.is_empty() {
            return Ok(());
        }
        // An action of a part with OnFindRecord on its new line has no rule: it ends the landing.
        let on_new_line = self.follows_lookup_rule(st) && !Self::on_stored_row(st);
        if call == TestCall::Other(PageMethod::Invoke) && !on_new_line {
            let own = self.is_landed_part(st);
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
        match self.ends_landing(st, &landed, call)? {
            true => self.end_landings(st),
            false => Ok(()),
        }
    }

    /// Whether the test's Invoke that starts is the one of `OK()` or `Cancel()` of the host.
    fn invokes_close(st: &St) -> bool {
        let (host, _) = Self::tree_root(st);
        let h = host.borrow();
        matches!(&h.tree_calls[..], [.., button, invoke]
            if invoke.part.is_none() && matches!(button.call, TestCall::Page(PageMethod::OK | PageMethod::Cancel)))
    }

    /// Whether `call` is none of the matrix. On a full load without its end Caption, `GoToKey`, a `Next()` that reaches its end and,
    /// where the view holds more than the load, `Last()` read at the call in ways the runner does not follow (P3R/F_PC_OK_20,
    /// F_GTK_OK_20, OQAP1E/NX19_OK_45).
    fn ends_landing(&mut self, st: &St, landed: &[St], call: TestCall) -> Result<bool, Signal> {
        use PageMethod as M;
        let full = landed.iter().any(|p| self.load_without_end(p));
        let own = self.is_landed_part(st);
        Ok(match call {
            TestCall::Read | TestCall::Write(_) | TestCall::Page(M::Filter | M::OK | M::Cancel) => false,
            TestCall::Other(M::SetFilter | M::Editable | M::Enabled | M::Visible) => false,
            TestCall::Other(M::Caption) => full,
            TestCall::Other(m) => !Self::field_read(m),
            TestCall::Page(M::First | M::Previous) => !own,
            TestCall::Page(M::Next) => !own || self.next_reaches_load_end(st)?,
            TestCall::Page(M::GoToKey) => !own || full,
            TestCall::Page(M::Last) => !own || (full && self.view_row_count(st)? as usize != st.borrow().window.len()),
            TestCall::Page(_) => true,
        })
    }

    /// Whether a `Next()` of `st` goes to or off the last row it holds, with a load after it: BC reads that load at the move
    /// (OQAP1E/NX19_CA_45 `NX19=1[R19 R20 R21 ...]`, OQAP3E/NX19_CA_20 `NX19=1[R19 R20 N1=0:20]`).
    fn next_reaches_load_end(&mut self, st: &St) -> Result<bool, Signal> {
        let held = st.borrow().window.len();
        let load_after = fills_a_load(held) && !st.borrow().window.eof;
        if !load_after || !(self.declares(st, "onfindrecord") || self.view_row_count(st)? as usize > held) {
            return Ok(false);
        }
        let stands_on = self.row_key(&self.page_rec(st))?;
        let p = st.borrow();
        Ok(p.window
            .iter()
            .skip(held - 2)
            .any(|w| Self::same_key(&w.key, &stands_on)))
    }

    /// Whether `st` stands on `held`, a row of its window.
    pub(super) fn stands_on(&self, st: &St, held: Option<&WindowRow>) -> Result<bool, Signal> {
        let stands_on = self.row_key(&self.page_rec(st))?;
        Ok(held.is_some_and(|w| Self::same_key(&w.key, &stands_on)))
    }

    /// Whether the part `st` stands on the first row of its view: `Previous()` answers No there and asks
    /// OnNextRecord nothing.
    pub(super) fn landed_part_on_first_row(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.is_landed_part(st) {
            return Ok(false);
        }
        let s = st.borrow();
        let first = (s.find_window_at_view_start || s.window.from_start) && self.stands_on(st, s.window.first())?;
        if first {
            assume(Assumption::LinkedPartFilterLanding);
        }
        Ok(first)
    }

    /// An Update in the OnValidate of a page variable of the host reached the part `part`: it reads again, or the rule ends.
    fn landed_part_after_update(&mut self, part: &St) -> Result<bool, Signal> {
        Ok(self.is_landed_part(part)
            && !self.update_ends_landing(part, false)?
            && self.landed_part_reads_again(part)?)
    }

    /// Ends the rule where the part `part`, which follows it, is in a state no Update is measured in; true then. The rule goes on on a
    /// part sorted by its primary key (UHP3R/F_M2_OK_3), and on another one that holds one load of an ascending view and stands on its
    /// first row (OKAP1E/O3_SLNK_M2_SEL_OK_2) or stands on its last row (`update_measured_on_last_row`). In the other states of such a
    /// part BC leaves out the pending read at some row counts (OKAP3E/LAST_M2_SEL_OK_2 `M2[hVal R2 F=>:12 ...]`,
    /// OKDP1E/O3_SLNK_M2_SEL_OK_21) or nobody measured it. With one row the first row serves a part that is not editable alone
    /// (HOKAP1R/LAST_M2_SEL_OK_1; on the editable HOKAP1E/LAST_M2_SEL_OK_1 BC reads something else). `host_keeps_row` is
    /// `update_measured_on_last_row`'s.
    pub(super) fn update_ends_landing(&mut self, part: &St, host_keeps_row: bool) -> Result<bool, Signal> {
        let (primary, ascending) = {
            let rec = self.page_rec(part);
            let r = rec.borrow();
            (r.key == 0, r.ascending)
        };
        let lone_row_of_editable = part.borrow().window.len() == 1 && self.editable_part(part)?;
        let measured = primary
            || (ascending
                && !lone_row_of_editable
                && Self::loads_held(part) == 1
                && self.stands_on(part, part.borrow().window.first())?)
            || self.update_measured_on_last_row(part, host_keeps_row)?;
        if !measured {
            self.end_landings(part)?;
        }
        Ok(!measured)
    }

    /// Whether the part `part` follows the rule and read again from the row it stands on: the pending read, OnFindRecord(`=>`, in a
    /// descending view `=<`), the rows from there on, then the rows above it, which leaves the read of its own row pending again
    /// (QP3R/F_NEXT_HACT_OK_3), and on an editable part the other loads it held (OQAP1E/O3_SLNK_HACT_SEL_OK_21 `HACT[... R70 R51 R70 R71]`). After an
    /// action of the host or the part and after an Update of the host or the part (UHP3R/F_M2_OK_3, ULP3R/F_M2_OK_3).
    pub(super) fn landed_part_reads_again(&mut self, part: &St) -> Result<bool, Signal> {
        if part.borrow().dirty || !self.is_landed_part(part) {
            return Ok(false);
        }
        assume(Assumption::LinkedPartFilterLanding);
        let loads = Self::loads_held(part);
        self.read_pending_row(part)?;
        let which = if self.page_rec(part).borrow().ascending {
            "=>"
        } else {
            "=<"
        };
        self.read_part_from_its_row(part, which)?;
        {
            let mut p = part.borrow_mut();
            p.find_window_at_view_start = true;
            p.refresh.cancel();
        }
        self.landed_part_reads_held_loads(part, loads)?;
        Ok(true)
    }

    /// The own action of the part `st` ran. A part that follows the rule reads its row and then its rows again, with an Update in the
    /// action or without, with OnFindRecord or without (P3R/F_PACT_OK_3, P1R/F_PACT_OK_3, UHP3R/F_PUPD_OK_3); true then.
    pub(super) fn landed_part_after_own_action(&mut self, st: &St) -> Result<bool, Signal> {
        if self.on_new_line_after_only_row(st) {
            // The action takes the part back to its only row (BAP1E/NEXT2_PACT2_OK_1 `PACT2[2R0 2pAct 2R1 2R1]`).
            let row = st.borrow().window.first().map(|w| w.stored.clone());
            if let Some(row) = row {
                self.page_rec(st).borrow_mut().fields = row.into();
            }
            self.read_part_from_its_row(st, "=><")?;
            self.read_row(st)?;
            // What the close reads after it is measured with OK alone, so the rule ends here (NAPP1E/NEXT2_SEL2_CA_1: BC reads
            // less at a Cancel on the new line's part than the rule does).
            self.end_landings(st)?;
            return Ok(true);
        }
        if !self.is_landed_part(st) {
            return Ok(false);
        }
        // On the only row of a part without OnFindRecord the action read it already (P1R/F_PACT_OK_1 `R1 pAct R1 R1`).
        let read_by_action = !self.declares(st, "onfindrecord") && st.borrow().window.len() == 1;
        if !read_by_action {
            self.read_row(st)?;
        }
        self.landed_part_reads_again(st)
    }

    /// Whether `st` is a part without OnFindRecord that a `Next()` took from its only row to the new line.
    fn on_new_line_after_only_row(&self, st: &St) -> bool {
        let p = st.borrow();
        let on_line = p.draft && !p.dirty && p.window.len() == 1;
        drop(p);
        on_line && !self.declares(st, "onfindrecord") && self.follows_lookup_rule(st)
    }

    /// The refresh of the host `st` after its own action starts: a part the action asked for an Update reads its row once more,
    /// before any part reads again (UOP3R/F_HUPD_OK_3 `hUpd 2F=:11 2R1 F=>:11`).
    pub(super) fn landed_parts_asked_in_action(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().host.is_some() || st.borrow().running_action.is_none() {
            return Ok(());
        }
        for part in self.landed_parts(st) {
            if part.borrow().refresh.asked_by_update() {
                self.read_row_asked_for(&part)?;
                part.borrow_mut().refresh.cancel();
            }
        }
        Ok(())
    }

    /// The SetValue `call` of a control of the host `st` ran: each part its OnValidate asked for an Update reads again. The other
    /// parts keep their pending read (ULP3R/F_M2_OK_3, UOP3R/F_M2_OK_3 `M2[hVal 2F=>:11 2R1 ...] OK[R1]`).
    ///
    /// A control bound to anything but a page variable ends the rule, for the part's own Update and for the host's.
    pub(super) fn landed_parts_after_write(&mut self, st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        let Some(TestCall::Write(control)) = call else {
            return Ok(());
        };
        if st.borrow().host.is_some() {
            return Ok(());
        }
        if st.borrow().lookup_reads == LookupReads::Ending {
            return self.end_landings(st);
        }
        for part in self.landed_parts(st) {
            if !part.borrow().refresh.asked_by_update() {
                continue;
            }
            match self.update_measured_from(st, control) {
                true => _ = self.landed_part_after_update(&part)?,
                false => self.end_landings(&part)?,
            }
        }
        Ok(())
    }

    /// Whether an Update is measured from the OnValidate of the control `control` of the host `st`: bound to a page variable.
    fn update_measured_from(&self, st: &St, control: usize) -> bool {
        matches!(
            page_of(&self.engine(), st).controls[control].binding,
            ir::Binding::Var(_)
        )
    }

    /// The host `st` asks its own `CurrPage.Update`: from the OnValidate of a control no Update is measured in, the rule ends
    /// (`LookupReads::Ending`). The trigger still runs, so nothing is read here.
    pub(super) fn note_landed_host_update(&self, st: &St) {
        if st.borrow().host.is_some() || self.landed_parts(st).is_empty() {
            return;
        }
        let call = st.borrow().tree_calls.last().copied();
        // The index is one of the host's controls only when the call was made on the host.
        if let Some(TestCall::Write(control)) = call.filter(|c| c.part.is_none()).map(|c| c.call)
            && !self.update_measured_from(st, control)
        {
            st.borrow_mut().lookup_reads = LookupReads::Ending;
        }
    }

    /// The host hands its row to the part `part`, whose link stays the same: true when the part follows the rule, which then says
    /// what is read. The host's action and an Update in the OnValidate of a page variable read again. The save of the host's row
    /// before the action (QP3R/F_SFLD_HACT_OK_3) and the same value in the linked field (QP3R/F_SLNK_SLNK_OK_3) read nothing.
    pub(super) fn landed_part_keeps_link(&mut self, host: &St, part: &St) -> Result<bool, Signal> {
        if !self.is_landed_part(part) {
            return Ok(false);
        }
        if Self::tree_root(part).0.borrow().lookup_reads == LookupReads::Ending {
            self.end_landings(part)?;
            return Ok(false);
        }
        let (call, on_host) = match host.borrow().tree_calls.last() {
            Some(c) => (Some(c.call), c.part.is_none()),
            None => (None, false),
        };
        // The index is one of the host's controls only when the call was made on the host.
        let updated = on_host && matches!(call, Some(TestCall::Write(i)) if self.update_measured_from(host, i));
        let acted = host.borrow().running_action.is_some() && !host.borrow().action_saves_first;
        match call {
            Some(TestCall::Write(_)) if updated => self.landed_part_after_update(part),
            Some(TestCall::Write(_)) => Ok(true),
            _ if acted => self.landed_part_reads_again(part),
            _ => Ok(true),
        }
    }
}
