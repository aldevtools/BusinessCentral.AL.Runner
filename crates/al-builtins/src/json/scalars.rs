//! The typed getters of a JSON value: what `AsInteger`, `AsBoolean`, `AsText` and the others read from a `Scalar`.
//!
//! Entry points: `scalar_of` and one `as_*` function per getter.

use super::{Handle, JsonNode, NAV_JSON_VALUE, Scalar, conversion, error, new_handle, text_number, with_node, write};
use crate::assumptions::{Assumption, assume};
use crate::describe::Describe;
use crate::native::{Signal, unsupported};
use crate::value::Value;
use rust_decimal::Decimal;

pub(super) fn scalar_of(h: &Handle) -> Result<Scalar, Signal> {
    with_node(h, |n| match n {
        JsonNode::Scalar(s) => Ok(s.clone()),
        JsonNode::Object(_) => unsupported("a value was read from a JSON object (error text not pinned yet)"),
        JsonNode::Array(_) => unsupported("a value was read from a JSON array (error text not pinned yet)"),
    })
}

pub(super) fn as_i64(s: &Scalar) -> Result<i64, Signal> {
    match s {
        Scalar::Val(Value::Integer(n)) => Ok(i64::from(*n)),
        Scalar::Val(Value::BigInteger(n)) => Ok(*n),
        Scalar::Val(Value::Byte(n)) => Ok(i64::from(*n)),
        Scalar::Val(Value::Option(n, _)) => Ok(i64::from(*n)),
        Scalar::Val(Value::Duration(n)) => Ok(*n),
        Scalar::Val(Value::Decimal(d)) if d.fract().is_zero() => {
            i64::try_from(d.trunc().mantissa() / 10i128.pow(d.trunc().scale()))
                .or_else(|_| unsupported("number out of range"))
        }
        other => unsupported(format!(
            "reading {other} as a whole number (conversion not pinned yet)",
            other = other.describe()
        )),
    }
}

pub(super) fn as_boolean(s: &Scalar) -> Result<Value, Signal> {
    match s {
        Scalar::Val(Value::Boolean(b)) => Ok(Value::Boolean(*b)),
        // corpus:"LT JsT Value Getters"/NumericTextGetters#'truetext_asboolean' `truetext_asboolean`: the text "true" reads Yes.
        Scalar::Val(Value::Text(t) | Value::Code(t)) if &**t == "true" => Ok(Value::Boolean(true)),
        // corpus:"LT JsT Value Getters" UN_BooleanTextGetters* (writer UN's corpus branch, commit d3bcc580; assumption
        // `json-boolean-text-spellings`): "True", "TRUE", " true", "true " read Yes; "false", "False", "FALSE" read No.
        Scalar::Val(Value::Text(t) | Value::Code(t))
            if matches!(&**t, "True" | "TRUE" | " true" | "true " | "false" | "False" | "FALSE") =>
        {
            // Pinned by corpus:"LT JsT Value Getters" UN_BooleanTextGetters, UN_BooleanTextGetters_5 (was assumption `json-boolean-text-spellings`).
            Ok(Value::Boolean(t.trim().eq_ignore_ascii_case("true")))
        }
        // Other spellings of true and false (mixed case, blanks around false, other blanks) are not pinned.
        Scalar::Val(Value::Text(t) | Value::Code(t))
            if t.trim().eq_ignore_ascii_case("true") || t.trim().eq_ignore_ascii_case("false") =>
        {
            unsupported(format!("reading Text '{t}' as Boolean (conversion not pinned yet)"))
        }
        // corpus:"LT JsT Value Getters"/TextGetters#'text_asboolean' `text_asboolean`: a text of letters ("hello") raises the conversion error.
        Scalar::Val(Value::Text(t) | Value::Code(t)) if !t.is_empty() && t.bytes().all(|b| b.is_ascii_alphabetic()) => {
            Err(conversion(NAV_JSON_VALUE, "System.Boolean"))
        }
        // An empty text and a text of digits raise the same error (corpus:"LT JsT Value Getters" UN_BooleanTextGetters_2 "0",
        // UN_BooleanTextGetters_3 "1", UN_BooleanTextGetters_4 ""), and so does any other text: blanks inside, punctuation,
        // a mix of letters and digits ('not a boolean', 'a1', '-', 'true!': corpus:"LT Y70 Probes"/JsonValue_AsBooleanOtherText, corpus:"LT Y70 Probes"/JsonValue_OtherGettersOtherText,
        // JsonValue_AsBooleanOtherText, JsonValue_OtherGettersOtherText).
        Scalar::Val(Value::Text(_) | Value::Code(_)) => Err(conversion(NAV_JSON_VALUE, "System.Boolean")),
        // A JSON number 0 reads No and 1 reads Yes (corpus:"LT JsT Value Getters" UN_BooleanTextGetters_5, same branch and
        // assumption). Other numbers are not pinned.
        Scalar::Val(Value::Integer(n @ (0 | 1))) => {
            // Pinned by corpus:"LT JsT Value Getters" UN_BooleanTextGetters, UN_BooleanTextGetters_5 (was assumption `json-boolean-text-spellings`).
            Ok(Value::Boolean(*n == 1))
        }
        // A whole number read from JSON text: 0 reads No, 1 and 42 read Yes (corpus:"LT JsT Value Getters" UN_BooleanTextGetters_5
        // `number 0`, `number 1`; NumberGetters corpus:"LT JsT Value Getters"/NumberGetters#'int_asboolean' `int_asboolean`). A negative one is not pinned.
        Scalar::Val(Value::BigInteger(n @ 0..)) => Ok(Value::Boolean(*n != 0)),
        other => unsupported(format!(
            "reading {} as Boolean (conversion not pinned yet)",
            other.describe()
        )),
    }
}

