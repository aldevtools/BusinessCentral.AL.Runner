//! What a length does in `Format`: after the type rules of `format.rs` (`rest`, by type, standard
//! format, sign and fit), under a format string (`with_format_string`, and `lone_standard_format` for
//! a string that is one `<Standard Format,N>`, both called by `formatstr.rs`), and where no case
//! measures one (`none_measured`: `CurrReport.FormatRegion`, a Decimal field with places, a Record or
//! RecordRef in `native/format_fns.rs`). Every unmeasured tuple refuses (issue 8389), except the
//! cells of an open probe, which run through the `format-length-*` assumption entries.

use super::region::Region;
use super::region_in_force;
use super::{FormatCtx, FormatFail, format_value, pad};
use crate::describe::Describe;
use crate::value::Value;
use std::cmp::Ordering;

/// The text of `v` (`s`) in standard format `standard` with a length no type rule of `format_value` took. A length of 0
/// keeps the text. `language` is the language `Format` runs in (`FormatCtx::language`); a Date under a format region never gets here
/// (`format_in_region` answers it).
pub(super) fn rest(v: &Value, standard: i32, s: String, length: i32, language: i32) -> Result<String, FormatFail> {
    let chars = s.chars().count();
    let fit = fit(chars, length);
    if length == 0 {
        return Ok(s);
    }
    if measured(v, standard, fit, length > 0)
        || measured_length(v, standard, chars, length)
        || date_standard_cell(v, standard, fit, length > 0, language)
    {
        // A Time (`time_cell`) and a DateTime in a negative length can be longer than the length here: cut to it.
        return Ok(fitted(&s, length));
    }
    Err(FormatFail::Unsupported(format!(
        "Format of {} with length {length} in standard format {standard} (not pinned)",
        v.describe()
    )))
}

/// How a text of `chars` characters compares with the length.
fn fit(chars: usize, length: i32) -> Ordering {
    chars.cmp(&(length.unsigned_abs() as usize))
}

/// The pinned shapes, each by its value type, the standard format number, the sign of the length and how the text's length
/// compares with it. An arm serves every length of its tuple: the cited cases measure the length rule at several lengths
/// of it, not at each one.
fn measured(v: &Value, standard: i32, fit: Ordering, positive: bool) -> bool {
    use Ordering::{Equal, Greater, Less};
    match (v, standard, positive, fit) {
        // A shorter number is right-aligned in a positive length: corpus:"Test Format"/Format_WithLength_RightAligns (`Format(42, 5)`),
        // corpus:"LT SyT Format Basic"/Format_Integer (Integer, format 0); corpus:"LT ScT Fmt Decimal Nums"/FormatNumbers_Length (Decimal,
        // formats 0, 1, 2 and 9).
        (Value::Integer(_), 0, true, Less) => true,
        (Value::Decimal(_), 0 | 1 | 2 | 9, true, Less) => true,
        // 0D and 0DT in formats 0 and 9: blanks in a positive length, '' in a negative one (corpus:"FLN Date Lengths"/UndefinedDate_Length,
        // corpus:"FLN Date Lengths"/UndefinedDate_Length_Number, corpus:"FLN Date Lengths"/UndefinedDateTime_Length, corpus:"FLN Date Lengths"/Literal_And_Field_Forms).
        (Value::Date(0, false) | Value::DateTime(0), 0 | 9, _, _) => true,
        // A defined Date, closing or not, in formats 0 and 9, any length of either sign: padded on the left in a longer positive
        // one, kept in a longer negative one, cut to a shorter one (corpus:"FLN Date Lengths"/DefinedDate_Length,
        // corpus:"FLN Date Lengths"/DefinedDate_Length_Number, corpus:"FLN Date Lengths"/ClosingDate_Length,
        // corpus:"FLN Date Lengths"/ClosingDate_Length_Number, corpus:"FLN Date Lengths"/Field_Forms).
        (Value::Date(day, _), 0 | 9, _, _) => *day != 0,
        // A defined Date in formats 1 to 4, a positive length (corpus:"FLN Length Neighbors"/Date_Length_OtherFormats).
        (Value::Date(day, false), 1..=4, true, _) => *day != 0,
        // A defined DateTime in format 0, any length of either sign (corpus:"FLN Date Lengths"/DefinedDateTime_Length).
        (Value::DateTime(stamp), 0, _, _) => *stamp != 0,
        // In format 1: a positive length, or a negative one shorter than the text (corpus:"FLN Length Neighbors"/DateTime_Length_OtherFormats).
        (Value::DateTime(stamp), 1, true, _) | (Value::DateTime(stamp), 1, false, Greater) => *stamp != 0,
        // In format 9, shorter: right-aligned (corpus:"LT DtT Format"/Format_Length_Truncation).
        (Value::DateTime(stamp), 9, true, Less) => *stamp != 0,
        // A Duration as long as the length in format 0, both signs (corpus:"FLN Fmt Strings"/StandardFormat0_EqualLength_DateTypes).
        (Value::Duration(_), 0, _, Equal) => true,
        // A Text as long as a positive length stays (corpus:"LT P146 Format CalcDate"/P146_Format_TextWithPlaceholder, `'<+%1D>'` in 6).
        (Value::Text(_), 0, true, Equal) => true,
        // A negative length longer than the text keeps it, in format 0: corpus:"LT SyT Format Basic"/Format_Integer (Integer), corpus:"LT SyT Format Basic"/Format_Text_Code_Char
        // (Text); corpus:"LT ScT Fmt Decimal Nums"/FormatNumbers_Length (Decimal); corpus:"LT ScT Fmt Bool Char Opt"/Boolean_Default (Boolean), corpus:"LT ScT Fmt Bool Char Opt"/Option_DefaultFormat
        // (Option); corpus:"LT OjT Enum Basics"/Format_Length (Enum).
        (
            Value::Integer(_)
            | Value::Decimal(_)
            | Value::Text(_)
            | Value::Boolean(_)
            | Value::Option(..)
            | Value::Enum(..),
            0,
            false,
            Less,
        ) => true,
        _ => false,
    }
}

/// The pinned shapes where a cited line measures only some lengths, each by its value type, the standard format number and
/// the lengths (or the sign of the length and how the text compares with it).
fn measured_length(v: &Value, standard: i32, chars: usize, length: i32) -> bool {
    let fit = fit(chars, length);
    match (v, standard, length > 0, fit) {
        // A positive Integer at exact width: 1234567 with either sign of the length
        // (corpus:"FLN Type Lengths"/Integer_Length, corpus:"FLN Fmt Strings"/StandardFormat0_EqualLength_Numbers),
        // 1 in 1, 11 in 2 and -2, 2024 in 4 (corpus:"FLN Length Neighbors"/Integer_Month_Length).
        (Value::Integer(n), 0, _, Ordering::Equal) => {
            // PR 2381, format-evaluate/format-length/FormatLengthTypes.al:944 onwards.
            // Zero, negative values (including the sign) and the remaining widths await the pin.
            if *n <= 0 || !matches!(length, 1 | 2 | -2 | 4 | 7 | -7) {
                crate::assumptions::assume(crate::assumptions::Assumption::FormatLengthIntegerExact);
            }
            true
        }
        // 0D in formats 1 and 2: blanks, measured in 10 only (corpus:"FLN Date Lengths"/UndefinedDate_Length_Number).
        (Value::Date(0, false), 1 | 2, true, _) => length == 10,
        // A Text as long as a negative length stays (corpus:"FLN Type Lengths"/Text_Length).
        (Value::Text(_), 0, false, Ordering::Equal) => true,
        (Value::Time(_), _, _, _) => time_cell(v, standard, chars, length),
        _ => false,
    }
}

/// The cells of corpus PR 2601 (open; format-evaluate/format-length/FormatLengthDateStandard.al, codeunit "FLN Date Std
/// Lengths", assumption `format-length-date-standard`) that no pinned line measures: the kind of Date, the standard formats and
/// whether the length is positive, for a length as long as the text or longer. 0D has no text, so only longer. A shorter
/// length is `format_value`'s cut. A defined Date in formats 1 to 4 with a positive length is pinned: `measured`.
const DATE_STANDARD_CELLS: &[(Temporal, &[i32], &[bool])] = &[
    // :55-:68 (5, 6), :106-:126 (1, 2, 3), :157-:170 (4, 7); a Date field, a literal and StrSubstNo in 6: :390-:409.
    (Temporal::Date, &[1, 2, 3, 4], &[false]),
    (Temporal::Date, &[5, 6, 7], &[true, false]),
    // :229-:242. Formats 4 and 7 of a closing Date have no text the runner knows without a length (:273-:286).
    (Temporal::ClosingDate, &[1, 2], &[true, false]),
    // :327-:350; a blank Date field in 6: :438-:449.
    (Temporal::UndefinedDate, &[3, 4, 5, 6, 7, 8], &[true, false]),
];

/// Whether `Format(v, length, standard)` of a Date, whose text the length does not cut, is a cell of `DATE_STANDARD_CELLS`
/// (`measured` is asked first). The probe runs under language 1033 only. Marks the assumption.
fn date_standard_cell(v: &Value, standard: i32, fit: Ordering, positive: bool, language: i32) -> bool {
    let cell = language == 1033
        && matches!(fit, Ordering::Less | Ordering::Equal)
        && temporal_kind(v).is_some_and(|kind| {
            DATE_STANDARD_CELLS
                .iter()
                .any(|&(k, standards, signs)| k == kind && standards.contains(&standard) && signs.contains(&positive))
        });
    if cell {
        crate::assumptions::assume(crate::assumptions::Assumption::FormatLengthDateStandard);
    }
    cell
}

/// Whether `Format(v, length, standard)` of a defined Time, whose text without a length has `chars` characters, is a measured
/// cell: format 0, a text of 11 characters, cut to 3 and 10, kept in 11, right-aligned in 16, cut to -3, kept in -11 and -16
/// (corpus:"FLN Fmt Strings"/Time_StandardFormat0_Length `Time_StandardFormat0_Length`, by `Format(T, L)`,
/// `Format(T, L, 0)` and `<Standard Format,0>`). Length -10 is measured only under the string: `STRING_LENGTH_CELLS`.
fn time_cell(v: &Value, standard: i32, chars: usize, length: i32) -> bool {
    matches!(v, Value::Time(t) if *t != 0)
        && standard == 0
        && chars == 11
        && matches!(length, 3 | 10 | 11 | 16 | -3 | -11 | -16)
}

/// The format string of `R01` (corpus:"LT SG List Key Moves"/SeedThirty).
const INTEGER_2_FILLER_0: &str = "<Integer,2><Filler Character,0>";
/// The format string of corpus:"LT DtT Format"/TU_Time_Format_CodeNames#'0T <Hours,2>:<Minutes,2>:<Seconds,2>' (`0T <Hours,2>:<Minutes,2>:<Seconds,2>`).
const HOURS_MINUTES_SECONDS: &str = "<Hours,2>:<Minutes,2>:<Seconds,2>";
/// The format string of corpus:"LT DtT Format"/Format_Length_Truncation#'date len 5 custom' (`date len 5 custom`).
const YEAR4_MONTH: &str = "<Year4>-<Month,2>";
/// The format string of corpus:"LT DtT Format"/Y64_SecondDecPeriod_ReporterCode, corpus:"LT DtT Format"/Y64_DateTime_Format_SecondDecPeriod_Undefined.
const SECOND_DEC: &str = "<Second dec.>";
/// The format string of corpus:"FLN Date Lengths"/FormatString_Year4_Length.
const YEAR4_MONTH_DAY: &str = "<Year4>-<Month,2>-<Day,2>";

