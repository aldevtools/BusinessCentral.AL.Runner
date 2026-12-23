//! The difference of two Dates or two DateTimes where a side is undefined or a closing date (`ops::arith` takes the others).
//!
//! the difference of two Dates or DateTimes with an undefined side or a closing date, for
//! `ops::arith`.

use crate::install_clock::{Kind, note_difference};
use crate::native::{Signal, closing_date_operation, date_invalid};
use crate::value::Value;

/// 0D - 0D is 0 (corpus:"LT Y65 Undefined Arith" Y65_UndefinedDate_Arithmetic); one undefined side or too wide a difference raises DateInvalid.
pub(crate) fn undefined_date_difference(a: i32, b: i32) -> Result<Value, Signal> {
    if a == 0 && b == 0 {
        return Ok(Value::Integer(0));
    }
    date_invalid()
}

/// `a - b` of two defined Times, in milliseconds.
pub(crate) fn time_difference(a: i64, b: i64) -> Value {
    note_difference(Kind::Time, a, b);
    Value::Integer((a - b) as i32)
}

/// DateTime - DateTime is a Duration in milliseconds (corpus:"Test DateTime Contracts"/Duration_OneDayIs86400000Milliseconds, corpus:"Test DateTime Contracts"/DateTime_Plus_Duration_AdvancesTime, corpus:"Test DateTime Contracts"/DateTime_Minus_DateTime_GivesDuration). 0DT - 0DT is a 0 Duration;
/// one undefined side raises DateInvalid (corpus:"LT Y62 Undefined Date": DateTimeSub_BothUndefined,
/// DateTimeSub_OneUndefined_AndDefinedPair, corpus:"LT Y62 Undefined Date"/DateTimeSub_BothUndefined, corpus:"LT Y62 Undefined Date"/DateTimeSub_OneUndefined_AndDefinedPair).
pub(crate) fn datetime_difference(a: i64, b: i64) -> Result<Value, Signal> {
    note_difference(Kind::DateTime, a, b);
    if a > 0 && b > 0 {
        return Ok(Value::Duration(a - b));
    }
    if a == 0 && b == 0 {
        return Ok(Value::Duration(0));
    }
    date_invalid()
}

/// A subtraction of Dates with a closing date on either side. Only the closing date of a defined day minus the plain date of the
/// same day, under GlobalLanguage 1033, runs: it raises ClosingDateOperation (localization/global-language/
/// corpus:"LT GL Closing Date"/TryOp, corpus:"LT GL Closing Date"/ClosingDate_Arithmetic). Every other day, side, undefined date and language is refused (`D - CD` and
/// `CD - CD` are pinned at corpus:"LT GL Closing Date"/ClosingDate_Arithmetic but not answered here).
pub(crate) fn closing_date_minus((a, a_closing): (i32, bool), (b, b_closing): (i32, bool)) -> Result<Value, Signal> {
    if a_closing && !b_closing && a > 0 && a == b && crate::filter::filter_language() == 1033 {
        return closing_date_operation();
    }
    Err(Signal::unsupported(
        "a subtraction of Dates with a closing date other than the closing date of a day minus that day under 1033 (not measured)",
    ))
}
