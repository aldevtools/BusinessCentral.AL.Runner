//! The one mark on a page a `RunPageMode = Create` action opened: the refusal of the first step this page took that any other
//! new host refuses (`PageState::create_step_refusal`). The rules of a Create action serve that step.
//!
//! A test write into a part that is no list is answered as on any other new host (al-runner issue 13035). That answer exists
//! only where every earlier step has one too, so on a marked page such a write refuses with the marked text. The steps:
//! - the open itself: a host opened with OpenView, a FlowFilter on it, `RefreshOnActivate` or search terms
//!   (`runobject/create_onto_view.rs` `create_open`), and a List host whose part shows rows of the blank key;
//! - while a part shows such rows and no part was read: every call on the page or a control of it other than those
//!   `guard_blank_part_host_control` and `page_op` pass, and every call on a part other than a first read;
//! - a line written into a list part that links a Code or Text key, on an untouched host;
//! - a list part written into after a host field was typed before the key;
//! - `Last()` or `New()` of a part that shows no rows, on an untouched host.

use al_builtins::page_op::PageMethod;

use super::create_blank_key_rows::BlankKeyRows;
use super::*;

/// The refusals below are raised on other new hosts and are the mark on a page of a Create action.
pub(super) const LIST_HOST_PART_ROWS: &str = "a linked part that shows rows while its host is a new, unsaved record of a page other than a Document or Card page (not pinned)";
pub(super) const WRITE_AFTER_TYPED_BEFORE_KEY: &str =
    "a part written into while its new host row had a field typed before its key (what is stored is not pinned)";

/// The refusal of call `m` on a part while its new host shows rows of the blank key.
pub(super) fn blank_rows_part_call(m: PageMethod) -> String {
    format!(
        "{m} on a part whose new, unsaved host shows rows of the blank key, other than a first field read or First of a host nothing was typed into (not pinned)"
    )
}

/// Whether the new row of `h` had a field typed before its key.
fn typed_before_key(h: &PageState) -> bool {
    h.typed_before_key || h.typed_new_row != TypedRow::None && !h.typed_row_inserted_on_main
}

impl Session {
    /// The page `st` takes a step that refuses with `text` on any other new host. The first such step stays.
    pub(super) fn note_create_step_refusal(st: &St, text: impl Into<String>) {
        st.borrow_mut().create_step_refusal.get_or_insert_with(|| text.into());
    }

    /// Refuses a test write into a part of `host` that is no list, after such a step.
    pub(super) fn refuse_after_create_step(host: &St) -> Result<(), Signal> {
        match host.borrow().create_step_refusal.clone() {
            Some(text) => unsupported(text),
            None => Ok(()),
        }
    }

    /// Whether `st` is a new host with rows of the blank key in a part that no call read yet: any other new host is then in
    /// the state `new_host_part_rows`.
    pub(super) fn blank_key_rows_unread(st: &St) -> bool {
        matches!(
            st.borrow().blank_key_rows,
            BlankKeyRows::Unreached | BlankKeyRows::ActedOn
        )
    }

    /// A call on `st` that a new host refuses with `refusal` while a part shows rows of the blank key: a page a Create action
    /// opened serves it and keeps the refusal as its mark.
    pub(super) fn refuse_over_blank_rows(&self, st: &St, refusal: Result<(), Signal>) -> Result<(), Signal> {
        match refusal {
            Err(Signal::Unsupported(text)) if !st.borrow().new_host_part_rows => {
                Self::note_create_step_refusal(st, text.to_string());
                Ok(())
            }
            refusal => refusal,
        }
    }

    /// The test calls `m` on a part of the unsaved `host` of a Create action; `text_link`: it writes into a part that links a
    /// Code or Text key. Notes the refusal of that call on any other new host.
    pub(super) fn note_refused_part_call(
        &mut self,
        host: &St,
        m: PageMethod,
        writes: bool,
        text_link: bool,
    ) -> Result<(), Signal> {
        let first_read = !writes
            && (Self::field_read(m) || matches!(m, PageMethod::First | PageMethod::Visible | PageMethod::Editable));
        if Self::blank_key_rows_unread(host) {
            if !first_read {
                Self::note_create_step_refusal(host, blank_rows_part_call(m));
            }
            return Ok(());
        }
        let (untouched, no_rows, before_key) = {
            let h = host.borrow();
            (
                !h.dirty,
                h.blank_key_rows == BlankKeyRows::None,
                h.dirty && typed_before_key(&h),
            )
        };
        if writes && before_key {
            Self::note_create_step_refusal(host, WRITE_AFTER_TYPED_BEFORE_KEY);
        } else if text_link && untouched && no_rows {
            Self::note_create_step_refusal(host, draft::BLANK_LINK_PART_LINE);
        } else if matches!(m, PageMethod::Last | PageMethod::New)
            && untouched
            && no_rows
            && let Some(text) = self.untouched_host_insert_refusal(host)?
        {
            Self::note_create_step_refusal(host, text);
        }
        Ok(())
    }
}
