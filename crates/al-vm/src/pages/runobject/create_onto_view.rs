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
use crate::pages::{Cursor, PageState, St};
use crate::{Engine, Session, Signal};

/// `PageState::unpinned_state` of a page of [`page_type_measured`] an action opened with Create, after SetValue inserted its
/// new row outside its filters: every call but those of [`reads_outside_view`] refuses.
pub(in crate::pages) const OUTSIDE_VIEW_OF_CREATE: &str =
    "a page an action opened with RunPageMode = Create after it inserted a new row outside its filters (not pinned)";

/// Whether `call` is a control value read, `Editable` or `Close` of a page in the state [`OUTSIDE_VIEW_OF_CREATE`]
/// (`Name shown = [Second,N1,,typed] editable=Yes`, `Close = returned`).
pub(in crate::pages) fn reads_outside_view(st: &St, call: PageMethod) -> bool {
    st.borrow().unpinned_state.as_deref() == Some(OUTSIDE_VIEW_OF_CREATE)
        && matches!(call, PageMethod::Value | PageMethod::Editable | PageMethod::Close)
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
        if st.borrow().unpinned_state.as_deref() != Some(OUTSIDE_VIEW_OF_CREATE) {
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

/// The page properties a measured target may state: those the pages of the probe state, and captions and teaching texts,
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

/// Whether every page property the target states is one of [`MEASURED_PAGE_PROPERTIES`].
fn stated_properties_measured(engine: &Engine, target: usize) -> bool {
    engine.program.objects[target]
        .properties
        .iter()
        .all(|(name, _)| MEASURED_PAGE_PROPERTIES.iter().any(|p| name.eq_ignore_ascii_case(p)))
}

/// Whether the host side of the action's `field()` link is the probe's: a Normal Code field of a host that stands on a
/// row (the launcher's `Cust` on its row `B2`). An action without a `field()` entry reads nothing of the host here.
fn host_link_measured(engine: &Engine, host: &PageState, ro: &ir::RunObject) -> bool {
    let entries = ro.link.as_ref().map_or(&[][..], |l| l.entries.as_slice());
    entries.iter().all(|entry| {
        let ir::LinkEntry::Field(_, field) = entry else {
            return true;
        };
        let Some(table) = page_table(&engine.program, host.object as usize) else {
            return false;
        };
        let fields = engine.program.objects[table].table.as_ref().map(|t| &t.fields);
        host.cursor == Cursor::Row
            && !host.draft
            && fields.is_some_and(|f| matches!(f[*field].ty, RtType::Code(_)))
            && engine.field_facts[table][*field].class == ir::FieldClass::Normal
    })
}

/// Whether the action's `RunPageView`, without a link or a record, fills Rec before OnOpenPage: Create with a `where` view
/// onto a measured page type with a `SourceTableView` (the `_View` cells: `open [First,,,view] filters=`). Another mode and
/// another view keep blank fields, as they are not measured. A target without `SourceTableView` keeps them too, although BC
/// fills Rec there as well (the cells RunPageModeCreate_CardNone_View and _ListNone_View): the fill would put the assumption on
/// tests that pass without one, so it waits for the pin of corpus PR 3140.
pub(super) fn view_fills_rec(engine: &Engine, host: &PageState, target: usize, ro: &ir::RunObject) -> bool {
    let view_alone = |l: &ir::PartLink| l.entries.is_empty() && l.view.is_some();
    ro.mode == ir::RunMode::Create
        && !ro.on_rec
        && ro.link.as_ref().is_some_and(view_alone)
        && measured(engine, host, target, ro)
        && engine.object_facts[target].has_source_table_view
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

/// Whether the OnOpenPage of the page this action opens reads Rec and a by-value copy of it as the assumption
/// `run-page-action-open-reads` says: the cells write `RunPageMode = Create` with a link, a view or both, and
/// `RunPageMode = Edit` with a link alone. An action without a written `RunPageMode` keeps the refusals.
pub(super) fn open_reads_measured(engine: &Engine, host: &PageState, target: usize, ro: &ir::RunObject) -> bool {
    let link_alone = |link: &ir::PartLink| link.view.is_none() && !link.entries.is_empty();
    let mode_measured = match ro.mode {
        ir::RunMode::Create => true,
        ir::RunMode::Edit => ro.link.as_ref().is_some_and(link_alone),
        ir::RunMode::Default | ir::RunMode::View => false,
    };
    mode_measured && !ro.on_rec && measured(engine, host, target, ro)
}

/// The measured shapes, the one rule for the open, the OnOpenPage reads and the reads after a row left the view: a measured
/// page type with a measured `SourceTableView` or none and the properties of [`stated_properties_measured`];
/// `RunPageOnRec` alone; a `RunPageLink` of one `field()` entry on a plain Code field, from the host side of
/// [`host_link_measured`]; a `RunPageView` of [`view_measured`].
pub(super) fn measured(engine: &Engine, host: &PageState, target: usize, ro: &ir::RunObject) -> bool {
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
    !(ro.on_rec && ro.link.is_some())
        && page_type_measured(engine, target)
        && source_view_measured(engine, target)
        && stated_properties_measured(engine, target)
        && link_measured
        && host_link_measured(engine, host, ro)
}
