//! `TestFilter.GetFilter` of a filter on a Boolean, Option or Enum field: the stored number or the text `Record.GetFilter`
//! writes. Measured by corpus PR 2058 at c322d074 (tests/al-language/testpage/filters/HandedFilterSources.al, codeunit
//! "TP Handed Source Tests"; HandedFilterPageFacts.al, codeunit "TP PF Tests"; the `Handed_*` tests of
//! TempListOffPageBooleanFilter.al), not yet in the pinned corpus. What decides the reading is where the filter came from, not
//! the page: none of the nineteen page facts of HandedFilterPageFacts.al (SourceTableView, OnOpenPage code, an event and its
//! subscriber, field triggers, actions, systemparts, data caption, controls, Visible, row triggers, page extensions,
//! Editable, a temporary source) changes it (fact 1 of that file's header). A temporary page handed a database record by
//! Page.Run or RunModal while its own table is empty and the record's view has stored rows reads as main reads it: BC shows
//! the stored rows there (HPF:2373 PT_Reads), the runner does not (`handed_stored_rows_missing`).
//! - A filter the page got from a record (the record handed to Page.Run or RunModal, SetTableView, OnOpenPage or its
//!   subscriber, an action) reads, for one token (a value, `a..b`, `<>a`), as the number: Boolean `1`/`0`, the Option index
//!   (with or without OptionCaption). An OR of tokens (HandedFilterCardLanding.al:1197 `b4b` reads the member names
//!   `Order|Invoice`), an Enum (it reads as `Record.GetFilter` does, which already writes the number) and every other type
//!   read as `Record.GetFilter` (assumption testfilter-view-filter-number).
//! - The call depth and the app of the code that wrote a record's filter decide nothing; the record method does. Only the writers a
//!   cell reads back count (`records/filter_writer.rs`): SetRange, SetFilter, a FieldRef with SetTable, and CopyFilters. A filter
//!   SetView, Copy, SetRecFilter, SetSelectionFilter or CopyFilter wrote is not `held`, also on a record handed to the page: it reads
//!   as main reads it until a measured writer or Reset replaces it, and a page that opens with one serves no TestPage SetFilter step.
//! - Only a filter a measured writer left on Rec reads as the number: the open's end, an action body that ended without a
//!   subscriber or a page extension trigger around it, a TestPage SetFilter step the cells measured. The reading keeps the
//!   filters it saw then (`held`) and the write counter of Rec (`Record::filter_generation`, bumped by every write of a
//!   filter). A read serves `held` only while Rec's counter is the one recorded, and the check at an action's start puts the
//!   page back to `Main` for good when it is not: any other writer (a table trigger, a subscriber, a field or row trigger,
//!   `CopyFilter` into Rec, `SetRecFilter`, a RecordRef) bumped it, so an identical rewrite is told apart too. An OnInit that
//!   wrote Rec's filters keeps `Main` (`init_wrote_filters`).
//! - A filter the test set with `TestFilter.SetFilter`, a single value on a field without a filter, reads as
//!   `Record.GetFilter` (`Yes`, `Order`, the caption `Beta`) until the page reads its view again: at a SetFilter that replaces a
//!   field's filter, or a fresh `<>` on a Boolean or Enum field. Then every filter reads as above (assumption
//!   testfilter-test-set-filter-reread).
//! - The one exception outside this state: a Card an action filter landed on another row reads the number after its first
//!   Boolean SetFilter of `0` or `1`, in a GetFilter that follows it with only a control's Value and GetFilter between, as the cells'
//!   helper does (HandedFilterCardLanding.al :543, :1264, :1427, :1580, and :2231 for a repeated GetFilter of the field, which stays served; an action, a move, SetValue, `Value(x)` (a write), an As* reader, a SetFilter, SetCurrentKey,
//!   Ascending or Close ends it). It needs the field of the Flag-view landing's filter (`PageState::card_landed_flag_field`), which the
//!   next action, close, reopen, the first SetFilter and every call before it that is not one of the cells' reads end. `Session::card_landed_flag_number_read`,
//!   assumption card-action-filtered-row-lands; every other read there is main's.
//!
//! The state is `PageState::filter_reading`: [`FilterReading::Main`] (main's text) at the open's start and at the close; the
//! open's end (`Session::filter_reading_opened`) moves a measured route to `PageSources`; the test's SetFilter
//! (`Session::filter_reading_test_set`) moves it to `TestSet` while every step is a measured one; anything else goes back
//! to `Main` until the page closes. Entry points: `filter_reading_opened` (page_open.rs), `filter_reading_text`,
//! `filter_reading_bool_text`, `filter_reading_option_text` and `filter_reading_test_set` (filter.rs),
//! `filter_reading_action_started`, `filter_reading_action_ended` and `FilterReading::action_ran` (action_body.rs). `HFS` is HandedFilterSources.al, `HPF` HandedFilterPageFacts.al.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::page_op::PageMethod;
use al_data::TableDef;

