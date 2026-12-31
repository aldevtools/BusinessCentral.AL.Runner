//! Which `RunPageMode = Create` actions open a page that the corpus measured together with a record,
//! a link, a view or the target's `SourceTableView` (corpus PR 3140, `"LT RCV Tests"`; the assumption
//! `run-object-create-onto-view`), and what such a page answers after its new row fell outside its filters.
//! Everything else keeps the refusal of `run_object_record`.

use std::cell::RefCell;
use std::rc::Rc;

use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;
use al_builtins::value::RtType;
use al_builtins::value::Value;
use al_ir as ir;

use crate::pages::pinned_body::page_table;
use crate::pages::{Cursor, St, page_of, unsupported};
use crate::{Engine, Session, Signal};

/// `PageState::unpinned_state` of a page of [`page_type_measured`] an action opened with Create, after SetValue inserted its
/// new row outside its filters: every call but those of [`reads_outside_view`] refuses.
pub(in crate::pages) const OUTSIDE_VIEW_OF_CREATE: &str =
    "a page an action opened with RunPageMode = Create after it inserted a new row outside its filters (not pinned)";

/// The same after `Activate()` inserted the row there: only `Close` is measured (corpus-pr3173 O01_Activate,
/// A01_ActivateOther: the error, then `OnQueryClosePage(OK)` and the row stays stored).
pub(in crate::pages) const ACTIVATED_OUTSIDE_VIEW_OF_CREATE: &str = "a page an action opened with RunPageMode = Create after Activate() inserted a new row outside its filters (not pinned)";

/// Whether `call` is a control value read, `Editable` or `Close` of a page in the state [`OUTSIDE_VIEW_OF_CREATE`]
/// (`Name shown = [Second,N1,,typed] editable=Yes`, `Close = returned`), or `Close` in [`ACTIVATED_OUTSIDE_VIEW_OF_CREATE`].
pub(in crate::pages) fn reads_outside_view(st: &St, call: PageMethod) -> bool {
    match st.borrow().unpinned_state.as_deref() {
        Some(OUTSIDE_VIEW_OF_CREATE) => matches!(call, PageMethod::Value | PageMethod::Editable | PageMethod::Close),
        Some(ACTIVATED_OUTSIDE_VIEW_OF_CREATE) => call == PageMethod::Close,
        _ => false,
    }
}

/// Whether a part's link reads field `field` of page `p` as blank, because the row of `p` is new and not stored yet. The new row of
/// a measured Create action passes the values the `SourceTableView` (filter group 2) gave it (corpus-pr3173 T02_Lines:
/// `lines:OnAfterGetCurrRecord [Order,]` at the open), not those of the `RunPageLink` (R00_Real: `info:OnAfterGetCurrRecord []`).
pub(in crate::pages) fn unsaved_row_links_blank(p: &crate::pages::PageState, field: usize) -> bool {
    let from_view = |filters: &Vec<al_builtins::filter::FieldFilter>| filters.iter().any(|f| f.group == 2 && f.field == field);
    p.host.is_none() && p.draft && !p.draft_stored && !p.create_action_filters.as_ref().is_some_and(from_view)
}

/// The page as the insert of a SetValue outside its filters left it, before the control's own OnValidate runs.
pub(crate) struct OutsideValidate {
    fields: Vec<Value>,
    filters: Vec<al_builtins::filter::FieldFilter>,
    writes: (i64, u64),
}

impl Session {
    /// [`reads_outside_view`] for a client's page call, after [`Self::end_reads_of_rolled_back_row`].
    pub(in crate::pages) fn reads_row_outside_view(&mut self, st: &St, call: PageMethod) -> Result<bool, Signal> {
        self.end_reads_of_rolled_back_row(st)?;
        Ok(reads_outside_view(st, call))
    }

    /// Ends the reads of [`reads_outside_view`] once the page's new row is no longer stored: `asserterror` rolled its
    /// insert back, which no cell measures (the cells raise in a TryFunction, the row stays). Called before a client call.
    pub(in crate::pages) fn end_reads_of_rolled_back_row(&mut self, st: &St) -> Result<(), Signal> {
        if !reads_outside_view(st, PageMethod::Close) {
            return Ok(());
        }
        let mut row = self.page_rec(st).borrow().clone();
        row.filters.clear();
        self.ret_used = true;
        let found = self.record_op(
            RecordOp::Find,
            &Rc::new(RefCell::new(row)),
            &mut [Value::Text("=".into())],
        )?;
        if !matches!(found, Value::Boolean(true)) {
            let mut s = st.borrow_mut();
            s.unpinned_state = Some(
                "a page an action opened with RunPageMode = Create after asserterror rolled its new row back (not pinned)"
                    .into(),
            );
            s.unpinned_close = true;
        }
        Ok(())
    }

