//! The read position of an `InStream` and what `Media.ImportStream` leaves of it. The field is private to `stream`: every
//! other module reads it through [`InState::pos`], so a use whose answer depends on the position after an import is counted
//! at this one place.

use super::InState;

impl InState {
    /// The read position (0-based), for a use whose answer depends on it: after a `Media.ImportStream` of the stream it counts
    /// the assumption ([`InState::imported`]).
    pub fn pos(&self) -> usize {
        self.used_after_import();
        self.pos
    }

    /// The read position for the runner's own bookkeeping, which hands AL nothing.
    pub fn cursor(&self) -> usize {
        self.pos
    }

    pub fn set_pos(&mut self, pos: usize) {
        self.pos = pos;
    }

    /// `Media.ImportStream` read the stream: it does not move it (corpus PR 2648, merged, not pinned yet:
    /// RPTStreamLengthWrites.al, a saved report; a stream whose Blob was replaced keeps its position too:
    /// corpus-pr2077:"LT XT InStream Before Write" InStreamBeforeBlobWriteCells.al:2452; other streams:
    /// `Assumption::MediaImportKeepsPosition`).
    pub(crate) fn imported(&mut self) {
        self.used_after_import();
        self.imported = true;
    }

    /// A use of the stream after an import of it.
    fn used_after_import(&self) {
        if self.imported {
            crate::assumptions::assume(crate::assumptions::Assumption::MediaImportKeepsPosition);
        }
    }
}