/// How the TestPage reads the filters of its page (module header).
#[derive(Debug, Clone, Default)]
pub enum FilterReading {
    /// Not a measured route or step: every read keeps main's text.
    #[default]
    Main,
    /// The page's filters came from the record it got, OnOpenPage or an action. `test_set`: a TestPage SetFilter may follow
    /// (a start the step cells measured). `handed`: the filters of groups 2 to 4 the handed record carried. `held`: the
    /// filters Rec held at the open's end or after the last action body (module header).
    PageSources {
        test_set: bool,
        handed: Vec<FieldFilter>,
        held: Vec<FieldFilter>,
        generation: u32,
    },
    /// The test set filters since; `rec_text`: the single values it set on a field without a filter, which read as
    /// `Record.GetFilter` until the next re-read. `held`: the filters of `PageSources` with the test's steps applied.
    TestSet {
        rec_text: Vec<(usize, FilterExpr)>,
        held: Vec<FieldFilter>,
        generation: u32,
    },
}

/// One `TestFilter.SetFilter` the test made, as `filter_reading_test_set` takes it.
pub(super) enum TestSetStep<'a> {
    /// An empty text took the field's filter off.
    Clear,
    /// `expr` is the field's group-0 filter now; `replaced`: the field had one before.
    Set { replaced: bool, expr: &'a FilterExpr },
}

/// What a `TestFilter.SetFilter` on an Option field with an OptionCaption does (`filter_reading_option_text`).
pub(super) enum OptionText {
    /// The text names a member by its name, not its caption: nothing applies, no error (HPF:2785 `Second`).
    NotApplied,
    /// The filter the text names by captions or the index.
    Filter(FilterExpr),
}

impl FilterReading {
    /// Page code the cells do not run ran on the page (a field trigger, a row trigger, an action's subscriber or extension
    /// trigger): it may have written a filter of its own, so the page keeps main's text from here on.
    pub(super) fn foreign_code(&mut self) {
        *self = FilterReading::Main;
    }

    /// An action ran on the page (HFS:1423, :1562, :1644): after a TestPage SetFilter that is not measured, and no SetFilter
    /// after it is.
    pub(super) fn action_ran(&mut self) {
        *self = match std::mem::take(self) {
            FilterReading::PageSources {
                handed,
                held,
                generation,
                ..
            } => FilterReading::PageSources {
                test_set: false,
                handed,
                held,
                generation,
            },
            _ => FilterReading::Main,
        };
    }
}

/// The filters of `rec` a writer with a reading cell put there (`records/filter_writer.rs`).
fn measured_filters(rec: &Rec) -> Vec<FieldFilter> {
    let r = rec.borrow();
    r.filters
        .iter()
        .filter(|f| !r.filters.has_unread_writer(f))
        .cloned()
        .collect()
}

/// The number of a Boolean, Option or Enum value.
fn number(v: &Value) -> Option<i64> {
    match v {
        Value::Boolean(b) => Some(i64::from(*b)),
        Value::Option(i, _) => Some(i64::from(*i)),
        Value::Enum(_, o) => Some(i64::from(*o)),
        _ => None,
    }
}

/// The number text of one token: `1`, `0..1`, `<>10` (HFS:988-:1311, HPF:1179, :2736).
pub(super) fn number_text(expr: &FilterExpr) -> Option<String> {
    match expr {
        FilterExpr::Eq(v) => number(v).map(|n| n.to_string()),
        FilterExpr::Range(Some(a), Some(b)) => match (number(a)?, number(b)?) {
            (x, y) if x == y => Some(x.to_string()),
            (x, y) => Some(format!("{x}..{y}")),
        },
        FilterExpr::Ne(v) => number(v).map(|n| format!("<>{n}")),
        _ => None,
    }
}

