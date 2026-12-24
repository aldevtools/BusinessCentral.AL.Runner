//! `AsDecimal` of a number BC holds as a double (`Scalar::Double`, and the exponent forms of `Scalar::Raw`): 15 digits of it,
//! where a Decimal set from AL keeps all of its own. The number is scaled to 15 digits in double arithmetic, so the scaled
//! double decides how close to a tie it is, not the written digits.
//!
//! Entry points: `held` and `as_decimal`.

use super::Scalar;
use crate::assumptions::{Assumption, assume};
use rust_decimal::Decimal;

/// The number BC holds as a double for `s`; `None` when it holds no double. A whole number too large for a BigInteger is a
/// `Raw` too, written without a point and an exponent.
pub(super) fn held(s: &Scalar) -> Option<f64> {
    let written = match s {
        Scalar::Double(d) => &d.to_string(),
        Scalar::Raw(t) if t.contains(['.', 'E']) => t,
        _ => return None,
    };
    Some(written.parse().expect("a JSON number is written as a double"))
}

/// The Decimal of `number`; `None` when it is beyond the range of a .NET decimal, which is the conversion error.
///
/// Pinned: 0.30000000000000004 reads 0.3 (corpus:"LT JsT Value Getters"/NumberRanges#'float_noise_asdecimal'),
/// 0.12345678901111111 reads 0.123456789011111 (corpus:"LT DB Json Leads"/DecimalManyDigits_RoundTrip), 4611686018427387905.5 rounds
/// up to 4611686018427390000 (corpus:"LT Y8 BigInt Fraction Compare"/Y8_Json_19Digits_Fraction), 1e40 is the error
/// (corpus:"LT DB Json Leads"/DecimalRange_ReadFrom_Beyond). The rest is the assumption `json-double-as-decimal`.
pub(super) fn as_decimal(number: f64) -> Option<Decimal> {
    let (scaled, power) = scaled_to_fifteen_digits(number.abs());
    let digits = scaled.round_ties_even().copysign(number) as i128;
    let answer = Decimal::from_scientific(&format!("{digits}e{}", -power))
        .ok()
        .map(|d| d.normalize());
    if !pinned(number, scaled, answer) {
        assume(Assumption::JsonDoubleAsDecimal);
    }
    answer
}

/// Whether the corpus pins `answer` for `number`: main's answer, the number itself (at most 15 digits, not in an exponent
/// form); a positive number below 1 that is rounded clear of a tie; and the two numbers above 1 the corpus reads.
fn pinned(number: f64, scaled: f64, answer: Option<Decimal>) -> bool {
    let Some(answer) = answer else {
        return number == 1e40;
    };
    // The scaled double is up to 1/16 away from the digits as they are written. A number from 0.5 is scaled in two steps, the
    // two the corpus reads below 1 in one: at this distance from a tie both round to the same digits.
    let clear_of_a_tie = (scaled.fract() - 0.5).abs() > 0.2;
    ((1e-4..1e17).contains(&number.abs()) && answer.to_string().parse() == Ok(number))
        || ((0.1..1.0).contains(&number) && clear_of_a_tie)
        || number == 4611686018427387905.5
        || number.to_bits() == 0
}

/// The largest number of decimal places of a .NET decimal.
const MAX_SCALE: i32 = 28;

/// `10` to the power `n`, the nearest double.
fn power_of_ten(n: i32) -> f64 {
    format!("1e{n}").parse().expect("a power of ten in the double range")
}

/// `number` scaled to a whole number of 15 digits in double arithmetic, and the power of ten it was scaled by. The power is
/// estimated from the binary exponent; a number the estimate leaves with 14 digits is scaled once more by ten. Both steps
/// round as doubles do, and that decides the numbers near a tie (corpus-pr2685:"LT JsT Value Getters"/JsonValue_AsDecimal_NumberOf16Digits_RoundsTheScaledDouble).
fn scaled_to_fifteen_digits(number: f64) -> (f64, i32) {
    const LEAST: f64 = 1e14;
    const BEYOND: f64 = 1e15;
    // `number` is in [2^(exponent - 1), 2^exponent).
    let exponent = i32::try_from((number.to_bits() >> 52) & 0x7ff).expect("11 bits") - 1022;
    let estimate = 14 - (f64::from(exponent) * std::f64::consts::LOG10_2).floor() as i32;
    let mut power = estimate.min(MAX_SCALE);
    if power == -1 && number < BEYOND {
        power = 0;
    }
    let mut scaled = if power < 0 {
        number / power_of_ten(-power)
    } else {
        number * power_of_ten(power)
    };
    if scaled < LEAST && power < MAX_SCALE {
        scaled *= 10.0;
        power += 1;
    }
    (scaled, power)
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The scaling must keep .NET's order of steps: 731.9873864842385 is a tie only after the second one, and no digit of
    /// 753.9427061066546 or 9500898758.083385 says which way it goes.
    #[test]
    fn the_scaled_double_decides_near_a_tie() {
        for (number, expected) in [
            (50344427.91558885, "50344427.9155888"),
            (508818503.8105135, "508818503.810514"),
            (9500898758.083385, "9500898758.08339"),
            (731.9873864842385, "731.987386484239"),
            (902794.7655865985, "902794.765586599"),
            (936313622754.4446, "936313622754.444"),
            (753.9427061066546, "753.942706106654"),
            (-0.0073205954072047144, "-0.00732059540720472"),
            (1.2345678901234567e-10, "0.000000000123456789012346"),
        ] {
            assert_eq!(as_decimal(number).unwrap().to_string(), expected);
        }
        assert_eq!(as_decimal(7.93e28), None);
        assert_eq!(
            as_decimal(-7.92e28).unwrap().to_string(),
            "-79200000000000000000000000000"
        );
        assert_eq!(as_decimal(1e300), None);
        assert_eq!(as_decimal(1e-300), Some(Decimal::ZERO));
    }
}
