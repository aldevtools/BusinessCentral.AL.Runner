//! AL0185 for an `[EventSubscriber]` whose publisher constant has another kind's word and so is only an id, when no object
//! of the `ObjectType` has that id (must-not-compile 6331-event-subscriber-report-constant-as-codeunit-id.al, corpus
//! pull request 3116). Which pairs and which workspaces decide that is `Workspace::id_no_object_has` (workspace/subscriber_publisher.rs).

use super::action_subscriber::subscriber_target;
use super::{offset_of, push};
use crate::workspace::{Diagnostic, ObjKind, Workspace};
use al_syntax::ast;

/// AL0185 for the subscribers of object `oi` (see the module), at the attribute.
pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, out: &mut Vec<Diagnostic>) {
    let file = ws.objects[oi].file;
    for r in ast::routines_in(obj.syntax()) {
        for attr in r
            .attributes()
            .filter(|a| a.name().eq_ignore_ascii_case("EventSubscriber"))
        {
            let Some(t) = subscriber_target(&attr) else { continue };
            // The pinned case: a codeunit publisher.
            if !t.object_type.eq_ignore_ascii_case("Codeunit") {
                continue;
            }
            if let Some(id) = ws.id_no_object_has(file, ObjKind::Codeunit, &[t.publisher], &t.publisher_kind) {
                push(
                    out,
                    ws,
                    file,
                    offset_of(attr.syntax()),
                    "AL0185",
                    format!("Codeunit '{id}' is missing"),
                );
            }
        }
    }
}
