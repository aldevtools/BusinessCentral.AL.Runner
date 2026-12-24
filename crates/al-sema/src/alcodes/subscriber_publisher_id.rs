//! AL0104 `Syntax error, ',' expected` for an `[EventSubscriber]` that names its publisher as `Codeunit::<id>`,
//! `Database::<id>` or `Page::<id>` (al-runner issue 8771). The bare id is the form that compiles
//! (corpus:"LT SBI Subscriber By Id Tests").
//!
//! Three pairs of object type and publisher are pinned, and only they are refused: `ObjectType::Codeunit` with `Codeunit::`,
//! `ObjectType::Table` with `Database::` and `ObjectType::Page` with `Page::` (must-not-compile 3216, 3217 and 3218).
//! The id is not looked up: the pinned cases name ids that exist, and the syntax error does not depend on the object. That
//! an id no object has is refused too rests on a local run of Microsoft's compiler (AL 16.2 and 17.0), not on a case.
//! `<kind>::<id>` in other places is not judged (al-runner issue 10318).

use super::{offset_of, push, scoped};
use crate::workspace::{Diagnostic, Workspace};
use al_syntax::ast::NodeText;
use al_syntax::{SyntaxKind, SyntaxNode, ast};

/// The pinned pairs: the object type, and the word before `::<id>` in the publisher argument.
const PINNED: [(&str, &str); 3] = [("Codeunit", "Codeunit"), ("Table", "Database"), ("Page", "Page")];

/// Whether `publisher` is the object type `kind` followed by a pinned `<word>::<integer>`.
fn names_a_scoped_id(kind: &SyntaxNode, publisher: &SyntaxNode) -> bool {
    let (Some((object_type, kind)), Some((word, id))) = (scoped(kind), scoped(publisher)) else {
        return false;
    };
    object_type.text_string().eq_ignore_ascii_case("ObjectType")
        && PINNED
            .iter()
            .any(|(k, w)| kind.text_string().eq_ignore_ascii_case(k) && word.text_string().eq_ignore_ascii_case(w))
        && id
            .children_with_tokens()
            .filter_map(|e| e.into_token())
            .any(|t| t.kind() == SyntaxKind::Integer)
}

/// AL0104 for the subscribers of object `oi` (see the module), at the publisher argument.
pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, out: &mut Vec<Diagnostic>) {
    let file = ws.objects[oi].file;
    for r in ast::routines_in(obj.syntax()) {
        for attr in r
            .attributes()
            .filter(|a| a.name().eq_ignore_ascii_case("EventSubscriber"))
        {
            let Some(args) = attr.args() else { continue };
            let mut args = args.children();
            if let (Some(kind), Some(publisher)) = (args.next(), args.next())
                && names_a_scoped_id(&kind, &publisher)
            {
                push(
                    out,
                    ws,
                    file,
                    offset_of(&publisher),
                    "AL0104",
                    "Syntax error, ',' expected".to_string(),
                );
            }
        }
    }
}
