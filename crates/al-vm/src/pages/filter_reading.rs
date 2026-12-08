//! `TestFilter.GetFilter` of a filter on a Boolean, Option or Enum field: the stored number or the text `Record.GetFilter`
//! writes. Measured by corpus PR 2058 at 432786a6 (tests/al-language/testpage/filters/HandedFilterSources.al, codeunit
//! "TP Handed Source Tests", and the `Handed_*` tests of TempListOffPageBooleanFilter.al), not yet in the pinned corpus:
//! - A filter the page got from a record (the record handed to Page.Run or RunModal, SetTableView, OnOpenPage, an action)
//!   reads, for one token (a value, `a..b`, `<>a`), as the number: Boolean `1`/`0`, the Option index, the Enum ordinal. An OR
//!   of tokens and every other type read as `Record.GetFilter` (assumption testfilter-view-filter-number).
//! - A filter the test set with `TestFilter.SetFilter`, a single value on a field without a filter, reads as
//!   `Record.GetFilter` (`Yes`, `Order`, `Alpha`) until the page reads its view again: at a SetFilter that replaces a field's
//!   filter, or a fresh `<>` on a Boolean or Enum field. Then every filter reads as above (assumption
//!   testfilter-test-set-filter-reread).
//!
//! The state is `PageState::filter_reading`: [`FilterReading::Main`] (main's text) at the open's start and at the close; the
//! open's end (`Session::filter_reading_opened`) moves a measured page and route to `PageSources`; the test's SetFilter
//! (`Session::filter_reading_test_set`) moves it to `TestSet` while every step is a measured one; anything else goes back
//! to `Main` until the page closes. Entry points: `filter_reading_opened` (page_open.rs), `filter_reading_text`,
//! `filter_reading_bool_text` and `filter_reading_test_set` (filter.rs), `FilterReading::action_ran` (action_body.rs).
//! Line numbers without a file are HandedFilterSources.al's.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::record_op::RecordOp;
use al_data::TableDef;

/// How the TestPage reads the filters of its page (module header).
#[derive(Debug, Clone, Default)]
pub enum FilterReading {
    /// Not a measured page, route or step: every read keeps main's text.
    #[default]
    Main,
    /// The page's filters came from the record it got, OnOpenPage or an action. `test_set`: a TestPage SetFilter may follow
    /// (a start the step cells measured). `handed`: the filters of groups 2 to 4 the handed record carried.
    PageSources { test_set: bool, handed: Vec<FieldFilter> },
    /// The test set filters since; `rec_text`: the single values it set on a field without a filter, which read as
    /// `Record.GetFilter` until the next re-read.
    TestSet { rec_text: Vec<(usize, FilterExpr)> },
}

/// One `TestFilter.SetFilter` the test made, as `filter_reading_test_set` takes it.
pub(super) enum TestSetStep<'a> {
    /// An empty text took the field's filter off.
    Clear,
    /// `expr` is the field's group-0 filter now; `replaced`: the field had one before.
    Set { replaced: bool, expr: &'a FilterExpr },
}

impl FilterReading {
    /// An action ran on the page (:1390, :1529, :1611): after a TestPage SetFilter that is not measured, and no SetFilter
    /// after it is.
    pub(super) fn action_ran(&mut self) {
        *self = match std::mem::take(self) {
            FilterReading::PageSources { handed, .. } => FilterReading::PageSources {
                test_set: false,
                handed,
            },
            _ => FilterReading::Main,
        };
    }
}

/// The page properties the probe pages declare (:75-:395, TempListOffPageBooleanFilter.al:143-:170).
const PAGE_PROPERTIES: [&str; 7] = [
    "pagetype",
    "sourcetable",
    "applicationarea",
    "usagecategory",
    "caption",
    "editable",
    "sourcetabletemporary",
];

/// The number of a Boolean, Option or Enum value.
fn number(v: &Value) -> Option<i64> {
    match v {
        Value::Boolean(b) => Some(i64::from(*b)),
        Value::Option(i, _) => Some(i64::from(*i)),
        Value::Enum(_, o) => Some(i64::from(*o)),
        _ => None,
    }
}

/// The number text of one token: `1`, `0..1`, `<>10` (:955-:1278).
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

