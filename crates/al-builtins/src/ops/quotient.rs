//! The quotient `/` of two numbers, and `/`, `div` and `mod` with a Duration on a side.
//!
//! One rule for `/` of a Decimal, an Integer, a BigInteger and a Duration's milliseconds: each side keeps 18 significant
//! digits, then the quotient does (`whole_quotient`). `duration_divide` adds `div` and `mod`, which are exact between two whole
//! numbers (assumption `duration-quotients`).

use super::{Arith, keep_18_digits};
use crate::assumptions::{Assumption, assume};
use crate::native::{Signal, raise};
use crate::value::Value;
use rust_decimal::Decimal;
use rust_decimal::prelude::ToPrimitive;

/// A quotient keeps 18 significant digits, rounded at the last one
/// (corpus:"Probe Date Round Format"/Decimal_Division_KeepsEighteenSignificantDigits), and carries no
/// trailing zeros (corpus:"LT ScT Int Arith"/Integer_DivisionResult `value 3.5`). One past the range of a
/// Decimal is `decimal_overflow::past_decimal_range`'s; one whose round-up passes it, `quotient_at_limit`'s.
fn quotient((l, a): (&Value, Decimal), (r, b): (&Value, Decimal)) -> Result<Decimal, Signal> {
    let Some(q) = a.checked_div(b) else {
        return Err(super::decimal_overflow::past_decimal_range(Arith::Div, (l, a), (r, b)));
    };
    q.round_sf_with_strategy(18, rust_decimal::RoundingStrategy::MidpointAwayFromZero)
        .map(|q| q.normalize())
        .or_else(|| super::decimal_overflow::quotient_at_limit((l, a), (r, b), q))
        .ok_or_else(|| Signal::Unsupported("decimal overflow".into()))
}

/// The quotient of `l` and `r` (their values `a` and `b`): a whole number of up to 19 digits (a BigInteger, a Duration's milliseconds)
/// is first kept to 18, so `9223372036854775807L / 2` is 4611686018427387910 and `/ 3` is 3074457345618258600
/// (corpus:"FLN Quotient Digits"/BigInteger_Quotients_1, corpus:"FLN Quotient Digits"/Duration_Quotients_1).
pub(super) fn whole_quotient((l, a): (&Value, Decimal), (r, b): (&Value, Decimal)) -> Result<Decimal, Signal> {
    let kept = |v: &Value, d: Decimal| match v {
        Value::BigInteger(_) | Value::Duration(_) => keep_18_digits(d),
        _ => d,
    };
    quotient((l, kept(l, a)), (r, kept(r, b)))
}

/// `/`, `div` and `mod` where a side is a Duration and the other a number or a Duration; `None` for any other operation or operand.
/// - `/`: `whole_quotient`, a Decimal (`90000 ms / 7` is 12857.1428571428571; only assigning it to a Duration raises,
///   corpus:"LT P85 Duration Arith"/Duration_Arithmetic, corpus:"LT Binary DateTime Ops").
/// - `div` and `mod` of whole numbers are exact. `mod` is a BigInteger, which formats without separators
///   (corpus:"LT DtT Arithmetic"/Duration_Arithmetic `A mod 1000000`). `div` of two Durations is a BigInteger
///   (corpus:"LT Dur Div Dur Overflow"/Div_Duration_QuotientDoesNotFit); any other `div` is a Decimal of the exact
///   quotient kept to 18 digits.
/// - `div` and `mod` with a Decimal: both sides are kept to 18 digits first and the result is a Decimal. `div` keeps the
///   quotient to 18 digits and then truncates it (types/duration/DurationDivModLargeQuotient.al `DurE18 div 2.0`).
///
/// A zero divisor raises with a Duration left of an Integer, a BigInteger or a Duration, and for `/` by a Decimal
/// (corpus:"LT Dur Div Duration", its _ZeroDivisor tests); no other shape with a zero divisor is measured.
///
/// `pinned_by_operands` are the shapes that need no assumption. A `/` outside them runs only for the operands
/// `duration-quotients` measures; the rest answer `None`, which refuses. An Option arrives here as an Integer.
pub(super) fn duration_divide(op: Arith, l: &Value, r: &Value) -> Option<Result<Value, Signal>> {
    let durations = [l, r].iter().filter(|v| matches!(v, Value::Duration(_))).count();
    if durations == 0 || !matches!(op, Arith::Div | Arith::IntDiv | Arith::Mod) {
        return None;
    }
    let (a, b) = (number(l)?, number(r)?);
    let pinned_by_operands = matches!(l, Value::Duration(_))
        && (matches!(r, Value::Integer(_) | Value::BigInteger(_) | Value::Duration(_))
            || (op == Arith::Div && matches!(r, Value::Decimal(_))));
    // No cell divides by zero in any other shape: they keep the refusal.
    if b.is_zero() {
        return pinned_by_operands.then(|| raise("Attempted to divide by zero.", "AL:DivideByZero"));
    }
    if op == Arith::Div && !pinned_by_operands {
        // types/duration/DurationDivModLargeQuotient.al: `90000 / DurH19`, `Dec2 / DurH19`, `DurH19 / Chr`, `DurH19 / Byt`.
        let measured = matches!(
            (l, r),
            (Value::Integer(_) | Value::Decimal(_), Value::Duration(_))
                | (Value::Duration(_), Value::Char(_) | Value::Byte(_))
        );
        if !measured {
            return None;
        }
        assume(Assumption::DurationQuotients);
    }
    if op == Arith::Div {
        return Some(whole_quotient((l, a), (r, b)).map(Value::Decimal));
    }
    if matches!(l, Value::Decimal(_)) || matches!(r, Value::Decimal(_)) {
        assume(Assumption::DurationQuotients);
        let (a, b) = (keep_18_digits(a), keep_18_digits(b));
        let result = if op == Arith::IntDiv {
            a.checked_div(b).map(|q| keep_18_digits(q).trunc())
        } else {
            a.checked_rem(b)
        };
        return Some(
            result
                .map(Value::Decimal)
                .ok_or_else(|| Signal::Unsupported("decimal overflow".into())),
        );
    }
    let (a, b) = (a.to_i64()?, b.to_i64()?);
    let whole = if op == Arith::IntDiv {
        a.checked_div(b)
    } else {
        a.checked_rem(b)
    };
    let Some(whole) = whole else {
        return Some(Err(Signal::Unsupported(
            "Duration overflow (error text not pinned yet)".into(),
        )));
    };
    let quotient = (op == Arith::IntDiv && durations == 1).then(|| keep_18_digits(Decimal::from(whole)));
    if !(pinned_by_operands && quotient.is_none_or(|q| q == Decimal::from(whole))) {
        assume(Assumption::DurationQuotients);
    }
    Some(Ok(quotient.map_or(Value::BigInteger(whole), Value::Decimal)))
}

