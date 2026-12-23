use super::format_field_codes::covered_field_template;
use super::*;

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
pub(super) fn format_decimal_field(
    ctx: &mut dyn Ctx,
    r: Option<&mut Value>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    let len = int_arg(args, 1).unwrap_or(0) as i32;
    let places = match args.get(3) {
        Some(Value::Text(t)) => crate::pagefmt::parse_decimal_places(t),
        _ => None,
    };
    // When the places hold (`al-sema` `decimal_field_places`): mode 1, an amount field without AutoFormatExpression, rounds from
    // BC 28 only; BC 27 writes every digit (format-evaluate/AtPrecisionStandardFormat2.al:684-723, `#else` side, and
    // :883-967). Mode 2, a unit amount without one, has its places under `FIELD_FORMAT_STRINGS` (:883-967) and in standard
    // formats 0 and 9 (corpus pull request 2579, FormatDecimalFieldMatrix.al: `5.00`); elsewhere it keeps every digit. Mode 4 is
    // mode 2 beside `DecimalPlaces`.
    let mode = int_arg(args, 4).unwrap_or(0);
    let gated = mode == 1;
    let plain = |ctx: &mut dyn Ctx, r: Option<&mut Value>, args: &mut [Value]| {
        if matches!(args.get(2), Some(Value::Text(_) | Value::Code(_))) {
            format_2(ctx, r, &mut args[..3])
        } else {
            let n = args.len().min(3);
            format_1(ctx, r, &mut args[..n])
        }
    };
    if gated && !ctx.format_gate(al_version::Gate::AutoFormatAmountFieldRoundsFrom28) {
        return plain(ctx, r, args);
    }
    let field_string =
        matches!(args.get(2), Some(Value::Text(t) | Value::Code(t)) if FIELD_FORMAT_STRINGS.contains(&t.as_str()));
    if matches!(mode, 2 | 4) && !field_string && !matches!(args.get(2), None | Some(Value::Integer(0 | 9))) {
        return plain(ctx, r, args);
    }
    // A format string: one with a `<Precision,..>` code formats the value by itself, the field's places do not matter
    // (corpus:"LT AT Precision Std Format 2"/QS_AutoFormatFields_EnUs, `P22S2` and `P2S2` of every field); `<Standard Format,2>` alone is format number 2
    // with the field's places (`S2`: `1234.6` for the `<Precision,1:1>` field, `1234.57` for the amount from BC 28). The strings
    // of `FIELD_FORMAT_STRINGS` format the value rounded to the field's places (`format_field_string`). Any other string is not
    // pinned.
    let std = match args.get(2) {
        Some(Value::Text(t) | Value::Code(t)) => {
            let t = t.as_str();
            if t.contains("<Precision,") {
                // The one such string measured in a length on fields with places: the string's own text, then the field's
                // length rule (corpus pull request 2579, FormatDecimalFieldMatrix.al).
                if len != 0 && places.is_some() && t == "<Precision,2:2><Standard Format,0>" {
                    args[1] = Value::Integer(0);
                    let Value::Text(text) = plain(ctx, r, args)? else {
                        return Err(Signal::Unsupported("Format of a Decimal field gave no text".into()));
                    };
                    return places_in_length(text.to_string(), 0, len);
                }
                return plain(ctx, r, args);
            }
            if t != "<Standard Format,2>" {
                // The strings of `FIELD_FORMAT_STRINGS` are pinned by corpus:"LT AT Precision Std Format 2"; any other string of the covered digit
                // codes, on any places, by corpus:"LT R6901 Dec Field Format".
                return match (&args[0], places) {
                    (Value::Decimal(d), Some(places)) if covered_field_template(t) => {
                        format_field_string(ctx, *d, len, t, places)
                    }
                    _ => Err(Signal::unsupported(format!(
                        "Format of a Decimal field with DecimalPlaces or an AutoFormat with the format string `{t}` (not pinned)"
                    ))),
                };
            }
            2
        }
        _ => int_arg(args, 2).unwrap_or(0) as i32,
    };
    if let (Value::Decimal(d), Some(places), 0 | 1 | 2 | 9) = (&args[0], places, std) {
        // The amount field is pinned for formats 0, 2 and 9 on values of two decimals or more (corpus:"LT AT Precision Std Format 2":
        // 663-723: 1234.5678, -0.005), and for format 0 on any value (corpus:"LT RW Decimal Field Places"/RW_StrSubstNo_DecimalField_TempRecord
        // `Amt1NoExpr`: 70, 0, 1234.5 give `70.00`, `0.00`, `1,234.50` from BC 28).
        // Format 9 on any value: corpus pull request 2579, FormatDecimalFieldMatrix.al (`AF1_Om` of 0 and 5: `0.00`, `5.00`).
        if gated && (std == 1 || (std == 2 && d.normalize().scale() < 2)) {
            return Err(Signal::unsupported(format!(
                "Format of an amount field (AutoFormatType 1 without AutoFormatExpression) of {d} in format {std} (not pinned)"
            )));
        }
        // Served only by the matrix probe: a unit amount without an expression (mode 2), a `2:` minimum (mode 3, al-sema
        // `decimal_field_places`) and format 9 of an amount of under two decimals (corpus pull request 2579).
        if (matches!(mode, 2..=4) && !unit_amount_pinned(mode, len, std, *d))
            || (gated && std == 9 && d.normalize().scale() < 2)
        {
            crate::assumptions::assume(crate::assumptions::Assumption::DecimalInIntegerParameter);
        }
        let mut text = crate::pagefmt::decimal_text(d, places);
        // A negative value that rounds to zero keeps its minus: -0.005 with `<Precision,1:1>` is `-0.0` in formats 0, 2 and 9
        // (corpus:"LT AT Precision Std Format 2"/QS_AutoFormatFields_EnUs, `b default`, `b S2`, `b number 2`, `b number 9`); format 1 is not pinned.
        if d.is_sign_negative() && !d.is_zero() && !text.starts_with('-') {
            if std == 1 {
                return Err(Signal::unsupported(format!(
                    "Format 1 of a Decimal field with places of {d}, a negative value that rounds to zero (not pinned)"
                )));
            }
            text.insert(0, '-');
        }
        if std != 0 {
            text.retain(|c| c != ',');
        }
        return places_in_length(text, std, len);
    }
    plain(ctx, r, args)
}

