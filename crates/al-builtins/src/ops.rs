//! Value operations: conversion to a slot type, arithmetic, comparison
//! (ADR-010: conversions live next to the value model).
//!
//! Value operations: conversion, arithmetic, comparison, truthiness. Entry points: `convert`,
//! `arith`, `compare_order`, `truthy`.

use crate::date_difference::{closing_date_minus, datetime_difference, undefined_date_difference};
use crate::describe::Describe;
use crate::native::raise;
use crate::native::{Signal, date_invalid, unsupported};
use crate::value::{LibraryValue, RtType, Value};
use rust_decimal::Decimal;
use rust_decimal::prelude::ToPrimitive;
use std::cell::RefCell;
use std::cmp::Ordering;
use std::rc::Rc;

mod decimal_overflow;
pub use decimal_overflow::{
    FieldWrite, VarStore, field_write_range, held_at_limit, literal_at_limit, past_field_range,
};
mod quotient;
use quotient::whole_quotient;

/// [`convert`] with a value of the plain type it goes into handled here: what every argument, return value and typed
/// assignment of ordinary code meets, without the call. The same result as `convert` (a Decimal of more than 18
/// significant digits takes `convert`'s path, which keeps 18).
#[inline]
pub fn convert_plain(v: Value, t: &RtType) -> Result<Value, Signal> {
    match (&v, t) {
        (Value::Integer(_), RtType::Integer)
        | (Value::BigInteger(_), RtType::BigInteger)
        | (Value::Boolean(_), RtType::Boolean) => Ok(v),
        (Value::Decimal(d), RtType::Decimal) if d.mantissa().unsigned_abs() <= 999_999_999_999_999_999 => Ok(v),
        _ => convert(v, t),
    }
}

/// The ordinal a BigInteger gives an Option or an Enum: one beyond Integer raises ConversionCast
/// (types/enum-option/BigIntToEnumOption.al:123-145, corpus:"LT P79 Big To Option"/Assign_BigToOption#'v2147483648').
fn bigint_ordinal(n: i64) -> Result<i32, Signal> {
    i32::try_from(n).or_else(|_| {
        raise(
            format!("Overflow under conversion of System.Int64 value {n} to System.Int32."),
            "ConversionCast",
        )
    })
}

/// Converts `v` for storing in a slot of type `t`.
pub fn convert(v: Value, t: &RtType) -> Result<Value, Signal> {
    use RtType as T;
    // A column a platform row leaves unknown cannot be read, so it cannot be converted either (TransferFields, a field assigned
    // from it).
    // An unknown event argument passed on to an unbounded Text parameter is not read (see `Value::Unknown`).
    if let Value::Unknown(why) = &v {
        if matches!(t, T::Text(None)) {
            return Ok(v);
        }
        return Err(Signal::unsupported(why.to_string()));
    }
    if let Value::PlaceholderSize(..) = &v {
        return crate::placeholder_output::size_convert(v, t);
    }
    if let Value::SqlCount(c) = &v {
        return crate::sqlcount::convert(*c, v, t);
    }
    // A TextConstant leaves a Variant as `conv::text_constant` says.
    let v = crate::conv::text_constant::read(v, crate::conv::text_constant::Reader::Slot(t))?;
    // A Text or Code into a Text or Code, the most common conversion (an assignment or a parameter of text), straight to
    // the arm the general match below would reach: no earlier arm takes a text source into a text target, and a text
    // that carries the call stack marker moves unread into a Text (`native::text_of`).
    // Rendered content converts only to an unbounded Text and a Variant: its length is not known, so neither "raises" nor
    // "fits" is known for a `Text[N]`, a `Code` changes case, and any other type parses the characters (ADR-040 amendment
    // 2026-11-12, A5, loss mode L3).
    if let Value::Text(s) | Value::Code(s) = &v
        && s.has_marker()
        && crate::rendered_text::holds(s.as_str())
        && !matches!(t, T::Text(None) | T::Variant)
    {
        return Err(crate::rendered_text::refusal(
            s.as_str(),
            "a conversion to a Text of a declared length or another type",
        ));
    }
    match (&v, t) {
        (Value::Text(s), T::Text(_)) if s.has_marker() => return Ok(v),
        (Value::Text(s) | Value::Code(s), T::Text(max)) if !s.has_marker() => return into_text(s.clone(), *max),
        (Value::Text(s) | Value::Code(s), T::Code(max)) if !s.has_marker() => return into_code(s, *max),
        _ => {}
    }
    // The conversions between the plain numbers that cannot fail, without the Decimal detour.
    match (&v, t) {
        // A Decimal keeps 18 significant digits when it is stored: `Dec := 123456789012345.12345` holds `123456789012345.123`, so
        // `Dec * 2` is `246913578024690.246` (corpus:"LT Literals Risky":
        // P195_Literal_DecimalTwentyDigits). Fewer digits leave the value, and its scale, as it is.
        (Value::Decimal(d), T::Decimal) if d.abs().mantissa() > 999_999_999_999_999_999 => {
            let kept = d.round_sf_with_strategy(18, rust_decimal::RoundingStrategy::MidpointAwayFromZero);
            return Ok(Value::Decimal(kept.unwrap_or(*d)));
        }
        (Value::Integer(_), T::Integer) | (Value::BigInteger(_), T::BigInteger) | (Value::Decimal(_), T::Decimal) => {
            return Ok(v);
        }
        (Value::Integer(n), T::BigInteger) => return Ok(Value::BigInteger(i64::from(*n))),
        (Value::Integer(n), T::Decimal) => return Ok(Value::Decimal(Decimal::from(*n))),
        // A BigInteger of 19 digits keeps 18 as a Decimal: `Dec := 4611686018427387905L` holds 4611686018427387910
        // (corpus:"LT P163 Decimal Digits"/QE_Decimal_BigIntegerOperands, corpus:"LT P163 Decimal Digits"/QE_Decimal_BigIntegerOperands#'dec := b62p1, back' QE_Decimal_BigIntegerOperands `dec := b62p1, back`).
        (Value::BigInteger(n), T::Decimal) => return Ok(Value::Decimal(keep_18_digits(Decimal::from(*n)))),
        _ => {}
    }
    // A cell of the conversion matrix between numbers (`conv`).
    if let Some(r) = crate::conv::convert_cell(&v, t) {
        return r;
    }
    Ok(match (v, t) {
        // A Variant holds the value itself; an HttpContent or HttpRequestMessage put into one is marked as used by value,
        // which only keeps refusals of `HttpContent.ReadAs(SecretText)` (`http::content_handed_on`, `http::request_handed_on`).
        (Value::Library(n, cell), T::Variant) if n == "HttpContent" => {
            crate::http::content_handed_on(&cell);
            Value::Library(n, cell)
        }
        (Value::Library(n, cell), T::Variant) if n == "HttpRequestMessage" => {
            crate::http::request_handed_on(&cell);
            Value::Library(n, cell)
        }
        (v, T::Variant) => v,
        // A number into its own type is the number (what the general arm below gives, without the round trip through a
        // Decimal; the scale of a Decimal is kept).
        (v @ Value::Integer(_), T::Integer)
        | (v @ Value::BigInteger(_), T::BigInteger)
        | (v @ Value::Decimal(_), T::Decimal) => v,
        (Value::Null, t) => Value::default_for(t),
        (v @ Value::Boolean(_), T::Boolean) => v,
        (v @ Value::Date(..), T::Date) | (v @ Value::Time(_), T::Time) | (v @ Value::DateTime(_), T::DateTime) => v,
        (v @ Value::Duration(_), T::Duration)
        | (v @ Value::Guid(_), T::Guid)
        | (v @ Value::DateFormula(_), T::DateFormula) => v,
        (v @ Value::List(_), T::List(_))
        | (v @ Value::Dictionary(_), T::Dictionary(..))
        | (v @ Value::Array(_), T::Array(..)) => v,
        // A SessionSettings is a value: assignment copies it (corpus:"Test SessionSettings"/SessionSettings_ProfileAppId_DistinguishesTwoDifferentGuids, corpus:"Test SessionSettings"/SessionSettings_Company_RoundTripsAssignedValue, corpus:"Test SessionSettings"/SessionSettings_Company_SetterAcceptsCompanyThatDoesNotExist, corpus:"Test SessionSettings"/SessionSettings_AllTextProperties_AreIndependentOfEachOther).
        (Value::Library(crate::library_kind::LibraryKind::SessionSettings, cell), T::Library(_)) => {
            let copy = match &*cell.borrow() {
                LibraryValue::SessionSettings(s) => LibraryValue::SessionSettings(s.clone()),
                _ => LibraryValue::Empty,
            };
            Value::Library(
                crate::library_kind::LibraryKind::SessionSettings,
                Rc::new(RefCell::new(copy)),
            )
        }
        // A Notification is a value too: `B := A` copies its message and data (corpus:"LT EnT Notification"/Copy_Semantics).
        (Value::Library(crate::library_kind::LibraryKind::Notification, cell), T::Library(_)) => {
            let copy = match &*cell.borrow() {
                LibraryValue::Notification(s) => LibraryValue::Notification(s.clone()),
                _ => LibraryValue::Empty,
            };
            Value::Library(
                crate::library_kind::LibraryKind::Notification,
                Rc::new(RefCell::new(copy)),
            )
        }
        // A BigText is a value: assignment and a by-value parameter copy its text, Clear of a copy keeps the original
        // (text/TestBigText.al:108-160). A by-value event parameter and a return value are copied the same way, a `var` event
        // parameter is shared (corpus:"LT Y2 BigText Copies"). A `var` parameter keeps the caller's own
        // BigText (`Session::call_inner`).
        (Value::Library(crate::library_kind::LibraryKind::BigText, cell), T::Library(_)) => {
            let copy = match &*cell.borrow() {
                LibraryValue::Text(s) => LibraryValue::Text(s.clone()),
                LibraryValue::TextCap(s, n) => LibraryValue::TextCap(s.clone(), *n),
                LibraryValue::Empty => LibraryValue::Empty,
                _ => return Err(Signal::Unsupported("a copy of a BigText that holds no text".into())),
            };
            Value::Library(crate::library_kind::LibraryKind::BigText, Rc::new(RefCell::new(copy)))
        }
        // An HttpContent is a value: assignment and a by-value parameter copy its body and headers
        // (corpus:"W4 Http Content Tests"/RequestContent_IsCopyOrReference).
        (Value::Library(n, cell), T::Library(_))
            if n == "HttpContent" && !crate::http::content_unused(&cell.borrow()) =>
        {
            let copy = match &mut *cell.borrow_mut() {
                LibraryValue::HttpContent(c) => LibraryValue::HttpContent(c.deep_copy()),
                _ => LibraryValue::Empty,
            };
            Value::Library(n, Rc::new(RefCell::new(copy)))
        }
        // An HttpContent no method was called on and an HttpRequestMessage stay shared, as before; they are marked as used by
        // value, which only keeps refusals of `HttpContent.ReadAs(SecretText)` (`http::content_handed_on`,
        // `http::request_handed_on`).
        (Value::Library(n, cell), T::Library(_)) if n == "HttpContent" => {
            crate::http::content_handed_on(&cell);
            Value::Library(n, cell)
        }
        (Value::Library(n, cell), T::Library(_)) if n == "HttpRequestMessage" => {
            crate::http::request_handed_on(&cell);
            Value::Library(n, cell)
        }
        // The XmlNode that AsXmlNode of an unassigned XmlElement returned (`xml::is_node_of_unassigned_element`), held by a
        // Variant and assigned to an XmlElement: not measured, refused.
        (v @ Value::Library(..), T::Library(crate::library_kind::LibraryKind::XmlElement))
            if crate::xml::is_node_of_unassigned_element(&v) =>
        {
            return unsupported(
                "a Variant holding the XmlNode that AsXmlNode of an unassigned XmlElement returned, into an XmlElement (not measured)",
            );
        }
        (v @ Value::Codeunit(_), T::Codeunit(_) | T::Interface(_)) | (v @ Value::Library(..), T::Library(_)) => v,
        (v @ Value::Record(_), T::Record(..)) => v,
        // A query handed on keeps its state: the callee works on the caller's query.
        (v @ Value::Query(_), T::Query(_)) => v,
        // A DotNet variable shares the object it is assigned (ADR-014; probe pending).
        (v @ Value::DotNet(_), T::DotNet(_)) => v,
        // A .NET enum value into an Integer or a BigInteger is its number, also for a combination of flags
        // (corpus:"LT SG DotNet Enum Integer"/SG_DotNetEnum_IntoInteger SG_DotNetEnum_IntoInteger: Wednesday 3,
        // AllowCurrencySymbol 256, Number 111, BigInteger 3). A number beyond the Integer range is not pinned.
        (Value::DotNet(o), T::Integer | T::BigInteger) if matches!(o.kind, crate::value::DotNetKind::Enum { .. }) => {
            let crate::value::DotNetKind::Enum {
                ordinal,
                ref clr_type,
                ref name,
            } = o.kind
            else {
                unreachable!("matched above")
            };
            match (t, i32::try_from(ordinal)) {
                (T::BigInteger, _) => Value::BigInteger(ordinal),
                (_, Ok(n)) => Value::Integer(n),
                (_, Err(_)) => {
                    return unsupported(format!(
                        "DotNet enum value {clr_type}.{name} into an Integer: beyond the Integer range (not pinned)"
                    ));
                }
            }
        }
        // A DotNet variable holds the AL primitive stored into it, as the .NET value it marshals to
        // (a `DotNet Byte` takes a Byte; ADR-014 section 4, ADR-024). Date and Time have no pinned mapping.
        (
            v @ (Value::Boolean(_)
            | Value::Integer(_)
            | Value::BigInteger(_)
            | Value::Decimal(_)
            | Value::Byte(_)
            | Value::Char(_)
            | Value::Text(_)
            | Value::Code(_)
            | Value::DateTime(_)
            | Value::Duration(_)
            | Value::Guid(_)),
            T::DotNet(_),
        ) => v,
        (v @ Value::TestPage(_), T::TestPage(_) | T::Page(_)) => v,
        (v @ Value::Blob(_), T::Library(n)) if n.eq_ignore_ascii_case("Blob") => v,
        (v @ Value::Guid(_), T::Library(n))
            if n.eq_ignore_ascii_case("Media") || n.eq_ignore_ascii_case("MediaSet") =>
        {
            v
        }
        // A Text (not a literal) assigns into a SecretText (corpus:"Test SecretText").
        (Value::Text(s) | Value::Code(s), T::Library(n)) if n.eq_ignore_ascii_case("SecretText") => Value::Library(
            "SecretText".into(),
            Rc::new(RefCell::new(LibraryValue::Text(s.to_string().into()))),
        ),
        (v @ Value::Enum(from, _), T::Enum(to)) if from == *to => v,
        // An enum of another type converts by its ordinal; an ordinal the target lacks is kept (Format shows
        // the number, AsInteger gives it). The same in a field, a Get key and a SetRange value (corpus
        // the file header of corpus:"PX Enum Probe", corpus:"PX Enum Probe"/EnumToEnum_TargetAllowsAssignment_Ordinals, corpus:"PX Enum Probe"/EnumToEnum_InFieldAssignmentAndKey, probed on BC 27.5). Whether
        // the assignment compiles (the target must state AssignmentCompatibility, AL0122) is the checker's.
        (Value::Enum(_, o), T::Enum(to)) => Value::Enum(*to, o),
        (Value::Option(o, _), T::Option(m)) => Value::Option(o, m.clone()),
        // An Enum value into an Option, an Integer or a Decimal is its ordinal; one beyond the members is kept
        // (corpus:"LT P85 Enum Option Var"/EnumVariant_DirectAssign_Option_Integer, EnumVariant_To_Integer).
        (Value::Enum(_, o), T::Option(m)) => Value::Option(o, m.clone()),
        (Value::Enum(_, o), T::Integer) => Value::Integer(o),
        (Value::Enum(_, o), T::Decimal) => Value::Decimal(Decimal::from(o)),
        // The conversions between numbers (Integer, BigInteger, Decimal, Char, Byte, an Option's and a Duration's number) into
        // another number type but Decimal are the cells of the conversion matrix (`conv::convert_cell`, called above): a checked
        // cast, an ordinal the Option lacks and a negative one kept (types/enum-option/BigIntToEnumOption.al:95-145,
        // corpus:"LT P79 Big Option Arg Field"/TryField, corpus:"LT P79 Big Option Arg Field"/TryValidate, corpus:"LT P79 Big Option Arg Field"/TryBigField, corpus:"LT TL Option To Decimal"/TryDecimalToOption, corpus:"LT TL Option To Decimal"/DecimalToOption_Assign, corpus:"PR Decimal Integer Probe",
        // corpus:"LT P85 Duration Convert"/Duration_Via_Variant). What is left here is a number into a Decimal
        // and a Char or Byte into its own type.
        // An Option into a Decimal is its ordinal: assignment, argument and Validate (al-runner issue 6060;
        // corpus:"LT TL Option To Decimal"/OptionField_ToDecimalField, corpus:"LT TL Option To Decimal"/OptionVariable_ToDecimalVariable, corpus:"LT TL Option To Decimal"/Argument_AndValidate, corpus:"LT TL Option To Decimal"/FormatAndEvaluate_Ordinal).
        (Value::Option(o, _), T::Decimal) => Value::Decimal(Decimal::from(o)),
        // A Duration into a Decimal is its milliseconds (corpus:"LT P85 Duration Convert"/Duration_To_BigInteger_Decimal).
        (Value::Duration(ms), T::Decimal) => Value::Decimal(Decimal::from(ms)),
        (v @ Value::Char(_), T::Char) | (v @ Value::Byte(_), T::Byte) => v,
        (v, T::Decimal) if as_decimal(&v).is_some() => Value::Decimal(as_decimal(&v).expect("numeric")),
        // The untracked call stack marker moves between Text slots unread (see `native::text_of`).
        (Value::Text(s), T::Text(_)) if s.has_marker() => Value::Text(s),
        // A Date, Time or DateTime handed to a Text or Code (`FieldRef.Value` straight into a Text, Text[30] or Code[20] parameter
        // or assigned to a Text or Code variable) is its default `Format` text, which `Evaluate` reads back; a Code drops the
        // leading blank of a Time (corpus:"LT P147 Date To Text", corpus bump 45:
        // QO_DateFieldRef_EachConversion, QO_TimeFieldRef_EachConversion, QO_DateTimeFieldRef_EachConversion). A Variant
        // variable holding one raises before it gets here (the parameter binding in al-vm, the assignment guards in al-sema
        // lower/stmt.rs; P147DateToText.al:89-105, QO_*Variant_EachConversion).
        (v @ (Value::Date(..) | Value::Time(_) | Value::DateTime(_)), T::Text(_) | T::Code(_)) => {
            struct NoEnums;
            impl crate::format::FormatCtx for NoEnums {
                fn enum_name(&self, _: u32, _: i32) -> String {
                    String::new()
                }
            }
            let text = crate::format::try_format(&v, 0, 0, &NoEnums).map_err(Signal::unsupported)?;
            match t {
                T::Text(max) => Value::Text(fit_txt(text.into(), *max)?),
                _ => {
                    let T::Code(max) = t else { unreachable!() };
                    Value::Code(fit(upper_code_checked(text.trim())?, *max)?.into())
                }
            }
        }
        // Text-like.
        (v, T::Text(max)) if crate::native::text_of(&v).is_some() => {
            into_text(crate::native::text_of(&v).expect("text"), *max)?
        }
        (v, T::Code(max)) if crate::native::text_of(&v).is_some() => {
            into_code(&crate::native::text_of(&v).expect("text"), *max)?
        }
        (Value::Text(s) | Value::Code(s), T::Char) => {
            let u: Vec<u16> = s.encode_utf16().collect();
            match u.as_slice() {
                [c] => Value::Char(*c),
                _ => return unsupported(format!("text of length {} into Char", u.len())),
            }
        }
        // A Text assigns into a Guid, with or without braces (record/TestRecordGetBySystemId*.al uses
        // `'00000000-0000-0000-0000-000000000000'`; the system-id tests use the braced form).
        // 32 hexadecimal digits without hyphens or braces are a Guid too; any other text is the InvalidGuidFormat error, the empty
        // and a blank text included (corpus:"W7 Scalars"/TextToGuid_AssignmentForms TextToGuid_AssignmentForms; types/duration/
        // corpus:"LT P85 Guid To Text"/Text_To_Guid_RoundTrip, corpus:"LT P85 Guid To Text"/Guid_To_Text_BadText_Errors; corpus:"LT NotifId From Text"/Id_FromGuidText_Result, corpus:"LT NotifId From Text"/Id_FromInvalidText_Result).
        (Value::Text(s) | Value::Code(s), T::Guid) => match parse_guid(&s).or_else(|| parse_guid_without_hyphens(&s)) {
            Some(g) => Value::Guid(g),
            None => {
                return crate::native::invalid_guid_format();
            }
        },
        // An Option converts to an Enum by its ordinal, with or without `AssignmentCompatibility`, blank member
        // ' ' giving 0; an ordinal the enum lacks raises no error, the enum holds that number
        // (corpus:"PE Option Enum Probe"/OptionToEnum_ByOrdinal, corpus:"PE Option Enum Probe"/OptionToEnum_OrdinalTheEnumLacks, corpus:"PE Option Enum Probe"/OptionToEnum_BlankMember, corpus:"PE Option Enum Probe"/OptionToEnum_PlainEnumWithoutAssignmentCompatibility, probed on BC 27.5).
        (Value::Option(o, _), T::Enum(id)) => Value::Enum(*id, o),
        // An Integer converts to the enum value of that ordinal, with or without AssignmentCompatibility; an
        // ordinal the enum lacks is kept. The same in a field, a Get key and a SetRange value (corpus
        // the file header of corpus:"PX Enum Probe", corpus:"PX Enum Probe"/IntegerToEnum_AssignmentKeyAndSetRange, probed on BC 27.5).
        (Value::Integer(n), T::Enum(id)) => Value::Enum(*id, n),
        // A BigInteger goes by ordinal as an Integer does, beyond Integer it raises ConversionCast
        // (types/enum-option/BigIntToEnumOption.al:148-195; the assignment compiles from BC 29 on).
        (Value::BigInteger(n), T::Enum(id)) => Value::Enum(*id, bigint_ordinal(n)?),
        // A Guid assigns into a Text or Code as its text form `{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}`, as
        // Format gives it (corpus:"LT P85 Guid To Text": Guid_To_Text40_Text_Code40).
        (Value::Guid(g), T::Text(max)) => Value::Text(fit(crate::format::format_guid(&g), *max)?.into()),
        (Value::Guid(g), T::Code(max)) => Value::Code(fit(crate::format::format_guid(&g), *max)?.into()),
        // A Text into a Decimal (a Variant meets a number): pinned, see `convert_rare`.
        // Not pinned by the corpus: Microsoft's Incoming Document `Get(Format(Value))`, registry entry text-digits-to-integer (the key of Get is pinned and handled in get_key_value.rs).
        (Value::Text(s) | Value::Code(s), T::Integer | T::BigInteger)
            if {
                let d = s.trim();
                let digits = d.strip_prefix(['-', '+']).unwrap_or(d);
                !digits.is_empty() && digits.bytes().all(|b| b.is_ascii_digit())
            } =>
        {
            let n: i64 = s
                .trim()
                .parse()
                .map_err(|_| Signal::unsupported(format!("text `{s}` into a number (out of range)")))?;
            crate::assumptions::assume(crate::assumptions::Assumption::TextDigitsToInteger);
            match t {
                T::Integer => match i32::try_from(n) {
                    Ok(i) => Value::Integer(i),
                    Err(_) => return unsupported(format!("text `{s}` overflows Integer")),
                },
                _ => Value::BigInteger(n),
            }
        }
        // A Boolean for a Code (a Boolean handed to `Get` of a Code key): as `Format` writes it, upper-cased: Get(true)
        // finds the row YES and not 1 or TRUE (corpus:"LT AX Evaluate Text"/GetTrue_CodeKey_Yes GetTrue_CodeKey_Yes).
        // An assignment of a Boolean to a Text or Code does not compile (must-not-compile cases 1190, 1191). For a Text
        // (`Get` of a Text key) it is Yes or No (corpus:"LT Y70 Probes" RecordGet_BooleanOnTextKey `text_true`, `text_false`).
        (Value::Boolean(b), T::Text(max)) => Value::Text(fit(if b { "Yes" } else { "No" }.to_string(), *max)?.into()),
        (Value::Boolean(b), T::Code(max)) => Value::Code(fit(if b { "YES" } else { "NO" }.to_string(), *max)?.into()),
        // A Date into a DateTime is that day at midnight, the blank Date the blank DateTime (as CreateDateTime(D, 0T)). Not
        // pinned; Microsoft's production order code assigns a Date to a DateTime (Tests-SCM-Manufacturing, 20 tests;
        // assumption date-to-datetime-is-midnight).
        (v, t) => return convert_rare(v, t),
    })
}