/// `d` rounded to a whole number, a tie to the even one.
fn whole_nearest_even(d: Decimal) -> i128 {
    let r = d.round_dp_with_strategy(0, rust_decimal::RoundingStrategy::MidpointNearestEven);
    r.mantissa() / 10i128.pow(r.scale())
}

pub(super) fn as_integer(s: &Scalar) -> Result<Value, Signal> {
    if matches!(s, Scalar::Null) {
        return Err(conversion(NAV_JSON_VALUE, "System.Int32"));
    }
    // A JSON `true` read as an Integer is 1 (corpus:"LT PnA Json Getters"/ArrayWrongKindAtIndex, ArrayWrongKindAtIndex
    // `int-of-bool`); `false` is not pinned.
    if let Scalar::Val(Value::Boolean(true)) = s {
        return Ok(Value::Integer(1));
    }
    if let Scalar::Val(Value::Text(t) | Value::Code(t)) = s {
        match t.trim().parse::<i32>() {
            Ok(n) => return Ok(Value::Integer(n)),
            Err(_) => return Err(conversion(NAV_JSON_VALUE, "System.Int32")),
        }
    }
    // A Char is a number in JSON: its code (corpus:"LT JsonTyped Char Read"/P192_ArrayAdd_Char_Get0#'int' `int` is 65, corpus:"LT JsonTyped Char Read"/P192_ArrayAdd_Char_Get0 is 0, corpus:"LT JsonTyped Char Read"/P192_ArrayAdd_Char_Get0 is 65535).
    if let Scalar::Val(Value::Char(n)) = s {
        return Ok(Value::Integer(i32::from(*n)));
    }
    // A number with a fraction rounds to the nearest whole number, a tie to the even one (corpus master, corpus PR 871:
    // corpus:"LT NP4 Format Json" NP4_JsonValue_AsInteger_SetValueDecimal, _FromText: 1324.55 1325, 2.5 2, 1.5 2,
    // 0.5 0, -0.5 0, -1.5 -2, -2.5 -2, 3.4999 3).
    if let Scalar::Val(Value::Decimal(d)) = s
        && !d.fract().is_zero()
    {
        return i32::try_from(whole_nearest_even(*d))
            .map(Value::Integer)
            .or_else(|_| unsupported("number out of Integer range"));
    }
    // A whole number above the Integer range raises the conversion error (corpus:"LT JsT Value Getters"/NumberGetters#'big_asinteger' `big_asinteger`,
    // 9223372036854775807); one below it is not pinned.
    if let Scalar::Val(Value::BigInteger(n)) = s
        && *n > i64::from(i32::MAX)
    {
        return Err(conversion(NAV_JSON_VALUE, "System.Int32"));
    }
    i32::try_from(as_i64(s)?)
        .map(Value::Integer)
        .or_else(|_| unsupported("number out of Integer range"))
}