/// The field classes of the probes' tables (HFS:39-:73, HPF:52-:78).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Kind {
    Boolean,
    Option,
    Enum,
    Integer,
    Decimal,
    Code,
    Text,
    Other,
}

impl Session {
    /// The class of field `pos` of `table`; an Option with OptionCaptionML, an Enum with captions and a field the table does
    /// not store are `Other`.
    fn reading_kind(&self, table: &TableDef, pos: usize) -> Kind {
        let field = &table.fields[pos];
        if !field.stored {
            return Kind::Other;
        }
        match &field.ty {
            RtType::Option(_) if self.field_property(table, pos, "OptionCaptionML").is_none() => Kind::Option,
            RtType::Boolean => Kind::Boolean,
            RtType::Enum(id) => {
                let o = &self.engine.program.objects[*id as usize];
                if o.enum_captions.is_empty() && o.enum_captions_ml.is_empty() {
                    Kind::Enum
                } else {
                    Kind::Other
                }
            }
            RtType::Integer => Kind::Integer,
            RtType::Decimal => Kind::Decimal,
            RtType::Code(_) => Kind::Code,
            RtType::Text(_) => Kind::Text,
            _ => Kind::Other,
        }
    }

    /// The open of page `st` ended (after OnOpenPage and its event); `record`, the record AL code handed to it.
    pub(super) fn filter_reading_opened(&mut self, st: &St, record: Option<&Rec>) {
        let reading = match self.filter_reading_at_open(st, record) {
            _ if st.borrow().init_wrote_filters => FilterReading::Main,
            FilterReading::PageSources { .. } if self.handed_stored_rows_missing(st, record) => FilterReading::Main,
            reading => reading,
        };
        st.borrow_mut().filter_reading = reading;
    }

    /// The body of an action ended with no subscriber or extension trigger around it (any action that ran without an error):
    /// the filters Rec holds now are the ones the action left (HFS:1423, :1562, :1644), and a reading serves them.
    pub(super) fn filter_reading_action_ended(&self, st: &St) {
        let Some(generation) = self.rec_generation(st) else {
            return;
        };
        let now = measured_filters(&self.page_rec(st));
        if let FilterReading::PageSources {
            held, generation: g, ..
        } = &mut st.borrow_mut().filter_reading
        {
            *held = now;
            *g = generation;
        }
    }

    /// The write counter of Rec (`Record::filter_generation`), `None` for a page without a source or not open.
    fn rec_generation(&self, st: &St) -> Option<u32> {
        (self.has_source(st) && st.borrow().instance.is_some())
            .then(|| self.page_rec(st).borrow().filter_generation.get())
    }

    /// An action is about to run: when any writer but a measured one wrote Rec's filters since the last measured point (a table
    /// trigger, a subscriber, a page trigger, CopyFilter into Rec, a RecordRef), the page keeps main's text from here on.
    pub(super) fn filter_reading_action_started(&self, st: &St) {
        let current = self.rec_generation(st);
        let mut s = st.borrow_mut();
        let stale = match &s.filter_reading {
            FilterReading::PageSources { generation, .. } | FilterReading::TestSet { generation, .. } => {
                current != Some(*generation)
            }
            FilterReading::Main => false,
        };
        if stale {
            s.filter_reading = FilterReading::Main;
        }
    }

    /// A temporary page handed a database record by `Page.Run(Id, Rec)` under Trap or `Page.RunModal(Id, Rec)`, while its
    /// own temporary table is empty and the view of the record has stored rows: BC shows those stored rows
    /// (HPF:2373 PT_Reads `ft` `rows=2,4,`), the runner the page's empty table, so the page reads as main reads it. A
    /// SetTableView hands only the view, and the page keeps its own table.
    fn handed_stored_rows_missing(&mut self, st: &St, record: Option<&Rec>) -> bool {
        let Some(record) = record else {
            return false;
        };
        let handed = {
            let s = st.borrow();
            s.trapped_static_run_with_record() || s.static_run_modal_with_record()
        };
        let temporary_page = self.page_rec(st).borrow().temporary;
        let database_record = !record.borrow().temporary;
        handed
            && temporary_page
            && database_record
            && self.page_table_has_rows(st) == Some(false)
            && self.view_has_rows(record)
    }

