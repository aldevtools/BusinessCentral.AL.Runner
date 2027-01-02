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
    /// The keys of the rows above it.
    above: Vec<Vec<Value>>,
    /// More rows than one read holds.
    exceeds_a_load: bool,
    /// The part's store counter.
    store_changes: u64,
    /// The `save` of each `CurrPage.Update` the part asked in the action.
    asks: Vec<bool>,
    host_update: HostUpdate,
    /// Once the action returned and the part keeps the row: how often the part reads it before it reads its rows.
    reads_first: Option<usize>,
}

/// The `CurrPage.Update` calls of the host in the action.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum HostUpdate {
    None,
    /// One, with the part on a later row: refused when the action did anything else to the part.
    Alone,
    /// The part stood on its first row at each: main's path after the action.
    OnFirstRow,
}

/// What the part's last rebuild read followed when the host's control is set again.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum LastPartRead {
    /// A host action, and no move in the part since.
    AfterAction,
    /// A host action, and the test moved in the part since.
    AfterActionThenMove,
    /// An earlier set, and no action since.
    AfterSet,
    /// A host action, then one set of the same control that only called into the part, so no read is noted.
    AfterActionThenQuietSet,
    /// No such read, or a call since that no cell has.
    Unknown,
}

/// Where the code left the part's `Rec`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum RecLeft {
    OnClientRow,
    /// On the part's first row, the client not there.
    OnFirst,
    Elsewhere,
}

