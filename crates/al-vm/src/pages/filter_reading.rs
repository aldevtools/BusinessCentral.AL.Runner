//! What `TestFilter.GetFilter` reads of a filter on a Boolean, Option or Enum field: the stored number, or the text
//! `Record.GetFilter` writes. One rule for every page, route, source and record method; corpus PR 2568 measures it as one matrix
//! ("LT SQZ Trap Tests", "LT SQZ Page Handler Tests", "LT SQZ Modal Tests", "LT SQZ Entry Card Tests", tests `SQZ_*`), corpus
//! PR 2058 the page facts and the texts (HandedFilterSources.al, HandedFilterPageFacts.al); neither is in the pinned corpus yet.
//! - The page reads its filters from Rec at the open's end and at the end of an action body. A filter it read shows the
//!   number: `1`, `0..1`, `<>1`; `a|b` as `0|1` in filter groups 2 to 4 and as names or captions in group 0
//!   (`filter_number_text`; assumption testfilter-view-filter-number).
//! - A single value the test sets with `TestFilter.SetFilter` on a field without a filter shows as `Record.GetFilter` writes it
//!   (`Yes`, `Order`, the caption `Beta`) until the page reads its filters again: at a SetFilter that replaces a filter, a
//!   fresh `<>` on a Boolean or Enum field, or an action that left other filters than it found (`next_rec_text`,
//!   `filter_reading_action_ended`; assumption testfilter-test-set-filter-reread).
//! - Which record method wrote the filter, and on which route the page runs, decide nothing (`SQZ_*_handed_*`). A filter group 2
//!   to 4 is served only for a filter the handed record holds (`served_filters`).
//! - `held` is what the page read last, and `generation` Rec's write counter then (`Record::filter_generation`): a write by
//!   any other code (a table trigger, a subscriber, a field or row trigger) makes the counter differ, and the read keeps main's
//!   text. Main's text also stays after a filter OnInit wrote without a handed record (`page_oninit`), after an action with a
//!   subscriber or an extension trigger (`foreign_code`) and on a Card an action left without a row
//!   (`filter_reading_card_without_a_row`).
//!
//! A read runs under its assumption only where it differs from what the plain read gives (`plain_filter_text`, filter.rs).
//!
//! The state is `PageState::filter_reading`: [`FilterReading::Main`] (main's text) at the open's start and at the close; the
//! open's end (`Session::filter_reading_opened`) moves a measured route to `PageSources`; the test's SetFilter
//! (`Session::filter_reading_test_set`) moves it to `TestSet` while every step is a measured one; anything else goes back
//! to `Main` until the page closes. Where the rule has no reading for an Enum field, the test's filter on it starts a `TestSet`
//! of its own (`enum_only`, `Session::enum_start`; corpus PR 2713 `G3_*`, `G5_*`). Entry points: `filter_reading_opened`
//! (page_open.rs), `filter_reading_text`, `filter_reading_bool_text`, `filter_reading_option_text` and `filter_reading_test_set`
//! (filter.rs), `filter_reading_action_started`, `filter_reading_action_ended` and `filter_reading_card_without_a_row`
//! (action_body.rs).
//! `HFS` is HandedFilterSources.al, `HPF` HandedFilterPageFacts.al.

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
    /// The page's filters came from the record it got, OnOpenPage or an action. `held`: the filters of Rec that read by the
    /// rule (`served_filters`) at the open's end or after the last action body.
    PageSources { held: Vec<FieldFilter>, generation: u32 },
    /// The test set filters since; `rec_text`: the single values it set on a field without a filter, which read as
    /// `Record.GetFilter` until the next re-read. `held`: the filters of `PageSources` with the test's
    /// steps and the later actions applied. `under`: the assumption these reads run under (`reads_under`).
    /// `enum_only`: the steps started at a filter on an Enum field (`Session::enum_start`), and only the single values in
    /// `held` that were read again are served.
    TestSet {
        rec_text: Vec<(usize, FilterExpr)>,
        held: Vec<FieldFilter>,
        generation: u32,
        under: Assumption,
        enum_only: bool,
    },
}

