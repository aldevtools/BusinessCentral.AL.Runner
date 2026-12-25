//! AL0133 for a `[HandlerFunctions]` argument of one character: AL reads such a literal as a Char, and the
//! attribute takes a Text (must-not-compile 6220-handlerfunctions-one-character of corpus PR 2816; al-runner issue
//! 11790). The length is in UTF-16 code units, as alc measures it: a surrogate pair is a Text.
//!
//! alc gives the error on other routines too; only the shape the case holds is judged ([`measured_routine`]).

use super::{offset_of, push};
use crate::workspace::{Diagnostic, Workspace};
use al_syntax::{SyntaxKind, ast};

/// AL0133 for the `[HandlerFunctions]` attributes of the routines of object `oi`.
pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, out: &mut Vec<Diagnostic>) {
    if !is_test_codeunit(obj) {
        return;
    }
    let file = ws.objects[oi].file;
    for r in ast::routines_in(obj.syntax()).into_iter().filter(measured_routine) {
        for a in r
            .attributes()
            .filter(|a| a.name().eq_ignore_ascii_case("HandlerFunctions"))
        {
            let Some(args) = a.args() else { continue };
            let mut args = args.children();
            let (Some(first), None) = (args.next(), args.next()) else {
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

fn is_test_codeunit(obj: &ast::Object) -> bool {
    obj.kind() == "codeunit"
        && obj
            .properties()
            .any(|p| p.name().eq_ignore_ascii_case("Subtype") && p.value_text().trim().eq_ignore_ascii_case("Test"))
}

/// A global procedure (no trigger) with one `[HandlerFunctions]` attribute and no other attribute but `[Test]`.
fn measured_routine(r: &ast::Routine) -> bool {
    let names: Vec<String> = r.attributes().map(|a| a.name().to_ascii_lowercase()).collect();
    !r.is_trigger()
        && !r.is_local()
        && !r.is_internal()
        && !r.is_protected()
        && names.iter().filter(|n| *n == "handlerfunctions").count() == 1
        && names.iter().all(|n| n == "handlerfunctions" || n == "test")
}
