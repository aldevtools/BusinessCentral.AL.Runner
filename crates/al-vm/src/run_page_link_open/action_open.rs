//! The OnOpenPage of a page an action opens with values of its `RunPageLink` or `RunPageView` in Rec: BC hands a by-value copy
//! of that Rec no filter at all, the link's, the view's and the target's `SourceTableView` alike (corpus PR 3140,
//! `"LT RCV Tests"`; the assumption `run-page-action-open-reads`). Entry points: `on_open_page_by_action` (`pages/open/page_open.rs`),
//! `action_open_rec_unchanged` (`by_value.rs`, `records/by_value_view.rs`).

use std::cell::RefCell;
use std::rc::Rc;

use al_builtins::filter::FieldFilter;
use al_builtins::native::Signal;
use al_builtins::value::{RecordState, Value};

use crate::Session;
use crate::pages::PageState;
use crate::records::{Rec, same_filters};

/// Rec of the page whose OnOpenPage runs, and the filters the open gave it.
pub(crate) struct ActionOpen {
    rec: Rec,
    filters: Vec<FieldFilter>,
}

impl Session {
    /// The OnOpenPage of a page; `filled`: its Rec, when an action's link or view filled fields of it; `linked`: the action has a
    /// `RunPageLink`. Rec is noted only for the actions whose reads are measured (`PageState::open_reads_measured`).
    pub(crate) fn on_open_page_by_action(
        &mut self,
        st: &Rc<RefCell<PageState>>,
        filled: Option<Rec>,
        linked: bool,
    ) -> Result<Option<Value>, Signal> {
        let measured = std::mem::take(&mut st.borrow_mut().open_reads_measured);
        let linked = linked && filled.is_some();
        let open = filled.filter(|_| measured).map(|rec| {
            let filters = rec.borrow().filters.to_vec();
            ActionOpen { rec, filters }
        });
        let outer = std::mem::replace(&mut self.pages.action_open, open);
        let opened = self.on_open_page(st, linked);
        self.pages.action_open = outer;
        opened
    }

    /// Whether `rec` is Rec of the page whose OnOpenPage runs after a measured action filled it.
    pub(crate) fn action_open_is_rec(&self, rec: &Rc<RefCell<RecordState>>) -> bool {
        self.pages
            .action_open
            .as_ref()
            .is_some_and(|open| Rc::ptr_eq(&open.rec, rec))
    }

    /// Whether `rec` is Rec of the page whose OnOpenPage runs after an action filled it, with the filters of the open: its own
    /// code set none and took none away.
    pub(crate) fn action_open_rec_unchanged(&self, rec: &Rc<RefCell<RecordState>>) -> bool {
        self.pages
            .action_open
            .as_ref()
            .is_some_and(|open| Rc::ptr_eq(&open.rec, rec) && same_filters(&rec.borrow().filters, &open.filters))
    }
}