/// A unit amount without an expression or DecimalPlaces (mode 2) as corpus:"LT AT Precision Std Format 2"/QS_AutoFormatFields_EnUs
/// and _DeDe assert it (format-evaluate/AtPrecisionStandardFormat2.al:663-790): standard format 0 or 9 without a length, of a value
/// with three or four decimals (1234.5678, -0.005).
fn unit_amount_pinned(mode: i64, len: i32, std: i32, d: rust_decimal::Decimal) -> bool {
    mode == 2 && len == 0 && matches!(std, 0 | 9) && matches!(d.normalize().scale(), 3 | 4)
}

/// The length of a Decimal field with places (`format::length::decimal_field_places`) as a value.
pub(crate) fn places_in_length(text: String, std: i32, len: i32) -> Result<Value, Signal> {
    crate::format::length::decimal_field_places(text, std, len)
        .map(|s| Value::Text(s.into()))
        .map_err(format_fail)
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

/// A string of `FIELD_FORMAT_STRINGS` on a field of `(min, max)` places: the value is first rounded half away from zero to
/// `max` places (0:0 writes 1234.5678 as `1235` and -0.5 as `-1`, `<Integer>` of it `1`: the integer code drops the sign), then
/// `<Decimals>` shows at least `min` places (2:2 writes 5 as `.00`, 0:5 as nothing, 3:5 -0.5 as `.500`), and `<Decimals,3>`
/// keeps its width of two (3:5 1234.5678 is `***`) (corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_1, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_2, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_3, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_4, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_DeDe; any places and values: corpus:"LT R6901 Dec Field Format").
pub(super) fn format_field_string(
    ctx: &mut dyn Ctx,
    d: rust_decimal::Decimal,
    len: i32,
    template: &str,
    (min, max): (u32, u32),
) -> Result<Value, Signal> {
    let rounded = d.round_dp_with_strategy(max, rust_decimal::RoundingStrategy::MidpointAwayFromZero);
    // Only `<Sign>` shows the minus of a negative value that rounds to zero (`-0`, `-0.00`), no other code does
    // (corpus:"LT R6901 Dec Field Format", v8 of the `<Sign><Integer><Decimal>` and `<Integer><Decimal>` strings); the standard formats are not measured.
    if rounded.is_zero() && d.is_sign_negative() && !d.is_zero() && template.starts_with("<Standard Format,") {
        return Err(Signal::unsupported(format!(
            "Format of a Decimal field with places {min}:{max} of {d}, a negative value that rounds to zero, with `{template}` (not pinned)"
        )));
    }
    if let Some(std) = template
        .strip_prefix("<Standard Format,")
        .and_then(|t| t.strip_suffix('>'))
    {
        let mut text = crate::pagefmt::decimal_text(&rounded, (min, max));
        if std != "0" {
            text.retain(|c| c != ',');
        }
        return unmeasured_length("a Decimal field with places", text, len);
    }
    let language = ctx.language();
    format_string_out(
        crate::formatstr::format_with_field_places(
            &Value::Decimal(rounded),
            len,
            template,
            (min, rounded.is_zero() && d.is_sign_negative() && !d.is_zero()),
            ctx,
        ),
        language,
    )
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
    // A second argument true: DecimalPlaces beside an AutoFormat that only the matrix probe shows to win (al-sema
    // `auto_format_writer_guard`, corpus pull request 2579).
    if matches!(args.get(1), Some(Value::Boolean(true))) {
        crate::assumptions::assume(crate::assumptions::Assumption::DecimalInIntegerParameter);
    }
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
    let places = ctx.auto_format_field_places(&record, pos as usize)?;
    if matches!(args.get(5), Some(Value::Integer(11))) {
        return crate::autoformat11::format(ctx, args, &places);
    }
    // A sixth argument 4 or 5: an amount or unit amount without an expression, which BC 27 formats as a plain Decimal
    // (corpus:"LT SA UA Tests" `A4No`, `A5No`, the `#else` side of BC28PLUS): mode 1 of
    // `format_decimal_field`.
    let mode = i32::from(matches!(args.get(5), Some(Value::Integer(4 | 5))));
    let mut rest = vec![
        args[0].clone(),
        args[1].clone(),
        args[2].clone(),
        Value::Text(places.into()),
        Value::Integer(mode),
    ];
    format_decimal_field(ctx, r, &mut rest)
}

/// `System.FormatRecordId#1`, `Format(R)` and `Format(R, Length, Number)` of an argument typed RecordId (al-sema
/// `lower/call.rs`; a Variant that holds one stays on `System.Format#1`): [`format_1`], after [`format_record_id_no_table`].
pub(super) fn format_record_id(ctx: &mut dyn Ctx, r: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
    match format_record_id_no_table(args) {
        Some(text) => Ok(text),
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
                let value = ctx.ref_op("FieldRef.Value#1", Some(&mut fr), &mut [])?;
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
                let value = ctx.ref_op("FieldRef.Value#1", Some(&mut fr), &mut [])?;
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
    format_value(&args[0], len, std, ctx)
        .map(|s| Value::Text(s.into()))
        .map_err(format_fail)
}

/// `text` as the Format of `what`, where no cited line measures a length (owner: `format::length::none_measured`).
fn unmeasured_length(what: &str, text: String, len: i32) -> Result<Value, Signal> {
    crate::format::length::none_measured(what, text, len)
        .map(|s| Value::Text(s.into()))
        .map_err(format_fail)
}

fn format_fail(f: FormatFail) -> Signal {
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

/// `Format(Value, Length, FormatString)`: see [`crate::formatstr`].
pub(super) fn format_2(ctx: &mut dyn Ctx, _: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
    let len = int_arg(args, 1).unwrap_or(0) as i32;
    let template = text_arg(args, 2)?;
    let language = ctx.language();
    format_string_out(
        crate::formatstr::format_with_string(&args[0], len, &template, ctx),
        language,
    )
}

/// The result of a format string: the text, or the error or refusal `formatstr` marks in its `Err`.
/// The invalid-format error is in German under GlobalLanguage 1031 (corpus:"LT FCM Tests"
/// Format_CommaAfterIntegerAndThousandChar_De, corpus PR 1247); other languages than English are not pinned.
pub(super) fn format_string_out(r: Result<String, String>, language: i32) -> Result<Value, Signal> {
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

    /// Issue 8389: a Decimal field with places takes no length where no case measures one (format number 2, a `<Standard Format,N>`
    /// string). Formats 0 and 9 take any length, a negative one and a text with a thousands separator included (corpus pull
    /// request 2579, FormatDecimalFieldMatrix.al).
    #[test]
    fn a_decimal_field_with_places_and_an_unmeasured_length_refuses() {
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
        for std in [Value::Integer(2), t("<Standard Format,0>")] {
            for len in [3, -3, 20] {
                assert!(
                    refused(call(&mut ctx, "System.FormatDecimalField#1", field(len, std.clone()))),
                    "{len} {std:?}"
                );
            }
        }
        for (len, shown) in [(0, "1,234.50"), (-3, "1,234.50"), (3, "1,2"), (10, "  1,234.50")] {
            assert_eq!(
                text(call(
                    &mut ctx,
                    "System.FormatDecimalField#1",
                    field(len, Value::Integer(0))
                )),
                shown,
                "{len}"
            );
        }
    }

    /// The measured cells (decimal-in-integer-parameter, FormatDecimalFieldLengths.al): the text right-aligned in a positive length,
    /// cut to it when longer, in format 0 and 9.
    #[test]
    fn a_decimal_field_with_places_is_right_aligned_and_cut() {
        let field = |d: Decimal, len: i32, std: i32| {
            vec![
                Value::Decimal(d),
                Value::Integer(len),
                Value::Integer(std),
                t("2:5"),
                Value::Integer(0),
            ]
        };
        let mut ctx = TestCtx::default();
        for (d, len, std, want) in [
            (Decimal::new(1230, 2), 8, 9, "   12.30"),
            (Decimal::new(1234568, 5), 4, 0, "12.3"),
            (Decimal::new(-1234568, 5), 8, 0, "-12.3456"),
            (Decimal::new(0, 0), 8, 9, "    0.00"),
        ] {
            let r = call(&mut ctx, "System.FormatDecimalField#1", field(d, len, std));
            assert_eq!(text(r), want, "{d} {len} {std}");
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