/// `rec_text`, `held`, `generation` and `enum_only` of a [`FilterReading::TestSet`].
type Steps = (Vec<(usize, FilterExpr)>, Vec<FieldFilter>, u32, bool);

/// One `TestFilter.SetFilter` the test made, as `filter_reading_test_set` takes it.
pub(super) enum TestSetStep<'a> {
    /// An empty text took the field's filter off.
    Clear,
    /// `text` made `expr` the field's group-0 filter; `replaced`: the field had one before.
    Set {
        replaced: bool,
        text: &'a str,
        expr: &'a FilterExpr,
    },
}

/// What a page's filters were when an action started (`filter_reading_action_started`).
#[derive(Default)]
pub(super) struct ActionStart {
    /// Rec's filters; none on a page that keeps main's text.
    filters: Vec<FieldFilter>,
    /// A Card whose filters left it a row.
    card_with_a_row: bool,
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
}

/// The filters of Rec that read by the rule: all of filter group 0, and those of groups 2 to 4 that `handed` holds, the
/// filters of the record AL code handed to the page (corpus-pr2568:"LT SQZ Trap Tests" SQZ_*_group2_* to SQZ_*_group4_*).
fn served_filters(now: &[FieldFilter], handed: &[FieldFilter]) -> Vec<FieldFilter> {
    now.iter()
        .filter(|f| f.group == 0 || (2..=4).contains(&f.group) && handed.iter().any(|h| h.identical(f)))
        .cloned()
        .collect()
}

