//! Which `RunPageMode = Create` actions open a page that the corpus measured together with a record,
//! a link, a view or the target's `SourceTableView` (corpus PR 3140, `"LT RCV Tests"`; the assumption
//! `run-object-create-onto-view`), and what such a page answers after its new row fell outside its filters.
//! Everything else keeps the refusal of `run_object_record`.

use al_builtins::page_op::PageMethod;
use al_ir as ir;

use crate::Engine;
use crate::pages::St;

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

/// A Card (also a page without a PageType), Document or List target.
pub(super) fn page_type_measured(engine: &Engine, target: usize) -> bool {
    let page_type = engine.object_facts[target].page_type.as_ref();
    page_type.is_none_or(|t| matches!(&*t.lower(), "card" | "document" | "list"))
}

/// A `RunPageView` of a `where` clause only, the one the actions of the probe have.
fn where_only(view: &str) -> bool {
    view.trim_start().to_ascii_lowercase().starts_with("where")
}

/// Whether the action's `RunPageView`, without a link or a record, fills Rec before OnOpenPage: Create with a `where` view
/// onto a measured page type with a `SourceTableView` (the `_View` cells: `open [First,,,view] filters=`). Another mode and
/// another view keep blank fields, as they are not measured. A target without `SourceTableView` keeps them too, although BC
/// fills Rec there as well (the cells RunPageModeCreate_CardNone_View and _ListNone_View): the fill would put the assumption on
/// tests that pass without one, so it waits for the pin of corpus PR 3140.
pub(super) fn view_fills_rec(engine: &Engine, target: usize, ro: &ir::RunObject) -> bool {
    let measured_view = |l: &ir::PartLink| l.entries.is_empty() && l.view.as_deref().is_some_and(where_only);
    ro.mode == ir::RunMode::Create
        && !ro.on_rec
        && ro.link.as_ref().is_some_and(measured_view)
        && page_type_measured(engine, target)
        && engine.object_facts[target].has_source_table_view
}

/// The measured shapes: a measured page type; a `RunPageLink` of `field()` entries only; a `RunPageView` of a
/// `where` clause only.
pub(super) fn measured(engine: &Engine, target: usize, ro: &ir::RunObject) -> bool {
    let link_measured = ro.link.as_ref().is_none_or(|link| {
        link.entries
            .iter()
            .all(|e| matches!(e, ir::LinkEntry::Field(..)))
            && link.view.as_deref().is_none_or(where_only)
    });
    page_type_measured(engine, target) && link_measured
}