impl LastPartRead {
    /// How the host's control set again is served for the row the client stands on: `None` keeps main's answer, else whether
    /// the part's first read of that row is skipped.
    ///
    /// After a host action, `Rec` on the client's row was measured with one `CurrPage.Update(false)` (corpus PR 3317,
    /// `Set_RecOnTwo`, `PartFirst_Set`), and `Rec` elsewhere only with the client below the first row (`client_first`;
    /// `Set_RecOnThree`, `Set_TwoUpdatesTrue`). Without an action the row is always read first, and a `Rec` that stays
    /// `moved_off` it was measured at a later set, the client below the first row: with one `Update(false)`
    /// (`NoAction_Set`, `NoAction_Set_RecOnThree`), and from the first row also with no Update or one `Update(true)`
    /// (`NoAction_Set_NoUpdate`, `NoAction_Set_UpdateTrue`). After an action and one quiet set, a `moved_off` `Rec` was
    /// measured with one `Update(false)` below the first row (`QuietSet_Set`); where no read is noted otherwise, main's
    /// answer stays.
    pub(super) fn served_client_row(
        self,
        client_first: bool,
        moved_off: bool,
        rec_left: RecLeft,
        asks: &[bool],
    ) -> Option<bool> {
        let on_client_row = rec_left == RecLeft::OnClientRow;
        let measured = match self {
            Self::AfterAction if on_client_row => asks == [false],
            Self::AfterAction => !client_first,
            Self::AfterActionThenMove => !(client_first && moved_off),
            Self::AfterSet if moved_off => {
                !client_first && (asks == [false] || (rec_left == RecLeft::OnFirst && matches!(asks, [] | [true])))
            }
            Self::AfterActionThenQuietSet if moved_off => !client_first && asks == [false],
            Self::AfterSet | Self::AfterActionThenQuietSet | Self::Unknown => !moved_off,
        };
        measured.then_some(self == Self::AfterAction && on_client_row)
    }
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
        let Some(at) = keys.iter().position(|k| Self::same_key(k, &row)) else {
            return Ok(());
        };
        if at == 0 || exceeds_a_load(at + 1) || !self.stand_on_row(&part, &row)? {
            return Ok(());
        }
        assume(Assumption::PartRereadAfterHostVariableRebuild);
        self.page_trigger(&part, "onaftergetrecord", vec![])?;
        part.borrow_mut().row_at_host_action = Some(RowAtHostAction {
            row,
            above: keys[..at].to_vec(),
            exceeds_a_load: exceeds_a_load(keys.len()),
            store_changes: read_at,
            asks: Vec::new(),
            host_update: HostUpdate::None,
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
        let in_view = host.borrow().open && Self::in_key_order_unfiltered(&rec);
        let store_changed = self.store_changes(&rec) != kept.store_changes;
        let stands = self.row_key(&rec)?;
        let moved = !Self::same_key(&stands, &kept.row);
        match kept.host_update {
            HostUpdate::None => {}
            // The cells have that Update and nothing done to the part.
            HostUpdate::Alone if !in_view || store_changed || moved || !kept.asks.is_empty() => {
                return Self::update_in_action_refused();
            }
            HostUpdate::Alone => {}
            HostUpdate::OnFirstRow => return Ok(()),
        }
        if !in_view {
            return Ok(());
        }
        let keys = self.row_keys(&rec)?;
        // In the cells that keep the row, the rows down to it stay as they were.
        let row_in_place = keys.get(kept.above.len()).is_some_and(|k| Self::same_key(k, &kept.row))
            && keys
                .iter()
                .zip(&kept.above)
                .all(|(now, before)| Self::same_key(now, before));
        // More rows than one read holds are measured only where the action left them as they were
        // (`OnRowThreeOfTwentyFive_..`, `OnRowTenOfTwentyFive_..`).
        if !row_in_place
            || !keys.iter().any(|k| Self::same_key(k, &stands))
            || (store_changed && (kept.exceeds_a_load || exceeds_a_load(keys.len())))
        {
            return Ok(());
        }
        // A refresh that waits without an Update of the part was not measured.
        let (asked, by_update) = {
            let refresh = &part.borrow().refresh;
            (refresh.asked(), refresh.asked_by_update())
        };
        let reads_first = match &kept.asks[..] {
            // `KeepsRows_..` and `Refill3OnTwo_..` `R2=702;R3=703;..`, `Refill3_..` `R2=702;R2=702;R3=703;..`.
            [] if !asked => usize::from(moved),
            // `Refill3OnTwoUpdate_..` once, `Refill3Update_..` and `Refill3UpdateTwice_..` twice.
            [false] | [false, false] if by_update => 1 + usize::from(moved),
            // `Refill3UpdateSave_..` and `Refill3OnTwoUpdateSave_..` once.
            [true] if by_update => 1,
            _ => return Ok(()),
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

    /// The action is over, also by an error: no later read starts from the row kept. An action that failed after a host
    /// `CurrPage.Update` was not measured: refused, as before the Update was served at all.
    pub(super) fn end_part_rows_at_action(host: &St, r: Result<Value, Signal>) -> Result<Value, Signal> {
        let kept = Self::only_part(host).and_then(|(_, part)| part.borrow_mut().row_at_host_action.take());
        let updated = kept.is_some_and(|k| k.reads_first.is_none() && k.host_update == HostUpdate::Alone);
        if updated && matches!(r, Err(Signal::Error(_))) {
            return Self::update_in_action_refused();
        }
        r
    }

    /// The host asked for `CurrPage.Update` in the action that runs now, `part` on a later row than its first or not.
    /// Whether that is refused: not for the first one beside a part that read its row before the action
    /// (`UpdatesHost_StaysOnRowTwo`, `UpdatesHostSave_StaysOnRowTwo`).
    pub(super) fn host_update_refused(part: &St, on_later_row: bool) -> bool {
        let mut p = part.borrow_mut();
        let Some(kept) = p.row_at_host_action.as_mut() else {
            return on_later_row;
        };
        match kept.host_update {
            HostUpdate::None => {
                kept.host_update = if on_later_row {
                    HostUpdate::Alone
                } else {
                    HostUpdate::OnFirstRow
                };
                false
            }
            HostUpdate::Alone => true,
            HostUpdate::OnFirstRow => on_later_row,
        }
    }

    /// Part `st` asked for `CurrPage.Update(save)` in the host action it read its row before.
    pub(super) fn note_part_update_in_host_action(st: &St, save: bool) {
        if let Some(kept) = st.borrow_mut().row_at_host_action.as_mut() {
            kept.asks.push(save);
        }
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

    /// What the part's read that noted `mark` calls of the test followed. A part left with one row, its own gone, reads
    /// nothing at the close `AfterAction` (corpus PR 3317, `Set_OneRow`), as on main with any Update.
    pub(super) fn last_part_read(&self, host: &St, mark: Option<usize>, quiet: Option<usize>) -> LastPartRead {
        let Some(mark) = mark else {
            return match quiet {
                Some(at) if Self::one_control_set_twice_since(host, at) => LastPartRead::AfterActionThenQuietSet,
                _ => LastPartRead::Unknown,
            };
        };
        let (after_action, moved) = {
            let h = host.borrow();
            let last = mark.checked_sub(1).and_then(|at| h.tree_calls.get(at));
            (
                last.is_some_and(|c| c.part.is_none() && matches!(c.call, TestCall::Other(PageMethod::Invoke))),
                h.tree_calls
                    .iter()
                    .skip(mark)
                    .any(|c| c.part.is_some() && matches!(c.call, TestCall::Page(_))),
            )
        };
        match (after_action, moved) {
            (true, false) => LastPartRead::AfterAction,
            (true, true) => LastPartRead::AfterActionThenMove,
            (false, _) if self.calls_since_rebuild_measured(host, mark) => LastPartRead::AfterSet,
            (false, _) => LastPartRead::Unknown,
        }
    }

    /// The host's control set only called into the part, so the read noted `mark` calls in is dropped: kept for the next set
    /// when it was the one after a host action (corpus PR 3317, `QuietSet_Set`).
    pub(super) fn note_quiet_call_after_action(&self, host: &St, part: &St, mark: Option<usize>) {
        if Self::only_part(host).is_some() && self.last_part_read(host, mark, None) == LastPartRead::AfterAction {
            part.borrow_mut().quiet_call_after_action = mark;
        }
    }

    /// The calls on `host` since `mark` are the quiet set and the set that runs now, of one control, and nothing else.
    fn one_control_set_twice_since(host: &St, mark: usize) -> bool {
        let h = host.borrow();
        let since: Vec<_> = h.tree_calls.iter().skip(mark).map(|c| (c.part, c.call)).collect();
        super::pinned_shape::tree_calls_all_kept(&h)
            && matches!(since[..], [(None, TestCall::Write(quiet)), (None, TestCall::Write(now))] if quiet == now)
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
