//! `Round` and `Power`. Only the forms a corpus test pins, or an assumption entry measures, are computed; the rest is refused.

use crate::assumptions::{Assumption, assume};
use crate::describe::Describe;
use crate::native::{Ctx, NativeFn, Signal, unsupported};
use crate::ops::{digits_18, keep_18_digits};
use crate::value::Value;
use rust_decimal::{Decimal, RoundingStrategy};

pub const REGISTRY: &[(&str, NativeFn)] = &[("System.Round#1", round), ("System.Power#1", power)];

type Out = Result<Value, Signal>;

fn dec(v: &Value) -> Option<Decimal> {
    match v {
        Value::Decimal(d) => Some(*d),
        Value::Integer(i) => Some(Decimal::from(*i)),
        Value::BigInteger(i) => Some(Decimal::from(*i)),
        Value::Byte(b) => Some(Decimal::from(*b)),
        _ => None,
    }
}

/// `Round(Number, Precision, Direction)`: the nearest multiple of `Precision`, halves away from
/// zero (corpus:"Test System Complete"/System_Round_HalfValue_RoundsHalfUp, corpus:"Test System Complete"/System_Round_WithPrecision, corpus:"Test System Complete"/System_Round_NegativeValue_RoundsHalfAwayFromZero, corpus:"Test Arithmetic Contracts"/Round_DefaultDirection_IsHalfAwayFromZero);
/// `'='` is the default direction (corpus:"Test Arithmetic Contracts"/Round_Nearest_BankersRounding), `'>'` rounds away from zero and
/// `'<'` towards it, on negative numbers too (corpus:"Test Arithmetic Contracts"/Round_HalfUp_UsesGreaterDirection, corpus:"Test Arithmetic Contracts"/Round_HalfDown_UsesLessDirection,
/// corpus:"Probe Date Round Format"/Round_DefaultPrecision_Directions_AndPrecisions). The
/// default precision is 0.01 (same test). A precision of 0 or -1 raises (corpus:"PA Scalar Contracts"/Round_PrecisionAndPower),
/// a smaller one is refused.
///
/// A Duration rounds its milliseconds the same way and gives a Decimal (types/duration/BcRoundDuration.al:51-143: zero,
/// positive and negative durations by 1, 1000 with each direction, 0.5 and 60000; no precision; the result type). Its errors are
/// pinned for a precision of 0 and -1000 (shown as `1,000`) and the direction `x` (:91-109). Any direction text other than `=`, `>`
/// and `<` raises InvalidValue (corpus:"LT SyT Round"/Round_InvalidDirection, corpus:"LT SyT Round"/RO_Round_InvalidDirection_Texts, corpus:"LT SyT Round"/RO_Round_InvalidDirection_CodeunitRun; BcRoundDuration.al:163-190).
fn round(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    if let (Value::SqlCount(_), 2) = (&a[0], a.len()) {
        return crate::sqlcount::round_whole(&a[0], a.get(1))
            .ok_or_else(|| crate::sqlcount::refusal("Round with a precision other than 1"));
    }
    let duration = matches!(a[0], Value::Duration(_));
    let number = match &a[0] {
        Value::Duration(ms) => Decimal::from(*ms),
        v => match dec(v) {
            Some(n) => n,
            None => return unsupported(format!("Round of {}", a[0].describe())),
        },
    };
    let precision = match a.get(1) {
        None => Decimal::new(1, 2),
        Some(p) => match dec(p) {
            Some(p) => p,
            None => return unsupported(format!("Round with a Precision of {}", p.describe())),
        },
    };
    // corpus:"PA Scalar Contracts"/Round_PrecisionAndPower, `round_prec_neg` (-1) and `round_prec_zero` (0):
    // the shown "current value" of -1 is 1; other non-positive precisions are not measured.
    if precision <= Decimal::ZERO {
        let shown = if precision.is_zero() {
            "0"
        } else if precision == Decimal::NEGATIVE_ONE && !duration {
            "1"
        } else if precision == Decimal::from(-1000) && duration {
            "1,000"
        } else if precision > Decimal::NEGATIVE_ONE && !duration {
            // -0.1 shows 0.1 (corpus:"LT PnB Format Round Power"/Round_Precision, Round_Precision `precisionNegative`).
            return crate::native::raise(
                format!(
                    "The value of ROUND parameter 2 is outside of the permitted range. The current value is: {}. The permitted range is: from 1 to 2,147,483,647.",
                    (-precision).normalize()
                ),
                "OutsidePermittedRange",
            );
        } else {
            return unsupported("Round with a Precision below -1 (not pinned)");
        };
        return crate::native::raise(
            format!(
                "The value of ROUND parameter 2 is outside of the permitted range. The current value is: {shown}. The permitted range is: from 1 to 2,147,483,647."
            ),
            "OutsidePermittedRange",
        );
    }
    let direction = match a.get(2) {
        None => "=".to_string(),
        Some(v) => crate::native::text_of(v).unwrap_or_default().to_string(),
    };
    let strategy = match direction.as_str() {
        "=" => RoundingStrategy::MidpointAwayFromZero,
        ">" => RoundingStrategy::AwayFromZero,
        "<" => RoundingStrategy::ToZero,
        // Every other text raises, on a Decimal, an Integer, a BigInteger and a Duration (zero too), blanks around a valid
        // direction included: types/decimal-integer/Round.al:118-138 (Round_InvalidDirection: `x`, ``, `>>`) and :435-505
        // (RO_Round_InvalidDirection_Texts: `q`, `Q`, `X`, blanks, `<>`, `==`, `<<`, `=<`, `< `, ` <`, ` = `, `1`, `0`, `up`;
        // RO_Round_InvalidDirection_CodeunitRun), types/duration/BcRoundDuration.al:91-109 and :163-190.
        _ => return crate::native::raise("The supplied value is not valid.", "InvalidValue"),
    };
    let Some(steps) = number.checked_div(precision) else {
        return unsupported("Round outside the Decimal range");
    };
    let whole = steps.round_dp_with_strategy(0, strategy);
    // The result (the rounded steps times the precision as written) keeps the decimals of the precision, zeros included:
    // `Round(2.5, 0.01)` is `2.50`, `Round(3, 0.25)` is `3.00`, `Round(1, 0.01)` is `1.00` (shown as `1` in the dataset,
    // `decimal_scale.rs`, but `Round(1, 0.01) * 2.50` is `2.5000`): tests/al-language/reports/dataset/
    // corpus:"RPT DecRound Tests" and corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_WholeNumberWithOneDecimal_PowerOfTen, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_WholeNumberWithMoreDecimals_PowerOfTen, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_WholeNumberWithOneDecimal_QuarterPrecision, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_OneDecimal_HalfPrecisionWrittenWithZero, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_OneDecimal_PrecisionWrittenWithZero, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_ProductOfLiteralWithTrailingZero, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_One_RoundOfWholeNumberToHundredths, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_One_RoundWithDecimalsToOne, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_One_RoundToMinusOne, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_One_RoundToZero, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_One_LiteralOneWithOneDecimal, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_One_LiteralMinusOne, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_One_LiteralZero, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_One_LiteralTen, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_One_DifferenceIsOne, corpus:"RPT DecRound Source Tests"/Dataset_Decimal_RoundScale_One_ProductIsOneThenTimesDecimal.
    match whole.checked_mul(precision) {
        Some(r) => Ok(Value::Decimal(r)),
        None => unsupported("Round outside the Decimal range"),
    }
}

