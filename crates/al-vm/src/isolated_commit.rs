//! What the error of an isolated event's subscriber puts back when the subscriber committed (al-runner issue 10987).
//!
//! An isolated event runs each subscriber in its own transaction, and a subscriber's error is swallowed with its writes
//! (`Session::raise_to_subscribers`, corpus:"Test Isolated Event Sub Error"). On main the error puts back the store and
//! the demo writes saved when the subscriber started. Business Central keeps what the subscriber committed: a subscriber
//! that inserts row 1, calls `Commit()`, inserts row 2 and raises leaves row 1 and not row 2, and the caller sees no
//! error (corpus PR 2400, `TransactionEndShapes.al`, `CommitThenError_RowsAfterTheEvent`, the same on BC 27.5, 28.5 and
//! 29.0; assumption `isolated-subscriber-commit-kept` until it is pinned).
//!
//! One frame per isolated subscriber that runs holds the save from its start. Every transaction end inside it reaches
//! [`Session::isolated_subscriber_tx_end`]. Its own `Commit()` saves the committed store beside the start, in the measured
//! shape only: one isolated subscriber runs, the end is a `Commit()` statement in its own body, and it is the first end
//! inside it. The error takes the committed store only when no demo table write stands, and the demo writes from the
//! start ([`Session::isolated_subscriber_restore`]). Every other shape (a second commit, a commit in a procedure it calls
//! or in a guarded run, a nested isolated event, a rollback inside it, a demo table write) is not measured and keeps
//! main's answer, the save from its start.

use crate::Session;
use crate::records::demo_written::DemoWritten;
use al_builtins::assumptions::{Assumption, assume};
use al_data::memory::MemStore;

/// The store and the demo writes an isolated subscriber's error puts back.
pub(crate) type Saved = (MemStore, DemoWritten);

/// The transaction ends inside a running isolated subscriber.
enum Ends {
    /// None yet.
    None,
    /// One, the measured `Commit()`: the store after it.
    Committed(Box<MemStore>),
    /// Another shape: its error puts back the save from its start, as on main.
    Unmeasured,
}

/// One isolated subscriber that runs (`EventState::isolated_subscribers`).
pub(crate) struct IsolatedFrame {
    /// The save from its start: what its error puts back on main.
    start: Saved,
    /// The length of `Session::call_stack` while its own body runs.
    depth: usize,
    ends: Ends,
}

impl Session {
    /// An isolated subscriber is about to be called, with the save `raise_to_subscribers` took when it isolated it
    /// (`None`: the event is not isolated for it, and nothing is pushed).
    pub(crate) fn isolated_subscriber_enter(&mut self, start: Option<Saved>) {
        if let Some(start) = start {
            let depth = self.call_stack.len() + 1;
            let frame = IsolatedFrame {
                start,
                depth,
                ends: Ends::None,
            };
            self.events.isolated_subscribers.push(frame);
        }
    }

    /// The subscriber [`Session::isolated_subscriber_enter`] pushed (`isolate`) returned: its frame.
    pub(crate) fn isolated_subscriber_leave(&mut self, isolate: bool) -> Option<IsolatedFrame> {
        match isolate {
            true => self.events.isolated_subscribers.pop(),
            false => None,
        }
    }

    /// What the error of the subscriber of `frame` puts back: in the measured shape the store after its `Commit()` (corpus
    /// PR 2400, `CommitThenError_RowsAfterTheEvent`) with the demo writes from its start, which no demo write changed;
    /// else the save from its start, as on main.
    pub(crate) fn isolated_subscriber_restore(&self, frame: IsolatedFrame) -> Saved {
        let (store, demo) = frame.start;
        match frame.ends {
            Ends::Committed(committed) if demo.same_writes(&self.demo_written) => {
                assume(Assumption::IsolatedSubscriberCommitKept);
                (*committed, demo)
            }
            _ => (store, demo),
        }
    }

    /// A transaction ended while isolated subscribers may run (`Session::note_tx_end`, after the store committed or rolled
    /// back); `statement`: a commit by an AL `Commit()` statement. The store after it is saved when exactly one isolated
    /// subscriber runs, the end is a `Commit()` statement in its own body, and it is the first end inside it; any other end
    /// marks every running frame as not measured.
    pub(crate) fn isolated_subscriber_tx_end(&mut self, statement: bool) {
        let depth = self.call_stack.len();
        match &mut self.events.isolated_subscribers[..] {
            [] => {}
            [only] if statement && only.depth == depth && matches!(only.ends, Ends::None) => {
                only.ends = Ends::Committed(Box::new(self.store.clone()));
            }
            frames => frames.iter_mut().for_each(|f| f.ends = Ends::Unmeasured),
        }
    }
}