/// The same filters, whatever their order.
fn identical_filters(a: &[FieldFilter], b: &[FieldFilter]) -> bool {
    a.len() == b.len() && a.iter().all(|f| b.iter().any(|g| f.identical(g)))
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
fn number_text(expr: &FilterExpr) -> Option<String> {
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

/// The number text of a page's filter: a token as `number_text` reads it, and in filter groups 2 to 4 `a|b` too (`0|1`;
/// corpus-pr2568:"LT SQZ Trap Tests"/SQZ_trap_group2_forms to SQZ_trap_group4_forms, the same on the other two routes). In
/// group 0 `a|b` is `None`: it reads as names or captions (SQZ_trap_handed_flag_range `OR:No|Yes`).
fn filter_number_text(f: &FieldFilter) -> Option<String> {
    match &f.expr {
        FilterExpr::Or(of) if f.group != 0 && of.iter().all(|e| matches!(e, FilterExpr::Eq(_))) => {
            let tokens: Option<Vec<String>> = of.iter().map(number_text).collect();
            tokens.map(|t| t.join("|"))
        }
        expr => number_text(expr),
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
            reading => reading,
        };
        st.borrow_mut().filter_reading = reading;
    }

    /// The body of an action ended with no subscriber or extension trigger around it (any action that ran without an error):
    /// the filters Rec holds now are the ones the action left (HFS:1423, :1562, :1644), and a reading serves them. `before`:
    /// `filter_reading_action_started` at the action's start. After TestPage SetFilter steps the page reads
    /// its filters again when the action changed them, and does not when it wrote the identical ones
    /// (corpus-pr2568:"LT SQZ Trap Tests"/SQZ_trap_step_action and the same cell of the other two routes).
    pub(super) fn filter_reading_action_ended(&self, st: &St, before: &ActionStart) {
        let Some(generation_now) = self.rec_generation(st) else {
            return;
        };
        let now = self.page_rec(st).borrow().filters.to_vec();
        let mut s = st.borrow_mut();
        let (held, generation) = match &mut s.filter_reading {
            FilterReading::Main => return,
            FilterReading::PageSources { held, generation } => (held, generation),
            FilterReading::TestSet {
                rec_text,
                held,
                generation,
                under,
                ..
            } => {
                if !identical_filters(&before.filters, &now) {
                    rec_text.clear();
                }
                *under = Assumption::TestFilterTestSetFilterReread;
                (held, generation)
            }
        };
        *held = served_filters(&now, held);
        *generation = generation_now;
    }

    /// The action filtered a Card that had a row down to no row: BC closes the page there and every later call raises "The TestPage is not
    /// open." (corpus-pr2568:"LT SQZ Entry Card Tests"/SQZ_entry_landed_three_action_open_set_0). Which Card actions close the page
    /// is another rule, which the runner has only for the measured landings (`card_action_landing.rs`, al-runner issue 11858):
    /// on a Card it leaves open, the reads after BC's close keep main's text. A Card without a row before the action, as one the
    /// test filtered to none, stays open and reads on (corpus-pr2568:"LT SQZ Trap Tests"/SQZ_trap_card_step_action). `before`: as in
    /// `filter_reading_action_ended`.
    pub(super) fn filter_reading_card_without_a_row(&mut self, st: &St, before: &ActionStart) {
        if !before.card_with_a_row
            || matches!(st.borrow().filter_reading, FilterReading::Main)
            || self.rec_generation(st).is_none()
        {
            return;
        }
        let same = identical_filters(&before.filters, &self.page_rec(st).borrow().filters);
        if !same && !self.page_view_has_rows(st) {
            st.borrow_mut().filter_reading = FilterReading::Main;
        }
    }

    /// The write counter of Rec (`Record::filter_generation`), `None` for a page without a source or not open.
    fn rec_generation(&self, st: &St) -> Option<u32> {
        (self.has_source(st) && st.borrow().instance.is_some())
            .then(|| self.page_rec(st).borrow().filter_generation.get())
    }

    /// An action is about to run: when Rec's filters were written outside the open, an action body and a `SetFilter` step since
    /// the last measured point (by a table or page trigger, a subscriber), the page keeps main's text from here on.
    /// Returns what `filter_reading_action_ended` and `filter_reading_card_without_a_row` compare with; empty on a page that
    /// keeps main's text.
    pub(super) fn filter_reading_action_started(&mut self, st: &St) -> ActionStart {
        let current = self.rec_generation(st);
        let mut s = st.borrow_mut();
        let stale = match &s.filter_reading {
            // No cell runs an action on a state the Enum start made: main's text from here on.
            FilterReading::TestSet { enum_only: true, .. } => true,
            FilterReading::PageSources { generation, .. } | FilterReading::TestSet { generation, .. } => {
                current != Some(*generation)
            }
            FilterReading::Main => false,
        };
        if stale {
            s.filter_reading = FilterReading::Main;
        }
        let main = matches!(s.filter_reading, FilterReading::Main);
        drop(s);
        if main {
            return ActionStart::default();
        }
        let object = st.borrow().object as usize;
        let card = matches!(self.engine.object_facts[object].page_type, Some(al_ir::PageType::Card));
        ActionStart {
            filters: self.page_rec(st).borrow().filters.to_vec(),
            card_with_a_row: card && self.page_view_has_rows(st),
        }
    }

    /// How the page opened, for the rule: by AL code's `Page.Run(Id, Rec)`, `Page.Run(Id)` or a Page variable's one
    /// SetTableView and Run, caught by Trap or answered by a PageHandler; by the same three forms of RunModal, called as a
    /// statement, under a ModalPageHandler; by the test's OpenEdit, OpenView or OpenNew. Who takes the page decides nothing
    /// (corpus-pr2568:"LT SQZ Trap Tests", "LT SQZ Page Handler Tests", "LT SQZ Modal Tests": the same value on the three
    /// routes in every cell).
    fn rule_route(s: &PageState) -> bool {
        use super::page_run_close::PageRunCall::{self, *};
        if s.lookup || s.lookup_kind != LookupKind::None || s.lookup_page_from_table {
            return false;
        }
        if s.modal {
            return s.static_run_modal_with_record()
                || s.static_modal_without_record()
                || (!s.caught_by_trap
                    && s.modal_run == ModalRun::Variable
                    && PageRunCall::set_table_view_then(&s.code_calls, PageMethod::RunModal));
        }
        let run = match s.caught_by_trap {
            true => s.trapped_run,
            false => s.page_run.as_ref().map(|r| r.call()),
        };
        s.opened_by_test
            || matches!(
                run,
                Some(StaticWithRecord | StaticWithoutRecord | VariableAfterSetTableView)
            )
    }

    fn filter_reading_at_open(&self, st: &St, record: Option<&Rec>) -> FilterReading {
        // A List or a Card with a source table at the top level (HFS:75-:395, HPF:113-:933); a part is not measured.
        let object = st.borrow().object as usize;
        let page_type = &self.engine.object_facts[object].page_type;
        let typed = matches!(page_type, Some(al_ir::PageType::List | al_ir::PageType::Card));
        if !typed || !self.has_source(st) || st.borrow().host.is_some() || !Self::rule_route(&st.borrow()) {
            return FilterReading::Main;
        }
        // The record of a static run: a Page variable's SetTableView has no cell with a filter group 2 to 4.
        let handed_run = {
            let s = st.borrow();
            s.trapped_static_run_with_record() || s.handled_static_run_with_record() || s.static_run_modal_with_record()
        };
        let handed = match record {
            Some(r) if handed_run => r.borrow().filters.to_vec(),
            _ => Vec::new(),
        };
        FilterReading::PageSources {
            held: served_filters(&self.page_rec(st).borrow().filters, &handed),
            generation: self.rec_generation(st).unwrap_or(0),
        }
    }

    /// What `TestFilter.GetFilter` reads for `first`, the first filter on its field, and the assumption it runs under where it
    /// differs from main's text (`TestFilter.GetFilter`, filter.rs); `None` for main's text.
    pub(super) fn filter_reading_text(
        &self,
        st: &St,
        table: &TableDef,
        first: &FieldFilter,
    ) -> Option<(String, Assumption)> {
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
            FilterReading::PageSources { held, .. } => {
                if !held.iter().any(|h| h.identical(first)) {
                    return None;
                }
                // Boolean and Option: every one-token form, a temporary source too (HFS:988-:1311, :2031, the Handed_* tests;
                // HPF:1179, :2373 `<>1` and `0..1`, :2736 `%1`, the name, the index, the caption). An Enum's range and `<>`
                // read as the number on every page (`filter.rs`); its single value does here (SQZ_*_handed_enm_*).
                let text = match kind {
                    Kind::Boolean => filter_number_text(first),
                    // `a|b` in group 0 on an Option with an OptionCaption reads as the captions (SQZ_*_handed_kind_* `OR:Alpha|Beta`).
                    Kind::Option => filter_number_text(first).or_else(|| match &first.expr {
                        FilterExpr::Or(of) if of.iter().all(|e| matches!(e, FilterExpr::Eq(_))) => {
                            self.caption_text(table, first)
                        }
                        _ => None,
                    }),
                    // In groups 2 to 4 every form does (SQZ_*_group2_forms to SQZ_*_group4_forms `ENM-OR:0|1`).
                    Kind::Enum if first.group != 0 || matches!(first.expr, FilterExpr::Eq(_)) => {
                        filter_number_text(first)
                    }
                    _ => None,
                }?;
                Some((text, Assumption::TestFilterViewFilterNumber))
            }
            FilterReading::TestSet {
                rec_text,
                held,
                under,
                enum_only,
                ..
            } => {
                let served = match enum_only {
                    true => matches!(first.expr, FilterExpr::Eq(_)),
                    false => matches!(kind, Kind::Boolean | Kind::Option | Kind::Enum),
                };
                if !served || !held.iter().any(|h| h.identical(first)) {
                    return None;
                }
                let as_record = first.group == 0
                    && rec_text
                        .iter()
                        .any(|(f, e)| *f == first.field && e.identical(&first.expr));
                let number = (!as_record).then(|| filter_number_text(first)).flatten();
                // What reads as Record.GetFilter shows an OptionCaption's captions (HPF:2784 `Beta`, :2787 `Alpha|Beta`).
                let text = number.or_else(|| self.caption_text(table, first))?;
                Some((text, *under))
            }
        }
    }

    /// The text of `f` with the captions of its Option field; `None` for a field without a measured OptionCaption.
    fn caption_text(&self, table: &TableDef, f: &FieldFilter) -> Option<String> {
        self.measured_option_captions(table, f.field)?;
        self.filter_text(&self.with_option_captions(table, f.field, &f.expr))
            .ok()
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
            FilterReading::PageSources { .. } | FilterReading::TestSet { enum_only: false, .. }
        )
    }

    /// The test's `TestFilter.SetFilter` on field `pos` takes `step`: the next reading state (module header).
    pub(super) fn filter_reading_test_set(&self, st: &St, table: &TableDef, pos: usize, step: TestSetStep) {
        let kind = self.reading_kind(table, pos);
        let english = al_builtins::filter::filter_language() == 1033;
        let current = self.rec_generation(st);
        let enum_start = english && self.enum_start(st, table, pos, kind);
        let mut s = st.borrow_mut();
        let under = reads_under(&s, kind, &step);
        let served = match std::mem::take(&mut s.filter_reading) {
            FilterReading::PageSources { held, generation } if english && current == Some(generation) => {
                Some((Vec::new(), held, generation, false))
            }
            FilterReading::TestSet {
                rec_text,
                held,
                generation,
                enum_only,
                ..
            } if english && current == Some(generation) => Some((rec_text, held, generation, enum_only)),
            _ => None,
        };
        let next = |(rec_text, mut held, generation, enum_only): Steps| {
            // The step's own filter on the field is now one the page holds.
            held.retain(|f| !(f.field == pos && f.group == 0));
            if let (TestSetStep::Set { expr, .. }, true) = (&step, !enum_only || enum_start) {
                held.push(FieldFilter::new(pos, (*expr).clone(), 0));
            }
            let kind = if enum_only && enum_start { Kind::Enum } else { kind };
            next_rec_text(rec_text, kind, pos, &step).map(|rec_text| FilterReading::TestSet {
                rec_text,
                held,
                generation,
                under,
                enum_only,
            })
        };
        // The Enum start holds the step's filter alone: that one is known.
        let started = current
            .filter(|_| enum_start)
            .map(|generation| (Vec::new(), Vec::new(), generation, true));
        s.filter_reading = served
            .and_then(next)
            .or_else(|| started.and_then(next))
            .unwrap_or(FilterReading::Main);
    }

    /// Whether the test's filter on field `pos` of class `kind` starts a reading of its own: an Enum field of
    /// `enum_text_field` that the rule has no reading for, on a Worksheet or with captions (corpus PR 2713 `G5_WT`, `G5_LD`).
    fn enum_start(&self, st: &St, table: &TableDef, pos: usize, kind: Kind) -> bool {
        let object = st.borrow().object as usize;
        let worksheet = self.engine.object_facts[object].page_type == Some(al_ir::PageType::Worksheet);
        (worksheet || kind == Kind::Other) && self.enum_text_field(st, &self.page_rec(st), table, pos)
    }
}

