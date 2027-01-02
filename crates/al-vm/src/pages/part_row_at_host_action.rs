//! A host action while the test stands below the first row of a temporary ListPart whose rows an OnValidate of the host made
//! it read again (`part_reread_after_host_rebuild.rs`): BC's client keeps that row. The part reads it before the action, reads
//! its rows from it after the action, and reads it once more at the close (al-runner issue 12572).
//!
//! Measured by corpus PR 3010 (pages/parts/PartReadAfterHostVariableRebuild.al, `OpenCard_OnSecondRowThenAction_..` and its
//! three siblings) and by corpus PR 3317 (pages/parts/PartRowAtHostAction.al, codeunit "PAG HA Tests"), one test per body of the
//! action. What the body does decides nothing before the action: BC reads the row, then runs it. Assumption
//! `part-reread-after-host-variable-rebuild` until those probes are pinned. On the first row, and in every other shape, main's
//! path stays.
//!
//! Entry points: `read_part_rows_before_action` and `keep_part_rows_after_action` (by `actions.rs` `action_invoke_body`),
//! `read_part_from_action_row` (by `parts.rs` `sync_part`), `end_part_rows_at_action` (by `actions.rs` `action_invoke`).

use super::pinned_shape::TestCall;
use super::state::row_block::exceeds_a_load;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// The row a part stood on when a host action started.
#[derive(Debug, Clone)]
pub struct RowAtHostAction {
    row: Vec<Value>,
    /// How many rows the part had.
    rows: usize,
    /// Once the action returned and the part keeps the row: how often the part reads it before it reads its rows.
    reads_first: Option<usize>,
}

impl Session {
    /// Before the OnAction of control `idx` of `host`: the part reads the row the client stands on, whatever the action does
    /// (`Empty_ReadsRowTwo`, `Fails_ReadsRowTwoBefore`, `ClosesHost_ReadsRowTwoBefore`).
    pub(super) fn read_part_rows_before_action(&mut self, host: &St, idx: usize) -> Result<(), Signal> {
        let engine = self.engine();
        let control = &page_of(&engine, host).controls[idx];
        let Some((part_idx, part)) = Self::only_part(host) else {
            return Ok(());
        };
        if control.trigger("onaction").is_none() || control.run_object.is_some() || !control.ext_triggers.is_empty() {
            return Ok(());
        }
        let Some((read_at, _, calls)) = part.borrow().reread_at_changes else {
            return Ok(());
        };
        let rec = self.page_rec(&part);
        let measured = self.store_changes(&rec) == read_at
            && !host.borrow().dirty
            && !self.declares(host, "onaftergetrecord")
            && !self.declares(host, "onaftergetcurrrecord")
            && host.borrow().test_open_edit()
            && self.plain_part(host, part_idx, &part)
            && self.rebuild_part_measured(host, part_idx, &part)
            && Self::in_key_order_unfiltered(&rec)
            && self.calls_before_action_measured(host, calls);
        if !measured {
            return Ok(());
        }
        let row = self.row_key(&rec)?;
        let keys = self.row_keys(&rec)?;
        // On the first row nothing is read before the action (`OnFirstRow_ReadsNothingBefore`). Below the first 20 rows BC reads
        // the rows above in two goes (corpus PR 3317, `OnRowTwentyTwoOfTwentyFive_..`); the runner does not model that.
        let below_first = keys
            .iter()
            .position(|k| Self::same_key(k, &row))
            .is_some_and(|at| at > 0 && !exceeds_a_load(at + 1));
        if !below_first || !self.stand_on_row(&part, &row)? {
            return Ok(());
        }
        assume(Assumption::PartRereadAfterHostVariableRebuild);
        self.page_trigger(&part, "onaftergetrecord", vec![])?;
        part.borrow_mut().row_at_host_action = Some(RowAtHostAction {
            row,
            rows: keys.len(),
            reads_first: None,
        });
        Ok(())
    }

    /// After the OnAction returned: the part stays on its row while the action left that row in the part, whatever else the
    /// action did, to the part (`Refill5_StaysOnRowTwo`, `AddsRow_StaysOnRowTwo`) or to the host (`MovesHost_StaysOnRowTwo`,
    /// `ModifiesHead_StaysOnRowTwo`). With its row gone it lands on the first (`Refill1_LandsOnRowOne`), main's path.
    pub(super) fn keep_part_rows_after_action(&mut self, host: &St) -> Result<(), Signal> {
        let Some((_, part)) = Self::only_part(host) else {
            return Ok(());
        };
        let Some(mut kept) = part.borrow_mut().row_at_host_action.take() else {
            return Ok(());
        };
        let rec = self.page_rec(&part);
        // A filter or another order the action's code set on the part is not taken over by BC's client; not modelled.
        if !host.borrow().open || !Self::in_key_order_unfiltered(&rec) {
            return Ok(());
        }
        let keys = self.row_keys(&rec)?;
        let holds = |key: &[Value]| keys.iter().any(|k| Self::same_key(k, key));
        let stands = self.row_key(&rec)?;
        // More rows than one read holds are measured only where the action left their number as it was
        // (`OnRowThreeOfTwentyFive_..`, `OnRowTenOfTwentyFive_..`).
        if !holds(&kept.row) || !holds(&stands) || (exceeds_a_load(keys.len()) && keys.len() != kept.rows) {
            return Ok(());
        }
        let reads_first = {
            let p = part.borrow();
            let moved = !Self::same_key(&stands, &kept.row);
            match (
                p.refresh.asked(),
                p.refresh.asked_by_update(),
                p.refresh.asked_by_update_false(),
            ) {
                // `KeepsRows_..` and `Refill3OnTwo_..` `R2=702;R3=703;..`, `Refill3_..` `R2=702;R2=702;R3=703;..`.
                (false, ..) => usize::from(moved),
                // `Refill3OnTwoUpdate_..` once, `Refill3Update_..` and `Refill3UpdateTwice_..` twice.
                (true, true, true) => 1 + usize::from(moved),
                // `Refill3UpdateSave_..` and `Refill3OnTwoUpdateSave_..` once.
                (true, true, false) => 1,
                (true, false, _) => return Ok(()),
            }
        };
        kept.reads_first = Some(reads_first);
        part.borrow_mut().row_at_host_action = Some(kept);
        Ok(())
    }