/// A result that no Decimal holds: a too large result, zero to a negative power, a negative base to a fractional power
/// (corpus:"PA Scalar Contracts"/Round_PrecisionAndPower, `power_2_100`, `power_0_neg1`, `power_neg2_0_5`, `power_2_1000`;
/// a product, `ops/decimal_overflow.rs`).
pub(crate) fn overflow() -> Out {
    crate::native::raise("Value was either too large or too small for a Decimal.", "AL:Overflow")
}

/// `Power(Number, Power)`: `Power(2, 3)`, `(5, 0)`, `(1, 100)`, `(0, 0) = 1`,
/// `(2, -1) = 0.5`, `(2, 10)` (corpus:"Test System Complete"/System_Power_CalculatesPower, corpus:"Test System Complete"/System_Power_PowerOfZero, corpus:"Test System Complete"/System_Power_BaseOfOne,
/// corpus:"Test Arithmetic Contracts"/Power_ZeroToZero_ReturnsOne, corpus:"Test Arithmetic Contracts"/Power_TwoToNegativeOne_ReturnsHalf, corpus:"Test Arithmetic Contracts"/Power_PositiveExponent_Correct, corpus:"Probe Date Round Format"/Power_NonWholeAndNegativeExponents:
/// `(-8, 3) = -512`). A whole exponent from 0 to [`LAST_WHOLE_EXPONENT`] multiplies ([`whole_power`]). Any other exponent
/// is computed in floating point and read back as a Decimal of 15 significant digits, as .NET converts a double
/// (`Power(2, 0.5)` is `1.4142135623731`, same test); a result that is not a finite number overflows, as does zero to a
/// negative power.
fn power(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    use rust_decimal::prelude::ToPrimitive;
    let (Some(base), Some(exp)) = (dec(&a[0]), dec(&a[1])) else {
        return unsupported(format!("Power of {} and {}", a[0].describe(), a[1].describe()));
    };
    // An exponent of more than 18 digits is kept to 18 before it counts as whole: 100.00000000000000000001 is 100, and
    // 2147483646.9999999999 is 2147483647 (LongExponentLiterals and ExponentEdges of the assumption's probe).
    let kept = keep_18_digits(exp);
    if let Some(n) = kept
        .to_u32()
        .filter(|n| *n <= LAST_WHOLE_EXPONENT && Decimal::from(*n) == kept)
    {
        return whole_power(base, n, kept != exp);
    }
    // A fraction, a huge or a negative exponent goes through a double, 15 significant digits: `Power(3, -1)` is
    // 0.333333333333333 (corpus:"LT P163 Decimal Digits"/P163_Decimal_PowerAndRound), `Power(10, -10)` 0.0000000001
    // (corpus:"LT PnB Format Round Power"/Power_ExactAndFractional). Here the arguments are not cut to 18 digits first.
    let (Some(b), Some(e)) = (base.to_f64(), exp.to_f64()) else {
        return overflow();
    };
    let r = b.powf(e);
    if !r.is_finite() {
        return overflow();
    }
    match Decimal::from_f64_retain(r).and_then(|d| d.round_sf_with_strategy(15, RoundingStrategy::MidpointNearestEven))
    {
        Some(d) => Ok(Value::Decimal(d.normalize())),
        None => overflow(),
    }
}

