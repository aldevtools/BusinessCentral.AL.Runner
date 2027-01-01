//! A value whose declared type is IsolationLevel, from a source the pins measure, carries that type into `Format` and into
//! `Evaluate`, so al-builtins tells it by identity (`sysenum::is_declared_isolation_level`) from an Option with the same members.
//! Entry points: `declared_isolation_level` (the one test of the type and the source, read by `evaluate_id` too),
//! `format_value_arg`, and `is_field_class` with `from_field_class`, which mark a FieldClass value the same way.
use super::*;
use al_syntax::ast::NodeText;

impl Lowerer<'_> {
    /// The expression's declared type is IsolationLevel and it is one of the sources the pins measure: a literal
    /// `IsolationLevel::X` (corpus:"LT AX Format Option"/IsolationLevel_Format), a variable or parameter by name (corpus:"LT PnA PlatformOptions"/Il, corpus:"LT PnA PlatformOptions"/IsolationLevel_Members;
    /// corpus:"W4 Platform Option Tests"/TryEvalIsolation), `Record.ReadIsolation` (corpus:"LT CV Read Isolation Tests"/GetterAfterRecordOperations, corpus:"LT RcB Meta Test"/ReadIsolation_Assign)
    /// or `RecordRef.ReadIsolation` (corpus:"LT P92 ReadIsolation"/ReadIsolation_AllLevels). A return value, an array element and
    /// an Option declared with the same members are not.
    pub(super) fn declared_isolation_level(&self, a: &SyntaxNode) -> bool {
        let named =
            |n: &dyn std::fmt::Display, name: &str| n.to_string().trim().trim_matches('"').eq_ignore_ascii_case(name);
        matches!(self.ty_of(a), Ty::Builtin(n) if n.eq_ignore_ascii_case("IsolationLevel"))
            && match a.kind() {
                SyntaxKind::ScopeExpr => a
                    .first_child()
                    .is_some_and(|q| q.kind() == SyntaxKind::NameRef && named(&q, "IsolationLevel")),
                SyntaxKind::NameRef => matches!(self.res(a), Some(Res::Local(_) | Res::Global(_))),
                SyntaxKind::MemberExpr => {
                    a.last_child_or_token().is_some_and(|m| named(&m, "ReadIsolation"))
                        && a.first_child().is_some_and(|r| {
                            matches!(self.ty_of(&r), Ty::Record { .. })
                                || matches!(self.ty_of(&r), Ty::Builtin(n) if n.eq_ignore_ascii_case("RecordRef"))
                        })
                }
                _ => false,
            }
    }

    /// The value argument `a` of any other builtin, a `Joker` one among them (`XmlElement.Create`, `Add`): a FieldClass
    /// value leaves its declared type here, as at `Format` and at a Variant.
    pub(super) fn builtin_value_arg(&mut self, a: &SyntaxNode) -> L<ir::Expr> {
        let value = self.expr(a)?;
        if is_field_class(&self.ty_of(a)) {
            return from_field_class(value);
        }
        Ok(value)
    }

    /// The value argument `a` of `Format` (`System.Format#1` or `#2`, arguments `args`): an Option field with its captions
    /// (`format_option_field`), then wrapped in `System.FromIsolationLevel#1` for `System.Format#1` when `declared_isolation_level`
    /// holds, which al-builtins `format::isolation_level_text` is gated on
    /// (corpus:"LT AX Format Option"/IsolationLevel_Format, corpus:"LT AX Format Option"/IsolationLevel_Format).
    pub(super) fn format_value_arg(&mut self, id: &str, args: &[SyntaxNode], a: &SyntaxNode) -> L<ir::Expr> {
        let number9 = args.len() == 3 && args[1].text_string().trim() == "0" && args[2].text_string().trim() == "9";
        let value = self.format_option_field(args.len() == 1, number9, a)?;
        if is_field_class(&self.ty_of(a)) {
            return from_field_class(value);
        }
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

/// Whether the declared type is the platform FieldClass (never an Option with the same members).
pub(super) fn is_field_class(ty: &Ty) -> bool {
    matches!(ty, Ty::Builtin(n) if n.eq_ignore_ascii_case("FieldClass"))
}

/// A FieldClass value with the shared member list of its type (`sysenum::field_class_members`), which keeps its name in
/// `Format` numbers 2 and 9. For `Format` and for a value going into a Variant.
pub(super) fn from_field_class(value: ir::Expr) -> L<ir::Expr> {
    Ok(ir::Expr::Builtin {
        id: super::call::builtin_id("System.FromFieldClass#1")?,
        receiver: None,
        args: vec![ir::Arg::Value(value)],
        ret_used: true,
    })
}
