//! AL0133 for a `[HandlerFunctions]` argument of one character: AL reads such a literal as a Char, and the
//! attribute takes a Text (must-not-compile 6220-handlerfunctions-one-character of corpus PR 2816; al-runner issue
//! 11790). The length is in UTF-16 code units, as alc measures it: a surrogate pair is a Text.
//!
//! Judged on every routine that carries the attribute, whatever else alc says about it there (cases 6221 and
//! 6222 of corpus PR 2831: other attributes, local methods, triggers, every object kind). Only the first argument is
//! converted: `('Mm', 'M')` gives no AL0133.

use super::{offset_of, push};
use crate::workspace::{Diagnostic, Workspace};
use al_syntax::{SyntaxKind, ast};

/// AL0133 for the `[HandlerFunctions]` attributes of the routines of object `oi`.
pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, out: &mut Vec<Diagnostic>) {
    let file = ws.objects[oi].file;
    for r in ast::routines_in(obj.syntax()) {
        for a in r
            .attributes()
            .filter(|a| a.name().eq_ignore_ascii_case("HandlerFunctions"))
        {
            let Some(args) = a.args() else { continue };
            let Some(first) = args.children().next() else {
                continue;
            };
            if first.kind() != SyntaxKind::Literal {
                continue;
            }
            let is_char = first.children_with_tokens().filter_map(|c| c.into_token()).any(|t| {
                t.kind() == SyntaxKind::StringLit && ast::string_lit_text(t.text()).encode_utf16().count() == 1
            });
            if is_char {
                push(
                    out,
                    ws,
                    file,
                    offset_of(&first),
                    "AL0133",
                    "Argument 1: cannot convert from 'Char' to 'Text'".to_string(),
                );
            }
        }
    }
}
