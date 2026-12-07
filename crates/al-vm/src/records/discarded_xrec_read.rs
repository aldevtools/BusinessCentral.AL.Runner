//! A read of an xRec field the runner does not measure ([`XREC_OF_RUNNING_CALL`]) whose value cannot reach the result: the
//! field is compared, and the comparison is an operand of `or` whose other operand is true. The compiler finds the shape
//! (`exec/compile/discarded_operand.rs`); this module owns the rule: which reads it holds back ([`Session::held_back_compare`]) and when
//! the held-back read stays unread ([`joined`]).
//!
//! AL evaluates both operands of `or`, in order (corpus:"Test Type System Contracts"/Boolean_OR_TrueLeftOperand_RightOperandIsStillEvaluated
//! `Boolean_OR_TrueLeftOperand_RightOperandIsStillEvaluated`, corpus:"LT Binary Operators"/P195_Binary_BooleanOperands
//! `or-short-circuit-calls` 2), so both still run here: the field is read, the comparison is built and the other operand runs
//! with every effect. Only the refusal of the unmeasured value waits: with the other operand true, `or` is true for either
//! value of the comparison (corpus:"Test Type System Contracts"/Boolean_TruthTable_ORAndAND `true or false`, `true or true`; corpus:"LT Binary Operators"/P195_Binary_BooleanOperands
//! and corpus:"LT Binary Operators"/P195_Binary_BooleanOperands#'or-ft' `or-ft` Yes), so the value is not observable and nothing refuses. With the other operand false the result is
//! the comparison's value, which is not measured, so it refuses with the mark's own reason, as a read of the field does.
//!
//! Only the pairs of stored values whose comparison cannot raise on any value of the held field ([`measured_pair`]): a
//! Decimal or Integer field beside a Decimal or Integer, a Code field beside a Code or a Text without a lone surrogate half.
//! Every other pair (a Code beside a Guid raises InvalidGuidFormat for a text that is no GUID) reads as main does, and the
//! read refuses. `and` is not admitted: `false and false`, one of the cells it needs, is not pinned.

use super::XREC_OF_RUNNING_CALL;
use crate::Session;
use al_builtins::native::Signal;
use al_builtins::value::Value;

/// The mark of field `pos` of the record `v` when it is an xRec marked [`XREC_OF_RUNNING_CALL`] (the mark whose every field
/// read refuses, `buffer_read_refused`), with the field's stored value; None for every other operand.
fn held_back_mark(v: &Value, pos: Option<usize>) -> Option<(&'static str, Value)> {
    let Value::Record(rc) = v else { return None };
    let why = rc.borrow().unpinned_buffer.filter(|w| *w == XREC_OF_RUNNING_CALL)?;
    Some((why, stored(v, Some(pos?))?))
}

/// The stored value of an operand, before any read: field `pos` of the record `v`, else `v`.
fn stored(v: &Value, pos: Option<usize>) -> Option<Value> {
    match (v, pos) {
        (_, None) => Some(v.clone()),
        (Value::Record(rc), Some(pos)) => rc.borrow().fields.get(pos).cloned(),
        _ => None,
    }
}

/// Whether a comparison of the held field's value `held` with `other` cannot raise on any value of the field: Decimal or
/// Integer with Decimal or Integer, Code with Code or with a Text without a lone surrogate half.
fn measured_pair(held: &Value, other: &Value) -> bool {
    use Value as V;
    match (held, other) {
        (V::Decimal(_) | V::Integer(_), V::Decimal(_) | V::Integer(_)) | (V::Code(_), V::Code(_)) => true,
        (V::Code(_), V::Text(t)) => !t.has_lone(),
        _ => false,
    }
}

impl Session {
    /// The comparison `op` of the operands `l` and `r` under `or` (`exec/compile/discarded_operand.rs`), each `v` itself
    /// without a position, else field `pos` of the record `v`. When a side is a [`held_back_mark`] read and every such side
    /// forms a [`measured_pair`] with the other, those reads give `Value::Unknown` with the mark's reason (after the
    /// connection check a read does) and the comparison is held back ([`compared`]); otherwise every read is the plain
    /// field read, as on main.
    pub(crate) fn held_back_compare(
        &mut self,
        op: al_ir::BinOp,
        (l, l_pos): (Value, Option<usize>),
        (r, r_pos): (Value, Option<usize>),
    ) -> Result<Value, Signal> {
        let (lm, rm) = (held_back_mark(&l, l_pos), held_back_mark(&r, r_pos));
        let admits = |m: &Option<(&str, Value)>, other: Option<Value>| match (m, other) {
            (None, _) => true,
            (Some((_, held)), Some(other)) => measured_pair(held, &other),
            (Some(_), None) => false,
        };
        let hold = (lm.is_some() || rm.is_some()) && admits(&lm, stored(&r, r_pos)) && admits(&rm, stored(&l, l_pos));
        let l = self.held_back_side(l, l_pos, hold.then_some(lm).flatten())?;
        let r = self.held_back_side(r, r_pos, hold.then_some(rm).flatten())?;
        compared(op, &l, &r)
    }

