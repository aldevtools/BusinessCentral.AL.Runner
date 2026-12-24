//! `Evaluate` of a filter text (`<300`, `300*`) into a number: BC rejects it. Entry point: `or_rejected`.
//!
//! Measured by corpus:"LT ECF Evaluate Tests" on BC 27, 28 and 29, in an en-US session, without a format number, for a Decimal,
//! an Integer and a BigInteger variable or `var` parameter and a Decimal field (al-sema `lower/evaluate_id.rs` picks the id
//! for these targets). The digits stand for any whole number of up to nine digits. Every other text, target, language and
//! format number keeps the answer or the refusal of the number readers in `evaluate.rs`.

use super::{Parsed, Place};
use crate::native::{Ctx, Signal, unpinned_error_for};

/// `read`, the answer of the number reader for `text`; where that reader refuses a measured filter text, the rejection BC gives.
/// A text the reader answers keeps its answer. The corpus does not measure whether a used result of false leaves a last error, so
/// reading the last error after it refuses.
pub(super) fn or_rejected(
    c: &mut dyn Ctx,
    place: Place,
    text: &str,
    read: Result<Parsed, Signal>,
) -> Result<Parsed, Signal> {
    match read {
        Err(Signal::Unsupported(_)) if place == Place::Number && measured(text) && crate::format::en_us_session(c) => {
            if c.ret_used() {
                c.set_last_error(unpinned_error_for(
                    "the last error after an Evaluate of a filter text into a number whose result is used",
                ));
            }
            Ok(Parsed::Rejected)
        }
        read => read,
    }
}

/// Whether `text` has a measured form, exactly as written (no blanks around it):
/// - a comparison operator and a whole number, `<` alone, and `<` before a negative decimal number (`<-1.5`)
///   (corpus:"LT ECF Evaluate Tests"/Decimal_Comparison, corpus:"LT ECF Evaluate Tests"/Integer_Comparison, corpus:"LT ECF Evaluate Tests"/BigInteger_Comparison,
///   corpus:"LT ECF Evaluate Tests"/DecimalField_Comparison);
/// - `*`, and a whole number before it (corpus:"LT ECF Evaluate Tests"/BigInteger_Other; the Decimal and Integer readers reject both themselves).
fn measured(text: &str) -> bool {
    if matches!(text, "<" | "*") || text.strip_suffix('*').is_some_and(whole) {
        return true;
    }
    if let Some((int, frac)) = text.strip_prefix("<-").and_then(|n| n.split_once('.')) {
        return whole(int) && whole(frac);
    }
    ["<=", ">=", "<>", "<", ">", "="]
        .iter()
        .any(|op| text.strip_prefix(op).is_some_and(whole))
}

/// One to nine ASCII digits.
fn whole(s: &str) -> bool {
    (1..=9).contains(&s.len()) && s.bytes().all(|b| b.is_ascii_digit())
}

#[cfg(test)]
mod tests {
    use super::measured;

    #[test]
    fn the_texts_of_the_probe_are_measured() {
        for t in [
            "<300", ">300", "<=300", ">=300", "<>300", "=300", "<", "<-1.5", "*", "300*", "<500", "<>0", "<-12.75",
        ] {
            assert!(measured(t), "{t:?}");
        }
    }

    #[test]
    fn neighbors_of_the_measured_texts_are_not() {
        for t in [
            "",
            ">",
            "<>",
            "<=",
            ">=",
            "=",
            "<1.5",
            "<-1",
            "<-.5",
            "<-1.",
            "<-1.5.2",
            ">-1.5",
            "< 300",
            " <300",
            "<300 ",
            "\t<300",
            "<1,000",
            "<>''",
            "<A",
            "<300|>400",
            "*300",
            "**",
            "3*0",
            "<1234567890",
            "<+300",
            "==300",
            "=>300",
            "<<300",
            "<\u{FF13}",
            "\u{2264}300",
            "300",
            "&300",
            "@300",
            "#300",
        ] {
            assert!(!measured(t), "{t:?}");
        }
    }
}