/// The last exponent BC multiplies out; from 2147483647 on it answers a double (Huge_1 of corpus pull request 2028).
const LAST_WHOLE_EXPONENT: u32 = 2_147_483_646;

/// The last exponent of the loop this rule replaced. Past it that loop gave a double, so every answer runs through the
/// assumption. The pinned corpus itself goes up to 1000 (`Power(1, 1000)`, `Power(10, 1000)`).
const LAST_LOOP_EXPONENT: u32 = 10_000;

/// `base` to the whole power `n`: square and multiply, the lowest bit of `n` first, no square after the last bit. The base
/// is kept to 18 digits first, and every product as [`Products::times`] keeps it. `cut` says that the exponent was cut.
///
/// The order and the rounding are measured by corpus pull request 2028 and the probe of the assumption
/// `power-whole-exponent-products`. Clean without it are the answers one rounding of the exact power to 18 digits gives, as
/// `Power(2, 62)` into a BigInteger, 4611686018427387900 (corpus:"LT SyT Round"/LT_BU_Power_LargeResultPrecision,
/// corpus:"LT CQ Odd Leads"/Item40_PowerPrecision), and `Power(1.1, 30)` (corpus:"LT PnB Format Round Power"/Power_ExactAndFractional),
/// and the overflow of a power far past the range (corpus:"PA Scalar Contracts"/Round_PrecisionAndPower, `power_2_100`).
fn whole_power(base: Decimal, n: u32, cut: bool) -> Out {
    let mut square = keep_18_digits(base).normalize();
    let beyond = cut || n > LAST_LOOP_EXPONENT;
    let base_cut = square != base;
    let mut products = Products {
        assumed: beyond || (n != 0 && past_18(square)),
        cut: base_cut,
    };
    let mut result = None;
    let mut bits = n;
    while bits != 0 {
        if bits & 1 == 1 {
            // The first factor is the result as it is: no product with 1, which would count as a use of a cut factor.
            result = match result {
                None => Some(square),
                Some(r) => match products.times(r, square) {
                    None => return power_overflow(base, n, beyond || base_cut, &products),
                    product => product,
                },
            };
        }
        bits >>= 1;
        if bits != 0 {
            square = match products.times(square, square) {
                None => return power_overflow(base, n, beyond || base_cut, &products),
                Some(s) => s,
            };
        }
    }
    if products.assumed {
        assume(Assumption::PowerWholeExponentProducts);
    }
    Ok(Value::Decimal(result.unwrap_or(Decimal::ONE)))
}