/// A text into a Text of length `max`. The flag hides the value of a text too long for a Text field or variable
/// (corpus:"LT P70 LastErr Flag Rt"/Flag_EvaluateAndOverflow `overflow_field|true`, `overflow_var|true`).
fn into_text(text: crate::text::Txt, max: Option<u32>) -> Result<Value, Signal> {
    Ok(Value::Text(fit_txt(text, max).map_err(|s| match s {
        Signal::Error(mut e) if e.code == "StringLengthExceeded" => {
            let redacted = e
                .message
                .split_once(" Value: ")
                .map(|(head, _)| format!("{head} Value: <redacted>"));
            if let Some(r) = redacted {
                e.origin = crate::native::ErrorOrigin::Redacted(r);
            }
            Signal::Error(e)
        }
        other => other,
    })?))
}

/// A text into a Code of length `max`. Doc (Code data type): upper case, leading and trailing spaces removed.
fn into_code(text: &crate::text::Txt, max: Option<u32>) -> Result<Value, Signal> {
    let s = upper_code_assigned(text.trim());
    // The error shows the text as it was given (corpus:"LT TxC Label Attributes"/Label_MaxLength `toCode2`).
    if max.is_some_and(|m| Value::text_len(&s) > m as usize) {
        fit(text.trim().to_string(), max)?;
    }
    Ok(Value::Code(fit(s, max)?.into()))
}

/// 32 hexadecimal digits, without hyphens or braces, with blanks around them (corpus:"W7 Scalars"/TextToGuid_AssignmentForms#'no_hyphens', corpus:"W7 Scalars"/TextToGuid_AssignmentForms `no_hyphens`; corpus:"LT P85 Guid To Text"/Text_To_Guid_RoundTrip).
pub fn parse_guid_without_hyphens(text: &str) -> Option<[u8; 16]> {
    let t = text.trim();
    if t.len() != 32 || !t.bytes().all(|b| b.is_ascii_hexdigit()) {
        return None;
    }
    parse_guid(&format!(
        "{}-{}-{}-{}-{}",
        &t[..8],
        &t[8..12],
        &t[12..16],
        &t[16..20],
        &t[20..]
    ))
}

/// `8-4-4-4-12` hexadecimal digits, with or without surrounding braces.
pub fn parse_guid(text: &str) -> Option<[u8; 16]> {
    let t = text.trim();
    let inner = match (t.strip_prefix('{'), t.strip_suffix('}')) {
        (Some(_), Some(_)) => &t[1..t.len() - 1],
        (None, None) => t,
        _ => return None,
    };
    let parts: Vec<&str> = inner.split('-').collect();
    let widths = [8, 4, 4, 4, 12];
    if parts.len() != 5
        || !parts
            .iter()
            .zip(widths)
            .all(|(p, w)| p.len() == w && p.bytes().all(|b| b.is_ascii_hexdigit()))
    {
        return None;
    }
    let hex: String = parts.concat();
    let mut out = [0u8; 16];
    for (i, b) in out.iter_mut().enumerate() {
        *b = u8::from_str_radix(&hex[i * 2..i * 2 + 2], 16).ok()?;
    }
    Some(out)
}

