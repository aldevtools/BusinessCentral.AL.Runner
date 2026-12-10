//! `V := Dec div 1` puts a Decimal in the Variant: `IsDecimal` is true and `IsInteger` false (corpus PR 2099,
//! `Variant_DecimalDiv` of tests/al-language/recordref-fieldref/fieldref-value-convert/FvcVariantIntegerSourcesIntoDate2.al,
//! assumption `decimal-div-integer-type`, al-runner issue 10643). Only the measured shape changes: a declared local Variant
//! assigned a local Decimal `div` an Integer literal. Every other operand pair, sink and place keeps main's Integer.
//! Entry point: `decimal_div_into_variant`.
use super::option_field_variant::VariantPlace;
use super::*;

impl Lowerer<'_> {
    /// `value`, the lowered right side `node` of an assignment to a slot of type `target` at `place`: the quotient
    /// converted to a Decimal when `node` is `<Decimal variable> div <Integer literal>` and the slot is a declared local
    /// Variant; else `value` unchanged.
    pub(crate) fn decimal_div_into_variant(
        &mut self,
        place: VariantPlace,
        target: &Ty,
        node: &SyntaxNode,
        value: ir::Expr,
    ) -> ir::Expr {
        let measured = matches!(place, VariantPlace::DeclaredLocal)
            && matches!(target, Ty::Variant)
            && node.kind() == SyntaxKind::BinExpr
            && matches!(
                &value,
                ir::Expr::Binary(ir::BinOp::IntDiv, l, r)
                    if matches!(**l, ir::Expr::Load(ir::Place::Local(_)))
                        && matches!(**r, ir::Expr::Const(ir::Const::Integer(_)))
            )
            && node
                .children()
                .next()
                .is_some_and(|l| matches!(self.ty_ref(&l), Ty::Decimal));
        if !measured {
            return value;
        }
        self.assume(al_builtins::assumptions::Assumption::DecimalDivIntegerType);
        ir::Expr::Convert(RtType::Decimal, Box::new(value))
    }
}
