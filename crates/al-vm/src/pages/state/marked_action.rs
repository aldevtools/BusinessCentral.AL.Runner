//! What a list knows of the marked rows it shows after a page action turned MarkedOnly on (`MarkedAction`). Entry point:
//! `MarkedAction`, field `PageState::marked_action`; the rules that read it are in `pages/marked_only_action.rs`. The rows
//! the client holds stay in `PageState::window`.

use crate::Value;

/// What the last `CurrPage.SaveRecord` or `CurrPage.Update(true)` of the action that runs did
/// (`Session::marked_action_update_back_to_row`). It decides what the client reads when the action ends.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum LastSave {
    /// The action saved nothing yet, or in a shape no cell measures.
    #[default]
    None,
    /// Rec stood on another row than the one shown: no row was written, and Rec got the key of the row shown back.
    WroteNoRow,
    /// Update(true) stored the row shown.
    StoredByUpdate,
    /// SaveRecord stored the row shown.
    StoredBySaveRecord,
}

/// The marked rows after an action turned MarkedOnly on, and the row the server read last.
#[derive(Debug, Clone, Default)]
pub struct MarkedAction {
    /// The primary key of the row the server read last on a list (`Session::page_trigger`). It is no row the page keeps
    /// elsewhere: xRec is also set by moves that read nothing.
    pub read_last: Option<Vec<Value>>,
    /// Whether the page notes the rows it reads (`Session::note_row_read`); worked out at the first read.
    pub notes_reads: Option<bool>,
    /// The marked rows the client holds then are not built: every call but Close is refused (`marked_only_unshown_call`).
    pub unbuilt: bool,
    /// The client holds the rows of the view the action left (`Session::refresh_marked_only_action`).
    pub view: bool,
    /// While an action runs: Rec had MarkedOnly on when it started.
    pub on_before: bool,
    /// While an action runs: the client held such a view when it started.
    pub had_view: bool,
    /// While an action runs: the reads before it are not BC's, so the refresh after it is not built. The client stood on the
    /// last row of a full load whose end is not known (BC loads on at the GoToKey onto that row), or a GoToKey for the row
    /// already shown makes the action read it twice (`Cell_h3_Plain_s1`).
    pub reads_unbuilt: bool,
    /// While an action runs: its last save.
    pub last_save: LastSave,
    /// While an action runs: the stored row as that save left it. The rules for what follows a save apply only while the stored
    /// row is still this one when the action ends.
    pub stored_at_save: Option<Vec<Value>>,
    /// While an action runs: Rec had MarkedOnly on at that save. The rows the client then holds are this module's also when
    /// MarkedOnly is off at the end.
    pub save_seen: bool,
    /// The client kept the rows it held after a SaveRecord (`Session::keep_rows_after_save_record`), so they are not the rows of
    /// Rec's view.
    pub kept: bool,
    /// While an action runs: the refresh after it was `Session::refresh_marked_only_action`.
    pub refreshed: bool,
}

impl MarkedAction {
    /// No row was read and nothing is held.
    pub(super) fn is_untouched(&self) -> bool {
        self.read_last.is_none()
            && self.notes_reads.is_none()
            && !self.unbuilt
            && !self.view
            && !self.on_before
            && !self.had_view
            && !self.reads_unbuilt
            && self.last_save == LastSave::None
            && self.stored_at_save.is_none()
            && !self.save_seen
            && !self.refreshed
            && !self.kept
    }
}
