//! A host page with a part whose link value failed its validation (`open/failed_link.rs`). Entry points: `FailedLink`, field
//! `PageState::failed_link` (on the host); `LinkReopen`, field `PageState::link_reopen` (on the part).

use al_builtins::native::AlError;
use al_builtins::value::Value;

/// The failed link values of a host.
#[derive(Debug, Clone)]
pub struct FailedLink {
    /// The key of the host's row they failed on.
    pub host_key: Vec<Value>,
    pub scope: FailedLinkScope,
    /// The controls of the parts whose own link value failed.
    pub parts: Vec<usize>,
    /// The rows each of them had once its open was over: its own OnNewRecord may store its line.
    pub rows_at_open: Vec<(usize, i32)>,
    /// The merged tests pin this open (a Document): a call no cell has runs as usual. On another host it is refused.
    pub open_pinned: bool,
    /// The host field the test types into and the row before it, while it does.
    pub typing: Option<(usize, Vec<Value>)>,
    /// The test typed into a field of the host since.
    pub typed: bool,
    /// The error of a save of the host that a call on a failed part made and no cell measures: the next save main makes raises it
    /// and runs nothing (`Session::take_kept_save_error`).
    pub kept_error: Option<Box<AlError>>,
    /// BC read the failed parts again at a step since, the runner did not.
    pub read_again: bool,
}

/// How far the cells of `Assumption::PartLinkErrorSwallowed` reach on a host with a failed link value.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FailedLinkScope {
    /// A Card or a Document whose other parts have a measured form (`Session::other_parts_measured`): every cell.
    Measured,
    /// Another page type: the open, Last and SetValue on the failed part.
    OpenOnly,
    /// A Document the merged tests pin, beside a part no cell has: Last and SetValue on the failed part, and nothing changes for
    /// the host and its other parts.
    AsBefore,
}

/// Whether a part with a failed link value opened its blank line again for another one the test typed on the host.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum LinkReopen {
    #[default]
    No,
    Running,
    Done,
}
