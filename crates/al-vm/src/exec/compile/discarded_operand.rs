//! The instructions of `C or O` and `O or C` where `C` compares a record field with another field or a literal: the
//! comparison as one `AuxSite::HeldBackCompare`, then `O`, then `AuxSite::HeldBackOr`. The operands run in their order and
//! each once, as for any `or`; the two sites let a read of an unmeasured xRec field wait for `O`
//! (`records/discarded_xrec_read.rs` owns the rule and its citations). Every other expression keeps its instructions.

use super::*;

/// One operand of the comparison: a field of the record in a local or global variable, or a literal.
enum Side<'a> {
    Local(usize, usize),
    Global(usize, usize),
    Literal(&'a ir::Expr),
}

fn side(e: &ir::Expr) -> Option<Side<'_>> {
    match e {
        ir::Expr::Load(ir::Place::Field(base, pos)) => match **base {
            ir::Place::Local(i) => Some(Side::Local(i, *pos)),
            ir::Place::Global(i) => Some(Side::Global(i, *pos)),
            _ => None,
        },
        ir::Expr::Const(_) => Some(Side::Literal(e)),
        _ => None,
    }
}

/// The comparison `e`, when it has the shape: an operator of comparison, both operands of [`side`], one of them a field.
fn comparison(e: &ir::Expr) -> Option<(ir::BinOp, Side<'_>, Side<'_>)> {
    use ir::BinOp as B;
    let ir::Expr::Binary(op @ (B::Eq | B::Ne | B::Lt | B::Le | B::Gt | B::Ge), l, r) = e else {
        return None;
    };
    let (l, r) = (side(l)?, side(r)?);
    (!matches!((&l, &r), (Side::Literal(_), Side::Literal(_)))).then_some((*op, l, r))
}

impl<'a> Compiler<'a> {
    /// `l or r` into `d` when exactly one operand is a [`comparison`]; false (nothing emitted) for every other expression.
    pub(super) fn discarded_operand(&mut self, op: ir::BinOp, l: &'a ir::Expr, r: &'a ir::Expr, d: u16) -> R<bool> {
        if op != ir::BinOp::Or {
            return Ok(false);
        }
        let (held, other) = match (comparison(l), comparison(r)) {
            (Some(c), None) => {
                let held = self.held_back_compare(c)?;
                (held, self.expr_any(r)?)
            }
            (None, Some(c)) => {
                let other = self.expr_copy(l)?;
                (self.held_back_compare(c)?, other)
            }
            _ => return Ok(false),
        };
        self.aux(AuxSite::HeldBackOr { other }, d, held);
        Ok(true)
    }

    /// The comparison into a new temporary: its value, or `Value::Unknown` when a read of it is held back.
    fn held_back_compare(&mut self, (op, l, r): (ir::BinOp, Side<'a>, Side<'a>)) -> R<u16> {
        let (left, left_pos) = self.side_reg(l)?;
        let (right, right_pos) = self.side_reg(r)?;
        let d = self.alloc()?;
        self.aux(
            AuxSite::HeldBackCompare {
                op,
                left_pos,
                right,
                right_pos,
            },
            d,
            left,
        );
        Ok(d)
    }

    /// The register of the record (and the field) or of the literal.
    fn side_reg(&mut self, s: Side<'a>) -> R<(u16, Option<usize>)> {
        match s {
            Side::Local(i, pos) => Ok((u16::try_from(i).map_err(|_| ())?, Some(pos))),
            Side::Global(i, pos) => {
                let d = self.alloc()?;
                self.emit(Op::LoadGlobal { d, i: i as u32 });
                Ok((d, Some(pos)))
            }
            Side::Literal(e) => Ok((self.expr_any(e)?, None)),
        }
    }
}
