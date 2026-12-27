//! A subscriber of OnAfterGetRecordEvent on a page that does not declare OnAfterGetRecord.
//!
//! The page reads its rows as if it declared an empty OnAfterGetRecord, and the event follows each such read, after the
//! OnAfterGetRecord of a page extension. `Session::declares` asks this module, so every reader of the row triggers treats
//! such a page as its twin with the empty trigger.
//!
//! Evidence: corpus PR 2848, `GetRecordEvent{List,Card,OtherTypes,Parts}Tests.al`. The tests `_GNone_` (no trigger) and
//! `_GEmpty_` (empty trigger) of one name assert the same calls in the same order, the same shown values and the same
//! errors; the tests `_GExt_` (the trigger only in a page extension) assert what `_GLog_` (the page's own trigger) does.
//! Corpus PR 2922 adds a part that is filtered or hidden (corpus-pr2922:"LT R1B AHSub Tests" and its four siblings).
//! Not pinned yet: assumption `row-event-without-trigger`.
//!
//! Not measured, so refused when the page opens (`check_page_events`), as before: a subscriber codeunit with
//! `EventSubscriberInstance = Manual`, a subscriber this program has no code for, and any page type not in `TYPES`.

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

impl Session {
    /// Whether the page declares no OnAfterGetRecord of its own and reads its rows as if it declared an empty one, because
    /// a subscriber listens to its OnAfterGetRecordEvent.
    pub(in crate::pages) fn row_event_without_trigger(&self, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        engine.program.objects[object].is_kind(al_ir::ObjKind::Page)
            && engine
                .events
                .only_automatic_subscribers(object, "onaftergetrecordevent")
            && !page_of(&engine, st)
                .triggers
                .iter()
                .any(|(n, _)| n == "onaftergetrecord")
            && self.has_source(st)
            && TYPES.contains(&engine.object_facts[object].page_type_lower())
    }

    /// Marks the assumption when such a page opens.
    pub(in crate::pages) fn mark_row_event_without_trigger(&self, st: &St) {
        if self.row_event_without_trigger(st) {
            assume(Assumption::RowEventWithoutTrigger);
        }
    }
}