    fn filter_reading_at_open(&self, st: &St, record: Option<&Rec>) -> FilterReading {
        use super::page_run_close::PageRunCall::{StaticWithRecord, StaticWithoutRecord, VariableAfterSetTableView};
        // A List or a Card with a source table at the top level (HFS:75-:395, HPF:113-:933); a part is not measured.
        let object = st.borrow().object as usize;
        let page_type = &self.engine.object_facts[object].page_type;
        let list = *page_type == Some(al_ir::PageType::List);
        let typed = list || *page_type == Some(al_ir::PageType::Card);
        if !typed || !self.has_source(st) || st.borrow().host.is_some() {
            return FilterReading::Main;
        }
        let (route, handed_run, fresh) = {
            let s = st.borrow();
            let not_lookup = !s.lookup && s.lookup_kind == LookupKind::None && !s.lookup_page_from_table;
            // Trap with Page.Run(Id, Rec), Page.Run(Id), a Page variable's SetTableView and Run (HFS:920-:973, :1330-:1368;
            // HPF:1179, :2527 from a Card action through a table procedure).
            let trapped = s.caught_by_trap
                && !s.modal
                && matches!(
                    s.trapped_run,
                    Some(StaticWithRecord | StaticWithoutRecord | VariableAfterSetTableView)
                );
            // The test's OpenView, OpenEdit and OpenNew (HFS:1345-:1368, :1423; HPF:2604, :2653).
            let test_open = s.opened_by_test && !s.modal;
            // Page.RunModal(Id, Rec) as a statement, under a ModalPageHandler (TempListOffPageBooleanFilter.al:744, HPF:2584), and
            // a Page variable's SetTableView, once, and RunModal (HPF:2568; `set_table_view_then`).
            let modal = s.static_run_modal_with_record()
                || (s.modal
                    && !s.caught_by_trap
                    && s.modal_run == ModalRun::Variable
                    && super::page_run_close::PageRunCall::set_table_view_then(&s.code_calls, PageMethod::RunModal));
            let handed_run = s.trapped_static_run_with_record();
            // The starts of the step cells without a handed record: Page.Run(Id) under Trap with what the page's own view,
            // OnOpenPage and its subscriber set (the `fresh` cells of every *_Reads test of HPF), OpenView (HFS:1757, :1876-:1986)
            // and OpenNew (HPF:2604, :2653).
            let fresh = (s.caught_by_trap && !s.modal && s.trapped_run == Some(StaticWithoutRecord))
                || (test_open && matches!(s.mode, PageMode::View | PageMode::New));
            (not_lookup && (trapped || test_open || modal), handed_run, fresh)
        };
        if !route {
            return FilterReading::Main;
        }
        let rec = self.page_rec(st);
        let now = rec.borrow().filters.to_vec();
        let held = measured_filters(&rec);
        let handed: Vec<FieldFilter> = match record.filter(|_| handed_run) {
            Some(r) => r
                .borrow()
                .filters
                .iter()
                .filter(|f| (2..=4).contains(&f.group))
                .cloned()
                .collect(),
            None => Vec::new(),
        };
        let Ok(table) = self.table(&rec) else {
            return FilterReading::Main;
        };
        // A TestPage SetFilter after a handed record is measured on a List over a stored table handed a SetRange on a Boolean
        // or an Integer field (TempListOffPageBooleanFilter.al:709; HFS:1675, :1791, :1824, :1986).
        let handed_start = handed_run
            && list
            && !rec.borrow().temporary
            && record.is_some_and(|r| crate::records::same_filters(&r.borrow().filters, &now))
            && now.iter().all(|f| {
                f.group == 0
                    && matches!(
                        (self.reading_kind(&table, f.field), &f.expr),
                        (Kind::Boolean | Kind::Integer, FilterExpr::Range(Some(_), Some(_)))
                    )
            });
        FilterReading::PageSources {
            test_set: (fresh || handed_start) && held.len() == now.len(),
            handed,
            held,
            generation: self.rec_generation(st).unwrap_or(0),
        }
    }

