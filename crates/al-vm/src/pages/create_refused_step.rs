//! The one mark a page that a `RunPageMode = Create` action opened leaves on the rest of the test method: the refusal of the
//! first step such a page took that any other new host refuses (`PageClients::create_step_refusal`). The rules of a Create
//! action serve that step.
//!
//! A test write into a part that is no list is answered as on any other new host (al-runner issue 13035). That answer exists
//! only where every earlier step of the test has one too, so after the mark such a write refuses with the marked text, also on
//! a page the test opened later. `Session::start_test_method` clears the mark. The steps:
//! - the open itself: a host opened with OpenView, a FlowFilter on it, `RefreshOnActivate` or search terms
//!   (`runobject/create_onto_view.rs` `create_open`), and a List host whose part shows rows of the blank key;
//! - while a part shows such rows and no part was read: every call on the page or a control of it other than those
//!   `guard_blank_part_host_control` and `page_op` pass, and every call on a part other than a first read; a Trap or an open
//!   of the same TestPage variable after the page closed counts too;
//! - a line written into a list part that links a Code or Text key, on an untouched host;
//! - `New()` of a part on an untouched host;
//! - a host SetValue while a list part holds an edit and another part shows the same table.

use al_builtins::page_op::PageMethod;

use super::create_blank_key_rows::BlankKeyRows;
use super::*;

/// Raised on other new hosts, and the mark of a List a Create action opened.
pub(super) const LIST_HOST_PART_ROWS: &str = "a linked part that shows rows while its host is a new, unsaved record of a page other than a Document or Card page (not pinned)";

/// The refusal of call `m` on a part while its new host shows rows of the blank key.
pub(super) fn blank_rows_part_call(m: PageMethod) -> String {
    format!(
        "{m} on a part whose new, unsaved host shows rows of the blank key, other than a first field read or First of a host nothing was typed into (not pinned)"
    )
}

impl Session {
    /// A page of a Create action takes a step that refuses with `text` on any other new host. The first such step of the test
    /// method stays.
    pub(super) fn note_create_step_refusal(&mut self, text: impl Into<String>) {
        self.pages.create_step_refusal.get_or_insert_with(|| text.into());
    }

    /// Refuses a test write into a part that is no list, after such a step.
    pub(super) fn refuse_after_create_step(&self) -> Result<(), Signal> {
        match self.pages.create_step_refusal.clone() {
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
    /// opened serves it and keeps the refusal as the mark.
    pub(super) fn refuse_over_blank_rows(&mut self, st: &St, refusal: Result<(), Signal>) -> Result<(), Signal> {
        match refusal {
            Err(Signal::Unsupported(text)) if !st.borrow().new_host_part_rows => {
                self.note_create_step_refusal(text.to_string());
                Ok(())
            }
            refusal => refusal,
        }
    }

    /// [`Self::refuse_over_blank_rows`] for the page call `name` on the host.
    pub(super) fn refuse_page_op_over_blank_rows(&mut self, st: &St, name: PageMethod) -> Result<(), Signal> {
        let refusal = unsupported(format!(
            "TestPage.{name} on a new, unsaved host whose part shows rows of the blank key (not pinned)"
        ));
        self.refuse_over_blank_rows(st, refusal)
    }

    /// A SetValue on a host field leaves the edit of list part `child` pending, which any other Document saves first. Notes the
    /// refusal of that save.
    pub(super) fn note_kept_edit_at_host_edit(&mut self, host: &St, child: &St) -> Result<(), Signal> {
        let o = host.borrow().object as usize;
        if self.engine.object_facts[o].page_type == Some(al_ir::PageType::Document)
            && let Err(text) = self.siblings_of_saved_row(host, child, false)?
        {
            self.note_create_step_refusal(text);
        }
        Ok(())
    }

    /// The test calls `m` on a part of the unsaved `host` of a Create action; `text_link`: it writes into a part that links a
    /// Code or Text key. Notes the refusal of that call on any other new host.
    pub(super) fn note_refused_part_call(
        &mut self,
        host: &St,
        m: PageMethod,
        writes: bool,
        text_link: bool,
        list: bool,
    ) -> Result<(), Signal> {
        let first_read = !writes
            && (Self::field_read(m) || matches!(m, PageMethod::First | PageMethod::Visible | PageMethod::Editable));
        if Self::blank_key_rows_unread(host) {
            if !first_read {
                self.note_create_step_refusal(blank_rows_part_call(m));
            }
            return Ok(());
        }
        // On a list part the call refuses; on another part the write after it, which inserts a line, also after a read over rows
        // of the blank key.
        let card_new = m == PageMethod::New && !list;
        if host.borrow().dirty || !card_new && host.borrow().blank_key_rows != BlankKeyRows::None {
            return Ok(());
        }
        if text_link || card_new {
            self.note_create_step_refusal(draft::BLANK_LINK_PART_LINE);
        } else if m == PageMethod::New
            && let Some(text) = self.untouched_host_insert_refusal(host)?
        {
            self.note_create_step_refusal(text);
        }
        Ok(())
    }
}
