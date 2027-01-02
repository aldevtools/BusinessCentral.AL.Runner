//! The view a part opened with, the view it kept from its own `CurrPage.Update` that a control's OnValidate or an action of
//! its top-level host asked for, and whether the test changed the part since (`PartKeptView`). The rule that reads it is
//! `pages/part_kept_view.rs`. Entry points: `PartKeptView`, field `PageState::part_kept_view` (on the part).

use al_builtins::filter::FieldFilter;
use al_builtins::value::Value;

/// What a part kept, and whether the test left the part as the keep found it.
#[derive(Debug, Clone, Default)]
pub struct PartKeptView {
    kept: Option<KeptPartView>,
    untouched: bool,
    /// What the test did to the part since it opened; a keep does not reset it.
    since_open: SinceOpen,
    opened: Option<KeptPartView>,
    /// No host move made the part follow the link since it opened (a GoToRecord that stayed counts as a move).
    host_unmoved: bool,
    /// A measured GoToRecord of the host walked from the first row to a later one (`goto_walk_reads_parts`).
    arrived_by_goto: bool,
    /// The view the part's client reads with: the one it opened with, then the one of its last Update, with each filter the
    /// test set or cleared since. None: the client's view is not measured (`forget_client_view`).
    client: Option<KeptPartView>,
    /// The row the client stands on, while code of the part moved Rec off it.
    client_row: Option<Vec<Value>>,
    /// The part opened with a filter of filter group 0 that no cell has for a temporary Worksheet
    /// (`temp_sheet_parts.rs` `sheet_drop_open_filters`).
    open_filters_unmeasured: bool,
}

/// What the test did to a part since it opened, beyond moves and reads.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, PartialOrd, Ord)]
enum SinceOpen {
    /// Nothing.
    #[default]
    Untouched,
    /// It typed into the part before the part kept any view: on the logging part, its `Line No.` or its link field set to
    /// the host row's key (`SetTwice_LogPlainCard_PartWriteFirst_LogsSecondRefill`,
    /// `SetTwice_LogPlainCard_PartLinkValueFirst_LogsSecondRefill`); another key renames the row, whose save refuses.
    EarlyWrite,
    /// It typed into the part after a keep, filtered it or called one of its actions.
    Touched,
}

/// A part's view outside its link: the filters of every other filter group, its key, its direction and MarkedOnly.
#[derive(Debug, Clone)]
pub struct KeptPartView {
    pub filters: Vec<FieldFilter>,
    pub key: usize,
    pub ascending: bool,
    pub marked_only: bool,
}

impl PartKeptView {
    /// Nothing was noted: the state a page starts with. The pattern has no `..`, so a new field does not compile without a line.
    pub(crate) fn is_new(&self) -> bool {
        let PartKeptView {
            kept,
            untouched,
            since_open,
            opened,
            host_unmoved,
            arrived_by_goto,
            client,
            client_row,
            open_filters_unmeasured,
        } = self;
        kept.is_none()
            && !*untouched
            && *since_open == SinceOpen::Untouched
            && opened.is_none()
            && !*host_unmoved
            && !*arrived_by_goto
            && client.is_none()
            && client_row.is_none()
            && !*open_filters_unmeasured
    }

    /// The part opened with a group 0 filter no cell has.
    pub fn note_unmeasured_open_filters(&mut self) {
        self.open_filters_unmeasured = true;
    }

    /// Whether `note_unmeasured_open_filters` ran.
    pub fn open_filters_unmeasured(&self) -> bool {
        self.open_filters_unmeasured
    }

    /// The part's Update kept `view`; a later Update keeps its own.
    pub fn keep(&mut self, view: KeptPartView) {
        if self.client.is_some() {
            self.client = Some(view.clone());
        }
        self.kept = Some(view);
        self.untouched = true;
    }

    /// The part opened (its own OnOpenPage ran) with `view`.
    pub fn open(&mut self, view: KeptPartView) {
        self.client = Some(view.clone());
        self.client_row = None;
        self.opened = Some(view);
        self.untouched = true;
        self.since_open = SinceOpen::Untouched;
        self.host_unmoved = true;
        self.arrived_by_goto = false;
    }

    /// A move of the host made the part follow the link.
    pub fn note_host_move(&mut self) {
        self.client_row = None;
        self.host_unmoved = false;
    }

    /// A measured GoToRecord walked the host from its first row to a later one.
    pub fn note_arrived_by_goto(&mut self) {
        self.arrived_by_goto = true;
    }

    /// Whether `note_arrived_by_goto` ran since the part opened.
    pub fn arrived_by_goto(&self) -> bool {
        self.arrived_by_goto
    }

    /// Whether the host has not moved since the part opened.
    pub fn host_unmoved(&self) -> bool {
        self.host_unmoved
    }

    /// The view the part's client reads with.
    pub fn client(&self) -> Option<&KeptPartView> {
        self.client.as_ref()
    }

    /// The test's filter on field `pos` is `now` (none: cleared): the client reads with it from here on.
    pub fn test_filtered(&mut self, pos: usize, now: Option<FieldFilter>) {
        if let Some(view) = &mut self.client {
            view.filters.retain(|f| !(f.group == 0 && f.field == pos));
            view.filters.extend(now);
        }
    }

    /// The test sorted the part: which view a Visible turn then reads with is not measured.
    pub fn forget_client_view(&mut self) {
        self.client = None;
    }

    /// Code of the part moved Rec off `row`, on which the client stands.
    pub fn note_rec_moved(&mut self, row: Vec<Value>) {
        self.client_row.get_or_insert(row);
    }

    /// The row the client stands on when code moved Rec off it; the part lands on a row now, so the note ends.
    pub fn take_client_row(&mut self) -> Option<Vec<Value>> {
        self.client_row.take()
    }

    /// Whether the part holds a view to set back: one it kept, or the one it opened with.
    pub fn holds_a_view(&self) -> bool {
        self.kept.is_some() || self.opened.is_some()
    }

    /// The view the part opened with, once it opened.
    pub fn opened(&self) -> Option<&KeptPartView> {
        self.opened.as_ref()
    }

    /// The view the part kept, if any.
    pub fn kept(&self) -> Option<&KeptPartView> {
        self.kept.as_ref()
    }

    /// The test typed into the part (`write`), filtered it or called one of its actions since the keep or the open.
    pub fn note_touched(&mut self, write: bool) {
        self.untouched = false;
        let now = if write && self.kept.is_none() {
            SinceOpen::EarlyWrite
        } else {
            SinceOpen::Touched
        };
        self.since_open = self.since_open.max(now);
    }

    /// Whether the test made no call on the part since the keep (or, before any keep, since the open) but moves and reads.
    pub fn untouched(&self) -> bool {
        self.untouched
    }

    /// Whether the test made no call on the part since it opened but moves and reads, whatever it kept since.
    pub fn untouched_since_open(&self) -> bool {
        self.since_open == SinceOpen::Untouched
    }

    /// Whether the test made no call on the part since it opened but moves, reads and writes before the part kept any view.
    pub fn untouched_since_open_but_early_writes(&self) -> bool {
        self.since_open <= SinceOpen::EarlyWrite
    }
}
