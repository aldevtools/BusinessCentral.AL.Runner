//! A Variant given to `FieldRef.Validate` or `FieldRef.Value :=` of a field that is no Text or Code field (those are
//! `fieldref_value_text`): an Integer, Decimal, BigInteger, Boolean, Option, Enum, Guid, Duration, Date, Time or DateTime field.
//!
//! Pinned by recordref-fieldref/fieldref/Y67FieldRefValidateVariant.al:288-1180 (writer Y67, real BC 27.5, 28.5 and
//! 29.0; Validate and the assignment give the same value or error, Validate runs OnValidate once and the assignment does not):
//! a Variant holding 42, -3, 2.5, 5000000000, true, 20260115D, 120000T, a DateTime, '42', 'abc', 'C1', '', an Option, an Enum, a
//! Guid or a Duration of 1500 into each field type. A value converts where BC converts it (a Date, Time and DateTime as the
//! numbers `conv::variant_scalars` gives, true as 1); where it does not, from BC 28 the Variant's Format text is evaluated into
//! the field's type and its Evaluate error raises, before BC 28 a conversion error of the .NET types. `None`: a value the probe
//! does not pin, converted as before.
//!
//! An Integer of 0, 1 or 31 on a Date field, in the record states a cell measured, is [`integer_into_date_field`] (corpus PRs
//! 1979 and 1629, issue 9264), next to [`never_temporal`], which answers every number above 31.

use crate::format::FormatCtx;
use crate::native::{AlError, Signal};
use crate::value::{RtType, Value};
use rust_decimal::Decimal;

/// What a cell gives: `None` for one this module does not pin.
type Cell = Option<Result<Value, Signal>>;

const MS_PER_DAY: i64 = 86_400_000;
const NS: &str = "Microsoft.Dynamics.Nav.Runtime.";

fn err(message: String, code: &str) -> Option<Result<Value, Signal>> {
    Some(Err(error(message, code)))
}

fn error(message: String, code: &str) -> Signal {
    Signal::Error(Box::new(AlError {
        message,
        code: code.into(),
        ..Default::default()
    }))
}

/// The Evaluate error of a text that is no Date (corpus:"LT Y67 FV Tests"/Validate_Into_D_A#'biginteger' `biginteger`; fieldref-value-convert in
/// `fieldref_value_temporal::fieldref_value_into_temporal`).
pub(crate) fn date_settings_error(f: &str) -> String {
    format!(
        "The format of the Date '{f}' does not match your device's date settings.\\\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format 'yyyy-mm-dd'."
    )
}

/// The target types this module answers for, with the name an Evaluate error and a `Nav<Type>` text give them.
fn target_names(t: &RtType) -> Option<(&'static str, &'static str)> {
    Some(match t {
        RtType::Integer => ("Integer", "Integer"),
        RtType::Decimal => ("Decimal", "Decimal"),
        RtType::BigInteger => ("BigInteger", "BigInteger"),
        RtType::Boolean => ("Boolean", "Boolean"),
        RtType::Option(_) | RtType::Enum(_) => ("Option", "Option"),
        RtType::Duration => ("Duration", "Duration"),
        RtType::Guid => ("GUID", "Guid"),
        RtType::Date => ("Date", "Date"),
        RtType::Time => ("Time", "Time"),
        RtType::DateTime => ("DateTime", "DateTime"),
        _ => return None,
    })
}

/// The `Nav<Type>` of a source value in the BC 27 conversion errors (an Enum is a NavOption there).
pub fn nav_of(v: &Value) -> Option<&'static str> {
    Some(match v {
        Value::Integer(_) => "NavInteger",
        Value::Decimal(_) => "NavDecimal",
        Value::BigInteger(_) => "NavBigInteger",
        Value::Boolean(_) => "NavBoolean",
        Value::Text(_) => "NavText",
        Value::Code(_) => "NavCode",
        Value::Option(..) | Value::Enum(..) => "NavOption",
        Value::Guid(_) => "NavGuid",
        Value::Duration(_) => "NavDuration",
        _ => return None,
    })
}

