//! Which opens on a start no stored row matches are served (al-runner issue 10012): the one owner of the question. A start is
//! the Rec OnOpenPage left: a primary key no row has, a stored key with values its row does not hold, or (a request page) a
//! stored row under a filter. `StartFacts` holds every fact a measured cell of corpus PR 1902 fixes, read once from the page;
//! `MEASURED` lists the cells, one row per cell. A start is served only when its facts equal one row, through the assumption
//! `opening-row-no-stored-row`, marked here at the open: the page opens on the first row of its view and only First and Last
//! may leave that row (`pages/opening_row.rs`). Every other start gets the refusal its open site raised before.
//! The open sites hold no condition of their own: `request_rec_moved_by_onopenpage`, `read_rec_in_its_key`
//! (`page_open.rs`) and `temp_list_key_open` (`temp_list_key.rs`) call `leave_unstored_start` or `leave_opening_row_in_a_key`.
//!
//! Not measured, so no row (probes wanted: `docs/probes-needed.md`): a modal List on unsaved values, a request page whose
//! start row is outside its filter, OnOpenPage in a page extension, parts, lookup mode, a descending view, marks.
//!
//! Entry points: `Session::leave_unstored_start`, `Session::leave_opening_row_in_a_key`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Kind {
    RequestPage,
    Card,
    List,
    /// A Worksheet without a tree.
    FlatWorksheet,
    Other,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Source {
    Database,
    Temporary,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Key {
    Primary,
    /// A declared key of the table other than the primary key.
    Secondary,
    /// SetCurrentKey on fields no key starts with.
    AdHoc,
}

/// Rec after OnOpenPage against the row its primary key names.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Start {
    MissingKey,
    UnsavedValues,
    StoredRow,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum View {
    /// No filter and no MarkedOnly.
    Whole,
    /// Filters in group 0 only, no MarkedOnly, and the row of Rec's primary key passes them.
    HoldsStart,
    Other,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum OnOpenPage {
    /// Declared by the page itself and by no page extension.
    BaseOnly,
    Other,
}

/// Every fact a measured cell fixes. A fact with two measured values is two rows of `MEASURED`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
struct StartFacts {
    kind: Kind,
    source: Source,
    /// Run modally. A request page has one route: false.
    modal: bool,
    lookup: bool,
    /// The page is a part of another page.
    hosted: bool,
    key: Key,
    ascending: bool,
    start: Start,
    view: View,
    /// Shows a part, shown or hidden.
    parts: bool,
    /// A row trigger (own or an extension's) or a row event subscriber runs at the open.
    row_code: bool,
    on_open_page: OnOpenPage,
    /// The view holds a row.
    rows: bool,
}

/// What every measured cell shares (the probe table holds five rows; no cell has a part, a row trigger, an extension, lookup
/// mode or a descending view).
const CELL: StartFacts = StartFacts {
    kind: Kind::RequestPage,
    source: Source::Database,
    modal: false,
    lookup: false,
    hosted: false,
    key: Key::Primary,
    ascending: true,
    start: Start::MissingKey,
    view: View::Whole,
    parts: false,
    row_code: false,
    on_open_page: OnOpenPage::BaseOnly,
    rows: true,
};
const IN_A_KEY: StartFacts = StartFacts {
    key: Key::Secondary,
    ..CELL
};

/// The measured cells of corpus PR 1902 (tests/al-language/pages/opening-row-cells; First and Last from each, on the three
/// supported majors alike).
#[rustfmt::skip]
const MEASURED: [StartFacts; 9] = [
    // OrRequestPages.al Req_NoRow_*: a key no row has.
    CELL,
    // Req_Changed_*: Get(3), then a value the row does not hold.
    StartFacts { start: Start::UnsavedValues, ..CELL },
    // Req_Filtered_*: SetRange(Grp, 'A'), Get(4): row 4 is in the filter.
    StartFacts { start: Start::StoredRow, view: View::HoldsStart, ..CELL },
    // OrNoStoredRowPages.al CardDbKey_Open_*, CardDbSetKey_Open_*.
    StartFacts { kind: Kind::Card, ..IN_A_KEY },
    // ListDbKey_Open_*, ListDbSetKey_Open_*.
    StartFacts { kind: Kind::List, ..IN_A_KEY },
    // ListDbKey_Modal_*.
    StartFacts { kind: Kind::List, modal: true, ..IN_A_KEY },
    // ListTempKey_Modal_*.
    StartFacts { kind: Kind::List, modal: true, source: Source::Temporary, ..IN_A_KEY },
    // WsTempKey_Open_*.
    StartFacts { kind: Kind::FlatWorksheet, source: Source::Temporary, ..IN_A_KEY },
    // WsTempKey_Modal_*.
    StartFacts { kind: Kind::FlatWorksheet, source: Source::Temporary, modal: true, ..IN_A_KEY },
];

impl Session {
    /// The open of `st` found Rec on a start no stored row matches; `why` is the refusal the open site raised before. A
    /// measured cell (`MEASURED`) opens on the first row of its view (the caller loads it), marked `opening-row-no-stored-row`;
    /// any other start is refused with `why`.
    pub(in crate::pages) fn leave_unstored_start(&mut self, st: &St, why: &str) -> Result<(), Signal> {
        let facts = self.start_facts(st)?;
        if !MEASURED.contains(&facts) {
            return unsupported(why.to_string());
        }
        assume(Assumption::OpeningRowNoStoredRow);
        st.borrow_mut().opening_row.left_without_stored_row(why.to_string());
        Ok(())
    }

    /// An open site of a page in a key other than the primary key: a Rec that is a stored row leaves the opening row as
    /// `leave_opening_row_unmeasured` does (its moves are pinned), any other Rec goes through `leave_unstored_start`.
    pub(in crate::pages) fn leave_opening_row_in_a_key(&mut self, st: &St, why: &str) -> Result<(), Signal> {
        if self.rec_is_its_stored_row(st)? {
            self.leave_opening_row_unmeasured(st, why)
        } else {
            self.leave_unstored_start(st, why)
        }
    }

    fn start_facts(&mut self, st: &St) -> Result<StartFacts, Signal> {
        let rec = self.page_rec(st);
        let request = self.is_request_page(st);
        let kind = match self.engine.object_facts[st.borrow().object as usize].page_type {
            _ if request => Kind::RequestPage,
            Some(al_ir::PageType::Card) => Kind::Card,
            Some(al_ir::PageType::List) => Kind::List,
            Some(al_ir::PageType::Worksheet) if self.tree_indentation(st).is_none() => Kind::FlatWorksheet,
            _ => Kind::Other,
        };
        let stored = self.stored_row(&rec)?;
        let start = match &stored {
            None => Start::MissingKey,
            Some(row) if Self::same_values(row, &rec.borrow().fields) => Start::StoredRow,
            Some(_) => Start::UnsavedValues,
        };
        let view = self.start_view(&rec)?;
        let rows = self.view_has_rows(&rec)?;
        let on_open_page = {
            let engine = self.engine();
            let page = page_of(&engine, st);
            let named = |n: &str| n == "onopenpage";
            if page.triggers.iter().any(|(n, _)| named(n)) && page.ext_triggers.iter().all(|(n, _, _)| !named(n)) {
                OnOpenPage::BaseOnly
            } else {
                OnOpenPage::Other
            }
        };
        let row_code = self.row_observed_at_open(st);
        let s = st.borrow();
        let r = rec.borrow();
        Ok(StartFacts {
            kind,
            source: if r.temporary {
                Source::Temporary
            } else {
                Source::Database
            },
            modal: s.modal && !request,
            lookup: s.lookup,
            hosted: s.host.is_some(),
            key: match (r.key, &r.adhoc) {
                (0, None) => Key::Primary,
                (_, None) => Key::Secondary,
                (_, Some(_)) => Key::AdHoc,
            },
            ascending: r.ascending && r.field_descending == 0,
            start,
            view,
            parts: !(s.parts.is_empty() && s.hidden_parts.is_empty()),
            row_code,
            on_open_page,
            rows,
        })
    }

    /// The view of `rec` against the row its primary key names.
    fn start_view(&mut self, rec: &Rec) -> Result<View, Signal> {
        {
            let r = rec.borrow();
            if r.marked_only || r.filters.iter().any(|f| f.group != 0) {
                return Ok(View::Other);
            }
            if r.filters.is_empty() {
                return Ok(View::Whole);
            }
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        probe.borrow_mut().position = None;
        self.ret_used = true;
        Ok(
            match self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=".into())])? {
                Value::Boolean(true) => View::HoldsStart,
                _ => View::Other,
            },
        )
    }

    fn view_has_rows(&mut self, rec: &Rec) -> Result<bool, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        Ok(matches!(
            self.record_op(RecordOp::FindFirst, &probe, &mut [])?,
            Value::Boolean(true)
        ))
    }
}
