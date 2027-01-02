use super::format_field_codes::{
    FIELD_FORMAT_STRINGS, FieldKind, Route, covered_field_template, error_of_the_variable_only,
    fieldref_formats_stored_value, lone_standard_format, region_measured, route,
};
use super::format_field_places::{field_over_plain, field_text_in_length};
use super::*;
use crate::assumptions::{Assumption, HitBits, add_hit_bits, assume, with_marks_apart};
use crate::format::region_set;
use crate::formatstr::sign_standard::sign_before_standard;

/// `Format(V, Length, Number)` with `V` declared as a Variant: the standard format numbers 3 to 8 do not exist for a Variant
/// (corpus:"LT ScT Fmt Decimal Nums" FormatNumbers_*), though a Decimal variable has 3 and 4.
pub(super) fn format_variant(ctx: &mut dyn Ctx, r: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
    let std = int_arg(args, 2).unwrap_or(0) as i32;
    if !matches!(std, 0..=2 | 9) && !matches!(&args[0], Value::Null) {
        return Err(Signal::Error(Box::new(AlError {
            message: format!("Standard format number {std} does not exist for the type 'Variant'."),
            code: "InvalidStandardFormat".into(),
            call_stack: String::new(),
            ..Default::default()
        })));
    }
    format_1(ctx, r, args)
}

/// An Option value with the OptionCaptionML captions of the session language (the lowering passes the property text):
/// `Format` then shows the caption (corpus:"LT X Table Props Tests"/OptionCaptionML_Field_CaptionPerLanguage). See
/// [`crate::format::ml_text_in_language`] for what is pinned.
pub(super) fn option_caption_ml(ctx: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let (Some(Value::Option(o, names)), Some(ml)) = (a.first(), a.get(1).and_then(text_of)) else {
        return unsupported("OptionCaptionML without an Option value and its property text");
    };
    let list = crate::format::ml_text_in_language(ml.as_str(), ctx.language())
        .map_err(|e| Signal::unsupported(format!("OptionCaptionML {e}")))?;
    let captions: Vec<String> = list.split(',').map(str::to_string).collect();
    if captions.len() != names.len() {
        return unsupported("OptionCaptionML with another number of entries than the members (not pinned)");
    }
    Ok(Value::Option(*o, captions.into()))
}

/// A value whose declared type is FieldClass, on its way into `Format` or a Variant (al-sema writes it there): it carries the
/// shared member list of its type (`sysenum::field_class_members`), which `sysenum::ordinals_hidden` is gated on.
pub(super) fn from_field_class(_: &mut dyn Ctx, _: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
    match args.first() {
        Some(Value::Option(o, _)) => Ok(Value::Option(*o, crate::sysenum::field_class_members())),
        _ => unsupported("a FieldClass from a value that is no option"),
    }
}

/// The value argument of `Format` whose declared type is IsolationLevel (al-sema writes it around the argument): it carries the
/// shared member list of its type (`sysenum::isolation_level_members`), which `format::isolation_level_text` is gated on.
pub(super) fn from_isolation_level(
    _: &mut dyn Ctx,
    _: Option<&mut Value>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    match args.first() {
        Some(Value::Option(o, _)) => Ok(Value::Option(*o, crate::sysenum::isolation_level_members())),
        _ => unsupported("an IsolationLevel from a value that is no option"),
    }
}

/// `Format(Field.Class, Length, Number)`: the Field table's Class column is an Option field, not a FieldClass value. It shows the
/// member name in formats 0 and 1 and the number in 2 and 9, and an ordinal past the members as its number
/// (format-evaluate/SoEvaluateSystemOptions.al:3826 FormatOfFieldTableClassColumn, :3843 FieldTableClassColumn_Evaluate
/// `Yes/3|3|3|3|3`). A length is not pinned for it.
pub(super) fn format_option_column(
    ctx: &mut dyn Ctx,
    r: Option<&mut Value>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    let std = int_arg(args, 2).unwrap_or(0);
    if let Some(Value::Option(o, members)) = args.first() {
        if int_arg(args, 1).unwrap_or(0) != 0 {
            return unsupported("Format of the Field table's Class column with a length (not pinned)");
        }
        if matches!(std, 2 | 9) || usize::try_from(*o).map_or(true, |i| i >= members.len()) {
            return Ok(Value::Text(o.to_string().into()));
        }
    }
    format_1(ctx, r, args)
}

