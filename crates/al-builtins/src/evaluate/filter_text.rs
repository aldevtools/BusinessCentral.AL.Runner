//! `Evaluate` of a filter text (`<300`, `300*`) into a number: BC rejects it. Entry point: `or_rejected`.
//!
//! Measured in an en-US session, without a format number. Two sets of cells decide what runs:
//! - pinned (`pinned`): the texts of corpus:"LT ECF Evaluate Tests" on BC 27, 28 and 29, into the targets of `Place::Number`;
//! - probed (`measured`): the texts and the targets corpus PR 2740 adds to that codeunit (assumption `evaluate-number-filter-texts`).
//!
//! Every other text, target, language and format number keeps the answer or the refusal of the number readers in `evaluate.rs`.

use super::{Parsed, Place};
use crate::assumptions::{Assumption, assume};
use crate::native::{Ctx, Signal};

/// The most digits a part of a number was measured with.
const MOST_DIGITS: usize = 100;

const OPERATORS: [&str; 6] = ["<=", ">=", "<>", "<", ">", "="];

/// `read`, the answer of the number reader for `text`; where that reader refuses a measured filter text, the rejection BC gives.
/// A text the reader answers keeps its answer.
pub(super) fn or_rejected(
    c: &mut dyn Ctx,
    place: Place,
    text: &str,
    read: Result<Parsed, Signal>,
) -> Result<Parsed, Signal> {
    let number = matches!(place, Place::Number | Place::OtherNumber);
    if !matches!(read, Err(Signal::Unsupported(_))) || !number || !measured(text) || !crate::format::en_us_session(c) {
        return read;
    }
    if place == Place::OtherNumber || !pinned(text) {
        assume(Assumption::EvaluateNumberFilterTexts);
    } else if c.ret_used() {
        // The pin does not read the last error a used result of false leaves; the probe does: it stays as it was. Only a reader
        // of it marks the assumption.
        let mut last = c.last_error();
        last.read_hits = last.read_hits.with(Assumption::EvaluateNumberFilterTexts);
        c.set_last_error(last);
    }
    Ok(Parsed::Rejected)
}

/// The texts the pinned corpus measures (corpus:"LT ECF Evaluate Tests"/Decimal_Comparison,
/// corpus:"LT ECF Evaluate Tests"/Integer_Comparison, corpus:"LT ECF Evaluate Tests"/BigInteger_Comparison,
/// corpus:"LT ECF Evaluate Tests"/DecimalField_Comparison, corpus:"LT ECF Evaluate Tests"/BigInteger_Other).
fn pinned(text: &str) -> bool {
    matches!(
        text,
        "<300" | ">300" | "<=300" | ">=300" | "<>300" | "=300" | "<" | "<-1.5" | "*" | "300*"
    )
}

/// Whether `text` has a form of the probe's `NumberTexts`, exactly as written (no blanks): a comparison operator before a number,
/// `*` after one, or an operator or `*` alone.
fn measured(text: &str) -> bool {
    if text == "*" || OPERATORS.contains(&text) || text.strip_suffix('*').is_some_and(number) {
        return true;
    }
    OPERATORS
        .iter()
        .any(|operator| text.strip_prefix(operator).is_some_and(number))
}

/// A whole or a decimal number, with or without a minus sign, of 1 to [`MOST_DIGITS`] ASCII digits on each side of the point.
fn number(text: &str) -> bool {
    let digits = |s: &str| (1..=MOST_DIGITS).contains(&s.len()) && s.bytes().all(|b| b.is_ascii_digit());
    let unsigned = text.strip_prefix('-').unwrap_or(text);
    match unsigned.split_once('.') {
        Some((whole, fraction)) => digits(whole) && digits(fraction),
        None => digits(unsigned),
    }
}

#[cfg(test)]
mod tests {
    use super::{MOST_DIGITS, measured, pinned};

    #[test]
    fn the_pinned_texts_are_measured() {
        for t in [
            "<300", ">300", "<=300", ">=300", "<>300", "=300", "<", "<-1.5", "*", "300*",
        ] {
            assert!(pinned(t) && measured(t), "{t:?}");
        }
    }

    #[test]
    fn the_texts_of_the_probe_are_measured_and_not_pinned() {
        let nines = "9".repeat(MOST_DIGITS);
        for n in [
            "0",
            "5",
            "007",
            "2147483648",
            "1.5",
            "0.5",
            "1234567890.5",
            &nines,
            &format!("{nines}.{nines}"),
        ] {
            for sign in ["", "-"] {
                for t in [format!("<{sign}{n}"), format!("<>{sign}{n}"), format!("{sign}{n}*")] {
                    assert!(measured(&t), "{t:?}");
                    assert_eq!(pinned(&t), t == "<-1.5", "{t:?}");
                }
            }
        }
        for t in [">", "<=", ">=", "<>", "="] {
            assert!(measured(t) && !pinned(t), "{t:?}");
        }
    }

    #[test]
    fn neighbors_of_the_measured_texts_are_not() {
        let long = "9".repeat(MOST_DIGITS + 1);
        for t in [
            "",
            "<-",
            "-*",
            "<-.5",
            "<.5",
            "<1.",
            "<-1.",
            "<1.5.2",
            "<--1",
            "< 300",
            " <300",
            "<300 ",
            "\t<300",
            "<1,000",
            "<1e5",
            "<>''",
            "<A",
            "<300|>400",
            "<300*",
            "*300",
            "**",
            "3*0",
            "<+300",
            "==300",
            "=>300",
            "<<300",
            "<\u{FF13}",
            "\u{2264}300",
            "300",
            "-300",
            "&300",
            "@300",
            "#300",
        ] {
            assert!(!measured(t), "{t:?}");
        }
        for t in [
            format!("<{long}"),
            format!("<1.{long}"),
            format!("{long}*"),
            format!(">-{long}.5"),
        ] {
            assert!(!measured(&t), "{t:?}");
        }
    }
}
