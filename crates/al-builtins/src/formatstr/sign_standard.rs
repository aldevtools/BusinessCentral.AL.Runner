//! `<Sign[,N]><Standard Format,M>` on a Decimal, where BC writes no number (corpus PR 3028, codeunit LT Decimal Field Fmt
//! Codes; assumption `decimal-field-format-string`). Measured on a DecimalPlaces field, a FieldRef and a variable without a
//! format region and under de-DE, without a Length. `native::format_fns` says which of its sources take it.

use super::fail;
use crate::assumptions::{Assumption, assume};
use crate::format::{FormatCtx, region_in_force};
use crate::value::Value;

/// What BC gives for `Format(value, len, template)` when the string is one `<Sign>` code (widths measured: none, 1, 3)
/// followed by one `<Standard Format,M>`, in any spelling: for M = 2 the character U+0002 behind the sign, padded to the Sign
/// width, and for 0, 3, 4 and 9 an error. `None` for every other string, value and state.
pub(crate) fn sign_before_standard(
    value: &Value,
    len: i32,
    template: &str,
    ctx: &dyn FormatCtx,
) -> Option<Result<String, String>> {
    let Value::Decimal(d) = value else {
        return None;
    };
    let region = region_in_force(ctx);
    if len != 0 || ctx.region_unpinned().is_some() || !matches!(region.as_deref(), None | Some("de-DE" | "de-de")) {
        return None;
    }
    let lower = template.to_ascii_lowercase();
    let (sign, standard) = lower.strip_prefix('<')?.strip_suffix('>')?.split_once("><")?;
    let width = match sign {
        "sign" => 0,
        "sign,1" => 1,
        "sign,3" => 3,
        _ => return None,
    };
    let out = match standard.strip_prefix("standard format,")? {
        "2" => {
            let minus = if d.is_sign_negative() && !d.is_zero() { "-" } else { "" };
            Ok(format!("{minus:>width$}\u{2}"))
        }
        "0" | "3" | "4" | "9" => Err(fail(crate::format::FormatFail::Error {
            message: "Index was outside the bounds of the array.".into(),
            code: "AL:IndexOutOfRange".into(),
        })),
        _ => return None,
    };
    assume(Assumption::DecimalFieldFormatString);
    Some(out)
}
