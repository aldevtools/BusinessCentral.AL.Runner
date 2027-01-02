//! What the error of an isolated event's subscriber puts back (al-runner issue 10987).
//!
//! An isolated event runs each subscriber in its own transaction, and a subscriber's error is swallowed with its writes
//! (`Session::raise_to_subscribers`, corpus:"Test Isolated Event Sub Error"). Business Central's rule: the error undoes
//! exactly the writes since the last Commit (the rows and, with them, the tasks of `tasks.rs`), and every Commit is durable (corpus PR 2400, `TransactionEndShapes.al`,
//! `CommitThenError_RowsAfterTheEvent`; corpus PR 2405 (merged, not yet pinned, corpus-pr2405:"TxB Event Tests"),
//! `IsolatedCommitBoundaries.al`, the H cells, the same on BC 27.5, 28.5 and 29.0; assumption
//! `isolated-subscriber-commit-kept` until they are pinned). The cells vary where the Commit runs (in a helper, levels
//! down: H1), what was written before it (none, a Modify, a Delete, one to five rows, a trigger's write to a second
//! table: H2), the other subscribers of the raise (the rollback is done before the next one runs: H3), a nested
//! isolated event (its Commit is durable for the outer subscriber too: H4), rows the caller committed (H5) and the
//! error and publisher route (a helper, a table trigger, inside a used Codeunit.Run: H6).
//!
//! The owner: one frame per isolated subscriber invocation that runs, nested ones included, holds the save from its start
//! and, after any Commit while it runs, the save at that Commit ([`Session::isolated_subscriber_tx_end`]). Its error puts
//! back the save of its last Commit, or the start when none ran ([`Session::isolated_subscriber_restore`], every restore
//! of a subscriber error). No cell reaches the runner's own demo-table bookkeeping (`records/demo_written.rs`): a write of a
//! demo table during the invocation keeps the answer from before, the save from its start.
//!
//! Under TransactionModel::None the subscriber's own transaction is one the test body does not have: a write is allowed in it, and a
//! statement Codeunit.Run, a statement import, a TestPage operation and a report run in it and do not commit it (corpus PR 2466,
//! IsolatedSubscriberMoreCommits.al, the N cells; assumption `isolated-subscriber-own-transaction`). Not when the event is raised in a
//! TryFunction whose result is used: the subscriber writes in the try, which refuses it (corpus PR 2514, T5 and T6).

use crate::Session;
use crate::records::demo_written::DemoWritten;
use crate::tasks::TaskIds;
use al_builtins::assumptions::{Assumption, assume};
use al_data::memory::MemStore;

/// Isolated storage by (app, key with scope), as `Session::isolated_storage` holds it.
type IsolatedStore = std::collections::HashMap<(String, String), (String, bool, bool)>;

/// The store, the demo writes and the tasks an isolated subscriber's error puts back; in the company open of a started
/// session also isolated storage (corpus-pr2924:"LT SIE Tests" states that uncommitted writes go back; al-runner pull
/// request 12131 measured isolated storage on BC 28.5 for subscribers of the company-open events, assumption
/// `started-session-company-open`). A failing subscriber of another isolated event raised during the open that changed
/// isolated storage leaves the open not served. Elsewhere isolated storage is not measured and stays.
pub(crate) type Saved = (MemStore, DemoWritten, TaskIds, Option<IsolatedStore>);

/// One isolated subscriber invocation that runs (`EventState::isolated_subscribers`).
pub(crate) struct IsolatedFrame {
    /// The save from its start: what its error puts back when no Commit ran while it ran.
    start: Saved,
    /// `TxState::phase` at its start.
    phase: crate::transactions::TxPhase,
    /// The save at the last Commit that ran while it ran.
    committed: Option<Box<Saved>>,
    /// `DemoWritten::notes` at its start: a later count is a demo write during the invocation.
    demo_notes: u64,
    /// The subscriber began a transaction that the test body does not have (TransactionModel::None): `MemStore::writes` at its
    /// start.
    began_tx_at: Option<u64>,
    /// The subscriber runs in a transaction world of its own: `began_tx_at`, or the own code of a request page handler raised
    /// the event, which has no transaction either.
    own_world: bool,
    /// The event is none of the company-open ones.
    other_event: bool,
}

impl Session {
    /// What an isolated subscriber's error puts back, taken now.
    pub(crate) fn isolated_subscriber_save(&self) -> Saved {
        let isolated = (self.opening_company && self.background_session).then(|| self.isolated_storage.clone());
        (
            self.store.clone(),
            self.demo_written.clone(),
            self.tasks.save(),
            isolated,
        )
    }