/// The assumption the reads after `step` run under on page `s`, as it was before the step: the first SetFilter on a Card an
/// action moved to another row, `0` or `1` over the Boolean filter of the landing, is a cell of that landing
/// (HandedFilterCardLanding.al:1999, :2000, :2016, :2017; `card_action_landing.rs`).
fn reads_under(s: &PageState, kind: Kind, step: &TestSetStep) -> Assumption {
    let landing_cell = s.card_landed
        && kind == Kind::Boolean
        && matches!(s.filter_reading, FilterReading::PageSources { .. })
        && matches!(
            step,
            TestSetStep::Set {
                replaced: true,
                text: "0" | "1",
                ..
            }
        );
    match landing_cell {
        true => Assumption::CardActionFilteredRowLands,
        false => Assumption::TestFilterTestSetFilterReread,
    }
}

/// The single values that read as `Record.GetFilter` after `step` on field `pos` of class `kind`, or `None` for a step the
/// cells do not measure. A re-read empties the list; while it is empty, whether a step re-reads cannot be seen.
fn next_rec_text(
    mut rec_text: Vec<(usize, FilterExpr)>,
    kind: Kind,
    pos: usize,
    step: &TestSetStep,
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
        TestSetStep::Set {
            replaced: false, expr, ..
        } => match (kind, expr) {
            // A single value on a Boolean, Option or Enum field reads as Rec.GetFilter (HFS:1260, :1757, :1955, :1986;
            // HPF:1179, :2784).
            (Boolean | Option | Enum, FilterExpr::Eq(_)) => {
                rec_text.push((pos, (*expr).clone()));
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
