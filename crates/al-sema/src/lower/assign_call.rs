//! The assignment statement that is a call: `B.Append := 'abc'` is the call statement `B.Append('abc')`.
//!
//! Entry point: `assign_call`, for a target the checker marked as a call (`check/assign_call.rs`) or whose method is an
//! assign call by name (`is_assign_call`).
use super::stmt::unused_result;
use super::*;

impl Lowerer<'_> {
    /// `target := value` as the call statement `target(value)`: the same lowering as the written call, so each refusal and
    /// assumption of the call holds. `None` when the statement is no such call, or a compound assignment.
    pub(super) fn assign_call(&mut self, n: &SyntaxNode, kids: &[SyntaxNode]) -> Option<L<ir::Stmt>> {
        let target = &kids[0];
        if !sig_tokens(n).iter().any(|t| t.kind() == SyntaxKind::Assign) {
            return None;
        }
        let marked = matches!(
            self.checked.resolutions.get(&key(self.file, target)),
            Some(Res::AssignCall(_))
        );
        let listed = || {
            matches!(target.kind(), SyntaxKind::MemberExpr | SyntaxKind::NameRef)
                && matches!(self.res(target), Some(Res::Builtin(id))
                    if self.catalog.by_id(id).is_some_and(|s| is_assign_call(&s.receiver, &s.name)))
        };
        (marked || listed()).then(|| self.call(target, target, &kids[1..2]).map(unused_result))
    }
}