/// The field classes of the probe's table (:39-:73).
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
    /// The class of field `pos` of `table`; an Option or Enum with captions and a field the table does not store are `Other`.
    fn reading_kind(&self, table: &TableDef, pos: usize) -> Kind {
        let field = &table.fields[pos];
        if !field.stored {
            return Kind::Other;
        }
        match &field.ty {
            RtType::Boolean => Kind::Boolean,
            RtType::Option(_) if self.option_without_captions(table, pos) => Kind::Option,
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

    /// The probe pages: a List over a stored or a temporary table with `Editable = false` or a Card over a stored table, no
    /// SourceTableView, no trigger but OnOpenPage, controls bound to Rec fields and actions whose only trigger is OnAction, no
    /// page extension, no subscriber, at the top level (:75-:395, TempListOffPageBooleanFilter.al:143-:170).
    fn filter_reading_page(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let page = page_of(&engine, st);
        let props = &engine.program.objects[object].properties;
        let editable: Vec<String> = props
            .iter()
            .filter(|(k, _)| k.eq_ignore_ascii_case("editable"))
            .map(|(_, v)| v.trim().to_ascii_lowercase())
            .collect();
        let temporary = self.page_property_true(st, "SourceTableTemporary");
        let rec_temporary = self.page_rec(st).borrow().temporary;
        // The lists declare `Editable = false`, the Card declares no Editable (:75, :181, :286).
        let kind = match engine.object_facts[object].page_type {
            Some(al_ir::PageType::List) => rec_temporary == temporary && editable == ["false"],
            Some(al_ir::PageType::Card) => !temporary && !rec_temporary && editable.is_empty(),
            _ => false,
        };
        kind && !engine.object_facts[object].has_source_table_view
            && page.triggers.iter().all(|(n, _)| n == "onopenpage")
            && page.extensions.is_empty()
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(object)
            && props
                .iter()
                .all(|(k, _)| PAGE_PROPERTIES.contains(&k.to_ascii_lowercase().as_str()))
            && self.controls_are_rec_fields(st, true)
            && st.borrow().host.is_none()
    }

    /// The open of page `st` ended (after OnOpenPage and its event); `record`, the record AL code handed to it.
    pub(super) fn filter_reading_opened(&mut self, st: &St, record: Option<&Rec>) {
        let reading = self.filter_reading_at_open(st, record);
        st.borrow_mut().filter_reading = reading;
    }

    fn filter_reading_at_open(&self, st: &St, record: Option<&Rec>) -> FilterReading {
        use super::page_run_close::PageRunCall::{StaticWithRecord, StaticWithoutRecord, VariableAfterSetTableView};
        if !self.has_source(st) || !self.filter_reading_page(st) {
            return FilterReading::Main;
        }
        let (route, handed_run, open_view) = {
            let s = st.borrow();
            let not_lookup = !s.lookup && s.lookup_kind == LookupKind::None && !s.lookup_page_from_table;
            // Trap with Page.Run(Id, Rec), Page.Run(Id), a Page variable's SetTableView and Run (:887-:940, :1297-:1335).
            let trapped = s.caught_by_trap
                && !s.modal
                && matches!(
                    s.trapped_run,
                    Some(StaticWithRecord | StaticWithoutRecord | VariableAfterSetTableView)
                );
            // The test's OpenView and OpenEdit (:1312-:1335, :1390).
            let test_open = s.opened_by_test && matches!(s.mode, PageMode::View | PageMode::Edit) && !s.modal;
            // Page.RunModal(Id, Rec) as a statement, under a ModalPageHandler (TempListOffPageBooleanFilter.al:705).
            let modal = s.modal && !s.caught_by_trap && s.static_run_record_only && s.modal_run == ModalRun::Static;
            let handed_run = s.caught_by_trap && s.trapped_run == Some(StaticWithRecord);
            (
                not_lookup && (trapped || test_open || modal),
                handed_run,
                s.test_open_view(),
            )
        };
        if !route {
            return FilterReading::Main;
        }
        let rec = self.page_rec(st);
        let now = rec.borrow().filters.clone();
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
        // A TestPage SetFilter follows the starts the step cells measured: OpenView without a filter (:1724, :1843-:1953), or
        // a List handed a SetRange on a Boolean or an Integer field (TempListOffPageBooleanFilter.al:670; :1642, :1758, :1791,
        // :1953).
        let list = self.engine.object_facts[st.borrow().object as usize].page_type == Some(al_ir::PageType::List);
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
        let test_set = (open_view && now.is_empty()) || handed_start;
        FilterReading::PageSources { test_set, handed }
    }

    /// An action ran on a Card of these pages and left Rec with filters its row does not pass: BC shows the first row of the
    /// new view (Card_FiltersBySource :1529 `action`, `id=2`), the test client keeps the row. Where the Card lands is not
    /// measured beyond that one cell, so the action is refused.
    pub(super) fn filter_reading_after_action(&mut self, st: &St) -> Result<(), Signal> {
        let card = matches!(st.borrow().filter_reading, FilterReading::PageSources { .. })
            && self.engine.object_facts[st.borrow().object as usize].page_type == Some(al_ir::PageType::Card);
        if !card || !self.has_source(st) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        if self.stored_row(&rec)?.is_none() {
            return Ok(());
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        let found = self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=".to_string().into())])?;
        if matches!(found, Value::Boolean(false)) {
            return unsupported(
                "an action that filtered away the row a Card shows (where the Card lands is not measured)",
            );
        }
        Ok(())
    }

    /// The number text `TestFilter.GetFilter` reads for `first`, the first filter on its field, or `None` for main's text.
    pub(super) fn filter_reading_text(&self, st: &St, table: &TableDef, first: &FieldFilter) -> Option<String> {
        if !st.borrow().still_as_opened() {
            return None;
        }
        let kind = self.reading_kind(table, first.field);
        let s = st.borrow();
        match &s.filter_reading {
            FilterReading::Main => None,
            FilterReading::PageSources { handed, .. } => {
                let source = first.group == 0
                    || handed
                        .iter()
                        .any(|h| h.field == first.field && h.group == first.group && h.expr.identical(&first.expr));
                // Boolean: every single token; Option: SetRange and `<>` (:955-:1278, :1998, the Handed_* tests). On a
                // temporary List only a SetRange to one value is measured (:1611). An Enum reads as main reads it there
                // (filter_enum.rs gives the same numbers).
                let form = if self.page_rec(st).borrow().temporary {
                    matches!(
                        (kind, &first.expr),
                        (Kind::Boolean | Kind::Option, FilterExpr::Range(Some(a), Some(b))) if a.identical(b)
                    )
                } else {
                    matches!(
                        (kind, &first.expr),
                        (Kind::Boolean, _) | (Kind::Option, FilterExpr::Range(..) | FilterExpr::Ne(_))
                    )
                };
                let text = (source && form).then(|| number_text(&first.expr)).flatten()?;
                assume(Assumption::TestFilterViewFilterNumber);
                Some(text)
            }
            FilterReading::TestSet { rec_text } => {
                if !matches!(kind, Kind::Boolean | Kind::Option | Kind::Enum) || first.group != 0 {
                    return None;
                }
                assume(Assumption::TestFilterTestSetFilterReread);
                if rec_text
                    .iter()
                    .any(|(f, e)| *f == first.field && e.identical(&first.expr))
                {
                    return None;
                }
                number_text(&first.expr)
            }
        }
    }

    /// Whether the TestPage SetFilter of `text` on Boolean field `pos` applies, in a state that serves the steps: `Some(true)`
    /// BC does not apply it (`yes` on a field without a filter, :1668); `None` the text is not measured, and the page keeps
    /// main's reads from now on; `Some(false)` otherwise.
    pub(super) fn filter_reading_bool_text(&self, st: &St, rec: &Rec, pos: usize, text: &str) -> Option<bool> {
        let serving = matches!(
            st.borrow().filter_reading,
            FilterReading::PageSources { test_set: true, .. } | FilterReading::TestSet { .. }
        );
        if !serving {
            return Some(false);
        }
        let has_filter = rec.borrow().filters.iter().any(|f| f.field == pos);
        // :1668, :1695, :1724-:1953, :1227-:1278 (the texts `Format` writes in an English session).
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

    /// The test's `TestFilter.SetFilter` on field `pos` took `step`: the next reading state (module header).
    pub(super) fn filter_reading_test_set(&self, st: &St, table: &TableDef, pos: usize, step: TestSetStep) {
        let kind = self.reading_kind(table, pos);
        let english = al_builtins::filter::filter_language() == 1033;
        let mut s = st.borrow_mut();
        let rec_text = match std::mem::take(&mut s.filter_reading) {
            FilterReading::PageSources { test_set: true, .. } if english => Vec::new(),
            FilterReading::TestSet { rec_text } if english => rec_text,
            _ => return,
        };
        s.filter_reading = match next_rec_text(rec_text, kind, pos, step) {
            Some(rec_text) => FilterReading::TestSet { rec_text },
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
        // A clear re-reads nothing (:1899 `Flag cleared`, :1922 `Id cleared`, :1724).
        TestSetStep::Clear => {
            rec_text.retain(|(f, _)| *f != pos);
            Some(rec_text)
        }
        // A replaced filter re-reads every filter (:1899-:1921, :1724-:1816, :1953, TempListOffPageBooleanFilter.al:670).
        TestSetStep::Set { replaced: true, .. } => {
            (quiet || matches!(kind, Boolean | Option | Enum | Integer | Text)).then(Vec::new)
        }
        TestSetStep::Set { replaced: false, expr } => match (kind, expr) {
            // A single value on a Boolean, Option or Enum field reads as Rec.GetFilter (:1227, :1724, :1922, :1953).
            (Boolean | Option | Enum, FilterExpr::Eq(_)) => {
                rec_text.push((pos, expr.clone()));
                Some(rec_text)
            }
            // No re-read: a value on a Text or Code field (:1724), an OR on a Boolean, Option or Enum field (:1922), a range
            // on an Integer or Decimal field (:1724, :1922).
            (Text | Code, FilterExpr::Eq(_))
            | (Boolean | Option | Enum, FilterExpr::Or(_))
            | (Integer | Decimal, FilterExpr::Range(Some(_), Some(_))) => Some(rec_text),
            // A `<>` on a Boolean or Enum field re-reads every filter (:1922, :1953).
            (Boolean | Enum, FilterExpr::Ne(_)) => Some(Vec::new()),
            // Nothing to re-read: the step's own reading is the matrix's (:1227-:1278).
            _ if quiet && kind != Other => Some(Vec::new()),
            _ => None,
        },
    }
}