/// `Format(Rec.Field)` of a Decimal field that declares its places (`DecimalPlaces` or an `AutoFormatExpression` precision;
/// lowering appends them as a fourth argument `min:max`). The standard formats 0 and 1 and the XML format 9 show those places; 0 groups
/// thousands (corpus:"LT P113 AutoFormat"/P113_AF_TableFieldFormatIsPlain, `1,234.500` and, for 1 and 9,
/// `1234.500`; corpus:"LT P119 Table Tests"/P119_DecimalPlaces `1.500`).
pub(super) fn decimal_field_by_places(
    ctx: &mut dyn Ctx,
    r: Option<&mut Value>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    let len = int_arg(args, 1).unwrap_or(0) as i32;
    let places = match args.get(3) {
        Some(Value::Text(t)) => crate::pagefmt::parse_format_places(t),
        _ => None,
    };
    let kind = FieldKind::of_mode(int_arg(args, 4).unwrap_or(0));
    let gated = kind == FieldKind::Amount;
    let from28 = ctx.format_gate(al_version::Gate::AutoFormatAmountFieldRoundsFrom28);
    let plain = |ctx: &mut dyn Ctx, r: Option<&mut Value>, args: &mut [Value]| {
        if matches!(args.get(2), Some(Value::Text(_) | Value::Code(_))) {
            format_by_string(ctx, &mut args[..3])
        } else {
            let n = args.len().min(3);
            format_1(ctx, r, &mut args[..n])
        }
    };
    // Measured on a DecimalPlaces field only: an AutoFormat field keeps the route's answer.
    if let (FieldKind::DecimalPlaces, Some(Value::Text(t) | Value::Code(t))) = (kind, args.get(2))
        && let Some(out) = no_number_behind_sign(ctx, &args[0], len, t)
    {
        return out;
    }
    let std = match args.get(2) {
        Some(Value::Text(t) | Value::Code(t)) => match (
            route(kind, t, len != 0, from28, region_measured(t, ctx)),
            &args[0],
            places,
        ) {
            (Route::Number2, ..) if len == 0 => 2,
            (Route::Field { unpadded }, Value::Decimal(d), Some(places)) => {
                return format_field_string(ctx, *d, len, t, places, kind, unpadded);
            }
            (Route::Field { .. }, ..) if kind == FieldKind::UnitAmount => return plain(ctx, r, args),
            (Route::Variable, ..) => {
                keep_unit_amount_refusal(ctx, kind, t, &args[0])?;
                return plain(ctx, r, args);
            }
            (Route::MarkedVariable, ..) => {
                assume(Assumption::DecimalFieldFormatString);
                return plain(ctx, r, args);
            }
            (Route::Field { .. } | Route::Number2 | Route::Refused, ..) => return Err(unpinned_field_string(t)),
        },
        _ if kind == FieldKind::UnitAmount || (gated && !from28) => return plain(ctx, r, args),
        _ => int_arg(args, 2).unwrap_or(0) as i32,
    };
    if let (Value::Decimal(d), Some(places), 0 | 1 | 2 | 9) = (&args[0], places, std) {
        // The amount field is pinned for formats 0, 2 and 9 on values of two decimals or more (corpus:"LT AT Precision Std Format 2":
        // 663-723: 1234.5678, -0.005), and for format 0 on any value (corpus:"LT RW Decimal Field Places"/RW_StrSubstNo_DecimalField_TempRecord
        // `Amt1NoExpr`: 70, 0, 1234.5 give `70.00`, `0.00`, `1,234.50` from BC 28).
        if gated && (std == 1 || (std != 0 && d.normalize().scale() < 2)) {
            if region_set(ctx) {
                return unsupported(format!(
                    "Format of an amount field (AutoFormatType 1 without AutoFormatExpression) of {d} in format {std} (not pinned)"
                ));
            }
            assume(Assumption::DecimalFieldPlacesSource);
        }
        let mut text = crate::pagefmt::decimal_text(d, places);
        // A negative value that rounds to zero keeps its minus: -0.005 with `<Precision,1:1>` is `-0.0` in formats 0, 2 and 9
        // (corpus:"LT AT Precision Std Format 2"/QS_AutoFormatFields_EnUs, `b default`, `b S2`, `b number 2`, `b number 9`), and in format 1.
        if d.is_sign_negative() && !d.is_zero() && !text.starts_with('-') {
            if std == 1 {
                if region_set(ctx) {
                    return unsupported(format!(
                        "Format 1 of a Decimal field with places of {d}, a negative value that rounds to zero (not pinned)"
                    ));
                }
                assume(Assumption::DecimalFieldPlacesSource);
            }
            text.insert(0, '-');
        }
        if std != 0 {
            text.retain(|c| c != ',');
        }
        if region_set(ctx) {
            return unmeasured_length("a Decimal field with places", text, len);
        }
        return field_text_in_length(text, len, std);
    }
    plain(ctx, r, args)
}

