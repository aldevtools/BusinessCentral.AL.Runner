//! How the test client came to the row it stands on (`PageState::client_arrival`): the two facts the refills of a temporary
//! Worksheet need that the row itself does not tell. Entry points: `ClientArrival`; written by `pages/client_row.rs`.
#![deny(clippy::wildcard_enum_match_arm)]

/// The test client's last step on a page since it opened.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum Step {
    /// The page opened and the test has not moved.
    #[default]
    None,
    /// Only `First`.
    First,
    /// `Next` calls that ran no page trigger, from the open or `First`: the server has not read the row yet.
    UnreadNext,
    /// Anything else.
    Other,
}

#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct ClientArrival {
    pub step: Step,
    /// The running action started from a row whose reads are pinned (`Session::note_client_row_at_action`).
    pub action_row_pinned: bool,
}
