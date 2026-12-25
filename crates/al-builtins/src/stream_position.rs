//! Where an `InStream` stands. The offset is private: every reader passes [`Position::get`] or [`Position::advance`], so
//! a use of a stream an `ImportStream` left where it was flags the run (assumption `media-import-keeps-position`).

#[derive(Debug, Default)]
pub struct Position {
    at: usize,
    /// An `ImportStream` left bytes ahead of the position, so a later use can show that the import did not move the stream.
    kept_by_media_import: bool,
}

impl Position {
    /// The offset from the start of the stream, in bytes.
    pub fn get(&self) -> usize {
        self.note_use();
        self.at
    }

    /// Moves past `by` bytes that were just read.
    pub(crate) fn advance(&mut self, by: usize) {
        self.note_use();
        self.at += by;
    }

    /// Moves to `at` without a read of where the stream stood.
    pub fn set(&mut self, at: usize) {
        self.at = at;
    }

    /// Flags the run when an import kept this position. For a use that answers without the offset (`Length`).
    pub(crate) fn note_use(&self) {
        if self.kept_by_media_import {
            crate::assumptions::assume(crate::assumptions::Assumption::MediaImportKeepsPosition);
        }
    }

    /// An import took bytes from here and did not move the stream.
    pub(crate) fn keep_for_import(&mut self) {
        self.kept_by_media_import = true;
    }

    /// The AL code set the position itself, so where the import left it can no longer show.
    pub(crate) fn moved_by_al(&mut self) {
        self.kept_by_media_import = false;
    }
}
