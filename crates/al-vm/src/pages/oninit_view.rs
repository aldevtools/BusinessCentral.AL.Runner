//! What a page's OnInit writes to Rec's view is gone when the open itself brings the view; BC has dropped it when OnOpenPage
//! starts (al-runner issue 11270). `Page.Run`/`RunModal` with a record bring the whole view: after OnInit the page has the handed
//! record's filters of every group, marks, MarkedOnly, key and direction, and filter group 0. A TestPage open, its parts
//! included, brings group 0 filters, key and direction only: group 2, marks, MarkedOnly and the current filter group stay as
//! OnInit left them. The position is not touched: BC makes no OnAfterGetCurrRecord call for a row a handed record's OnInit
//! moved to, the runner still does. A page extension cannot declare OnInit (compiler error AL0162), so the page's
//! own trigger is the only writer. Assumption `page-open-drops-oninit-view`.
//! Entry point: `Session::page_oninit`, which every run of a page's OnInit goes through except a Page variable's construction.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// What of Rec's view the open brings, as it was before OnInit.
struct OpenView {
    /// Every filter Rec had, with the writer notes on them (`FilterSet::note_unread_writer`).
    filters: al_builtins::filter_set::FilterSet,
    decimal_cut: Vec<al_builtins::filter::FieldFilter>,
    key: usize,
    adhoc: Option<(usize, Vec<usize>)>,
    ascending: bool,
    /// The marks and MarkedOnly of a handed record, which brings the filters of every group too; `None` for a TestPage
    /// open, which brings group 0.
    marked: Option<(Vec<Vec<Value>>, bool)>,
}

impl OpenView {
    fn of(rec: &al_builtins::value::RecordState, brings: Brings) -> Self {
        let handed = matches!(brings, Brings::HandedRecord);
        let brought = |f: &&al_builtins::filter::FieldFilter| handed || f.group == 0;
        OpenView {
            filters: rec.filters.clone(),
            decimal_cut: rec.decimal_cut_filters.iter().filter(brought).cloned().collect(),
            key: rec.key,
            adhoc: rec.adhoc.clone(),
            ascending: rec.ascending,
            marked: handed.then(|| (rec.marks.clone(), rec.marked_only)),
        }
    }

    /// Whether this view covers filter group `group`.
    fn covers(&self, group: i32) -> bool {
        self.marked.is_some() || group == 0
    }

    /// Whether `rec` still has this view's filters.
    fn filters_on(&self, rec: &al_builtins::value::RecordState) -> bool {
        let covered = |set: &al_builtins::filter_set::FilterSet| -> Vec<_> {
            set.iter().filter(|f| self.covers(f.group)).cloned().collect()
        };
        crate::records::same_filters(&covered(&rec.filters), &covered(&self.filters))
    }

    /// Whether `rec` still has this view.
    fn is_on(&self, rec: &al_builtins::value::RecordState) -> bool {
        rec.key == self.key
            && rec.adhoc == self.adhoc
            && rec.ascending == self.ascending
            && self.marked.as_ref().is_none_or(|(marks, only)| {
                rec.marked_only == *only
                    && rec.marks.len() == marks.len()
                    && rec
                        .marks
                        .iter()
                        .zip(marks)
                        .all(|(a, b)| crate::pages::state::same_key(a, b))
            })
            && self.filters_on(rec)
    }

    /// Puts this view back on `rec`. It counts as a filter write only where the filters differed: marks, MarkedOnly, key
    /// and direction do not move the counter.
    fn put_back(self, rec: &mut al_builtins::value::RecordState) {
        if !self.filters_on(rec) {
            rec.filter_generation.bump();
        }
        rec.filters.replace_groups(&self.filters, |group| self.covers(group));
        rec.decimal_cut_filters.retain(|f| !self.covers(f.group));
        rec.decimal_cut_filters.extend(self.decimal_cut);
        rec.key = self.key;
        rec.adhoc = self.adhoc;
        rec.ascending = self.ascending;
        if let Some((marks, only)) = self.marked {
            rec.marks = marks;
            rec.marked_only = only;
        }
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

    /// Runs the OnInit of the page or part `st`, and takes what it wrote to Rec's view off again where the open brings it.
    /// `true` after a handed record: its filters of every group stand whatever OnInit wrote, so the open reads them as
    /// after an OnInit without a filter write (corpus pull request 2568).
    pub(super) fn page_oninit(&mut self, st: &St) -> Result<bool, Signal> {
        let before = Self::open_brings(st).filter(|_| self.has_source(st)).map(|brings| {
            let rec = self.page_rec(st);
            let rec = rec.borrow();
            (brings, OpenView::of(&rec, brings), rec.filter_generation.get())
        });
        let r = self.page_trigger(st, "oninit", vec![]);
        let mut handed_record = false;
        if let Some((brings, view, generation)) = before {
            let rec = self.page_rec(st);
            handed_record = matches!(brings, Brings::HandedRecord);
            let table = handed_record.then(|| self.table(&rec)).transpose()?;
            let mut r = rec.borrow_mut();
            // A filter write that leaves the handed filters as they were (the same SetRange, a FilterGroup round trip) is
            // taken off too: the filter entry OnInit wrote does not stay.
            let filter_write = handed_record && r.filter_generation.get() != generation;
            let group_back = handed_record && r.filter_group != 0;
            let view_back = filter_write || !view.is_on(&r);
            if view_back {
                view.put_back(&mut r);
            }
            // The handed filters of a Boolean or Integer field read as a measured writer's: the writers
            // the assumption testfilter-view-filter-number lists (corpus-pr2568:"LT SQX Handed Writer Tests",
            // "LT SQY Trap Tests", corpus pull request 2568).
            // Here, before OnOpenPage: what page code writes from now on is noted again.
            if let Some(table) = table {
                r.filters
                    .forget_unread_writers(|field| matches!(table.fields[field].ty, RtType::Boolean | RtType::Integer));
            }
            if group_back {
                r.filter_group = 0;
            }
            if view_back || group_back {
                assume(Assumption::PageOpenDropsOninitView);
            }
        }
        r.map(|_| handed_record)
    }
}
