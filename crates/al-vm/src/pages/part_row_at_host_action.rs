//! A host action while the test stands below the first row of a temporary ListPart whose rows an OnValidate of the host made
//! it read again (`part_reread_after_host_rebuild.rs`): BC's client keeps that row. The part reads it before the action, reads
//! its rows from it after the action, and reads it once more at the close (al-runner issue 12572).
//!
//! Measured by corpus PR 3010 (pages/parts/PartReadAfterHostVariableRebuild.al, codeunit 68602 "PAG VR Tests"), the same on
//! BC 27.5, 28.5 and 29.0: `OpenCard_NextAfterRebuildThenAction_ReadsRowTwoAtClose`, `.._NextAfterRebuildThenRefill_..`,
//! `.._OnSecondRowThenAction_..` and `.._OnSecondRowThenRefill_..`. Assumption `part-reread-after-host-variable-rebuild`
//! until that probe is pinned. On the first row, and in every other shape, main's path stays.
//!
//! Entry points: `read_part_rows_before_action` and `keep_part_rows_after_action` (by `actions.rs` `action_invoke_body`),
//! `read_part_from_action_row` (by `parts.rs` `sync_part`), `end_part_rows_at_action` (by `actions.rs` `action_invoke`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The row a part stood on when a host action started, and what the action must leave as it was.
#[derive(Debug, Clone)]
pub struct RowAtHostAction {
    row: Vec<Value>,
    keys: Vec<Vec<Value>>,
    /// The part's store change counter and how often AL code had taken its page.
    changes: u64,
    reaches: usize,
    /// The change counter of the database's store, and the host's row.
    database: u64,
    host_row: Vec<Value>,
    /// The action filled the part's rows again and left Rec on the first: the part reads its row once more first.
    refilled: bool,
}

