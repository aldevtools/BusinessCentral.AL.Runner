//! How the test client came to the row it stands on (`PageState::client_arrival`): the facts the refills of a temporary
//! Worksheet need that the row itself does not tell. Entry points: `ClientArrival`; written by `pages/client_row.rs`.
#![deny(clippy::wildcard_enum_match_arm)]

/// The test client's calls on a page since it opened. A field's `Value` read and an action's `Invoke` do not count.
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

#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct ClientArrival {
    pub step: Step,
    /// The open ended on no row and the source had none, with no filter on it.
    pub opened_without_rows: bool,
    /// The running action started from a row and a page whose reads after a refill are pinned
    /// (`Session::note_client_row_at_action`).
    pub action_row_pinned: bool,
}