/// The error of the text `s`, which is no number, put into a field of type `t` (Integer, BigInteger, Decimal, Boolean, Option,
/// Duration): from BC 28 (`from28`) its Evaluate error, code Evaluate:Format; before, `The type Nav<Type> is unknown.`, code
/// NotSupportedType (corpus:"LT Y67 FV Tests" `text abc`; also al-vm `setrange_convert`). `None` for another type.
pub fn text_evaluate_error(s: &str, t: &RtType, from28: bool) -> Option<Signal> {
    if matches!(t, RtType::Date | RtType::Time | RtType::DateTime | RtType::Guid) {
        return None;
    }
    let (eval_name, nav_name) = target_names(t)?;
    Some(if from28 {
        error(
            format!("The value \"{s}\" can't be evaluated into type {eval_name}."),
            "Evaluate:Format",
        )
    } else {
        error(format!("The type Nav{nav_name} is unknown."), "NotSupportedType")
    })
}

/// The error of a value of the .NET type `nav` (`NavInteger`, ...) whose text is `text`, put into a Date, Time or DateTime
/// `t`: from BC 28 (`from28`) the Evaluate error of the text, code Evaluate:Conversion; before, `Unable to convert from
/// Microsoft.Dynamics.Nav.Runtime.<nav> to System.DateTime.`, code Conversion, for all three types
/// (`fieldref_value_temporal::fieldref_value_into_temporal`, [`integer_into_date_field`], al-vm `setrange_convert`).
pub fn temporal_value_error(nav: &str, text: &str, t: &RtType, from28: bool) -> Signal {
    if !from28 {
        return error(
            format!("Unable to convert from {NS}{nav} to System.DateTime."),
            "Conversion",
        );
    }
    let message = match t {
        RtType::Date => date_settings_error(text),
        RtType::Time => format!("The value \"{text}\" can't be evaluated into type Time."),
        _ => format!("The value \"{text}\" can't be evaluated into type DateTime."),
    };
    error(message, "Evaluate:Conversion")
}

/// The error of a Variant holding a value that is no Guid, `text` its Format text, put into a Guid field: from BC 28
/// (`from28`) the Evaluate error, code Evaluate:Argument; before, the conversion error of a NavVariant, code Argument
/// (corpus:"LT Y67 FV Tests" Validate_Into_G_B; al-vm `setrange_convert`).
pub fn variant_guid_error(text: &str, from28: bool) -> Signal {
    if from28 {
        error(
            format!("The value \"{text}\" can't be evaluated into type GUID."),
            "Evaluate:Argument",
        )
    } else {
        error(
            "Invalid Conversion. Source: NavVariant, Destination: NavGuid.".into(),
            "Argument",
        )
    }
}

/// A number into a number target: an Integer beyond its range raises the overflow (`biginteger` into Integer, Boolean, Option and
/// Enum fields); a Boolean takes any number but 0 as true (0 is not pinned).
fn number_into(n: i64, t: &RtType) -> Option<Result<Value, Signal>> {
    let small = || i32::try_from(n).ok();
    let overflow = || err("Arithmetic operation resulted in an overflow.".into(), "AL:Overflow");
    Some(Ok(match t {
        RtType::Integer => Value::Integer(match small() {
            Some(i) => i,
            None => return overflow(),
        }),
        RtType::Option(m) => match small() {
            Some(i) => Value::Option(i, m.clone()),
            None => return overflow(),
        },
        RtType::Enum(id) => match small() {
            Some(i) => Value::Enum(*id, i),
            None => return overflow(),
        },
        RtType::Boolean if small().is_none() => return overflow(),
        RtType::Boolean if n != 0 => Value::Boolean(true),
        RtType::Decimal => Value::Decimal(Decimal::from(n)),
        RtType::BigInteger => Value::BigInteger(n),
        RtType::Duration => Value::Duration(n),
        _ => return None,
    }))
}