/// The overflow of `base` to the whole power `n`. After a rounded factor it runs through the assumption, unless the true
/// power is past twice the largest Decimal: then no rounding decides it. `beyond`: an argument was cut to 18 digits, or `n` is
/// past [`LAST_LOOP_EXPONENT`]; then the answer is marked in any case.
fn power_overflow(base: Decimal, n: u32, beyond: bool, products: &Products) -> Out {
    use rust_decimal::prelude::ToPrimitive;
    let ln = |d: Decimal| d.abs().to_f64().map_or(0.0, f64::ln);
    let far = f64::from(n) * ln(base) > ln(Decimal::MAX) + std::f64::consts::LN_2;
    if beyond || (products.assumed && !far) {
        assume(Assumption::PowerWholeExponentProducts);
    }
    overflow()
}

/// The products of one [`whole_power`], and what is known of them.
struct Products {
    /// Whether the answer rests on a rounding, or on a number of decimals, that no pinned test shows.
    assumed: bool,
    /// Whether the last product was rounded.
    cut: bool,
}

impl Products {
    /// `a * b` as a .NET Decimal (at most 28 decimals, rounded), then kept to 18 significant digits, half away from zero;
    /// `None` past the Decimal range. There is no limit of 18 decimals.
    fn times(&mut self, a: Decimal, b: Decimal) -> Option<Decimal> {
        // Every earlier product is a factor of this one or of a later one.
        self.assumed |= self.cut;
        let product = a.checked_mul(b)?;
        let kept = keep_18_digits(product).normalize();
        let exact = product.scale() == a.scale() + b.scale() || a.is_zero() || b.is_zero();
        self.cut = !exact || kept != product;
        // Marked: two roundings that differ from one; more than 18 decimals; and more than 18 digits, which `keep_18_digits`
        // leaves where its round-up passes the largest Decimal. No cell measures that last one for `Power`; the owner of the
        // limit is `ops/decimal_overflow.rs` (assumption `decimal-limit-rounds-down`).
        self.assumed |= !(exact || is_rounded_once(a, b, kept)) || past_18(kept);
        Some(kept)
    }
}

