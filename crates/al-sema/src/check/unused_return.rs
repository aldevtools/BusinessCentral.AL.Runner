//! AL0192: a builtin method whose result the AL compiler requires to be used, called as a plain statement.
//!
//! Judged only for the methods a case or an outside report measured, each called with `()` on a local variable as the
//! whole statement, directly in a `begin ... end` block: `TestPage.OK()` and `TestPage.Cancel()` (must-not-compile 1601-testpage-ok-cancel-unused.al:1-2,
//! 12-13) and `KeyRef.FieldCount()` (the assumption `keyref-fieldcount-unused`, al-runner issue 9585). Every other
//! method, the call without parentheses, a receiver that is not a local variable and a statement under `asserterror`
//! or a bare `then` compile as before.
use super::*;
use al_builtins::assumptions::Assumption;

/// The builtin ids judged, with the method name the AL compiler prints.
const MUST_USE: &[(&str, &str)] = &[
    // must-not-compile 1601-testpage-ok-cancel-unused.al:1, 12.
    ("TestPage.OK#1", "OK"),
    // must-not-compile 1601-testpage-ok-cancel-unused.al:2, 13.
    ("TestPage.Cancel#1", "Cancel"),
    // The assumption `keyref-fieldcount-unused` (al-runner issue 9585, AL compilers of BC 27, 28 and 29).
    ("KeyRef.FieldCount#1", "FieldCount"),
];

impl Checker<'_> {
    /// AL0192 for `call`, already checked, the expression of an expression statement.
    pub(crate) fn al_return_unused(&mut self, sc: &Scope, call: &SyntaxNode) {
        if call.kind() != SyntaxKind::CallExpr || self.ws.is_dependency(sc.oi) {
            return;
        }
        let r = call.text_range();
        let Some(Res::Builtin(id)) = self
            .resolutions
            .get(&(sc.file, r.start().into(), r.end().into()))
            .map(Res::inner)
        else {
            return;
        };
        let Some(&(id, method)) = MUST_USE.iter().find(|(m, _)| m == id) else {
            return;
        };
        // `<local>.<method>()`: a member access on a name the routine declares, and an empty argument list.
        let mut parts = call.children();
        let (Some(callee), Some(list)) = (parts.next(), parts.next()) else {
            return;
        };
        let receiver = (callee.kind() == SyntaxKind::MemberExpr)
            .then(|| callee.children().next())
            .flatten();
        let local = receiver.is_some_and(|n| is_local_var_ref(&n));
        // The statement directly in a `begin ... end` block, as in both measured shapes.
        let in_block = call
            .parent()
            .and_then(|stmt| stmt.parent())
            .is_some_and(|b| b.kind() == SyntaxKind::Block);
        if !local || !in_block || list.kind() != SyntaxKind::ArgList || list.children().next().is_some() {
            return;
        }
        if id == "KeyRef.FieldCount#1" {
            let _rests_on = Assumption::KeyrefFieldcountUnused;
        }
        self.diag(
            sc,
            call,
            "AL0192",
            format!("The return value must be used for the method '{method}'"),
        );
    }
}