    /// A request page's open ended (after OnOpenPage): keeps the group-0 filters each data item's record holds from
    /// a writer with a reading cell (`measured_filters`), the ones `request_filter_number_text` may read as numbers.
    pub(super) fn request_reading_opened(&mut self, st: &St) {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let mut held = Vec::new();
        for (idx, _) in page
            .controls
            .iter()
            .enumerate()
            .filter(|(_, c)| matches!(c.kind, ir::ControlKind::DataItem))
        {
            let Ok(rec) = self.request_item_record(st, idx) else {
                continue;
            };
            held.extend(
                measured_filters(&rec)
                    .into_iter()
                    .filter(|f| f.group == 0)
                    .map(|f| (idx, f)),
            );
        }
        st.borrow_mut().request_opened_filters = held;
    }

    /// `TestRequestPage.<data item>.GetFilter` of a Boolean, Option or Enum filter the item's record had when the page
    /// opened (OnOpenPage, SetTableView), one value or `a..b`: the number (corpus PR 2443, RptFilters.al, not yet pinned:
    /// assumption request-page-filter-number). `None` for main's text: a filter written since, an Option with a caption.
    pub(super) fn request_filter_number_text(
        &self,
        st: &St,
        idx: usize,
        table: &TableDef,
        first: &FieldFilter,
    ) -> Option<String> {
        let measured = match self.reading_kind(table, first.field) {
            Kind::Boolean | Kind::Enum => true,
            Kind::Option => self.field_property(table, first.field, "OptionCaption").is_none(),
            _ => false,
        };
        let opened = st
            .borrow()
            .request_opened_filters
            .iter()
            .any(|(i, f)| *i == idx && f.identical(first));
        if !measured || !opened || !matches!(first.expr, FilterExpr::Eq(_) | FilterExpr::Range(Some(_), Some(_))) {
            return None;
        }
        let text = number_text(&first.expr)?;
        assume(Assumption::RequestPageFilterNumber);
        Some(text)
    }

    /// The number text `TestFilter.GetFilter` reads for `first`, the first filter on its field, or `None` for main's text.
    pub(super) fn filter_reading_text(&self, st: &St, table: &TableDef, first: &FieldFilter) -> Option<String> {
        if !st.borrow().still_as_opened() {
            return None;
        }
        let kind = self.reading_kind(table, first.field);
        let current = self.rec_generation(st);
        let s = st.borrow();
        match &s.filter_reading {
            FilterReading::Main => None,
            // Rec's filters were written by someone since a measured writer put them there.
            FilterReading::PageSources { generation, .. } | FilterReading::TestSet { generation, .. }
                if current != Some(*generation) =>
            {
                None
            }
            FilterReading::PageSources { handed, held, .. } => {
                let source = held.iter().any(|h| h.identical(first))
                    && (first.group == 0
                        || handed.iter().any(|h| {
                            h.field == first.field && h.group == first.group && h.expr.identical(&first.expr)
                        }));
                // Boolean and Option: every one-token form, a temporary source too (HFS:988-:1311, :2031, the Handed_* tests;
                // HPF:1179, :2373 `<>1` and `0..1`, :2736 `%1`, the name, the index, the caption). An Enum reads as main
                // reads it there (filter_enum.rs gives the same numbers).
                let text = (source && matches!(kind, Kind::Boolean | Kind::Option))
                    .then(|| number_text(&first.expr))
                    .flatten()?;
                assume(Assumption::TestFilterViewFilterNumber);
                Some(text)
            }
            FilterReading::TestSet { rec_text, held, .. } => {
                if !matches!(kind, Kind::Boolean | Kind::Option | Kind::Enum)
                    || first.group != 0
                    || !held.iter().any(|h| h.identical(first))
                {
                    return None;
                }
                assume(Assumption::TestFilterTestSetFilterReread);
                let as_record = rec_text
                    .iter()
                    .any(|(f, e)| *f == first.field && e.identical(&first.expr));
                let number = (!as_record).then(|| number_text(&first.expr)).flatten();
                // What reads as Record.GetFilter shows an OptionCaption's captions (HPF:2784 `Beta`, :2787 `Alpha|Beta`).
                number.or_else(|| {
                    self.measured_option_captions(table, first.field).and_then(|_| {
                        self.filter_text(&self.with_option_captions(table, first.field, &first.expr))
                            .ok()
                    })
                })
            }
        }
    }

