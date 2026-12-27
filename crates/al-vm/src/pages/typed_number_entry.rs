//! `SetValue` of a text on a Decimal control: the VM side of `al_builtins::pagefmt::typed_number`, under the assumption
//! `testpage-typed-decimal-places`. Entry point: `typed_number_entry`.
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::pagefmt::typed_number::{self, Typed};
use al_builtins::pagefmt::{ControlFormat, ParseError};

impl Session {
    /// What the text `text`, handed to the Decimal control `idx` with format `fmt`, reads as. `None`: no text on a Decimal control,
    /// or a language whose refusal texts are not measured; `parse_control_text` reads it then. A number with too many places is
    /// refused with `refuse`, unless the page shows no row (corpus-pr2842:"TP Typed Decimal Routes"/Route_NoRow).
    pub(super) fn typed_number_entry(
        &self,
        (st, idx): (&St, usize),
        (ty, arg): (&RtType, &Value),
        fmt: &ControlFormat,
        from_variant: bool,
        refuse: &dyn Fn(String) -> Signal,
        caption: &str,
    ) -> Result<Option<Result<Value, ParseError>>, Signal> {
        let (Value::Text(text) | Value::Code(text)) = arg else {
            return Ok(None);
        };
        let language = al_builtins::format::FormatCtx::language(self);
        if !typed_number::language_measured(language) {
            return Ok(None);
        }
        if matches!(ty, RtType::Integer | RtType::BigInteger) {
            return typed_integer(text, (ty, language), fmt, from_variant);
        }
        if !matches!(ty, RtType::Decimal) {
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
            if let Some(d) = typed_number::read_in_variant(text, max) {
                return number(d);
            }
            assume(Assumption::TestPageTypedDecimalPlaces);
            let message = typed_number::not_evaluated(text, "Decimal", language).unwrap_or_default();
            return Err(error_code(message, "Evaluate:Format"));
        }
        match typed_number::read(text, max) {
            Typed::Number(d) => number(d),
            Typed::TooManyPlaces(_) if !self.shows_no_row(st, idx) => {
                assume(Assumption::TestPageTypedDecimalPlaces);
                Err(refuse(typed_number::places_refusal(text, caption, max)))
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

    /// The sentence behind "Your entry of ..." that says why a number control refuses the typed text `text`, with a blank in front;
    /// empty where BC gives none or none is measured. An Integer variable has it
    /// (corpus:"W2 Assign Tests"/ValueAssign_IntegerControl_TextAndNonNumber), and a table field on a card
    /// (corpus:"LT AH Card Tests"/Close_AfterFailedIntegerConversion, corpus:"LT P82 TestField"/SetValue_Invalid);
    /// a table field on a list is not pinned.
    pub(super) fn number_refusal_reason(
        &self,
        st: &St,
        (ty, text): (&RtType, &str),
        (rec_bound, card_field): (bool, bool),
        no_row: bool,
        no_source_expr: bool,
    ) -> Result<String, Signal> {
        match ty {
            RtType::Integer if rec_bound && !card_field => unsupported(
                "SetValue of a text that is not a number on an Integer field of a list or of a page without a row (the text is not pinned)",
            ),
            RtType::Integer => Ok(cant_evaluate(text, "Integer")),
            // corpus-pr2842:"TP Typed Number Forms"/Typed_Integer3; corpus-pr2842:"TP Typed Number Shapes"/Words_1036.
            RtType::BigInteger
                if card_field
                    && self.is_card(st)
                    && typed_number::language_measured(al_builtins::format::FormatCtx::language(self)) =>
            {
                assume(Assumption::TestPageTypedDecimalPlaces);
                Ok(cant_evaluate(text, "BigInteger"))
            }
            RtType::Decimal => {
                // A page variable on a card with a source table (the same app: Typed_Var).
                let measured = typed_number::language_measured(al_builtins::format::FormatCtx::language(self));
                let variable = measured && !rec_bound && !no_source_expr && self.is_card(st) && self.has_source(st);
                if variable {
                    assume(Assumption::TestPageTypedDecimalPlaces);
                }
                // A list (testpage/PnC07TestPage.al:ValueAssign_Number_FromText_And_Decimal), a card
                // (corpus:"LT AH Card Tests"/Close_AfterFailedDecimalConversion, corpus:"LT P82 TestField"/SetValue_Invalid).
                if !((rec_bound && !no_row) || no_source_expr || variable) {
                    return Ok(String::new());
                }
                // Another sentence than the whole text quoted is this assumption's, in the languages measured.
                let whole = typed_number::not_a_part(text);
                let why = typed_number::refusal(text);
                if why == whole || !measured {
                    return Ok(format!(" {whole}"));
                }
                assume(Assumption::TestPageTypedDecimalPlaces);
                Ok(format!(" {why}"))
            }
            _ => Ok(String::new()),
        }
    }

    /// How the refusal of a number outside MinValue / MaxValue names the Decimal `d`: a typed number with the places it was typed
    /// with, any other with the places of the control; never with thousands separators. Under a language that is not measured the
    /// answer without the assumption stays, its refusal of more than two places too
    /// (corpus-pr2842:"TP Typed Decimal Entries"/Text_Bounds_1, Text_Bounds_2, Variant_Bounds;
    /// corpus-pr2842:"TP Typed Number Forms"/Typed_BoundText1, Decimal_Bound1, Variant_Bound1).
    pub(super) fn decimal_beyond_bound(
        &self,
        d: rust_decimal::Decimal,
        typed: bool,
        on_the_page: bool,
        fmt: &ControlFormat,
    ) -> Result<String, Signal> {
        let (control, before) = fmt.decimal_texts(&d);
        let shown = if typed { d.to_string() } else { control.replace(',', "") };
        // Without the assumption a number with more than two places was refused, and a bound of the page field showed the control's
        // text (corpus:"LT P119 PgProps Tests"/P119_PageMinMax).
        let pinned = if on_the_page { before } else { format!("{d:.2}") };
        if !typed_number::language_measured(al_builtins::format::FormatCtx::language(self)) {
            if d.normalize().scale() > 2 {
                return unsupported(
                    "SetValue outside MinValue/MaxValue with more than two decimals (how BC shows the value is not pinned)",
                );
            }
            return Ok(pinned);
        }
        if shown != pinned || d.normalize().scale() > 2 {
            assume(Assumption::TestPageTypedDecimalPlaces);
        }
        Ok(shown)
    }
}

/// The English sentence of a refused Integer entry, the Evaluate error of the type, with a blank in front.
fn cant_evaluate(text: &str, ty: &str) -> String {
    format!(" {}", typed_number::not_evaluated(text, ty, 1033).unwrap_or_default())
}

/// The text `text` handed to an Integer or BigInteger control, where it reads otherwise than `parse_control_text` reads it: a typed
/// one takes thousands separators, a sign at the end, parentheses and zeros behind the point; one in a Variant raises the Evaluate
/// error (corpus-pr2842:"TP Typed Number Forms"/Typed_Integer1 to Typed_Integer5, Variant_Int).
fn typed_integer(
    text: &str,
    (ty, language): (&RtType, i32),
    fmt: &ControlFormat,
    from_variant: bool,
) -> Result<Option<Result<Value, ParseError>>, Signal> {
    // The empty text in a Variant is no number either (corpus-pr2842:"TP Typed Number Shapes"/NoRow_Variant).
    if !(from_variant && text.is_empty())
        && al_builtins::pagefmt::parse_control_text(text, ty, fmt, &|_, _| None).is_ok()
    {
        return Ok(None);
    }
    if from_variant {
        assume(Assumption::TestPageTypedDecimalPlaces);
        let name = if matches!(ty, RtType::Integer) {
            "Integer"
        } else {
            "BigInteger"
        };
        return Err(error_code(
            typed_number::not_evaluated(text, name, language).unwrap_or_default(),
            "Evaluate:Format",
        ));
    }
    let value = typed_number::read_integer(text, matches!(ty, RtType::BigInteger)).and_then(|d| match ty {
        RtType::Integer => i32::try_from(d).ok().map(Value::Integer),
        _ => i64::try_from(d).ok().map(Value::BigInteger),
    });
    Ok(value.map(|v| {
        assume(Assumption::TestPageTypedDecimalPlaces);
        Ok(v)
    }))
}
