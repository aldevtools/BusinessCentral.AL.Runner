//! `Format` of a Decimal field by the places the field takes: which answer stands where the field's rule and the plain
//! Decimal differ. `al-sema` `lower/decimal_format.rs` decides where the places come from and hands over a mode; `format_fns`
//! writes the text. Everything here that is not pinned runs under the assumption `decimal-field-places-source`.

use super::format_field_codes::FieldKind;
use super::format_fns::{decimal_field_by_places, format_2};
use super::*;
use crate::assumptions::{Assumption, add_hit_bits, assume, with_marks_apart};
use crate::format::region_set;
use std::cmp::Ordering;

/// The mode of an AutoFormatExpression with DecimalPlaces beside it: as an expression (mode 3), always under the assumption.
const EXPRESSION_BESIDE_PLACES: i64 = 4;
/// The mode of a `DecimalPlaces = a :` field that StrSubstNo, Message or Error substitutes: as mode 0, always under the
/// assumption.
const SUBSTITUTED_MINIMUM: i64 = 5;
/// The mode of a unit amount without an expression beside `DecimalPlaces = a : b`, which it hands over.
const UNIT_AMOUNT_BESIDE_PLACES: i64 = 6;

/// `Format(Rec.Field, Length, FormatOrNumber)` of a Decimal field whose places lowering knows (arguments: the value, the
/// length, the format, `min:max`, the mode).
pub(super) fn format_decimal_field(
    ctx: &mut dyn Ctx,
    r: Option<&mut Value>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    let mode = int_arg(args, 4).unwrap_or(0);
    if let EXPRESSION_BESIDE_PLACES | SUBSTITUTED_MINIMUM = mode {
        if region_set(ctx) {
            return Err(Signal::unsupported(
                "Format or StrSubstNo of a Decimal field with DecimalPlaces or an AutoFormat under a format region (not pinned)",
            ));
        }
        assume(Assumption::DecimalFieldPlacesSource);
        args[4] = Value::Integer(if mode == EXPRESSION_BESIDE_PLACES { 3 } else { 0 });
        return decimal_field_by_places(ctx, r, args);
    }
    // `a :` by its text: a maximum of 28 that the field writes (`3 : 28` compiles) is a maximum.
    let no_maximum = args.get(3).and_then(text_of).is_some_and(|t| t.ends_with(':'));
    if no_maximum && FieldKind::of_mode(mode) == FieldKind::DecimalPlaces {
        return field_over_plain(ctx, args);
    }
    // A unit amount without an expression has 2:5 places under a format number too, and wins over DecimalPlaces beside it.
    if mode == UNIT_AMOUNT_BESIDE_PLACES {
        args[4] = Value::Integer(0);
        let mut declared = args.to_vec();
        args[3] = Value::Text("2:5".into());
        args[4] = Value::Integer(3);
        return field_over(ctx, |ctx| decimal_field_by_places(ctx, None, &mut declared), args);
    }
    if FieldKind::of_mode(mode) == FieldKind::UnitAmount && !by_string(args) {
        args[4] = Value::Integer(3);
        return field_over_plain(ctx, args);
    }
    decimal_field_by_places(ctx, r, args)
}

/// Whether the third argument is a format string, not a format number.
fn by_string(args: &[Value]) -> bool {
    matches!(args.get(2), Some(Value::Text(_) | Value::Code(_)))
}

/// [`field_over`] where the field had the text of a plain Decimal before.
pub(super) fn field_over_plain(ctx: &mut dyn Ctx, args: &mut [Value]) -> Result<Value, Signal> {
    let mut plain = args[..3].to_vec();
    let format_plain = |ctx: &mut dyn Ctx| match by_string(&plain) {
        true => format_2(ctx, None, &mut plain),
        false => format_1(ctx, None, &mut plain),
    };
    field_over(ctx, format_plain, args)
}