thread_local! {
    /// Whether the running session's language is Turkish or Azerbaijani (`GlobalLanguage` 1055 or 1068), which upper-cases `i` to `İ`.
    static TURKIC_CODE: std::cell::Cell<bool> = const { std::cell::Cell::new(false) };
}

/// Sets whether Code conversions on this thread follow the Turkish `i` rule; the VM calls it when the session language changes.
pub fn set_turkic_code(on: bool) {
    TURKIC_CODE.with(|c| c.set(on));
}

/// Whether Code conversions on this thread follow the Turkish `i` rule.
pub fn turkic_code() -> bool {
    TURKIC_CODE.with(|c| c.get())
}

/// The upper case of a Code: a character whose upper case is several characters keeps its own (`ß` stays `ß`,
/// corpus:"PA Scalar Contracts"/CodeAssign_UpperAndTrim, `umlaut_sharp_s`). Under Turkish a text assigned or passed to a Code
/// maps `i` to the dotted `İ` (corpus:"LT TxB CaseConv"/PYC_CodeAssign_Turkish, PYC_CodeAssign_Turkish).
fn upper_code_assigned(s: &str) -> String {
    if turkic_code() && s.contains('i') {
        return upper_code_plain(&s.replace('i', "İ"));
    }
    upper_code_plain(s)
}

/// [`upper_code`] for the conversions the corpus pins only outside Turkish (Evaluate, a Format into a Code, a character written into
/// a Code, a filter value): under Turkish a text with an `i` is refused there.
pub fn upper_code_checked(s: &str) -> Result<String, Signal> {
    if turkic_code() && s.contains('i') {
        return Err(Signal::Unsupported(
            "a text with `i` upper-cased into a Code under Turkish or Azerbaijani outside an assignment (not pinned)"
                .into(),
        ));
    }
    Ok(upper_code_plain(s))
}

fn upper_code_plain(s: &str) -> String {
    s.chars()
        .flat_map(|c| {
            let mut u = c.to_uppercase();
            if u.len() == 1 { vec![u.next().unwrap()] } else { vec![c] }
        })
        .collect()
}

/// [`fit`] for a shared text: no copy when it fits.
fn fit_txt(s: crate::text::Txt, max: Option<u32>) -> Result<crate::text::Txt, Signal> {
    match max {
        Some(m) if s.utf16_len() > m as usize => fit(s.into_string(), max).map(Into::into),
        _ => Ok(s),
    }
}

/// The value an over-long text error shows: the first 200 characters and `...` after them (corpus:"LT RfT Values":
/// Value_Truncation_And_Length `text250_over`, corpus:"LT SyT Message"/Message_Long#'af235').
pub fn shown_in_length_error(s: &str) -> String {
    if s.chars().count() > 200 {
        format!("{}...", s.chars().take(200).collect::<String>())
    } else {
        s.to_string()
    }
}

/// The error of a text `s` longer than `max` characters (corpus:"PA Scalar Contracts"/CodeAssign_UpperAndTrim, `too_long_11`:
/// a Code[10] given 11 characters).
pub fn string_length_error<T>(s: &str, max: u32) -> Result<T, Signal> {
    crate::native::raise(
        format!(
            "The length of the string is {}, but it must be less than or equal to {max} characters. Value: {}",
            Value::text_len(s),
            shown_in_length_error(s)
        ),
        "StringLengthExceeded",
    )
}

fn fit(s: String, max: Option<u32>) -> Result<String, Signal> {
    match max {
        Some(m) if Value::text_len(&s) > m as usize => string_length_error(&s, m),
        _ => Ok(s),
    }
}