    /// An isolated subscriber is about to be called, with the save `raise_to_subscribers` took when it isolated it
    /// (`None`: the event is not isolated for it, and nothing is pushed). `raised`: the publisher object and event of a raise;
    /// `None`: the OnCompanyOpenCompleted the company open runs itself.
    pub(crate) fn isolated_subscriber_enter(&mut self, start: Option<Saved>, raised: Option<(usize, &str)>) {
        if let Some(start) = start {
            let other_event = raised.is_some_and(|(object, event)| !self.raises_open_login(object, event));
            let demo_notes = self.demo_written.notes();
            // Raised in a TryFunction whose result is used, the subscriber writes in the try, which refuses it (corpus PR 2514, T5
            // and, under TransactionModel::None, T6). Where writes in a TryFunction are allowed the try changes nothing: the
            // subscriber writes in its own transaction (corpus PR 2533, TryWriteEvents.al: W1 under None, W2 below a request page
            // handler; the controls W3 and W4 without the try).
            let own_transaction = self.engine.write_in_try_allowed || !self.used_try_in_this_world();
            let began_tx_at = (own_transaction && self.no_transaction()).then(|| self.store.writes());
            let own_world = began_tx_at.is_some() || own_transaction && self.in_request_handler();
            self.tx.tx_world += usize::from(own_world);
            self.events.isolated_subscribers.push(IsolatedFrame {
                start,
                phase: self.tx.phase,
                committed: None,
                demo_notes,
                began_tx_at,
                own_world,
                other_event,
            });
        }
    }

    /// Whether an isolated subscriber raised in a TryFunction whose result is used makes a write under TransactionModel::None: it has no
    /// transaction, but the error is the try's (`gate_used_try_write`), not the missing transaction (corpus PR 2514, T6, an Insert).
    pub(crate) fn isolated_subscriber_in_used_try(&self) -> bool {
        let in_try = !self.engine.write_in_try_allowed
            && self.no_transaction()
            && !self.events.isolated_subscribers.is_empty()
            && self.used_try_in_this_world();
        if in_try {
            assume(Assumption::IsolatedSubscriberOwnTransaction);
        }
        in_try
    }

    /// Whether the innermost isolated subscriber runs in a transaction world of its own.
    pub(crate) fn isolated_subscriber_in_own_world(&self) -> bool {
        self.events.isolated_subscribers.last().is_some_and(|f| f.own_world)
    }

    /// The subscriber [`Session::isolated_subscriber_enter`] pushed (`isolate`) returned: its frame.
    pub(crate) fn isolated_subscriber_leave(&mut self, isolate: bool) -> Option<IsolatedFrame> {
        if !isolate {
            return None;
        }
        let frame = self.events.isolated_subscribers.pop()?;
        self.tx.tx_world -= usize::from(frame.own_world);
        // No cell has a report after an isolated event: whether the transaction has started is not known.
        self.tx.open.quiet_since = None;
        if (frame.began_tx_at).is_some_and(|writes| self.store.writes() != writes) {
            assume(Assumption::IsolatedSubscriberOwnTransaction);
        }
        Some(frame)
    }

    /// What the error of the subscriber of `frame` puts back: the save of the last Commit that ran while it ran (corpus
    /// PR 2405, the H cells), else the save from its start. A demo table write during the invocation keeps the save from
    /// its start, as before (no cell).
    fn isolated_subscriber_restore(&self, frame: IsolatedFrame) -> (Saved, crate::transactions::TxPhase) {
        let phase = frame.phase;
        match frame.committed {
            Some(committed) if self.demo_written.notes() == frame.demo_notes => {
                assume(Assumption::IsolatedSubscriberCommitKept);
                (*committed, phase)
            }
            _ => (frame.start, phase),
        }
    }

    /// The subscriber of `frame` raised an error: its writes since its last Commit are gone, and the transaction is as at its
    /// start.
    pub(crate) fn isolated_subscriber_failed(&mut self, frame: IsolatedFrame) {
        // `start` holds isolated storage in the company open of a started session only.
        if frame.other_event && (frame.start.3.as_ref()).is_some_and(|then| *then != self.isolated_storage) {
            self.started_open.unmeasured_changes += 1;
        }
        let (restored, phase) = self.isolated_subscriber_restore(frame);
        self.undo_isolated_subscriber(restored, phase);
    }

    /// A transaction ended (`Session::note_tx_end`, after the store committed or rolled back); `commit`: by a commit. A
    /// Commit is durable for every isolated subscriber that runs, the nested ones and those around them
    /// (IsolatedEvent_Commit_NestedInnerSucceedsOuterFails_InnerRowStays,
    /// IsolatedEvent_Commit_NestedInnerCommitsThenFails_InnerCommittedRowStays): each frame
    /// takes the save at it. A rollback changes no save.
    pub(crate) fn isolated_subscriber_tx_end(&mut self, commit: bool) {
        if commit && !self.events.isolated_subscribers.is_empty() {
            let saved = self.isolated_subscriber_save();
            for frame in &mut self.events.isolated_subscribers {
                frame.committed = Some(Box::new(saved.clone()));
            }
        }
    }
}
