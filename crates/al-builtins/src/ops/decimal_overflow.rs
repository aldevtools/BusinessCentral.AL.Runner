//! A Decimal at the limit of the type: the overflow error of `+`, `-`, `*` and `/` past it, the 18 significant digits
//! a result or a literal keeps at it, and the range of a record field it is written to (issue 9267). Entry points:
//! `sum_difference_product`, `kept_result`, `past_decimal_range`, `quotient_at_limit`, `literal_at_limit`,
//! `held_at_limit`, `field_write_range`.
//!
//! Pinned: `Dec := 79228162514264337593543950335.0` (the largest .NET Decimal) holds [`MAX18`]
//! (corpus:"LT JsT Value Setters"/SetValueNumbers, corpus:"LT JsT Value Setters"/SetValueNumbers#'decimal_big' `decimal_big`), and that Decimal times the Integer 10 raises
//! `Value was either too large or too small for a Decimal.` (AL:Overflow; corpus:"LT PnB Runtime Errors"/Arithmetic_ErrorTexts,
//! corpus:"LT PnB Runtime Errors"/Arithmetic_ErrorTexts `decimalOverflow`). The rest is measured on every supported major by corpus pull request 1630 (merged as
//! 3eeda76e, tests/al-language/types/decimal-integer/DecimalOverflowCells.al) and corpus pull request 1669 (open, at
//! c67f59c1, tests/al-language/types/decimal-integer/DecimalOverflowMore.al), cited by cell name because the open
//! file's lines may move. It runs through three assumption entries:
//! - `decimal-overflow-past-limit`: the overflow error for the (operator, operand types, signs) triples the cells
//!   measure, each from the smallest result its own cells measure (`triples.rs`). Every other result past the range
//!   keeps main's refusal.
//! - `decimal-limit-rounds-down`: a value whose 18-digit round-up passes the largest .NET Decimal holds [`MAX18`] with
//!   its sign: a literal, and the measured sums, products and quotients ([`measured_round_down`]). Every other result
//!   there keeps main's value.
//! - `decimal-field-write-range`: a Decimal past the range of a record Decimal field raises the range error at every
//!   write; the writes the cells measure carry no mark (`field_range.rs`).
//!
//! Kept as main gives it: two Decimal literals in one binary expression, which BC folds at full precision before it
//! keeps 18 digits, as main does (`79228162514264337593543950335.0 - 79228162514264337500000000000.0` is 93543950335 on
//! both; al-vm `Op::ConstBesideLiteral` keeps main's value against the literal rule here). Out of scope:
//! `<the .NET-maximum literal> * 10`, which BC does not compile (AL0371, issue 9520).

mod exact;
mod field_range;
mod triples;

pub use field_range::{
    FieldProperty, FieldRecord, FieldWrite, VarStore, WrittenField, field_write_range, past_field_range,
    stored_range_error,
};
pub(crate) use field_range::{PAST_995, stream_write_range};

use super::Arith;
use crate::assumptions::{Assumption, assume};
use crate::native::Signal;
use crate::value::Value;
use rust_decimal::{Decimal, RoundingStrategy};

/// The largest Decimal of 18 significant digits, 79228162514264337500000000000: the value BC holds for the literal
/// 79228162514264337593543950335.0 (corpus:"LT JsT Value Setters"/SetValueNumbers, corpus:"LT JsT Value Setters"/SetValueNumbers#'decimal_big' `decimal_big`).
const MAX18: Decimal = Decimal::from_parts(0x3858_9800, 0xffff_ffea, 0xffff_ffff, false, 0);

/// `l op r` for `+`, `-` or `*` where `l` and `r` (values `a` and `b`) are a Decimal and a Decimal or an Integer: the
/// fast path of `ops::arith`. The end of `arith_general` gives the same results.
#[inline]
pub(super) fn sum_difference_product(
    op: Arith,
    (l, a): (&Value, Decimal),
    (r, b): (&Value, Decimal),
) -> Result<Value, Signal> {
    match op {
        Arith::Add => a.checked_add(b),
        Arith::Sub => a.checked_sub(b),
        _ => a.checked_mul(b),
    }
    .map_or_else(
        || Err(past_decimal_range(op, (l, a), (r, b))),
        |n| Ok(Value::Decimal(kept_result(op, (l, a), (r, b), n))),
    )
}

/// `n`, the sum, difference or product of `l` and `r` (values `a` and `b`), kept to 18 significant digits as
/// `keep_18_digits` keeps it, and at the limit as [`measured_round_down`] says.
#[inline]
pub(super) fn kept_result(op: Arith, l: (&Value, Decimal), r: (&Value, Decimal), n: Decimal) -> Decimal {
    if !over_18_digits(n) {
        return n;
    }
    result_at_limit(op, l, r, keep_18_digits(n))
}

