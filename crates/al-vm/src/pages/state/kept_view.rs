//! The view a part kept from its own `CurrPage.Update` that a control's OnValidate or an action of its top-level host asked
//! for, and whether a host move set the part's view back to it (`KeptView`). The rule that reads it is
//! `pages/part_kept_view.rs`. Entry points: `KeptView`, field `PageState::kept_view` (on the part).

use al_builtins::filter::FieldFilter;

/// What a part kept and whether a host move set it back.
#[derive(Debug, Clone, Default)]
pub struct KeptView {
    kept: Option<View>,
    restored: bool,
    order_pending: bool,
}

/// A part's view outside its link: the filters of every other filter group, its key, its direction and MarkedOnly, and
/// whether the Update that kept it was `Update(false)`.
#[derive(Debug, Clone)]
pub struct View {
    pub filters: Vec<FieldFilter>,
    pub key: usize,
    pub ascending: bool,
    pub marked_only: bool,
    pub update_false: bool,
}

impl KeptView {
    /// The part's Update kept `view`; a later Update keeps its own.
    pub fn keep(&mut self, view: View) {
        self.kept = Some(view);
    }

    /// The view the part kept, if any.
    pub fn kept(&self) -> Option<&View> {
        self.kept.as_ref()
    }

    /// A host move set the part's view back to the kept one.
    pub fn note_restored(&mut self) {
        self.restored = true;
        self.order_pending = true;
    }

    /// Whether the part's link filters still have to be put before the kept ones since the last restore; clears it.
    pub fn take_order_pending(&mut self) -> bool {
        std::mem::take(&mut self.order_pending)
    }

    /// Whether a host move set the part's view back since the page opened.
    pub fn restored(&self) -> bool {
        self.restored
    }
}