/// Whether `d`, normalized, has more than 18 decimals or more than 18 significant digits.
fn past_18(d: Decimal) -> bool {
    d.scale() > 18 || !digits_18(d)
}

/// Whether `kept` is the exact product `a * b` rounded once to 18 significant digits, half away from zero.
fn is_rounded_once(a: Decimal, b: Decimal, kept: Decimal) -> bool {
    let digits = |d: Decimal| d.mantissa().unsigned_abs();
    let Some(product) = digits(a).checked_mul(digits(b)) else {
        return false;
    };
    let unit = 10u128.pow(product.checked_ilog10().map_or(0, |last| last.saturating_sub(17)));
    let rounded = (product + unit / 2) / unit * unit;
    // Both at the scale of the exact product; `kept` has fewer decimals.
    10u128
        .checked_pow((a.scale() + b.scale()).saturating_sub(kept.scale()))
        .and_then(|shift| digits(kept).checked_mul(shift))
        == Some(rounded)
}

#[cfg(test)]
mod tests {
    use crate::native::Signal;
    use crate::native::tests::{call, t};
    use crate::value::Value;
    use rust_decimal::Decimal;
    use std::str::FromStr;

    fn d(s: &str) -> Value {
        Value::Decimal(Decimal::from_str(s).unwrap())
    }
    fn is_dec(r: Result<Value, Signal>, want: &str) {
        match r {
            Ok(Value::Decimal(got)) => assert_eq!(got, Decimal::from_str(want).unwrap(), "got {got}"),
            other => panic!("{other:?}"),
        }
    }

    #[test]
    fn round_half_away_from_zero() {
        // corpus:"Test System Complete"/System_Round_HalfValue_RoundsHalfUp, corpus:"Test System Complete"/System_Round_WithPrecision, corpus:"Test System Complete"/System_Round_NegativeValue_RoundsHalfAwayFromZero; corpus:"Test Arithmetic Contracts"/Round_DefaultDirection_IsHalfAwayFromZero.
        is_dec(call("System.Round#1", vec![d("2.5"), Value::Integer(1)]), "3");
        is_dec(call("System.Round#1", vec![d("-2.5"), Value::Integer(1)]), "-3");
        is_dec(call("System.Round#1", vec![d("3.14159"), d("0.01")]), "3.14");
        // corpus:"Test Quote Vat Rounding"/Decimal_QuoteRoundTrip_At10PercentVat_IsACentAboveThePlainSum.
        is_dec(call("System.Round#1", vec![d("8.437"), d("0.01")]), "8.44");
        is_dec(call("System.Round#1", vec![d("7.337"), d("0.01")]), "7.34");
        is_dec(call("System.Round#1", vec![d("14.3454"), d("0.01")]), "14.35");
    }

    #[test]
    fn round_directions() {
        // corpus:"Test Arithmetic Contracts"/Round_HalfUp_UsesGreaterDirection, corpus:"Test Arithmetic Contracts"/Round_HalfDown_UsesLessDirection, corpus:"Test Arithmetic Contracts"/Round_Nearest_BankersRounding.
        is_dec(call("System.Round#1", vec![d("2.5"), Value::Integer(1), t(">")]), "3");
        is_dec(call("System.Round#1", vec![d("2.5"), Value::Integer(1), t("<")]), "2");
        is_dec(call("System.Round#1", vec![d("2.6"), Value::Integer(1), t("=")]), "3");
        is_dec(call("System.Round#1", vec![d("2.4"), Value::Integer(1), t("=")]), "2");
        is_dec(call("System.Round#1", vec![d("2.5"), Value::Integer(1), t("=")]), "3");
    }

