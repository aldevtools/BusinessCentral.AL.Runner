//! Which `RunPageMode = Create` actions open a page that the corpus measured together with a record,
//! a link, a view or the target's `SourceTableView` (corpus PR 3140, `"LT RCV Tests"`; the assumption
//! `run-object-create-onto-view`). Everything else keeps the refusal of `run_object_record`.

use al_ir as ir;

use crate::Engine;

/// The measured shapes: a Card, Document or List target; a `RunPageLink` of `field()` entries only;
/// a `RunPageView` of a `where` clause only.
pub(super) fn measured(engine: &Engine, target: usize, ro: &ir::RunObject) -> bool {
    let page_type = engine.object_facts[target].page_type.as_ref();
    let type_measured = page_type.is_none_or(|t| matches!(&*t.lower(), "card" | "document" | "list"));
    let link_measured = ro.link.as_ref().is_none_or(|link| {
        link.entries
            .iter()
            .all(|e| matches!(e, ir::LinkEntry::Field(..)))
            && link
                .view
                .as_deref()
                .is_none_or(|v| v.trim_start().to_ascii_lowercase().starts_with("where"))
    });
    type_measured && link_measured
}
