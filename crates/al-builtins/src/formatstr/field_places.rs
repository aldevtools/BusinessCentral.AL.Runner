//! `<Standard Format,N>` in a format string of a Decimal that has places: a table field's (`FieldPlaces`), or those of a
//! `<Precision,A:B>` code before it.

use super::fail;
use crate::assumptions::{Assumption, assume};
use crate::format::{FormatCtx, WithoutRegion, format_value, in_region_separators};
use crate::value::Value;

/// What a Decimal field adds to its value, already rounded to the field's most places: the fewest places, whether the
/// value was negative before it was rounded to zero, and whether `<Standard Format,N>` takes neither (a field with an
/// AutoFormatExpression on the 27 series, `native::format_fns`). `(0, false, false)` for a value that is no field.
pub(crate) type FieldPlaces = (u32, bool, bool);

/// `<Standard Format,std>` of a field's value: the fewest places and the minus of a value that rounded to zero show as in
/// `<Decimals>` and `<Sign>`. Marked where they change the text.
pub(super) fn standard_format(v: &Value, std: i32, places: FieldPlaces, ctx: &dyn FormatCtx) -> Result<String, String> {
    let plain = format_value(v, 0, std, ctx).map_err(fail)?;
    let (min, negative_zero, unpadded) = places;
    if unpadded || (min == 0 && !negative_zero) || !matches!(v, Value::Decimal(_)) {
        return Ok(plain);
    }
    let text = padded(v, std, places, ctx)?;
    if text != plain {
        assume(Assumption::DecimalFieldFormatString);
    }
    Ok(text)
}

/// `v` in standard format `std` with zeros added up to `min` decimals and, for `negative_zero`, a minus. Formats 3 and 4 end
/// with the sign (a blank or a minus): the decimals are padded before it.
pub(super) fn padded(
    v: &Value,
    std: i32,
    (min, negative_zero, _): FieldPlaces,
    ctx: &dyn FormatCtx,
) -> Result<String, String> {
    // The region's own text keeps its refusals; the decimals are padded on the text without a region, which then gets the
    // separators.
    let regional = format_value(v, 0, std, ctx).map_err(fail)?;
    let mut text = format_value(v, 0, std, &WithoutRegion(ctx)).map_err(fail)?;
    let sign_last = matches!(std, 3 | 4);
    let tail = if sign_last { text.pop() } else { None };
    let have = text.split_once('.').map_or(0, |(_, f)| f.len() as u32);
    if have < min {
        if have == 0 {
            text.push('.');
        }
        text.push_str(&"0".repeat((min - have) as usize));
    }
    match (negative_zero, sign_last) {
        (true, true) => text.push('-'),
        (true, false) => text.insert(0, '-'),
        (false, _) => text.extend(tail),
    }
    // Padding is pinned (corpus:"LT FCM Tests"/Format_Prec11Std0CommaComma_En): assumed only where the region's
    // separators change the padded text and it is no longer the region's own text.
    let written = in_region_separators(&text, None, ctx);
    if written != regional {
        super::assume_region_text(&written, &text);
    }
    Ok(written)
}