/// The number a value stands for in a number field, `None` for a value that is no number there.
fn number_of(v: &Value) -> Option<i64> {
    Some(match v {
        Value::Integer(n) | Value::Option(n, _) | Value::Enum(_, n) => i64::from(*n),
        Value::BigInteger(n) | Value::Duration(n) => *n,
        Value::Boolean(true) => 1,
        Value::Decimal(d) if d.fract().is_zero() => i64::try_from(*d).ok()?,
        Value::Date(n, false) if *n > 0 => 2 * i64::from(*n) + 731,
        Value::Time(x) if *x > 0 => *x,
        Value::Text(s) | Value::Code(s) if !s.is_empty() && s.bytes().all(|b| b.is_ascii_digit()) => s.parse().ok()?,
        _ => return None,
    })
}

/// A text that is no number: empty, or letters and digits with a letter (`abc`, `C1`, ``).
fn no_number(s: &str) -> bool {
    s.is_empty() || (s.bytes().all(|b| b.is_ascii_alphanumeric()) && s.bytes().any(|b| b.is_ascii_alphabetic()))
}

/// Whether the Format text of `v` cannot be a date, a time or a datetime, so that BC's Evaluate of it fails: a text with a
/// letter or empty, a Guid, a Boolean, a Duration, a caption, a negative or fractional number or one above 31. An Integer of
/// 0 to 31 is not on it: [`integer_into_date_field`] answers the 0, 1 and 31 corpus PRs 1979 and 1629 measured on a Date field.
fn never_temporal(v: &Value) -> bool {
    match v {
        Value::Text(s) | Value::Code(s) => {
            no_number(s) || (s.bytes().all(|b| b.is_ascii_digit()) && s.parse::<i64>().is_ok_and(|n| n > 31))
        }
        Value::Integer(n) => !(0..=31).contains(n),
        Value::BigInteger(n) => !(0..=31).contains(n),
        Value::Decimal(d) => !d.fract().is_zero() || *d < Decimal::ZERO || *d > Decimal::from(31),
        Value::Boolean(_) | Value::Guid(_) | Value::Duration(_) => true,
        // An Option or Enum is its caption, which the probe's members spell with letters.
        Value::Option(..) | Value::Enum(..) => true,
        _ => false,
    }
}

/// How lowering saw an argument it picks an id for by its written type (al-sema `lower/call.rs`); the registry entry of that id
/// holds it while the call runs (`Ctx::written_arg`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum WrittenArg {
    /// `FieldRef.Value(X)` or `FieldRef.Value := X`, `X` a local variable or by-value parameter of static type Integer
    /// (`FieldRef.ValueInteger#1`).
    FieldRefValueInteger,
    /// The same, `X` of static type Variant (`FieldRef.ValueVariant#1`).
    FieldRefValueVariant,
}

/// The record state a `FieldRef.Value` write goes into, as al-vm `fieldref_reach` names it: only the states a cell measured.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum MeasuredReach {
    /// A RecordRef that `RecordRef.Open(Table)` built, nothing done since but `RecordRef.Field`: the cells of corpus PR 1629
    /// (FvcTemporalIntoNumberPlaces.al:707-723 `CellsInt`, :800-815 `CellsVar`) and the `control` state of corpus PR 1979
    /// (FvcIntegerIntoDateRecordStates.al:70-71).
    Opened,
    /// One of the other eight record states of corpus PR 1979 (FvcIntegerIntoDateRecordStates.al:72-115).
    RecordState1979,
    /// A RecordRef that `RecordRef.Open(Table)` built, nothing done since but `RecordRef.Field`, the write the one statement
    /// of an `asserterror` in the `[Test]` method that opened it: the cells of corpus PR 1984
    /// (recordref-fieldref/fieldref-value-convert/FvcIntegerIntoDateAssertError.al:42-66).
    AssertErrorOpened,
}

/// How a `FieldRef.Value` write reached the field: the facts [`integer_into_date_field`] reads.
#[derive(Debug, Clone, Copy)]
pub struct FieldWrite {
    /// What lowering saw of the value (`None`: a value of another static type, or a write no AL call wrote).
    pub written: Option<WrittenArg>,
    /// The field's class is Normal.
    pub normal_field: bool,
    /// The measured record state the write goes into (`None`: any other).
    pub reach: Option<MeasuredReach>,
}

