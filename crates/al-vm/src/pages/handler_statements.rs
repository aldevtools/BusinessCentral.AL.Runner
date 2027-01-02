//! What a page handler's run did besides the calls on its TestPage, for a close measured only for a handler (and the table
//! triggers it fires) that does nothing else (`document_handler_error.rs` `line_refused_at_ok_pinned`).
//!
//! The watch gates on what runs, not on source text: every builtin call that AL code makes while the handler runs passes
//! `exec/run.rs` `builtin_prologue` or, for those the VM runs itself (`BindSubscription`, `ApplicationArea`), `run_special`, and one the cells do not make (a dialog, a record method, IsolatedStorage, a lock, a
//! Codeunit.Run) marks the run. Assignments and calls of AL procedures do
//! not: what they do beside builtin calls touches only variables, and the cells make both (`Cfg.Mode()`, `Cfg.Add`). Two facts no call shows are read from the bodies: that nothing follows the handler's running
//! statement (`last_statement_of`), and that the test method names the record it gave `Page.RunModal` nowhere after the run
//! (`record_unread_after_run`). Entry points: `Session::watch_handler`, `Session::note_builtin_call`,
//! `Session::handler_did_only_page_calls`.
use super::*;
use crate::capture::root_local;
use al_builtins::builtin_id::{BuiltinId, ids};
use al_ir::Stmt;

/// The handler that runs now (`PageClients::handler_run`).
pub(crate) struct HandlerRun {
    /// The write mark and the count of commits when it started (`Session::store_moment`).
    store: ((i64, u64), u64),
    /// Errors caught in the session when it started.
    caught: u64,
    /// No write call and no lock ran in the open transaction before it.
    idle_transaction: bool,
    /// A call ran that `measured_call` does not name.
    other_call: bool,
}

/// The calls of the cells: those of mode 12 of corpus:"CEM Document Tests"/CemDocModal, and those of the line table's OnModify
/// (corpus:table:"CEM Line"/OnModify: `Format` into a log, `Error` with a literal text). `Error` is also the one an
/// `asserterror` of the handler catches first (corpus:"CEM Caught Document Tests"/CemDocModal).
fn measured_call(id: BuiltinId) -> bool {
    matches!(
        id,
        ids::TESTPART_FIRST_1
            | ids::TESTFIELD_SETVALUE_1
            | ids::TESTPAGE_OK_1
            | ids::TESTACTION_INVOKE_1
            | ids::SYSTEM_FORMAT_1
            | ids::SYSTEM_FORMATDECIMALFIELD_1
            | ids::DIALOG_ERROR_2
    )
}

impl Session {
    /// Runs `handler` watched. A handler inside it is watched for itself; the call that ran it marks the outer one.
    pub(super) fn watch_handler<V>(&mut self, handler: impl FnOnce(&mut Self) -> V) -> V {
        let run = HandlerRun {
            store: self.store_moment(),
            caught: self.caught_errors(),
            idle_transaction: self.tx.phase != crate::transactions::TxPhase::Write && !self.tx.open.locks.any(),
            other_call: false,
        };
        let outer = self.pages.handler_run.replace(run);
        let out = handler(self);
        self.pages.handler_run = outer;
        out
    }

    /// AL code calls builtin `id` (`None`: a DotNet member): for the handler's watch and the early stores of hosts.
    #[inline]
    pub(crate) fn note_builtin_call(&mut self, id: Option<BuiltinId>) {
        self.note_early_stored_call(id);
        self.events.event_stats.login_touched.note_builtin(id);
        if let Some(run) = &mut self.pages.handler_run {
            run.other_call |= !id.is_some_and(measured_call);
        }
    }

    /// The running handler and the code it ran made only the cells' calls, wrote and committed nothing, and started in a
    /// transaction without a write call or a lock. `Some(true)`: it caught an error on the way.
    pub(super) fn handler_did_only_page_calls(&self) -> Option<bool> {
        let run = self.pages.handler_run.as_ref()?;
        (run.idle_transaction && !run.other_call && run.store == self.store_moment())
            .then(|| run.caught != self.caught_errors())
    }