/// The number a Duration, a whole number or a Decimal counts as next to a Duration.
fn number(v: &Value) -> Option<Decimal> {
    match v {
        Value::Duration(ms) => Some(Decimal::from(*ms)),
        other => super::as_decimal(other),
    }
}

#[cfg(test)]
mod tests {
    use super::super::{Arith, arith};
    use crate::value::Value;
    use rust_decimal::Decimal;

    const MAX: i64 = 9_223_372_036_854_775_807;
    const B62P1: i64 = 4_611_686_018_427_387_905;

    fn text(op: Arith, l: Value, r: Value) -> String {
        match arith(op, &l, &r) {
            Ok(Value::Decimal(d)) => format!("Decimal {d}"),
            Ok(Value::BigInteger(n)) => format!("BigInteger {n}"),
            other => format!("{other:?}"),
        }
    }

    /// A `/` shape no cell measures keeps the refusal; a tiny Decimal divisor refuses and does not panic.
    #[test]
    fn a_duration_quotient_that_no_cell_measures_refuses() {
        use Value::{BigInteger as Big, Duration as Dur, Integer as Int};
        for (op, l, r) in [
            (Arith::Div, Big(2), Dur(7)),
            (Arith::Div, Value::Byte(2), Dur(7)),
            (Arith::Div, Value::Char(2), Dur(7)),
            (Arith::Div, Int(2), Dur(0)),
            // No cell divides by zero in these, and main refused them.
            (Arith::IntDiv, Int(2), Dur(0)),
            (Arith::Mod, Dur(7), Value::Char(0)),
            (Arith::IntDiv, Dur(7), Value::Decimal(Decimal::ZERO)),
            (Arith::IntDiv, Dur(MAX), Value::Decimal(Decimal::new(1, 28))),
        ] {
            assert!(
                matches!(arith(op, &l, &r), Err(crate::native::Signal::Unsupported(_))),
                "{op:?} {l:?} {r:?}"
            );
        }
    }

    /// The matrix of issue 11715: a Duration of 19 digits next to each kind of number, on either side
    /// (types/duration/DurationDivModLargeQuotient.al, the corpus file of assumption `duration-quotients`).
    #[test]
    fn a_duration_of_19_digits_divides_exactly_by_a_whole_number_and_by_18_digits_next_to_a_decimal() {
        use Arith::{Div, IntDiv, Mod};
        use Value::{BigInteger as Big, Duration as Dur, Integer as Int};
        let dec = |m: i64, scale: u32| Value::Decimal(Decimal::new(m, scale));
        for (op, l, r, expected) in [
            (IntDiv, Dur(MAX), Int(2), "Decimal 4611686018427387900"),
            (Mod, Dur(MAX), Int(2), "BigInteger 1"),
            (IntDiv, Dur(B62P1), Int(1), "Decimal 4611686018427387910"),
            (IntDiv, Dur(MAX), Big(2), "Decimal 4611686018427387900"),
            (IntDiv, Big(MAX), Dur(2), "Decimal 4611686018427387900"),
            (Mod, Big(MAX), Dur(2), "BigInteger 1"),
            (IntDiv, Dur(MAX), dec(20, 1), "Decimal 4611686018427387910"),
            (
                IntDiv,
                Dur(999_999_999_999_999_999),
                dec(20, 1),
                "Decimal 500000000000000000",
            ),
            (Mod, Dur(MAX), dec(1_000_000, 1), "Decimal 75810.0"),
            (Mod, Dur(MAX), Int(100_000), "BigInteger 75807"),
            (IntDiv, Dur(MAX), Dur(2), "BigInteger 4611686018427387903"),
            (IntDiv, Int(2), Dur(MAX), "Decimal 0"),
            (Mod, Int(2), Dur(MAX), "BigInteger 2"),
            (Mod, dec(25, 1), Dur(MAX), "Decimal 2.5"),
            (IntDiv, Dur(-MAX), Int(2), "Decimal -4611686018427387900"),
            (Div, Dur(MAX), Int(-2), "Decimal -4611686018427387910"),
            (Div, Big(MAX), Int(3), "Decimal 3074457345618258600"),
        ] {
            let shape = format!("{op:?} {l:?} {r:?}");
            assert_eq!(text(op, l, r), expected, "{shape}");
        }
    }
}
