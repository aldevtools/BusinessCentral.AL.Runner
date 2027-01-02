//! Which separators a report format region gives the number elements of a format string on a Decimal. The region never changes
//! the places: those are the field's (`field_places`, `native::format_field_codes`). Measured on fields, FieldRefs and variables
//! without a region and under de-DE, en-US and fr-CH (corpus PR 3028, codeunit LT Decimal Field Fmt Region; assumption
//! `decimal-field-format-string`). Every other region keeps the answers it had.

use super::fail;
use crate::assumptions::{Assumption, assume};
use crate::format::{FormatCtx, FormatFail, WithoutRegion, format_value, in_region_separators, region_in_force};
use crate::value::Value;

/// Whether format strings on a Decimal are measured under the region in force (none is one of them).
pub(crate) fn measured(ctx: &dyn FormatCtx) -> bool {
    ctx.region_unpinned().is_none()
        && region_in_force(ctx).is_none_or(|r| matches!(r.as_str(), "de-DE" | "de-de" | "en-US" | "fr-CH"))
}

/// The refusal of `Format(v, 0, std)` for a Decimal under de-DE or fr-CH, which [`standard_format`] answers in the region's
/// separators; en-US keeps the answer of `Format(v, 0, std)`. A caller with a shape that is not measured there returns it:
/// a `<Sign>` before the code (BC writes a control character for format 2), a unit amount field's lone format 2, 3 or 4
/// without its field's places.
pub(crate) fn refusal_the_region_answers(v: &Value, std: i32, ctx: &dyn FormatCtx) -> Option<String> {
    let region = region_in_force(ctx)?;
    if !matches!(v, Value::Decimal(_)) || !(0..=9).contains(&std) || region == "en-US" || !measured(ctx) {
        return None;
    }
    match format_value(v, 0, std, ctx) {
        Err(FormatFail::Unsupported(refusal)) => Some(refusal),
        _ => None,
    }
}

/// `<Standard Format,std>` of `v`. Where `Format(Value, 0, std)` has no answer for a Decimal under de-DE or fr-CH: 0, 1, 3
/// and 4 are written in the region's separators, 2 and 9 as without a region, 5 to 8 raise their error.
pub(super) fn standard_format(v: &Value, std: i32, ctx: &dyn FormatCtx) -> Result<String, String> {
    if refusal_the_region_answers(v, std, ctx).is_none() {
        return format_value(v, 0, std, ctx).map_err(fail);
    }
    assume(Assumption::DecimalFieldFormatString);
    let plain = format_value(v, 0, std, &WithoutRegion(ctx)).map_err(fail)?;
    Ok(standard_separators(&plain, std, v, ctx))
}

/// The en-US text of the Decimal `v` in standard format `std` in the region's separators; 2 and 9 are the same in every region.
pub(super) fn standard_separators(plain: &str, std: i32, v: &Value, ctx: &dyn FormatCtx) -> String {
    if matches!(std, 2 | 9) {
        return plain.to_string();
    }
    in_region_separators(plain, None, v, ctx)
}

/// The decimal separator of the two strings whose `<Comma,.>` stands before the decimals. `None`: the region's, which a
/// measured region writes (corpus PR 3028). Beside a `<Precision,..>` only Length 0, no field places and language 1033 under
/// de-DE or fr-CH are measured (cells D05 and D06 of al-runner issue 12214); any other call keeps the `.`.
pub(super) fn point_before_decimals(
    template: &str,
    length: i32,
    (min_decimals, negative_zero, _): super::FieldPlaces,
    ctx: &dyn FormatCtx,
) -> Option<char> {
    let replaced = if template.contains("<Precision,") {
        length == 0
            && min_decimals == 0
            && !negative_zero
            && ctx.language() == 1033
            && ctx.region_unpinned().is_none()
            && matches!(region_in_force(ctx).as_deref(), Some("de-DE" | "fr-CH"))
    } else {
        measured(ctx)
    };
    (!replaced).then_some('.')
}

/// Whether the string has a `<Comma,x>` and a `<Standard Format,..>` or `<Precision,..>` code: not measured under a region.
pub(crate) fn comma_with_standard_or_precision(template: &str) -> bool {
    let lower = template.to_ascii_lowercase();
    lower.contains("<comma,") && (lower.contains("<standard format,") || lower.contains("<precision,"))
}

/// A text the format region's separators changed runs under the assumption, under fr-CH also under the field's.
pub(super) fn assume_region_text(text: &str, without: &str, ctx: &dyn FormatCtx) {
    if text != without {
        assume(Assumption::FormatLengthNumberString);
        if region_in_force(ctx).is_some_and(|r| r == "fr-CH") {
            assume(Assumption::DecimalFieldFormatString);
        }
    }
}
