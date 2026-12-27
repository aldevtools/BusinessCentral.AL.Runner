//! A subscriber of OnAfterGetRecordEvent on a page that does not declare OnAfterGetRecord.
//!
//! The page reads its rows as if it declared an empty OnAfterGetRecord, and the event follows each such read, after the
//! OnAfterGetRecord of a page extension. `Session::declares` asks this module, so every reader that goes through it treats
//! such a page as its twin with the empty trigger. The gates of `ext_column_visible`, `ext_validate_part_reads` and
//! `code_inserted_coded` read the page's trigger list themselves and do not: no measured cell reaches them with such a page.
//!
//! Evidence: corpus PR 2848, `GetRecordEvent{List,Card,OtherTypes,Parts}Tests.al`. The tests `_GNone_` (no trigger) and
//! `_GEmpty_` (empty trigger) of one name assert the same calls in the same order, the same shown values and the same
//! errors; the tests `_GExt_` (the trigger only in a page extension) assert what `_GLog_` (the page's own trigger) does.
//! Corpus PR 2922 adds a part that is filtered or hidden (corpus-pr2922:"LT R1B AHSub Tests" and its four siblings).
//! Not pinned yet: assumption `row-event-without-trigger`.
//!
//! Not measured, so refused when the page opens (`check_page_events`), as before: a subscriber codeunit with
//! `EventSubscriberInstance = Manual`, a subscriber this program has no code for, and any page type not in `TYPES`.
//! Refused too, although measured: a page other than a Card that has a subscriber of OnAfterGetCurrRecordEvent and does not
//! declare OnAfterGetCurrRecord either. The runner raises that event at other rows than BC on such a List
//! (corpus-pr2848:"PGE List Tests"/BothNone_GoToKey, issue 12123); on a Card it is right (corpus-pr2848:"PGE Card Tests"/BothNone_GoToKey).

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The page types of corpus PR 2848, lower case. The empty text is a page without the property, which is a Card.
const TYPES: [&str; 10] = [
    "",
    "card",
    "list",
    "document",
    "listplus",
    "standarddialog",
    "navigatepage",
    "worksheet",
    "listpart",
    "cardpart",
];

/// Whether page `object` declares no OnAfterGetRecord of its own and reads its rows as if it declared an empty one, because
/// a subscriber listens to its OnAfterGetRecordEvent.
pub(in crate::pages) fn applies(engine: &Engine, object: usize) -> bool {
    let o = &engine.program.objects[object];
    let undeclared = |trigger: &str| {
        let page = o.page.as_ref();
        page.is_some_and(|p| !p.triggers.iter().any(|(n, _)| n == trigger))
    };
    let page_type = engine.object_facts[object].page_type_lower();
    // Asked last: `is_subscribed` notes an assumed event.
    let current_row_event_too =
        || undeclared("onaftergetcurrrecord") && engine.events.is_subscribed(object, "onaftergetcurrrecordevent");
    o.is_kind(al_ir::ObjKind::Page)
        && o.rec_slot.is_some()
        && undeclared("onaftergetrecord")
        && TYPES.contains(&page_type)
        && engine
            .events
            .only_automatic_subscribers(object, "onaftergetrecordevent")
        && (matches!(page_type, "" | "card") || !current_row_event_too())
}

/// Whether page `object` has no trigger of its own, the empty OnAfterGetRecord it reads its rows as if it declared included.
pub(in crate::pages) fn no_own_trigger(engine: &Engine, object: usize) -> bool {
    let page = engine.program.objects[object].page.as_ref();
    page.is_some_and(|p| p.triggers.is_empty()) && !applies(engine, object)
}

/// Marks the assumption when such a page opens.
pub(in crate::pages) fn mark(engine: &Engine, object: usize) {
    if applies(engine, object) {
        assume(Assumption::RowEventWithoutTrigger);
    }
}
