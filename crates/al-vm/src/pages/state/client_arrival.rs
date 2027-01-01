//! How the test client came to the row it stands on (`PageState::client_arrival`): the facts the refills of a temporary
//! Worksheet need that the row itself does not tell. Entry points: `ClientArrival`; written by `pages/client_row.rs` and `pages/pageops.rs`.
#![deny(clippy::wildcard_enum_match_arm)]

/// The test client's calls on a page since it opened. A field's `Value`, `AssertEquals`, `Caption` or `Visible` read and an action's `Invoke` do not count.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum Step {
    /// None.
    #[default]
    None,
    /// Only `First`.
    First,
    /// `Next` calls that ran no page trigger, from the open or `First`: the server has not read the row yet.
    UnreadNext,
    /// One `SetValue` straight from the open.
    SetFromOpen,
    /// One `SetValue` from `UnreadNext`.
    SetFromUnreadNext,
    /// `Next` calls after no move that ran a trigger (a page with OnAfterGetCurrRecord).
    ReadNext,
    /// One `SetValue` from `ReadNext`.
    SetFromReadNext,
    /// Anything else.
    Other,
}

/// What the reads after a refill are known for, by the row an action started on and the calls that led there.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum RowRoute {
    /// Not built.
    #[default]
    Unbuilt,
    /// The first row after `First` on a page opened by `Page.Run` (RmTempRefill.al `TdRunNoCur`).
    Pinned,
    /// A page the test opened: the first row with no move, or a later row by `Next`: assumption `temp-worksheet-refill-read-order`.
    Assumed,
}

/// The test's last move, as far as `Last` of a Card asks for it (`control_trigger_row.rs`). Reads and control triggers do not count.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum LastRow {
    /// A call no cell has before `Last`.
    #[default]
    Other,
    /// `OpenView`.
    ByOpen,
    /// `Last`.
    ByLast,
    /// `Next` or `GoToKey` that found a row.
    ByStep,
}

#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct ClientArrival {
    pub step: Step,
    pub last_row: LastRow,
    /// A frozen list read its rows again and the test only called `Next` or `Previous` since: Close runs OnAfterGetRecord for the current
    /// row first (`control_trigger_row/frozen_page.rs`).
    pub frozen_list_read: bool,
    /// The test called `First` since the open (a header field's refill is not measured then, `header_refill.rs`).
    pub first_called: bool,
    /// The open ended on no row and the source had none, with no filter on it.
    pub opened_without_rows: bool,
    /// The running action's route to its row (`Session::note_client_row_at_action`).
    pub action_route: RowRoute,
    /// The running action read a later row once more before its trigger.
    pub read_unread_row: bool,
    /// The view was longer than a load when the running action started.
    pub long_view: bool,
}