/// A JSON string read by AsBigInteger, AsByte or AsOption (corpus:"LT JsT Value Getters" Sq_DigitText_BigIntegerByteOption): digits with
/// an optional `-` and leading blanks are the number (`"42"`, `" 42"`, `"-5"`, `"3000000000"`), `Some(None)` for a number with a
/// fraction (`"4.5"`, the conversion error); `None` for any other text, which is not pinned.
pub(super) fn digit_text(s: &Scalar) -> Option<Option<i64>> {
    let (Scalar::Val(Value::Text(t)) | Scalar::Val(Value::Code(t))) = s else {
        return None;
    };
    let t = t.trim_start_matches(' ');
    let digits = t.strip_prefix('-').unwrap_or(t);
    if all_digits(digits) {
        return t.parse::<i64>().ok().map(Some);
    }
    if text_number::outside_number_alphabet(t) {
        // `n/a`: the conversion error (corpus:"LT JsT Value Getters"/Y65_NotANumberText_EveryGetter).
        return Some(None);
    }
    match t.split_once('.') {
        Some((a, b)) if all_digits(a) && all_digits(b) => Some(None),
        _ => None,
    }
}

pub(super) fn as_biginteger(s: &Scalar) -> Result<Value, Signal> {
    // A number with a fraction: 1.5 reads 2 (corpus:"LT JsT Value Getters"/NumberGetters#'dec_asbiginteger' `dec_asbiginteger`). Taken only where every rounding
    // that gives 2 for 1.5 (to the nearest with a tie to even, away from zero or up, and rounding up) agrees: a positive number
    // whose nearest-even rounding is its ceiling. 2.5, 1.3 and negative numbers are not pinned.
    if let Scalar::Val(Value::Decimal(d)) = s
        && !d.fract().is_zero()
    {
        let r = whole_nearest_even(*d);
        if d.is_sign_positive() && Decimal::from_i128_with_scale(r, 0) == d.ceil() {
            return i64::try_from(r)
                .map(Value::BigInteger)
                .or_else(|_| unsupported("number out of BigInteger range"));
        }
    }
    match digit_text(s) {
        Some(Some(n)) => return Ok(Value::BigInteger(n)),
        Some(None) => {
            return Err(conversion(
                NAV_JSON_VALUE,
                "Microsoft.Dynamics.Nav.Runtime.NavBigInteger",
            ));
        }
        None => {}
    }
    as_i64(s).map(Value::BigInteger)
}

pub(super) fn as_byte(s: &Scalar) -> Result<Value, Signal> {
    if let Some(n) = digit_text(s) {
        return n
            .and_then(|n| u8::try_from(n).ok())
            .map(Value::Byte)
            .ok_or_else(|| conversion(NAV_JSON_VALUE, "System.Byte"));
    }
    u8::try_from(as_i64(s)?)
        .map(Value::Byte)
        .or_else(|_| unsupported("number out of Byte range"))
}

