//! What was written to one table while its reader holds a watch on it, also across a Commit, which clears the write log
//! (`OpenTx::writes`). A page watches its table while an action runs (`pages/filter_new_line/long_view.rs`). Entry points:
//! `Session::watch_table`, `Session::note_watched_write` (by the two writers of the log, `records/stale.rs`),
//! `Session::only_plain_writes`.

use crate::Session;
use crate::records::Rec;
use crate::state::TxWriteKind;
use std::cell::Cell;
use std::rc::{Rc, Weak};

/// One watch: it ends when its holder drops it.
#[derive(Debug)]
pub(crate) struct TableWatch {
    table: u32,
    /// The record whose own writes are not plain (compared by address only).
    own: Weak<std::cell::RefCell<al_builtins::value::RecordState>>,
    plain: Cell<bool>,
    written: Cell<bool>,
    /// `Session::rollbacks_made` when it began.
    rollbacks: u64,
}

impl Session {
    /// Watches the table `table` from now on for the page record `own`.
    pub(crate) fn watch_table(&mut self, table: u32, own: &Rec) -> Rc<TableWatch> {
        let watch = Rc::new(TableWatch {
            table,
            own: Rc::downgrade(own),
            plain: Cell::new(true),
            written: Cell::new(false),
            rollbacks: self.rollbacks_made(),
        });
        self.tx.watches.retain(|w| w.strong_count() > 0);
        self.tx.watches.push(Rc::downgrade(&watch));
        watch
    }

    /// A write of `rec` to the stored table `table`.
    pub(crate) fn note_watched_write(&self, rec: &Rec, table: u32, kind: TxWriteKind) {
        for watch in self.tx.watches.iter().filter_map(Weak::upgrade) {
            if watch.table != table {
                continue;
            }
            watch.written.set(true);
            if !self.is_plain_write(&watch, rec, kind) {
                watch.plain.set(false);
            }
        }
    }

    /// Whether nothing wrote to the table since the watch began. A rollback does not count.
    pub(crate) fn nothing_written(watch: &TableWatch) -> bool {
        !watch.written.get()
    }

    /// An Insert, Modify or Delete of one row by a record variable that is not the page's own.
    fn is_plain_write(&self, watch: &TableWatch, rec: &Rec, kind: TxWriteKind) -> bool {
        matches!(kind, TxWriteKind::Insert | TxWriteKind::Modify | TxWriteKind::Delete)
            && !self.through_recordref
            && !std::ptr::eq(watch.own.as_ptr(), Rc::as_ptr(rec))
    }

    /// Whether every write to the table since the watch began was plain, and nothing was rolled back.
    pub(crate) fn only_plain_writes(&self, watch: &TableWatch) -> bool {
        watch.plain.get() && watch.rollbacks == self.rollbacks_made()
    }
}