/// A string of `FIELD_FORMAT_STRINGS` on a field of `(min, max)` places: the value is first rounded half away from zero to
/// `max` places (0:0 writes 1234.5678 as `1235` and -0.5 as `-1`, `<Integer>` of it `1`: the integer code drops the sign), then
/// `<Decimals>` shows at least `min` places (2:2 writes 5 as `.00`, 0:5 as nothing, 3:5 -0.5 as `.500`), and `<Decimals,3>`
/// keeps its width of two (3:5 1234.5678 is `***`) (corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_1, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_2, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_3, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_4, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_DeDe; any places and values: corpus:"LT R6901 Dec Field Format").
/// `<Sign>` and the standard formats show the minus of a negative value that rounds to zero (`-0`, `-0.00`), no other code does
/// (`<Sign>`: corpus:"LT R6901 Dec Field Format", v8 of the `<Sign><Integer><Decimal>` and `<Integer><Decimal>` strings). Every
/// other string that a Decimal variable takes follows the same rule (assumption `decimal-field-format-string`).
/// `unpadded` (`Route::Field`): the string keeps its former text, without field places in `<Standard Format,N>`; a negative value
/// that rounds to zero is refused under a string that starts with that code.
fn format_field_string(
    ctx: &mut dyn Ctx,
    d: rust_decimal::Decimal,
    len: i32,
    template: &str,
    (min, max): (u32, u32),
    kind: FieldKind,
    unpadded: bool,
) -> Result<Value, Signal> {
    let rounded = d.round_dp_with_strategy(max, rust_decimal::RoundingStrategy::MidpointAwayFromZero);
    let negative_zero = rounded.is_zero() && d.is_sign_negative() && !d.is_zero();
    if unpadded && negative_zero && template.starts_with("<Standard Format,") {
        return Err(Signal::unsupported(format!(
            "Format of a Decimal field with places {min}:{max} of {d}, a negative value that rounds to zero, with `{template}` (not pinned)"
        )));
    }
    // The pinned spelling without a Length runs unmarked. With a Length it goes the common way below, marked, except where
    // it keeps its former text (`unpadded`). Under a region it goes that way too: a text without a separator stays unmarked.
    let pinned_standard = matches!(
        template,
        "<Standard Format,0>" | "<Standard Format,1>" | "<Standard Format,9>"
    );
    let pinned_text = || {
        let mut text = crate::pagefmt::decimal_text(&rounded, (min, max));
        if template != "<Standard Format,0>" {
            text.retain(|c| c != ',');
        }
        if negative_zero {
            assume(Assumption::DecimalFieldFormatString);
            text.insert(0, '-');
        }
        text
    };
    if pinned_standard && (unpadded || (len == 0 && crate::format::region_in_force(ctx).is_none())) {
        return unmeasured_length("a Decimal field with places", pinned_text(), len);
    }
    let places = (min, negative_zero, unpadded);
    let (out, mut marks) = with_marks_apart(|| {
        let value = Value::Decimal(rounded);
        format_string_out(
            crate::formatstr::format_with_field_places(&value, len, template, places, ctx),
            ctx,
        )
    });
    // The unit amount keeps the error, its answer before the field's rule.
    let unit_amount = kind == FieldKind::UnitAmount;
    if !unit_amount && error_of_the_variable_only(template, &out) {
        return Err(unpinned_field_string(template));
    }
    let listed = FIELD_FORMAT_STRINGS.contains(&template);
    let covered = covered_field_template(template);
    // The answer the call had before the field's rule, where it had one: the pinned spelling's without a separator of the
    // region, a variable's for a unit amount's string outside the list, else the covered string's without field places in
    // `<Standard Format,N>`.
    let former = if pinned_standard && len == 0 {
        Some(with_marks_apart(|| Ok(pinned_text())))
    } else if unit_amount && !listed {
        Some(with_marks_apart(|| {
            crate::formatstr::format_with_string(&Value::Decimal(d), len, template, ctx)
        }))
    } else if !unit_amount && covered && !pinned_standard {
        let (value, former_places) = (Value::Decimal(rounded), (min, negative_zero, true));
        Some(with_marks_apart(|| {
            crate::formatstr::format_with_field_places(&value, len, template, former_places, ctx)
        }))
    } else {
        None
    };
    // The same answer rests on no field place, also where the Length cut one off: it keeps the field's mark only where the
    // former answer needs it itself (the separator string).
    let former = former.filter(|(answer, _)| same_answer(answer, &out));
    if let Some((_, former_marks)) = &former {
        let field = HitBits::EMPTY.with(Assumption::DecimalFieldFormatString);
        marks = marks.without(field.without(*former_marks));
    }
    let pinned = if pinned_standard {
        former.is_some()
    } else if unit_amount {
        listed || former.is_some()
    } else {
        covered
    };
    add_hit_bits(marks);
    if !pinned && !matches!(out, Err(Signal::Unsupported(_))) {
        assume(Assumption::DecimalFieldFormatString);
    }
    out
}

/// A unit amount field's lone `<Standard Format,2|3|4>` that runs as on a variable (with a Length, not measured) shows none
/// of the field's places, where BC shows at least two: under a region that `formatstr::region` would answer, it keeps the
/// variable's refusal (corpus PR 3028).
fn keep_unit_amount_refusal(ctx: &mut dyn Ctx, kind: FieldKind, template: &str, value: &Value) -> Result<(), Signal> {
    let std = match lone_standard_format(template) {
        Some("2") => 2,
        Some("3") => 3,
        Some("4") => 4,
        _ => return Ok(()),
    };
    if kind != FieldKind::UnitAmount {
        return Ok(());
    }
    match crate::formatstr::region::refusal_the_region_answers(value, std, ctx) {
        Some(refusal) => {
            let refusal = Err(format!("format string `{template}`: {refusal}"));
            format_string_out(refusal, ctx).map(|_| ())
        }
        None => Ok(()),
    }
}

/// The refusal of a format string on a Decimal field that has places.
fn unpinned_field_string(template: &str) -> Signal {
    Signal::unsupported(format!(
        "Format of a Decimal field with DecimalPlaces or an AutoFormat with the format string `{template}` (not pinned)"
    ))
}

/// Whether `out`, the text or error of a field's value, is `former`'s text, or both are an error.
fn same_answer(former: &Result<String, String>, out: &Result<Value, Signal>) -> bool {
    match (former, out) {
        (Ok(former), Ok(Value::Text(field))) => former.as_str() == field.as_str(),
        (Err(_), Err(_)) => true,
        _ => false,
    }
}

/// `Format(Rec.Field[, Length, FormatNumber])` of a Decimal table field whose AutoFormatExpression is an expression: the
/// places come from the field's AutoFormat evaluated on the record (`Ctx::auto_format_field_places`), then as
/// `format_decimal_field`. Arguments: the value, length, format number, the record, the field's number.
/// The check lowering puts before `Format` in code of a Decimal field of AutoFormatType 1, 2, 4, 5, 10 or 11 (its one argument): true,
/// or refused while a subscriber could write the AutoFormat result (`Ctx::auto_format_writer_refusal`).
pub(super) fn auto_format_writer_guard(
    ctx: &mut dyn Ctx,
    _r: Option<&mut Value>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    let kind = int_arg(args, 0).unwrap_or(0).to_string();
    match ctx.auto_format_writer_refusal(&kind) {
        Some(why) => Err(Signal::unsupported(why)),
        None => Ok(Value::Boolean(true)),
    }
}

