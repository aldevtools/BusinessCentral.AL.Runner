//! What applies to `Format(Rec.Field, Length, FormatString)` of a Decimal field with places ([`route`]) and to
//! `Format(FieldRef, Length, FormatString)` ([`fieldref_formats_stored_value`]): decided from the kind of field, the string,
//! whether there is a Length, and the BC series. `format_fns` carries the answer out
//! (corpus:"LT R6901 Dec Field Format", al-runner issue 6901; assumption `decimal-field-format-string`).

/// The kind of a Decimal field with places: the mode that `al-sema` `decimal_field_places` hands to `format_decimal_field`.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum FieldKind {
    /// Mode 0: DecimalPlaces; the places always hold.
    DecimalPlaces,
    /// Mode 1: an amount (AutoFormatType 1) without AutoFormatExpression. It rounds from BC 28 only; BC 27 writes every digit
    /// (format-evaluate/AtPrecisionStandardFormat2.al:684-723, `#else` side, and :883-967).
    Amount,
    /// Mode 2: a unit amount (AutoFormatType 2) without one. Its places hold under a format string only (:883-967); a format
    /// number and `<Standard Format,2>` keep every digit (:684).
    UnitAmount,
    /// Mode 3: a field with an AutoFormatExpression; the places always hold.
    Expression,
}

impl FieldKind {
    pub(super) fn of_mode(mode: i64) -> Self {
        match mode {
            1 => Self::Amount,
            2 => Self::UnitAmount,
            3 => Self::Expression,
            _ => Self::DecimalPlaces,
        }
    }
}

/// How a format string on a Decimal field is carried out.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum Route {
    /// As on a Decimal variable with the unrounded value.
    Variable,
    /// The same, where the field had no answer before: runs under the assumption.
    MarkedVariable,
    /// As format number 2 with the field's places.
    Number2,
    /// By the field's rule (`format_fns::format_field_string`). `unpadded`: `<Standard Format,N>` takes no field places.
    Field { unpadded: bool },
    /// Not measured.
    Refused,
}

/// Whether the string is measured under the report format region in force. A region changes the separators only
/// (`formatstr::region`), never the places, so nothing else here asks for it.
pub(super) fn region_measured(template: &str, ctx: &dyn crate::format::FormatCtx) -> bool {
    use crate::formatstr::region;
    region::measured(ctx)
        && (crate::format::region_in_force(ctx).is_none() || !region::comma_with_standard_or_precision(template))
}

/// The one table. `from28`: BC 28 and later. `measured`: [`region_measured`].
/// - Where the region is not measured, a covered string (`covered_field_template`, every spelling of a lone 0, 1 or 9 among
///   them) keeps its former answer, and any other string is not served.
/// - `<precision,..>` in another case than `<Precision,..>` formats the stored value, as a variable does (corpus PR 3028).
/// - A `<Sign>` before a standard format gives no number in BC (`formatstr::sign_standard`, which the caller asks first for
///   a DecimalPlaces field and a variable). Every other source keeps its former answer here.
/// - A string with a `<Precision,..>` code formats the value by itself (corpus:"LT AT Precision Std Format 2"/QS_AutoFormatFields_EnUs, `P22S2` and `P2S2` of every field).
/// - A lone `<Standard Format,0|1|9>`, in any spelling and with any Length, takes the places of every kind of field, also on the
///   27 series; there only the amount is the variable's text (corpus PR 3028).
/// - `<Standard Format,2>` alone is format number 2 (`S2`: `1234.6` for the `<Precision,1:1>` field, `1234.57` for the amount
///   from BC 28). The unit amount takes its places there, as with 3 and 4 (corpus PR 3028).
/// - Any other lone standard format with a Length is not measured on a field.
/// - On the 27 series the unit amount takes the field's places for the measured strings only ([`unit_amount_places_on_27`])
///   and is the variable's text otherwise; the expression field takes the covered strings only.
pub(super) fn route(kind: FieldKind, template: &str, with_length: bool, from28: bool, measured: bool) -> Route {
    let unit_amount = kind == FieldKind::UnitAmount;
    let unmeasured = if unit_amount { Route::Variable } else { Route::Refused };
    if template.contains("<Precision,") || (kind == FieldKind::Amount && !from28) {
        return Route::Variable;
    }
    if has_precision(template) {
        return if measured && !unit_amount {
            Route::MarkedVariable
        } else {
            unmeasured
        };
    }
    let covered = covered_field_template(template);
    if !measured || sign_and_standard(template) {
        return match (covered, unit_amount && !FIELD_FORMAT_STRINGS.contains(&template)) {
            (true, false) => Route::Field { unpadded: true },
            _ => unmeasured,
        };
    }
    match lone_standard_format(template) {
        Some("0" | "1" | "9") => return Route::Field { unpadded: false },
        Some(_) if template == "<Standard Format,2>" && !unit_amount => return Route::Number2,
        Some(_) if with_length => return unmeasured,
        _ => {}
    }
    if !template.contains('<') {
        return unmeasured;
    }
    match kind {
        FieldKind::UnitAmount if !from28 && !unit_amount_places_on_27(template, with_length) => Route::Variable,
        FieldKind::Expression if !from28 && !covered_field_template(template) => Route::Refused,
        // Measured with the field's places (corpus PR 3028); another standard format beside text keeps the former answer.
        FieldKind::Expression if !from28 => Route::Field {
            unpadded: template != "<Standard Format,0> EUR",
        },
        _ => Route::Field { unpadded: false },
    }
}