pub(super) fn as_option(s: &Scalar) -> Result<Value, Signal> {
    let n = match digit_text(s) {
        Some(n) => n
            .and_then(|n| i32::try_from(n).ok())
            .ok_or_else(|| conversion(NAV_JSON_VALUE, "Microsoft.Dynamics.Nav.Runtime.NavOption"))?,
        None => i32::try_from(as_i64(s)?).or_else(|_| unsupported("number out of Option range"))?,
    };
    Ok(Value::Option(n, std::sync::Arc::from(Vec::<String>::new())))
}

pub(super) fn as_duration(s: &Scalar) -> Result<Value, Signal> {
    // A number or a numeric text is the milliseconds (corpus:"PA Json Contracts"/IsoText_ReadAsDateTimeKinds,
    // `n_as_duration`, `nd_as_duration`).
    if let Scalar::Val(Value::Text(t) | Value::Code(t)) = s {
        if let Ok(n) = t.trim().parse::<i64>() {
            return Ok(Value::Duration(n));
        }
        // `n/a`: the conversion error (json/JsonValueGetters.al TextGetters `text_asduration` "hello"; :532
        // Y65_NotANumberText_EveryGetter).
        if text_number::outside_number_alphabet(t) {
            return Err(conversion(NAV_JSON_VALUE, "Microsoft.Dynamics.Nav.Runtime.NavDuration"));
        }
    }
    as_i64(s).map(Value::Duration)
}

pub(super) fn all_digits(t: &str) -> bool {
    !t.is_empty() && t.bytes().all(|b| b.is_ascii_digit())
}

pub(super) fn decimal_from_text(t: &str) -> Result<Value, Signal> {
    use text_number::TextNumber;
    match text_number::decimal_text(t) {
        TextNumber::Number(value) => {
            // Beyond the Decimal range: the range error (corpus:"LT JsT Value Getters" Y65_DecimalShapedText_AsDecimal_2, writer Y65).
            match crate::format::decimal_range_error(&value) {
                Some(crate::format::FormatFail::Error { message, code }) => Err(error(message, &code)),
                Some(crate::format::FormatFail::Unsupported(why)) => unsupported(why),
                None => Ok(Value::Decimal(value)),
            }
        }
        TextNumber::NotANumber => Err(conversion(NAV_JSON_VALUE, "Microsoft.Dynamics.Nav.Runtime.Decimal18")),
        TextNumber::Unpinned => unsupported(format!("reading Text '{t}' as Decimal (conversion not pinned yet)")),
    }
}

pub(super) fn as_decimal(s: &Scalar) -> Result<Value, Signal> {
    match s {
        Scalar::Val(Value::Decimal(d)) => Ok(Value::Decimal(*d)),
        Scalar::Val(Value::Integer(n)) => Ok(Value::Decimal(Decimal::from(*n))),
        Scalar::Val(Value::BigInteger(n)) => Ok(Value::Decimal(Decimal::from(*n))),
        Scalar::Val(Value::Byte(n)) => Ok(Value::Decimal(Decimal::from(*n))),
        // corpus:"LT JsonTyped Char Read"/P192_ArrayAdd_Char_Get0#'dec' `dec` 65.
        Scalar::Val(Value::Char(n)) => Ok(Value::Decimal(Decimal::from(*n))),
        Scalar::Raw(t) if t.parse::<Decimal>().is_ok() && t.bytes().all(|b| b.is_ascii_digit() || b == b'-') => {
            Ok(Value::Decimal(t.parse::<Decimal>().expect("checked")))
        }
        // A whole number beyond the 96 bits of a .NET decimal raises the conversion error (corpus:"LT JsT Value Getters"/NumberRanges
        // `huge_asdecimal`, 30 digits).
        Scalar::Raw(t) if all_digits(t) && t.parse::<Decimal>().is_err() => {
            Err(conversion(NAV_JSON_VALUE, "Microsoft.Dynamics.Nav.Runtime.Decimal18"))
        }
        // JSON `true` reads 1 (corpus:"LT JsT Value Getters"/BooleanGetters#'true_asdecimal' `true_asdecimal`); `false` is not pinned.
        Scalar::Val(Value::Boolean(true)) => Ok(Value::Decimal(Decimal::ONE)),
        // The shapes of a text and what they read as: `json/text_number.rs`.
        Scalar::Val(Value::Text(t) | Value::Code(t)) => decimal_from_text(t),
        other => unsupported(format!(
            "reading {} as Decimal (conversion not pinned yet)",
            other.describe()
        )),
    }
}

