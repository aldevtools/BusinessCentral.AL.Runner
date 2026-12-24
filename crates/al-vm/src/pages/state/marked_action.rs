//! What a list knows of the marked rows it shows after a page action turned MarkedOnly on (`MarkedAction`). Entry point:
//! `MarkedAction`, field `PageState::marked_action`; the rules that read it are in `pages/marked_only_action.rs`. The rows
//! the client holds stay in `PageState::window`.

use crate::Value;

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
    pub view: Option<MarkedView>,
    /// While an action runs: Rec had MarkedOnly on when it started.
    pub on_before: bool,
    /// While an action runs: the client held such a view when it started.
    pub had_view: bool,
    /// While an action runs: the client stood on the last row of a full load whose end is not known. BC loads on at the GoToKey
    /// onto that row, which is not built, so the reads before the action are not BC's.
    pub at_load_end: bool,
    /// While an action runs: the refresh after it was `Session::refresh_marked_only_action`.
    pub refreshed: bool,
}

/// What the client knows of the view it loaded after the action.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct MarkedView {
    /// The first row held is the first row of the view.
    pub start_known: bool,
    /// The last row held is the last row of the view.
    pub end_known: bool,
    /// The load from the last row held brought no new row: what OK reads after it is not decided.
    pub end_reread_open: bool,
}

impl MarkedAction {
    /// No row was read and nothing is held.
    pub(super) fn is_untouched(&self) -> bool {
        self.read_last.is_none()
            && self.notes_reads.is_none()
            && !self.unbuilt
            && self.view.is_none()
            && !self.on_before
            && !self.had_view
            && !self.at_load_end
            && !self.refreshed
    }
}