/// `Format(FieldRef, Length, template)` of a Decimal field formats the stored value as a variable does, for every kind of
/// field. Not served: a string without any code, `<Sign>` with `<Standard Format,..>`, and a region that is not measured.
pub(super) fn fieldref_formats_stored_value(template: &str, measured: bool) -> bool {
    template.contains('<') && measured && !sign_and_standard(template)
}

/// A `<Precision,..>` code in any case.
fn has_precision(template: &str) -> bool {
    template.to_ascii_lowercase().contains("<precision,")
}

fn sign_and_standard(template: &str) -> bool {
    let lower = template.to_ascii_lowercase();
    (lower.contains("<sign>") || lower.contains("<sign,")) && lower.contains("<standard format,")
}

/// A Decimal variable raises the invalid-format error for every unmeasured `<1000Character,x>` with `<Integer Thousand>`
/// (`formatstr::separators`), also where BC takes the string. A field and a FieldRef do not repeat that error.
pub(super) fn error_of_the_variable_only<T>(template: &str, out: &Result<T, crate::native::Signal>) -> bool {
    template.contains("<1000Character,") && matches!(out, Err(crate::native::Signal::Error(_)))
}

/// The number of a template that is one `<Standard Format,N>` code. The name is read in any case, as BC does
/// (`<standard format,0>`, `<STANDARD FORMAT,9>`: corpus PR 3028).
pub(super) fn lone_standard_format(template: &str) -> Option<&str> {
    const NAME: &str = "<Standard Format,";
    let name = template.get(..NAME.len())?;
    let number = template[NAME.len()..].strip_suffix('>')?;
    (name.eq_ignore_ascii_case(NAME) && number.parse::<i32>().is_ok()).then_some(number)
}

/// The strings for which the unit amount takes the field's places on the 27 series: [`FIELD_FORMAT_STRINGS`], the other
/// strings measured there, and without a Length one `<Standard Format,2|3|4>` code alone or with text (corpus PR 3028,
/// al-runner issue 12400). Only [`FIELD_FORMAT_STRINGS`] says that a corpus case pins the text without a mark.
fn unit_amount_places_on_27(template: &str, with_length: bool) -> bool {
    let one_standard_format = || {
        let lower = template.to_ascii_lowercase();
        lower.matches('<').count() == 1
            && ["2", "3", "4"]
                .iter()
                .any(|n| lower.contains(&format!("<standard format,{n}>")))
    };
    FIELD_FORMAT_STRINGS.contains(&template)
        || matches!(
            template,
            "<Integer><Comma,.><Decimals>"
                | "<Sign><Integer Thousand><Decimals><Comma,!>"
                | "<1000Character,.><Integer Thousand><Decimals>"
                | "<1000Character, ><Integer Thousand><Decimals>"
                | "<Standard Format,3> X"
                | "A<Standard Format,4>"
                | "<Standard Format,0> EUR"
        )
        || (!with_length && one_standard_format())
}

/// The format strings measured on Decimal fields with places: DecimalPlaces 2:2, 0:0, 3:5, 0:5, and AutoFormatType 1 (2:2 from
/// BC 28), 2 and 10 with `<Precision,1:1>` (corpus:"LT AT Precision Std Format 2"/RO_IntegerOfDecimalPlacesField_Repro, corpus:"LT AT Precision Std Format 2"/RoQsRow, corpus:"LT AT Precision Std Format 2"/RoRoRow, corpus:"LT AT Precision Std Format 2"/RoQsValues, corpus:"LT AT Precision Std Format 2"/RoRoValues, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_AutoFormatFields_EnUs_1, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_AutoFormatFields_EnUs_2, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_AutoFormatFields_EnUs_3, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_AutoFormatFields_EnUs_4, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_1, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_2, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_3, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_4, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_DeDe, RO_* tests: the
/// values 5, 1234, 1234.5678, -0.5, 0 and -1234567.25; the same under GlobalLanguage 1031).
pub(super) const FIELD_FORMAT_STRINGS: &[&str] = &[
    "<Integer>",
    "<Integer Thousand>",
    "<Decimals>",
    "<Integer><Decimals>",
    "<Sign><Integer Thousand><Decimals>",
    "<Standard Format,0>",
    "<Standard Format,1>",
    "<Standard Format,9>",
    "<Integer Thousand><Decimals,3>",
    "<Integer>.<Decimals>",
];