    #[test]
    fn round_raises_for_every_invalid_direction() {
        // types/decimal-integer/Round.al:118-138 (Round_InvalidDirection) and :435-492 (RO_Round_InvalidDirection_Texts):
        // only `=`, `>` and `<` are directions; every other text raises, blanks around a valid one too.
        let dirs = [
            "x", "", ">>", "q", "Q", "X", " ", "  ", "<>", "==", "<<", "=<", "< ", " <", " = ", "1", "0", "up",
        ];
        for dir in dirs {
            raised(
                call("System.Round#1", vec![d("1.5"), Value::Integer(1), t(dir)]),
                "The supplied value is not valid.",
                "InvalidValue",
            );
        }
        // Integer and BigInteger (RO_Round_InvalidDirection_Texts `integer q`, `biginteger q`).
        for v in [Value::Integer(5), Value::BigInteger(5)] {
            raised(
                call("System.Round#1", vec![v, Value::Integer(1), t("q")]),
                "The supplied value is not valid.",
                "InvalidValue",
            );
        }
        // A Duration, zero too (types/duration/BcRoundDuration.al:163-190, RO_Round_Duration_InvalidDirections).
        for ms in [1500, 0] {
            for dir in ["", ">>", "q", " ", "<>", "< "] {
                raised(
                    call(
                        "System.Round#1",
                        vec![Value::Duration(ms), Value::Integer(1000), t(dir)],
                    ),
                    "The supplied value is not valid.",
                    "InvalidValue",
                );
            }
        }
    }

    fn raised(r: Result<Value, Signal>, message: &str, code: &str) {
        match r {
            Err(Signal::Error(e)) => assert_eq!((e.message.as_str(), e.code.as_str()), (message, code)),
            other => panic!("{other:?}"),
        }
    }

    #[test]
    fn round_and_power_raise_what_the_probe_pins() {
        // corpus:"PA Scalar Contracts"/Round_PrecisionAndPower.
        raised(
            call("System.Round#1", vec![d("2.5"), Value::Integer(0)]),
            "The value of ROUND parameter 2 is outside of the permitted range. The current value is: 0. The permitted range is: from 1 to 2,147,483,647.",
            "OutsidePermittedRange",
        );
        let overflow = "Value was either too large or too small for a Decimal.";
        raised(
            call("System.Power#1", vec![Value::Integer(0), Value::Integer(-1)]),
            overflow,
            "AL:Overflow",
        );
        raised(
            call("System.Power#1", vec![Value::Integer(10), Value::Integer(100)]),
            overflow,
            "AL:Overflow",
        );
        raised(
            call("System.Power#1", vec![Value::Integer(2), Value::Integer(10_001)]),
            overflow,
            "AL:Overflow",
        );
    }

    #[test]
    fn power_with_a_whole_exponent() {
        let p = |a: i32, b: i32| call("System.Power#1", vec![Value::Integer(a), Value::Integer(b)]);
        is_dec(p(2, 3), "8");
        is_dec(p(5, 0), "1");
        is_dec(p(1, 100), "1");
        is_dec(p(0, 0), "1");
        is_dec(p(2, -1), "0.5");
        // A negative exponent goes through a double: 15 significant digits (corpus:"LT P163 Decimal Digits"/P163_Decimal_PowerAndRound).
        is_dec(p(3, -1), "0.333333333333333");
        is_dec(p(10, -10), "0.0000000001");
        is_dec(p(2, 10), "1024");
        is_dec(call("System.Power#1", vec![d("1.5"), Value::Integer(2)]), "2.25");
    }

    // Mutation-testing additions (docs/status.md debt).

    #[test]
    fn round_takes_every_whole_number_type() {
        is_dec(
            call("System.Round#1", vec![Value::BigInteger(25), Value::Integer(10)]),
            "30",
        );
        is_dec(call("System.Round#1", vec![Value::Byte(7), Value::Integer(5)]), "5");
        is_dec(
            call("System.Round#1", vec![Value::Integer(7), Value::BigInteger(5)]),
            "5",
        );
        is_dec(call("System.Round#1", vec![Value::Integer(7), Value::Byte(5)]), "5");
    }