/// `FieldRef.Value(X)` and `FieldRef.Value := X` on a Normal (`w.normal_field`, the probes' field class) Date field `t`, from BC
/// 28 (`from28`, the gate FieldRefTextNumberEvaluateErrorFrom28), on a supported major (`supported_major`), in the en-US
/// session: the date-format error of the value's text, code Evaluate:Conversion; the caller leaves the field unchanged. The
/// measured cells, each by equality (issue 9264, assumption `fieldref-value-integer-into-date`):
/// - the Integer 1 written as an Integer, in each of the nine record states of corpus PR 1979 (open, not yet pinned),
///   recordref-fieldref/fieldref-value-convert/FvcIntegerIntoDateRecordStates.al:152-374 (`w.reach` any measured state);
/// - the Integers 0, 1 and 31 written as an Integer or in a Variant, on a RecordRef `RecordRef.Open` built (`w.reach`
///   [`MeasuredReach::Opened`]): corpus PR 1629 (merged at 778b8fc1, not yet pinned), FvcTemporalIntoNumberPlaces.al:832-856
///   DateField_TypedInteger, :860-884 DateField_TypedInteger3132, :888-915 DateField_VariantInteger and :919-938
///   DateField_VariantInteger31, the `_value` and `_assign` cells;
/// - the Integers 0, 1 and 31 written as an Integer or in a Variant, by `Value(X)` and `:= X`, as the one statement of an
///   `asserterror` on a RecordRef `RecordRef.Open` built (`w.reach` [`MeasuredReach::AssertErrorOpened`]): corpus PR 1984
///   (open, not yet pinned), FvcIntegerIntoDateAssertError.al:68-92 TypedInteger_Value, :135-159 TypedInteger_Assign,
///   :202-226 VariantInteger_Value and :269-293 VariantInteger_Assign.
///
/// `None` for every other value, written type, record state, field type or class, major or session: the caller converts as
/// before. BC 27's conversion error (the `#else` readings of the same lines) is main's answer in [`temporal_into`].
pub fn integer_into_date_field(
    v: &Value,
    t: &RtType,
    w: FieldWrite,
    from28: bool,
    supported_major: bool,
    ctx: &dyn crate::format::FormatCtx,
) -> Option<Signal> {
    let (Value::Integer(n), RtType::Date) = (v, t) else {
        return None;
    };
    let cell = matches!(
        (*n, w.written, w.reach),
        (1, Some(WrittenArg::FieldRefValueInteger), Some(_))
            | (
                0 | 1 | 31,
                Some(WrittenArg::FieldRefValueInteger | WrittenArg::FieldRefValueVariant),
                Some(MeasuredReach::Opened | MeasuredReach::AssertErrorOpened),
            )
    );
    let measured = (
        cell,
        w.normal_field,
        from28,
        supported_major,
        crate::format::en_us_session(ctx),
    ) == (true, true, true, true, true);
    measured.then(|| {
        crate::assumptions::assume(crate::assumptions::Assumption::FieldRefValueIntegerIntoDate);
        temporal_value_error("NavInteger", &n.to_string(), t, from28)
    })
}

