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

/// How often a header field filled the stored rows of a page that was empty at the open. `saved`: by `CurrPage.Update(true)`.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum StoredFill {
    /// No fill.
    #[default]
    None,
    /// The first fill, without `CurrPage.Update`: actions and later fills without it run the general list code.
    FirstWithoutUpdate,
    First {
        saved: bool,
    },
    Later {
        saved: bool,
    },
}

#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct ClientArrival {
    pub step: Step,
    /// The open ended on no row because the view had none.
    pub opened_without_rows: bool,
    /// A header field filled the stored table of that page and the client read its rows (`pages/empty_open_refill.rs`).
    pub stored_fill: StoredFill,
    /// The write mark when an action began on a page `stored_fill` marks: the action must leave the rows alone.
    pub action_writes: Option<(i64, u64)>,
    /// The running action's route to its row (`Session::note_client_row_at_action`).
    pub action_route: RowRoute,
    /// The running action read a later row once more before its trigger.
    pub read_unread_row: bool,
    /// The view was longer than a load when the running action started.
    pub long_view: bool,
}