    #[test]
    fn a_direction_on_zero_is_not_a_negative_number() {
        // The refusal is for numbers below zero only; zero rounds like any other number.
        is_dec(call("System.Round#1", vec![d("0"), Value::Integer(1), t(">")]), "0");
        is_dec(call("System.Round#1", vec![d("0"), Value::Integer(1), t("<")]), "0");
    }

    #[test]
    fn round_marks_no_assumption() {
        use crate::assumptions::{clear_hits, take_hits};
        let marked = |n: &str, p: &str| {
            clear_hits();
            let _ = call("System.Round#1", vec![d(n), d(p)]);
            !take_hits().is_empty()
        };
        // A result that needs every digit, and the zeros of the precision kept, those of one and minus one too
        // (corpus:"RPT DecRound Tests", corpus:"RPT DecRound Source Tests").
        for (n, p) in [
            ("1.234567", "0.00001"),
            ("1", "0.00001"),
            ("-1", "0.01"),
            ("2.5", "0.01"),
            ("2.50", "0.01"),
            ("3", "0.25"),
            ("2", "0.01"),
            ("2.5", "0.10"),
        ] {
            assert!(!marked(n, p), "Round({n}, {p})");
        }
    }

    #[test]
    fn the_result_keeps_the_decimals_of_the_precision() {
        let text = |n: &str, p: Value| match call("System.Round#1", vec![d(n), p]) {
            Ok(Value::Decimal(d)) => d.to_string(),
            other => panic!("{other:?}"),
        };
        // Pinned: a result that needs every digit keeps them (corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_VariableTimesOne, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_ArrayElement, corpus:"RPT DecCol Tests"/Dataset_Decimal_Matrix_UnaryMinus).
        assert_eq!(text("1.234567", d("0.00001")), "1.23457");
        assert_eq!(text("2.5", Value::Integer(1)), "3");
        // Measured on BC 27.5, 28.5 and 29.0 by corpus pull requests 1380 (run 43173667684) and 1377, and al-runner issue 7958.
        assert_eq!(text("2.5", d("0.01")), "2.50");
        assert_eq!(text("2.50", d("0.01")), "2.50");
        assert_eq!(text("2.500", d("0.01")), "2.50");
        assert_eq!(text("1.200001", d("0.00001")), "1.20000");
        assert_eq!(text("3", d("0.25")), "3.00");
        assert_eq!(text("3.5", d("0.25")), "3.50");
        assert_eq!(text("-2.5", d("0.01")), "-2.50");
        assert_eq!(text("2.25", d("0.1")), "2.3");
        assert_eq!(text("2", d("0.01")), "2.00");
        assert_eq!(text("2.0", d("0.01")), "2.00");
        assert_eq!(text("3.0", d("0.25")), "3.00");
        assert_eq!(text("1.4", d("0.50")), "1.50");
        assert_eq!(text("2.5", d("0.10")), "2.50");
        // One keeps the precision's zeros in the value; the dataset writes it as `1` (`decimal_scale.rs`).
        assert_eq!(text("1", d("0.00001")), "1.00000");
    }

    #[test]
    fn power_exponent_limit_and_the_scale_of_a_written_exponent() {
        let p = |a: &str, b: Value| call("System.Power#1", vec![d(a), b]);
        // The multiplication goes on past 10000 (corpus pull request 2028, NearOne_2).
        is_dec(p("1", Value::Integer(10_000)), "1");
        is_dec(p("1", Value::Integer(10_001)), "1");
        raised(
            p("2", Value::Integer(10_001)),
            "Value was either too large or too small for a Decimal.",
            "AL:Overflow",
        );
    }

