//! AL0112 for `[Scope(@'Cloud')]`: the Scope attribute does not take a multiline text literal (must-not-compile
//! 4010-verbatim-literal-scope-attribute of corpus pull request 1892, `'@''Cloud''' is not a valid attribute`; al-runner issue
//! 10185). Plain `[Scope('Cloud')]` compiles. Judged only for the measured argument, `@'Cloud'`; another verbatim Scope
//! argument keeps what the other readers do with it.

use super::{offset_of, push};
use crate::workspace::{Diagnostic, Workspace};
use al_syntax::ast;
use al_syntax::ast::NodeText;

/// The text of the one AL0112 this check reports (case 4010); the must-not-compile harness checks AL0112 only for it.
pub(super) const SCOPE_CLOUD_VERBATIM_TEXT: &str = "'@''Cloud''' is not a valid attribute";

/// AL0112 for the `[Scope(@'Cloud')]` attributes of the routines of object `oi`.
pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, out: &mut Vec<Diagnostic>) {
    let file = ws.objects[oi].file;
    for r in ast::routines_in(obj.syntax()) {
        for a in r.attributes().filter(|a| a.name().eq_ignore_ascii_case("Scope")) {
            let Some(args) = a.args() else { continue };
            let arg = args.text_string();
            let arg = arg.trim().trim_start_matches('(').trim_end_matches(')').trim();
            if arg == "@'Cloud'" {
                push(
                    out,
                    ws,
                    file,
                    offset_of(&args),
                    "AL0112",
                    SCOPE_CLOUD_VERBATIM_TEXT.to_string(),
                );
            }
        }
    }
}