impl Session {
    /// Before the OnAction of control `idx` of `host`: the part reads the row the client stands on
    /// (`OpenCard_OnSecondRowThenAction_ReadsRowTwoAtClose` `between=R2=202;A;...`).
    pub(super) fn read_part_rows_before_action(&mut self, host: &St, idx: usize) -> Result<(), Signal> {
        let engine = self.engine();
        let control = &page_of(&engine, host).controls[idx];
        let Some(on_action) = control.trigger("onaction") else {
            return Ok(());
        };
        let Some((part_idx, part)) = Self::only_part(host) else {
            return Ok(());
        };
        if control.run_object.is_some()
            || !control.ext_triggers.is_empty()
            || !self.action_leaves_part_as_measured(host, on_action, part_idx)
        {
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
            && self.calls_before_action_measured(host, calls);
        if !measured {
            return Ok(());
        }
        let row = self.row_key(&rec)?;
        let keys = self.row_keys(&rec)?;
        // On the first row nothing is read before the action (`OpenCard_RebuildThenRefill_ReadsNothingAtClose`).
        let below_first = keys
            .iter()
            .position(|k| Self::same_key(k, &row))
            .is_some_and(|at| at > 0);
        if !below_first || !self.stand_on_row(&part, &row)? {
            return Ok(());
        }
        assume(Assumption::PartRereadAfterHostVariableRebuild);
        self.page_trigger(&part, "onaftergetrecord", vec![])?;
        let kept = RowAtHostAction {
            row,
            keys,
            changes: self.store_changes(&rec),
            reaches: part.borrow().code_reaches,
            database: self.store.change_counter(),
            host_row: self.row_key(&self.page_rec(host))?,
            refilled: false,
        };
        part.borrow_mut().row_at_host_action = Some(kept);
        Ok(())
    }

    /// After the OnAction returned: the part's row stays only past an action that left the part alone (`.._ThenAction_..`), or
    /// filled it with the same keys and left Rec on the first row (`.._ThenRefill_..`), and asked no update, wrote no stored
    /// table and did not move the host.
    pub(super) fn keep_part_rows_after_action(&mut self, host: &St) -> Result<(), Signal> {
        let Some((_, part)) = Self::only_part(host) else {
            return Ok(());
        };
        let Some(mut kept) = part.borrow_mut().row_at_host_action.take() else {
            return Ok(());
        };
        let asked = {
            let h = host.borrow();
            h.refresh.asked() || h.save_record_called || !h.open || part.borrow().refresh.asked()
        };
        if asked
            || self.store.change_counter() != kept.database
            || !Self::same_key(&self.row_key(&self.page_rec(host))?, &kept.host_row)
        {
            return Ok(());
        }
        let rec = self.page_rec(&part);
        let stands = self.row_key(&rec)?;
        let untouched = part.borrow().code_reaches == kept.reaches;
        let keeps = if self.store_changes(&rec) == kept.changes {
            untouched && Self::same_key(&stands, &kept.row)
        } else {
            let keys = self.row_keys(&rec)?;
            kept.refilled = true;
            keys.len() == kept.keys.len()
                && keys.iter().zip(&kept.keys).all(|(a, b)| Self::same_key(a, b))
                && keys.first().is_some_and(|k| Self::same_key(k, &stands))
        };
        if keeps {
            part.borrow_mut().row_at_host_action = Some(kept);
        }
        Ok(())
    }

    /// The read of `part` the host's refresh after the action makes: from the row kept, down the window and back up over the
    /// rows above it (`R2=202;R3=203;R2=202;R1=201;`), after a refill that row once more first. False: no row was kept.
    pub(super) fn read_part_from_action_row(&mut self, host: &St, part: &St) -> Result<bool, Signal> {
        let Some(kept) = part.borrow_mut().row_at_host_action.take() else {
            return Ok(false);
        };
        if !self.stand_on_row(part, &kept.row)? {
            return Ok(false);
        }
        let calls = host.borrow().tree_calls.len();
        self.reread_rebuilt_part(part, true, kept.refilled, calls)?;
        Ok(true)
    }

    /// The action is over, also by an error: no later read starts from the row kept.
    pub(super) fn end_part_rows_at_action(host: &St) {
        if let Some((_, part)) = Self::only_part(host) {
            part.borrow_mut().row_at_host_action = None;
        }
    }

    /// Whether the code of OnAction `routine` of `host`, read before it runs, is a cell's: nothing but calls of codeunits that
    /// leave the database and the client alone (`.._ThenAction_..` `Log.Add('A')`) and calls, on part `part_idx`, of a procedure
    /// an OnValidate of the host calls on it too (`.._ThenRefill_..` `CurrPage.Lines.Page.Build(7)`), all with constants. Before
    /// any other body main's path stays whole, the read before the action included.
    fn action_leaves_part_as_measured(&self, host: &St, routine: usize, part_idx: usize) -> bool {
        let engine = self.engine();
        let routines = &engine.program.objects[host.borrow().object as usize].routines;
        let on_part = |e: &ir::Expr| match e {
            ir::Expr::Call {
                object,
                routine,
                instance: Some(at),
                ..
            } if matches!(**at, ir::Expr::Control { control, runtime: true, .. } if control == part_idx) => {
                Some((*object, *routine))
            }
            _ => None,
        };
        let mut validated = Vec::new();
        for validate in page_of(&engine, host)
            .controls
            .iter()
            .filter_map(|c| c.trigger("onvalidate"))
        {
            ir::types::for_each_expr_post(routines[validate].body.stmts(), &mut |e| validated.extend(on_part(e)));
        }
        // `'A'` is a constant converted to the parameter's type.
        let constant = |a: &ir::Arg| match a {
            ir::Arg::Value(ir::Expr::Const(_)) => true,
            ir::Arg::Value(ir::Expr::Convert(_, e)) => matches!(**e, ir::Expr::Const(_)),
            _ => false,
        };
        routines[routine].body.stmts().iter().all(|s| match s {
            ir::Stmt::Pos(_) => true,
            ir::Stmt::Expr(
                call @ ir::Expr::Call {
                    object, routine, args, ..
                },
            ) => {
                let measured = match on_part(call) {
                    Some(called) => validated.contains(&called),
                    None => {
                        let walked = engine.walk_reading_collections(*object, *routine);
                        engine.program.objects[*object].kind == ir::ObjKind::Codeunit
                            && !matches!(walked.effect(), Some(crate::effects::Effect::Refused(_)))
                            && walked.checked_write().is_none()
                            && walked.dialog().is_none()
                    }
                };
                args.iter().all(constant) && measured
            }
            _ => false,
        })
    }

    /// The one part of a host without hidden parts. Several parts on one host are al-runner issue 12546.
    fn only_part(host: &St) -> Option<(usize, St)> {
        let h = host.borrow();
        match (&h.parts[..], h.hidden_parts.is_empty()) {
            ([one], true) => Some(one.clone()),
            _ => None,
        }
    }

    /// `Rec` of `part` holds the stored row `key`. False: the view has no such row.
    fn stand_on_row(&mut self, part: &St, key: &[Value]) -> Result<bool, Signal> {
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