    /// One operand: `Value::Unknown` with the mark's reason for a held read, else `v` without `pos`, else the plain read of
    /// field `pos` of the record `v`.
    fn held_back_side(
        &mut self,
        v: Value,
        pos: Option<usize>,
        held: Option<(&'static str, Value)>,
    ) -> Result<Value, Signal> {
        let Some(pos) = pos else {
            return Ok(v);
        };
        if let (Value::Record(rc), Some((why, _))) = (&v, held) {
            self.connection_check(rc)?;
            return Ok(Value::Unknown(why.into()));
        }
        self.read_record_field(v, pos)
    }
}

/// The comparison `op` of two operands, either of which may be a held-back read: then the comparison is held back too.
fn compared(op: al_ir::BinOp, l: &Value, r: &Value) -> Result<Value, Signal> {
    match (l, r) {
        (Value::Unknown(why), _) | (_, Value::Unknown(why)) => Ok(Value::Unknown(why.clone())),
        _ => Session::binary_op(op, l, r),
    }
}

/// `held or other`, where `held` is the comparison [`compared`] gave: a held-back comparison beside a true `other` is true and
/// stays unread; beside a false one it refuses with the mark's reason. Two plain operands are plain `or`.
pub(crate) fn joined(held: &Value, other: &Value) -> Result<Value, Signal> {
    match held {
        Value::Unknown(why) => match al_builtins::ops::truthy(other)? {
            true => Ok(Value::Boolean(true)),
            false => Err(Signal::unsupported(why.to_string())),
        },
        _ => Session::binary_op(al_ir::BinOp::Or, held, other),
    }
}

#[cfg(test)]
mod tests {
    use super::{XREC_OF_RUNNING_CALL, compared, joined, measured_pair};
    use al_builtins::native::Signal;
    use al_builtins::value::Value;

    fn held() -> Value {
        Value::Unknown(XREC_OF_RUNNING_CALL.into())
    }

    #[test]
    fn a_held_back_comparison_beside_a_true_operand_is_true() {
        assert!(matches!(
            joined(&held(), &Value::Boolean(true)),
            Ok(Value::Boolean(true))
        ));
    }

    #[test]
    fn a_held_back_comparison_beside_a_false_operand_refuses_with_the_mark() {
        match joined(&held(), &Value::Boolean(false)) {
            Err(Signal::Unsupported(why)) => assert_eq!(why.to_string(), XREC_OF_RUNNING_CALL),
            other => panic!("expected the mark's refusal, got {other:?}"),
        }
    }

    #[test]
    fn plain_operands_are_plain_or() {
        assert!(matches!(
            joined(&Value::Boolean(false), &Value::Boolean(false)),
            Ok(Value::Boolean(false))
        ));
        assert!(matches!(
            joined(&Value::Boolean(true), &Value::Boolean(false)),
            Ok(Value::Boolean(true))
        ));
    }

    #[test]
    fn a_held_back_operand_holds_the_comparison_back_and_plain_ones_compare() {
        let five = Value::Integer(5);
        assert!(matches!(
            compared(al_ir::BinOp::Ne, &held(), &five),
            Ok(Value::Unknown(_))
        ));
        assert!(matches!(
            compared(al_ir::BinOp::Ne, &five, &held()),
            Ok(Value::Unknown(_))
        ));
        assert!(matches!(
            compared(al_ir::BinOp::Ne, &five, &five),
            Ok(Value::Boolean(false))
        ));
    }

    #[test]
    fn only_the_measured_pairs_are_held_back() {
        let code = Value::Code("A".into());
        let text = Value::Text("A".into());
        let (int, dec) = (Value::Integer(1), Value::Decimal(1.into()));
        assert!(measured_pair(&dec, &int) && measured_pair(&int, &dec) && measured_pair(&int, &int));
        assert!(measured_pair(&code, &code) && measured_pair(&code, &text));
        // A Code beside a Guid can raise InvalidGuidFormat; a held Text is not measured; mixed kinds keep main's read.
        assert!(!measured_pair(&code, &Value::Guid([0; 16])));
        assert!(!measured_pair(&text, &code));
        assert!(!measured_pair(&code, &int) && !measured_pair(&int, &code));
    }
}
