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
use crate::pages::{Cursor, St};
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
        let mut row = self.page_rec(st).borrow().working_copy();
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
        && stated_properties_measured(engine, target)
        && link_measured
}

impl Session {
    /// The measured shapes, the one rule for the open, the OnOpenPage reads and the reads after a row left the view:
    /// [`target_measured`] from a host of [`Self::create_onto_host_measured`].
    pub(super) fn create_onto_measured(&self, host: &St, target: usize, ro: &ir::RunObject) -> bool {
        target_measured(&self.engine, target, ro) && self.create_onto_host_measured(host, ro)
    }

    /// Whether the host of an action that reads it (a `field()` link or `RunPageOnRec`) is the probe's launcher
    /// (`"LT RCV Launcher"`): a Card the test opened with OpenEdit, no part, mode not switched, not in lookup mode, which
    /// states no `SourceTableView` and only the properties of [`stated_properties_measured`]; it stands on a stored row
    /// of a Rec that is not temporary and holds no filter; a linked field is a Normal field that holds a non-blank Code.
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
        host.test_open_edit()
            && !host.mode_switched_since_open
            && !host.lookup
            && page_type.is_none_or(|t| t.lower() == "card")
            && !self.engine.object_facts[object].has_source_table_view
            && stated_properties_measured(&self.engine, object)
            && host.cursor == Cursor::Row
            && !host.draft
            && !rec.temporary
            && rec.filters.is_empty()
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
