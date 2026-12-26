//! `SetValue` of a text on a Decimal control: the VM side of `al_builtins::pagefmt::typed_decimal`, under the assumption
//! `testpage-typed-decimal-places`. Entry point: `typed_decimal_entry`.
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::pagefmt::typed_decimal::{self, Typed};
use al_builtins::pagefmt::{ControlFormat, ParseError};

impl Session {
    /// What the text `text`, handed to the Decimal control `idx` with format `fmt`, reads as. `None`: no text on a Decimal control,
    /// or a language whose refusal texts are not measured; `parse_control_text` reads it then. A number with too many places is
    /// refused with `refuse`, unless the page shows no row (corpus-pr2842:"TP Typed Decimal Routes"/Route_NoRow).
    pub(super) fn typed_decimal_entry(
        &self,
        (st, idx): (&St, usize),
        (ty, arg): (&RtType, &Value),
        fmt: &ControlFormat,
        from_variant: bool,
        refuse: &dyn Fn(String) -> Signal,
        caption: &str,
    ) -> Result<Option<Result<Value, ParseError>>, Signal> {
        let (RtType::Decimal, Value::Text(text) | Value::Code(text)) = (ty, arg) else {
            return Ok(None);
        };
        let language = al_builtins::format::FormatCtx::language(self);
        if !typed_decimal::language_measured(language) {
            return Ok(None);
        }
        let max = fmt.most_places();
        // What the entry read as before; the assumption marks each entry that now reads differently.
        let before = al_builtins::pagefmt::parse_control_text(text, ty, fmt, &|_, _| None).ok();
        let number = |d: rust_decimal::Decimal| {
            if !matches!(&before, Some(Value::Decimal(b)) if *b == d) {
                assume(Assumption::TestPageTypedDecimalPlaces);
            }
            Ok(Some(Ok(Value::Decimal(d))))
        };
        if from_variant {
            if let Some(d) = typed_decimal::read_in_variant(text, max) {
                return number(d);
            }
            assume(Assumption::TestPageTypedDecimalPlaces);
            let message = typed_decimal::not_evaluated(text, language).unwrap_or_default();
            return Err(error_code(message, "Evaluate:Format"));
        }
        match typed_decimal::read(text, max) {
            Typed::Number(d) => number(d),
            Typed::TooManyPlaces(_) if !self.shows_no_row(st, idx) => {
                assume(Assumption::TestPageTypedDecimalPlaces);
                Err(refuse(typed_decimal::places_refusal(text, caption, max)))
            }
            Typed::TooManyPlaces(d) => number(d),
            Typed::Refused(_) => {
                if before.is_some() {
                    assume(Assumption::TestPageTypedDecimalPlaces);
                }
                Ok(Some(Err(ParseError::Invalid)))
            }
        }
    }

    /// How the refusal of a number outside MinValue / MaxValue names the Decimal `d`: a typed number with the places it was typed
    /// with, any other with the places of the control; never with thousands separators (corpus-pr2842:"TP Typed Decimal
    /// Entries"/Text_Bounds_1, Text_Bounds_2, Variant_Bounds; `*_Bound*` of the standalone app `Typed decimal rest`).
    pub(super) fn decimal_beyond_bound(
        &self,
        d: rust_decimal::Decimal,
        typed: bool,
        places: Option<(u32, u32)>,
    ) -> String {
        let shown = match typed {
            true => d.to_string(),
            false => al_builtins::pagefmt::decimal_text(&d, places.unwrap_or((2, 2))).replace(',', ""),
        };
        if shown != format!("{d:.2}") {
            assume(Assumption::TestPageTypedDecimalPlaces);
        }
        shown
    }
}