pub(super) fn as_text(s: &Scalar) -> Result<Value, Signal> {
    match s {
        Scalar::Val(Value::Text(t) | Value::Code(t)) => Ok(Value::Text(t.clone())),
        // A Char is a number in JSON, so its text is the code (corpus:"LT P101 Value SetValue"/P101_SetValue_Char `text0` = 65).
        Scalar::Val(Value::Char(c)) => Ok(Value::Text(c.to_string().into())),
        Scalar::Null => Err(conversion(NAV_JSON_VALUE, "Microsoft.Dynamics.Nav.Runtime.NavText")),
        // corpus:"PA Json Contracts"/TypedGetters_WrongKinds: a number and a Boolean read as text (`True`).
        Scalar::Val(Value::Integer(n)) => Ok(Value::Text(n.to_string().into())),
        Scalar::Val(Value::BigInteger(n)) => Ok(Value::Text(n.to_string().into())),
        // A whole number read as a double keeps the one decimal place only in the written JSON, not in its text
        // (corpus:"LT P88 Value ReadFrom"/ReadFrom_Scalars `exp`: text 1000, json 1000.0).
        Scalar::Val(Value::Decimal(d)) if d.scale() == 1 && d.fract().is_zero() => {
            Ok(Value::Text(d.trunc().to_string().into()))
        }
        Scalar::Val(Value::Decimal(d)) => Ok(Value::Text(d.to_string().into())),
        Scalar::Val(Value::Boolean(b)) => Ok(Value::Text(if *b { "True" } else { "False" }.into())),
        Scalar::Raw(t) => Ok(Value::Text(t.clone().into())),
        // A Byte, an Option, a Duration, a Date, a Time and a DateTime read as the text they are written as, without the quotes
        // (corpus:"LT P101 Value SetValue": P101_SetValue_Byte corpus:"LT P101 Value SetValue"/P101_SetValue_Byte, _Option corpus:"LT P101 Value SetValue"/P101_SetValue_Option, _Date corpus:"LT P101 Value SetValue"/P101_SetValue_Date,
        // _Time corpus:"LT P101 Value SetValue"/P101_SetValue_Time, _DateTime corpus:"LT P101 Value SetValue"/P101_SetValue_DateTime, _Duration corpus:"LT P101 Value SetValue"/P101_SetValue_Duration). A Time or DateTime with milliseconds reads as written too
        // (corpus:"LT P88 DateTime Readback"/Time_Readback, corpus:"LT P88 DateTime Readback"/DateTime_Readback: `14:30:15.123`, `2024-03-15T14:30:15.1230000Z`).
        Scalar::Val(
            v @ (Value::Byte(_)
            | Value::Option(..)
            | Value::Duration(_)
            | Value::Date(..)
            | Value::Time(_)
            | Value::DateTime(_)),
        ) => {
            let mut out = String::new();
            write(&new_handle(JsonNode::Scalar(Scalar::Val(v.clone()))), &mut out)?;
            let text = out.strip_prefix('"').and_then(|t| t.strip_suffix('"')).unwrap_or(&out);
            Ok(Value::Text(text.to_string().into()))
        }
        other => unsupported(format!(
            "reading {} as Text (conversion not pinned yet)",
            other.describe()
        )),
    }
}

pub(super) fn as_code(s: &Scalar) -> Result<Value, Signal> {
    match as_text(s)? {
        Value::Text(t) => crate::ops::convert(Value::Text(t), &crate::value::RtType::Code(None)),
        other => Ok(other),
    }
}

