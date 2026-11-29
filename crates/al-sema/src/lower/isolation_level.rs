//! A value whose declared type is IsolationLevel carries that type into `Format` and into `Evaluate`, so al-builtins tells it by
//! identity (`sysenum::is_declared_isolation_level`) from an Option with the same members. Entry points: `declared_isolation_level`
//! (the one test of the declared type, read by `evaluate_id` too) and `isolation_level_format_arg`.
use super::*;

impl Lowerer<'_> {
    /// The expression's declared type is IsolationLevel: a literal `IsolationLevel::X`, a variable, `Record.ReadIsolation` or
    /// `RecordRef.ReadIsolation`. An Option declared with the same members is not.
    pub(super) fn declared_isolation_level(&self, a: &SyntaxNode) -> bool {
        matches!(self.ty_of(a), Ty::Builtin(n) if n.eq_ignore_ascii_case("IsolationLevel"))
    }

    /// The value argument `value` of `Format` (`System.Format#1`), lowered from `a`: wrapped in `System.FromIsolationLevel#1` when
    /// its declared type is IsolationLevel, which al-builtins `format::isolation_level_text` is gated on
    /// (corpus:"LT AX Format Option"/IsolationLevel_Format, format-evaluate/AxFormatOption.al:221-227).
    pub(super) fn isolation_level_format_arg(&self, id: &str, a: &SyntaxNode, value: ir::Expr) -> L<ir::Expr> {
        if id != "System.Format#1" || !self.declared_isolation_level(a) {
            return Ok(value);
        }
        Ok(ir::Expr::Builtin {
            id: super::call::builtin_id("System.FromIsolationLevel#1")?,
            receiver: None,
            args: vec![ir::Arg::Value(value)],
            ret_used: true,
        })
    }
}