/// `Format(v, length, template)` of a value that is no number gives, with length 0, `bare`: whether the format string's text may take
/// the length. The pinned shapes, each by its value type, the sign of the length and how the text compares with it, and the
/// string where a cited line measures only one. A template that is one `<Standard Format,N>` code is not this function's:
/// `lone_standard_format`.
pub(crate) fn with_format_string(
    v: &Value,
    length: i32,
    template: &str,
    bare: &str,
    ctx: &dyn FormatCtx,
) -> Result<(), String> {
    use Ordering::{Equal, Greater, Less};
    let chars = bare.chars().count();
    let fit = fit(chars, length);
    let measured = match (v, length > 0, fit) {
        // A defined Date, longer: cut, only under the measured string (corpus:"LT DtT Format"/Format_Length_Truncation#'date len 5 custom', `date len 5 custom`).
        (Value::Date(day, false), true, Greater) => *day != 0 && template == YEAR4_MONTH,
        // The undefined DateTime's empty text in a positive length: blanks, only under the measured string (corpus:"LT DtT Format"/Y64_DateTime_Format_SecondDecPeriod_Undefined).
        (Value::DateTime(0), true, Less) => template == SECOND_DEC,
        // A defined Time, shorter, as long and longer (corpus:"LT DtT Format"/TU_Time_Format_CodeNames, TU_Time_Format_CodeNames;
        // corpus:"LT DtT Format"/Y64_SecondDecPeriod_ReporterCode); a negative length longer than the text keeps it, only under the measured string (corpus:"LT DtT Format"/Y64_SecondDecPeriod_ReporterCode).
        (Value::Time(t), true, Less | Equal | Greater) if *t != 0 => true,
        (Value::Time(t), false, Less) if *t != 0 => template == SECOND_DEC,
        // The undefined Time as long as a positive length, only under the measured string: corpus:"LT DtT Format"/TU_Time_Format_CodeNames (` 0:00:00` in 8).
        (Value::Time(0), true, Equal) => template == HOURS_MINUTES_SECONDS,
        _ => false,
    };
    let culture = temporal_kind(v).is_some() && measured_culture(ctx);
    if length == 0 || measured || (culture && string_length_cell(STRING_LENGTH_CELLS, v, length, template, chars)) {
        return Ok(());
    }
    if culture && string_cell(temporal_kind(v), DATE_STRING_CELLS, template, length > 0, fit) {
        crate::assumptions::assume(crate::assumptions::Assumption::FormatLengthDateString);
        return Ok(());
    }
    if culture && string_length_cell(DATE_STRING_MORE_CELLS, v, length, template, chars) {
        crate::assumptions::assume(crate::assumptions::Assumption::FormatLengthDateStringMore);
        return Ok(());
    }
    Err(format!(
        "Format of {} with length {length} and a format string (not pinned)",
        v.describe()
    ))
}

/// The format strings measured with a length under de-DE and fr-FR (corpus PR 2711, FormatLengthNumberString.al):
/// their text is the one without a region, with the region's two separators.
const REGION_NUMBER_STRINGS: [&str; 4] = [
    "<Integer Thousand>",
    "<Integer Thousand><Decimals>",
    "<Sign><Integer><Decimals>",
    "<Precision,2:2><Standard Format,0>",
];

/// `Format(v, length, template)` of an Integer, a BigInteger or a Decimal whose text without a length is `bare`: that
/// text `fitted` to the length (the one rule of every format string: corpus PR 2711, format-evaluate/format-length/
/// FormatLengthNumberString.al, not yet pinned: assumption format-length-number-string). The cells the pinned corpus
/// measures run unmarked: a Decimal in a positive length (corpus:"LT P86 Format Decimal"/Len_WithFormatString,
/// corpus:"LT FCM Tests"/Format_Prec11Std0CommaComma_Length12_En), `PINNED_NUMBER_STRING_CELLS`, and a lone
/// `<Standard Format,N>` by `lone_standard_format`. Under a region other than en-US only the strings of
/// `REGION_NUMBER_STRINGS` under de-DE and fr-FR are measured; any other call runs only where one of those pins names it,
/// with its unmarked text.
pub(crate) fn number_in_length(
    v: &Value,
    length: i32,
    template: &str,
    bare: &str,
    ctx: &dyn FormatCtx,
) -> Result<String, String> {
    let out = fitted(bare, length);
    let pinned = match lone_standard_format(v, length, template, &out, ctx) {
        Some(gate) => gate.is_ok(),
        None => {
            matches!((v, length > 0), (Value::Decimal(_), true))
                || string_cell(
                    integer_kind(v),
                    PINNED_NUMBER_STRING_CELLS,
                    template,
                    length > 0,
                    fit(bare.chars().count(), length),
                )
        }
    };
    let region = region_in_force(ctx);
    let read = ctx.region_unpinned().is_none();
    let plain = read && matches!(region.as_deref(), None | Some("en-US"));
    let measured = match region.as_deref() {
        Some(name @ ("de-DE" | "fr-FR")) if read && REGION_NUMBER_STRINGS.contains(&template) => {
            Region::parse(name).map(Region::separators)
        }
        _ => None,
    };
    let out = match measured {
        Some((thousands, decimal)) => {
            let text: String = bare
                .chars()
                .map(|c| match c {
                    ',' => thousands,
                    '.' => decimal,
                    c => c,
                })
                .collect();
            fitted(&text, length)
        }
        None if pinned => return Ok(out),
        None if plain => out,
        None => {
            return Err(format!(
                "Format of {} with length {length} and a format string under this format region (not pinned)",
                v.describe()
            ));
        }
    };
    crate::assumptions::assume(crate::assumptions::Assumption::FormatLengthNumberString);
    Ok(out)
}

/// Whether a value is an Integer (`false`) or a BigInteger (`true`), for the cells of `PINNED_NUMBER_STRING_CELLS`.
fn integer_kind(v: &Value) -> Option<bool> {
    match v {
        Value::Integer(_) => Some(false),
        Value::BigInteger(_) => Some(true),
        _ => None,
    }
}

/// The pinned cells of an Integer and a BigInteger under a format string: BigInteger or not, the exact format string, a
/// positive length or not, and how the text without a length compares with it. The line of each cell is in
/// corpus:"FLF Integer" (format-evaluate/format-length/FormatLengthIntegerString.al); an Integer as long as the length is
/// `R01` from `'R' + Format(1, 2, '<Integer,2><Filler Character,0>')` (corpus:"LT SG List Key Moves"/SeedThirty).
const PINNED_NUMBER_STRING_CELLS: &[(bool, &str, bool, Ordering)] = {
    use Ordering::{Equal, Greater, Less};
    &[
        (false, "<Integer>", true, Less),           // :26, :28, :38, :41, :68, :71-72, :77, :169
        (false, "<Integer>", true, Equal),          // :27, :33, :37, :69, :73
        (false, "<Integer>", true, Greater),        // :34, :36, :42, :76
        (false, "<Integer>", false, Less),          // :30-31, :40
        (false, "<Integer>", false, Greater),       // :39
        (false, "<Sign><Integer>", true, Less),     // :79, :81, :84
        (false, "<Sign><Integer>", true, Equal),    // :78, :82
        (false, INTEGER_2_FILLER_0, true, Less),    // :109
        (false, INTEGER_2_FILLER_0, true, Equal),   // SeedThirty
        (false, INTEGER_2_FILLER_0, true, Greater), // :110
        (false, "<Integer,4>", true, Less),         // :111
        (false, "<Integer,4>", true, Greater),      // :112
        (false, "<Integer,5><Filler Character,0>", true, Less), // :115
        (false, "<Integer,5><Filler Character,0>", true, Equal), // :118
        (false, "<Integer,5><Filler Character,0>", true, Greater), // :114, :117
        (false, "N<Integer>", true, Less),          // :139
        (false, "N<Integer>", true, Equal),         // :140
        (false, "No. <Integer> of 9", true, Less),  // :142
        (false, "No. <Integer> of 9", true, Greater), // :143
        (false, "<Integer>.<Integer>", true, Equal), // :144
        (false, "abc", true, Less),                 // :145
        (false, "", true, Less),                    // :146
        (false, "<Integer Thousand>", true, Less),  // :165, :171, :173
        (false, "<Integer Thousand>", true, Equal), // :166
        (false, "<Integer Thousand>", true, Greater), // :167, :174
        (true, "<Integer>", true, Less),            // :193, :199, :205
        (true, "<Integer>", true, Equal),           // :197
        (true, "<Integer>", true, Greater),         // :196, :204
        (true, INTEGER_2_FILLER_0, true, Equal),    // :201
        (true, INTEGER_2_FILLER_0, true, Less),     // :202
        (true, "<Integer Thousand>", true, Greater), // :206
    ]
};

/// `s` cut to its first |length| characters, then padded to a positive `length`.
fn fitted(s: &str, length: i32) -> String {
    pad(s.chars().take(length.unsigned_abs() as usize).collect(), length)
}

/// Whether a result longer than `length` is cut to it, by the value type of `with_format_string`: a Date, a Time and a
/// DateTime (the `DATE_STRING_CELLS` rule), in a positive or a negative one. A negative length cuts a Date, a closing Date and a
/// Time under a lone `<Standard Format,0>` too (corpus:"FLN Length Neighbors"/StandardFormatString_Length_1,
/// corpus:"FLN Length Neighbors"/StandardFormatString_Length_2). Read by `formatstr::format_codes`; the gate decides
/// separately whether the call runs. A number never reaches it with a length: `number_in_length`.
pub(crate) fn cuts_to_length(v: &Value, length: i32) -> bool {
    matches!(v, Value::Date(..) | Value::Time(_) | Value::DateTime(_)) && length != 0
}

/// The kind of a Date, Time or DateTime that the cells of `DATE_STRING_CELLS` name.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Temporal {
    Date,
    ClosingDate,
    UndefinedDate,
    Time,
    UndefinedTime,
    DateTime,
    UndefinedDateTime,
}

fn temporal_kind(v: &Value) -> Option<Temporal> {
    Some(match v {
        Value::Date(0, false) => Temporal::UndefinedDate,
        Value::Date(_, false) => Temporal::Date,
        Value::Date(0, true) => return None,
        Value::Date(_, true) => Temporal::ClosingDate,
        Value::Time(0) => Temporal::UndefinedTime,
        Value::Time(_) => Temporal::Time,
        Value::DateTime(0) => Temporal::UndefinedDateTime,
        Value::DateTime(_) => Temporal::DateTime,
        _ => return None,
    })
}

const DATE_COMPACT: &str = "<Year4><Month,2><Day,2>";
const DATE_DOTS: &str = "<Day,2>.<Month,2>.<Year4>";
const DATE_YEAR2: &str = "<Year><Month,2><Day,2>";
const TIME_COMPACT: &str = "<Hours24,2><Minutes,2><Seconds,2>";
pub(crate) const TIME_HOURS_MINUTES: &str = "<Hours24,2>:<Minutes,2>";
const DATETIME_COMPACT: &str = "<Year4><Month,2><Day,2><Hours24,2><Minutes,2><Seconds,2>";
const DATETIME_SEPARATED: &str = "<Year4>-<Month,2>-<Day,2> <Hours24,2>:<Minutes,2>";