pub(super) fn format_auto_format_field(
    ctx: &mut dyn Ctx,
    r: Option<&mut Value>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    let Some(&Value::Integer(pos)) = args.get(4) else {
        return Err(Signal::Unsupported(
            "Format of an AutoFormat field without its number".into(),
        ));
    };
    let record = args.get(3).cloned().unwrap_or(Value::Null);
    // 1: DecimalPlaces beside a constant currency code (al-sema `lower/decimal_format.rs`). Without the field's places the
    // call has no answer.
    let beside = matches!(args.get(5), Some(Value::Integer(1)));
    if beside {
        if region_set(ctx) {
            return unsupported(
                "Format of a Decimal field with DecimalPlaces and an AutoFormat beside it under a format region (not pinned)",
            );
        }
        assume(Assumption::DecimalFieldPlacesSource);
    }
    if matches!(args.get(2), Some(Value::Text(_) | Value::Code(_))) {
        // A format string takes the field's places too (corpus PR 3244, "FFE Field Format Tests" P1_FormatStrings). Where
        // they are refused, the plain Decimal's text stays: with no mark of the attempt when the AutoFormatExpression
        // procedure did not run, with its marks when it returned. Its own error or refusal is the Format's.
        let (places, marks) = with_marks_apart(|| ctx.auto_format_field_places(&record, pos as usize));
        let procedure = ctx.auto_format_procedure_returned();
        if !beside && places.is_err() && procedure != Some(false) {
            if procedure.is_some() {
                add_hit_bits(marks);
            }
            return format_2(ctx, r, &mut args[..3]);
        }
        add_hit_bits(marks);
        args[3] = Value::Text(places?.into());
        args[4] = Value::Integer(3);
        // Beside DecimalPlaces there is no plain Decimal to fall back to: a string the field route refuses stays refused.
        return if beside {
            decimal_field_by_places(ctx, r, args)
        } else {
            field_over_plain(ctx, args)
        };
    }
    let places = ctx.auto_format_field_places(&record, pos as usize)?;
    if matches!(args.get(5), Some(Value::Integer(11))) {
        return crate::autoformat11::format(ctx, args, &places);
    }
    // A sixth argument 4 or 5: an amount or unit amount without an expression, which BC 27 formats as a plain Decimal
    // (corpus:"LT SA UA Tests" `A4No`, `A5No`, the `#else` side of BC28PLUS): mode 1 of
    // `format_decimal_field`. Any other kind here has an expression: mode 3.
    let mode = if matches!(args.get(5), Some(Value::Integer(4 | 5))) {
        1
    } else {
        3
    };
    let mut rest = vec![
        args[0].clone(),
        args[1].clone(),
        args[2].clone(),
        Value::Text(places.into()),
        Value::Integer(mode),
    ];
    decimal_field_by_places(ctx, r, &mut rest)
}

/// `System.FormatRecordId#1`, `Format(R)` and `Format(R, Length, Number)` of an argument typed RecordId (al-sema
/// `lower/call.rs`; a Variant that holds one stays on `System.Format#1`): [`format_1`], after [`format_record_id_no_table`].
pub(super) fn format_record_id(ctx: &mut dyn Ctx, r: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
    match format_record_id_no_table(args) {
        Some(text) => Ok(text),
        None => format_1(ctx, r, args),
    }
}

/// `System.FormatXmlNode#1`, `Format(X)` of an argument typed as an XML node (al-sema `lower/call.rs`): the measured states
/// ([`crate::xml::format_typed`]), else [`format_1`], which refuses.
pub(super) fn format_xml_node(ctx: &mut dyn Ctx, r: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
    let measured = args.first().and_then(crate::xml::format_typed);
    match measured.filter(|_| crate::format::region_in_force(ctx).is_none() && ctx.region_unpinned().is_none()) {
        Some(text) => text.map(|t| Value::Text(t.into())),
        None => format_1(ctx, r, args),
    }
}

/// `Format(R)` and `Format(R, 0, 9)` of the RecordId `Evaluate` made from a table number no table has: `Table <number>`, the
/// key gone (corpus PR 1863, format-evaluate/EvaluateRecordIdTableNumber.al:139, :158, :259; assumption
/// `evaluate-record-id-unknown-table-number`). `None` for every other value and other arguments: `format_value` refuses
/// such a RecordId.
fn format_record_id_no_table(args: &[Value]) -> Option<Value> {
    let table_no = crate::value::record_id_no_table(args.first()?)?;
    if !matches!(args, [_] | [_, Value::Integer(0), Value::Integer(9)]) {
        return None;
    }
    crate::assumptions::assume(crate::assumptions::Assumption::EvaluateRecordIdUnknownTableNumber);
    Some(Value::Text(format!("Table {table_no}").into()))
}

/// The value of the field `fr` points to, for `Format(FR, ...)`: an Option with the names it was read with, not the caption
/// a held `FR.Value` shows (`conv::option_field_variant`), which is measured for `FR.Value` only.
fn plain_fieldref_value(ctx: &mut dyn Ctx, fr: &mut Value) -> Result<Value, Signal> {
    let value = ctx.ref_op("FieldRef.Value#1", Some(fr), &mut [])?;
    Ok(crate::conv::option_field_variant::read(value, false))
}