    /// Notes the page before the control's own OnValidate runs, with the code of a page extension and of subscribers around it
    /// (`create_validate_done` compares).
    pub(in crate::pages) fn note_create_validate(&mut self, st: &St) {
        let rec = self.page_rec(st);
        let rec = rec.borrow();
        self.pages.create_validate = Some(OutsideValidate {
            fields: rec.fields.to_vec(),
            filters: rec.filters.to_vec(),
            writes: self.write_mark(),
        });
    }

    /// The end of such a SetValue of control `idx`: the measured OnValidate raised nothing, wrote nothing and changed no other
    /// field and no filter. Any other outcome is refused, and so is every later call.
    pub(in crate::pages) fn create_validate_done(
        &mut self,
        st: &St,
        idx: usize,
        set: Result<Value, Signal>,
    ) -> Result<Value, Signal> {
        let Some(before) = self.pages.create_validate.take() else {
            return set;
        };
        let own = match page_of(&self.engine(), st).controls[idx].binding {
            ir::Binding::Field(pos) => Some(pos),
            _ => None,
        };
        let rec = self.page_rec(st);
        let rec = rec.borrow();
        let others_kept = before
            .fields
            .iter()
            .zip(rec.fields.iter())
            .enumerate()
            .all(|(pos, (old, new))| {
                Some(pos) == own || Self::same_values(std::slice::from_ref(old), std::slice::from_ref(new))
            });
        let measured = !matches!(set, Err(Signal::Error(_)))
            && others_kept
            && crate::records::same_filters(&rec.filters, &before.filters)
            && self.write_mark() == before.writes;
        if measured {
            return set;
        }
        st.borrow_mut().unpinned_close = true;
        unsupported(
            "an OnValidate that raised, wrote or changed more than its field after SetValue inserted a new row outside the filters of a page opened with RunPageMode = Create (not pinned)",
        )
    }
}

/// A Card (also a page without a PageType), Document or List target.
pub(super) fn page_type_measured(engine: &Engine, target: usize) -> bool {
    let page_type = engine.object_facts[target].page_type.as_ref();
    page_type.is_none_or(|t| matches!(t.lower(), "card" | "document" | "list"))
}

/// The inside of a view that is one `where(...)` clause and nothing else.
fn where_only(view: &str) -> Option<&str> {
    let view = view.trim();
    let keyword = view.get(..5)?;
    let inner = view[5..].trim_start().strip_prefix('(')?.strip_suffix(')')?;
    let spaceless = inner.split_whitespace().collect::<String>().to_ascii_lowercase();
    let more_clauses = spaceless.contains(")order(") || spaceless.contains(")sorting(");
    (keyword.eq_ignore_ascii_case("where") && !more_clauses).then_some(inner)
}

/// Whether field `pos` of `table` is a Normal field outside the primary key, as the linked `Cust` and the viewed `Name` of
/// the probe's table are.
fn plain_field(engine: &Engine, table: usize, pos: usize) -> bool {
    let keys = engine.program.objects[table].table.as_ref().map(|t| &t.keys);
    engine.field_facts[table][pos].class == ir::FieldClass::Normal
        && keys.is_some_and(|k| k.first().is_none_or(|primary| !primary.contains(&pos)))
}

/// The `RunPageView` of the probe's actions: `where(Name = const('view'))`, one `const` literal on one plain Text field.
fn view_measured(engine: &Engine, table: usize, view: &str) -> bool {
    let condition = || {
        let (name, value) = where_only(view)?.split_once('=')?;
        let value = value.trim();
        let literal = value
            .get(..5)?
            .eq_ignore_ascii_case("const")
            .then(|| value[5..].trim_start())?;
        let quoted = literal.strip_prefix('(')?.strip_suffix(')')?.trim();
        let text = quoted.strip_prefix('\'')?.strip_suffix('\'')?;
        (!text.contains('\'')).then_some(name.trim().trim_matches('"'))
    };
    let Some(name) = condition() else { return false };
    let fields = engine.program.objects[table].table.as_ref().map(|t| &t.fields);
    fields.is_some_and(|fields| {
        fields.iter().enumerate().any(|(pos, f)| {
            f.name.eq_ignore_ascii_case(name) && matches!(f.ty, RtType::Text(_)) && plain_field(engine, table, pos)
        })
    })
}

