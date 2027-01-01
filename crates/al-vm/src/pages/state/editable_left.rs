//! What the page code of earlier opens and OnInit left on a page variable for the OK of its next lookup run
//! (`lookup_ok_assigned.rs`): the value of `CurrPage.Editable`, and whether OnInit called `LookupMode(..)`.

use super::{OpenEditable, PageState};

/// `PageState::editable_left`. It lives as long as the variable's state: no open resets it.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct EditableLeft {
    pub value: LeftValue,
    /// OnInit called `LookupMode(..)`, with a new value or the one it had. No cell measures what the page offers then.
    pub lookup_set_in_init: bool,
    /// OnInit is running.
    pub in_oninit: bool,
    /// The last open was one of RunModal (`Some(true)`) or Run (`Some(false)`) of a page variable.
    last_open_modal: Option<bool>,
}

/// The value of `CurrPage.Editable` the opens before this one left.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum LeftValue {
    /// Nothing assigned it.
    #[default]
    Unassigned,
    /// The value it had when the last assignment had run.
    Assigned(bool),
    /// Assigned in a way no cell measures for a later run.
    Unmeasured,
}

impl PageState {
    /// The page opens: `open_editable` still holds what the open before assigned (or an OnInit that ran before this one).
    pub(super) fn keep_editable_left(&mut self) {
        let modal = std::mem::replace(&mut self.editable_left.last_open_modal, self.last_run_modal);
        // `CurrPage.LookupMode` switched the mode of the run before: what the next run opens in is not measured.
        let unmeasured_run = modal == Some(false) || self.lookup_before_open_trigger.is_some();
        let later = self.editable_set_after_open || self.editable_set_later.is_some();
        let left = self.editable_left.value;
        let (init, open) = match self.open_editable {
            OpenEditable::Unset => (None, None),
            OpenEditable::InOpenPage(on) => (None, Some(on)),
            OpenEditable::Assigned { init, open } => (init, open),
            OpenEditable::Other => {
                self.editable_left.value = LeftValue::Unmeasured;
                return;
            }
        };
        let before = match left {
            LeftValue::Unassigned => init.or(self.editable_preset.filter(|_| open.is_some())),
            LeftValue::Assigned(on) => Some(on),
            LeftValue::Unmeasured => return,
        };
        self.editable_left.value = if later || unmeasured_run {
            LeftValue::Unmeasured
        } else {
            match (before, open) {
                (None, None) => LeftValue::Unassigned,
                // The last value, or the false that keeps OK away for this run: no cell tells which of the two is left.
                (Some(false), Some(true)) => LeftValue::Unmeasured,
                (_, Some(on)) | (Some(on), None) => LeftValue::Assigned(on),
            }
        };
    }
}