pub(super) fn format_1(ctx: &mut dyn Ctx, _: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
    let len = int_arg(args, 1).unwrap_or(0) as i32;
    let std = int_arg(args, 2).unwrap_or(0) as i32;
    // The text of a DotNet object is its ToString(); the length and the format number change
    // nothing for the numbers 0 and 2 (corpus:"Test DotNet Value Kinds",
    // codeunit 61400, FormatOfDotNetObjects_IsToString). Other format numbers are not pinned.
    // The number 9 is pinned for an enum member only (corpus:"LT XmlNodeType Format": `Format(NodeType, 0, 9)` is `Element`).
    let enum_member = matches!(&args[0], Value::DotNet(o) if matches!(o.kind, crate::value::DotNetKind::Enum { .. }));
    if matches!(&args[0], Value::DotNet(_)) && (matches!(std, 0 | 2) || (std == 9 && enum_member)) {
        if let Some(r) = ctx.format_dotnet(&args[0]) {
            return r.map(|s| Value::Text(s.into()));
        }
    }
    // The first day of the calendar (00010101D) is not a valid date to format with the numbers 0, 1, 4 and 9 (types/date-time/
    // corpus:"LT DtT Format"/Date_Format_0D_And_Bounds); the keys and messages the runtime builds itself format it all the same.
    if matches!(&args[0], Value::Date(1, _)) && matches!(std, 0 | 1 | 4 | 9) {
        return Err(Signal::Error(Box::new(AlError {
            message: "The date is not valid.".into(),
            code: "DateInvalid".into(),
            call_stack: String::new(),
            ..Default::default()
        })));
    }
    // A TestPage control formats as the text it shows, cut or padded after it as a Text is; the format number changes nothing
    // (corpus:"LT P132 TestPage Format"/P132_FormatOfControl_Standard0 and corpus:"LT P132 TestPage Format"/P132_FormatOfControl_StandardNumbers _StandardNumbers:
    // Integer, Decimal, Text, Boolean and DateTime controls with 0, 1, 2 and 9 and a length of 8; errors/lt-ms-refusals-129/
    // corpus:"LT P129 Format TestPage"/P129_FormatTestPageControl_BooleanOptionCodeTextEnum: Boolean, Option, Code, Text and Enum controls with 0, 2 and 9 and a
    // length of 5). Other format numbers are not pinned.
    if matches!(&args[0], Value::TestControl(_)) {
        if !matches!(std, 0 | 1 | 2 | 9) {
            return Err(Signal::unsupported(format!(
                "Format of a TestPage control with standard format {std} (only 0, 1, 2 and 9 are pinned)"
            )));
        }
        let mut control = args[0].clone();
        let shown = ctx.page(crate::page_op::PageOp::TestFieldValue, Some(&mut control), &mut [])?;
        if !matches!(shown, Value::Text(_)) {
            return Err(Signal::unsupported(format!(
                "Format of a TestPage control whose value is {} (not pinned)",
                shown.describe()
            )));
        }
        let mut inner = [shown, Value::Integer(len), Value::Integer(0)];
        return format_1(ctx, None, &mut inner);
    }
    // A record as a whole, a RecordRef and a FieldRef need the table's schema.
    let composite = matches!(&args[0], Value::Record(_))
        || matches!(
            &args[0],
            Value::Library(
                crate::library_kind::LibraryKind::RecordRef | crate::library_kind::LibraryKind::FieldRef,
                _
            )
        );
    // Standard format 9 of a Record or a RecordRef gives the text of standard format 0, and an unopened RecordRef formats as
    // the empty text with 0 and 9 (types/P133DateEvaluateFormat.al:441-566
    // NP3_FormatRecord_StandardFormats_0And9, _Temporary_AndFlowField_0And9, NP3_FormatRecordRef_StandardFormats_0And9,
    // NP3_FormatRecordRef_NotOpen). A FieldRef with a number other than 0 is handled below.
    let record_or_ref = match &args[0] {
        Value::Record(_) => Some(true),
        Value::Library(crate::library_kind::LibraryKind::RecordRef, l) => {
            Some(!crate::recordref_closed::not_open(&l.borrow()))
        }
        _ => None,
    };
    if record_or_ref == Some(false) && matches!(std, 0 | 9) {
        return unmeasured_length("a RecordRef that is not open", String::new(), len);
    }
    // A FieldRef with a format number other than 0 formats its value as `Format(FieldRef.Value, Length, Number)` does, which
    // differs from the field's own Format: a Decimal ignores the field's DecimalPlaces, an Option still shows its caption with 1
    // (corpus:"LT P129 Format FieldRef"/P129_FormatFieldRef_Numbers 1, 2 and 9 of Integer, BigInteger,
    // Decimal and Duration; corpus:"LT P129 Format FieldRef"/P129_FormatFieldRef_BooleanOptionCodeTextEnum _BooleanOptionCodeTextEnum 2 and 9; corpus:"LT P129 Format FieldRef"/BT_FormatFieldRef_AgainstFormatValue, corpus:"LT P129 Format FieldRef"/BT_FormatFieldRef_AgainstFormatValue_BlobOptionEnum BT_FormatFieldRef_AgainstFormatValue and
    // corpus:"LT P129 Format FieldRef"/BT_FormatFieldRef_AgainstFormatValue_BlobOptionEnum _BlobOptionEnum, `FR 0,1` = `FR.Value 0,1` and `FR 0,9` = `FR.Value 0,9` for Decimals with DecimalPlaces, a Date,
    // an Option with captions and an Enum). Other format numbers are not pinned.
    if std != 0 {
        if let Value::Library(_, l) = &args[0] {
            if matches!(
                &*l.borrow(),
                crate::value::LibraryValue::FieldRef(..) | crate::value::LibraryValue::KeyFieldRef(..)
            ) {
                if !matches!(std, 1 | 2 | 9) {
                    return Err(Signal::unsupported(format!(
                        "Format of a FieldRef with standard format {std} (only 1, 2 and 9 are pinned)"
                    )));
                }
                ctx.format_fieldref_read(&args[0])?;
                let mut fr = args[0].clone();
                let value = plain_fieldref_value(ctx, &mut fr)?;
                let mut inner = [value, Value::Integer(len), Value::Integer(std)];
                return format_1(ctx, None, &mut inner);
            }
        }
    }
    // A FieldRef with a length and format number 0 cuts the field's text to the length; a shorter text is padded with blanks,
    // after a Text or a Code and before an Integer (corpus:"LT P129 Format FieldRef"/P129_FormatFieldRef_WithLength: Text 5 `Hello`
    // and 20, Code 5 `ABC  `, Integer 2 `12` and 8 `    1234`, Decimal 4 `1,23`, Option 2 `Do`, Date 5 `03/05`). Padding of
    // other types, the cut of other types and a negative length are not pinned.
    if std == 0 && len != 0 {
        if let Value::Library(_, l) = &args[0] {
            if matches!(
                &*l.borrow(),
                crate::value::LibraryValue::FieldRef(..) | crate::value::LibraryValue::KeyFieldRef(..)
            ) {
                let mut fr = args[0].clone();
                let value = plain_fieldref_value(ctx, &mut fr)?;
                let Some(Ok(t)) = ctx.format_composite(&args[0]) else {
                    return Err(Signal::Unsupported(
                        "Format of a FieldRef with a length (not pinned)".into(),
                    ));
                };
                let n = t.chars().count();
                let want = usize::try_from(len).unwrap_or(0);
                let text_like = matches!(value, Value::Text(_) | Value::Code(_));
                let cut_pinned = text_like
                    || matches!(
                        value,
                        Value::Integer(_) | Value::Decimal(_) | Value::Option(..) | Value::Date(..)
                    );
                let out = if len < 0 {
                    None
                } else if n > want && cut_pinned {
                    Some(t.chars().take(want).collect::<String>())
                } else if n <= want && text_like {
                    Some(format!("{t:<want$}"))
                } else if n <= want && matches!(value, Value::Integer(_)) {
                    Some(format!("{t:>want$}"))
                } else {
                    None
                };
                return match out {
                    Some(o) => Ok(Value::Text(o.into())),
                    None => Err(Signal::unsupported(format!(
                        "Format of a FieldRef of {} with length {len} (only the cut and the padding of P129FormatFieldRef.al are pinned)",
                        value.describe()
                    ))),
                };
            }
        }
    }
    let std9 = std == 9 && record_or_ref == Some(true);
    if composite && (std == 0 || std9) {
        if let Some(r) = ctx.format_composite(&args[0]) {
            let t = r?;
            // A record's text longer than a length above 0 is cut to it (errors/lt-ms-refusals-133/
            // corpus:"LT P133 Date Eval Format"/P133_FormatRecord_Defaults_EachFieldType `length 5`, `length 20`); a shorter one, a negative length and any length of a
            // RecordRef are not pinned.
            if matches!(&args[0], Value::Record(_)) && len > 0 {
                let want = usize::try_from(len).unwrap_or(0);
                if t.chars().count() <= want {
                    return Err(Signal::Unsupported(
                        "Format of a record with a length its text does not reach (not pinned)".into(),
                    ));
                }
                return Ok(Value::Text(t.chars().take(want).collect::<String>().into()));
            }
            return unmeasured_length(&args[0].describe(), t, len);
        }
    }
    // Format of half of a surrogate pair is the one-unit text that holds it (ADR-068; corpus:"LT StT Encodings"/SurrogatePair
    // `utf8-rt`: the corpus's `Codes` builds `\uD83D,\uDE00` from `Format(Value[i])`). Every check a Char goes through runs
    // on a stand-in character first (a region that refuses a Char still refuses).
    if let Value::Char(c) = &args[0] {
        if (0xD800..0xE000).contains(c) {
            if len != 0 || std != 0 {
                return Err(Signal::Unsupported(
                    "Format of half of a surrogate pair with a length or a format number (not pinned)".into(),
                ));
            }
            format_value(&Value::Char(0x41), 0, 0, ctx).map_err(format_fail)?;
            return Ok(Value::Text(crate::text::Txt::from_unit(*c)));
        }
    }
    if let Value::Boolean(b) = args[0]
        && ctx
            .session_locale()
            .is_some_and(|l| crate::format::global_language_in_force(ctx, l.0))
        && let Some(text) = crate::format::boolean_call_text(b, len, std, ctx)
    {
        return text.map(|s| Value::Text(s.into())).map_err(format_fail);
    }
    format_value(&args[0], len, std, ctx)
        .map(|s| Value::Text(s.into()))
        .map_err(format_fail)
}