/// `k`, a result that `keep_18_digits` kept. Where its round-up would pass the largest .NET Decimal, `k` still has more
/// than 18 digits: for a measured shape it is then [`MAX18`] with its sign, with no error; any other keeps main's value.
#[cold]
#[inline(never)]
fn result_at_limit(op: Arith, l: (&Value, Decimal), r: (&Value, Decimal), k: Decimal) -> Decimal {
    if digits_18(k) || !measured_round_down(op, l, r) {
        return k;
    }
    rounded_down(k)
}

/// The quotient `q` (exact, of `l` and `r`) whose 18-digit round-up passes the largest .NET Decimal: [`MAX18`] with its
/// sign for a measured shape (`div_rounddown_07`, `div_rounddown_neg_07`), else `None` (main's refusal).
pub(super) fn quotient_at_limit(l: (&Value, Decimal), r: (&Value, Decimal), q: Decimal) -> Option<Decimal> {
    measured_round_down(Arith::Div, l, r).then(|| rounded_down(q).normalize())
}

/// The shapes whose result the cells show rounded down to [`MAX18`] with its sign, by equality on each fact (`n` a
/// whole number, every Decimal operand of 18 significant digits or fewer):
/// - `MAX18 + n` (Decimal; 1630 `plus_50000000000`, `plus_93543950335` up to the exact .NET maximum) and `-MAX18 - n`
///   (Decimal; 1630 `negative_minus_50000000000`), `n` a positive whole Decimal on the right, so the sum is exact;
/// - `MAX18 + B` (`add_max18_big60000000000`, `add_max18_big93543950335`), `B + MAX18` (`add_big_max18`),
///   `-MAX18 - B` (`sub_negmax18_big60000000000`), B a positive BigInteger, and `-B + -MAX18`
///   (`add_bigneg60000000000_negmax18`);
/// - a whole Decimal times a positive Integer (`mul_rounddown_int14`, and negative `mul_rounddown_neg_int14`), and two
///   positive whole Decimals (`mul_rounddown_dec14`);
/// - a Decimal over a positive Decimal, either sign of the dividend (`div_rounddown_07`, `div_rounddown_neg_07`).
///
/// The controls `mul_rounddown_ctrl`, `sub_max18_big100000000000` and `add_negmax18_big100000000000` round as main
/// rounds: their results fit 18 digits.
fn measured_round_down(op: Arith, (l, a): (&Value, Decimal), (r, b): (&Value, Decimal)) -> bool {
    use Value as V;
    let whole = |d: Decimal| d.fract().is_zero() && digits_18(d);
    let positive = |d: Decimal| d.is_sign_positive() && !d.is_zero();
    match (op, l, r) {
        (Arith::Add, V::Decimal(_), V::Decimal(_)) => a == MAX18 && positive(b) && whole(b),
        (Arith::Sub, V::Decimal(_), V::Decimal(_)) => a == -MAX18 && positive(b) && whole(b),
        (Arith::Add, V::Decimal(_), V::BigInteger(_)) => a == MAX18 && positive(b),
        (Arith::Add, V::BigInteger(_), V::Decimal(_)) => {
            (positive(a) && b == MAX18) || (a.is_sign_negative() && !a.is_zero() && b == -MAX18)
        }
        (Arith::Sub, V::Decimal(_), V::BigInteger(_)) => a == -MAX18 && positive(b),
        (Arith::Mul, V::Decimal(_), V::Integer(n)) => whole(a) && *n > 0,
        (Arith::Mul, V::Decimal(_), V::Decimal(_)) => whole(a) && whole(b) && positive(a) && positive(b),
        (Arith::Div, V::Decimal(_), V::Decimal(_)) => digits_18(a) && digits_18(b) && positive(b),
        _ => false,
    }
}

/// The Decimal that a literal holds when its 18-digit round-up passes the largest .NET Decimal: [`MAX18`]. Measured for
/// `Dec := literal` (corpus:"LT JsT Value Setters"/SetValueNumbers, corpus:"LT JsT Value Setters"/SetValueNumbers#'decimal_big' `decimal_big`, pinned; 1630 `literal_19_digits`; 1669
/// `literal_assign`) and a literal in an expression (1669 `literal_times_1`, `literal_plus_0`, `literal_neg_times_1`,
/// `literal_minus_varmax18`). al-vm builds a constant once for every use, a field InitValue and a filter constant too,
/// so every use runs through the assumption.
pub fn literal_at_limit(d: Decimal) -> Decimal {
    rounded_down(d)
}

