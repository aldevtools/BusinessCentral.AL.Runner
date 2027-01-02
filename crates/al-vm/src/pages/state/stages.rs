//! Stage numbers and three-state options of a page as typed values: `ModalRun` (how the modal run
//! started), `ChainRefill`, `ActionSaveCaptions`, `ReadUpFromLast`, `UnreadEdges` (al-runner issue 7685), `HeldAbove`,
//! `PreviousOnTopRow`.
#![deny(clippy::wildcard_enum_match_arm)]
//! Stage numbers and three-state options of a page, each one typed value. The rules that read them stay at their callers,
//! with their corpus citations; each type here names its states.

/// How the current modal run started.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum ModalRun {
    /// Any other run (an action, a lookup), or no modal run.
    #[default]
    Other,
    /// The static `Page.RunModal(Id)`.
    Static,
    /// A Page variable's `RunModal()`.
    Variable,
}

/// A FactBox part of a Provider chain at the refill after its host was inserted by the first call on a part
/// (`provider_hidden.rs`).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum ChainRefill {
    /// Not in such a refill.
    #[default]
    Off,
    /// The refill is running and skips the part.
    Skipped,
    /// The refill is done; the key typed into the host reads the part.
    AwaitingKey,
}

/// Where an action of a Document page stands that saved a SetValue of the host before its trigger
/// (record/captions/QdCaptionClassAreas.al:1015-1049 QO_Doc_OpenEdit_HostSteps `update`).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum ActionSaveCaptions {
    /// No such action.
    #[default]
    Off,
    /// The refresh of that save is running.
    Refreshing,
    /// The save is done and a CurrPage.Update in the trigger has not refreshed yet.
    Saved,
    /// A CurrPage.Update in the trigger refreshed.
    Updated,
}

/// A modal list in a key other than the primary key that opened on the last row of its descending view and read the rows
/// above it (see `read_rows_up_from_the_landed_last_row`). Other moves from there are not pinned.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum ReadUpFromLast {
    /// Not such a list, or a move ended it.
    #[default]
    Off,
    /// The open read the rows above the last row.
    Opened,
    /// A GoToKey after that open walked the rows from the first one.
    WalkedFromFirst,
}

/// The open read of a plain list on the row its OnOpenPage left Rec on held more rows than a window: which edges of the rows
/// it holds have rows behind them left unread. `First` and `Last` read on from that edge (al-vm
/// `read_rows_above_the_moved_rec`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct UnreadEdges {
    /// Rows above the top row it holds were left unread.
    pub above: bool,
    /// Rows below the bottom row it holds were left unread.
    pub below: bool,
    /// The open read was `fill_temp_list_from_rec`'s: a First or Last past the rows held reads the row the cursor stands on
    /// first, and not the row it lands on again.
    pub stood_first: bool,
    /// A block of the rows above was read since the open (`moved_rec_walk.rs`, `read_a_block`).
    pub above_read: bool,
}

/// The open read of a list with OnFindRecord and OnNextRecord stepped back from a full first window over the rows above it
/// (`Session::read_rows_before_the_first`, al-runner issues 5887 and 9957): how many rows the client holds, and whether the step
/// back stopped at a window of rows above without asking for more. `First` steps up from the top row it holds only then, and
/// `Previous` on that row steps up too (`Session::move_from_rows_held_above`; al-runner issue 10338).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct HeldAbove {
    /// The rows the client holds: the rows above and the window. Stale once the window has another length.
    pub rows: usize,
    /// The step back stopped at a window of rows above; rows above them may be unread.
    pub stopped: bool,
    /// The page's `PageState::triggers_run` when the step back of the open read ended (`Session::read_rows_before_the_first`,
    /// which sets this state). Equal at Close: no trigger ran since that step back, so the page read no row since (the moves
    /// over the rows held read nothing; a trigger the open runs after it counts as a read and ends the quiet Close read,
    /// `Session::cursor_row_read_at_test_close`, al-runner issue 10494).
    pub triggers_at_open: u64,
    /// First stepped up from the top row held to the first row of the view.
    pub stepped_up: bool,
    /// A read-on of Next onto the last row held reached the last row of the view: its OnNextRecord(1) answered 0
    /// (`Session::next_onto_last_row_held`).
    pub at_end: bool,
    /// The row the page read last is the top row held: true after the open read (it ends on that row) and after a step-up (it
    /// ends on the first row of the view, then the top row held); false after a read-on of Next, which ends below the rows held.
    pub top_read_last: bool,
    /// What Previous on the top row held left (`Session::move_from_rows_held_above`); the moves after it and the read at Close
    /// follow it.
    pub previous_on_top_row: Option<PreviousOnTopRow>,
    /// The page's own `CurrPage.Update` asked for a refresh after the open read took these rows
    /// (`Session::note_update_asked_on_rows_held`): BC reads the page again, so the rows held are no longer the ones it holds.
    pub update_asked: bool,
    /// Previous on the top row a part held read one window above it (`Session::move_into_the_window_above`).
    pub walk: Option<Walk>,
}

/// The rows of a part after Previous on its top row held read a window above them (`pages/held_above_walk.rs`).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct Walk {
    /// The rows held start at the first row of the view: a read above them answered 0 before a load of rows, or First stepped
    /// up to it.
    pub reached_first: bool,
    /// A page of the tree runs code when it closes (`CloseCode::Measured`): only Previous and moves inside the rows held are
    /// served then.
    pub close_code: bool,
}

/// What Previous on the top row a list holds after its open read stepped back left (al-runner issue 10338). Each state keeps
/// `triggers_run`, the page's `PageState::triggers_run` when Previous left it: the moves measured after it read no row, so a page
/// that ran a trigger since read rows again and is no longer in it.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PreviousOnTopRow {
    /// The step back stopped at a window of rows above: Previous stepped up over them and left the cursor on row `left_on` of the
    /// rows now held (`Session::previous_on_top_row_held`).
    SteppedUp { left_on: usize, triggers_run: u64 },
    /// The step back reached the first row of the view and the page read another row last (a read-on of Next): Previous on the
    /// first row answered false (`Session::previous_on_the_first_row`).
    FirstRowAfterReadOn { triggers_run: u64 },
}

impl PreviousOnTopRow {
    /// The page's trigger count when Previous left this state.
    pub fn triggers_run(self) -> u64 {
        match self {
            Self::SteppedUp { triggers_run, .. } | Self::FirstRowAfterReadOn { triggers_run } => triggers_run,
        }
    }
}