/// `text` as the Format of `what`, where no cited line measures a length (owner: `format::length::none_measured`).
pub(super) fn unmeasured_length(what: &str, text: String, len: i32) -> Result<Value, Signal> {
    crate::format::length::none_measured(what, text, len)
        .map(|s| Value::Text(s.into()))
        .map_err(format_fail)
}

pub(crate) fn format_fail(f: FormatFail) -> Signal {
    match f {
        FormatFail::Unsupported(s) => Signal::unsupported(s),
        FormatFail::Error { message, code } => Signal::Error(Box::new(AlError {
            message,
            code,
            call_stack: String::new(),
            ..Default::default()
        })),
    }
}

/// `Format(Value, Length, FormatString)` of a value that is not a declared-places field: see [`crate::formatstr`].
pub(super) fn format_2(ctx: &mut dyn Ctx, _: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
    let len = int_arg(args, 1).unwrap_or(0) as i32;
    let template = text_arg(args, 2)?;
    match no_number_behind_sign(ctx, &args[0], len, &template) {
        Some(out) => out,
        None => format_by_string(ctx, args),
    }
}

/// The `<Sign><Standard Format,M>` answer of [`sign_before_standard`], in English only: the error text in another language is
/// not measured.
fn no_number_behind_sign(ctx: &mut dyn Ctx, value: &Value, len: i32, template: &str) -> Option<Result<Value, Signal>> {
    if ctx.language() != 1033 {
        return None;
    }
    sign_before_standard(value, len, template, ctx).map(|out| format_string_out(out, ctx))
}