pub(super) fn as_char(s: &Scalar) -> Result<Value, Signal> {
    match s {
        Scalar::Val(Value::Char(c)) => Ok(Value::Char(*c)),
        Scalar::Val(Value::Text(t) | Value::Code(t)) => {
            let u: Vec<u16> = t.encode_utf16().collect();
            match u.as_slice() {
                [c] => Ok(Value::Char(*c)),
                // A text of three or four characters does not convert (corpus:"LT P101 Path Values"/P101_ObjectGetChar
                // `text_as_char` 'xyz', corpus:"LT P101 Path Values"/P101_ArrayGetCharTime#'text_as_char' 'text'), and neither do an empty text and texts of 5 and 36 characters
                // (json/JsonValueGetters.al:169 `text_aschar` 'hello', NumericTextGetters `empty_aschar`, `long_aschar`).
                _ if matches!(u.len(), 0 | 3 | 4 | 5 | 36) => Err(conversion(NAV_JSON_VALUE, "System.Char")),
                _ => unsupported(format!("reading text of length {} as Char", u.len())),
            }
        }
        // A whole number is the character of that code (corpus:"LT P101 Path Values"/P101_ObjectGetChar#'int_as_char' `int_as_char` 8364 is €, corpus:"LT P101 Path Values"/P101_ObjectGetChar is 0, corpus:"LT P101 Path Values"/P101_ArrayGetCharTime#'int_as_char' is 5;
        // corpus:"LT P88 Object GetChar Values"/Object_GetChar gives 7). Codes from the surrogates up are not pinned.
        Scalar::Val(Value::Integer(n)) if (0..0xD800).contains(n) => Ok(Value::Char(*n as u16)),
        Scalar::Val(Value::BigInteger(n)) if (0..0xD800).contains(n) => Ok(Value::Char(*n as u16)),
        // corpus:"LT P101 Path Values"/P101_ObjectGetChar#'bool_as_char' `bool_as_char`.
        Scalar::Val(Value::Boolean(_)) => Err(conversion(NAV_JSON_VALUE, "System.Char")),
        other => unsupported(format!(
            "reading {} as Char (conversion not pinned yet)",
            other.describe()
        )),
    }
}

pub(super) fn as_date(s: &Scalar) -> Result<Value, Signal> {
    match s {
        Scalar::Val(Value::Date(d, c)) => Ok(Value::Date(*d, *c)),
        // Only `yyyy-MM-dd` reads as a Date (corpus:"PA Json Contracts"/IsoText_ReadAsDateTimeKinds: a date-time
        // text, `15.01.2024` and `01/15/2024` do not).
        Scalar::Val(Value::Text(t)) => match crate::iso::parse_date(t).filter(|_| t.len() == 10) {
            Some(d) => Ok(Value::Date(d, false)),
            None => Err(conversion(NAV_JSON_VALUE, "Microsoft.Dynamics.Nav.Runtime.NavDate")),
        },
        // A Time or DateTime held reads as no Date (corpus:"LT P88 DateTime Readback"/Time_Readback, corpus:"LT P88 DateTime Readback"/DateTime_Readback, Time_Readback and
        // DateTime_Readback `_asdate`).
        // JSON `false` reads as no Date either (corpus:"LT JsT Value Getters"/BooleanGetters#'false_asdate' `false_asdate`); `true` is not pinned.
        Scalar::Val(
            Value::Integer(_)
            | Value::BigInteger(_)
            | Value::Decimal(_)
            | Value::Time(_)
            | Value::DateTime(_)
            | Value::Boolean(false),
        ) => Err(conversion(NAV_JSON_VALUE, "Microsoft.Dynamics.Nav.Runtime.NavDate")),
        other => unsupported(format!(
            "reading {} as Date (conversion not pinned yet)",
            other.describe()
        )),
    }
}

