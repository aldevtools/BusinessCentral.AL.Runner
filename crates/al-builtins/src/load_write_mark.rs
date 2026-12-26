//! The write mark of a record variable (`LoadState::write_mark`): whether AL code put a value into it since the last
//! `Clear`. The one reader is `AreFieldsLoaded` (al-vm `partial.rs`).

/// Whether a value went into a record since its last `Clear` (assumption `load-fields-written`).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum WriteMark {
    #[default]
    None,
    /// No value went in, but a field was handed to a call that did not write it: `AreFieldsLoaded`
    /// answers as for `None`, as a flagged pass.
    HandedBack,
    Written,
}

impl WriteMark {
    pub fn written(self) -> bool {
        self == WriteMark::Written
    }

    /// Notes a hand-back that wrote nothing.
    pub fn handed_back(&mut self) {
        if *self == WriteMark::None {
            *self = WriteMark::HandedBack;
        }
    }
}
