//! `div` and `mod` where BC types the result from the two operand types and the general `arith` answers another type or
//! refuses. Entry point: `div_mod_typed`.
//!
//! The rule, measured over every pair of Integer, BigInteger, Decimal, Char, Byte, Option, Enum and Duration operands and
//! the literals `7`, `7L` and `7.0` on every measured major (corpus pull request 2110, branch `probe-10643-div-mod-type-matrix`,
//! tests/al-language/types/operators-expressions/div-mod-result-type/, assumption `div-mod-result-type`): Char, Byte, Option
//! and Enum act as Integer.
//! - `div`: Decimal if an operand is Decimal; else BigInteger if both are Durations; else Decimal if one is a Duration; else
//!   BigInteger if an operand is BigInteger; else Integer. The quotient is truncated toward zero.
//! - `mod`: Decimal if an operand is Decimal; else BigInteger if an operand is BigInteger or a Duration; else Integer. The
//!   remainder has the dividend's sign.
//! - A zero divisor raises `AL:DivideByZero` in every pair; an Integer or BigInteger quotient past its range raises
//!   `AL:Overflow` (`MinValue div -1`: DivMod cells `Div_IntMinByMinusOne_Variant`, `Div_BigMinByMinusOne_Variant`,
//!   TypedSinks4.al:36, :52).
//!
//! Only the lowering sends a pair here (al-sema `check::div_mod_type::typed_route`); an operand of another kind goes to
//! `arith` as it came.

use super::{Arith, arith, keep_18_digits};
use crate::native::{Signal, raise};
use crate::value::Value;
use rust_decimal::Decimal;

/// An operand as the rule reads it.
#[derive(Clone, Copy)]
enum Num {
    Integer(i64),
    Big(i64),
    Decimal(Decimal),
    Duration(i64),
}

fn num(v: &Value) -> Option<Num> {
    Some(match v {
        Value::Integer(i) => Num::Integer(i64::from(*i)),
        Value::Byte(b) => Num::Integer(i64::from(*b)),
        Value::Char(c) => Num::Integer(i64::from(*c)),
        Value::Option(n, _) | Value::Enum(_, n) => Num::Integer(i64::from(*n)),
        Value::BigInteger(i) => Num::Big(*i),
        Value::Decimal(d) => Num::Decimal(*d),
        Value::Duration(ms) => Num::Duration(*ms),
        _ => return None,
    })
}

fn whole(n: Num) -> i64 {
    match n {
        Num::Integer(i) | Num::Big(i) | Num::Duration(i) => i,
        Num::Decimal(_) => 0,
    }
}

/// `l div r` or `l mod r` (`op` is `Arith::IntDiv` or `Arith::Mod`) with the result type of the rule above.
pub fn div_mod_typed(op: Arith, l: &Value, r: &Value) -> Result<Value, Signal> {
    let (Some(a), Some(b)) = (num(l), num(r)) else {
        return arith(op, l, r);
    };
    let decimal = matches!(a, Num::Decimal(_)) || matches!(b, Num::Decimal(_));
    let big = matches!(a, Num::Big(_)) || matches!(b, Num::Big(_));
    let durations = [a, b].iter().filter(|n| matches!(n, Num::Duration(_))).count();
    if decimal {
        // A BigInteger beside a Decimal is first kept to 18 significant digits, as `arith` does for any Decimal operation.
        let dec = |n: Num| match n {
            Num::Decimal(d) => d,
            Num::Big(i) => keep_18_digits(Decimal::from(i)),
            other => Decimal::from(whole(other)),
        };
        let (x, y) = (dec(a), dec(b));
        if y.is_zero() {
            return divide_by_zero();
        }
        let q = match op {
            Arith::Mod => x.checked_rem(y),
            _ => x.checked_div(y).map(|q| q.trunc()),
        };
        // The shapes clean corpus cases pin, `Format(D div 2)` and others (al-sema `div_pinned_by_clean_case`), has no mark at
        // lowering. Its pin holds inside Int32, where the Integer path main took and the Decimal path give the same text; a
        // quotient outside it is the Decimal text where main overflowed (FormatQuotientDiv2.al, FormatQuotientDiv0p5.al,
        // FormatQuotientLit.al of corpus pull request 2110), so the mark is set when such a quotient is made.
        if op != Arith::Mod && q.is_some_and(|q| i32::try_from(q.trunc().mantissa() / 10i128.pow(q.scale())).is_err()) {
            crate::assumptions::assume(crate::assumptions::Assumption::DivModResultType);
        }
        return q
            .map(Value::Decimal)
            .ok_or_else(|| super::decimal_overflow::past_decimal_range(op, (l, x), (r, y)));
    }
    let (x, y) = (whole(a), whole(b));
    if y == 0 {
        return divide_by_zero();
    }
    let n = if op == Arith::Mod {
        x.checked_rem(y)
    } else {
        x.checked_div(y)
    };
    let Some(n) = n else {
        if op == Arith::Mod {
            return Err(Signal::Unsupported(
                "mod of the BigInteger minimum and -1 (not measured)".into(),
            ));
        }
        return overflow();
    };
    // BigInteger: `mod` with a BigInteger or a Duration; `div` of two Durations, else with a BigInteger and no Duration.
    // Decimal: `div` with one Duration. Integer: the rest.
    let big_result = if op == Arith::Mod {
        big || durations > 0
    } else {
        durations == 2 || (durations == 0 && big)
    };
    if big_result {
        Ok(Value::BigInteger(n))
    } else if op != Arith::Mod && durations == 1 {
        Ok(Value::Decimal(Decimal::from(n)))
    } else {
        i32::try_from(n).map(Value::Integer).or_else(|_| overflow())
    }
}

