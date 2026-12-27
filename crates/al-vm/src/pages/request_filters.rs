//! What `TestRequestPage.<data item>.GetFilter` reads of a Boolean, Option or Enum filter the data item holds when the
//! request page opens: the stored number (`1`, `0..1`, `<>10`), and for `a|b` on an Option with an OptionCaption the captions.
//! Assumption request-page-filter-number; the cells are RptFilterSources.al of corpus PR 2763 (`RFS` below) and RptFilters.al
//! of corpus PR 2443, neither in the pinned corpus yet.
//! - Where the filter comes from does not matter: the record of a static run, SetTableView, a stored or a handed parameters view
//!   (`RecordArgument`, `SetTableView`, `SavedFrom*`, `Parameters*`), or OnOpenPage with any record method (`OpenPage_*`).
//! - What the page's OnInit writes is on neither the page nor the data item (RFS:1030 `OnInit`).
//! - A filter written over another one of the same field while the page opens has no cell: `overwritten`, main's text. So does
//!   one a RunRequestPage holds over a SetTableView filter (`replaced_view_filter`).
//! - A read compares with the filters of the open, so the same filter written again reads the same (`AfterOpen_*_SameFilter`),
//!   and any other filter reads as main's text. The handler's SetFilter takes its field out (`HandlerSetFilter`).
//!
//! The state is `PageState::request_filters` ([`RequestFilters`]). Entry points: `request_filters_wrote_since` (the two
//! triggers, page_open.rs), `request_filters_opened` and `request_filter_text` (request.rs).

use super::filter_reading::{Kind, number_text};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_data::TableDef;

/// The filters of the data items of an open request page, each with the control of its data item. Group 0 only.
#[derive(Debug, Clone, Default)]
pub struct RequestFilters {
    /// Those the page holds since it opened.
    opened: Vec<(usize, FieldFilter)>,
    /// The control and field of a filter that OnInit or OnOpenPage wrote over another one.
    overwritten: Vec<(usize, usize)>,
}

impl RequestFilters {
    pub fn is_empty(&self) -> bool {
        self.opened.is_empty() && self.overwritten.is_empty()
    }

    /// The handler set a filter on field `pos` of the data item of control `idx`.
    pub(super) fn handler_set(&mut self, idx: usize, pos: usize) {
        self.opened.retain(|(i, f)| !(*i == idx && f.field == pos));
    }
}

/// Whether `b` is the filter `a` written again: SetView holds one value as `Eq` where SetRange holds a..a
/// (`AfterOpen_SetViewText_SameFilter`).
fn same_filter(a: &FieldFilter, b: &FieldFilter) -> bool {
    a.identical(b)
        || (a.field, a.group) == (b.field, b.group)
            && number_text(&a.expr).is_some_and(|n| number_text(&b.expr) == Some(n))
}

/// The trigger of the request page that ran.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum OpenTrigger {
    OnInit,
    OnOpenPage,
}

impl Session {
    /// The group-0 filters of the data items of request page `st`; none for another page and for a data item of a report extension,
    /// whose record is not in the page's instance.
    pub(super) fn request_item_filters(&self, st: &St) -> Vec<(usize, FieldFilter)> {
        if !self.is_request_page(st) {
            return Vec::new();
        }
        let engine = self.engine();
        let mut all = Vec::new();
        for (idx, c) in page_of(&engine, st).controls.iter().enumerate() {
            if !matches!(c.kind, ir::ControlKind::DataItem) || c.owner.is_some() {
                continue;
            }
            if let Ok(rec) = self.request_item_record(st, idx) {
                let rec = rec.borrow();
                all.extend(rec.filters.iter().filter(|f| f.group == 0).map(|f| (idx, f.clone())));
            }
        }
        all
    }

