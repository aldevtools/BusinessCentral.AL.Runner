//! Where an `InStream` stands. The offset is private: every reader passes [`Position::get`] or [`Position::advance`], so
//! a use of a stream an `ImportStream` left where it was flags the run (assumption `media-import-keeps-position`).

#[derive(Debug, Default)]
pub struct Position {
    at: usize,
    /// An `ImportStream` left bytes ahead of the position, so a later use can show that the import did not move the stream.
    kept_by_media_import: bool,
    /// .NET read the runtime's own PDF in place of Business Central's, so `at` is not where Business Central's stream stands.
    /// Setting the position clears it.
    past_own_pdf: bool,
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
        self.past_own_pdf = false;
    }

    /// .NET was handed the runtime's own PDF on this stream. Refused from here on, wherever .NET left the stream: where Business
    /// Central's stream stands after `PdfAttachmentManager` read its PDF was not measured.
    pub fn read_as_own_pdf(&mut self) {
        self.past_own_pdf = true;
    }

    /// Refuses `what`, which would show where the stream stands in the runtime's own PDF.
    pub(crate) fn refuse_past_own_pdf(&self, what: &str) -> Result<(), crate::native::Signal> {
        if self.past_own_pdf {
            return Err(crate::native::Signal::unsupported(format!(
                "{what} after .NET read the PDF of a report (the length of Business Central's PDF is not known)"
            )));
        }
        Ok(())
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
