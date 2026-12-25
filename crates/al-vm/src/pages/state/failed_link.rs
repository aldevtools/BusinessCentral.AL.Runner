//! A host page with a part whose link value failed its validation (`open/failed_link.rs`). Entry points: `FailedLink`, field
//! `PageState::failed_link` (on the host); `LinkReopen`, field `PageState::link_reopen`, and `FactboxOpenLine`, field
//! `PageState::factbox_open_line` (on the part).

use al_builtins::value::Value;

/// The failed link values of a host.
#[derive(Debug, Clone)]
pub struct FailedLink {
    /// The key of the host's row they failed on.
    pub host_key: Vec<Value>,
    /// It is a Card or a Document. On the other page types only the open, Last and SetValue on the failed part are measured.
    pub card_or_document: bool,
    /// The controls of the parts whose own link value failed.
    pub parts: Vec<usize>,
    /// The host field the test types into and the row before it, while it does.
    pub typing: Option<(usize, Vec<Value>)>,
}

/// Whether a part with a failed link value opened its blank line again for another one the test typed on the host.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum LinkReopen {
    #[default]
    No,
    Running,
    Done,
}

/// Whether a part in the FactBoxes area opened its blank line without validating the link value (`open/factbox_line.rs`).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum FactboxOpenLine {
    #[default]
    No,
    /// It stands on that line.
    Unvalidated,
    /// The test called New on it since.
    New,
}