/// The format string carried out as on a variable.
fn format_by_string(ctx: &mut dyn Ctx, args: &mut [Value]) -> Result<Value, Signal> {
    let len = int_arg(args, 1).unwrap_or(0) as i32;
    let template = text_arg(args, 2)?;
    let of_field = decimal_of_fieldref(ctx, &args[0], &template);
    let value = of_field.as_ref().unwrap_or(&args[0]);
    let out = format_string_out(crate::formatstr::format_with_string(value, len, &template, ctx), ctx);
    if of_field.is_some() && error_of_the_variable_only(&template, &out) {
        return Err(unpinned_field_string(&template));
    }
    out
}

/// The value that `Format(FieldRef, Length, FormatString)` of a Decimal field formats: the stored one, as a Decimal variable,
/// without the field's places (assumption `decimal-field-format-string`). `None` for every other value and for a string that
/// is not measured on a FieldRef.
fn decimal_of_fieldref(ctx: &mut dyn Ctx, value: &Value, template: &str) -> Option<Value> {
    let Value::Library(_, l) = value else {
        return None;
    };
    if !matches!(&*l.borrow(), crate::value::LibraryValue::FieldRef(..))
        || !fieldref_formats_stored_value(template, region_measured(template, ctx))
    {
        return None;
    }
    // A FieldRef that cannot be read keeps the refusal of its own path.
    ctx.format_fieldref_read(value).ok()?;
    let stored = plain_fieldref_value(ctx, &mut value.clone()).ok()?;
    if !matches!(stored, Value::Decimal(_)) {
        return None;
    }
    assume(Assumption::DecimalFieldFormatString);
    Some(stored)
}

/// The result of a format string: the text, or the error or refusal `formatstr` marks in its `Err`.
/// The invalid-format error is in German under GlobalLanguage 1031 (corpus:"LT FCM Tests"
/// Format_CommaAfterIntegerAndThousandChar_De, corpus PR 1247); other languages than English are not pinned.
/// In a report document it is in English, measured for these languages (assumption `report-document-culture-pairs`, corpus
/// PR 3087).
pub(super) fn format_string_out(
    r: Result<String, String>,
    ctx: &dyn crate::format::FormatCtx,
) -> Result<Value, Signal> {
    let invalid = matches!(&r, Err(e) if e.starts_with(crate::formatstr::INVALID_FORMAT_MARK));
    let language = match ctx.language() {
        1031 | 2055 | 2060 | 2067 | 4108 if invalid && ctx.region_of_document() => {
            assume(Assumption::ReportDocumentCulturePairs);
            1033
        }
        language => language,
    };
    r.map(|s| Value::Text(s.into()))
        .map_err(|e| match e.strip_prefix(crate::formatstr::INVALID_FORMAT_MARK) {
            Some(template) if language == 1031 => Signal::Error(Box::new(AlError {
                message: format!(
                    "Ein ung\u{fc}ltiges Feld oder Attribut wurde f\u{fc}r die Eigenschaft 'Format' angegeben.\\\\{template}"
                ),
                code: "InvalidFormatString".into(),
                call_stack: String::new(),
                ..Default::default()
            })),
            Some(_) if language != 1033 => Signal::Error(Box::new(crate::native::unpinned_text_error(
                "InvalidFormatString",
                "the text of the invalid-format error in a language other than English and German",
            ))),
            Some(template) => Signal::Error(Box::new(AlError {
                message: format!(
                    "An invalid field or attribute has been specified for the 'Format' property.\\\\{template}"
                ),
                code: "InvalidFormatString".into(),
                call_stack: String::new(),
                ..Default::default()
            })),
            None => match e
                .strip_prefix(crate::formatstr::RAISE_MARK)
                .and_then(|r| r.split_once(crate::formatstr::RAISE_MARK))
            {
                Some((code, message)) => Signal::Error(Box::new(AlError {
                    message: message.to_string(),
                    code: code.to_string(),
                    call_stack: String::new(),
                    ..Default::default()
                })),
                None => Signal::unsupported(e),
            },
        })
}

#[cfg(test)]
mod tests {
    use crate::native::Signal;
    use crate::native::tests::{TestCtx, t};
    use crate::value::{LibraryValue, Value};
    use rust_decimal::Decimal;
    use std::cell::RefCell;
    use std::rc::Rc;

