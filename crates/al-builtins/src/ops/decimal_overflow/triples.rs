//! The overflow table of `ops/decimal_overflow.rs`: for each (operator, operand types, operand signs) triple a cell
//! measures, the smallest exact result its own cells show raising AL:Overflow. Entry point: `measured_overflow`.
//!
//! Cells: corpus pull request 1630 (merged, DecimalOverflowCells.al) and corpus pull request 1669 (open, at c67f59c1,
//! DecimalOverflowMore.al), by cell name. Where cells bracket the .NET maximum on both sides for a triple (a result at or
//! below it that rounds down, and one just above it that raises), the bound is the first whole number above the .NET
//! maximum; for every other triple it is the smallest result a cell of that triple measures.

use super::super::{Arith, keep_18_digits};
use super::{digits_18, exact};
use crate::value::Value;
use rust_decimal::Decimal;

/// The first whole number above the .NET maximum, 79228162514264337593543950336: the bound of a bracketed triple.
const ABOVE_NET_MAX: u128 = 79_228_162_514_264_337_593_543_950_336;

/// Twice MAX18: `add_negmax_negmax`, `sub_max_negmax`, `div_negmax_half`, `div_max_neghalf`, `div_negmax_neghalf`.
const TWICE_MAX18: u128 = 158_456_325_028_528_675_000_000_000_000;

/// 138753349412021607000000000 times 571, just above the .NET maximum: every `mulx_<pair>_<signs>` cell.
const MULX: u128 = 79_228_162_514_264_337_597_000_000_000;

/// 2147483647 over 1E-20: `div_int_tiny`, `div_intneg_tiny`.
const INTEGER_QUOTIENT: u128 = 214_748_364_700_000_000_000_000_000_000;

/// 9223372036854775807 kept to 18 digits, over 1E-10: `div_big_tiny`, `div_bigneg_tiny`, `div_dur_tiny`,
/// `div_durneg_tiny`.
const WHOLE_QUOTIENT: u128 = 92_233_720_368_547_758_100_000_000_000;

/// Whether `l op r` (values `a` and `b`) is a measured overflow: a measured triple, every operand of 18 significant
/// digits or fewer (a BigInteger and a Duration's milliseconds as a Decimal keeps them), and the exact result at least
/// that triple's bound. Every other shape keeps main's refusal.
pub(super) fn measured_overflow(op: Arith, (l, a): (&Value, Decimal), (r, b): (&Value, Decimal)) -> bool {
    let Some(bound) = bound(op, l, r) else {
        return false;
    };
    let kept = |v: &Value, d: Decimal| match v {
        Value::BigInteger(_) | Value::Duration(_) => keep_18_digits(d),
        _ => d,
    };
    let (a, b) = (kept(l, a), kept(r, b));
    if !digits_18(a) || !digits_18(b) {
        return false;
    }
    match op {
        Arith::Add | Arith::Sub => exact::sum_at_least(a, b, bound),
        Arith::Mul => exact::product_at_least(a, b, bound),
        _ => exact::quotient_at_least(a, b, bound),
    }
}

/// The bound of the triple of `l op r`, or `None` for a triple no cell measures.
fn bound(op: Arith, l: &Value, r: &Value) -> Option<u128> {
    use Value as V;
    let sign = |v: &Value| match v {
        V::Decimal(d) => !d.is_sign_negative(),
        V::Integer(n) => *n >= 0,
        V::BigInteger(n) | V::Duration(n) => *n >= 0,
        _ => false,
    };
    let (p, q) = (sign(l), sign(r));
    Some(match (op, l, r, p, q) {
        // Bracketed: 1630 `plus_93543950335` rounds down, `add_max18_93543950336` raises (and `add_max_max`).
        (Arith::Add, V::Decimal(_), V::Decimal(_), true, true) => ABOVE_NET_MAX,
        // `add_negmax_negmax`.
        (Arith::Add, V::Decimal(_), V::Decimal(_), false, false) => TWICE_MAX18,
        // Bracketed: `add_max18_big93543950335` rounds down, `add_max18_big93543950336` raises.
        (Arith::Add, V::Decimal(_), V::BigInteger(_), true, true) => ABOVE_NET_MAX,
        // Bracketed: `add_big_max18` rounds down, `add_big93543950336_max18` raises.
        (Arith::Add, V::BigInteger(_), V::Decimal(_), true, true) => ABOVE_NET_MAX,
        // Bracketed: 1630 `negative_minus_50000000000` rounds down, `sub_negmax18_93543950336` raises.
        (Arith::Sub, V::Decimal(_), V::Decimal(_), false, true) => ABOVE_NET_MAX,
        // `sub_max_negmax`.
        (Arith::Sub, V::Decimal(_), V::Decimal(_), true, false) => TWICE_MAX18,
        // Bracketed: `sub_negmax18_big60000000000` rounds down, `sub_negmax18_big93543950336` raises.
        (Arith::Sub, V::Decimal(_), V::BigInteger(_), false, true) => ABOVE_NET_MAX,
        // Bracketed: `mul_rounddown_int14` rounds down, `mulx_di_pp` raises; `mul_rounddown_neg_int14`, `mulx_di_np`.
        (Arith::Mul, V::Decimal(_), V::Integer(_), _, true) => ABOVE_NET_MAX,
        // `mulx_di_pn`, `mulx_di_nn`.
        (Arith::Mul, V::Decimal(_), V::Integer(_), _, false) => MULX,
        // Bracketed: `mul_rounddown_dec14` rounds down, `mulx_dd_pp` raises.
        (Arith::Mul, V::Decimal(_), V::Decimal(_), true, true) => ABOVE_NET_MAX,
        // `mulx_dd_np`, `mulx_dd_pn`, `mulx_dd_nn`; `mulx_id_*`, `mulx_db_*`, `mulx_bd_*` for every sign pair.
        (Arith::Mul, V::Decimal(_), V::Decimal(_), _, _)
        | (Arith::Mul, V::Integer(_), V::Decimal(_), _, _)
        | (Arith::Mul, V::Decimal(_), V::BigInteger(_), _, _)
        | (Arith::Mul, V::BigInteger(_), V::Decimal(_), _, _) => MULX,
        // Bracketed: 1669 `div_rounddown_07` rounds down, `div_max18_0999999999999999998` raises.
        (Arith::Div, V::Decimal(_), V::Decimal(_), true, true) => ABOVE_NET_MAX,
        // `div_negmax_half`, `div_max_neghalf`, `div_negmax_neghalf`.
        (Arith::Div, V::Decimal(_), V::Decimal(_), _, _) => TWICE_MAX18,
        // `div_int_tiny`, `div_intneg_tiny`.
        (Arith::Div, V::Integer(_), V::Decimal(_), _, true) => INTEGER_QUOTIENT,
        // `div_big_tiny`, `div_bigneg_tiny`, `div_dur_tiny`, `div_durneg_tiny`.
        (Arith::Div, V::BigInteger(_) | V::Duration(_), V::Decimal(_), _, true) => WHOLE_QUOTIENT,
        _ => return None,
    })
}