/// The cells of corpus PR 1557 (open; format-evaluate/format-length/FormatLengthDateString.al, assumption
/// `format-length-date-string`): the kind of value, the exact format string, a positive length or not, and how the text without
/// a length compares with it. The probe lines of each cell follow it. A length shorter than the text cuts it (either sign), a
/// longer positive length pads it on the left, a longer negative length keeps it (the cut: `cuts_to_length`). A defined Time
/// in a positive length has no row: the pinned arm of `with_format_string` runs it under any string (Format.al:873, :885). The
/// lengths of `STRING_LENGTH_CELLS` run clean before these rows.
const DATE_STRING_CELLS: &[(Temporal, &str, bool, Ordering)] = {
    use Ordering::{Equal, Greater, Less};
    use Temporal::*;
    &[
        (Date, DATE_COMPACT, true, Equal),                  // :27, :55
        (Date, DATE_COMPACT, true, Greater),                // :29, :56-58
        (Date, DATE_COMPACT, true, Less),                   // :30, :59-61
        (Date, DATE_COMPACT, false, Equal),                 // :31, :62
        (Date, DATE_COMPACT, false, Greater),               // :32, :63-65
        (Date, DATE_COMPACT, false, Less),                  // :33, :66-68
        (ClosingDate, DATE_COMPACT, true, Equal),           // :69
        (ClosingDate, DATE_COMPACT, true, Less),            // :70
        (ClosingDate, DATE_COMPACT, false, Equal),          // :71
        (UndefinedDate, DATE_COMPACT, true, Less),          // :73-75
        (UndefinedDate, DATE_COMPACT, false, Less),         // :76-77
        (Date, DATE_DOTS, true, Equal),                     // :117
        (Date, DATE_DOTS, true, Greater),                   // :118-119
        (Date, DATE_DOTS, true, Less),                      // :120
        (Date, DATE_DOTS, false, Equal),                    // :121
        (Date, DATE_DOTS, false, Greater),                  // :122
        (Date, DATE_DOTS, false, Less),                     // :123
        (Date, DATE_YEAR2, true, Equal),                    // :126
        (Date, DATE_YEAR2, true, Greater),                  // :127
        (Date, DATE_YEAR2, true, Less),                     // :128
        (Date, DATE_YEAR2, false, Equal),                   // :129
        (Date, DATE_YEAR2, false, Greater),                 // :130
        (Date, DATE_YEAR2, false, Less),                    // :131
        (Date, YEAR4_MONTH_DAY, true, Greater),             // :133
        (Date, YEAR4_MONTH_DAY, true, Less),                // :134
        (Date, YEAR4_MONTH_DAY, false, Greater),            // :135-137
        (Date, YEAR4_MONTH_DAY, false, Less),               // :138-139
        (Time, TIME_COMPACT, false, Equal),                 // :181
        (Time, TIME_COMPACT, false, Greater),               // :182
        (Time, TIME_COMPACT, false, Less),                  // :183
        (UndefinedTime, TIME_COMPACT, true, Equal),         // :185
        (UndefinedTime, TIME_COMPACT, true, Greater),       // :186
        (UndefinedTime, TIME_COMPACT, true, Less),          // :187
        (UndefinedTime, TIME_COMPACT, false, Equal),        // :188
        (UndefinedTime, TIME_COMPACT, false, Less),         // :189
        (Time, TIME_HOURS_MINUTES, false, Equal),           // :195
        (Time, TIME_HOURS_MINUTES, false, Greater),         // :196
        (Time, TIME_HOURS_MINUTES, false, Less),            // :197
        (DateTime, DATETIME_COMPACT, true, Equal),          // :234
        (DateTime, DATETIME_COMPACT, true, Greater),        // :235-236
        (DateTime, DATETIME_COMPACT, true, Less),           // :237-238
        (DateTime, DATETIME_COMPACT, false, Equal),         // :239
        (DateTime, DATETIME_COMPACT, false, Greater),       // :240
        (DateTime, DATETIME_COMPACT, false, Less),          // :241
        (UndefinedDateTime, DATETIME_COMPACT, true, Less),  // :243-245
        (UndefinedDateTime, DATETIME_COMPACT, false, Less), // :246-247
        (DateTime, DATETIME_SEPARATED, true, Equal),        // :277
        (DateTime, DATETIME_SEPARATED, true, Greater),      // :278
        (DateTime, DATETIME_SEPARATED, true, Less),         // :279
        (DateTime, DATETIME_SEPARATED, false, Equal),       // :280
        (DateTime, DATETIME_SEPARATED, false, Greater),     // :281
        (DateTime, DATETIME_SEPARATED, false, Less),        // :282
    ]
};