    fn call(ctx: &mut TestCtx, id: &str, mut args: Vec<Value>) -> Result<Value, Signal> {
        crate::native::lookup(id).expect("registered")(ctx, None, &mut args)
    }

    fn text(r: Result<Value, Signal>) -> String {
        match r {
            Ok(Value::Text(s)) => s.to_string(),
            other => panic!("{other:?}"),
        }
    }

    fn refused(r: Result<Value, Signal>) -> bool {
        matches!(r, Err(Signal::Unsupported(_)))
    }

    /// `System.FromIsolationLevel#1` marks an Option value with the shared IsolationLevel members; any other value refuses.
    #[test]
    fn from_isolation_level_marks_an_option_and_refuses_any_other_value() {
        let mut ctx = TestCtx::default();
        let own: std::sync::Arc<[String]> = crate::sysenum::isolation_level_members().iter().cloned().collect();
        match call(&mut ctx, "System.FromIsolationLevel#1", vec![Value::Option(1, own)]) {
            Ok(Value::Option(1, members)) => assert!(crate::sysenum::is_declared_isolation_level(&members)),
            other => panic!("{other:?}"),
        }
        for v in [Value::Integer(1), t("ReadUncommitted")] {
            assert!(
                refused(call(&mut ctx, "System.FromIsolationLevel#1", vec![v.clone()])),
                "{v:?}"
            );
        }
    }

    /// Issue 8389: a Decimal field with places takes no length with a format number, and none with a lone `<Standard Format,N>`
    /// of another number than 0, 1 and 9. Those three take one
    /// (corpus-pr3028:"LT Dec Field Fmt Strings"/LoneStandardFormats_OnATwoPlaceAndANoPlaceField_PadAndCut).
    #[test]
    fn a_decimal_field_with_places_takes_a_length_only_in_lone_standard_formats_0_1_and_9() {
        let field = |len: i32, std: Value| {
            vec![
                Value::Decimal(Decimal::new(12345, 1)),
                Value::Integer(len),
                std,
                t("2:2"),
                Value::Integer(0),
            ]
        };
        let mut ctx = TestCtx::default();
        // Standard format 0 with a positive length is served (assumption `decimal-field-places-source`, cells G12 and F17).
        for (units, scale, len, want) in [
            (123_412_345_678_i64, 8, 3, "1,2"),
            (12_345_678, 4, 14, "      1,234.57"),
        ] {
            let mut args = field(len, Value::Integer(0));
            args[0] = Value::Decimal(Decimal::new(units, scale));
            assert_eq!(text(call(&mut ctx, "System.FormatDecimalField#1", args)), want);
        }
        for (len, std) in [(-3, 0), (20, 1), (3, 2), (3, 9)] {
            assert!(
                refused(call(
                    &mut ctx,
                    "System.FormatDecimalField#1",
                    field(len, Value::Integer(std))
                )),
                "{len} {std}"
            );
        }
        assert_eq!(
            text(call(
                &mut ctx,
                "System.FormatDecimalField#1",
                field(0, Value::Integer(0))
            )),
            "1,234.50"
        );
        for (n, whole, cut) in [(0, "1,234.50", "1,23"), (1, "1234.50", "1234"), (9, "1234.50", "1234")] {
            let padded = format!("{whole:>20}");
            for (len, want) in [(0, whole), (20, padded.as_str()), (4, cut), (-20, whole)] {
                let string = t(&format!("<Standard Format,{n}>"));
                assert_eq!(
                    text(call(&mut ctx, "System.FormatDecimalField#1", field(len, string))),
                    want,
                    "{len} {n}"
                );
            }
        }
        for n in [2, 3, 4] {
            for len in [3, -3, 20] {
                let string = t(&format!("<Standard Format,{n}>"));
                assert!(
                    refused(call(&mut ctx, "System.FormatDecimalField#1", field(len, string))),
                    "{len} {n}"
                );
            }
        }
    }

    /// Issue 8389: a RecordRef, open or not, and a Record with a negative length refuse a length; a Record's text longer than a
    /// positive length is still cut (corpus:"LT P133 Date Eval Format"/P133_FormatRecord_Defaults_EachFieldType).
    #[test]
    fn a_record_or_record_ref_with_an_unmeasured_length_refuses() {
        let closed = Value::Library("RecordRef".into(), Rc::new(RefCell::new(LibraryValue::Empty)));
        let record = crate::describe::tests::record(7, false);
        let open = match &record {
            Value::Record(st) => Value::Library(
                "RecordRef".into(),
                Rc::new(RefCell::new(LibraryValue::RecordRef(st.clone()))),
            ),
            _ => unreachable!(),
        };
        let mut ctx = TestCtx::default();
        ctx.composite = Some("Probe 8488 Row: 1".into());
        for (v, len) in [
            (closed.clone(), 5),
            (closed.clone(), -5),
            (open.clone(), 300),
            (open.clone(), 3),
            (record.clone(), -5),
        ] {
            let r = call(&mut ctx, "System.Format#1", vec![v.clone(), Value::Integer(len)]);
            assert!(refused(r), "{v:?} {len}");
        }
        assert_eq!(
            text(call(&mut ctx, "System.Format#1", vec![closed, Value::Integer(0)])),
            ""
        );
        assert_eq!(
            text(call(&mut ctx, "System.Format#1", vec![open, Value::Integer(0)])),
            "Probe 8488 Row: 1"
        );
        assert_eq!(
            text(call(&mut ctx, "System.Format#1", vec![record, Value::Integer(5)])),
            "Probe"
        );
    }
}
