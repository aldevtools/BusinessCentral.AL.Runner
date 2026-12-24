//! What a page's OnInit writes to Rec's view in filter group 0 (filters, key, direction) is gone when the open itself brings
//! the view: a TestPage open, its parts included, and `Page.Run`/`RunModal` with a record. BC has dropped it when OnOpenPage
//! starts (al-runner issue 11270). Group 2, marks, MarkedOnly and the position stay. A page extension cannot declare OnInit
//! (compiler error AL0162), so the page's own trigger is the only writer. Assumption `page-open-drops-oninit-view`.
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

impl Session {
    /// Whether the open of `st` brings the view, on a measured route (corpus pull request 2568): the test's own TestPage open
    /// (a part: its host's), or the static `Page.Run(Id, Rec)` caught by a Trap and `Page.RunModal(Id, Rec)`. Every other
    /// route, `Page.Run(Id)` and `Page.RunModal(Id)` among them, keeps what OnInit wrote.
    fn open_brings_view(st: &St) -> bool {
        let s = st.borrow();
        match &s.host {
            Some((host, _)) => host.upgrade().is_some_and(|h| {
                let h = h.borrow();
                h.host.is_none() && h.opened_by_test && !h.modal
            }),
            None => {
                (s.opened_by_test && !s.modal) || s.trapped_static_run_with_record() || s.static_run_modal_with_record()
            }
        }
    }

    /// Runs the OnInit of the page or part `st`, and takes what it wrote to Rec's group 0 view off again where the open brings
    /// the view. An OnInit that ends in another filter group is not measured and keeps everything.
    pub(super) fn page_oninit(&mut self, st: &St) -> Result<Option<Value>, Signal> {
        let before =
            (Self::open_brings_view(st) && self.has_source(st)).then(|| OpenView::of(&self.page_rec(st).borrow()));
        let r = self.page_trigger(st, "oninit", vec![]);
        if let Some(view) = before {
            let rec = self.page_rec(st);
            let mut r = rec.borrow_mut();
            if r.filter_group == 0 && !view.is_on(&r) {
                r.filters.retain(|f| f.group != 0);
                r.filter_generation.bump();
                r.filters.extend(view.filters);
                r.key = view.key;
                r.adhoc = view.adhoc;
                r.ascending = view.ascending;
                assume(Assumption::PageOpenDropsOninitView);
            }
        }
        r
    }
}
