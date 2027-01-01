//! `Format` of a Decimal field by the places the field takes: which answer stands where the field's rule and the plain
//! Decimal differ. `al-sema` `lower/decimal_format.rs` decides where the places come from and hands over a mode; `format_fns`
//! writes the text. Everything here that is not pinned runs under the assumption `decimal-field-places-source`.

use super::format_field_codes::FieldKind;
use super::format_fns::{decimal_field_by_places, format_2};
use super::*;
use crate::assumptions::{Assumption, add_hit_bits, assume, with_marks_apart};
use crate::pagefmt::{NO_MAXIMUM, parse_format_places};

/// The mode of an AutoFormatExpression with DecimalPlaces beside it: as an expression (mode 3), always under the assumption.
const EXPRESSION_BESIDE_PLACES: i64 = 4;
/// The mode of a `DecimalPlaces = a :` field that StrSubstNo, Message or Error substitutes: as mode 0, always under the
/// assumption.
const SUBSTITUTED_MINIMUM: i64 = 5;

/// `Format(Rec.Field, Length, FormatOrNumber)` of a Decimal field whose places lowering knows (arguments: the value, the
/// length, the format, `min:max`, the mode).
pub(super) fn format_decimal_field(
    ctx: &mut dyn Ctx,
    r: Option<&mut Value>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    let mode = int_arg(args, 4).unwrap_or(0);
    if let EXPRESSION_BESIDE_PLACES | SUBSTITUTED_MINIMUM = mode {
        assume(Assumption::DecimalFieldPlacesSource);
        args[4] = Value::Integer(if mode == EXPRESSION_BESIDE_PLACES { 3 } else { 0 });
        return decimal_field_by_places(ctx, r, args);
    }
    let places = args.get(3).and_then(text_of).and_then(|t| parse_format_places(&t));
    let no_maximum = matches!(places, Some((_, NO_MAXIMUM)));
    if no_maximum && FieldKind::of_mode(mode) == FieldKind::DecimalPlaces {
        return field_over_plain(ctx, args);
    }
    // A unit amount without an expression shows its two fewest places under a format number too, measured from BC 28 and for
    // a value of fewer places. Any other value keeps every digit.
    let fewer = matches!(args.first(), Some(Value::Decimal(d)) if d.normalize().scale() < 2);
    let by_string = matches!(args.get(2), Some(Value::Text(_) | Value::Code(_)));
    if FieldKind::of_mode(mode) == FieldKind::UnitAmount
        && !by_string
        && fewer
        && ctx.format_gate(al_version::Gate::AutoFormatAmountFieldRoundsFrom28)
    {
        args[4] = Value::Integer(3);
        return field_over_plain(ctx, args);
    }
    decimal_field_by_places(ctx, r, args)
}

/// The text by the field's places under the assumption. The answer of a plain Decimal, unmarked, stays where both are the
/// same and where the field's rule has no measured answer (a length, a format region, a string without a code).
pub(super) fn field_over_plain(ctx: &mut dyn Ctx, args: &mut [Value]) -> Result<Value, Signal> {
    let mut plain = args[..3].to_vec();
    let by_string = matches!(plain[2], Value::Text(_) | Value::Code(_));
    let (former, former_marks) = with_marks_apart(|| {
        if by_string {
            format_2(ctx, None, &mut plain)
        } else {
            format_1(ctx, None, &mut plain)
        }
    });
    if !by_string && crate::format::region_in_force(ctx).is_some() {
        add_hit_bits(former_marks);
        return former;
    }
    let (answer, marks) = with_marks_apart(|| decimal_field_by_places(ctx, None, args));
    let same = match (&former, &answer) {
        (_, Err(Signal::Unsupported(_))) | (Err(Signal::Error(_)), Err(_)) => true,
        (Ok(Value::Text(plain)), Ok(Value::Text(field))) => plain.as_str() == field.as_str(),
        _ => false,
    };
    if same {
        add_hit_bits(former_marks);
        return former;
    }
    add_hit_bits(marks);
    assume(Assumption::DecimalFieldPlacesSource);
    answer
}

/// `text`, the value with the field's places, in a Length: a positive one longer than the text fills it with blanks on the left.
/// Measured for standard format 0; every other length refuses.
pub(super) fn field_text_in_length(text: String, len: i32, std: i32) -> Result<Value, Signal> {
    let missing = usize::try_from(len).ok().and_then(|n| n.checked_sub(text.len()));
    match missing {
        Some(blanks @ 1..) if std == 0 => {
            assume(Assumption::DecimalFieldPlacesSource);
            Ok(Value::Text(format!("{}{text}", " ".repeat(blanks)).into()))
        }
        _ => unmeasured_length("a Decimal field with places", text, len),
    }
}