fn as_decimal(v: &Value) -> Option<Decimal> {
    Some(match v {
        Value::Integer(i) => Decimal::from(*i),
        Value::BigInteger(i) => Decimal::from(*i),
        Value::Decimal(d) => *d,
        Value::Byte(b) => Decimal::from(*b),
        Value::Char(c) => Decimal::from(*c),
        _ => return None,
    })
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Arith {
    Add,
    Sub,
    Mul,
    Div,
    IntDiv,
    Mod,
}

/// Integer with Integer for `+ - * div mod`, in 32 bits. The one body the general path, the bytecode's `BinI` and its typed
/// Integer ops all use, so an overflow or a division by zero gives the same error everywhere. `Div` is a Decimal quotient and
/// is not an Integer operation (the caller keeps it off this function).
#[inline(always)]
pub fn int_arith(op: Arith, a: i32, b: i32) -> Result<i32, Signal> {
    let n = match op {
        Arith::Add => a.checked_add(b),
        Arith::Sub => a.checked_sub(b),
        Arith::Mul => a.checked_mul(b),
        Arith::IntDiv | Arith::Mod if b == 0 => return raise("Attempted to divide by zero.", "AL:DivideByZero"),
        Arith::IntDiv => a.checked_div(b),
        // The smallest Integer mod -1 overflows, as div does (corpus:"LT ScT Int Arith"/Integer_Overflow `min_mod_neg`).
        Arith::Mod => a.checked_rem(b),
        Arith::Div => return Err(Signal::Unsupported("int_arith of the quotient operator".into())),
    };
    n.ok_or_else(arith_overflow)
}

#[cold]
fn arith_overflow() -> Signal {
    match raise::<Value>("Arithmetic operation resulted in an overflow.", "AL:Overflow") {
        Err(s) => s,
        Ok(_) => unreachable!(),
    }
}

pub fn arith(op: Arith, l: &Value, r: &Value) -> Result<Value, Signal> {
    use Value as V;
    // Integer with Integer is done in 32 bits: the same results and errors as the general path below, which goes
    // through a Decimal (corpus:"PA Misc Contracts"/Arithmetic_ErrorTexts for the two error texts). `/` is a
    // Decimal quotient and stays below. `MIN mod -1` is 0, as the Decimal remainder is.
    if let (V::Integer(a), V::Integer(b)) = (l, r) {
        if op != Arith::Div {
            return int_arith(op, *a, *b).map(V::Integer);
        }
    }
    // A Decimal with a Decimal or an Integer, `+`, `-` or `*`: the end of `arith_general`, which no earlier arm of it
    // takes for these operands, without its walk past the arms of the other types (the hot path of Decimal loops).
    if let (V::Decimal(_) | V::Integer(_), V::Decimal(_) | V::Integer(_)) = (l, r) {
        if matches!(op, Arith::Add | Arith::Sub | Arith::Mul)
            && (matches!(l, V::Decimal(_)) || matches!(r, V::Decimal(_)))
        {
            let (Some(a), Some(b)) = (as_decimal(l), as_decimal(r)) else {
                unreachable!("Decimal and Integer are numbers")
            };
            return decimal_overflow::sum_difference_product(op, (l, a), (r, b));
        }
    }
    // An arithmetic cell of the conversion matrix (`conv`).
    if let Some(res) = crate::conv::arith_cell(op, l, r) {
        return res;
    }
    arith_general(op, l, r)
}

/// The text of a Variant read as a Decimal: `Some(Ok)` for a pinned number form, `Some(Err)` for a pinned failure, `None`
/// for a form no test pins.
fn variant_text_decimal(text: &str) -> Option<Result<Decimal, ()>> {
    let t = text.trim_matches(' ');
    if t.is_empty() {
        return Some(Err(()));
    }
    let digit = |b: u8| b.is_ascii_digit();
    if !t.bytes().any(digit) && t.bytes().all(|b| b.is_ascii_alphabetic()) {
        return Some(Err(()));
    }
    // `1e3`: digits, one e, digits.
    if let Some((a, b)) = t.split_once(['e', 'E']) {
        if !a.is_empty() && !b.is_empty() && a.bytes().all(digit) && b.bytes().all(digit) {
            return Some(Err(()));
        }
    }
    let (neg, body) = match t.strip_prefix('-') {
        Some(r) => (true, r),
        None => (false, t),
    };
    let (int, frac) = match body.split_once('.') {
        Some((i, f)) => (i, Some(f)),
        None => (body, None),
    };
    let int: String = int.chars().filter(|c| *c != ',').collect();
    let int_ok = !int.is_empty() && int.bytes().all(digit);
    let frac_ok = frac.is_none_or(|f| !f.is_empty() && f.bytes().all(digit));
    if !int_ok || !frac_ok || int.len() > 17 || frac.is_some_and(|f| f.len() > 18) {
        return None;
    }
    let text = format!(
        "{}{int}{}",
        if neg { "-" } else { "" },
        frac.map_or(String::new(), |f| format!(".{f}"))
    );
    text.parse::<Decimal>().ok().map(Ok)
}

/// The error text of a RecordRef that is not open where a record is wanted (corpus:"LT AR Record Probes"
/// SG_VariantRecordRef_NotOpen_Assign, corpus:"LT AS RecRef GetTable Ref"/FromNotOpen FromNotOpen; code Conversion).
pub const RECORD_REF_NOT_OPEN: &str = "Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavRecordRef to Microsoft.Dynamics.Nav.Runtime.INavRecordHandle.";

/// The Record a RecordRef (held by a Variant) of the same table gives, assigned or passed by value: the field values of the
/// ref's buffer, an unsaved value too, on the ref's row; not its filters, key, sort order or marks; and a temporary ref gives
/// a Record that is not temporary (corpus:"LT AR Record Probes"/VariantRecordRef_AssignedToRecord VariantRecordRef_AssignedToRecord `filters` empty,
/// `count` 4, `next` from the ref's row in the primary key; corpus:"LT AR Record Probes"/VariantRecordRef_PassedToRecordParameter VariantRecordRef_PassedToRecordParameter `3|r3||4`; and the
/// SG_VariantRecordRef_KeyViewAndUnsavedValue `view` = `VERSION(1) SORTING(Field1)`, `ascending` Yes, `row` 3|unsaved, and
/// SG_VariantRecordRef_Temporary_Assign `istemp` No, `count` 4, `db_has_77` No, corpus bump PR 738). A ref of another company is
/// not pinned.
pub fn record_ref_into_record(rec: &crate::value::RecordState) -> Result<Value, Signal> {
    if rec.company.is_some() {
        return unsupported("a RecordRef of another company into a Record (not pinned)".to_string());
    }
    let mut st = rec.clone();
    st.key = 0;
    st.adhoc = None;
    st.ascending = true;
    st.field_descending = 0;
    st.marks.clear();
    st.marked_only = false;
    st.filters.clear();
    st.filter_group = 0;
    st.temporary = false;
    st.temp_id = None;
    st.run_page_link = None;
    Ok(Value::Record(Rc::new(RefCell::new(st))))
}

/// The conversions no hot path reaches: a Date into a DateTime, else the refusal.
#[cold]
#[inline(never)]
fn convert_rare(v: Value, t: &RtType) -> Result<Value, Signal> {
    if let Some(r) = crate::conv_undefined::convert(&v, t) {
        return r;
    }
    match (&v, t) {
        (Value::Date(n, false), RtType::DateTime) if *n >= 0 => Ok(date_to_datetime(*n)),
        // A RecordRef a Variant holds, assigned to a Record (corpus:"LT AR Record Probes"/VariantRecordRef_AssignedToRecord VariantRecordRef_AssignedToRecord
        // and the SG_VariantRecordRef_* tests after it): see `record_ref_into_record`. A RecordRef of another table raises
        // NotSupportedOperation and one that is not open a Conversion error, the Record left as it was
        // (SG_VariantRecordRef_OtherTable_AssignAndParameter `assign`, SG_VariantRecordRef_NotOpen_Assign). Passed to a Record
        // parameter it goes through `Session::record_ref_into_record_param` instead.
        (Value::Library(name, h), RtType::Record(table, _)) if name.eq_ignore_ascii_case("RecordRef") => match &*h
            .borrow()
        {
            LibraryValue::RecordRef(rec) if rec.borrow().table == *table => record_ref_into_record(&rec.borrow()),
            LibraryValue::RecordRef(_) => raise("The requested operation is not supported.", "NotSupportedOperation"),
            l if crate::recordref_closed::not_open(l) => raise(RECORD_REF_NOT_OPEN, "Conversion"),
            _ => unsupported(format!("conversion of {} to {t}", v.describe(), t = t.describe())),
        },
        // A Record into a RecordRef variable or by-value parameter: see `record_into_recordref`.
        (Value::Record(_), RtType::Library(crate::library_kind::LibraryKind::RecordRef)) => {
            crate::record_into_recordref::record_into_recordref(&v)
        }
        // A Variant holding true assigned to a Decimal is 1 (corpus:"LT Variant Time Enum":
        // Variant_CodeAndOtherTypes_ToDecimal `boolean`); false is not pinned.
        (Value::Boolean(true), RtType::Decimal) => Ok(Value::Decimal(Decimal::ONE)),
        // A Variant holding a Text or Code assigned to a Decimal reads the text. Pinned: `-111.69`, `5`, `1,000.5`, `1,000`,
        // `100,5` (commas drop out), ` 7 ` (blanks around) read; an empty text, letters only and `1e3` raise
        // (corpus:"LT Variant Time Enum"/Variant_Text_ToDecimal, format-evaluate/
        // EvaluateDecimal.al:Variant_HoldingText_ConvertsToDecimal and _HoldingCode_). Other forms are refused.
        (Value::Text(s) | Value::Code(s), RtType::Decimal) => match variant_text_decimal(s) {
            Some(Ok(d)) => Ok(Value::Decimal(d)),
            Some(Err(())) => raise(
                "The expression Variant cannot be type-converted to a Decimal value.".to_string(),
                "TypeConversion:Format",
            ),
            None => unsupported(format!("conversion of {} to {t}", v.describe(), t = t.describe())),
        },
        // A Variant holding an empty Text or two letters or more assigned to an Integer raises TypeConversion:Format, also into an Integer
        // parameter (types/variant/VaTConvert.al:13-38, 310-338; ScT70063 Variant_Types `text_to_int`); digits are read
        // in `convert` (assumption text-digits-to-integer). Other forms, a single letter included (a Char literal may stand there),
        // are refused.
        (Value::Text(s) | Value::Code(s), RtType::Integer)
            if s.as_str().is_empty()
                || (s.as_str().len() > 1 && s.as_str().bytes().all(|b| b.is_ascii_alphabetic())) =>
        {
            raise(
                "The expression Variant cannot be type-converted to a Integer value.".to_string(),
                "TypeConversion:Format",
            )
        }
        // A Variant holding an Integer assigned to a Text variable raises TypeConversion (corpus
        // corpus:"LT VaT Compare"/Concat_After_Conversion, af117). The other numbers and a Code target are not pinned.
        // The same for an Enum (corpus:"LT P85 Enum Option Var"/EnumVariant_To_Integer, `text_big`).
        // A Variant holding a number or an Enum into a Text or Code field raises likewise, with NavCode for a Code target
        // (corpus:"LT VarNum To Field": TextField_FromVariantInteger_Result, _BigInteger_, _Decimal_,
        // CodeField_FromVariantNumbers_Result; corpus:"LT VarNum Enum Option"/TextField_FromVariantEnum_Result).
        (
            Value::Integer(_) | Value::BigInteger(_) | Value::Decimal(_) | Value::Enum(..),
            RtType::Text(_) | RtType::Code(_),
        ) => {
            let nav = if matches!(t, RtType::Code(_)) {
                "NavCode"
            } else {
                "NavText"
            };
            raise(
                format!(
                    "The expression Microsoft.Dynamics.Nav.Runtime.NavIndirectValue cannot be type-converted to a Microsoft.Dynamics.Nav.Runtime.{nav} value."
                ),
                "TypeConversion",
            )
        }
        // A Variant holding an Integer (a FieldRef.Value of an Integer field) assigned to a Blob raises TypeConversion and leaves
        // the Blob empty (corpus:"LT Y71 Value Conversions"/Blob_FromFieldRefValueOfOtherTypes `integer_via_variant`).
        (Value::Integer(_), RtType::Library(n)) if n.eq_ignore_ascii_case("Blob") => raise(
            "The expression Microsoft.Dynamics.Nav.Runtime.NavIndirectValue cannot be type-converted to a Microsoft.Dynamics.Nav.Runtime.NavBLOB value.",
            "TypeConversion",
        ),
        // A Variant holding a kind whose conversion into `t` raises the same error for every value the conversion matrix tries.
        _ => unsupported(format!("conversion of {} to {t}", v.describe(), t = t.describe())),
    }
}

/// A number `FieldRef.Value()` returns, assigned to a Text or Code field of a record: its default `Format` text (types/variant/
/// corpus:"LT VarNum FieldRef"/TextField_FromFieldRefValue_Numbers); an Enum goes in as its caption (corpus:"LT Enum To Text FieldRef"/FieldRefValue_EnumToTextField_PerMember). Base Application's Workflow Table Relation Value.CreateNew does `Value := FieldRef.Value()` into
/// a Text[250] field (114 Tests-Workflow tests). The same holds into a Text or Code variable or by-value parameter: a number is its
/// Format text (corpus:"LT Y13 FV Tests"/All, corpus:"LT Y13 FV Tests"/Y13_FV_IntegerDecimal, corpus:"LT Y13 FV Tests"/Y13_FV_BigInteger, corpus:"LT Y13 FV Tests"/Y13_FV_TimestampField0; corpus:"LT Y49 FieldRef Text"/FrEnum_RoundTripEvaluate, corpus:"LT Y49 FieldRef Text"/TryValidateText, corpus:"LT Y49 FieldRef Text"/FrNumberAndOption_IntoTextParam,
/// as an argument), an Enum its caption (corpus:"LT Y49 FieldRef Text"/FrEnum_IntoText250Param, corpus:"LT Y49 FieldRef Text"/FrEnum_IntoTextVariable: Text[250], Text, Code[20] upper-cased, Code[3] raises
/// StringLengthExceeded). A Variant into a Text *variable* is not this: it raises (VaTCompare.al:af117).
/// `None` when the value is no number or the target no Text or Code.
#[cold]
#[inline(never)]
pub fn number_into_text_field(
    v: &Value,
    t: &RtType,
    ctx: &dyn crate::format::FormatCtx,
) -> Option<Result<Value, Signal>> {
    if !matches!(
        v,
        Value::Integer(_) | Value::BigInteger(_) | Value::Decimal(_) | Value::Enum(..)
    ) {
        return None;
    }
    let (max, code) = match t {
        RtType::Text(max) => (max, false),
        RtType::Code(max) => (max, true),
        _ => return None,
    };
    let text = match crate::format::try_format(v, 0, 0, ctx) {
        Ok(text) => text,
        Err(e) => return Some(Err(Signal::unsupported(e))),
    };
    // The length is checked before the upper-casing: the error shows the caption as written (`Value: Beta Cap`,
    // corpus:"LT Y49 FieldRef Text"/FrEnum_IntoText250Param).
    Some(if code {
        fit(text.trim().to_string(), *max)
            .and_then(|t| upper_code_checked(&t))
            .map(|c| Value::Code(c.into()))
    } else {
        fit_txt(text.into(), *max).map(Value::Text)
    })
}

/// A Date into a DateTime is that day at midnight, the blank Date the blank DateTime (as CreateDateTime(D, 0T)): through a
/// Variant, a FieldRef and Evaluate of Format(D, 0, 9) (corpus:"LT Y70 Probes"/DateToDateTime_Paths, corpus:"LT Y70 Probes"/FilterDateFormula_EmptyText). Kept off the
/// conversion's hot path.
#[cold]
#[inline(never)]
fn date_to_datetime(n: i32) -> Value {
    if n == 0 {
        return Value::DateTime(0);
    }
    Value::DateTime((i64::from(n) - 1) * 86_400_000 + 1)
}

/// A whole number and a Duration add and subtract as milliseconds, into a BigInteger (types/duration/
/// corpus:"LT DurInt DurPlusInt"/DurationPlusInteger_ResultType_Result, corpus:"LT DurInt IntPlusDur", corpus:"LT DurInt IntMinusDur").
#[cold]
#[inline(never)]
fn duration_with_number(op: Arith, duration_first: bool, d: i64, k: i64) -> Result<Value, Signal> {
    let (a, b) = if duration_first { (d, k) } else { (k, d) };
    match op {
        Arith::Add => a.checked_add(b),
        _ => a.checked_sub(b),
    }
    .map(Value::BigInteger)
    .ok_or_else(|| Signal::Unsupported("Duration overflow (error text not pinned yet)".into()))
}

/// Duration `/`, `div` and `mod` by a whole number, and Duration / Duration (pinned by corpus
/// corpus:"LT P85 Duration Arith"/Duration_Arithmetic with 90000 ms: `/ 4` is 22500 ms, `div 7` is 12,857, `mod 7` is 1,
/// Duration / Duration is the Decimal 3, `/ 7` is the Decimal 12857.1428571428571; only assigning it to a Duration raises;
/// `div` and `mod` of two Durations: corpus:"LT Dur Div Duration").
#[cold]
#[inline(never)]
fn duration_divide(op: Arith, a: i64, r: &Value) -> Result<Value, Signal> {
    let (b, by_duration) = match r {
        Value::Duration(ms) => (*ms, true),
        other => (int_of(other).unwrap_or(0), false),
    };
    if b == 0 {
        return raise("Attempted to divide by zero.", "AL:DivideByZero");
    }
    if by_duration {
        // `div` and `mod` of two Durations are a BigInteger of milliseconds (25 days div 1 ms is 2160000000, which an Integer cannot
        // hold: Overflow under conversion of System.Int64 value 2160000000 to System.Int32, corpus:"LT Dur Div Dur Overflow"
        // Div_Duration_QuotientDoesNotFit; Format shows it without separators): 100000 div 30000 is 3, -100000 div 30000 is -3, 100000 mod 30000 is
        // 10000 and -100000 mod 30000 is -10000 (corpus:"LT Dur Div Duration" Div_TwoDurations,
        // Mod_TwoDurations; a zero divisor raises above, _ZeroDivisor).
        if op != Arith::Div {
            let r = if op == Arith::IntDiv {
                a.checked_div(b)
            } else {
                a.checked_rem(b)
            };
            return r
                .map(Value::BigInteger)
                .ok_or_else(|| Signal::Unsupported("Duration overflow (error text not pinned yet)".into()));
        }
    }
    // The quotient is a Decimal and never raises (`slash-int` is `22500`, corpus:"LT Binary DateTime Ops":
    // P195_Binary_DurationOperands); only an assignment into a Duration does when it has a fraction (corpus:"LT P85 Duration Arith"/Duration_Arithmetic
    // `asserterror D := D1 / 7`, `Dec := D1 / D2`). The milliseconds, and a BigInteger divisor, may have 19 digits.
    if op == Arith::Div {
        let keep_r = by_duration || matches!(r, Value::BigInteger(_));
        let l = (&Value::Duration(a), Decimal::from(a), true);
        return whole_quotient(l, (r, Decimal::from(b), keep_r)).map(Value::Decimal);
    }
    match op {
        // The result formats as a Decimal (`D1 div 7` is '12,857' in Format; corpus:"LT P85 Duration Arith"/Duration_Arithmetic).
        Arith::IntDiv => Ok(Value::Decimal(Decimal::from(a / b))),
        // The remainder is a whole number that formats without a thousands separator: `3600000 mod 1000000` is '600000', not
        // '600,000' (corpus:"LT DtT Arithmetic"/Duration_Arithmetic `A mod 1000000`, corpus:"LT DtT Arithmetic"/Duration_Arithmetic#'A mod 1000000').
        Arith::Mod => Ok(Value::BigInteger(a % b)),
        _ => unsupported("Duration arithmetic (not pinned)".to_string()),
    }
}

/// Arithmetic where a side is no number: Duration `/`, `div` and `mod` a whole number, and Duration / Duration (types/duration/
/// corpus:"LT P85 Duration Arith"/Duration_Arithmetic), Duration / Decimal, else the refusal. Off the path of the numbers.
#[cold]
#[inline(never)]
fn arith_not_number(op: Arith, l: &Value, r: &Value) -> Result<Value, Signal> {
    use Value as V;
    if let V::Duration(d) = l {
        if matches!(op, Arith::Div | Arith::IntDiv | Arith::Mod) && (int_of(r).is_some() || matches!(r, V::Duration(_)))
        {
            return duration_divide(op, *d, r);
        }
        // Duration / Decimal: the Duration counts as its milliseconds and the quotient is a Decimal; a zero divisor
        // raises DivideByZero (format-evaluate/AxDurationDateTime.al:21 Duration_DividedBy_IntegerAndDecimal,
        // :53 Duration_DividedBy_ZeroDecimal).
        if op == Arith::Div {
            if let V::Decimal(b) = r {
                if b.is_zero() {
                    return raise("Attempted to divide by zero.", "AL:DivideByZero");
                }
                return whole_quotient((l, Decimal::from(*d), true), (r, *b, false)).map(V::Decimal);
            }
        }
    }
    unsupported(format!(
        "{} of {l} and {r}",
        op.describe(),
        l = l.describe(),
        r = r.describe()
    ))
}

/// An Option takes part in arithmetic as its ordinal, an Integer (corpus:"PR Option Integer Probe"/OptionMember_AsInteger:
/// `Opt + 1`, `Opt * 2`).
/// So does an Enum next to a number or another Enum (corpus:"LT UF Enum Arithmetic"/Variable_Operators `Usage - 1`,
/// `10 - Usage`, `Usage + Usage`, corpus:"LT UF Enum Arithmetic"/NegativeResult a negative result; al-runner issue 6156).
fn ordinal_arith(op: Arith, l: &Value, r: &Value) -> Option<Result<Value, Signal>> {
    use Value as V;
    let number_or_enum = |v: &Value| matches!(v, V::Enum(..) | V::Integer(_) | V::BigInteger(_) | V::Decimal(_));
    if (matches!(l, V::Option(..)) || matches!(r, V::Option(..)))
        || ((matches!(l, V::Enum(..)) || matches!(r, V::Enum(..))) && number_or_enum(l) && number_or_enum(r))
    {
        // Pinned by corpus:"LT UF Enum Arithmetic"; tests/must-not-compile/cases/2268-enum-unary-minus-ambiguous.al (was assumption `enum-operand-arithmetic`).
        let ord = |v: &Value| match v {
            V::Option(n, _) | V::Enum(_, n) => V::Integer(*n),
            other => other.clone(),
        };
        return Some(arith(op, &ord(l), &ord(r)));
    }
    None
}

fn arith_general(op: Arith, l: &Value, r: &Value) -> Result<Value, Signal> {
    use Value as V;
    if matches!(l, V::SqlCount(_)) || matches!(r, V::SqlCount(_)) {
        return crate::sqlcount::arith(op, l, r);
    }
    if let (V::PlaceholderSize(m, _), _) | (_, V::PlaceholderSize(m, _)) = (l, r) {
        return Err(crate::placeholder_output::size_refusal(m, "arithmetic"));
    }
    if let Some(res) = ordinal_arith(op, l, r) {
        return res;
    }
    // Text concatenation.
    if op == Arith::Add {
        // A text joined to an unread error text stays unknown, a new one.
        if let Some(v) = crate::native::joined_unread_error_text(l, r, |v| text_like(v).is_some()) {
            return Ok(v);
        }
        if let (Some(a), Some(b)) = (text_like(l), text_like(r)) {
            // A side with half of a surrogate pair joins by its units, and halves that meet merge (ADR-068;
            // corpus:"LT Foreach Text"/Foreach_Text_SurrogatePair).
            if a.has_lone() || b.has_lone() {
                let mut out = a.clone();
                out.push_txt(b);
                return Ok(V::Text(out));
            }
            // An empty side leaves the other as it is (shared, no copy).
            if b.is_empty() {
                return Ok(V::Text(a.clone()));
            }
            let mut out = String::with_capacity(a.len() + b.len());
            out.push_str(a);
            out.push_str(b);
            return Ok(V::Text(out.into()));
        }
        // A null string (a FileUpload's file name before a client filled it) joins as nothing (corpus:"PR File Upload Probe":
        // Unfilled_AssignClearAndPass).
        match (l, r) {
            (V::Text(t) | V::Code(t), V::Null) | (V::Null, V::Text(t) | V::Code(t)) => return Ok(V::Text(t.clone())),
            _ => {}
        }
        // A Guid next to a text joins as its Format, braces and upper case, null or not: 'x' + G, G + 'x', 'x' + an
        // empty Guid (corpus:"LT AJ Misc"/Guid_TextConcatenationAndMaxStrLen).
        match (l, r) {
            (V::Text(t) | V::Code(t), V::Guid(g)) => {
                return Ok(V::Text(format!("{t}{}", crate::format::format_guid(g)).into()));
            }
            (V::Guid(g), V::Text(t) | V::Code(t)) => {
                return Ok(V::Text(format!("{}{t}", crate::format::format_guid(g)).into()));
            }
            _ => {}
        }
        if let Some(v) = join_char(l, r) {
            return Ok(v);
        }
    }
    match (l, r) {
        // A whole number of Durations (milliseconds); other Duration arithmetic is not pinned.
        (V::Duration(ms), n) | (n, V::Duration(ms)) if op == Arith::Mul && int_of(n).is_some() => {
            // The product is a number of milliseconds, not a Duration: `Format(A * 2, 0, 9)` answers `180000` (types/operators-expressions/
            // corpus:"LT Binary DateTime Ops"/P195_Binary_DurationOperands, `mul-int`); `D := D1 * 2` converts it back (corpus:"LT P85 Duration Arith"/Duration_Arithmetic).
            return int_of(n)
                .and_then(|n| n.checked_mul(*ms))
                .map(V::BigInteger)
                .ok_or_else(|| Signal::Unsupported("Duration overflow (error text not pinned yet)".into()));
        }
        // Duration * Decimal and Decimal * Duration: the Duration counts as its milliseconds and the product is a Decimal that
        // keeps the fraction (corpus:"LT AX Duration DateTime", Duration_Wb_DurationTimesDecimalVariable100,
        // Duration_Wb_DecimalTimesDurationVariable, Duration_Wb_DurationTimesFractionVariable,
        // Duration_Wb_DurationTimesFractionPrintsValue: 7 * 1.5 is 10.5; corpus branch al-runtime-rs-staging-wb at a07787b2,
        // not yet on master; al-runner issue 6285). An overflow is not pinned.
        (V::Duration(ms), V::Decimal(d)) | (V::Decimal(d), V::Duration(ms)) if op == Arith::Mul => {
            return Decimal::from(*ms)
                .checked_mul(*d)
                .map(|p| V::Decimal(p.normalize()))
                .ok_or_else(|| Signal::Unsupported("Duration * Decimal overflow (error text not pinned yet)".into()));
        }
        // Duration +/- Duration is a BigInteger of milliseconds: `Format(D1 + D2)` answers '4000', not a duration text, and `R := D1 + D2`
        // converts it back (corpus:"LT DurAdd Arithmetic"/Add_TwoVariables_Result, sum_format_default).
        (V::Duration(a), V::Duration(b)) if matches!(op, Arith::Add | Arith::Sub) => return duration_sum(op, *a, *b),
        // A whole number and a Duration add and subtract as milliseconds, into a BigInteger (`duration_with_number`).
        (V::Duration(d), n) | (n, V::Duration(d)) if matches!(op, Arith::Add | Arith::Sub) && int_of(n).is_some() => {
            return duration_with_number(op, matches!(l, V::Duration(_)), *d, int_of(n).unwrap_or(0));
        }
        (V::DateTime(0), n) if moves_undefined_datetime(op, n) => return undefined_datetime_moved(),
        // DateTime + Duration is a DateTime and DateTime - DateTime a Duration, in milliseconds
        // (corpus:"Test Duration Contracts", corpus:"Test DateTime Contracts"/Duration_OneDayIs86400000Milliseconds, corpus:"Test DateTime Contracts"/DateTime_Plus_Duration_AdvancesTime, corpus:"Test DateTime Contracts"/DateTime_Minus_DateTime_GivesDuration). The undefined
        // DateTime is not pinned.
        (V::DateTime(a), V::Duration(d)) | (V::Duration(d), V::DateTime(a))
            if *a > 0 && (op == Arith::Add || (op == Arith::Sub && matches!(l, V::DateTime(_)))) =>
        {
            let moved = if op == Arith::Add {
                a.checked_add(*d)
            } else {
                a.checked_sub(*d)
            };
            return moved
                .filter(|m| *m > 0)
                .map(V::DateTime)
                .ok_or_else(|| Signal::Unsupported("DateTime out of range (error text not pinned yet)".into()));
        }
        // DateTime +/- an Integer, BigInteger or integer constant moves by that many milliseconds; a
        // Decimal with a fraction raises a conversion error (corpus:"Probe DateTime Int CalcDate").
        // The undefined DateTime is not pinned.
        (V::DateTime(a), n) | (n, V::DateTime(a))
            if *a > 0
                && (int_of(n).is_some() || matches!(n, V::Decimal(_)))
                && (op == Arith::Add || (op == Arith::Sub && matches!(l, V::DateTime(_)))) =>
        {
            let ms = match n {
                V::Decimal(d) if d.fract().is_zero() => d.to_i64(),
                // A subtraction names the negated amount (corpus:"LT Y31 Ar DateTime"/DateTime_Decimal:
                // DT - 1.5 names -1.5).
                V::Decimal(d) => return crate::conv::datetime_fraction_error(op, *d),
                other => int_of(other),
            };
            let moved = ms.and_then(|ms| {
                if op == Arith::Add {
                    a.checked_add(ms)
                } else {
                    a.checked_sub(ms)
                }
            });
            return datetime_moved(moved, ms);
        }
        // Time +/- an Integer or a Duration moves by that many milliseconds and wraps around midnight; Time - Time is
        // a Duration; the undefined time (0T) cannot be moved ("Adding to an undefined (0T) time." for both
        // directions of a Time and a number, "Subtracting from an undefined (0T) time." for 0T - Time, code
        // InvalidTime); a Decimal with a fraction raises the conversion error (corpus:"PU Time Arithmetic Probe", BC 27.5
        // and 29.0; corpus:"PA Json Contracts"/ValueTypes_DurationTimeDateTime `100000T + 123`).
        (V::Time(a), n) | (n, V::Time(a))
            if matches!(op, Arith::Add | Arith::Sub)
                && (op == Arith::Add || matches!(l, V::Time(_)))
                && (int_of(n).is_some() || matches!(n, V::Duration(_))) =>
        {
            if *a == 0 {
                return raise("Adding to an undefined (0T) time.", "InvalidTime");
            }
            let ms = match n {
                V::Duration(d) => *d,
                other => int_of(other).expect("an integer"),
            };
            // A BigInteger beyond the Int32 range raises the conversion error with the signed amount moved
            // (corpus:"LT P170 Time BigInt"/P170_TimePlusMinusBigInteger `plus_over_int32`, `minus_over_int32`).
            // A Duration beyond the Int32 range likewise when added (corpus:"LT P85 Duration Arith"/TimePlusDuration#'af373':
            // 100000T + 5000000000 ms). Subtracting one is not pinned.
            if matches!(n, V::Duration(_)) && i32::try_from(ms).is_err() && op == Arith::Sub {
                return unsupported("Time minus a Duration beyond the Integer range (not pinned)".to_string());
            }
            if matches!(n, V::BigInteger(_) | V::Duration(_)) && i32::try_from(ms).is_err() {
                let delta = if op == Arith::Add { ms } else { -ms };
                return raise(
                    format!("Overflow under conversion of System.Int64 value {delta} to System.Int32."),
                    "ConversionCast",
                );
            }
            let moved = if op == Arith::Add {
                (a - 1).checked_add(ms)
            } else {
                (a - 1).checked_sub(ms)
            };
            return moved
                .map(|m| V::Time(m.rem_euclid(86_400_000) + 1))
                .ok_or_else(|| Signal::Unsupported("Time moved by an amount that overflows (not pinned)".into()));
        }
        // A whole-number Decimal moves a Time like an Integer (Calendar Management's `Time + Decimal`); a fraction raises
        // below (corpus:"LT TimeDec Whole": TimeDecimal_Whole_PlusMinus1000, _Zero, _Negative,
        // _WrapsAroundMidnight, _FromDivisionAndProduct). A whole value beyond Integer raises ConversionCast like a fraction (_BeyondInteger).
        (V::Time(_), V::Decimal(d)) | (V::Decimal(d), V::Time(_))
            if matches!(op, Arith::Add | Arith::Sub)
                && d.fract().is_zero()
                && (op == Arith::Add || matches!(l, V::Time(_)))
                && i32::try_from(d.mantissa() / 10i128.pow(d.scale())).is_ok() =>
        {
            let n = V::Integer(i32::try_from(d.mantissa() / 10i128.pow(d.scale())).expect("checked"));
            return match (l, r) {
                (V::Time(_), _) => arith(op, l, &n),
                _ => arith(op, &n, r),
            };
        }
        (V::Time(a), V::Decimal(d)) | (V::Decimal(d), V::Time(a))
            if matches!(op, Arith::Add | Arith::Sub) && *a > 0 =>
        {
            // The text shows the Decimal as written (`3000000000.0`), a fraction as `1000.5`; a subtraction names the negated
            // amount (`-3000000000.0`, `-1000.5`), corpus:"LT TimeDec Whole"/TimeDecimal_Whole_BeyondInteger, TimeDecimal_Fractional.
            let d = if op == Arith::Sub { -*d } else { *d };
            return raise(
                format!(
                    "Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value {d} to System.Int32."
                ),
                "ConversionCast",
            );
        }
        (V::Time(a), V::Time(b)) if op == Arith::Sub => {
            // 0T - 0T is 0 (corpus:"LT CQ Odd Leads"/Item35_ZeroTimeMinusZeroTime); 0T - Time and Time - 0T raise
            // (corpus:"LT PnF Time Arithmetic"/TimeMinusTime).
            if *a == 0 && *b == 0 {
                return Ok(V::Integer(0));
            }
            if *a == 0 {
                return raise("Subtracting from an undefined (0T) time.", "InvalidTime");
            }
            if *b == 0 {
                return raise("Subtracting an undefined (0T) time.", "InvalidTime");
            }
            // Time - Time is a number of milliseconds (`Format(T1 - T2, 0, 9)` is `-9000000`; corpus:"LT Binary DateTime Ops":
            // P195_Binary_TimeAndDateTimeOperands), which a Duration variable takes back (`Diff := T2 - T1`).
            // The result is an Integer (corpus:"LT P Binary Unary Expressions"/PBinary_ResultTypes: TypeOf is Integer).
            return Ok(V::Integer((a - b) as i32));
        }
        (V::DateTime(a), V::DateTime(b)) if op == Arith::Sub => return datetime_difference(*a, *b),
        (V::Date(a, ca), V::Date(b, cb)) if op == Arith::Sub && (*ca || *cb) => {
            return closing_date_minus((*a, *ca), (*b, *cb));
        }
        // An undefined date has no difference, and the whole range is too wide a difference (types/date-time/
        // corpus:"LT DtT Arithmetic"/Date_Plus_Minus_Integer `af30`, `af32`, `af34`).
        (V::Date(a, _), V::Date(b, _)) if op == Arith::Sub => {
            if *a == 0 || *b == 0 || (a - b).abs() >= 3_652_058 {
                return undefined_date_difference(*a, *b);
            }
            return Ok(V::Integer(a - b));
        }
        // A whole-number Decimal adds days like an Integer (`StartDate + Days` with `Days: Decimal` holding
        // `(EndDate - StartDate + 1) div 2` in Base Application's Phys. Invt. Count.-Management). Pinned for a whole Decimal:
        // corpus:"LT P98 DateDecimal"/P98_DatePlusMinusWholeDecimal. A fraction raises
        // (the next arm).
        (V::Date(a, c), n) if matches!(op, Arith::Add | Arith::Sub) && whole_days(n).is_some() => {
            // The result stays within 0001-01-01 and 9999-12-31, an undefined date takes no days, and the sum is computed in 32
            // bits on twice the day number (a date and its closing date): 2024-01-01 + 2147483647 and 2026-01-31 - 2147483647
            // overflow, +/- 3000000 is an invalid date (corpus:"LT DtT Arithmetic"/Date_Arithmetic_Errors, Date_Plus_Minus_Integer `af39`,
            // `af41`; types/operators-expressions/Y31ConvAr.al, LT Y31 Ar Date `Date_Integer` `sub.d.max`). A closing date goes to
            // `closing_date_days`.
            if *c {
                return crate::closing_date_days::closing_date_moved(*a, n);
            }
            let n = whole_days(n).expect("whole");
            let Ok(n) = i32::try_from(n) else {
                return raise("Arithmetic operation resulted in an overflow.", "AL:Overflow");
            };
            let sum = if op == Arith::Add {
                a.checked_add(n)
            } else {
                a.checked_sub(n)
            };
            let Some(sum) = sum.filter(|s| s.checked_mul(2).is_some()) else {
                return raise("Arithmetic operation resulted in an overflow.", "AL:Overflow");
            };
            if *a == 0 || !(1..=3_652_059).contains(&sum) {
                return date_invalid();
            }
            return Ok(V::Date(sum, *c));
        }
        // A defined Date plus or minus a Decimal with a fraction raises; a subtraction names the negated amount
        // (corpus:"LT PnF Date Decimal"/DatePlusDecimal, corpus:"LT PnF Date Decimal"/DateMinusDecimal, DatePlusDecimal: 2.5, 0.4, -0.5, 12 / 5 as `2.4`;
        // DateMinusDecimal: D - 2.5 names `-2.5`, D - -2.5 names `2.5`). A Decimal before the Date and the undefined date are
        // not pinned.
        (V::Date(a, _), V::Decimal(d)) if matches!(op, Arith::Add | Arith::Sub) && *a > 0 && !d.fract().is_zero() => {
            let d = if op == Arith::Sub { -*d } else { *d };
            return raise(
                format!(
                    "Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value {d} to System.Int32."
                ),
                "ConversionCast",
            );
        }
        _ => {}
    }
    let (Some(a), Some(b)) = (as_decimal(l), as_decimal(r)) else {
        return arith_not_number(op, l, r);
    };
    let both_int =
        matches!(l, V::Integer(_) | V::Byte(_) | V::Char(_)) && matches!(r, V::Integer(_) | V::Byte(_) | V::Char(_));
    let any_big = matches!(l, V::BigInteger(_)) || matches!(r, V::BigInteger(_));
    let any_dec = matches!(l, V::Decimal(_)) || matches!(r, V::Decimal(_));
    if b.is_zero() && matches!(op, Arith::Div | Arith::IntDiv | Arith::Mod) {
        // corpus:"PA Misc Contracts"/Arithmetic_ErrorTexts.
        return raise("Attempted to divide by zero.", "AL:DivideByZero");
    }
    // A BigInteger operand of a Decimal operation becomes a Decimal of 18 significant digits first:
    // `4611686018427387905L - Power(2, 62)` is 10, not 5 (corpus:"LT P163 Decimal Digits"/QE_Decimal_BigIntegerOperands
    // QE_Decimal_BigIntegerOperands, `b62p1 - p62`; `dec := b62p1` holds ...910).
    let kept = |v: &Value, d: Decimal| {
        if matches!(v, V::BigInteger(_)) {
            keep_18_digits(d)
        } else {
            d
        }
    };
    let (a, b) = if any_dec && any_big {
        (kept(l, a), kept(r, b))
    } else {
        (a, b)
    };
    let res = match op {
        Arith::Add => a.checked_add(b),
        Arith::Sub => a.checked_sub(b),
        Arith::Mul => a.checked_mul(b),
        // A BigInteger beside a whole number (with a Decimal it is kept to 18 digits above).
        Arith::Div => {
            let big = |v: &Value| !any_dec && matches!(v, V::BigInteger(_));
            return whole_quotient((l, a, big(l)), (r, b, big(r))).map(V::Decimal);
        }
        Arith::IntDiv => (a / b).trunc().into(),
        Arith::Mod => Some(a % b),
    }
    .ok_or_else(|| decimal_overflow::past_decimal_range(op, (l, a), (r, b)))?;
    // A sum, difference or product keeps 18 significant digits, rounded half away from zero, for any sign and with a
    // BigInteger operand: `Power(2, 62) + 1` equals `Power(2, 62)`, and `Power(2, 63) - 1` equals `Power(2, 63) - 5`
    // (corpus:"LT CQ Odd Leads"/Item40_PowerPrecision Item40_PowerPrecision, corpus:"LT SyT Round":
    // LT_BU_Power_LargeResultPrecision; with a fraction, types/decimal-integer/DecimalDigits.al:116-137
    // P163_Decimal_AddSubtract_KeepsDigits; negative results, mixed signs and ties, corpus:"LT P163 Decimal Digits"/QE_Decimal_SumDifference_SignsAndTies
    // QE_Decimal_SumDifference_SignsAndTies; products, `1234.56 * (1/3) = 411.52`, corpus:"LT P163 Decimal Digits"/QE_Decimal_Products_SignsAndRound
    // QE_Decimal_Products_SignsAndRound; BigInteger operands, corpus:"LT P163 Decimal Digits"/QE_Decimal_BigIntegerOperands QE_Decimal_BigIntegerOperands).
    if any_dec && matches!(op, Arith::Add | Arith::Sub | Arith::Mul) {
        return Ok(V::Decimal(decimal_overflow::kept_result(op, (l, a), (r, b), res)));
    }
    // A Decimal mod keeps the fraction (corpus:"LT ScT Dec Arith"/Decimal_Basic `mod_int`, Decimal_DivModTruncation `mod2`).
    if any_dec && !matches!(op, Arith::IntDiv) {
        return Ok(V::Decimal(res));
    }
    let n = res.trunc().mantissa() / 10i128.pow(res.trunc().scale());
    if any_big {
        return i64::try_from(n)
            .map(V::BigInteger)
            .or_else(|_| raise("Arithmetic operation resulted in an overflow.", "AL:Overflow"));
    }
    if both_int || matches!(op, Arith::IntDiv | Arith::Mod) {
        return i32::try_from(n)
            .map(V::Integer)
            .or_else(|_| raise("Arithmetic operation resulted in an overflow.", "AL:Overflow"));
    }
    Ok(V::Decimal(res))
}

/// Whether `d` has more than 18 significant digits, trailing zeros not counted.
#[inline]
pub fn over_18_digits(d: Decimal) -> bool {
    // A mantissa of at most 18 digits needs no normalize (the hot path of Decimal arithmetic).
    d.mantissa().unsigned_abs() > 999_999_999_999_999_999
        && d.normalize().mantissa().unsigned_abs() > 999_999_999_999_999_999
}

/// A Decimal of more than 18 significant digits rounded at the 18th, half away from zero; a shorter one (trailing zeros
/// not counted) as it is, with its scale.
#[inline]
pub fn keep_18_digits(d: Decimal) -> Decimal {
    if !over_18_digits(d) {
        return d;
    }
    d.round_sf_with_strategy(18, rust_decimal::RoundingStrategy::MidpointAwayFromZero)
        .unwrap_or(d)
}

/// A Char next to a text is a character of it, not a number: `'line1' + S[1] + 'line2'`
/// (corpus:"Test Json Xml Deep Contracts"/JsonObject_EscapeChars_RoundTrip, which round-trips the result through JSON).
/// Two Chars add as numbers. Half of a surrogate pair joins as its unit, and halves that meet merge (ADR-068;
/// corpus:"LT Foreach Text"/Foreach_Text_SurrogatePair).
fn join_char(l: &Value, r: &Value) -> Option<Value> {
    let (t, c, char_first) = match (l, r) {
        (Value::Text(t) | Value::Code(t), Value::Char(c)) => (t, *c, false),
        (Value::Char(c), Value::Text(t) | Value::Code(t)) => (t, *c, true),
        _ => return None,
    };
    let ch = crate::text::Txt::from_unit(c);
    let (mut out, more) = if char_first { (ch, t.clone()) } else { (t.clone(), ch) };
    out.push_txt(&more);
    Some(Value::Text(out))
}

fn text_like(v: &Value) -> Option<&crate::text::Txt> {
    match v {
        Value::Text(s) | Value::Code(s) => Some(s),
        _ => None,
    }
}

fn whole_days(v: &Value) -> Option<i64> {
    match v {
        Value::Decimal(d) if d.fract().is_zero() => d.trunc().to_i64(),
        other => int_of(other),
    }
}

fn int_of(v: &Value) -> Option<i64> {
    match v {
        Value::Integer(i) => Some(i64::from(*i)),
        Value::BigInteger(i) => Some(*i),
        _ => None,
    }
}

/// Duration +/- Duration as a BigInteger of milliseconds (see the caller); an overflow is not pinned.
fn duration_sum(op: Arith, a: i64, b: i64) -> Result<Value, Signal> {
    let n = if op == Arith::Add {
        a.checked_add(b)
    } else {
        a.checked_sub(b)
    };
    n.map(Value::BigInteger)
        .ok_or_else(|| Signal::Unsupported("Duration overflow (error text not pinned yet)".into()))
}

/// 0DT plus or minus a whole number or a Duration raises DateInvalid (corpus:"LT Y65 Undefined Arith":
/// Y65_UndefinedDateTime_Arithmetic `0DT + 1000`, `0DT + 0`, `0DT - 1000`, `0DT + Duration 0`).
fn moves_undefined_datetime(op: Arith, n: &Value) -> bool {
    matches!(op, Arith::Add | Arith::Sub) && (int_of(n).is_some() || matches!(n, Value::Duration(_)))
}

fn undefined_datetime_moved() -> Result<Value, Signal> {
    date_invalid()
}

/// The result of moving a DateTime by `ms` milliseconds (`moved`: the checked sum, `None` on a 64-bit overflow).
fn datetime_moved(moved: Option<i64>, ms: Option<i64>) -> Result<Value, Signal> {
    match (moved, ms) {
        (Some(m), _) if (1..=MAX_DATETIME).contains(&m) => Ok(Value::DateTime(m)),
        // Moved past 9999-12-31 23:59:59.999 or before 0001-01-01 by an Integer-sized amount (corpus:"LT DtT Arithmetic":
        // DateTime_Arithmetic_Errors, corpus:"LT DtT Arithmetic"/DateTime_Arithmetic_Errors: `max + 1`). Only that size is pinned.
        (Some(_), Some(ms)) if i32::try_from(ms).is_ok() => date_invalid(),
        // The largest BigInteger added or subtracted overflows (corpus:"LT DtT Arithmetic"/DateTime_Arithmetic_Errors, `+ 9223372036854775807L`, `-`).
        (_, Some(i64::MAX)) => raise("Arithmetic operation resulted in an overflow.", "AL:Overflow"),
        _ => Err(Signal::Unsupported(
            "DateTime out of range (error text not pinned yet)".into(),
        )),
    }
}

/// The largest DateTime, 9999-12-31 23:59:59.999, as the runtime counts it (`datefns::create_datetime`).
const MAX_DATETIME: i64 = 3_652_059 * 86_400_000;

/// `=` on two values in AL code: as [`compare_operator`]. A Guid compared with a Text that is no Guid leaves its text under
/// GetLastErrorText(true) (corpus:"ERR LastErr Codes Test" DateAndConversionSites_ExcludeFlag `guidtext_true`,
/// `G = 'not a guid'`; corpus pull request 1327). `<>`, the order operators, a Code and the text on the left are not measured.
pub fn equal_operator(l: &Value, r: &Value) -> Result<bool, Signal> {
    let o = compare_operator(l, r, false);
    match (o, l, r) {
        (Err(Signal::Error(mut e)), Value::Guid(_), Value::Text(_)) if e.code == "InvalidGuidFormat" => {
            e.origin = crate::native::ErrorOrigin::SameText;
            Err(Signal::Error(e))
        }
        (o, ..) => Ok(o? == Ordering::Equal),
    }
}

/// `=`, `<>`, `<`, ... on two values in AL code: as [`compare`], except that an undefined date against 0001-01-01 raises
/// (corpus:"LT DtT Arithmetic"/Date_Comparisons `af72`, `af75`, `af79`).
pub fn compare_operator(l: &Value, r: &Value, ordered: bool) -> Result<Ordering, Signal> {
    // A Text with a lone surrogate half answers only against another Text (`lone_half_operator`); against any other operand
    // (a Char, a Code) every operator keeps main's refusal: the probe compares Texts only (LtSurrogateHalves.al Op 20-99).
    if let Some(at) = lone_half_beside_other(l, r) {
        return Err(Signal::unsupported(crate::text::unaudited_reason(at)));
    }
    // A comparison cell of the conversion matrix (`conv`).
    if let Some(o) = crate::conv::compare_cell(l, r, ordered) {
        return o;
    }
    // `=` and `<>` of two Blobs (FieldRef values) in AL code only: a page's or Modify's check whether a row changed does not
    // go through here (`blob_compare`).
    if let (Value::Blob(a), Value::Blob(b), false) = (l, r, ordered) {
        return crate::blob_compare::compare(a, b);
    }
    if let (Value::Date(a, _), Value::Date(b, _)) = (l, r) {
        if (*a == 0 && *b == 1) || (*a == 1 && *b == 0) {
            return date_invalid();
        }
    }
    // A BigInteger of more than 18 digits compared with a Decimal counts with the 18 significant digits a Decimal keeps:
    // `Power(2, 60) = 1152921504606846976L` is true (corpus:"LT SyT Round"/LT_BU_Power_LargeResultPrecision).
    // Negative ones the same: `-4611686018427387905L < -Power(2, 62)` is true and `=` false (types/decimal-integer/
    // corpus:"LT P163 Decimal Digits"/QE_Decimal_BigIntegerOperands QE_Decimal_BigIntegerOperands, `-b62p1 < -p62`). Pinned only for a whole Decimal; a
    // fractional one is refused.
    if let (Value::Decimal(d), Value::BigInteger(b)) | (Value::BigInteger(b), Value::Decimal(d)) = (l, r) {
        let big = Decimal::from(*b);
        if over_18_digits(big) {
            if !d.fract().is_zero() {
                return unsupported(
                    "comparing a BigInteger of more than 18 digits with a fractional Decimal (not pinned)",
                );
            }
            let big = keep_18_digits(big);
            return Ok(if matches!(l, Value::Decimal(_)) {
                d.cmp(&big)
            } else {
                big.cmp(d)
            });
        }
    }
    // An Enum value against an Integer is equal when the ordinal is the number (corpus:"LT P79 Accepted Shapes":
    // 116-119, 204-234 EnumEqualsInteger, both orders, `=` and `<>`; corpus:"LT P67 Enum Compare"/EnumVsOptionAndInteger).
    // Their order is not pinned.
    if !ordered {
        if let (Value::Enum(_, a), Value::Integer(b)) | (Value::Integer(b), Value::Enum(_, a)) = (l, r) {
            return Ok(if a == b { Ordering::Equal } else { a.cmp(b) });
        }
    }
    if let (Value::Text(a), Value::Text(b)) = (l, r) {
        if a.has_lone() || b.has_lone() {
            return lone_half_operator(a, b, ordered);
        }
    }
    if ordered { compare_order(l, r) } else { compare(l, r) }
}

/// Where a Text with a lone surrogate half meets an operand that is no Text: the caller's site, for the refusal.
#[track_caller]
fn lone_half_beside_other(l: &Value, r: &Value) -> Option<&'static std::panic::Location<'static>> {
    let lone = |v: &Value| matches!(v, Value::Text(t) if t.has_lone());
    let both_text = matches!((l, r), (Value::Text(_), Value::Text(_)));
    if (lone(l) || lone(r)) && !both_text {
        return Some(std::panic::Location::caller());
    }
    None
}

/// `<=` and `>=`: as [`compare_operator`], except that two Texts with a lone surrogate half keep main's refusal: the probe
/// (LtSurrogateHalves.al Ops_cmp_1..10) measures `=`, `<>`, `<` and `>` only.
pub fn compare_operator_or_equal(l: &Value, r: &Value) -> Result<Ordering, Signal> {
    match (l, r) {
        (Value::Text(a), Value::Text(b)) if a.has_lone() || b.has_lone() => Ok(a.cmp(b)),
        _ => compare_operator(l, r, true),
    }
}

/// The high and the low half of U+1F600, the two lone halves the probe orders (LtSurrogateHalves.al `Hi`, `Lo`).
const HI: u16 = 0xD83D;
const LO: u16 = 0xDE00;

/// Whether the probe orders the lone half `h` against `o` (LtSurrogateHalves.al Op 22-99, `<` and `>`): `Hi` against
/// `'a'`, `'z'`, `''`, `Hi`, `Lo`, U+FFFD, `'abc'` and `'a' + Hi`; `Lo` against `Hi`, `'a'`, U+FFFD, `'abc'` and `'~'`.
/// The order against a whole pair contradicts the unit order (Ops_cmp_4) and is not in the list.
fn order_measured(h: &[u16], o: &[u16]) -> bool {
    const A: u16 = 0x61;
    match h {
        [HI] => matches!(
            o,
            [A] | [0x7A] | [] | [HI] | [LO] | [0xFFFD] | [A, 0x62, 0x63] | [A, HI]
        ),
        [LO] => matches!(o, [HI] | [A] | [0xFFFD] | [A, 0x62, 0x63] | [0x7E]),
        _ => false,
    }
}

/// `=`, `<>`, `<`, `>` of two Texts, one of which holds half of a surrogate pair (LtSurrogateHalves.al Ops_cmp_1..10, the
/// cells of Op 20-99). `=` and `<>`: equal only to the same units, as the case-sensitive exact equality of plain Text
/// (corpus:"Probe Format Eval Text"/Operators_TextComparison_IsCultureOrderAndCaseSensitiveEquality). `<` and
/// `>`: answered by UTF-16 unit only for a pair [`order_measured`] names, in either order; any other order refuses
/// (`Txt::cmp`).
fn lone_half_operator(a: &crate::text::Txt, b: &crate::text::Txt, ordered: bool) -> Result<Ordering, Signal> {
    let (ua, ub) = (a.units(), b.units());
    let answered = !ordered || order_measured(&ua, &ub) || order_measured(&ub, &ua);
    if answered {
        crate::text::half_kept(&[a, b]);
        Ok(ua.cmp(&ub))
    } else {
        Ok(a.cmp(b))
    }
}

/// Ordering for `<`, `<=`, `>` and `>=`: as [`compare`], except that text follows the culture order
/// (corpus:"Probe Format Eval Text"/Operators_TextComparison_IsCultureOrderAndCaseSensitiveEquality).
pub fn compare_order(l: &Value, r: &Value) -> Result<Ordering, Signal> {
    // A marker stands for characters that are not known, and the culture order of a text can depend on any of its characters,
    // so neither the known characters before it nor "not empty" decide the order (ADR-040 amendment 2026-11-12, A5).
    if let Some(m) = [l, r].into_iter().find_map(marked_text) {
        return Err(ordered_refusal(m));
    }
    // Two Codes of digits only (leading zeros and the empty Code included) are ordered by length first, then as text: `'9' < '10'`, `'0010'
    // > '10'`, `'9' < '0010'`, `'0009' > '10'`, `'' < '0'` (corpus:"LT P145 Code Compare"/P145_CodeVars_DigitsOnly,
    // P145_CodeVars_NumberSeriesPair; corpus:"LT TxB TextCompare"/CodeComparison `tenlt`). A Text on either side, and a Code
    // with a letter, keep the culture order (P145_CodeVars_WithLetters, P145_TextVsText_DigitStrings, P145_TextVsCode_Mixed).
    if let (Value::Code(a), Value::Code(b)) = (l, r) {
        if let Some(o) = digit_code_order(a, b) {
            return Ok(o);
        }
    }
    if let (Value::Text(_) | Value::Code(_), Value::Text(_) | Value::Code(_)) = (l, r) {
        if let (Some(a), Some(b)) = (crate::native::text_of(l), crate::native::text_of(r)) {
            return crate::collation::compare(&a, &b).map_err(Signal::unsupported);
        }
    }
    compare(l, r)
}

/// The refusal of `<`, `>`, `<=`, `>=` or a range end on the marked text `_t`.
fn ordered_refusal(t: &str) -> Signal {
    if crate::rendered_text::holds(t) {
        return crate::rendered_text::refusal(t, "an ordered comparison (<, >, <=, >= or a range)");
    }
    Signal::unsupported(
        "an ordered comparison (<, >, <=, >= or a range) of a text that holds characters this runtime does not know \
         (BC orders text by culture, so the known characters do not decide it)"
            .to_string(),
    )
}

/// The text of a Text or Code value that holds a marker.
fn marked_text(v: &Value) -> Option<&str> {
    match v {
        Value::Text(t) | Value::Code(t) if t.has_marker() => Some(t.as_str()),
        _ => None,
    }
}

/// The order a range end of `in [a .. z]` or `case` uses. A Code or a Text on either side follows the order of `<` (the culture order, so
/// the Code `K` is inside `'a' .. 'z'`: corpus:"LT Binary Operators"/P195_Binary_InOperatorOverTypes,
/// `code-in-range` is Yes; the Text `K` is inside the Text variables `a .. z` and the literals `'A' .. 'z'` and `'a' .. 'Z'`, the Text `k`
/// inside `'A' .. 'Z'`: corpus:"LT AX Code Compare"/InRange_CodeAndTextMixedCase, InRange_CodeAndTextMixedCase). Char values compare by
/// number (`'K' in ['a' .. 'z']` is No, `char-range-upper`). Other pairs as [`compare`].
pub fn compare_range_end(l: &Value, r: &Value) -> Result<Ordering, Signal> {
    if matches!(l, Value::Code(_) | Value::Text(_)) || matches!(r, Value::Code(_) | Value::Text(_)) {
        compare_order(l, r)
    } else {
        compare(l, r)
    }
}

/// The order of two Codes that are digits only: the shorter is the smaller, else the text order. Between a Code of digits only
/// (the empty one included) and a Code with any other character the second is the greater, whatever the characters: `'-5' > '3'`,
/// `'-1' > '9'`, `'+5' > '3'`, `'5' < '+5'`, `'-0' > '0'`, `'1A' > '2'`, `'1A' > '10'`, `'1A' > '1'`, `'-5' > ''`
/// (corpus:"LT CodeDig Compare"/P182b_CodeVars_Negative, corpus:"LT CodeDig Compare"/P182b_CodeVars_DigitThenLetter). `None` for two Codes that
/// both have another character.
fn digit_code_order(a: &str, b: &str) -> Option<Ordering> {
    let digits = |t: &str| t.bytes().all(|c| c.is_ascii_digit());
    match (digits(a), digits(b)) {
        (true, true) => Some(a.len().cmp(&b.len()).then_with(|| a.cmp(b))),
        (true, false) => Some(Ordering::Less),
        (false, true) => Some(Ordering::Greater),
        (false, false) => None,
    }
}

use crate::collation::text_key_order;

/// The order a filter applies to two texts when one starts with a hyphen and both are letters and digits besides it: the key order,
/// in which the hyphen does not count first (`'-5'` is above `'3'` and below `'9'`; types/text-code-char/
/// corpus:"LT CodeDig Compare"/P182b_Filters_OverMixedValues, `range-m5-3` is empty). `None` for every other pair: a filter compares
/// them by code point as before.
pub fn hyphen_filter_order(a: &Value, b: &Value) -> Option<Ordering> {
    let (Value::Code(x), Value::Code(y)) = (a, b) else {
        return None;
    };
    // Any number of leading hyphens, then a plus sign or not, then letters and digits: `-+5`, `--5`, `+A` against `+5`, `0`, `-0`,
    // `A`, `-A` and `-+5` (corpus:"LT AS Code Key Signs"/Filters_Range, corpus:"LT AS Code Key Signs"/Filters_Compare, corpus:"LT AS Code Key Signs"/Filters_Single, Filters_Range, Filters_Compare).
    let shape = |t: &str| {
        let t = t.trim_start_matches('-');
        t.strip_prefix('+')
            .unwrap_or(t)
            .bytes()
            .all(|c| c.is_ascii_alphanumeric())
    };
    // Punctuation anywhere: a range and a comparison on a Code field of a normal record follow the key order (`TTS-A..TTS.001` is
    // empty, `<AB` keeps `A.B` and not `A-B`; record/keys-sorting/KeyPunctuationOrder.al:277-310, staging r6980).
    let punctuated = |t: &str| t.bytes().any(|c| c.is_ascii() && !c.is_ascii_alphanumeric());
    (((x.starts_with('-') || y.starts_with('-')) && shape(x) && shape(y)) || punctuated(x) || punctuated(y))
        .then(|| code_key_order(x, y))
}

/// The key order of two Code values: the text key order of the texts without a leading hyphen, and for two that tie there the one
/// with the hyphen is the greater: `0|10|1A|3|-5|9|A` and `0|00|01|1|-1|10|-10` (types/text-code-char/
/// corpus:"LT CodeDig Compare"/P182b_SecondaryKeyOrder_Mixed, corpus:"LT CodeDig Compare"/P182b_SecondaryKeyOrder_DigitsAndEmpty; both are Code fields). Only a hyphen at the start of a text
/// of letters, digits and that hyphen is pinned, and only for Code; a Text key keeps [`text_key_order`] (docs/probes-needed.md).
/// The hyphen is dropped from every Code, not only from the pinned shape: an order that dropped it for some pairs only is not
/// transitive (`'+5' < '0' < '-0' < '+5'`) and `slice::sort` panics on it. The pairs outside the pinned shape are an assumption
/// (docs/probes-needed.md).
///
/// Every leading hyphen is dropped, and of two Codes that tie there the one with fewer hyphens comes first: `+5 -+5 +A 0 -0 5 -5 --5 A
/// -A` (corpus:"LT AS Code Key Signs"/Order_Ascending, Order_Ascending; corpus:"LT AS Code Key Signs"/Order_Descending Order_Descending).
///
/// Since the key order of punctuation was measured (corpus:"LT R6 Key Punctuation", staging r6980) a hyphen anywhere
/// does not count first, for a Code and a Text key alike: this is [`text_key_order`], which covers the leading hyphens above.
pub fn code_key_order(a: &str, b: &str) -> Ordering {
    text_key_order(a, b)
}

/// [`compare`] for the values of a key: text follows [`crate::collation::text_value_key_order`].
#[inline]
pub fn compare_key_value(l: &Value, r: &Value) -> Result<Ordering, Signal> {
    match (l, r) {
        (Value::Integer(a), Value::Integer(b)) => Ok(a.cmp(b)),
        (Value::Code(a), Value::Code(b)) if !a.has_marker() && !b.has_marker() => Ok(code_key_order(a, b)),
        (Value::Text(a) | Value::Code(a), Value::Text(b) | Value::Code(b)) if !a.has_marker() && !b.has_marker() => Ok(
            crate::collation::text_value_key_order(a, b, matches!((l, r), (Value::Text(_), Value::Text(_)))),
        ),
        _ => compare(l, r),
    }
}

/// Ordering for `=`, `<>`, `<`, ... ; `None` when the values are not comparable.
/// Text compares ordinally (case-sensitive): docs/probes-needed.md.
pub fn compare(l: &Value, r: &Value) -> Result<Ordering, Signal> {
    use Value as V;
    // The cases a scan compares millions of times (keys of integers, decimals and text) answer without
    // converting to a Decimal or copying a text; the result is the one of the general path below.
    match (l, r) {
        (V::Integer(a), V::Integer(b)) => return Ok(a.cmp(b)),
        (V::BigInteger(a), V::BigInteger(b)) => return Ok(a.cmp(b)),
        (V::Integer(a), V::BigInteger(b)) => return Ok(i64::from(*a).cmp(b)),
        (V::BigInteger(a), V::Integer(b)) => return Ok(a.cmp(&i64::from(*b))),
        (V::Decimal(a), V::Decimal(b)) => return Ok(a.cmp(b)),
        // Two Bytes compare as numbers (`as_decimal` below): a byte read loop compares one pair per byte.
        (V::Byte(a), V::Byte(b)) => return Ok(a.cmp(b)),
        (V::Boolean(a), V::Boolean(b)) => return Ok(a.cmp(b)),
        (V::Date(a, ca), V::Date(b, cb)) => return Ok((a, ca).cmp(&(b, cb))),
        (V::Time(a), V::Time(b)) | (V::DateTime(a), V::DateTime(b)) | (V::Duration(a), V::Duration(b)) => {
            return Ok(a.cmp(b));
        }
        (V::Guid(a), V::Guid(b)) => return Ok(a.cmp(b)),
        (V::Option(a, _), V::Option(b, _)) => return Ok(a.cmp(b)),
        // A column a platform row leaves unknown equals itself (a Modify that writes the row back unchanged, `IsDirty` of an
        // untouched field); any other comparison would read it.
        (V::Unknown(a), V::Unknown(b)) if crate::native::same_unknown(a, b) => return Ok(Ordering::Equal),
        (V::Unknown(why), _) | (_, V::Unknown(why)) => return Err(Signal::unsupported(why.to_string())),
        (V::SqlCount(_), _) | (_, V::SqlCount(_)) => return crate::sqlcount::order(l, r),
        (V::PlaceholderSize(..), _) | (_, V::PlaceholderSize(..)) => {
            return crate::placeholder_output::size_order(l, r);
        }
        // A text with half of a surrogate pair is equal only to the same units, and the empty text comes before any other
        // (ADR-068; `R <> ''` in the corpus's `Codes`, streams/StTEncodings.al:70 on the values of :233-244). Any other order
        // of it is not audited and refuses (`Txt::cmp`).
        (V::Text(a) | V::Code(a), V::Text(b) | V::Code(b)) if a.has_lone() || b.has_lone() => {
            if a == b {
                return Ok(Ordering::Equal);
            }
            match (a.utf16_len() == 0, b.utf16_len() == 0) {
                (true, _) => return Ok(Ordering::Less),
                (_, true) => return Ok(Ordering::Greater),
                _ => return Ok(a.cmp(b)),
            }
        }
        (V::Text(a) | V::Code(a), V::Text(b) | V::Code(b)) if !a.has_marker() && !b.has_marker() => {
            return Ok(a.cmp(b));
        }
        // A call stack with an untracked frame holds the marker `CALL_STACK_MARK`, so it is not empty: against the empty text the
        // answer is exact (Assert.ExpectedError: `GetLastErrorCallstack = ''`; Tests-ERM, 92 tests). Against any other
        // text it stays refused.
        (V::Text(a) | V::Code(a), V::Text(b) | V::Code(b)) if (a.has_marker() && b.as_str().is_empty()) => {
            return Ok(Ordering::Greater);
        }
        (V::Text(a) | V::Code(a), V::Text(b) | V::Code(b)) if (b.has_marker() && a.as_str().is_empty()) => {
            return Ok(Ordering::Less);
        }
        // A marker stands for text that is not known; the text before it is. Two texts that differ before the first marker
        // of either compare as they do without it (ordinal, as the unmarked case above). Microsoft's Error Message
        // Management.ParseErrorText compares `NullJSONTxt <> JSON` with a JSON whose CallStack is marked (Tests-General
        // Journal, ERM General Journal UT, GeneralJournalNumberOfJournalLines, and 65 more tests).
        (V::Text(a) | V::Code(a), V::Text(b) | V::Code(b)) => {
            if let Some(o) = known_prefix_order(a.as_str(), b.as_str()) {
                return Ok(o);
            }
            // Equality of rendered content with anything but '' or a text whose known characters differ depends on the
            // characters (ADR-040 amendment 2026-11-12, A3b).
            if let Some(m) = [a, b].into_iter().find(|t| crate::rendered_text::holds(t.as_str())) {
                return Err(crate::rendered_text::refusal(
                    m.as_str(),
                    "a comparison with a text that is not ''",
                ));
            }
        }
        _ => {}
    }
    compare_general(l, r)
}

/// The order of two texts that may hold a marker (`native::TEXT_MARKS`), when the text before the first
/// marker of either decides it: the first character that differs there, or a text without a marker that ends while the
/// other still has known characters. `None` when the texts agree up to a marker.
fn known_prefix_order(a: &str, b: &str) -> Option<Ordering> {
    let marker = |c: char| crate::native::TEXT_MARKS.contains(&c);
    let (mut x, mut y) = (a.chars(), b.chars());
    loop {
        match (x.next(), y.next()) {
            (Some(p), _) | (_, Some(p)) if marker(p) => return None,
            (Some(p), Some(q)) if p != q => return Some(p.cmp(&q)),
            (Some(_), Some(_)) => {}
            (None, Some(_)) => return Some(Ordering::Less),
            (Some(_), None) => return Some(Ordering::Greater),
            (None, None) => return Some(Ordering::Equal),
        }
    }
}

/// The rest of [`compare`]: kept out of line so that the fast cases above stay small.
#[inline(never)]
fn compare_general(l: &Value, r: &Value) -> Result<Ordering, Signal> {
    use Value as V;
    if let (Some(a), Some(b)) = (as_decimal(l), as_decimal(r)) {
        if !matches!(l, V::Char(_)) || !matches!(r, V::Text(_) | V::Code(_)) {
            return Ok(a.cmp(&b));
        }
    }
    if let (Some(a), Some(b)) = (crate::native::text_of(l), crate::native::text_of(r)) {
        return Ok(a.cmp(&b));
    }
    match (l, r) {
        (V::Guid(a), V::Text(t) | V::Code(t)) => return Ok(a.cmp(&guid_of_text(t.as_str())?)),
        (V::Text(t) | V::Code(t), V::Guid(b)) => return Ok(guid_of_text(t.as_str())?.cmp(b)),
        _ => {}
    }
    Ok(match (l, r) {
        (V::Boolean(a), V::Boolean(b)) => a.cmp(b),
        (V::Date(a, ca), V::Date(b, cb)) => (a, ca).cmp(&(b, cb)),
        (V::Time(a), V::Time(b)) | (V::DateTime(a), V::DateTime(b)) | (V::Duration(a), V::Duration(b)) => a.cmp(b),
        (V::Guid(a), V::Guid(b)) => a.cmp(b),
        (V::Option(a, _), V::Option(b, _)) => a.cmp(b),
        (V::Option(a, _), V::Integer(b)) | (V::Integer(a), V::Option(b, _)) => a.cmp(b),
        // An Option against a BigInteger compares the ordinal with the number, beyond an Integer too, in `=`, `<>`, `<`, `>=`,
        // `>`, `if`, `case` and `in` (corpus:"LT P79 Big Option Compare").
        (V::Option(a, _), V::BigInteger(b)) => i64::from(*a).cmp(b),
        (V::BigInteger(a), V::Option(b, _)) => a.cmp(&i64::from(*b)),
        // An Option against a Decimal compares the ordinal with the Decimal, a fraction included, in both orders and for
        // variables, members and fields (types/PROptionInteger.al:175-218 QS_OptionVariable_VersusDecimal `Quantity vs 1.5`
        // is `<`, :220-251 QS_OptionMember_VersusDecimalConstant, :253-271 QS_OptionField_VersusDecimalField); `case D of
        // O::X:` too (:273-305, 1.5 matches no member).
        (V::Option(a, _), V::Decimal(b)) => Decimal::from(*a).cmp(b),
        (V::Decimal(a), V::Option(b, _)) => a.cmp(&Decimal::from(*b)),
        // An Option column against an Enum value compares by ordinal (corpus:"LT P85 Enum Option Var"/SetFilter_FlowField_And_Compare).
        (V::Option(a, _), V::Enum(_, b)) | (V::Enum(_, a), V::Option(b, _)) => a.cmp(b),
        // A Duration compares with a whole number of milliseconds (corpus:"Test Json Complete": `Dur > 0`).
        (V::Duration(a), V::Integer(b)) => a.cmp(&i64::from(*b)),
        (V::Integer(a), V::Duration(b)) => i64::from(*a).cmp(b),
        (V::Duration(a), V::BigInteger(b)) => a.cmp(b),
        (V::BigInteger(a), V::Duration(b)) => a.cmp(b),
        (V::Enum(ea, a), V::Enum(eb, b)) if ea == eb => a.cmp(b),
        // Two enum types compare by ordinal: an ordinal converted into an enum that lacks it equals the
        // source (corpus:"PX Enum Probe"/EnumToEnum_TargetAllowsAssignment_Ordinals, both enums with
        // AssignmentCompatibility; other pairs are an assumption, docs/probes-needed.md).
        (V::Enum(_, a), V::Enum(_, b)) => a.cmp(b),
        (V::DateFormula(a), V::DateFormula(b)) => crate::datefns::formula_text(a).cmp(&crate::datefns::formula_text(b)),
        // SessionSettings compare by value (session-system/TestSessionSettings.al:513-545).
        (
            V::Library(crate::library_kind::LibraryKind::SessionSettings, a),
            V::Library(crate::library_kind::LibraryKind::SessionSettings, b),
        ) => {
            use crate::value::LibraryValue as L;
            let state = |l: &L| match l {
                L::SessionSettings(s) => s.clone(),
                _ => Default::default(),
            };
            let (a, b) = (state(&a.borrow()), state(&b.borrow()));
            if a == b { Ordering::Equal } else { Ordering::Less }
        }
        (V::Library(_, a), V::Library(_, b)) => {
            use crate::value::LibraryValue as L;
            match (&*a.borrow(), &*b.borrow()) {
                (L::Version(a), L::Version(b)) => a.cmp(b),
                (L::Empty, L::Empty) => Ordering::Equal,
                (L::Empty, L::RecordId { .. }) => Ordering::Less,
                (L::RecordId { .. }, L::Empty) => Ordering::Greater,
                (
                    L::RecordId {
                        table_no: ta, key: ka, ..
                    },
                    L::RecordId {
                        table_no: tb, key: kb, ..
                    },
                ) => {
                    let mut o = ta.cmp(tb);
                    for (x, y) in ka.iter().zip(kb) {
                        if o != Ordering::Equal {
                            break;
                        }
                        o = compare(x, y)?;
                    }
                    o.then(ka.len().cmp(&kb.len()))
                }
                _ => return unsupported(format!("comparison of {} and {r}", l.describe(), r = r.describe())),
            }
        }
        _ => return unsupported(format!("comparison of {} and {r}", l.describe(), r = r.describe())),
    })
}

/// The Guid a text stands for when it is compared with a Guid, in either order (corpus:"LT CX Scalars"/Guid_ComparedWithText,
/// Guid_ComparedWithText: the braced form, the form without braces and lower case digits compare as that Guid). A text that
/// is no Guid raises InvalidGuidFormat: pinned for the empty text, `garbage` (corpus:"LT CX Scalars"/Guid_ComparedWithText) and `abc` (corpus:"LT CX Scalars"/Guid_ComparedWithLiterals,
/// Guid_ComparedWithLiterals), so it is raised for a text with fewer than 32 hex digits, which no form of a Guid has. The
/// other forms (32 digits, parentheses, blanks around) are not pinned for a comparison and are refused.
fn guid_of_text(t: &str) -> Result<[u8; 16], Signal> {
    if t.bytes().filter(u8::is_ascii_hexdigit).count() < 32 {
        // GetLastErrorText(true) of `Guid = Text` only: `equal_operator`.
        return crate::native::invalid_guid_format();
    }
    let inner = t.strip_prefix('{').and_then(|i| i.strip_suffix('}')).unwrap_or(t);
    if inner.len() == 36 {
        if let Some(Value::Guid(g)) = crate::evaluate::read_text(&crate::value::RtType::Guid, inner) {
            return Ok(g);
        }
    }
    unsupported(format!(
        "a Guid compared with the text `{t}` (only the braced and the plain 36 character forms are pinned)"
    ))
}

/// Whether two primary keys are the same value for value. Two values that [`compare`] cannot order (an unknown column, a
/// text holding a marker, two kinds that do not compare) refuse: such keys are neither the same nor different, and counting
/// them as different hid the refusal (al-runner issue 7644). A comparison that raises an AL error refuses too: no key
/// comparison of the runtime's own raises one in BC.
pub fn compare_keys(a: &[Value], b: &[Value]) -> Result<bool, Signal> {
    if a.len() != b.len() {
        return Ok(false);
    }
    for (x, y) in a.iter().zip(b) {
        match compare(x, y) {
            Ok(Ordering::Equal) => {}
            Ok(_) => return Ok(false),
            Err(e @ Signal::Unsupported(_)) => return Err(e),
            Err(_) => {
                return unsupported(format!(
                    "a comparison of the key values {} and {} (not pinned)",
                    x.describe(),
                    y.describe()
                ));
            }
        }
    }
    Ok(true)
}

/// Why the order of a key cannot place `v`, when it cannot (al-runner issue 7644). The store orders its rows with
/// [`compare_key_value`] and counts a comparison that fails as equal, so it takes only values whose comparison with any other
/// value of the same field answers: the scalar kinds a key field holds, a text without a marker and a RecordId of such values.
/// Anything else (a text holding a marker, an unknown column, any other kind) is refused where it would enter a key.
#[inline]
pub fn key_orderable(v: &Value) -> Result<(), String> {
    use Value as V;
    match v {
        V::Integer(_)
        | V::BigInteger(_)
        | V::Decimal(_)
        | V::Boolean(_)
        | V::Date(..)
        | V::Time(_)
        | V::DateTime(_)
        | V::Duration(_)
        | V::Guid(_)
        | V::DateFormula(_)
        | V::Option(..)
        | V::Enum(..) => Ok(()),
        V::Text(t) | V::Code(t) if !t.has_marker() => Ok(()),
        _ => key_orderable_rest(v),
    }
}

/// [`key_orderable`] for the values that are not plainly a scalar: kept out of line, a store write checks every key field.
#[cold]
fn key_orderable_rest(v: &Value) -> Result<(), String> {
    match v {
        Value::Unknown(why) => Err(why.to_string()),
        Value::Library(_, l) => match &*l.borrow() {
            LibraryValue::Empty => Ok(()),
            LibraryValue::RecordId { key, .. } => key.iter().try_for_each(key_orderable),
            _ => Err(format!("{} in a key (its order is not pinned)", v.describe())),
        },
        _ => Err(format!("{} in a key (its order is not pinned)", v.describe())),
    }
}

pub fn truthy(v: &Value) -> Result<bool, Signal> {
    match v {
        Value::Boolean(b) => Ok(*b),
        other => unsupported(format!("{} used as a condition", other.describe())),
    }
}

#[cfg(test)]
mod tests;