/// Whether `v` is a Decimal of [`MAX18`]'s size, the value a literal at the limit holds. al-vm does not cache such a
/// constant, so an assumption it runs through is marked on every run.
pub fn held_at_limit(v: &Value) -> bool {
    matches!(v, Value::Decimal(d) if d.abs() == MAX18)
}

/// Whether `d` has more than 18 significant digits, trailing zeros not counted.
#[inline]
pub fn over_18_digits(d: Decimal) -> bool {
    // A mantissa of at most 18 digits needs no normalize (the hot path of Decimal arithmetic).
    d.mantissa().unsigned_abs() > 999_999_999_999_999_999
        && d.normalize().mantissa().unsigned_abs() > 999_999_999_999_999_999
}

/// A Decimal of more than 18 significant digits rounded at the 18th, half away from zero; a shorter one (trailing zeros
/// not counted) as it is, with its scale.
#[inline]
pub fn keep_18_digits(d: Decimal) -> Decimal {
    if !over_18_digits(d) {
        return d;
    }
    d.round_sf_with_strategy(18, RoundingStrategy::MidpointAwayFromZero)
        .unwrap_or(d)
}

/// Whether `d` has at most 18 significant digits, the trailing zeros of a whole number not counted (`over_18_digits`
/// counts them: MAX18 has 29 digits for it).
pub(crate) fn digits_18(d: Decimal) -> bool {
    let mut m = d.mantissa().unsigned_abs();
    while m != 0 && m % 10 == 0 {
        m /= 10;
    }
    m <= 999_999_999_999_999_999
}

/// `d` cut to 18 significant digits toward zero, under the assumption `decimal-limit-rounds-down`.
fn rounded_down(d: Decimal) -> Decimal {
    assume(Assumption::DecimalLimitRoundsDown);
    d.round_sf_with_strategy(18, RoundingStrategy::ToZero).unwrap_or(d)
}

