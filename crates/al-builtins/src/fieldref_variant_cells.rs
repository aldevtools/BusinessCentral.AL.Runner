//! The errors of a value of another type given to a field through a FieldRef, and how lowering saw the value it gives
//! ([`WrittenArg`]). The conversion itself is `fieldref_convert`.

use crate::format::FormatCtx;
use crate::native::{AlError, Signal};
use crate::value::{RtType, Value};

const NS: &str = "Microsoft.Dynamics.Nav.Runtime.";

fn error(message: String, code: &str) -> Signal {
    Signal::Error(Box::new(AlError {
        message,
        code: code.into(),
        ..Default::default()
    }))
}

/// The Evaluate error of a text that is no Date (corpus:"LT Y67 FV Tests"/Validate_Into_D_A#'biginteger' `biginteger`;
/// fieldref-value-convert in `fieldref_value_temporal::fieldref_value_into_temporal`).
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
        Value::Char(_) => "NavChar",
        Value::Byte(_) => "NavByte",
        Value::Date(..) => "NavDate",
        Value::Time(_) => "NavTime",
        Value::DateTime(_) => "NavDateTime",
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
/// (`fieldref_value_temporal::fieldref_value_into_temporal`, al-vm `setrange_convert`).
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

/// `FieldRef.Validate`, `FieldRef.Value :=` and `Record.Validate` with a Variant of a Text or Code that
/// `fieldref_convert::unmeasured_write` leaves open, into a Date, Time or DateTime field: no clock or date is read, the error is
/// [`temporal_value_error`]'s for the BC version (corpus-pr3118:"CTX Clock Route Tests", RecordCells; assumption
/// fieldref-text-into-temporal).
/// `None` outside an en-US session.
pub fn text_into_temporal_field(
    v: &Value,
    t: &RtType,
    from28: bool,
    ctx: &dyn FormatCtx,
) -> Option<Result<Value, Signal>> {
    let (Value::Text(s) | Value::Code(s), RtType::Date | RtType::Time | RtType::DateTime) = (v, t) else {
        return None;
    };
    if !crate::format::en_us_session(ctx) {
        return None;
    }
    crate::assumptions::assume(crate::assumptions::Assumption::FieldRefTextIntoTemporal);
    let nav = if matches!(v, Value::Code(_)) {
        "NavCode"
    } else {
        "NavText"
    };
    Some(Err(temporal_value_error(nav, s.as_str(), t, from28)))
}

/// The error of a value of the .NET type `nav` (`NavVariant` for one written as a Variant) that is no Guid, `text` its Format
/// text, put into a Guid field: from BC 28 (`from28`) the Evaluate error, code Evaluate:Argument; before, the conversion error
/// naming `nav`, code Argument (corpus:"LT Y67 FV Tests" Validate_Into_G_B; al-vm `setrange_convert`,
/// [`typed_boolean_into_field`]).
pub fn guid_value_error(nav: &str, text: &str, from28: bool) -> Signal {
    if from28 {
        error(
            format!("The value \"{text}\" can't be evaluated into type GUID."),
            "Evaluate:Argument",
        )
    } else {
        error(
            format!("Invalid Conversion. Source: {nav}, Destination: NavGuid."),
            "Argument",
        )
    }
}

/// How lowering saw an argument it picks an id for by its written type (al-sema `lower/call.rs`); the registry entry of that id
/// holds it while the call runs (`Ctx::set_written_arg`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum WrittenArg {
    /// `FieldRef.Value(X)`, `FieldRef.Value := X` or `FieldRef.Validate(X)`, `X` a local variable or by-value parameter of
    /// static type Boolean (`FieldRef.ValueBoolean#1`, `FieldRef.ValidateBoolean#1`); `FieldRef.SetRange(X)` or
    /// `FieldRef.SetFilter(Text, X)` of the same or of a literal (`FieldRef.SetRangeBoolean#1`, `FieldRef.SetFilterBoolean#1`).
    FieldRefBoolean,
    /// `FieldRef.Value` or `FieldRef.Validate` of a value of static type Text, Code or Label.
    FieldRefText,
    /// The same of a value of static type Variant that is no `FieldRef.Value()` call.
    FieldRefVariant,
    /// The same of a `FieldRef.Value()` call.
    FieldRefFieldValue,
    /// `Record.Validate(Field, V)`, `V` a Variant (`Record.ValidateVariant#1`).
    RecordVariant,
}

/// A Boolean written as such (not in a Variant) into a field of type `t`, in an en-US session: its ordinal in an Integer,
/// BigInteger, Decimal or Option field, the error of the text `Yes` or `No` in a Date or Guid field, before BC 28 (`from28`)
/// that of a NavBoolean. `None` for every other type. Pinned for false by corpus:"LT FRC Bool Date Tests"/BoolFalse_Big,
/// corpus:"LT FRC Bool Date Tests"/BoolFalse_Int, corpus:"LT FRC Bool Date Tests"/BoolFalse_Dec,
/// corpus:"LT FRC Bool Date Tests"/BoolFalse_Opt, corpus:"LT FRC Bool Date Tests"/BoolFalse_D and
/// corpus:"LT FRC Bool Date Tests"/BoolFalse_G, for true by corpus:"LT FRC More Tests"/BoolTrue_Big,
/// corpus:"LT FRC More Tests"/BoolTrue_Int, corpus:"LT FRC More Tests"/BoolTrue_Dec, corpus:"LT FRC More Tests"/BoolTrue_Opt,
/// corpus:"LT FRC More Tests"/BoolTrue_D and corpus:"LT FRC More Tests"/BoolTrue_G. The callers gate on the measured call
/// and field: al-vm `setrange_convert` (`SetRange`, `SetFilter`) and `fieldref_value_into` (`Value`, `Validate`).
pub fn typed_boolean_into_field(b: bool, t: &RtType, from28: bool) -> Option<Result<Value, Signal>> {
    let text = if b { "Yes" } else { "No" };
    match t {
        RtType::Integer | RtType::BigInteger | RtType::Decimal | RtType::Option(_) => {
            crate::fieldref_convert::whole_into(i64::from(b), t).map(Ok)
        }
        RtType::Date => Some(Err(temporal_value_error("NavBoolean", text, t, from28))),
        RtType::Guid => Some(Err(guid_value_error("NavBoolean", text, from28))),
        _ => None,
    }
}