/// The format string holds only codes the probe measured on fields of every places: `<Integer>`, `<Integer,N>`, `<Integer Thousand>`,
/// `<Decimals>`, `<Decimals,N>`, `<Decimal>`, `<Decimal,N>`, `<Sign>`, `<Filler Character,0>` and `<Standard Format,0|1|9>`, with
/// literal text between them. Any other code (`<Comma,..>`, `<Thousands,..>`, a date code, `<Precision,..>`) is not covered.
pub(super) fn covered_field_template(template: &str) -> bool {
    let mut rest = template;
    let mut codes = 0;
    while let Some(open) = rest.find('<') {
        let after = &rest[open + 1..];
        let Some(close) = after.find('>') else {
            return false;
        };
        let code = &after[..close];
        let (name, arg) = match code.split_once(',') {
            Some((n, a)) => (n, Some(a)),
            None => (code, None),
        };
        let number = |a: &str| !a.is_empty() && a.len() <= 2 && a.bytes().all(|b| b.is_ascii_digit());
        let ok = match (name.to_ascii_lowercase().as_str(), arg) {
            ("integer", None | Some(_)) | ("decimals" | "decimal", None | Some(_)) if arg.is_none_or(number) => true,
            ("integer thousand", None) | ("sign", None) => true,
            ("filler character", Some("0")) => true,
            ("standard format", Some("0" | "1" | "9")) => true,
            _ => false,
        };
        if !ok {
            return false;
        }
        codes += 1;
        rest = &after[close + 1..];
    }
    codes > 0
}

#[cfg(test)]
mod tests {
    use super::covered_field_template as c;
    use super::{FieldKind, Route, route};

    #[test]
    fn digit_codes_are_covered_and_the_rest_is_not() {
        assert!(c("<Integer,4><Filler character,0><Decimal,4><Filler character,0>"));
        assert!(c("<Sign><Integer Thousand><Decimals>"));
        assert!(c("<Integer>.<Decimals>"));
        assert!(c("<Standard Format,9>"));
        assert!(!c("<Standard Format,2>"));
        assert!(!c("<Integer><Comma,.><Decimals>"));
        assert!(!c("<Precision,2:4><Integer>"));
        assert!(!c("<Integer,x>"));
        assert!(!c("<Filler Character,#>"));
        assert!(!c("plain text"));
        assert!(!c("<Integer"));
    }

    /// The rows of the table, per kind: DecimalPlaces, amount, unit amount, expression; first the 27 series, then 28 and later.
    #[test]
    fn route_table() {
        const F: Route = Route::Field { unpadded: false };
        const U: Route = Route::Field { unpadded: true };
        use Route::{Number2 as N, Refused as R, Variable as V};
        let rows = [
            ("<Precision,2:2><Integer>", false, [V, V, V, V], [V, V, V, V]),
            ("<Standard Format,0>", false, [F, V, F, F], [F, F, F, F]),
            ("<STANDARD format,9>", true, [F, V, F, F], [F, F, F, F]),
            ("<Standard Format,2>", true, [N, V, V, N], [N, N, V, N]),
            ("<Standard Format,3>", true, [R, V, V, R], [R, R, V, R]),
            ("<Standard Format,3>", false, [F, V, F, R], [F, F, F, F]),
            ("<Standard Format,2>", false, [N, V, F, N], [N, N, F, N]),
            ("no code", false, [R, V, V, R], [R, R, V, R]),
            ("<Integer><Decimals>", true, [F, V, F, U], [F, F, F, F]),
            ("<Integer><Comma,.><Decimals>", false, [F, V, F, R], [F, F, F, F]),
            (
                "\u{e9}\u{e9}\u{e9}\u{e9}\u{e9}\u{e9}\u{e9}\u{e9}\u{e9}",
                false,
                [R, V, V, R],
                [R, R, V, R],
            ),
        ];
        for (template, with_length, on27, from28) in rows {
            for mode in 0..4 {
                let kind = FieldKind::of_mode(mode as i64);
                assert_eq!(
                    route(kind, template, with_length, false, true),
                    on27[mode],
                    "27 {kind:?} {template}"
                );
                assert_eq!(
                    route(kind, template, with_length, true, true),
                    from28[mode],
                    "28 {kind:?} {template}"
                );
            }
        }
    }

    /// Under a format region that is not measured the former answer, and `<precision,..>` in another case under every one:
    /// DecimalPlaces, amount, unit amount, expression from 28.
    #[test]
    fn route_keeps_the_former_answer() {
        const U: Route = Route::Field { unpadded: true };
        use Route::{MarkedVariable as M, Refused as R, Variable as V};
        let rows = [
            ("<Standard Format,0>", false, [U, U, U, U]),
            ("<standard format,9>", false, [U, U, V, U]),
            ("<Integer><Standard format,1>", false, [U, U, V, U]),
            ("<precision,2:2><Integer>", false, [R, R, V, R]),
            ("<precision,2:2><Integer>", true, [M, M, V, M]),
        ];
        for (template, measured, want) in rows {
            for (mode, want) in (0..).zip(want) {
                let got = route(FieldKind::of_mode(mode), template, false, true, measured);
                assert_eq!(got, want, "{mode} {template}");
            }
        }
    }
}