    /// The write mark and the count of commits: equal at two points when nothing was written or committed between them.
    fn store_moment(&self) -> ((i64, u64), u64) {
        (self.write_mark(), self.commits)
    }
}

/// The statement at position `pos` is the last one the body runs: no statement follows it, in no block around it.
pub(super) fn last_statement_of(body: &[Stmt], pos: u32) -> bool {
    match body {
        [.., Stmt::Pos(p), Stmt::Expr(_)] if *p == pos => true,
        [.., Stmt::If(_, yes, no)] => last_statement_of(yes, pos) || last_statement_of(no, pos),
        [
            ..,
            Stmt::Case {
                branches, otherwise, ..
            },
        ] => branches.iter().any(|(_, b)| last_statement_of(b, pos)) || last_statement_of(otherwise, pos),
        _ => false,
    }
}

/// Every static `Page.RunModal(Id, Rec)` of the body gets a local record that no later statement names. A body with a loop
/// has no such order, and a record assigned to or handed to another builtin is not followed.
pub(super) fn record_unread_after_run(body: &[Stmt]) -> bool {
    if has_loop(body) {
        return false;
    }
    // The locals the body names, in the order it runs them; `true`: as the record of a run.
    let mut named: Vec<(usize, bool)> = Vec::new();
    let mut followed = true;
    ir::types::stmt_assigns(body, &mut |place, _| {
        named.extend(root_local(place).map(|l| (l, false)));
    });
    // Assigned whole or in a field, or given to a builtin that may keep it (`RecordRef.GetTable`).
    let mut unfollowed: Vec<usize> = named.drain(..).map(|(l, _)| l).collect();
    ir::types::for_each_expr_post(body, &mut |e| match e {
        ir::Expr::Load(p) => named.extend(root_local(p).map(|l| (l, false))),
        ir::Expr::Builtin {
            id:
                ids::PAGE_RUNMODAL_1
                | ids::PAGE_RUNMODAL_2
                | ids::PAGE_RUNMODAL_3
                | ids::PAGE_RUNMODAL_4
                | ids::PAGE_RUNMODAL_5
                | ids::PAGE_RUNMODAL_6
                | ids::PAGE_RUNMODAL_7,
            args,
            ..
        } if args.len() > 1 => match args.get(1).and_then(local_arg) {
            Some(l) => {
                // The argument itself, when it is a value, was named just before the call.
                if matches!(args[1], ir::Arg::Value(_)) {
                    named.pop();
                }
                named.push((l, true));
            }
            None => followed = false,
        },
        e => {
            if let ir::Expr::Builtin { args, .. } = e {
                unfollowed.extend(args.iter().filter_map(local_arg));
            }
            ir::types::expr_refs(e, &mut |p| named.extend(root_local(p).map(|l| (l, false))));
        }
    });
    followed
        && named
            .iter()
            .enumerate()
            .filter(|(_, (_, run))| *run)
            .all(|(i, (l, _))| named[i + 1..].iter().all(|(other, _)| other != l) && !unfollowed.contains(l))
}

/// The local an argument is, whole.
fn local_arg(a: &ir::Arg) -> Option<usize> {
    match a {
        ir::Arg::Ref(ir::Place::Local(l)) | ir::Arg::Value(ir::Expr::Load(ir::Place::Local(l))) => Some(*l),
        _ => None,
    }
}

fn has_loop(body: &[Stmt]) -> bool {
    body.iter().any(|s| match s {
        Stmt::While(..) | Stmt::Repeat(..) | Stmt::For { .. } | Stmt::Foreach { .. } => true,
        Stmt::If(_, a, b) => has_loop(a) || has_loop(b),
        Stmt::AssertError(b) => has_loop(b),
        Stmt::Case {
            branches, otherwise, ..
        } => branches.iter().any(|(_, b)| has_loop(b)) || has_loop(otherwise),
        _ => false,
    })
}
