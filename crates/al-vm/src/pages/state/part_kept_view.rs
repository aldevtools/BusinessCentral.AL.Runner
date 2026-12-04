//! The view a part kept from its own `CurrPage.Update` that a control's OnValidate or an action of its top-level host asked
//! for, and whether the test changed the part since (`PartKeptView`). The rule that reads it is
//! `pages/part_kept_view.rs`. Entry points: `PartKeptView`, field `PageState::part_kept_view` (on the part).

use al_builtins::filter::FieldFilter;

/// What a part kept, and whether the test left the part as the keep found it.
#[derive(Debug, Clone, Default)]
pub struct PartKeptView {
    kept: Option<KeptPartView>,
    untouched: bool,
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
    /// The part's Update kept `view`; a later Update keeps its own.
    pub fn keep(&mut self, view: KeptPartView) {
        self.kept = Some(view);
        self.untouched = true;
    }

    /// The view the part kept, if any.
    pub fn kept(&self) -> Option<&KeptPartView> {
        self.kept.as_ref()
    }

    /// The test typed into the part, filtered it or called one of its actions since the keep.
    pub fn note_touched(&mut self) {
        self.untouched = false;
    }

    /// Whether the test made no call on the part since the keep but moves and reads.
    pub fn untouched(&self) -> bool {
        self.untouched
    }
}