    /// The read of `part` the host's refresh after the action makes: the row kept `reads_first` times, then from it down the
    /// window and back up over the rows above it (`OneLog_StaysOnRowTwo` `R2=202;R3=203;R2=202;R1=201;`). False: no row was
    /// kept, or the action still runs.
    pub(super) fn read_part_from_action_row(&mut self, host: &St, part: &St) -> Result<bool, Signal> {
        let kept = part.borrow().row_at_host_action.clone();
        let Some((row, reads_first)) = kept.and_then(|k| Some((k.row, k.reads_first?))) else {
            return Ok(false);
        };
        part.borrow_mut().row_at_host_action = None;
        if !self.stand_on_row(part, &row)? {
            return Ok(false);
        }
        let calls = host.borrow().tree_calls.len();
        self.reread_rebuilt_part(part, true, reads_first, calls)?;
        Ok(true)
    }

    /// The action is over, also by an error: no later read starts from the row kept.
    pub(super) fn end_part_rows_at_action(host: &St) {
        if let Some((_, part)) = Self::only_part(host) {
            part.borrow_mut().row_at_host_action = None;
        }
    }

    /// Whether `part` read its row before the host action that runs now.
    pub(super) fn part_row_read_before_action(part: &St) -> bool {
        part.borrow().row_at_host_action.is_some()
    }

    /// A temporary part asked for `CurrPage.Update` inside a control's OnValidate of its top-level host: the row its `Rec`
    /// holds there. The runner's `Rec` is on the client's row again when the OnValidate returned, so the code's row is read
    /// here.
    pub(super) fn note_row_at_update(&mut self, part: &St) -> Result<(), Signal> {
        let host = part.borrow().host.clone().and_then(|(h, _)| h.upgrade());
        let in_validate = host.is_some_and(|h| {
            let h = h.borrow();
            h.host.is_none() && h.control_onvalidate.is_some()
        });
        if !in_validate || !self.has_source(part) {
            return Ok(());
        }
        let rec = self.page_rec(part);
        if rec.borrow().temporary {
            let key = self.row_key(&rec)?;
            part.borrow_mut().row_at_update = Some(key);
        }
        Ok(())
    }

    /// Whether the part's read that noted `mark` calls of the test was the one after a host action. A part left with one row,
    /// its own gone, then reads nothing at the close (corpus PR 3317, `Set_OneRow`).
    pub(super) fn part_read_after_action(host: &St, mark: usize) -> bool {
        let h = host.borrow();
        let last = mark.checked_sub(1).and_then(|at| h.tree_calls.get(at));
        last.is_some_and(|c| c.part.is_none() && matches!(c.call, TestCall::Other(PageMethod::Invoke)))
    }

    /// How the host's control set again is served for the row the client stands on: `None` keeps main's answer, else whether
    /// the part's first read of that row is skipped. After a host action (`part_read_after_action`) a `Rec` left on the
    /// client's row (`left_on_it`) was measured with one `CurrPage.Update(false)` (corpus PR 3317, `Set_RecOnTwo`,
    /// `PartFirst_Set`), and a `Rec` left elsewhere only with that row below the first (`client_first`; `Set_RecOnThree`).
    /// Without an action the row is always read first, and `Rec` moved off the first row was not measured.
    pub(super) fn served_client_row(
        after_action: bool,
        client_first: bool,
        moved_off: bool,
        left_on_it: bool,
        asks: &[bool],
    ) -> Option<bool> {
        if !after_action {
            return (!(client_first && moved_off)).then_some(false);
        }
        let measured = if left_on_it { asks == [false] } else { !client_first };
        measured.then_some(left_on_it)
    }

    /// The one part of a host without hidden parts. Several parts on one host are al-runner issue 12546.
    fn only_part(host: &St) -> Option<(usize, St)> {
        let h = host.borrow();
        match (&h.parts[..], h.hidden_parts.is_empty()) {
            ([one], true) => Some(one.clone()),
            _ => None,
        }
    }

    fn in_key_order_unfiltered(rec: &Rec) -> bool {
        let r = rec.borrow();
        r.filters.is_empty() && !r.marked_only && r.key == 0 && r.adhoc.is_none() && r.ascending
    }

    /// `Rec` of `part` holds the stored row `key`. False: the view has no such row.
    pub(super) fn stand_on_row(&mut self, part: &St, key: &[Value]) -> Result<bool, Signal> {
        let rec = self.page_rec(part);
        let used = self.ret_used;
        let view = self.view_rows(&rec, usize::MAX);
        self.ret_used = used;
        let table = self.table(&rec)?;
        let Some(row) = view?.into_iter().find(|r| Self::same_key(&table.primary_key(r), key)) else {
            return Ok(false);
        };
        rec.borrow_mut().fields = row.into();
        Ok(true)
    }
}
