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

use super::part_reread_after_host_rebuild::{ClientRow, RowsRead};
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
    /// How many rows the part had.
    rows: usize,
    /// The `save` of each `CurrPage.Update` the part asked in the action.
    asks: Vec<bool>,
    /// The host asked for its `CurrPage.Update` while `Rec` of the part stood on a later row.
    host_updated: bool,
    /// Once the action returned and the part keeps the row: how often the part reads it before it reads its rows.
    reads_first: Option<usize>,
}

/// What the part does after the action.
enum AfterAction {
    /// It keeps its row and reads it so often before its rows.
    Stays(usize),
    /// Its row is gone: main's path, which lands on the first row.
    RowGone,
    /// No cell has it.
    NotMeasured,
}

/// How often the part reads the client's row before it reads its rows, when the OnValidate of the host's control left `Rec`
/// on that row or not and asked no Update, or one or two of one kind. `None`: other Update calls, not measured.
///
/// The same however the client came to its row (the grid of corpus PR 3317, codeunit "PAG HA Grid Tests"). Below the first
/// row BC reads it once, and not at all when `Rec` stands on it without an `Update(true)` (`FirstSet`, `LaterSet`, `Action`).
/// On the first row BC reads it once only when `Rec` stands elsewhere without an `Update(true)` (`LaterSet_First`).
pub(super) fn client_row_reads(client_first: bool, on_client_row: bool, asks: &[bool]) -> Option<usize> {
    let save = match asks {
        [] | [false] | [false, false] => false,
        [true] | [true, true] => true,
        _ => return None,
    };
    let reads = match (client_first, on_client_row) {
        (true, true) => false,
        (true, false) => !save,
        (false, true) => save,
        (false, false) => true,
    };
    Some(usize::from(reads))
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
        let Some(read) = part.borrow().reread_at_changes else {
            return Ok(());
        };
        let rec = self.page_rec(&part);
        let measured = self.store_changes(&rec) == read.changes
            && matches!(read.client, ClientRow::Moved | ClientRow::Kept)
            && !host.borrow().dirty
            && !self.declares(host, "onaftergetrecord")
            && !self.declares(host, "onaftergetcurrrecord")
            && host.borrow().test_open_edit()
            && self.plain_part(host, part_idx, &part)
            && self.rebuild_part_measured(host, part_idx, &part)
            && Self::in_key_order_unfiltered(&rec)
            && self.calls_before_action_measured(host, read.calls);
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
            rows: keys.len(),
            asks: Vec::new(),
            host_updated: false,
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
        match self.part_after_action(host, &part, &kept)? {
            AfterAction::Stays(reads_first) => {
                kept.reads_first = Some(reads_first);
                part.borrow_mut().row_at_host_action = Some(kept);
                Ok(())
            }
            // Main refuses the host's Update in an action beside a part on a later row.
            AfterAction::NotMeasured if kept.host_updated => Self::update_in_action_refused(),
            AfterAction::RowGone | AfterAction::NotMeasured => Ok(()),
        }
    }

    /// What the cells have for `part`, which stood as `kept` says before the action that returned now. A `CurrPage.Update` of
    /// the host in the action, with or without saving, changes none of it: alone, twice, before or after the part was filled or
    /// its `Rec` moved, before or after the part's own Updates, or with the row removed (corpus PR 3317, codeunit "PAG HA
    /// Update Tests").
    fn part_after_action(&mut self, host: &St, part: &St, kept: &RowAtHostAction) -> Result<AfterAction, Signal> {
        let rec = self.page_rec(part);
        // A filter or another order the action's code set on the part is not taken over by BC's client; not modelled.
        if !host.borrow().open || !Self::in_key_order_unfiltered(&rec) {
            return Ok(AfterAction::NotMeasured);
        }
        let keys = self.row_keys(&rec)?;
        let holds = |key: &[Value]| keys.iter().any(|k| Self::same_key(k, key));
        let stands = self.row_key(&rec)?;
        if !holds(&kept.row) {
            // With an Update of the part or `Rec` left below the first row, BC reads that row once more (`RowRemovedOnLast`,
            // `RowRemovedThenUpdateFalse`), al-runner issue 13038.
            let on_first = keys.first().is_none_or(|first| Self::same_key(first, &stands));
            return Ok(if on_first && kept.asks.is_empty() {
                AfterAction::RowGone
            } else {
                AfterAction::NotMeasured
            });
        }
        // In the cells that keep the row, the rows down to it stay as they were.
        let row_in_place = keys.get(kept.above.len()).is_some_and(|k| Self::same_key(k, &kept.row))
            && keys
                .iter()
                .zip(&kept.above)
                .all(|(now, before)| Self::same_key(now, before));
        // Filled up to more rows than one read holds, BC reads the last rows in a second go (`Refill25_StaysOnRowTwo`); not
        // modelled. As many as before, or few again, are read as ever (`OnRowThreeOfTwentyFive_..`,
        // `TwentyFiveRowsFilledAgain`, `TwentyFiveRowsBecomeThree`).
        let second_go = exceeds_a_load(keys.len()) && keys.len() != kept.rows;
        if !row_in_place || !holds(&stands) || second_go {
            return Ok(AfterAction::NotMeasured);
        }
        let moved = !Self::same_key(&stands, &kept.row);
        // A refresh that waits without an Update of the part was not measured.
        let (asked, by_update) = {
            let refresh = &part.borrow().refresh;
            (refresh.asked(), refresh.asked_by_update())
        };
        Ok(match &kept.asks[..] {
            // `KeepsRows_..` and `Refill3OnTwo_..` `R2=702;R3=703;..`, `Refill3_..` `R2=702;R2=702;R3=703;..`.
            [] if !asked => AfterAction::Stays(usize::from(moved)),
            // `Refill3OnTwoUpdate_..` once, `Refill3Update_..` and `Refill3UpdateTwice_..` twice.
            [false] | [false, false] if by_update => AfterAction::Stays(1 + usize::from(moved)),
            // `Refill3UpdateSave_..` and `Refill3OnTwoUpdateSave_..` once.
            [true] if by_update => AfterAction::Stays(1),
            // Two with an `Update(true)` once, measured with `Rec` left on the client's row (`UpdateTrueTwice`,
            // `UpdateTrueThenFalse`, `UpdateFalseThenTrue`).
            [_, _] if by_update && !moved => AfterAction::Stays(1),
            _ => AfterAction::NotMeasured,
        })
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
        self.reread_rebuilt_part(part, true, Some(reads_first), calls, ClientRow::Kept)?;
        Ok(true)
    }

    /// The action is over with the result `r`: no later read starts from the row kept. After an action that failed BC reads the
    /// part again at the test's next step on the page (`ErrorThenNext`, al-runner issue 13038); not modelled, so the host's
    /// Update stays refused in such an action.
    pub(super) fn end_part_rows_at_action<T>(host: &St, r: Result<T, Signal>) -> Result<T, Signal> {
        let kept = Self::only_part(host).and_then(|(_, part)| part.borrow_mut().row_at_host_action.take());
        match r {
            Err(Signal::Error(_)) if kept.is_some_and(|k| k.host_updated) => Self::update_in_action_refused(),
            r => r,
        }
    }

    /// The host asked for `CurrPage.Update` in the action that runs now, `part` on a later row than its first or not.
    /// Whether that is refused at once: not beside a part that read its row before the action, where the rows the action
    /// leaves decide (`keep_part_rows_after_action`).
    pub(super) fn host_update_refused(part: &St, on_later_row: bool) -> bool {
        match part.borrow_mut().row_at_host_action.as_mut() {
            Some(kept) => {
                kept.host_updated |= on_later_row;
                false
            }
            None => on_later_row,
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

    /// Whether the cells have the calls that brought the client to its row in the one part of `host`, whose control the test
    /// sets now: those since the part's `last_read` of its rows, by an earlier set or after an action (`LaterSet_Next`,
    /// `Action_First`); or one `quiet` set that dropped that read by only calling into the part (`LaterSet_Quiet`,
    /// `Action_Quiet`); or those since the open, the control set for the first time (`FirstSet`).
    pub(super) fn calls_before_set_measured(
        &self,
        host: &St,
        last_read: Option<RowsRead>,
        quiet: Option<RowsRead>,
    ) -> bool {
        let row_measured = |read: RowsRead| matches!(read.client, ClientRow::Moved | ClientRow::Kept);
        if Self::only_part(host).is_none() {
            return false;
        }
        match (last_read, quiet) {
            (Some(read), _) => row_measured(read) && self.calls_since_rebuild_measured(host, read.calls),
            (None, Some(read)) => row_measured(read) && Self::one_control_set_twice_since(host, read.calls),
            (None, None) => {
                let h = host.borrow();
                let set = h.tree_calls.len().saturating_sub(1);
                super::pinned_shape::tree_calls_all_kept(&h)
                    && h.tree_calls.iter().take(set).all(|c| match (c.part, c.call) {
                        (_, TestCall::Read) | (None, TestCall::Page(PageMethod::OpenEdit)) => true,
                        (part, TestCall::Page(m)) => {
                            part.is_some() && matches!(m, PageMethod::First | PageMethod::Next)
                        }
                        _ => false,
                    })
            }
        }
    }

    /// Whether the client stands on the row it kept at the part's last read `read`: only values read and host controls set since.
    pub(super) fn client_still_on_kept_row(host: &St, read: Option<RowsRead>) -> bool {
        read.is_some_and(|read| {
            read.client == ClientRow::Kept
                && host
                    .borrow()
                    .tree_calls
                    .iter()
                    .skip(read.calls)
                    .all(|c| match (c.part, c.call) {
                        (_, TestCall::Read) | (None, TestCall::Write(_)) => true,
                        (_, TestCall::Other(m)) => m == PageMethod::AssertEquals || Self::field_read(m),
                        _ => false,
                    })
        })
    }

    /// How the client came to the row the part reads from at the set that runs now, `previous` the part's read before it.
    pub(super) fn client_row_at_read(host: &St, moved_off: bool, previous: Option<RowsRead>) -> ClientRow {
        let other_action = previous.is_some_and(|read| read.client == ClientRow::AfterOtherAction)
            || host
                .borrow()
                .tree_calls
                .iter()
                .skip(previous.map_or(0, |read| read.calls))
                .any(|c| c.part.is_none() && matches!(c.call, TestCall::Other(PageMethod::Invoke)));
        match (moved_off, other_action) {
            (true, _) => ClientRow::Kept,
            (false, true) => ClientRow::AfterOtherAction,
            (false, false) => ClientRow::Moved,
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