    // Found by mutation testing: an exponent written with a scale (3.0, or 6 / 2 computed as 3.0) was
    // divided by ten once too often, so Power(2, 3.0) answered 1.
    #[test]
    fn power_exponent_written_with_a_scale_is_still_a_whole_number() {
        let p = |a: &str, b: Value| call("System.Power#1", vec![d(a), b]);
        is_dec(p("2", d("3.0")), "8");
        is_dec(p("2", d("-2.00")), "0.25");
    }

    /// Which answers of a whole exponent run through the assumption: an answer the pinned corpus covers stays clean.
    #[test]
    fn power_marks_the_answers_that_rest_on_an_unpinned_rounding() {
        use crate::assumptions::{Assumption, clear_hits, take_hits};
        let marked = |base: Value, exp: Value| {
            clear_hits();
            let _ = call("System.Power#1", vec![base, exp]);
            take_hits().contains(&Assumption::PowerWholeExponentProducts)
        };
        let int = Value::Integer;
        // Exact, or cut to 18 digits by the last product alone (2^64: a last square), and an overflow of exact factors.
        // 1.1^30 has 30 decimals, and one rounding gives the same; 2^100 and up overflow whatever a rounded square holds.
        for (b, e) in [
            ("2", 10),
            ("1.50", 2),
            ("0", 5),
            ("5", 0),
            ("2", 62),
            ("2", 63),
            ("3", 40),
            ("7", 25),
            ("10", 100),
            ("1", 10_000),
            ("2", 64),
            ("1.1", 30),
            ("2", 100),
            ("2", 200),
            ("-2", 1000),
            ("0.1", 18),
            // One rounding of the base, as the result.
            ("1.2345678901234567891", 1),
            ("1.2345678901234567891", 0),
        ] {
            assert!(!marked(d(b), int(e)), "Power({b}, {e})");
        }
        // A negative or fractional exponent is not of this rule.
        assert!(!marked(d("3"), int(-1)));
        assert!(!marked(d("2"), d("0.5")));
        // A rounded factor; a product past 28 decimals, also with fewer than 18 digits; a zero; more than 18 decimals; two
        // roundings; an overflow near the limit; the exponent.
        for (b, e) in [
            ("1.0001", 100),
            ("4", 33),
            ("0.0504", 10),
            ("0.125", 11),
            ("0.0001", 8),
            ("0.1", 19),
            ("0.0000000000000000001", 1),
            ("1.00000047437854083", 2),
            ("2", 96),
            ("2", 97),
            ("1", 10_001),
            ("1.0001", 1_000_000),
        ] {
            assert!(marked(d(b), int(e)), "Power({b}, {e})");
        }
        // An argument of more than 18 digits.
        assert!(marked(d("1.2345678901234567891"), int(2)));
        assert!(marked(d("2"), d("3.0000000000000000001")));
        assert!(marked(Value::BigInteger(1_234_567_890_123_456_789), int(2)));
    }

    /// Cells of corpus pull request 2028 and of the assumption's probe, until the pinned corpus has them.
    #[test]
    fn power_rounds_each_product_of_a_whole_exponent() {
        let p = |a: &str, b: i32| call("System.Power#1", vec![d(a), Value::Integer(b)]);
        is_dec(p("1.0001", 100), "1.01004966209287656");
        is_dec(p("1.0000000001", 2_147_483_646), "1.2395499426000118");
        is_dec(p("1.0000000001", 2_147_483_647), "1.23954996520806");
        is_dec(p("2", 96), "79228162514264337500000000000");
        // Two roundings of one product, and the cut at 28 decimals.
        is_dec(p("1.00000047437854083", 2), "1.0000009487573067");
        is_dec(p("0.125", 11), "0.000000000116415321826934815");
        is_dec(p("0.5", 60), "0.000000000000000000867361738");
        // Too small for a Decimal: zero without a sign.
        match p("-0.5", 101) {
            Ok(Value::Decimal(z)) => assert!(z.is_zero() && z.is_sign_positive()),
            other => panic!("{other:?}"),
        }
    }
}