fn divide_by_zero() -> Result<Value, Signal> {
    raise("Attempted to divide by zero.", "AL:DivideByZero")
}

fn overflow() -> Result<Value, Signal> {
    raise("Arithmetic operation resulted in an overflow.", "AL:Overflow")
}

#[cfg(test)]
mod tests {
    use super::*;

    fn dec(s: &str) -> Value {
        Value::Decimal(s.parse().unwrap())
    }

    fn d(s: &str) -> String {
        format!("Decimal {s}")
    }

    fn run(op: Arith, l: Value, r: Value) -> String {
        show(&div_mod_typed(op, &l, &r).unwrap())
    }

    fn show(v: &Value) -> String {
        match v {
            Value::Integer(i) => format!("Integer {i}"),
            Value::BigInteger(i) => format!("BigInteger {i}"),
            Value::Decimal(d) => format!("Decimal {d}"),
            _ => "other".into(),
        }
    }

    #[test]
    fn div_has_the_result_type_of_the_operands() {
        use Arith::IntDiv;
        assert_eq!(run(IntDiv, dec("7.5"), Value::Integer(2)), d("3"));
        assert_eq!(run(IntDiv, Value::Integer(-7), dec("2")), d("-3"));
        assert_eq!(run(IntDiv, Value::Duration(7), Value::Duration(2)), "BigInteger 3");
        assert_eq!(run(IntDiv, Value::Duration(7), Value::Byte(2)), d("3"));
        assert_eq!(run(IntDiv, Value::Integer(7), Value::Duration(2)), d("3"));
        assert_eq!(run(IntDiv, Value::Enum(0, 7), Value::Char(2)), "Integer 3");
        // A quotient past the Integer range stays a Decimal: it is the Decimal that BC divides.
        assert_eq!(run(IntDiv, dec("3000000000"), Value::Integer(1)), d("3000000000"));
    }

    #[test]
    fn mod_has_the_result_type_of_the_operands() {
        use Arith::Mod;
        assert_eq!(run(Mod, Value::Integer(7), Value::Duration(2)), "BigInteger 1");
        assert_eq!(run(Mod, Value::Duration(7), dec("2")), d("1"));
        assert_eq!(run(Mod, Value::Duration(-7), Value::Byte(2)), "BigInteger -1");
        assert_eq!(run(Mod, Value::Char(7), Value::Enum(0, 2)), "Integer 1");
    }

    #[test]
    fn zero_divisor_and_overflow_raise() {
        for (l, r) in [
            (dec("7"), Value::Integer(0)),
            (Value::Integer(7), Value::Duration(0)),
            (Value::Duration(7), dec("0")),
            (Value::Enum(0, 7), Value::Char(0)),
        ] {
            for op in [Arith::IntDiv, Arith::Mod] {
                let Err(Signal::Error(e)) = div_mod_typed(op, &l, &r) else {
                    panic!("no error for {l:?} {op:?} {r:?}");
                };
                assert_eq!(
                    (e.message.as_str(), e.code.as_str()),
                    ("Attempted to divide by zero.", "AL:DivideByZero")
                );
            }
        }
        let Err(Signal::Error(e)) = div_mod_typed(Arith::IntDiv, &Value::BigInteger(i64::MIN), &Value::Duration(-1))
        else {
            panic!("no overflow");
        };
        assert_eq!(e.code, "AL:Overflow");
    }

    /// `mod` of the BigInteger minimum and -1 is refused, not answered (the one pair `checked_rem` cannot answer).
    #[test]
    fn mod_of_the_big_integer_minimum_and_minus_one_is_refused() {
        let r = div_mod_typed(Arith::Mod, &Value::BigInteger(i64::MIN), &Value::BigInteger(-1));
        assert!(matches!(r, Err(Signal::Unsupported(_))));
    }
}