/// The page properties a measured target or host may state: those the pages of the probes state, and captions and teaching texts,
/// which do not take part in a new row.
const MEASURED_PAGE_PROPERTIES: [&str; 9] = [
    "PageType",
    "ApplicationArea",
    "UsageCategory",
    "SourceTable",
    "SourceTableView",
    "Caption",
    "CaptionML",
    "AboutTitle",
    "AboutText",
];

/// Whether the action has a `RunPageLink` with entries or `RunPageOnRec`: the action sources whose hosts (OpenView, a FlowFilter,
/// `RefreshOnActivate`) and targets (`RefreshOnActivate`) are measured. None of these changes the result of the link alone
/// (corpus PR 3173), of the link with a `RunPageView` or of `RunPageOnRec` (the same host cells, al-runner issue 12785).
fn reads_host_row(ro: &ir::RunObject) -> bool {
    ro.on_rec || ro.link.as_ref().is_some_and(|link| !link.entries.is_empty())
}

/// Whether every page property the target or host `page` states is one of [`MEASURED_PAGE_PROPERTIES`], or `RefreshOnActivate`
/// for an action of [`reads_host_row`] (no effect there: corpus-pr3173 T04_Refresh, H04_Refresh).
fn stated_properties_measured(engine: &Engine, page: usize, ro: &ir::RunObject) -> bool {
    engine.program.objects[page].properties.iter().all(|(name, _)| {
        MEASURED_PAGE_PROPERTIES.iter().any(|p| name.eq_ignore_ascii_case(p))
            || reads_host_row(ro) && name.eq_ignore_ascii_case("RefreshOnActivate")
    })
}

/// Whether the target states no `SourceTableView`, or one of the measured forms: `where` clauses only, or
/// `order(descending)` (the `Card_Sort` and `List_Sort` cells). A `sorting` clause is not measured.
fn source_view_measured(engine: &Engine, target: usize) -> bool {
    engine.program.objects[target].properties.iter().all(|(name, value)| {
        !name.eq_ignore_ascii_case("SourceTableView")
            || where_only(value).is_some()
            || value
                .split_whitespace()
                .collect::<String>()
                .eq_ignore_ascii_case("order(descending)")
    })
}

/// Whether the action's target side is measured: a measured page type over a table that is Normal, with a measured
/// `SourceTableView` or none and the properties of [`stated_properties_measured`]; `RunPageOnRec` alone; a `RunPageLink`
/// of one `field()` entry on a plain Code field; a `RunPageView` of [`view_measured`].
fn target_measured(engine: &Engine, target: usize, ro: &ir::RunObject) -> bool {
    let link_measured = ro.link.as_ref().is_none_or(|link| {
        let Some(table) = page_table(&engine.program, target) else {
            return false;
        };
        let code_field = |pos: usize| {
            let fields = engine.program.objects[table].table.as_ref().map(|t| &t.fields);
            fields.is_some_and(|f| matches!(f[pos].ty, RtType::Code(_))) && plain_field(engine, table, pos)
        };
        let entries = match link.entries.as_slice() {
            [] => true,
            [ir::LinkEntry::Field(pos, _)] => code_field(*pos),
            _ => false,
        };
        entries && link.view.as_deref().is_none_or(|v| view_measured(engine, table, v))
    });
    let stored_table = page_table(&engine.program, target).is_some_and(|table| {
        matches!(
            engine.object_facts[table].table_type,
            None | Some(ir::TableType::Normal)
        )
    });
    !(ro.on_rec && ro.link.is_some())
        && stored_table
        && page_type_measured(engine, target)
        && source_view_measured(engine, target)
        && stated_properties_measured(engine, target, ro)
        && link_measured
}

