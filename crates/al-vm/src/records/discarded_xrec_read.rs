//! A read of an xRec field the runner does not measure ([`XREC_OF_RUNNING_CALL`]) whose value cannot reach the result: the
//! field is compared, and the comparison is an operand of `or` whose other operand is true. The compiler finds the shape
//! (`exec/compile/discarded_operand.rs`); this module owns the rule: which reads it holds back ([`Session::held_back_side`]) and when
//! the held-back read stays unread ([`joined`]).
//!
//! AL evaluates both operands of `or`, in order (types/TestTypeSystemContracts.al:204-219
//! `Boolean_OR_TrueLeftOperand_RightOperandIsStillEvaluated`, operators-expressions/ExpressionBinaryOperators.al:230 and :257
//! `or-short-circuit-calls` 2), so both still run here: the field is read, the comparison is built and the other operand runs
//! with every effect. Only the refusal of the unmeasured value waits: with the other operand true, `or` is true for either
//! value of the comparison (TestTypeSystemContracts.al:147-148 `true or false`, `true or true`; ExpressionBinaryOperators.al:213
//! and :241 `or-ft` Yes), so the value is not observable and nothing refuses. With the other operand false the result is
//! the comparison's value, which is not measured, so it refuses with the mark's own reason, as a read of the field does.
//!
//! Only the shapes whose comparison cannot raise on any value: two operands of the field's kind, Decimal, Integer or Code
//! ([`held_back_kind`]). `and` is not admitted: `false and false`, one of the cells it needs, is not pinned.

use super::{Rec, XREC_OF_RUNNING_CALL, buffer_read_refused};
use crate::Session;
use al_builtins::native::Signal;
use al_builtins::value::Value;

/// Whether field `pos` of `rec` is a read this rule holds back: `rec` is an xRec marked [`XREC_OF_RUNNING_CALL`] (the mark
/// whose every field read refuses, `buffer_read_refused`) and the field's kind is one of [`held_back_kind`].
fn held_back_mark(rec: &Rec, pos: usize) -> Option<&'static str> {
    let why = buffer_read_refused(rec).filter(|w| *w == XREC_OF_RUNNING_CALL)?;
    held_back_kind(rec.borrow().fields.get(pos)?).then_some(why)
}

/// The kinds whose comparison operators cannot raise on any two values of the kind: Decimal, Integer and Code.
fn held_back_kind(v: &Value) -> bool {
    matches!(v, Value::Decimal(_) | Value::Integer(_) | Value::Code(_))
}

impl Session {
    /// One operand of a comparison under `or` (`exec/compile/discarded_operand.rs`): `v` itself without `pos`, else field
    /// `pos` of the record `v`. A read [`held_back_mark`] admits gives `Value::Unknown` with the mark's reason, for
    /// [`compared`] and [`joined`] alone; every other read is the plain field read.
    pub(crate) fn held_back_side(&mut self, v: Value, pos: Option<usize>) -> Result<Value, Signal> {
        let Some(pos) = pos else {
            return Ok(v);
        };
        if let Value::Record(rc) = &v {
            self.connection_check(rc)?;
            if let Some(why) = held_back_mark(rc, pos) {
                return Ok(Value::Unknown(why.into()));
            }
        }
        self.read_record_field(v, pos)
    }
}

/// The comparison `op` of two operands, either of which may be a held-back read: then the comparison is held back too.
pub(crate) fn compared(op: al_ir::BinOp, l: &Value, r: &Value) -> Result<Value, Signal> {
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
    use super::{XREC_OF_RUNNING_CALL, compared, joined};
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
}
