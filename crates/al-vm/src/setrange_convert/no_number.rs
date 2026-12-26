//! A text with a letter given to an Integer, BigInteger or Decimal field by `FieldRef.SetRange`, `FieldRef.SetFilter`,
//! `Record.SetRange` or `Record.SetFilter` (al-runner issue 9263): BC raises the Evaluate error of the text, before it sets the
//! filter. corpus:"LT FTN Typed Tests" and corpus:"LT FTN Variant Tests" pin the texts AB00000000, A1, 1A, ABC, XY and
//! ABCDEFGHI on a fresh RecordRef in nine calls: SetRange(X), SetRange(X, X) and SetFilter with `%1`, `<>%1`, `>%1`, `<%1`,
//! `%1..`, `..%1` and `%1|%2`; and corpus:"LT FTN Variant Tests"/Record_SetFilterNotEqual. The other texts, filter texts,
//! sources of the value and record states are cells of the open probe of the assumption number-field-text-with-letter. The
//! runner does not know how a value was written (a parameter in the pinned cells, a literal elsewhere), so every call runs
//! through that entry. The cells of corpus PR 1552 (`pr1552_call`) keep their own entry.

use super::{Call, CellAt, Written};
use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::fieldref_variant_cells::text_evaluate_error;
use al_builtins::native::Signal;
use al_builtins::value::{RecordState, RtType, Value};

/// The filter texts of one value the cells measure.
const ONE_VALUE: &[&str] = &["%1", "<>%1", ">%1", "<%1", ">=%1", "<=%1", "%1..", "..%1"];
/// The filter texts of two values the cells measure: each names both, the first one first.
const TWO_VALUES: &[&str] = &["%1|%2", "%1..%2", "<>%1&<>%2"];

/// Printable ASCII with at least one letter: no number of any of the three types, an exponent (`1E5`) and hexadecimal digits
/// (`0X1F`) among them.
pub(super) fn text_with_letter(s: &str) -> bool {
    s.bytes().all(|b| matches!(b, b' '..=b'~')) && s.bytes().any(|b| b.is_ascii_alphabetic())
}

/// Whether the call `at` with this filter text is one the cells measure, for its first value: BC converts the values in their
/// order, so the first one raises whatever the second is.
fn measured_form(at: CellAt, text: Option<&Value>) -> bool {
    match at.call {
        Call::FieldRefSetRange | Call::RecordSetRange => matches!(at.values, 1 | 2),
        Call::FieldRefSetFilter | Call::FieldRefSetFilterOther | Call::RecordSetFilter => {
            let forms = match at.values {
                1 => ONE_VALUE,
                2 => TWO_VALUES,
                _ => return false,
            };
            forms.contains(&crate::filter_text_arg::filter_text(text).as_str())
        }
    }
}

impl Session {
    /// The Evaluate error the first value `v` of the call `at` on a field of type `ty` of `rec` raises, through the assumption
    /// number-field-text-with-letter; `None` for a call no cell measures. In
    /// an en-US session: BC writes the text in the session's language. A Record takes only a Variant there (BC does not compile
    /// a typed text into a number field). `Record.SetFilter` in filter group 6 is left out: it raises nothing there.
    pub(super) fn text_with_letter_error(
        &self,
        v: &Value,
        ty: &RtType,
        rec: &RecordState,
        at: CellAt,
        text: Option<&Value>,
    ) -> Option<Signal> {
        let (Value::Text(s) | Value::Code(s)) = v else {
            return None;
        };
        let on_record = matches!(at.call, Call::RecordSetRange | Call::RecordSetFilter);
        let raises = matches!(ty, RtType::Integer | RtType::BigInteger | RtType::Decimal)
            && text_with_letter(s)
            && (!on_record || at.written == Some(Written::Variant))
            && measured_form(at, text)
            && !(at.call == Call::RecordSetFilter && rec.filter_group == 6)
            && self.global_language() == 1033
            && al_builtins::format::FormatCtx::language(self) == 1033;
        if !raises {
            return None;
        }
        assume(Assumption::NumberFieldTextWithLetter);
        text_evaluate_error(s, ty, self.has(al_version::Gate::FieldRefTextNumberEvaluateErrorFrom28))
    }
}