    /// Whether the TestPage SetFilter of `text` on Boolean field `pos` applies, in a state that serves the steps: `Some(true)`
    /// BC does not apply it (`yes` on a field without a filter, HFS:1701); `None` the text is not measured, and the page keeps
    /// main's reads from now on; `Some(false)` otherwise.
    pub(super) fn filter_reading_bool_text(&self, st: &St, rec: &Rec, pos: usize, text: &str) -> Option<bool> {
        if !self.serves_steps(st) {
            return Some(false);
        }
        // HFS:1701 measures `yes` on a field with no filter in any group: a filter in another group (a handed group 2 to 4
        // filter) is not that cell, and takes the last arm (main's reads).
        let has_filter = rec.borrow().filters.iter().any(|f| f.field == pos);
        // HFS:1701, :1728, :1757-:1986, :1260-:1311 (the texts `Format` writes in an English session).
        match text {
            "yes" if !has_filter => {
                assume(Assumption::TestFilterTestSetFilterReread);
                Some(true)
            }
            "Yes" | "No" | "1" | "0" | "Yes|No" | "No|Yes" | "<>No" | "No..Yes" | "" | "true" | "TRUE" | "false"
            | "=1" => Some(false),
            _ => {
                st.borrow_mut().filter_reading = FilterReading::Main;
                None
            }
        }
    }

    /// The TestPage SetFilter of `text` on Option field `pos` with an OptionCaption, in a state that serves the steps, under
    /// GlobalLanguage 1033: a caption, the index, `a|b`, `<>a` and `a..b` of captions name the members by their captions; the
    /// name of a member applies nothing (HPF:2774-:2789). `None`: every other field, state and text parses as main parses it.
    pub(super) fn filter_reading_option_text(
        &self,
        st: &St,
        table: &TableDef,
        pos: usize,
        text: &str,
    ) -> Option<OptionText> {
        let RtType::Option(names) = &table.fields[pos].ty else {
            return None;
        };
        if !self.serves_steps(st) {
            return None;
        }
        // Every text the cells below do not measure keeps main's text until the page closes, with and without an OptionCaption.
        let unmeasured = || {
            st.borrow_mut().filter_reading = FilterReading::Main;
            None
        };
        let has = |property: &str| self.field_property(table, pos, property).is_some();
        if al_builtins::filter::filter_language() != 1033 || has("OptionCaptionML") {
            return unmeasured();
        }
        if !has("OptionCaption") {
            // A field without captions, two members: exactly the spellings the cells sent: `0..1` (HFS:1277) and `<>0`
            // (HFS:1294) of the matrix, a bare member name (HFS:1932) and two member names joined by `|` (HFS:1955). Every
            // other spelling (`<>Name`, `Name..Name`, `0..Name`, an index, another member count) keeps main's text.
            let name = |t: &str| !t.is_empty() && names.iter().any(|n| n == t);
            let named_or = text.split_once('|').is_some_and(|(a, b)| name(a) && name(b));
            let measured = names.len() == 2 && (text == "0..1" || text == "<>0" || name(text) || named_or);
            return if measured { None } else { unmeasured() };
        }
        let Some((captions, false)) = self.measured_option_captions(table, pos) else {
            return unmeasured();
        };
        let caption = |t: &str| captions.iter().any(|c| c == t);
        let index =
            |t: &str| t.parse::<usize>().is_ok_and(|i| i < names.len()) && t.bytes().all(|b| b.is_ascii_digit());
        if names.iter().any(|n| n == text) && !caption(text) {
            assume(Assumption::TestFilterTestSetFilterReread);
            return Some(OptionText::NotApplied);
        }
        let measured = caption(text)
            || index(text)
            || text.strip_prefix("<>").is_some_and(caption)
            || text.split_once('|').is_some_and(|(a, b)| caption(a) && caption(b))
            || text.split_once("..").is_some_and(|(a, b)| caption(a) && caption(b));
        if !measured {
            return unmeasured();
        }
        let ty = table.fields[pos].ty.clone();
        let (parsed, _) =
            al_builtins::filter_option_caption::with_captions(captions, || self.parse_filter_text(text, &ty));
        let expr = parsed.ok()?;
        assume(Assumption::TestFilterTestSetFilterReread);
        Some(OptionText::Filter(expr))
    }