    /// `trigger` ended; `before`, the filters of the data items when it started. A filter OnInit wrote on a field without one is
    /// taken off the data item (RFS:1030 `OnInit`: the page and the run read none).
    pub(super) fn request_filters_wrote_since(
        &self,
        st: &St,
        trigger: OpenTrigger,
        before: &[(usize, FieldFilter)],
    ) -> Result<(), Signal> {
        for (idx, f) in self.request_item_filters(st) {
            let held: Vec<_> = before.iter().filter(|(i, b)| *i == idx && b.field == f.field).collect();
            if held.iter().any(|(_, b)| b.identical(&f)) {
                continue;
            }
            if !held.is_empty() {
                st.borrow_mut().request_filters.overwritten.push((idx, f.field));
            } else if trigger == OpenTrigger::OnInit {
                self.request_item_record(st, idx)?
                    .borrow_mut()
                    .filters
                    .remove_key(f.field, f.group);
            }
        }
        Ok(())
    }

    /// The open of request page `st` ended (after OnOpenPage): keeps the filters its data items hold now. A RunRequestPage of a
    /// report that saves values keeps none: what a report procedure wrote before it stays on the data item there
    /// (`start_item_views`), and BC's page has none of it on a report without saved values (RFS `ProcedureRequestPage`).
    pub(super) fn request_filters_opened(&self, st: &St) {
        let object = st.borrow().object as usize;
        if st.borrow().parameters_wanted && self.object_saves_values(object) {
            return;
        }
        let mut opened = self.request_item_filters(st);
        // A filter over a SetTableView one that a RunRequestPage kept (`hide_procedure_filters`) reads as main's text.
        opened.retain(|(i, f)| {
            self.request_item_record(st, *i)
                .is_ok_and(|rec| matches!(self.replaced_view_filter(&rec, f), Ok(false)))
        });
        let mut s = st.borrow_mut();
        opened.retain(|(i, f)| !s.request_filters.overwritten.contains(&(*i, f.field)));
        s.request_filters.opened = opened;
    }

    /// What `GetFilter` reads for `first`, the first filter on its field of the data item of control `idx`; `None` for main's text.
    pub(super) fn request_filter_text(
        &self,
        st: &St,
        idx: usize,
        table: &TableDef,
        first: &FieldFilter,
    ) -> Option<String> {
        let opened = st
            .borrow()
            .request_filters
            .opened
            .iter()
            .any(|(i, f)| *i == idx && same_filter(f, first));
        if !opened || !self.reads_as_number(table, first.field) {
            return None;
        }
        let text = match &first.expr {
            FilterExpr::Eq(v) | FilterExpr::Ne(v) if self.names_a_member(v) => number_text(&first.expr),
            // `SetRange(F, a)` is the range a..a and reads `a` (`number_text`).
            FilterExpr::Range(Some(a), Some(b)) if self.names_a_member(a) && self.names_a_member(b) => {
                number_text(&first.expr)
            }
            FilterExpr::Or(of)
                if of
                    .iter()
                    .all(|e| matches!(e, FilterExpr::Eq(v) if self.names_a_member(v))) =>
            {
                self.caption_text(table, first)
            }
            _ => None,
        }?;
        assume(Assumption::RequestPageFilterNumber);
        Some(text)
    }

    /// The field types of the cells: a stored Boolean, Option (with an OptionCaption or without) or Enum (with captions or without).
    fn reads_as_number(&self, table: &TableDef, pos: usize) -> bool {
        match (&table.fields[pos].ty, self.reading_kind(table, pos)) {
            (_, Kind::Boolean | Kind::Option) => true,
            (RtType::Enum(id), _) => {
                table.fields[pos].stored && self.engine.program.objects[*id as usize].enum_captions_ml.is_empty()
            }
            _ => false,
        }
    }

    /// A Boolean, or a member of an Option or Enum whose name is not blank.
    fn names_a_member(&self, v: &Value) -> bool {
        matches!(v, Value::Boolean(_)) || self.member_name(v).is_some_and(|n| !n.trim().is_empty())
    }
}