/// The signal of `l op r` (values `a` and `b`) when `checked_add`, `checked_sub`, `checked_mul` or `checked_div` found
/// no Decimal for it: BC's overflow error for a shape a cell measures, else main's refusal.
#[cold]
#[inline(never)]
pub(super) fn past_decimal_range(op: Arith, l: (&Value, Decimal), r: (&Value, Decimal)) -> Signal {
    // The pinned cell: the largest .NET Decimal literal times the Integer 10 (corpus:"LT PnB Runtime Errors"/Arithmetic_ErrorTexts),
    // the literal held as MAX18 or, as main holds it from other routes, as the .NET maximum.
    let pinned = matches!((op, l.0, r.0), (Arith::Mul, Value::Decimal(d), Value::Integer(10)) if *d == MAX18 || *d == Decimal::MAX);
    if pinned || triples::measured_overflow(op, l, r) {
        if !pinned {
            assume(Assumption::DecimalOverflowPastLimit);
        }
        return match crate::mathfns::overflow() {
            Err(s) => s,
            Ok(_) => unreachable!("the overflow error is an error"),
        };
    }
    Signal::Unsupported("decimal overflow".into())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::assumptions::take_hits;

    fn d(s: &str) -> Decimal {
        s.parse().unwrap()
    }

    fn dec(s: &str) -> Value {
        Value::Decimal(d(s))
    }

    /// `l op r` through `ops::arith`, the way the VM runs it.
    fn run(op: Arith, l: &Value, r: &Value) -> Result<Value, Signal> {
        super::super::arith(op, l, r)
    }

    fn overflow(v: Result<Value, Signal>) -> bool {
        matches!(&v, Err(Signal::Error(e))
            if e.message == "Value was either too large or too small for a Decimal." && e.code == "AL:Overflow")
    }

    fn refused(v: Result<Value, Signal>) -> bool {
        matches!(v, Err(Signal::Unsupported(m)) if m == "decimal overflow")
    }

    fn is(v: Result<Value, Signal>, want: Decimal) -> bool {
        matches!(v, Ok(Value::Decimal(n)) if n == want)
    }

    const NEG: Decimal = Decimal::from_parts(0x3858_9800, 0xffff_ffea, 0xffff_ffff, true, 0);

    #[test]
    fn the_largest_18_digit_decimal_is_the_literal_value() {
        assert_eq!(MAX18, d("79228162514264337500000000000"));
        assert_eq!(NEG, -MAX18);
        // Every use of a literal at the limit is flagged: al-vm builds a constant once for every use.
        assert_eq!(literal_at_limit(Decimal::MAX), MAX18);
        assert!(take_hits().contains(&Assumption::DecimalLimitRoundsDown));
        assert_eq!(literal_at_limit(d("79228162514264337560000000000")), MAX18);
        assert!(take_hits().contains(&Assumption::DecimalLimitRoundsDown));
    }

    #[test]
    fn the_pinned_cell_raises_without_the_assumption() {
        assert!(overflow(run(Arith::Mul, &Value::Decimal(MAX18), &Value::Integer(10))));
        assert!(!take_hits().contains(&Assumption::DecimalOverflowPastLimit));
        // The .NET maximum held as it is (main's value from a product with an operand of more than 18 digits): main's
        // clean overflow.
        assert!(overflow(run(
            Arith::Mul,
            &Value::Decimal(Decimal::MAX),
            &Value::Integer(10)
        )));
        assert!(!take_hits().contains(&Assumption::DecimalOverflowPastLimit));
        // Another Integer runs through the assumption.
        assert!(overflow(run(Arith::Mul, &Value::Decimal(MAX18), &Value::Integer(11))));
        assert!(take_hits().contains(&Assumption::DecimalOverflowPastLimit));
    }

    #[test]
    fn each_measured_overflow_raises() {
        let (max, neg) = (Value::Decimal(MAX18), Value::Decimal(NEG));
        let x = dec("138753349412021607000000000");
        let nx = Value::Decimal(-d("138753349412021607000000000"));
        let cases: Vec<(Arith, Value, Value)> = vec![
            (Arith::Add, max.clone(), max.clone()),
            (Arith::Add, neg.clone(), neg.clone()),
            (Arith::Add, max.clone(), dec("93543950336")),
            (Arith::Add, max.clone(), Value::BigInteger(93_543_950_336)),
            (Arith::Add, Value::BigInteger(93_543_950_336), max.clone()),
            (Arith::Sub, neg.clone(), max.clone()),
            (Arith::Sub, max.clone(), neg.clone()),
            (Arith::Sub, neg.clone(), dec("93543950336")),
            (Arith::Sub, neg.clone(), Value::BigInteger(93_543_950_336)),
            (Arith::Div, max.clone(), dec("0.999999999999999998")),
            (Arith::Div, neg.clone(), dec("0.5")),
            (Arith::Div, max.clone(), dec("-0.5")),
            (Arith::Div, neg.clone(), dec("-0.5")),
            (
                Arith::Div,
                Value::Integer(-2_147_483_647),
                dec("0.00000000000000000001"),
            ),
            (Arith::Div, Value::BigInteger(i64::MAX), dec("0.0000000001")),
            (Arith::Div, Value::Duration(-i64::MAX), dec("0.0000000001")),
        ];
        for (op, l, r) in cases {
            assert!(overflow(run(op, &l, &r)), "{op:?} {l:?} {r:?}");
        }
        // Every `mulx` cell: 138753349412021607000000000 times 571, each type pair and sign pair.
        for (l, r) in [
            (x.clone(), Value::Integer(571)),
            (nx.clone(), Value::Integer(-571)),
            (Value::Integer(-571), x.clone()),
            (x.clone(), Value::BigInteger(-571)),
            (Value::BigInteger(571), nx.clone()),
            (nx.clone(), dec("-571")),
        ] {
            assert!(overflow(run(Arith::Mul, &l, &r)), "{l:?} {r:?}");
        }
        assert!(take_hits().contains(&Assumption::DecimalOverflowPastLimit));
    }

    /// Each triple's bound is its own: an unbracketed triple keeps main's refusal below the smallest result its cells
    /// measure, where a bracketed one raises.
    #[test]
    fn unbracketed_triples_keep_the_refusal_below_their_cell() {
        let (max, neg) = (Value::Decimal(MAX18), Value::Decimal(NEG));
        // Just past the .NET maximum: raises for the bracketed (+, +), keeps the refusal for (-, -) and (+, -).
        assert!(overflow(run(Arith::Add, &max, &dec("93543950336"))));
        assert!(refused(run(Arith::Add, &neg, &dec("-93543950336"))));
        assert!(refused(run(Arith::Sub, &max, &dec("-93543950336"))));
        assert!(refused(run(Arith::Div, &neg, &dec("0.999999999999999998"))));
        // 823 * 962675121680004102E8 lies between the .NET maximum and the mulx cells: Decimal times positive Integer is
        // bracketed, Integer times Decimal is not.
        let y = dec("96267512168000410200000000");
        assert!(overflow(run(Arith::Mul, &y, &Value::Integer(823))));
        assert!(refused(run(Arith::Mul, &Value::Integer(823), &y)));
        assert!(refused(run(Arith::Mul, &y, &Value::Integer(-823))));
        assert!(refused(run(Arith::Mul, &y, &Value::BigInteger(823))));
    }

    #[test]
    fn unmeasured_overflows_keep_the_refusal() {
        let neg = Value::Decimal(NEG);
        // A negative divisor of a whole number, a BigInteger minus a Decimal, the sum of a negative BigInteger and
        // -MAX18 past the limit, an operand of more than 18 digits.
        assert!(refused(run(
            Arith::Div,
            &Value::Integer(2_147_483_647),
            &dec("-0.00000000000000000001")
        )));
        assert!(refused(run(
            Arith::Sub,
            &Value::BigInteger(1_000_000_000_000_000_000),
            &neg
        )));
        assert!(refused(run(Arith::Add, &Value::BigInteger(-93_543_950_336), &neg)));
        assert!(refused(run(
            Arith::Add,
            &Value::Decimal(Decimal::MAX),
            &Value::Decimal(Decimal::MAX)
        )));
        assert!(!take_hits().contains(&Assumption::DecimalOverflowPastLimit));
    }

    #[test]
    fn the_measured_results_at_the_limit_round_down() {
        let (max, neg) = (Value::Decimal(MAX18), Value::Decimal(NEG));
        assert!(is(run(Arith::Add, &max, &dec("50000000000")), MAX18));
        assert!(is(run(Arith::Add, &max, &dec("93543950335")), MAX18));
        assert!(is(run(Arith::Sub, &neg, &dec("50000000000")), NEG));
        assert!(is(run(Arith::Add, &max, &Value::BigInteger(93_543_950_335)), MAX18));
        assert!(is(run(Arith::Add, &Value::BigInteger(60_000_000_000), &max), MAX18));
        assert!(is(run(Arith::Sub, &neg, &Value::BigInteger(60_000_000_000)), NEG));
        assert!(is(run(Arith::Add, &Value::BigInteger(-60_000_000_000), &neg), NEG));
        let p = d("5659154465304595540000000000");
        assert!(is(run(Arith::Mul, &Value::Decimal(p), &Value::Integer(14)), MAX18));
        assert!(is(run(Arith::Mul, &Value::Decimal(-p), &Value::Integer(14)), NEG));
        assert!(is(run(Arith::Mul, &Value::Decimal(p), &dec("14")), MAX18));
        let q = d("55459713759985036300000000000");
        assert!(is(run(Arith::Div, &Value::Decimal(q), &dec("0.7")), MAX18));
        assert!(is(run(Arith::Div, &Value::Decimal(-q), &dec("0.7")), NEG));
        assert!(take_hits().contains(&Assumption::DecimalLimitRoundsDown));
        // Below the limit: the ordinary rounding, no assumption (`mul_rounddown_ctrl`, `add_negmax18_big100000000000`).
        assert!(is(run(Arith::Add, &max, &dec("49999999999")), MAX18));
        assert!(is(
            run(Arith::Mul, &dec("5659154465304595530000000000"), &Value::Integer(14)),
            d("79228162514264337400000000000")
        ));
        assert!(is(
            run(Arith::Add, &neg, &Value::BigInteger(100_000_000_000)),
            d("-79228162514264337400000000000")
        ));
        assert!(!take_hits().contains(&Assumption::DecimalLimitRoundsDown));
    }

    /// The four sums the review of round 0 named, and the unmeasured products and quotients there, keep main's value.
    #[test]
    fn unmeasured_results_at_the_limit_keep_main_value() {
        let (max, neg) = (Value::Decimal(MAX18), Value::Decimal(NEG));
        let main = |n: Decimal| keep_18_digits(n);
        assert!(is(
            run(Arith::Add, &neg, &dec("-50000000000")),
            main(-MAX18 - d("50000000000"))
        ));
        assert!(is(
            run(Arith::Sub, &max, &dec("-50000000000")),
            main(MAX18 + d("50000000000"))
        ));
        assert!(is(
            run(Arith::Add, &dec("50000000000"), &max),
            main(MAX18 + d("50000000000"))
        ));
        let frac = run(Arith::Add, &max, &dec("93543950335.4"));
        assert!(!is(frac, MAX18));
        // A product of a fraction, a negative Integer factor.
        let p = d("5659154465304595540000000000");
        assert!(!is(run(Arith::Mul, &Value::Decimal(p), &Value::Integer(-14)), NEG));
        assert!(!take_hits().contains(&Assumption::DecimalLimitRoundsDown));
        // A quotient by a negative divisor: main's refusal.
        let q = d("55459713759985036300000000000");
        assert!(refused(run(Arith::Div, &Value::Decimal(q), &dec("-0.7"))));
    }
}