/// Whether a value of `kind` under `template`, by the sign of the length and the fit, is one of `cells` (`INTEGER_STRING_CELLS`
/// with `integer_kind`, `DATE_STRING_CELLS` with `temporal_kind`).
fn string_cell<'a, K: PartialEq>(
    kind: Option<K>,
    cells: &[(K, &'a str, bool, Ordering)],
    template: &'a str,
    positive: bool,
    fit: Ordering,
) -> bool {
    kind.is_some_and(|kind| cells.contains(&(kind, template, positive, fit)))
}

/// The format string of format-evaluate/format-length/FormatLengthStrings.al:47 (`DayMonthYear2Txt`).
const DAY_MONTH_YEAR2: &str = "<Day,2><Month,2><Year,2>";
/// The format string of corpus:"FLN Fmt Strings"/Date_ClosingDay_Length and corpus:"FLN Date Lengths"/UndefinedDate_Length_String.
const CLOSING_DAY: &str = "<Closing><Day>";
const STANDARD_FORMAT_0: &str = "<Standard Format,0>";
const STANDARD_FORMAT_9: &str = "<Standard Format,9>";

/// The pinned cells under a format string where a cited line measures only some lengths: the kind of value, the exact format
/// string, the length of the text the string gives without a length, and the lengths measured. A shorter length cuts the text
/// (either sign), a longer positive one pads it on the left, a longer negative one keeps it; an undefined value's text is empty
/// (the cut: `cuts_to_length`). corpus:"FLN Fmt Strings" (codeunit 96391): `DateLadder` (corpus:"FLN Fmt Strings"/DateLadder) measures, for the text's
/// length x, 1, x, x + 3, x - 1 and x - 2 with both signs (only 1 when x is below 3); `UndefinedLadder` (corpus:"FLN Fmt Strings"/UndefinedLadder) 1, 5 and
/// 30 on 0DT and 5 on 0D, with both signs.
const STRING_LENGTH_CELLS: &[(Temporal, &str, usize, &[i32])] = {
    use Temporal::*;
    const UNDEFINED_LADDER: &[i32] = &[1, 5, 30, -1, -5, -30];
    &[
        // corpus:"FLN Date Lengths"/ClosingDate_Length_Number (`C15`).
        (ClosingDate, "<Closing><Day>", 3, &[10, -10]),
        // corpus:"FLN Fmt Strings"/Date_Year4Month2_Length.
        (Date, YEAR4_MONTH, 7, &[1, 5, 6, 7, 10, -1, -5, -6, -7, -10]),
        // corpus:"FLN Date Lengths"/FormatString_Year4_Length, corpus:"FLN Date Lengths"/DefinedDate_Length_Number (WorkDate and 2024-01-15); corpus:"FLN Fmt Strings"/Date_Year4Month2Day2_Length.
        (
            Date,
            YEAR4_MONTH_DAY,
            10,
            &[1, 3, 8, 9, 10, 11, 12, 13, -1, -3, -8, -9, -10, -12, -13],
        ),
        // corpus:"FLN Fmt Strings"/DayMonthYear2_DefinedDate_Length (two dates), corpus:"FLN Fmt Strings"/DayMonthYear2_DateField_Length (a Date field), corpus:"FLN Fmt Strings"/Date_DayMonthYear2_Length.
        (
            Date,
            DAY_MONTH_YEAR2,
            6,
            &[1, 4, 5, 6, 7, 8, 9, 12, -1, -4, -5, -6, -7, -8, -9, -12],
        ),
        // corpus:"FLN Fmt Strings"/Date_Sf0_Length, corpus:"FLN Fmt Strings"/StandardFormat0_EqualLength_DateTypes.
        (Date, STANDARD_FORMAT_0, 8, &[1, 6, 7, 8, 11, -1, -6, -7, -8, -11]),
        // corpus:"FLN Fmt Strings"/Date_Sf9_Length, corpus:"FLN Fmt Strings"/StandardFormat0_EqualLength_DateTypes.
        (Date, STANDARD_FORMAT_9, 10, &[1, 8, 9, 10, 13, -1, -8, -9, -10, -13]),
        // corpus:"FLN Fmt Strings"/Date_ClosingDay_Length.
        (Date, CLOSING_DAY, 2, &[1, -1]),
        // A closing Date: corpus:"FLN Fmt Strings"/DayMonthYear2_UndefinedAndClosingDate_Length (no C under the string), corpus:"FLN Fmt Strings"/StandardFormat0_EqualLength_DateTypes.
        (ClosingDate, DAY_MONTH_YEAR2, 6, &[4, 6, 8, -4, -6, -8]),
        (ClosingDate, STANDARD_FORMAT_0, 9, &[9, -9]),
        // corpus:"FLN Date Lengths"/FormatString_Year4_Length.
        (ClosingDate, YEAR4_MONTH_DAY, 10, &[10]),
        // 0D: corpus:"FLN Fmt Strings"/DayMonthYear2_UndefinedAndClosingDate_Length, corpus:"FLN Fmt Strings"/DayMonthYear2_DateField_Length (a Date field), corpus:"FLN Fmt Strings"/UndefinedDateTime_DayMonthYear2_Length.
        (UndefinedDate, DAY_MONTH_YEAR2, 0, &[1, 4, 5, 6, 8, -1, -4, -5, -6, -8]),
        // corpus:"FLN Date Lengths"/UndefinedDate_Length_String; corpus:"FLN Fmt Strings"/UndefinedDateTime_Year4Month2Day2_Length.
        (UndefinedDate, YEAR4_MONTH_DAY, 0, &[3, 5, 10, 30, -3, -5, -10]),
        // FormatLengthStrings.al:1003-1010 (`UndefinedDate_Templates_Length`), :808-844 (L = 5); corpus:"FLN Date Lengths"/UndefinedDate_Length_String.
        (UndefinedDate, YEAR4_MONTH, 0, &[7, -7]),
        (UndefinedDate, STANDARD_FORMAT_0, 0, &[5, 8, -5, -8]),
        (UndefinedDate, STANDARD_FORMAT_9, 0, &[5, 10, -5, -10]),
        (UndefinedDate, CLOSING_DAY, 0, &[1, 10, -3]),
        // A defined Time: corpus:"FLN Length Neighbors"/StandardFormatString_Length_2 (the other lengths: `time_cell`).
        (Time, STANDARD_FORMAT_0, 11, &[-10]),
        // 0DT: corpus:"FLN Fmt Strings"/UndefinedDateTime_SecondDec_Length, corpus:"FLN Fmt Strings"/UndefinedDateTime_Year4Month2Day2_Length, corpus:"FLN Fmt Strings"/UndefinedDateTime_DayMonthYear2_Length, corpus:"FLN Fmt Strings"/UndefinedDateTime_Sf0_Length, corpus:"FLN Fmt Strings"/UndefinedDateTime_Sf9_Length, corpus:"FLN Fmt Strings"/UndefinedDateTime_Hours24Minutes_Length, corpus:"FLN Fmt Strings"/UndefinedDateTime_Field_Length (a DateTime field).
        (UndefinedDateTime, SECOND_DEC, 0, UNDEFINED_LADDER),
        (UndefinedDateTime, YEAR4_MONTH_DAY, 0, UNDEFINED_LADDER),
        (UndefinedDateTime, DAY_MONTH_YEAR2, 0, UNDEFINED_LADDER),
        (UndefinedDateTime, STANDARD_FORMAT_0, 0, UNDEFINED_LADDER),
        (
            UndefinedDateTime,
            STANDARD_FORMAT_9,
            0,
            &[1, 5, 10, 30, -1, -5, -10, -30],
        ),
        (UndefinedDateTime, TIME_HOURS_MINUTES, 0, UNDEFINED_LADDER),
    ]
};

/// The cells of corpus PR 2613 (open; assumption `format-length-nine-string`) that no pinned line measures, in the layout
/// of `STRING_LENGTH_CELLS`.
const NINE_STRING_CELLS: &[(Temporal, &str, usize, &[i32])] = {
    use Temporal::*;
    &[
        (Date, STANDARD_FORMAT_9, 10, &[30, -3, -30]),
        (ClosingDate, STANDARD_FORMAT_9, 10, &[3, 10, 12, 30, -3, -10, -12, -30]),
        (UndefinedDate, STANDARD_FORMAT_9, 0, &[12, 30, -3, -12, -30]),
        (UndefinedDateTime, STANDARD_FORMAT_9, 0, &[3, 12, -3, -12]),
    ]
};

const DAY_MONTH_YEAR4: &str = "<Day,2><Month,2><Year4>";
const YEAR2_MONTH_DAY: &str = "<Year,2><Month,2><Day,2>";
const DATE_DOTS_TRAILING: &str = "<Day,2>.<Month,2>.<Year4>.";
const DATE_SLASHES: &str = "<Day,2>/<Month,2>/<Year4>";
const DASH_MONTH_DAY: &str = "-<Month,2>-<Day,2>";
const HOURS2_COMPACT: &str = "<Hours,2><Minutes,2><Seconds,2>";
const HOURS24_FILLER_COLONS: &str = "<Hours24,2><Filler Character,0>:<Minutes,2>:<Seconds,2>";
const HOURS24_FILLER_COMPACT: &str = "<Hours24,2><Filler Character,0><Minutes,2><Seconds,2>";
const HOURS24_COLONS: &str = "<Hours24>:<Minutes,2>:<Seconds,2>";
const HOURS24_2_COLONS: &str = "<Hours24,2>:<Minutes,2>:<Seconds,2>";
const HOURS24_MINUTES: &str = "<Hours24,2><Minutes,2>";

/// The cells of corpus PR 1741 (open; format-evaluate/format-length/FormatLengthDateStringMore.al, assumption
/// `format-length-date-string-more`), in the layout of `STRING_LENGTH_CELLS`: the kind of value, the exact format string, the
/// length of its text without a length, and the exact lengths measured. The probe lines of each row follow it. A defined
/// Time in a positive length has no row: the pinned arm of `with_format_string` runs it under any string.
const DATE_STRING_MORE_CELLS: &[(Temporal, &str, usize, &[i32])] = {
    use Temporal::*;
    &[
        (Date, DAY_MONTH_YEAR4, 8, &[1, 6, 7, 8, 9, 11, -1, -6, -7, -8, -9, -11]), // :49-62, :135-138
        (ClosingDate, DAY_MONTH_YEAR4, 8, &[6, 8, 9, -8, -9]),                     // :93-97
        (UndefinedDate, DAY_MONTH_YEAR4, 0, &[1, 5, 8, -5, -8]),                   // :99-103, :142-143
        (DateTime, DAY_MONTH_YEAR4, 8, &[7, 8, 11, -7, -8, -11]),                  // :352-357
        (UndefinedDateTime, DAY_MONTH_YEAR4, 0, &[8, -8]),                         // :359-360
        (Date, YEAR2_MONTH_DAY, 6, &[5, 6, 9, -5, -6, -9]),                        // :170-177
        (ClosingDate, YEAR2_MONTH_DAY, 6, &[6]),                                   // :178
        (UndefinedDate, YEAR2_MONTH_DAY, 0, &[5, 6, 9, -6]),                       // :180-183
        (Date, DATE_DOTS_TRAILING, 11, &[10, 11, 14, -10, -11, -14]),              // :216-223
        (ClosingDate, DATE_DOTS_TRAILING, 11, &[11]),                              // :224
        (UndefinedDate, DATE_DOTS_TRAILING, 0, &[10, 11, 14, -11]),                // :226-229
        (Date, DATE_SLASHES, 10, &[9, 10, 13, -9, -10, -13]),                      // :262-269
        (ClosingDate, DATE_SLASHES, 10, &[10]),                                    // :270
        (UndefinedDate, DATE_SLASHES, 0, &[9, 10, 13, -10]),                       // :272-275
        (Date, DASH_MONTH_DAY, 6, &[5, 6, 9, -5, -6, -9]),                         // :308-315
        (ClosingDate, DASH_MONTH_DAY, 6, &[6]),                                    // :316
        (UndefinedDate, DASH_MONTH_DAY, 0, &[5, 6, 9, -6]),                        // :318-321
        (Time, HOURS2_COMPACT, 6, &[-6]),                                          // :389
        (UndefinedTime, HOURS2_COMPACT, 6, &[6]),                                  // :393
        (Time, HOURS24_FILLER_COLONS, 8, &[-8]),                                   // :424
        (UndefinedTime, HOURS24_FILLER_COLONS, 8, &[8]),                           // :428
        (DateTime, HOURS24_FILLER_COLONS, 8, &[8]),                                // :430-431
        (UndefinedDateTime, HOURS24_FILLER_COLONS, 0, &[8]),                       // :432
        (Time, HOURS24_FILLER_COMPACT, 6, &[-6]),                                  // :466
        (UndefinedTime, HOURS24_FILLER_COMPACT, 6, &[6]),                          // :470
        (DateTime, HOURS24_FILLER_COMPACT, 6, &[6]),                               // :472-473
        (UndefinedDateTime, HOURS24_FILLER_COMPACT, 0, &[6]),                      // :474
        (Time, HOURS24_COLONS, 8, &[-8]),                                          // :508
        (UndefinedTime, HOURS24_COLONS, 7, &[8]),                                  // :512
        (DateTime, HOURS24_COLONS, 8, &[8]),                                       // :514
        (DateTime, HOURS24_COLONS, 7, &[8]),                                       // :515
        (UndefinedDateTime, HOURS24_COLONS, 0, &[8]),                              // :516
        (Time, HOURS24_2_COLONS, 8, &[-8]),                                        // :550
        (UndefinedTime, HOURS24_2_COLONS, 8, &[8]),                                // :554
        (DateTime, HOURS24_2_COLONS, 8, &[8]),                                     // :556-557
        (UndefinedDateTime, HOURS24_2_COLONS, 0, &[8]),                            // :558
        (Time, HOURS24_MINUTES, 4, &[-4]),                                         // :592
        (UndefinedTime, HOURS24_MINUTES, 4, &[4]),                                 // :596
        (DateTime, HOURS24_MINUTES, 4, &[4]),                                      // :598-599
        (UndefinedDateTime, HOURS24_MINUTES, 0, &[4]),                             // :600
        (Time, HOURS_MINUTES_SECONDS, 8, &[-8]),                                   // :634
        (DateTime, HOURS_MINUTES_SECONDS, 8, &[8]),                                // :640-641
        (UndefinedDateTime, HOURS_MINUTES_SECONDS, 0, &[8]),                       // :642
    ]
};

/// Whether `Format` runs in the culture the cells of `STRING_LENGTH_CELLS` and `DATE_STRING_CELLS` measure: the session's own,
/// with no `CurrReport.FormatRegion` in force and none a report reads unpinned. No cited line measures a format string with a
/// length under a region.
fn measured_culture(ctx: &dyn FormatCtx) -> bool {
    region_in_force(ctx).is_none() && ctx.region_unpinned().is_none()
}

/// Whether `Format(v, length, template)`, whose text without a length has `chars` characters, is a cell of `cells`
/// (`STRING_LENGTH_CELLS`, or `DATE_STRING_MORE_CELLS`). Each caller also asks for `measured_culture`.
fn string_length_cell(
    cells: &[(Temporal, &str, usize, &[i32])],
    v: &Value,
    length: i32,
    template: &str,
    chars: usize,
) -> bool {
    temporal_kind(v).is_some_and(|kind| {
        cells
            .iter()
            .any(|&(k, t, x, lengths)| k == kind && t == template && x == chars && lengths.contains(&length))
    })
}

/// `Format(v, length, '<Standard Format,N>')`, a template of that one code, gave `out`: `None` for any other template. The
/// string takes the gate of `Format(v, length, N)` and runs only where that call gives the same text: pinned for a Decimal
/// shorter than a positive length in formats 0, 1 and 9 (corpus:"LT P86 Format Decimal"/Len_WithFormatString), and for the
/// types, numbers and lengths of corpus:"FLN Length Neighbors" with a text shorter or longer than the
/// length, for a Duration as long as it, and for the cells of a defined Time (`time_cell`). The cells of `STRING_LENGTH_CELLS`
/// under the string run as `format_codes` gives them, without `Format(v, length, N)`, only where no format region is in force;
/// those of `NINE_STRING_CELLS` the same way, flagged.
pub(crate) fn lone_standard_format(
    v: &Value,
    length: i32,
    template: &str,
    out: &str,
    ctx: &dyn FormatCtx,
) -> Option<Result<(), String>> {
    let standard: i32 = template
        .strip_prefix("<Standard Format,")?
        .strip_suffix('>')?
        .parse()
        .ok()?;
    let refused = || {
        format!(
            "Format of {} with length {length} and the format string {template} (not pinned)",
            v.describe()
        )
    };
    let Ok(bare) = format_value(v, 0, standard, ctx) else {
        return Some(Err(refused()));
    };
    let chars = bare.chars().count();
    if measured_culture(ctx) && string_length_cell(STRING_LENGTH_CELLS, v, length, template, chars) {
        return Some(Ok(()));
    }
    if measured_culture(ctx) && string_length_cell(NINE_STRING_CELLS, v, length, template, chars) {
        crate::assumptions::assume(crate::assumptions::Assumption::FormatLengthNineString);
        return Some(Ok(()));
    }
    let fit = fit(chars, length);
    let decimal = matches!(
        (v, standard, length > 0, fit),
        (Value::Decimal(_), 0 | 1 | 9, true, Ordering::Less)
    );
    // corpus:"FLN Length Neighbors"/StandardFormatString_Length_1, corpus:"FLN Length Neighbors"/StandardFormatString_Length_2, corpus:"FLN Length Neighbors"/StandardFormatString_Length_3, corpus:"FLN Length Neighbors"/StandardFormatString_Length_4 (format 0, lengths 10, 3,
    // -3, -10), corpus:"FLN Length Neighbors"/StandardFormatString9_Length (format 9: a Date at lengths 10, 3, 12, -12, -10, 0D at
    // 10, 3, -10).
    let neighbors = matches!(fit, Ordering::Less | Ordering::Greater)
        && matches!(
            (v, standard, length),
            (
                Value::Date(..)
                    | Value::DateTime(0)
                    | Value::Duration(_)
                    | Value::Char(_)
                    | Value::Time(_)
                    | Value::Boolean(_)
                    | Value::Guid(_)
                    | Value::BigInteger(_)
                    | Value::Byte(_)
                    | Value::Integer(_)
                    | Value::Decimal(_)
                    | Value::Code(_),
                0,
                10 | 3 | -3 | -10,
            ) | (Value::Date(_, false), 9, 10 | 3 | -10)
                | (Value::Date(..=-1 | 1.., false), 9, 12 | -12)
        );
    // A Duration as long as the length, both signs (corpus:"FLN Fmt Strings"/StandardFormat0_EqualLength_DateTypes).
    let duration = matches!((v, standard, fit), (Value::Duration(_), 0, Ordering::Equal));
    let time = time_cell(v, standard, chars, length);
    if !(decimal || neighbors || duration || time) {
        return Some(Err(refused()));
    }
    // Asked only for a shape the string serves: the call marks the assumption of its cell, which a refusal must not carry.
    match format_value(v, length, standard, ctx) {
        Ok(plain) if plain == out => Some(Ok(())),
        Err(FormatFail::Unsupported(why)) => Some(Err(why)),
        Ok(_) | Err(FormatFail::Error { .. }) => Some(Err(refused())),
    }
}

/// A length no cited line measures where `what` is formatted: `text` with a length of 0, else refused.
pub(crate) fn none_measured(what: &str, text: String, length: i32) -> Result<String, FormatFail> {
    if length == 0 {
        return Ok(text);
    }
    Err(FormatFail::Unsupported(format!(
        "Format of {what} with length {length} (not pinned)"
    )))
}

#[cfg(test)]
mod tests {
    use super::super::{FormatCtx, day_from_civil, format_value};
    use super::*;
    use rust_decimal::Decimal;

    struct Ctx(Option<&'static str>);
    impl FormatCtx for Ctx {
        fn enum_name(&self, _: u32, ordinal: i32) -> String {
            ["Red", "Blue"][ordinal as usize].to_string()
        }
        fn region(&self) -> Option<String> {
            self.0.map(str::to_string)
        }
    }

    fn fmt(v: &Value, length: i32, standard: i32) -> Result<String, FormatFail> {
        format_value(v, length, standard, &Ctx(None))
    }

    fn refused(r: Result<String, FormatFail>) -> bool {
        matches!(r, Err(FormatFail::Unsupported(_)))
    }

    /// Distinguish the existing positive widths from the cases awaiting corpus PR 2381.
    #[test]
    fn exact_integer_width_marks_only_the_unpinned_cells() {
        use crate::assumptions::Assumption::FormatLengthIntegerExact;
        for (n, width) in [(1, 1), (11, 2), (11, -2), (2024, 4), (1234567, 7), (1234567, -7)] {
            assert_eq!(fmt_hits(&Value::Integer(n), width, 0), (Ok(n.to_string()), vec![]));
        }
        for (n, width) in [
            (0, 1),
            (0, -1),
            (-3, 2),
            (-18, 3),
            (-1234567, 8),
            (-1234567, -8),
            (321, 3),
            (321, -3),
            (12345, -5),
        ] {
            assert_eq!(
                fmt_hits(&Value::Integer(n), width, 0),
                (Ok(n.to_string()), vec![FormatLengthIntegerExact])
            );
        }
        let (result, hits) = fmt_hits(&Value::Integer(321), 3, 9);
        assert!(refused(result) && hits.is_empty());
    }

    /// Issue 8389: types, lengths and standard formats no corpus case measures refuse instead of padding with the shared helper.
    #[test]
    fn a_length_no_case_measures_refuses() {
        let day = day_from_civil(2024, 3, 5);
        let stamp = Value::DateTime((i64::from(day) - 1) * 86_400_000 + 49_506_000 + 1);
        let dec = Value::Decimal(Decimal::new(15, 1));
        for (v, length, standard) in [
            (Value::Duration(1000), 4, 0),
            (Value::Duration(1000), 30, 0),
            (Value::Duration(1000), -2, 0),
            (Value::Char(97), 3, 0),
            (Value::Char(97), -3, 0),
            (Value::Byte(7), 3, 0),
            (Value::BigInteger(5), 3, 0),
            (Value::BigInteger(5), -3, 0),
            (Value::Time(49_506_000 + 1), 30, 0),
            (Value::Integer(12345), -2, 0),
            (Value::Code("AB".into()), -2, 0),
            (Value::Code("AB".into()), -5, 0),
            (Value::Guid([0; 16]), -5, 0),
            (Value::Null, 5, 0),
            // A measured type and sign in a standard format no case measures it in.
            (Value::Integer(42), 5, 9),
            (Value::Integer(42), 5, 2),
            (Value::Integer(42), 5, 1),
            (stamp.clone(), -30, 1),
            (stamp.clone(), 30, 2),
            (dec.clone(), -10, 9),
            (Value::Boolean(true), -10, 2),
            // A text exactly as long as the length, where no case measures that cell.
            (dec, 3, 0),
            (stamp, 20, 9),
            (Value::Code("AB".into()), 2, 0),
        ] {
            assert!(
                refused(fmt(&v, length, standard)),
                "{v:?} with {length} in {standard}: {:?}",
                fmt(&v, length, standard)
            );
        }
    }

    /// The measured neighbors keep main's text.
    #[test]
    fn the_measured_lengths_keep_their_text() {
        let day = Value::Date(day_from_civil(2024, 3, 5), false);
        let stamp = Value::DateTime((i64::from(day_from_civil(2024, 3, 5)) - 1) * 86_400_000 + 49_506_000 + 1);
        let ok = |v: &Value, length: i32, standard: i32| fmt(v, length, standard).unwrap();
        assert_eq!(ok(&Value::Integer(42), 5, 0), "   42");
        assert_eq!(ok(&Value::Integer(42), -10, 0), "42");
        assert_eq!(ok(&Value::Decimal(Decimal::new(15, 1)), 5, 0), "  1.5");
        assert_eq!(ok(&Value::Decimal(Decimal::new(15, 1)), -10, 0), "1.5");
        assert_eq!(ok(&day, 11, 9), " 2024-03-05");
        assert_eq!(ok(&day, 10, 9), "2024-03-05");
        assert_eq!(ok(&stamp, 30, 9), "          2024-03-05T13:45:06Z");
        assert_eq!(ok(&Value::Text("<+%1D>".into()), 6, 0), "<+%1D>");
        assert_eq!(ok(&Value::Text("abc".into()), -5, 0), "abc");
        for standard in [1, 2, 9] {
            assert_eq!(ok(&Value::Decimal(Decimal::new(15, 1)), 5, standard), "  1.5");
        }
        assert_eq!(ok(&Value::Boolean(true), -10, 0), "Yes");
        assert_eq!(ok(&Value::Enum(7, 1), -10, 0), "Blue");
        // A length of 0 keeps every text, also of a type with no length rule.
        assert_eq!(ok(&Value::Duration(1000), 0, 0), "1 second");
        // Lengths the type rules of `format_value` take are not this module's: a cut, a text padded on the right.
        assert_eq!(ok(&Value::Integer(12345), 3, 0), "123");
        assert_eq!(ok(&Value::Text("ab".into()), 5, 0), "ab   ");
    }

    fn fmt_string(v: &Value, length: i32, template: &str) -> Result<String, String> {
        crate::formatstr::format_with_string(v, length, template, &Ctx(None))
    }

    /// Issue 8389: a length under a format string runs only in the measured cells; a refusal is an error without a mark.
    #[test]
    fn a_length_under_a_format_string_runs_only_where_measured() {
        let date = Value::Date(day_from_civil(2024, 3, 5), false);
        let time = Value::Time((9 * 3600 + 5 * 60 + 3) * 1000 + 1);
        let dec = Value::Decimal(Decimal::new(12345, 1));
        let refused_string = |r: Result<String, String>| matches!(&r, Err(e) if !e.starts_with(crate::formatstr::INVALID_FORMAT_MARK) && !e.starts_with(crate::formatstr::RAISE_MARK));
        for (v, length, template) in [
            (Value::Duration(1000), 30, "<Standard Format,0>"),
            (Value::Char(97), 3, "<Standard Format,0>"),
            (Value::Boolean(true), -2, "<Standard Format,0>"),
            (Value::DateTime(0), -6, "<Second dec.>"),
            (date.clone(), 20, "<Year4>-<Month,2>"),
            (time.clone(), -1, "<Hours24,2>"),
            (time.clone(), -2, "<Hours24,2>"),
            // Only the cited cell's string runs (corpus:"LT DtT Format"/Y64_DateTime_Format_SecondDecPeriod_Undefined, corpus:"LT DtT Format"/Y64_SecondDecPeriod_ReporterCode, corpus:"LT DtT Format"/Format_Length_Truncation): any other string refuses.
            (Value::DateTime(0), 10, "<Year4>-<Month,2>-<Day,2>"),
            (Value::DateTime(0), 5, "<Year4>"),
            (time.clone(), -8, "<Hours24,2>"),
            (date.clone(), 3, "<Year4>"),
        ] {
            let r = fmt_string(&v, length, template);
            assert!(refused_string(r.clone()), "{v:?} {length} {template}: {r:?}");
        }
        let ok = |v: &Value, length: i32, template: &str| fmt_string(v, length, template).unwrap();
        assert_eq!(ok(&dec, 10, "<Precision,2:2>"), "          ");
        assert_eq!(ok(&dec, 1, "<Integer Thousand>"), "1");
        assert_eq!(ok(&dec, 10, "<Standard Format,0>"), "   1,234.5");
        assert_eq!(ok(&date, 5, "<Year4>-<Month,2>"), "2024-");
        assert_eq!(ok(&time, 8, "<Hours24,2>"), "       9");
        assert_eq!(ok(&time, 8, "<Hours24,2>:<Minutes,2>:<Seconds,2>"), " 9:05:03");
        assert_eq!(ok(&time, 5, "<Hours24,2>:<Minutes,2>:<Seconds,2>"), " 9:05");
        // The cited cell of a negative length longer than the text (corpus:"LT DtT Format"/Y64_SecondDecPeriod_ReporterCode): '<Second dec.>' only.
        assert!(fmt_string(&time, -12, "<Second dec.>").is_ok());
        assert_eq!(ok(&dec, 4, "<Integer>"), "1234");
        // Corpus PR 2711's rule, on cells measured for these values (BC 28.5): `format-length-number-string`.
        assert_eq!(ok(&Value::Integer(42), 5, "<Integer,3>"), "   42");
        assert_eq!(ok(&Value::Integer(42), 1, "<Integer,3>"), " ");
        assert_eq!(ok(&Value::Integer(12345), 3, "<Integer,3>"), "***");
        assert_eq!(ok(&dec, -10, "<Integer>"), "1234");
        assert_eq!(ok(&Value::Integer(1), 2, "<Integer,2><Filler Character,0>"), "01");
        assert_eq!(ok(&Value::DateTime(0), 5, "<Second dec.>"), "     ");
        // A length of 0 keeps every text.
        assert_eq!(ok(&Value::Integer(42), 0, "<Integer>"), "42");
    }

    fn fmt_string_hits(
        v: &Value,
        length: i32,
        template: &str,
    ) -> (Result<String, String>, Vec<crate::assumptions::Assumption>) {
        crate::assumptions::clear_hits();
        let r = fmt_string(v, length, template);
        (r, crate::assumptions::take_hits())
    }

    fn fmt_hits(
        v: &Value,
        length: i32,
        standard: i32,
    ) -> (Result<String, FormatFail>, Vec<crate::assumptions::Assumption>) {
        crate::assumptions::clear_hits();
        let r = fmt(v, length, standard);
        (r, crate::assumptions::take_hits())
    }

    fn refused_by_string(r: &Result<String, String>) -> bool {
        matches!(r, Err(e) if !e.starts_with(crate::formatstr::INVALID_FORMAT_MARK) && !e.starts_with(crate::formatstr::RAISE_MARK))
    }

    /// A lone `<Standard Format,N>` the string gate refuses carries no assumption of the call without the string.
    #[test]
    fn a_refused_standard_format_string_records_no_assumption() {
        let date = Value::Date(day_from_civil(2022, 1, 2), false);
        let (r, hits) = fmt_string_hits(&date, 6, "<Standard Format,6>");
        assert!(refused_by_string(&r), "{r:?}");
        assert_eq!(hits, vec![]);
    }

    /// Review 11676 r1 (MED 1): a lone `<Standard Format,N>` of a number takes the number rule where no line pins the cell.
    #[test]
    fn a_lone_standard_format_of_a_number_is_fitted() {
        let dec = Value::Decimal(Decimal::new(12345, 1));
        for (v, length, template, want) in [
            (Value::Integer(123), 3, "<Standard Format,0>", "123"),
            (Value::Integer(333), 2, "<Standard Format,0>", "33"),
            (dec.clone(), 4, "<Standard Format,1>", "1234"),
            (dec, 6, "<Standard Format,2>", "1234.5"),
        ] {
            let (r, _) = fmt_string_hits(&v, length, template);
            assert_eq!(r.as_deref(), Ok(want), "{v:?} {length} {template}");
        }
    }

    /// Under `<Standard Format,9>` a cell a pinned line measures stays clean; one only corpus PR 2613 measures is marked.
    #[test]
    fn standard_format_nine_string_marks_only_the_unpinned_cells() {
        use crate::assumptions::Assumption::FormatLengthNineString;
        let day = day_from_civil(2024, 1, 15);
        let (date, closing) = (Value::Date(day, false), Value::Date(day, true));
        let undefined = Value::Date(0, false);
        let nine = "<Standard Format,9>";
        for (v, length) in [(&date, 12), (&date, -12), (&date, 3), (&date, 10), (&undefined, 10)] {
            assert!(fmt_string_hits(v, length, nine).1.is_empty(), "{v:?} {length}");
        }
        for (v, length, want) in [
            (&undefined, 12, "            "),
            (&undefined, -12, ""),
            (&Value::DateTime(0), 3, "   "),
            (&closing, -3, "202"),
            (&date, -30, "2024-01-15"),
        ] {
            let got = fmt_string_hits(v, length, nine);
            assert_eq!(
                got,
                (Ok(want.to_string()), vec![FormatLengthNineString]),
                "{v:?} {length}"
            );
        }
        for (v, length) in [(&closing, 5), (&undefined, 2), (&date, -5)] {
            assert!(refused_by_string(&fmt_string(v, length, nine)), "{v:?} {length}");
        }
    }

    /// A lone `<Standard Format,N>` takes the gate of `Format(v, L, N)`: what the plain call refuses, the string refuses too.
    #[test]
    fn a_lone_standard_format_string_takes_the_gate_of_its_standard_format() {
        let time = Value::Time((13 * 3600 + 45 * 60 + 6) * 1000 + 1);
        for (v, length, template) in [
            (time.clone(), 30, "<Standard Format,0>"),
            (Value::Time(0), 5, "<Standard Format,0>"),
        ] {
            let r = fmt_string(&v, length, template);
            assert!(refused_by_string(&r), "{v:?} {length} {template}: {r:?}");
        }
        // The numeric call runs under the exact-width assumption. The template keeps its own gate.
        assert_eq!(fmt(&Value::Integer(123), 3, 0).unwrap(), "123");
        assert!(refused(fmt(&time, 30, 0)));
        // The pinned cells: corpus:"LT P86 Format Decimal"/Len_WithFormatString, no mark.
        let dec = Value::Decimal(Decimal::new(12345, 1));
        for (length, template, want) in [
            (10, "<Standard Format,0>", "   1,234.5"),
            (10, "<Standard Format,1>", "    1234.5"),
            (20, "<Standard Format,9>", "              1234.5"),
        ] {
            assert_eq!(fmt_string_hits(&dec, length, template), (Ok(want.to_string()), vec![]));
        }
        // A Decimal longer than the length is cut as by `Format(v, 3, 0)` (corpus:"FLN Length Neighbors"/StandardFormatString_Length_4), no mark.
        assert_eq!(
            fmt_string_hits(&dec, 3, "<Standard Format,0>"),
            (Ok("1,2".to_string()), vec![])
        );
        // A negative length cuts a longer Date as `Format(v, -3, 0)` does (corpus:"FLN Length Neighbors"/StandardFormatString_Length_1), no mark.
        let date = Value::Date(day_from_civil(2024, 1, 15), false);
        assert_eq!(
            fmt_string_hits(&date, -3, "<Standard Format,0>"),
            (Ok("01/".to_string()), vec![])
        );
        // A closing Date the same (corpus:"FLN Length Neighbors"/StandardFormatString_Length_1), no mark.
        assert_eq!(
            fmt_string_hits(
                &Value::Date(day_from_civil(2024, 1, 15), true),
                -3,
                "<Standard Format,0>"
            ),
            (Ok("C01".to_string()), vec![])
        );
        // At 5 the string takes the number rule (marked); at 10 it is pinned (corpus:"FLN Length Neighbors"/StandardFormatString_Length_4).
        assert_eq!(fmt(&Value::Integer(42), 5, 0).unwrap(), "   42");
        assert_eq!(
            fmt_string_hits(&Value::Integer(42), 5, "<Standard Format,0>"),
            (
                Ok("   42".to_string()),
                vec![crate::assumptions::Assumption::FormatLengthNumberString]
            )
        );
        assert_eq!(
            fmt_string_hits(&Value::Integer(42), 10, "<Standard Format,0>"),
            (Ok("        42".to_string()), vec![])
        );
    }

    /// The undefined Time under a format string runs only in the one measured cell (corpus:"LT DtT Format"/TU_Time_Format_CodeNames).
    #[test]
    fn an_undefined_time_under_a_format_string_runs_only_in_the_measured_cell() {
        for (length, template) in [
            (4, "<Hours24,2>:<Minutes,2>:<Seconds,2>"),
            (12, "<Hours24,2>:<Minutes,2>:<Seconds,2>"),
            (-12, "<Second dec.>"),
            (12, "<Hours,2>:<Minutes,2>:<Seconds,2>"),
            (-8, "<Hours,2>:<Minutes,2>:<Seconds,2>"),
        ] {
            let r = fmt_string(&Value::Time(0), length, template);
            assert!(refused_by_string(&r), "0T {length} {template}: {r:?}");
        }
        assert_eq!(
            fmt_string(&Value::Time(0), 8, "<Hours,2>:<Minutes,2>:<Seconds,2>").unwrap(),
            " 0:00:00"
        );
    }

    /// An Integer as long as the length runs unmarked only under the cited string (corpus:"LT SG List Key Moves"/SeedThirty); under
    /// `<Integer>` it runs unmarked (corpus:"FLF Integer", FormatLengthIntegerString.al:33).
    #[test]
    fn an_integer_as_long_as_the_length_runs_unmarked_only_under_the_cited_string() {
        let (r, hits) = fmt_string_hits(&Value::Integer(12), 2, "<Integer,2><Filler Character,0>");
        assert_eq!((r.unwrap().as_str(), hits.is_empty()), ("12", true));
        let (r, hits) = fmt_string_hits(&Value::Integer(12), 2, "<Integer>");
        assert_eq!(r.unwrap(), "12");
        assert_eq!(hits, []);
    }

    /// Issue 8652: the cells of corpus:"FLF Integer" (FormatLengthIntegerString.al) give its text unmarked.
    #[test]
    fn the_integer_string_cells_run_flagged() {
        let int = Value::Integer;
        let big = Value::BigInteger;
        for (v, length, template, want) in [
            (int(8), 2, "<Integer>", " 8"),                                     // :26, :43
            (int(123), 2, "<Integer>", "12"),                                   // :36, :51
            (int(123), -2, "<Integer>", "12"),                                  // :39, :54
            (int(8), -5, "<Integer>", "8"),                                     // :31, :48
            (int(-5), 4, "<Integer>", "   5"),                                  // :71, :87
            (int(-123), 8, "<Sign><Integer>", "    -123"),                      // :79, :94
            (int(8), 1, "<Integer,2><Filler Character,0>", "0"),                // :110, :121
            (int(8), 2, "<Integer,4>", "  "),                                   // :112, :123
            (int(8), 6, "No. <Integer> of 9", "No. 8 "),                        // :143, :151
            (int(8), 5, "", "     "),                                           // :146, :154
            (int(-1234), 3, "<Integer Thousand>", "1,2"),                       // :174, :182
            (big(1234567890123), 8, "<Integer>", "12345678"),                   // :204, :214
            (big(8), 5, "<Integer,2><Filler Character,0>", "   08"),            // :202, :213
            (big(1234567890123), 16, "<Integer Thousand>", "1,234,567,890,12"), // :206, :216
        ] {
            let (r, hits) = fmt_string_hits(&v, length, template);
            assert_eq!(r.as_deref(), Ok(want), "{v:?} {length} {template}");
            assert_eq!(hits, [], "{v:?} {length} {template}");
        }
    }

    /// Issue 8652: the neighbors of those cells run through the number rule of corpus PR 2711 (test `OtherStrings`, BC 28.5).
    #[test]
    fn the_neighbors_of_the_integer_string_cells_run_by_the_number_rule() {
        let int = Value::Integer;
        let big = Value::BigInteger;
        for (v, length, template, want) in [
            (int(8), 2, "<Integer,3>", "  "),
            (int(8), 2, "M<Integer>", "M8"),
            (int(-1234), 3, "<Sign><Integer>", "-12"),
            (int(8), 2, "<Integer>.<Integer>", "8."),
            (int(12), -2, "<Integer>", "12"),
            (int(123), -2, "<Integer Thousand>", "12"),
            (int(8), -5, "N<Integer>", "N8"),
            (big(123), -2, "<Integer>", "12"),
            (big(8), 5, "<Integer,4>", "    8"),
            (big(8), 5, "", "     "),
        ] {
            let (r, hits) = fmt_string_hits(&v, length, template);
            assert_eq!(r.as_deref(), Ok(want), "{v:?} {length} {template}");
            assert_eq!(
                hits,
                [crate::assumptions::Assumption::FormatLengthNumberString],
                "{v:?} {length} {template}"
            );
        }
    }

    /// Review 11676 r1 (HIGH 1, HIGH 2): a string whose own path pads a longer text without cutting it (`<Comma,x>`) or
    /// that takes no length (`<1000Character,x>`) is formatted without the length, then fitted to it.
    #[test]
    fn a_comma_or_separator_string_is_fitted_like_any_other() {
        const COMMA: &str = "<Sign><Integer><Decimals><Comma,.>";
        const THOUSANDS: &str = "<Integer><1000Character,.>";
        let decimal = Value::Decimal(Decimal::new(12345, 1));
        let int = Value::Integer(1234567);
        let big = Value::BigInteger(1234567);
        for (v, length, template, want) in [
            (&decimal, 3, COMMA, "123"),
            (&decimal, 6, COMMA, "1234.5"),
            (&decimal, 8, COMMA, "  1234.5"),
            (&decimal, -3, COMMA, "123"),
            (&decimal, -6, COMMA, "1234.5"),
            (&decimal, -8, COMMA, "1234.5"),
            (&int, 4, THOUSANDS, "1.23"),
            (&int, 9, THOUSANDS, "1.234.567"),
            (&int, 12, THOUSANDS, "   1.234.567"),
            (&int, -4, THOUSANDS, "1.23"),
            (&int, -9, THOUSANDS, "1.234.567"),
            (&int, -12, THOUSANDS, "1.234.567"),
            (&big, 4, THOUSANDS, "1.23"),
            (&big, 12, THOUSANDS, "   1.234.567"),
        ] {
            let (r, _) = fmt_string_hits(v, length, template);
            assert_eq!(r.as_deref(), Ok(want), "{v:?} {length} {template}");
        }
    }

    /// Review 11676 r1 (HIGH 3): under de-DE and fr-FR the measured strings write the region's separators, fitted to the
    /// length; en-US keeps the text without a region; another string or region keeps the refusal.
    #[test]
    fn a_number_under_a_format_region_writes_the_region_separators() {
        const BOTH: &str = "<Integer Thousand><Decimals>";
        let decimal = Value::Decimal(Decimal::new(12345675, 1));
        for (region, length, want) in [
            ("de-DE", 14, "   1.234.567,5"),
            ("de-DE", -5, "1.234"),
            ("fr-FR", -5, "1\u{a0}234"),
            ("en-US", -5, "1,234"),
        ] {
            crate::assumptions::clear_hits();
            let r = crate::formatstr::format_with_string(&decimal, length, BOTH, &Ctx(Some(region)));
            assert_eq!(r.as_deref(), Ok(want), "{region} {length}");
            assert_eq!(
                crate::assumptions::take_hits(),
                [crate::assumptions::Assumption::FormatLengthNumberString]
            );
        }
        for (region, template) in [("de-DE", "<Integer>x"), ("da-DK", BOTH)] {
            let r = crate::formatstr::format_with_string(&decimal, -5, template, &Ctx(Some(region)));
            assert!(refused_by_string(&r), "{region} {template}: {r:?}");
        }
    }

    /// Outside the number rule: the other whole-number types.
    #[test]
    fn a_length_under_a_format_string_outside_the_number_rule_refuses() {
        for (v, length, template) in [(Value::Byte(8), 2, "<Integer>")] {
            let (r, hits) = fmt_string_hits(&v, length, template);
            assert!(refused_by_string(&r), "{v:?} {length} {template}: {r:?}");
            assert!(hits.is_empty(), "{v:?} {length} {template}");
        }
    }

    /// The cells of corpus:"FLN Date Lengths" and corpus:"FLN Type Lengths"/Text_Length run, unmarked.
    #[test]
    fn the_pinned_format_length_cells_run_unmarked() {
        let date = Value::Date(day_from_civil(2024, 1, 15), false);
        let undefined = Value::Date(0, false);
        for (v, length, standard, want) in [
            (&undefined, 10, 9, "          "),
            (&undefined, 1, 9, " "),
            (&undefined, 30, 0, "                              "),
            (&undefined, -10, 9, ""),
            (&undefined, -30, 0, ""),
            (&undefined, 10, 1, "          "),
            (&undefined, 10, 2, "          "),
            (&Value::DateTime(0), 10, 0, "          "),
            (&Value::DateTime(0), -1, 0, ""),
            (&Value::DateTime(0), 30, 9, "                              "),
            (&Value::DateTime(0), -3, 9, ""),
        ] {
            assert_eq!(
                fmt_hits(v, length, standard),
                (Ok(want.to_string()), vec![]),
                "{v:?} {length} {standard}"
            );
        }
        assert_eq!(
            fmt_hits(&Value::Text("abcde".into()), -5, 0),
            (Ok("abcde".to_string()), vec![])
        );
        const YEAR4: &str = "<Year4>-<Month,2>-<Day,2>";
        for (length, want) in [
            (10, "2024-01-15"),
            (11, " 2024-01-15"),
            (12, "  2024-01-15"),
            (-10, "2024-01-15"),
            (-12, "2024-01-15"),
        ] {
            assert_eq!(
                fmt_string_hits(&date, length, YEAR4),
                (Ok(want.to_string()), vec![]),
                "{length}"
            );
        }
        // Longer than a positive length under '<Year4>-<Month,2>': cut, pinned (corpus:"LT DtT Format"/Format_Length_Truncation), no mark.
        assert_eq!(
            fmt_string_hits(&date, 5, "<Year4>-<Month,2>"),
            (Ok("2024-".to_string()), vec![])
        );
        // Under '<Year4>-<Month,2>-<Day,2>' the cut is pinned at corpus:"FLN Date Lengths"/FormatString_Year4_Length, corpus:"FLN Date Lengths"/DefinedDate_Length_Number.
        for (length, want) in [(8, "2024-01-"), (9, "2024-01-1"), (3, "202")] {
            assert_eq!(
                fmt_string_hits(&date, length, YEAR4),
                (Ok(want.to_string()), vec![]),
                "{length}"
            );
        }
        // A closing Date under the string, as long as the length: corpus:"FLN Date Lengths"/FormatString_Year4_Length, no C.
        assert_eq!(
            fmt_string_hits(&Value::Date(day_from_civil(2024, 1, 15), true), 10, YEAR4),
            (Ok("2024-01-15".to_string()), vec![])
        );
        for (length, template, want) in [
            (10, YEAR4, "          "),
            (3, YEAR4, "   "),
            (-10, YEAR4, ""),
            (10, "<Closing><Day>", "          "),
        ] {
            assert_eq!(
                fmt_string_hits(&undefined, length, template),
                (Ok(want.to_string()), vec![]),
                "{length} {template}"
            );
        }
    }

    /// The neighbors of the pinned format-length cells that no line measures keep refusing.
    #[test]
    fn the_neighbors_of_the_pinned_format_length_cells_refuse() {
        let date = Value::Date(day_from_civil(2024, 1, 15), false);
        let undefined = Value::Date(0, false);
        for (v, length, standard) in [
            (&undefined, 3, 1),
            (&undefined, -10, 1),
            (&Value::DateTime(0), 10, 1),
            (&Value::Code("AB".into()), -2, 0),
            (&Value::Text("abcde".into()), -5, 9),
        ] {
            assert!(
                refused(fmt(v, length, standard)),
                "{v:?} {length} {standard}: {:?}",
                fmt(v, length, standard)
            );
        }
        for (v, length, template) in [
            (
                &Value::Date(day_from_civil(2024, 1, 15), true),
                8,
                "<Year4>-<Month,2>-<Day,2>",
            ),
            (&date, 10, "<Day,2><Month,2><Year,2>"),
            (&undefined, 8, "<Year4>-<Month,2>-<Day,2>"),
            (&undefined, 10, "<Year4>"),
        ] {
            let r = fmt_string(v, length, template);
            assert!(refused_by_string(&r), "{v:?} {length} {template}: {r:?}");
        }
    }

    /// The probe's values (FormatLengthDateString.al): 2024-01-05, its closing date, 09:30:05.000.
    fn date() -> Value {
        Value::Date(day_from_civil(2024, 1, 5), false)
    }

    fn closing() -> Value {
        Value::Date(day_from_civil(2024, 1, 5), true)
    }

    const TIME_MS: i64 = (9 * 3600 + 30 * 60 + 5) * 1000 + 1;

    fn time() -> Value {
        Value::Time(TIME_MS)
    }

    /// `CreateDateTime(20240105D, 093005T)`: a DateTime holds its milliseconds plus one (`datefns::create_datetime`).
    fn datetime() -> Value {
        let day = i64::from(day_from_civil(2024, 1, 5)) - 1;
        Value::DateTime(day * 86_400_000 + TIME_MS)
    }

    /// `Format(v, length, template)` gives `want` through the assumption `format-length-date-string`.
    fn assert_date_string_flagged(v: &Value, length: i32, template: &str, want: &str) {
        let (r, hits) = fmt_string_hits(v, length, template);
        assert_eq!(r.as_deref(), Ok(want), "{v:?} {length} {template}");
        assert_eq!(
            hits,
            [crate::assumptions::Assumption::FormatLengthDateString],
            "{v:?} {length} {template}"
        );
    }

    /// Issue 8890: the cells of corpus PR 1557 (FormatLengthDateString.al) give the probe's text through the assumption, the
    /// cut by a negative length included; the pinned cells of the same strings stay unmarked.
    #[test]
    fn the_date_string_cells_run_flagged() {
        let (date, closing, time) = (date(), closing(), time());
        for (v, length, template, want) in [
            (&date, 8, DATE_COMPACT, "20240105"),                           // :55
            (&date, 7, DATE_COMPACT, "2024010"),                            // :56
            (&date, 10, DATE_COMPACT, "  20240105"),                        // :60
            (&date, -8, DATE_COMPACT, "20240105"),                          // :62
            (&date, -3, DATE_COMPACT, "202"),                               // :64
            (&date, -10, DATE_COMPACT, "20240105"),                         // :67
            (&closing, 8, DATE_COMPACT, "20240105"),                        // :69
            (&closing, 10, DATE_COMPACT, "  20240105"),                     // :70
            (&closing, -8, DATE_COMPACT, "20240105"),                       // :71
            (&Value::Date(0, false), 8, DATE_COMPACT, "        "),          // :73
            (&Value::Date(0, false), -10, DATE_COMPACT, ""),                // :77
            (&date, 8, DATE_DOTS, "05.01.20"),                              // :118
            (&date, -12, DATE_DOTS, "05.01.2024"),                          // :123
            (&date, -4, DATE_YEAR2, "2401"),                                // :130
            (&date, 8, DATE_YEAR2, "  240105"),                             // :128
            (&date, 30, YEAR4_MONTH_DAY, "                    2024-01-05"), // :134
            (&date, -11, YEAR4_MONTH_DAY, "2024-01-05"),                    // :138
            (&time, -6, TIME_COMPACT, " 93005"),                            // :181
            (&time, -4, TIME_COMPACT, " 930"),                              // :182
            (&time, -8, TIME_COMPACT, " 93005"),                            // :183
            (&Value::Time(0), 6, TIME_COMPACT, " 00000"),                   // :185
            (&Value::Time(0), 3, TIME_COMPACT, " 00"),                      // :186
            (&Value::Time(0), 8, TIME_COMPACT, "   00000"),                 // :187
            (&Value::Time(0), -8, TIME_COMPACT, " 00000"),                  // :189
            (&time, -3, TIME_HOURS_MINUTES, " 9:"),                         // :196
            (&time, -7, TIME_HOURS_MINUTES, " 9:30"),                       // :197
        ] {
            assert_date_string_flagged(v, length, template, want);
        }
        // The cells a cited line pins keep running unmarked (corpus:"FLN Date Lengths"/FormatString_Year4_Length; corpus:"FLN Fmt Strings"/Date_Year4Month2Day2_Length;
        // corpus:"LT DtT Format"/TU_Time_Format_CodeNames).
        assert_eq!(
            fmt_string_hits(&date, 10, YEAR4_MONTH_DAY),
            (Ok("2024-01-05".to_string()), vec![])
        );
        assert_eq!(
            fmt_string_hits(&date, 1, YEAR4_MONTH_DAY),
            (Ok("2".to_string()), vec![])
        );
        assert_eq!(
            fmt_string_hits(&date, -9, YEAR4_MONTH_DAY),
            (Ok("2024-01-0".to_string()), vec![])
        );
        assert_eq!(
            fmt_string_hits(&time, 4, TIME_COMPACT),
            (Ok(" 930".to_string()), vec![])
        );
    }

    /// Issue 8890: the DateTime cells of corpus PR 1557 (FormatLengthDateString.al:233-282) run flagged.
    #[test]
    fn the_datetime_string_cells_run_flagged() {
        let dt = datetime();
        assert_eq!(fmt_string(&dt, 0, DATETIME_COMPACT).unwrap(), "20240105093005");
        for (v, length, template, want) in [
            (&dt, 14, DATETIME_COMPACT, "20240105093005"),                 // :234
            (&dt, 8, DATETIME_COMPACT, "20240105"),                        // :235
            (&dt, 16, DATETIME_COMPACT, "  20240105093005"),               // :237
            (&dt, -14, DATETIME_COMPACT, "20240105093005"),                // :239
            (&dt, -8, DATETIME_COMPACT, "20240105"),                       // :240
            (&dt, -16, DATETIME_COMPACT, "20240105093005"),                // :241
            (&Value::DateTime(0), 14, DATETIME_COMPACT, "              "), // :243
            (&Value::DateTime(0), -3, DATETIME_COMPACT, ""),               // :247
            (&dt, 16, DATETIME_SEPARATED, "2024-01-05 09:30"),             // :277
            (&dt, 10, DATETIME_SEPARATED, "2024-01-05"),                   // :278
            (&dt, 18, DATETIME_SEPARATED, "  2024-01-05 09:30"),           // :279
            (&dt, -10, DATETIME_SEPARATED, "2024-01-05"),                  // :281
            (&dt, -18, DATETIME_SEPARATED, "2024-01-05 09:30"),            // :282
        ] {
            assert_date_string_flagged(v, length, template, want);
        }
    }

    /// Issue 8890: the neighbors of the date string cells refuse: an unmeasured string, an unmeasured fit or sign of a
    /// measured string, and a value kind the probe did not measure under that string.
    #[test]
    fn the_neighbors_of_the_date_string_cells_refuse() {
        for (v, length, template) in [
            (date(), 10, DAY_MONTH_YEAR4),
            (date(), 3, "<Year4>"),
            (closing(), 3, DATE_COMPACT),
            (closing(), -10, DATE_COMPACT),
            (closing(), -3, DATE_COMPACT),
            (Value::Date(0, false), 8, DATE_DOTS),
            (Value::Date(0, false), 8, YEAR4_MONTH_DAY),
            (Value::Time(0), -3, TIME_COMPACT),
            (Value::Time(0), -5, TIME_HOURS_MINUTES),
            (time(), -3, "<Hours24,2>:<Minutes,2>:<Seconds,2>"),
            (time(), -3, DATE_COMPACT),
            (datetime(), 8, DATE_COMPACT),
            (datetime(), -3, TIME_COMPACT),
            (Value::DateTime(0), 3, DATETIME_SEPARATED),
        ] {
            let (r, hits) = fmt_string_hits(&v, length, template);
            assert!(refused_by_string(&r), "{v:?} {length} {template}: {r:?}");
            assert!(hits.is_empty(), "{v:?} {length} {template}");
        }
    }

    /// Issue 9781: the cells of corpus PR 1741 (FormatLengthDateStringMore.al) give the probe's text through the assumption
    /// `format-length-date-string-more`, each at its exact length; a length, a kind or a string the probe did not measure
    /// keeps main's refusal.
    #[test]
    fn the_more_date_string_cells_run_flagged_at_their_exact_lengths() {
        let d = Value::Date(day_from_civil(2026, 3, 7), false);
        let closing = Value::Date(day_from_civil(2026, 3, 7), true);
        let t = Value::Time((13 * 3600 + 5 * 60 + 9) * 1000 + 1);
        let dt9 = Value::DateTime(
            (i64::from(day_from_civil(2026, 3, 7)) - 1) * 86_400_000 + (9 * 3600 + 5 * 60 + 9) * 1000 + 1,
        );
        for (v, length, template, want) in [
            (&d, 8, DAY_MONTH_YEAR4, "07032026"),                        // :64
            (&d, 6, DAY_MONTH_YEAR4, "070320"),                          // :66
            (&d, 11, DAY_MONTH_YEAR4, "   07032026"),                    // :69
            (&d, -11, DAY_MONTH_YEAR4, "07032026"),                      // :75
            (&closing, 9, DAY_MONTH_YEAR4, " 07032026"),                 // :106
            (&Value::Date(0, false), 8, DAY_MONTH_YEAR4, "        "),    // :113
            (&Value::Date(0, false), -8, DAY_MONTH_YEAR4, ""),           // :115
            (&d, 6, YEAR2_MONTH_DAY, "260307"),                          // :185
            (&d, 10, DATE_DOTS_TRAILING, "07.03.2026"),                  // :232
            (&d, 13, DATE_SLASHES, "   07/03/2026"),                     // :279
            (&d, -5, DASH_MONTH_DAY, "-03-0"),                           // :327
            (&t, -6, HOURS2_COMPACT, "130509"),                          // :398
            (&Value::Time(0), 6, HOURS2_COMPACT, " 00000"),              // :402
            (&dt9, 8, HOURS24_2_COLONS, "09:05:09"),                     // :569
            (&dt9, 4, HOURS24_MINUTES, "0905"),                          // :611
            (&Value::DateTime(0), 8, HOURS_MINUTES_SECONDS, "        "), // :654
        ] {
            let (r, hits) = fmt_string_hits(v, length, template);
            assert_eq!(r.as_deref(), Ok(want), "{v:?} {length} {template}");
            assert_eq!(
                hits,
                [crate::assumptions::Assumption::FormatLengthDateStringMore],
                "{v:?} {length} {template}"
            );
        }
        for (v, length, template) in [
            (&d, 10, DAY_MONTH_YEAR4),
            (&closing, -6, DAY_MONTH_YEAR4),
            (&d, 10, "<Day,2>-<Month,2>-<Year4>"),
            (&t, -4, HOURS2_COMPACT),
            (&dt9, 9, DAY_MONTH_YEAR4),
        ] {
            let (r, hits) = fmt_string_hits(v, length, template);
            assert!(refused_by_string(&r), "{v:?} {length} {template}: {r:?}");
            assert!(hits.is_empty(), "{v:?} {length} {template}");
        }
    }

    /// Under `CurrReport.FormatRegion` a format string with a length refuses: no cited line measures one under a region (review
    /// of PR 8910). The pinned and the assumed cells of the same calls run without the region.
    #[test]
    fn a_length_under_a_format_string_and_a_format_region_refuses() {
        let de = Ctx(Some("de-DE"));
        let date = Value::Date(day_from_civil(2024, 1, 15), false);
        for (length, template) in [
            (8, STANDARD_FORMAT_0),
            (11, STANDARD_FORMAT_0),
            (-6, STANDARD_FORMAT_0),
            (10, YEAR4_MONTH_DAY),
            (6, DAY_MONTH_YEAR2),
            (8, DATE_COMPACT),
        ] {
            crate::assumptions::clear_hits();
            let r = crate::formatstr::format_with_string(&date, length, template, &de);
            assert!(refused_by_string(&r), "{length} {template}: {r:?}");
            assert!(crate::assumptions::take_hits().is_empty(), "{length} {template}");
            assert!(fmt_string(&date, length, template).is_ok(), "{length} {template}");
        }
        let time = Value::Time((13 * 3600 + 45 * 60 + 6) * 1000 + 1);
        let r = crate::formatstr::format_with_string(&time, 11, STANDARD_FORMAT_0, &de);
        assert!(refused_by_string(&r), "{r:?}");
    }

    /// A defined Time in standard format 0, by `Format(T, L, 0)` and by `<Standard Format,0>`: cut to a shorter length of
    /// either sign, right-aligned in a longer positive one, kept in a longer negative one, for the measured lengths of a text of
    /// 11 characters (corpus:"FLN Fmt Strings"/Time_StandardFormat0_Length). Length -10 only under the string
    /// (corpus:"FLN Length Neighbors"/StandardFormatString_Length_2); the number forms at -10 refuse. No mark.
    #[test]
    fn a_defined_time_in_standard_format_0_takes_the_measured_lengths() {
        let at = |h: i64, m: i64, s: i64, ms: i64| Value::Time(((h * 3600 + m * 60 + s) * 1000 + ms) + 1);
        for (v, text) in [
            (at(13, 45, 6, 0), " 1:45:06 PM"),
            (at(9, 5, 3, 0), " 9:05:03 AM"),
            (at(13, 45, 6, 78), " 1:45:06 PM"),
        ] {
            assert_eq!(fmt(&v, 0, 0).unwrap(), text);
            let cut = |n: usize| text.chars().take(n).collect::<String>();
            for (length, want) in [
                (3, cut(3)),
                (10, cut(10)),
                (11, text.to_string()),
                (16, format!("     {text}")),
                (-3, cut(3)),
                (-11, text.to_string()),
                (-16, text.to_string()),
            ] {
                assert_eq!(fmt_hits(&v, length, 0), (Ok(want.clone()), vec![]), "{v:?} {length}");
                assert_eq!(
                    fmt_string_hits(&v, length, STANDARD_FORMAT_0),
                    (Ok(want), vec![]),
                    "{v:?} {length}"
                );
            }
            assert_eq!(
                fmt_string_hits(&v, -10, STANDARD_FORMAT_0),
                (Ok(cut(10)), vec![]),
                "{v:?}"
            );
            assert!(refused(fmt(&v, -10, 0)), "{v:?}");
        }
        // Neighbors no line measures: other lengths, the undefined Time, another standard format.
        let time = at(13, 45, 6, 0);
        for (v, length, standard) in [
            (&time, 12, 0),
            (&time, 30, 0),
            (&time, -12, 0),
            (&time, -30, 0),
            (&time, 16, 1),
            (&time, -3, 9),
            (&Value::Time(0), 3, 0),
            (&Value::Time(0), -11, 0),
        ] {
            assert!(refused(fmt(v, length, standard)), "{v:?} {length} {standard}");
        }
        for length in [12, 30, -12] {
            let r = fmt_string(&time, length, STANDARD_FORMAT_0);
            assert!(refused_by_string(&r), "{length}: {r:?}");
        }
    }

    /// The cells of corpus PR 2601 run under language 1033 only, and only for the kinds and standard formats it measures.
    #[test]
    fn a_date_in_a_standard_format_takes_a_length_under_language_1033_only() {
        use crate::assumptions::Assumption::FormatLengthDateStandard;
        struct Language(i32);
        impl FormatCtx for Language {
            fn enum_name(&self, _: u32, _: i32) -> String {
                String::new()
            }
            fn language(&self) -> i32 {
                self.0
            }
        }
        let day = day_from_civil(2022, 1, 2);
        let date = Value::Date(day, false);
        assert_eq!(
            fmt_hits(&date, 6, 6),
            (Ok("220102".into()), vec![FormatLengthDateStandard])
        );
        // A positive length in formats 1 to 4 of a defined Date is pinned (corpus:"FLN Length Neighbors"/Date_Length_OtherFormats);
        // any other longer length of a measured kind and format runs under the assumption, not only the probe's own.
        assert_eq!(fmt_hits(&date, 30, 4).1, vec![]);
        assert_eq!(fmt_hits(&date, -30, 4).1, vec![FormatLengthDateStandard]);
        assert_eq!(
            fmt_hits(&Value::Date(0, false), 10, 4),
            (Ok(" ".repeat(10)), vec![FormatLengthDateStandard])
        );
        for language in [1030, 1031, 1036, 1053] {
            for (v, length, standard) in [(&date, 10, 6), (&date, -10, 1), (&Value::Date(0, false), 10, 6)] {
                let r = format_value(v, length, standard, &Language(language));
                assert!(refused(r), "{v:?} {standard} under {language}");
            }
        }
        // A kind or a standard format the probe does not measure: a closing Date in 3, 5 and 6 (no text is pinned without a
        // length) and in 4 and 7 (the runner knows none).
        for standard in [3, 4, 5, 6, 7] {
            let (r, hits) = fmt_hits(&Value::Date(day, true), 30, standard);
            assert!(refused(r) && hits.is_empty(), "{standard}");
        }
    }

    /// Under `CurrReport.FormatRegion` a length refuses, except for the values formatted as without the region.
    #[test]
    fn a_length_under_a_format_region_refuses() {
        let de = Ctx(Some("de-DE"));
        let dec = Value::Decimal(Decimal::new(15, 1));
        assert!(refused(format_value(&dec, 10, 0, &de)));
        assert_eq!(format_value(&dec, 0, 0, &de).unwrap(), "1,5");
        assert_eq!(format_value(&Value::Integer(42), 5, 0, &de).unwrap(), "   42");
        // A Date in a standard format of `DATE_STANDARD_CELLS`: `format_in_region` answers it, and nothing is marked.
        for date in [Value::Date(day_from_civil(2022, 1, 2), false), Value::Date(0, false)] {
            crate::assumptions::clear_hits();
            assert!(refused(format_value(&date, 6, 6, &de)), "{date:?}");
            assert!(crate::assumptions::take_hits().is_empty(), "{date:?}");
        }
    }
}