    /// The page is in a state whose TestPage SetFilter steps the cells measure.
    fn serves_steps(&self, st: &St) -> bool {
        matches!(
            st.borrow().filter_reading,
            FilterReading::PageSources { test_set: true, .. } | FilterReading::TestSet { .. }
        )
    }

    /// The test's `TestFilter.SetFilter` on field `pos` took `step`: the next reading state (module header).
    pub(super) fn filter_reading_test_set(
        &self,
        st: &St,
        table: &TableDef,
        pos: usize,
        step: TestSetStep,
        generation_now: u32,
    ) {
        let kind = self.reading_kind(table, pos);
        let english = al_builtins::filter::filter_language() == 1033;
        let current = Some(generation_now);
        let mut s = st.borrow_mut();
        let (rec_text, mut held, generation) = match std::mem::take(&mut s.filter_reading) {
            FilterReading::PageSources {
                test_set: true,
                held,
                generation,
                ..
            } if english && current == Some(generation) => (Vec::new(), held, generation),
            FilterReading::TestSet {
                rec_text,
                held,
                generation,
            } if english && current == Some(generation) => (rec_text, held, generation),
            _ => return,
        };
        // The step's own filter on the field is now one the page holds.
        held.retain(|f| !(f.field == pos && f.group == 0));
        if let TestSetStep::Set { expr, .. } = &step {
            held.push(FieldFilter::new(pos, (*expr).clone(), 0));
        }
        s.filter_reading = match next_rec_text(rec_text, kind, pos, step) {
            Some(rec_text) => FilterReading::TestSet {
                rec_text,
                held,
                generation,
            },
            None => FilterReading::Main,
        };
    }
}

/// The single values that read as `Record.GetFilter` after `step` on field `pos` of class `kind`, or `None` for a step the
/// cells do not measure. A re-read empties the list; while it is empty, whether a step re-reads cannot be seen.
fn next_rec_text(
    mut rec_text: Vec<(usize, FilterExpr)>,
    kind: Kind,
    pos: usize,
    step: TestSetStep,
) -> Option<Vec<(usize, FilterExpr)>> {
    use Kind::*;
    let quiet = rec_text.is_empty();
    match step {
        // A clear re-reads nothing (HFS:1932 `Flag cleared`, :1955 `Id cleared`, :1757).
        TestSetStep::Clear => {
            rec_text.retain(|(f, _)| *f != pos);
            Some(rec_text)
        }
        // A replaced filter re-reads every filter (HFS:1932-:1954, :1757-:1849, :1986, TempListOffPageBooleanFilter.al:709;
        // HPF:1522 a filter the subscriber set, `fresh Shown <yes>` reads 1).
        TestSetStep::Set { replaced: true, .. } => {
            (quiet || matches!(kind, Boolean | Option | Enum | Integer | Text)).then(Vec::new)
        }
        TestSetStep::Set { replaced: false, expr } => match (kind, expr) {
            // A single value on a Boolean, Option or Enum field reads as Rec.GetFilter (HFS:1260, :1757, :1955, :1986;
            // HPF:1179, :2784).
            (Boolean | Option | Enum, FilterExpr::Eq(_)) => {
                rec_text.push((pos, expr.clone()));
                Some(rec_text)
            }
            // No re-read: a value on a Text or Code field (HFS:1757), an OR on a Boolean, Option or Enum field (HFS:1955,
            // HPF:2787), a range on an Integer or Decimal field (HFS:1757, :1955).
            (Text | Code, FilterExpr::Eq(_))
            | (Boolean | Option | Enum, FilterExpr::Or(_))
            | (Integer | Decimal, FilterExpr::Range(Some(_), Some(_))) => Some(rec_text),
            // A `<>` on a Boolean or Enum field re-reads every filter (HFS:1955, :1986).
            (Boolean | Enum, FilterExpr::Ne(_)) => Some(Vec::new()),
            // Nothing to re-read: the step's own reading is the matrix's (HFS:1260-:1311, HPF:2788, :2789).
            _ if quiet && kind != Other => Some(Vec::new()),
            _ => None,
        },
    }
}