impl Session {
    /// The measured shapes, the one rule for the open, the OnOpenPage reads and the reads after a row left the view:
    /// [`target_measured`] from a host of [`Self::create_onto_host_measured`].
    pub(super) fn create_onto_measured(&self, host: &St, target: usize, ro: &ir::RunObject) -> bool {
        target_measured(&self.engine, target, ro) && self.create_onto_host_measured(host, ro)
    }

    /// Whether the host of an action that reads it (a `field()` link or `RunPageOnRec`) is the probe's launcher
    /// (`"LT RCV Launcher"`): a Card the test opened with OpenEdit or OpenView, no part, mode not switched, not in lookup mode, which
    /// states no `SourceTableView` and only the properties of [`stated_properties_measured`]; it stands on a stored row
    /// of a Rec that is not temporary and holds no filter but on a FlowFilter field (corpus-pr3173 H05_FlowFilter); a linked field is a Normal field that holds a non-blank Code.
    /// An action without both reads nothing of the host.
    fn create_onto_host_measured(&self, host: &St, ro: &ir::RunObject) -> bool {
        let entries = ro.link.as_ref().map_or(&[][..], |l| l.entries.as_slice());
        let mut linked = entries
            .iter()
            .filter_map(|entry| match entry {
                ir::LinkEntry::Field(_, field) => Some(*field),
                _ => None,
            })
            .peekable();
        if !ro.on_rec && linked.peek().is_none() {
            return true;
        }
        if !self.has_source(host) {
            return false;
        }
        let rec = self.page_rec(host);
        let (rec, host) = (rec.borrow(), host.borrow());
        let object = host.object as usize;
        let page_type = self.engine.object_facts[object].page_type.as_ref();
        // Only a host the action reads gets here ([`reads_host_row`]): corpus-pr3173 H01_OpenView, H05_FlowFilter.
        (host.test_open_edit() || host.test_open_view())
            && !host.mode_switched_since_open
            && !host.lookup
            && page_type.is_none_or(|t| t.lower() == "card")
            && !self.engine.object_facts[object].has_source_table_view
            && stated_properties_measured(&self.engine, object, ro)
            && host.cursor == Cursor::Row
            && !host.draft
            && !rec.temporary
            && rec
                .filters
                .iter()
                .all(|f| self.engine.field_facts[rec.table as usize][f.field].class == ir::FieldClass::FlowFilter)
            && linked.all(|field| {
                self.engine.field_facts[rec.table as usize][field].class == ir::FieldClass::Normal
                    && matches!(&rec.fields[field], Value::Code(code) if !code.is_empty())
            })
    }

    /// Whether the action's `RunPageView`, without a link or a record, fills Rec before OnOpenPage: Create with a `where`
    /// view onto a measured page type with a `SourceTableView` (the `_View` cells: `open [First,,,view] filters=`). Another
    /// mode and another view keep blank fields, as they are not measured. A target without `SourceTableView` keeps them too,
    /// although BC fills Rec there as well (the cells RunPageModeCreate_CardNone_View and _ListNone_View): the fill would put
    /// the assumption on tests that pass without one, so it waits for the pin of corpus PR 3140.
    pub(super) fn view_fills_rec(&self, host: &St, target: usize, ro: &ir::RunObject) -> bool {
        let view_alone = |l: &ir::PartLink| l.entries.is_empty() && l.view.is_some();
        ro.mode == ir::RunMode::Create
            && !ro.on_rec
            && ro.link.as_ref().is_some_and(view_alone)
            && self.create_onto_measured(host, target, ro)
            && self.engine.object_facts[target].has_source_table_view
    }

    /// Whether the OnOpenPage of the page this action opens reads Rec and a by-value copy of it as the assumption
    /// `run-page-action-open-reads` says: the cells write `RunPageMode = Create` with a link, a view or both, and
    /// `RunPageMode = Edit` with a link alone. An action without a written `RunPageMode` keeps the refusals.
    pub(super) fn open_reads_measured(&self, host: &St, target: usize, ro: &ir::RunObject) -> bool {
        let link_alone = |link: &ir::PartLink| link.view.is_none() && !link.entries.is_empty();
        let mode_measured = match ro.mode {
            ir::RunMode::Create => true,
            ir::RunMode::Edit => ro.link.as_ref().is_some_and(link_alone),
            ir::RunMode::Default | ir::RunMode::View => false,
        };
        mode_measured && !ro.on_rec && self.create_onto_measured(host, target, ro)
    }
}