/// The text by the field's places under the assumption. The answer of `former`, without this mark, stays where both are the
/// same and where the field's rule is not served (a length, a format region, a string without a code).
fn field_over(
    ctx: &mut dyn Ctx,
    former: impl FnOnce(&mut dyn Ctx) -> Result<Value, Signal>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    let (former, former_marks) = with_marks_apart(|| former(ctx));
    if region_set(ctx) {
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
/// Measured for the standard formats 0, 2 and 9. In format 0 a shorter positive one cuts the text to its first characters, and a
/// negative one that the text does not pass leaves it as it is. Every other length refuses.
pub(super) fn field_text_in_length(text: String, len: i32, std: i32) -> Result<Value, Signal> {
    let length = len.unsigned_abs() as usize;
    let answer = match (std, len > 0, text.len().cmp(&length)) {
        (0 | 2 | 9, true, Ordering::Less) => format!("{text:>length$}"),
        (0, true, Ordering::Greater) => text[..length].to_string(),
        (0, false, Ordering::Less | Ordering::Equal) if len != 0 => text,
        _ => return unmeasured_length("a Decimal field with places", text, len),
    };
    assume(Assumption::DecimalFieldPlacesSource);
    Ok(Value::Text(answer.into()))
}

#[cfg(test)]
mod tests {
    use crate::native::tests::{TestCtx, t};
    use crate::value::Value;
    use rust_decimal::Decimal;

    /// `Format(F, len, 0)` of a field of `places` on `bc`, with `region` as the report's format region.
    fn format(bc: &str, region: Option<&str>, places: &str, len: i32, mode: i64) -> Result<String, String> {
        let mut ctx = TestCtx::default();
        ctx.region = region.map(String::from);
        let version = al_version::BcVersion::parse(bc).unwrap();
        ctx.target = Some(al_version::Target::for_bc(version));
        let mut args = vec![
            Value::Decimal(Decimal::new(12345, 1)),
            Value::Integer(len),
            Value::Integer(0),
            t(places),
            Value::Integer(i32::try_from(mode).expect("a mode")),
        ];
        match crate::native::lookup("System.FormatDecimalField#1").expect("registered")(&mut ctx, None, &mut args) {
            Ok(Value::Text(s)) => Ok(s.to_string()),
            other => Err(format!("{other:?}")),
        }
    }

    /// `DecimalPlaces = a :` is the same on the 27 series as on the 28 series, StrSubstNo included (corpus PR 3244
    /// "FFD Open Max Places Tests" passes on both).
    #[test]
    fn a_minimum_only_field_has_its_places_on_both_series() {
        for bc in ["27.5", "28.0"] {
            assert_eq!(format(bc, None, "3:", 0, 0), Ok("1,234.500".into()), "{bc}");
            assert_eq!(
                format(bc, None, "3:", 0, super::SUBSTITUTED_MINIMUM),
                Ok("1,234.500".into())
            );
        }
    }

    /// Under a format region the shapes this module adds keep main's refusal: none is measured to be served there.
    #[test]
    fn a_region_keeps_the_refusal_of_the_added_shapes() {
        let region = Some("de-DE");
        for mode in [super::EXPRESSION_BESIDE_PLACES, super::SUBSTITUTED_MINIMUM] {
            assert!(format("28.0", region, "2:2", 0, mode).is_err(), "mode {mode}");
        }
        assert!(format("28.0", region, "2:2", 14, 0).is_err(), "a Length");
        assert_eq!(format("28.0", None, "2:2", 14, 0), Ok("      1,234.50".into()));
    }

    /// `Format(Rec.Field, len, fmt)` of an AutoFormat field: `places` as `TestCtx::auto_format`, `sixth` the sixth argument.
    fn auto(
        places: (Option<bool>, Result<&'static str, &'static str>),
        fmt: &str,
        len: i32,
        sixth: i32,
    ) -> Result<String, String> {
        let mut ctx = TestCtx::default();
        ctx.target = Some(al_version::Target::for_bc(
            al_version::BcVersion::parse("28.0").unwrap(),
        ));
        ctx.auto_format = Some(places);
        let mut args = vec![
            Value::Decimal(Decimal::new(12345, 1)),
            Value::Integer(len),
            t(fmt),
            Value::Null,
            Value::Integer(1),
            Value::Integer(sixth),
        ];
        match crate::native::lookup("System.FormatAutoFormatField#1").expect("registered")(&mut ctx, None, &mut args) {
            Ok(Value::Text(s)) => Ok(s.to_string()),
            other => Err(format!("{other:?}")),
        }
    }

    /// DecimalPlaces beside a constant code: a format string the field route refuses stays refused, as on main.
    #[test]
    fn beside_places_keeps_the_refusal_of_a_format_string() {
        for (fmt, len) in [("<Standard Format,2>", 10), ("<Standard Format,3>", 10)] {
            let out = auto((None, Ok("2:2")), fmt, len, 1);
            assert!(out.as_ref().is_err_and(|e| e.contains("Unsupported")), "{fmt}: {out:?}");
        }
    }

    /// Places that are refused keep the plain Decimal's text, unless the procedure itself failed. A procedure that ran
    /// leaves its marks in both cases.
    #[test]
    fn a_refusal_is_passed_on_only_from_a_procedure_that_failed() {
        use crate::assumptions::{Assumption, take_hits};
        take_hits();
        assert!(auto((None, Err("not pinned")), "<Standard Format,0>", 0, 0).is_ok());
        assert!(take_hits().is_empty());
        let out = auto((Some(true), Err("no currency")), "<Standard Format,0>", 0, 0);
        assert!(out.is_ok(), "{out:?}");
        assert!(take_hits().contains(&Assumption::DecimalFieldFormatString));
        let out = auto((Some(false), Err("in the procedure")), "<Standard Format,0>", 0, 0);
        assert!(out.as_ref().is_err_and(|e| e.contains("in the procedure")), "{out:?}");
        assert!(take_hits().contains(&Assumption::DecimalFieldFormatString));
    }
}
