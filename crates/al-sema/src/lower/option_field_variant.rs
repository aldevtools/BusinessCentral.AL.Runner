//! An Option field with an OptionCaption put into a Variant keeps its captions, as `Format` of the field shows them: a
//! Variant then formats as the caption in formats 0 and 1 (corpus PR 1861, format-evaluate/OptionEnumTextConversion.al:147-205,
//! assumption `variant-of-option-field-caption`). The Variant holds the value with both lists (`Variant.FromOptionField#1`);
//! the run marks the assumption only where a reader reads a caption (al-builtins `conv::option_field_variant`). Entry point:
//! `option_field_into_variant`.
use super::*;

impl Lowerer<'_> {
    /// `value`, the lowered `node`, for a slot of type `target`: an Option field named directly (not one of its members) whose
    /// literal OptionCaption has an entry per member and differs from them, assigned to a Variant or handed to a by-value Variant
    /// parameter, carries the captions (`format_option_field`, the plain form) next to its member names; the value keeps its
    /// ordinal. Every other value and target is `value` unchanged.
    pub(crate) fn option_field_into_variant(&mut self, target: &Ty, node: &SyntaxNode, value: ir::Expr) -> L<ir::Expr> {
        if !matches!(target, Ty::Variant) || node.kind() == SyntaxKind::ScopeExpr {
            return Ok(value);
        }
        if !matches!(
            self.option_field_captions(node),
            Some((_, super::stmt::OptionCaptions::Caption))
        ) {
            return Ok(value);
        }
        Ok(ir::Expr::Builtin {
            id: super::call::builtin_id("Variant.FromOptionField#1")?,
            receiver: None,
            args: vec![
                ir::Arg::Value(self.format_option_field(true, false, node)?),
                ir::Arg::Value(value),
            ],
            ret_used: true,
        })
    }

    /// `value`, the lowered argument `node`, converted for a by-value parameter of type `target`, with the captions of
    /// [`Self::option_field_into_variant`].
    pub(crate) fn converted_arg(&mut self, target: &Ty, node: &SyntaxNode, value: ir::Expr) -> L<ir::Expr> {
        let value = self.option_field_into_variant(target, node, value)?;
        self.convert_arg(target, self.ty_ref(node), value)
    }

    /// `value`, the lowered right side `node` of an assignment, converted for a target of type `target`, with the captions of
    /// [`Self::option_field_into_variant`].
    pub(crate) fn converted_assigned(&mut self, target: &Ty, node: &SyntaxNode, value: ir::Expr) -> L<ir::Expr> {
        let value = self.option_field_into_variant(target, node, value)?;
        self.convert_assigned(target, self.ty_ref(node), value)
    }
}
