//! What a page's OnInit writes to Rec's view in filter group 0 (filters, key, direction) is gone when the open itself brings
//! the view: a TestPage open, its parts included, and `Page.Run`/`RunModal` with a record, whatever filter group OnInit ends
//! in. BC has dropped it when OnOpenPage starts (al-runner issue 11270). Group 2, marks, MarkedOnly and the position stay. The
//! current filter group is 0 again after a handed record; after a TestPage open it is the one OnInit ended in. A page
//! extension cannot declare OnInit (compiler error AL0162), so the page's own trigger is the only writer. Assumption `page-open-drops-oninit-view`.
//! Entry point: `Session::page_oninit`, which every run of a page's OnInit goes through except a Page variable's construction.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// Rec's view in filter group 0, as the open set it before OnInit.
struct OpenView {
    filters: Vec<al_builtins::filter::FieldFilter>,
    key: usize,
    adhoc: Option<(usize, Vec<usize>)>,
    ascending: bool,
}

impl OpenView {
    fn of(rec: &al_builtins::value::RecordState) -> Self {
        OpenView {
            filters: rec.filters.iter().filter(|f| f.group == 0).cloned().collect(),
            key: rec.key,
            adhoc: rec.adhoc.clone(),
            ascending: rec.ascending,
        }
    }

    /// Whether `rec` still has this view.
    fn is_on(&self, rec: &al_builtins::value::RecordState) -> bool {
        let now = Self::of(rec);
        now.key == self.key
            && now.adhoc == self.adhoc
            && now.ascending == self.ascending
            && crate::records::same_filters(&now.filters, &self.filters)
    }
}

/// How an open brings Rec's view (corpus pull request 2568).
#[derive(Clone, Copy)]
enum Brings {
    /// The test's own TestPage open, a part's: its host's. The current filter group stays what OnInit left.
    TestOpen,
    /// The static `Page.Run(Id, Rec)`, caught by a Trap or answered by a PageHandler, or `Page.RunModal(Id, Rec)`, its
    /// result used or not. The open ends in filter group 0.
    HandedRecord,
}

impl Session {
    /// Which measured route brings the view in the open of `st`; `None`, `Page.Run(Id)` and `Page.RunModal(Id)` among
    /// them, keeps what OnInit wrote.
    fn open_brings(st: &St) -> Option<Brings> {
        let s = st.borrow();
        match &s.host {
            Some((host, _)) => host.upgrade().and_then(|h| {
                let h = h.borrow();
                (h.host.is_none() && h.opened_by_test && !h.modal).then_some(Brings::TestOpen)
            }),
            None if s.opened_by_test && !s.modal => Some(Brings::TestOpen),
            None => (s.trapped_static_run_with_record()
                || s.handled_static_run_with_record()
                || s.static_run_modal_with_record())
            .then_some(Brings::HandedRecord),
        }
    }

    /// Runs the OnInit of the page or part `st`, and takes what it wrote to Rec's group 0 view off again where the open brings
    /// the view.
    pub(super) fn page_oninit(&mut self, st: &St) -> Result<Option<Value>, Signal> {
        let before = Self::open_brings(st)
            .filter(|_| self.has_source(st))
            .map(|brings| (brings, OpenView::of(&self.page_rec(st).borrow())));
        let r = self.page_trigger(st, "oninit", vec![]);
        if let Some((brings, view)) = before {
            let rec = self.page_rec(st);
            let mut r = rec.borrow_mut();
            let group_back = matches!(brings, Brings::HandedRecord) && r.filter_group != 0;
            let view_back = !view.is_on(&r);
            if view_back {
                r.filters.retain(|f| f.group != 0);
                r.filter_generation.bump();
                r.filters.extend(view.filters);
                r.key = view.key;
                r.adhoc = view.adhoc;
                r.ascending = view.ascending;
            }
            if group_back {
                r.filter_group = 0;
            }
            if view_back || group_back {
                assume(Assumption::PageOpenDropsOninitView);
            }
        }
        r
    }
}