/// The value of a date-time text whose UTC instant `d` (milliseconds + 1 from 0001-01-01 00:00) is at the start of the range;
/// every other instant is itself. Whatever the text around it (Z, decimals, offset), by instant:
/// - 0001-01-01 00:00 is 0DT, and can be inserted (corpus-pr2690:"JSON BlankDateTime Tests");
/// - 0001-01-02 00:00 is 0000-01-01 00:00;
/// - before 0001-01-01, by up to the 14 hours of an offset, is that time of day on 0001-01-01.
fn near_minimum(d: i64) -> i64 {
    const HOUR: i64 = 3_600_000;
    const DAY: i64 = 24 * HOUR;
    let v = match d - 1 {
        0 => 0,
        // Year 0 is a leap year: 366 days before 0001-01-01.
        DAY => 1 - 366 * DAY,
        t if (-14 * HOUR..0).contains(&t) => d + DAY,
        _ => return d,
    };
    assume(Assumption::JsonDatetimeNearMinimum);
    v
}

pub(super) fn as_datetime(s: &Scalar) -> Result<Value, Signal> {
    match s {
        Scalar::Val(Value::DateTime(d)) => Ok(Value::DateTime(*d)),
        // The exact string of the minimum UTC DateTime reads as 0DT, on a temporary record and through a stored field
        // (corpus:"Minimum UTC Repro Tests"/Record_Insert_JsonMinimumUtcDateTime_ReadsBackBlank; al-runner issue 7907, from draft PR 7913).
        Scalar::Val(Value::Text(t)) if t.as_ref() == "0001-01-01T00:00:00Z" => Ok(Value::DateTime(0)),
        Scalar::Val(Value::Text(t)) => match crate::iso::parse_datetime(t) {
            Some(d) => Ok(Value::DateTime(near_minimum(d))),
            None => Err(conversion(NAV_JSON_VALUE, "Microsoft.Dynamics.Nav.Runtime.NavDateTime")),
        },
        // A Date or Time held reads as no DateTime (corpus:"LT P88 DateTime Readback"/Date_Readback, corpus:"LT P88 DateTime Readback"/Time_Readback, Date_Readback and Time_Readback `_asdatetime`).
        Scalar::Val(
            Value::Integer(_) | Value::BigInteger(_) | Value::Decimal(_) | Value::Date(..) | Value::Time(_),
        ) => Err(conversion(NAV_JSON_VALUE, "Microsoft.Dynamics.Nav.Runtime.NavDateTime")),
        other => unsupported(format!(
            "reading {} as DateTime (conversion not pinned yet)",
            other.describe()
        )),
    }
}

pub(super) fn as_time(s: &Scalar) -> Result<Value, Signal> {
    match s {
        // An undefined Time is written `"00:00:00"` and reads back as midnight (corpus:"LT P88 DateTime Readback":
        // 121-163 Time_Readback `time_blank_astime`).
        Scalar::Val(Value::Time(0)) => Ok(Value::Time(1)),
        Scalar::Val(Value::Time(t)) => Ok(Value::Time(*t)),
        Scalar::Val(Value::Text(t)) => match crate::iso::parse_time(t) {
            Some(t) => Ok(Value::Time(t)),
            None => Err(conversion(NAV_JSON_VALUE, "Microsoft.Dynamics.Nav.Runtime.NavTime")),
        },
        // A Date or DateTime held reads as no Time (corpus:"LT P88 DateTime Readback"/Date_Readback, corpus:"LT P88 DateTime Readback"/DateTime_Readback, `_astime`).
        Scalar::Val(
            Value::Integer(_) | Value::BigInteger(_) | Value::Decimal(_) | Value::Date(..) | Value::DateTime(_),
        ) => Err(conversion(NAV_JSON_VALUE, "Microsoft.Dynamics.Nav.Runtime.NavTime")),
        other => unsupported(format!(
            "reading {} as Time (conversion not pinned yet)",
            other.describe()
        )),
    }
}
