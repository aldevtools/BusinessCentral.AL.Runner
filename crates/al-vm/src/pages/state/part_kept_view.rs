//! The view a part kept from its own `CurrPage.Update` that a control's OnValidate or an action of its top-level host asked
//! for, and whether a host move set the part's view back to it (`PartKeptView`). The rule that reads it is
//! `pages/part_kept_view.rs`. Entry points: `PartKeptView`, field `PageState::part_kept_view` (on the part).

use al_builtins::filter::FieldFilter;

/// What a part kept and whether a host move set it back.
#[derive(Debug, Clone, Default)]
pub struct PartKeptView {
    kept: Option<KeptPartView>,
    update_false: bool,
    restored: bool,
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
    /// The part's Update (`Update(false)` when `update_false`) kept `view`; a later Update keeps its own.
    pub fn keep(&mut self, view: KeptPartView, update_false: bool) {
        self.kept = Some(view);
        self.update_false = update_false;
    }

    /// The view the part kept, if any.
    pub fn kept(&self) -> Option<&KeptPartView> {
        self.kept.as_ref()
    }

    /// Whether the Update that kept the view was `Update(false)`.
    pub fn update_false(&self) -> bool {
        self.update_false
    }

    /// A host move set the part's view back to the kept one.
    pub fn note_restored(&mut self) {
        self.restored = true;
    }

    /// Whether a host move set the part's view back since the page opened.
    pub fn restored(&self) -> bool {
        self.restored
    }
}