/// The conversion of `v` into a field of type `t`. `from28`: the target is BC 28 or later (the gate FieldRefTextNumberEvaluateErrorFrom28,
/// al-vm `fieldref_validate.rs`).
pub fn variant_into_field(v: &Value, t: &RtType, from28: bool, ctx: &dyn FormatCtx) -> Option<Result<Value, Signal>> {
    let (eval_name, _) = target_names(t)?;
    let text = || crate::format::try_format(v, 0, 0, ctx).ok();
    let evaluate_error = |kind: &str| -> Option<Result<Value, Signal>> {
        let f = text()?;
        if matches!(t, RtType::Date) {
            return err(date_settings_error(&f), "Evaluate:Conversion");
        }
        err(
            format!("The value \"{f}\" can't be evaluated into type {eval_name}."),
            kind,
        )
    };
    let unable = |from: &str, to: &str| err(format!("Unable to convert from {NS}{from} to {to}."), "Conversion");
    match t {
        RtType::Guid => match v {
            Value::Guid(_) => None,
            _ if from28 => Some(Err(variant_guid_error(&text()?, true))),
            _ => Some(Err(variant_guid_error("", false))),
        },
        RtType::Date | RtType::Time | RtType::DateTime => temporal_into(v, t, from28, &evaluate_error, &unable),
        _ => match v {
            // A Decimal that is no whole number (`decimal 2.5`).
            Value::Decimal(d) if !d.fract().is_zero() => {
                let to = if matches!(t, RtType::BigInteger | RtType::Duration) {
                    "System.Int64"
                } else if matches!(t, RtType::Decimal) {
                    return None;
                } else {
                    "System.Int32"
                };
                err(
                    format!("Overflow under conversion of {NS}Decimal18 value {d} to {to}."),
                    "ConversionCast",
                )
            }
            // A DateTime is a number in a Decimal, BigInteger and Duration field only.
            Value::DateTime(x) if *x > 0 => match t {
                RtType::Decimal | RtType::BigInteger | RtType::Duration => number_into(*x + 366 * MS_PER_DAY, t),
                _ if from28 => evaluate_error("Evaluate:Conversion"),
                _ => unable("NavDateTime", "System.Int32"),
            },
            Value::Guid(_) if from28 => evaluate_error("Evaluate:Conversion"),
            Value::Guid(_) => unable("NavGuid", "System.Int32"),
            Value::Text(s) | Value::Code(s) if no_number(s.as_str()) => {
                Some(Err(text_evaluate_error(s.as_str(), t, from28)?))
            }
            // A Date, Time or true into a Boolean field is true.
            Value::Date(n, false) | Value::Enum(_, n) | Value::Option(n, _)
                if matches!(t, RtType::Boolean) && *n != 0 =>
            {
                Some(Ok(Value::Boolean(true)))
            }
            Value::Time(x) if matches!(t, RtType::Boolean) && *x > 0 => Some(Ok(Value::Boolean(true))),
            v => number_into(number_of(v)?, t),
        },
    }
}

/// Into a Date, Time or DateTime field.
fn temporal_into(
    v: &Value,
    t: &RtType,
    from28: bool,
    evaluate_error: &dyn Fn(&str) -> Cell,
    unable: &dyn Fn(&str, &str) -> Cell,
) -> Option<Result<Value, Signal>> {
    match (v, t) {
        (Value::Date(n, false), RtType::DateTime) if *n > 0 => {
            Some(Ok(Value::DateTime((i64::from(*n) - 1) * MS_PER_DAY + 1)))
        }
        // A Time into a DateTime is that time on 0001-01-02 (`time 120000T` 0001-01-02T12:00:00Z).
        (Value::Time(x), RtType::DateTime) if *x > 0 => Some(Ok(Value::DateTime(*x + MS_PER_DAY))),
        (Value::Time(x), RtType::Date) if *x > 0 => err("The date is not valid.".into(), "DateInvalid"),
        (Value::DateTime(x), RtType::Date) if *x > 0 => err("The date is not valid.".into(), "DateInvalid"),
        (Value::Date(n, false), RtType::Time) if *n > 0 => err("The time is not valid.".into(), "InvalidTime"),
        (Value::DateTime(x), RtType::Time) if *x > 0 => err("The time is not valid.".into(), "InvalidTime"),
        (Value::Date(..) | Value::Time(_) | Value::DateTime(_), _) => None,
        (v, _) if from28 && never_temporal(v) => evaluate_error("Evaluate:Conversion"),
        (v, _) if from28 => {
            let _ = v;
            None
        }
        // Before BC 28 every value of another kind raises the conversion error.
        (v, _) => unable(nav_of(v)?, "System.DateTime"),
    }
}
