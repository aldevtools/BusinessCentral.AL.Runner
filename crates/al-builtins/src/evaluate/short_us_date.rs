//! `Evaluate` into a Date or DateTime local variable or parameter (`System.EvaluateDateVariable#1`, lowered in al-sema
//! `lower/evaluate_id.rs`), without a number or with number 0, 1 or 2, in an en-US session: a short US date with a time after
//! it, and the last error a rejected text leaves when the result is used (corpus:"FE ShortUsDate Tests"; al-runner issues 8643
//! and 8644). The cells [`pinned`] leaves out rest on assumption `evaluate-date-variable-time-dropped`; where the readers of
//! `evaluate.rs` reject the text too ([`readers_answer`]), only the last error does, and the statement form is theirs. Every
//! other text, target, number and language keeps those readers. Entry points: `takes`, `read` (by `evaluate_with_max`).

use super::{Parsed, date, datetime};
use crate::assumptions::{Assumption, HitBits, assume, with_marks_apart};
use crate::native::{AlError, Ctx, Signal, unsupported};
use crate::value::Value;

/// What follows the date part of a measured text: exactly the tails the probe measured, each one text (a blank before it,
/// except `T12:00`).
#[derive(Clone, Copy, PartialEq)]
enum Tail {
    /// Nothing.
    None,
    /// ` 12:00 PM`.
    Pm1200,
    /// ` 12:00 AM`.
    Am1200,
    /// ` 1:20 AM`.
    Am0120,
    /// ` 13:00 PM`.
    Pm1300,
    /// `  12:00 PM` (two blanks).
    TwoBlanksPm1200,
    /// ` 23:59:59`.
    Seconds2359,
    /// ` 25:00`.
    H2500,
    /// ` noon`.
    Noon,
    /// `T12:00`.
    T1200,
}

/// The digits of a measured date part.
#[derive(Clone, Copy, PartialEq)]
enum DateForm {
    /// `mm/dd/yy`.
    TwoDigits,
    /// `m/d/yy`.
    OneDigit,
    /// `mm/dd/yyyy`.
    FourDigitYear,
}

/// A measured text: the date part, its digits and its tail. `bad`: `mm/dd/yy` names no day in the measured way (below).
struct Shape<'a> {
    date: &'a str,
    form: DateForm,
    bad: bool,
    tail: Tail,
}

fn digits(s: &str, n: usize) -> bool {
    s.len() == n && s.bytes().all(|b| b.is_ascii_digit())
}

fn tail_of(rest: &str) -> Option<Tail> {
    Some(match rest {
        "" => Tail::None,
        " 12:00 PM" => Tail::Pm1200,
        " 12:00 AM" => Tail::Am1200,
        " 1:20 AM" => Tail::Am0120,
        " 13:00 PM" => Tail::Pm1300,
        "  12:00 PM" => Tail::TwoBlanksPm1200,
        " 23:59:59" => Tail::Seconds2359,
        " 25:00" => Tail::H2500,
        " noon" => Tail::Noon,
        "T12:00" => Tail::T1200,
        _ => return None,
    })
}

fn shape(text: &str) -> Option<Shape<'_>> {
    let end = text.find([' ', 'T']).unwrap_or(text.len());
    let (date, rest) = text.split_at(end);
    let p: Vec<&str> = date.split('/').collect();
    let [m, d, y] = p.as_slice() else {
        return None;
    };
    let lens = (m.len(), d.len(), y.len());
    if !(digits(m, lens.0) && digits(d, lens.1) && digits(y, lens.2)) {
        return None;
    }
    let form = match lens {
        (2, 2, 2) => DateForm::TwoDigits,
        (1, 1, 2) => DateForm::OneDigit,
        (2, 2, 4) => DateForm::FourDigitYear,
        _ => return None,
    };
    Some(Shape {
        date,
        form,
        bad: form == DateForm::TwoDigits && not_a_day(date),
        tail: tail_of(rest)?,
    })
}

/// Whether `mm/dd/yy` names no day: the Date reader of `evaluate.rs` (which owns the two-digit year and the month lengths)
/// rejects it. Measured: month 00, 13, 14 and 99, day 00, 32, 33 and 99, 02/30 and 04/31, and a month with a day of these
/// (corpus PR 2879, corpus PR NEWPR). The other digit forms are not measured with such a day.
fn not_a_day(date: &str) -> bool {
    matches!(super::date(date, 0, None, None, true), Ok(Parsed::Rejected))
}

/// What a measured text does; `None`: the readers of `evaluate.rs` answer it.
enum Cell {
    /// The date part reads, the tail is not read: the Date, or the DateTime at midnight.
    DateOnly,
    /// Rejected with `The date is not valid.` in both call forms.
    DateInvalid,
    /// Rejected; the statement form raises the type's own error, the form with a used result leaves this one.
    LastError(LastError),
}

/// The error a rejected text leaves when the result is used: the one of the reader that failed.
#[derive(Clone, Copy)]
enum LastError {
    /// The Date error that quotes the whole text.
    WholeText,
    /// The Date error that quotes the date part.
    DatePart,
    /// The Time error that quotes the tail.
    Tail,
}

/// The cells of the `EveryTimeTail` tests (EvalShortUsDate.al, corpus PR 2879, corpus PR NEWPR) `evaluate.rs` does not answer.
fn cell(datetime: bool, ret_used: bool, s: &Shape) -> Option<Cell> {
    // A day that does not exist in another digit form and a year outside the measured ones keep the readers of `evaluate.rs`.
    // A Date with these two tails was measured first, in any year: a day that does not exist is refused there ([`read`]).
    let first_cells = !datetime && matches!(s.tail, Tail::Pm1200 | Tail::Am0120);
    if !first_cells && (!measured_year(s) || (s.form != DateForm::TwoDigits && not_a_day(s.date))) {
        return None;
    }
    if s.bad {
        return Some(Cell::LastError(match (datetime, s.tail) {
            // The statement form without a tail is pinned already (corpus:"FE ShortUsDate Tests"/Date_Statement_NoNumber,
            // corpus:"FE ShortUsDate Tests"/DateTime_Statement_NoNumber: `evaluate.rs` answers it).
            (_, Tail::None) if !ret_used => return None,
            (false, _) | (true, Tail::None | Tail::T1200) => LastError::WholeText,
            (true, Tail::H2500) => LastError::Tail,
            (true, _) => LastError::DatePart,
        }));
    }
    match (datetime, s.tail) {
        (_, Tail::None) => None,
        (true, Tail::Pm1300) => Some(Cell::DateInvalid),
        (true, Tail::H2500) => Some(Cell::LastError(LastError::Tail)),
        (true, Tail::T1200) => Some(Cell::DateOnly),
        // A time that reads, and `noon`, which leaves no last error.
        (true, _) => None,
        // `hh:mm` after a blank is pinned (date_forms `dropped_suffix`, corpus:"LT FM Eval Date"/Evaluate_Date_5).
        (false, Tail::H2500) => None,
        (false, _) => Some(Cell::DateOnly),
    }
}

/// Whether the year is a measured one: 1899, 1900, 1999, 2000, 2025, 2099 and 2100 read alike (corpus PR 2879, corpus PR NEWPR),
/// and a year of two digits is one of 1950 to 2049 (`two_digit_year`).
fn measured_year(s: &Shape) -> bool {
    s.form != DateForm::FourDigitYear || s.date.get(6..).is_some_and(|year| ("1899"..="2100").contains(&year))
}

/// Whether the day of `mm/dd/yy` is one the pinned rejected dates have: 01 to 31.
fn pinned_day(s: &Shape) -> bool {
    s.date.get(3..5).is_some_and(|day| ("01"..="31").contains(&day))
}

/// Whether the readers of `evaluate.rs` give BC's answer for the rejected text of `cell` by themselves, with no assumption:
/// false with the result used, else the same error. Only the last error a used result leaves is then the entry's. ` 12:00 PM`
/// after a date that names no day, with a day from 01 to 31, is not among them: the entry has always marked that result.
fn readers_answer(is_datetime: bool, s: &Shape, cell: &Cell, text: &str) -> bool {
    if s.bad && s.tail == Tail::Pm1200 && pinned_day(s) {
        return false;
    }
    let (read, marks) = with_marks_apart(|| match is_datetime {
        true => datetime(text, 0, None),
        false => date(text, 0, None, None, true),
    });
    marks == HitBits::EMPTY && matches!(cell, Cell::LastError(_)) && matches!(read, Ok(Parsed::Rejected))
}

/// Whether the corpus pins this measured cell; the others rest on `evaluate-date-variable-time-dropped`.
fn pinned(datetime: bool, ret_used: bool, s: &Shape) -> bool {
    match (s.form, s.tail) {
        // corpus:"FE ShortUsDate Tests"/Date_WithTime_NoNumber_Return `1/4/25 1:20 AM`, `01/04/2025 12:00 PM`.
        (DateForm::OneDigit, tail) => ret_used && tail == Tail::Am0120,
        (DateForm::FourDigitYear, tail) => ret_used && tail == Tail::Pm1200,
        // corpus:"FE ShortUsDate Tests"/Date_ShortDate_NoNumber_Return, corpus:"FE ShortUsDate Tests"/DateTime_ShortDate_NoNumber_Return.
        // Day 0 and a day past 31 are not among them.
        (DateForm::TwoDigits, Tail::None) => !s.bad || pinned_day(s),
        // `13/04/25 12:00 PM`: a month past 12, in both call forms and into both types.
        (DateForm::TwoDigits, tail) if s.bad => {
            tail == Tail::Pm1200 && pinned_day(s) && s.date.get(..2).is_some_and(|month| month > "12")
        }
        // corpus:"FE ShortUsDate Tests"/DateTime_WithTime_NoNumber_Return; the statement form of `25:00` only
        // (corpus:"FE ShortUsDate Tests"/DateTime_Statement_NoNumber).
        (DateForm::TwoDigits, tail) if datetime => ret_used || tail == Tail::H2500,
        // corpus:"FE ShortUsDate Tests"/Date_WithTime_NoNumber_Return holds every tail but ` 1:20 AM`, the statement form
        // (corpus:"FE ShortUsDate Tests"/Date_Statement_NoNumber) `12:00 PM` and `noon`.
        (DateForm::TwoDigits, tail) if ret_used => tail != Tail::Am0120,
        (DateForm::TwoDigits, tail) => matches!(tail, Tail::Pm1200 | Tail::Noon),
    }
}

fn measured_cell(datetime: bool, ret_used: bool, text: &str) -> Option<(Shape<'_>, Cell)> {
    let s = shape(text)?;
    let c = cell(datetime, ret_used, &s)?;
    if !ret_used && !pinned(datetime, ret_used, &s) && readers_answer(datetime, &s, &c, text) {
        return None;
    }
    Some((s, c))
}

/// Whether `text` is a measured cell for a target of this kind (`datetime`: a DateTime, else a Date), in the en-US session of the
/// probe: GlobalLanguage 1033 and no `CurrReport.FormatRegion` set in a report (every date cell depends on the region).
pub(super) fn measured(c: &dyn Ctx, datetime: bool, text: &str) -> bool {
    crate::format::en_us_session(c) && measured_cell(datetime, c.ret_used(), text).is_some()
}

/// Whether `evaluate_with_max` reads `text` here with the format number `number`: every [`measured`] text without a number
/// or with 0. The numbers 1 and 2 read as 0 (assumption `evaluate-format-one-two`; corpus PR NEWPR compares them over these
/// texts); a Date text the default reader answers by itself stays there, unmarked: one with no time
/// (corpus:"LT DtT Evaluate"/Date_Other_Formats) or a rejected one.
pub(super) fn takes(c: &dyn Ctx, number: Option<&Value>, datetime: bool, text: &str) -> bool {
    if !measured(c, datetime, text) {
        return false;
    }
    match number {
        None | Some(Value::Integer(0)) => true,
        Some(Value::Integer(1 | 2)) if datetime || !default_reader_answers_date(c.ret_used(), text) => {
            assume(Assumption::EvaluateFormatOneTwo);
            true
        }
        _ => false,
    }
}

/// Whether the readers of `evaluate.rs` answer a Date text [`measured`] took, but for its last error.
fn default_reader_answers_date(ret_used: bool, text: &str) -> bool {
    measured_cell(false, ret_used, text)
        .is_none_or(|(s, cell)| s.tail == Tail::None || readers_answer(false, &s, &cell, text))
}

/// The reading of a text [`measured`] took. The text of a last error left by a used result is the assumption's in every cell:
/// the pinned tests read its code alone. Where only the last error of a cell is the assumption's, every reader of it marks the entry.
pub(super) fn read(c: &mut dyn Ctx, datetime: bool, text: &str) -> Result<Parsed, Signal> {
    let ret_used = c.ret_used();
    let Some((s, cell)) = measured_cell(datetime, ret_used, text) else {
        return unsupported(format!("Evaluate of `{text}` outside the shapes of EvalShortUsDate.al"));
    };
    let marks = match pinned(datetime, ret_used, &s) {
        true => Marks::Text,
        false if readers_answer(datetime, &s, &cell, text) => Marks::LastError,
        false => {
            assume(Assumption::EvaluateDateVariableTimeDropped);
            Marks::Text
        }
    };
    Ok(match cell {
        Cell::DateOnly => match date(s.date, 0, c.today_day(), c.work_date_day(), true)? {
            Parsed::Value(Value::Date(d, false)) if datetime => Parsed::Value(super::date_start(d)),
            p @ Parsed::Value(Value::Date(_, false)) => p,
            _ => return unsupported(format!("Evaluate of `{text}`: a date part not measured")),
        },
        Cell::DateInvalid if ret_used => used_error("The date is not valid.".into(), "DateInvalid", marks),
        Cell::DateInvalid => Parsed::RejectedWith("The date is not valid.", "DateInvalid"),
        Cell::LastError(e) => used_error(
            match e {
                LastError::WholeText => super::date_error_text(text),
                LastError::DatePart => super::date_error_text(s.date),
                LastError::Tail => {
                    let tail = &text[s.date.len()..];
                    format!("The value \"{tail}\" can't be evaluated into type Time.")
                }
            },
            "Evaluate",
            marks,
        ),
    })
}

/// Which readers of the last error a used result leaves mark the entry: those of its text, or every one.
#[derive(Clone, Copy)]
enum Marks {
    Text,
    LastError,
}

fn used_error(message: String, code: &str, marks: Marks) -> Parsed {
    let entry = HitBits::EMPTY.with(Assumption::EvaluateDateVariableTimeDropped);
    let (read_hits, text_hits) = match marks {
        Marks::Text => (HitBits::EMPTY, entry),
        Marks::LastError => (entry, HitBits::EMPTY),
    };
    Parsed::RejectedUsedError(Box::new(AlError {
        message,
        code: code.into(),
        read_hits,
        text_hits,
        ..Default::default()
    }))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::native::tests::TestCtx;

    fn is_measured(datetime: bool, text: &str) -> bool {
        measured(&TestCtx::default(), datetime, text)
    }

    /// Each cell is one measured text: the neighbors keep the readers of `evaluate.rs`.
    #[test]
    fn only_the_measured_texts_are_cells() {
        for (datetime, text) in [
            (true, "01/04/25 13:00 PM"),
            (true, "01/04/25 25:00"),
            (true, "01/04/25T12:00"),
            (false, "01/04/25 12:00 PM"),
            (false, "01/04/25 1:20 AM"),
            (false, "1/4/25 12:00 PM"),
            (false, "01/04/2025 1:20 AM"),
            (false, "13/04/25 12:00 PM"),
            (false, "01/04/2025 12:00 AM"),
            (false, "13/04/25 1:20 AM"),
            (true, "01/32/25"),
            (true, "01/99/25T12:00"),
            (false, "99/04/25 noon"),
            (false, "01/04/1899 noon"),
            (true, "01/04/2100T12:00"),
        ] {
            assert!(is_measured(datetime, text), "{text}");
        }
        for (datetime, text) in [
            (true, "01/04/25 24:00"),
            (true, "01/04/25 23:00 PM"),
            (true, "01/04/25 13:30 PM"),
            (true, "01/04/25 25:30"),
            (true, "01/04/25T25:00"),
            (true, "01/04/25T11:00"),
            (false, "1/04/2025 11:59 PM"),
            (false, "01/4/2025 12:00 PM"),
            (false, "1/4/25 11:59 PM"),
            (false, "01/04/25 11:59 PM"),
            (false, "01/04/25 13:00 AM"),
            (false, "13/04/2025 noon"),
            (true, "13/04/2025 25:00"),
            (true, "0/1/25"),
            (false, "01/04/1700 noon"),
            (false, "01/04/1898 noon"),
            (true, "01/04/2101T12:00"),
            (true, "01/04/0000T12:00"),
        ] {
            assert!(!is_measured(datetime, text), "{text}");
        }
    }

    /// A pinned cell runs clean, and so does one the readers of `evaluate.rs` reject too; another is marked.
    #[test]
    fn a_cell_without_a_pin_is_marked_unless_the_readers_answer_it() {
        use crate::assumptions::take_hits;
        for (datetime, statement, text, marked) in [
            (false, false, "01/04/25 noon", false),
            (false, true, "01/04/25 noon", false),
            (false, true, "01/04/25 1:20 AM", true),
            (false, false, "01/04/25 1:20 AM", true),
            (false, false, "1/4/25 1:20 AM", false),
            (false, false, "1/4/25 12:00 PM", true),
            (false, true, "1/4/25 1:20 AM", true),
            (false, false, "01/04/2025 12:00 PM", false),
            (false, false, "01/04/2025 1:20 AM", true),
            (false, false, "02/30/25", false),
            (true, false, "00/01/25", false),
            (false, false, "13/04/25 12:00 PM", false),
            (false, false, "13/04/25 noon", true),
            (false, false, "13/04/25 25:00", false),
            (true, false, "13/04/25T12:00", true),
            (false, false, "13/32/25 12:00 PM", true),
            (false, false, "01/32/25", false),
            (true, false, "01/32/25", false),
            (true, false, "13/04/25 1:20 AM", false),
            (true, false, "13/32/25 12:00 PM", false),
            (true, false, "1/4/25 25:00", false),
            (true, false, "1/4/25 13:00 PM", true),
            (true, false, "01/32/25 25:00", false),
            (true, false, "01/00/25 13:00 PM", false),
            (true, false, "01/32/25T12:00", true),
            (true, true, "1/4/25 13:00 PM", true),
            (true, true, "13/04/25 12:00 PM", false),
            (false, false, "02/30/25 12:00 PM", true),
            (true, false, "00/01/25 12:00 PM", true),
            (true, false, "01/04/25T12:00", false),
            (true, true, "01/04/25T12:00", true),
            (true, false, "01/04/25 13:00 PM", false),
            (true, true, "01/04/25 25:00", false),
        ] {
            let mut ctx = TestCtx::default();
            ctx.result_ignored = statement;
            take_hits();
            assert!(read(&mut ctx, datetime, text).is_ok(), "{text}");
            let hit = take_hits().contains(&Assumption::EvaluateDateVariableTimeDropped);
            assert_eq!(hit, marked, "{datetime} {statement} {text}");
        }
    }

    /// The statement form of a text the readers of `evaluate.rs` reject with BC's error is theirs.
    #[test]
    fn a_statement_the_readers_answer_is_no_cell() {
        let mut ctx = TestCtx::default();
        ctx.result_ignored = true;
        for (datetime, text) in [
            (false, "13/04/25 25:00"),
            (true, "13/04/25 1:20 AM"),
            (true, "13/04/25 25:00"),
            (true, "01/32/25 25:00"),
            (true, "01/00/25 13:00 PM"),
            (true, "1/4/25 25:00"),
            (true, "01/04/2025 25:00"),
        ] {
            assert!(!measured(&ctx, datetime, text), "{text}");
        }
    }

    /// The last error a used result leaves names what the failing reader read, and its text marks the entry when it is read.
    #[test]
    fn the_last_error_of_a_used_result_quotes_what_was_read() {
        for (datetime, text, code, quoted) in [
            (false, "01/32/25 noon", "Evaluate", "Date '01/32/25 noon'"),
            (true, "01/32/25 noon", "Evaluate", "Date '01/32/25'"),
            (true, "13/04/25T12:00", "Evaluate", "Date '13/04/25T12:00'"),
            (true, "13/04/25 25:00", "Evaluate", "\" 25:00\""),
            (true, "01/04/25 13:00 PM", "DateInvalid", "The date is not valid."),
        ] {
            let Ok(Parsed::RejectedUsedError(e)) = read(&mut TestCtx::default(), datetime, text) else {
                panic!("{text}");
            };
            assert!(e.code == code && e.message.contains(quoted), "{text}: {}", e.message);
            assert!((e.text_hits | e.read_hits) != HitBits::EMPTY);
        }
    }

    /// A text outside the cells is refused by `read` as well (a caller that skipped `measured`).
    #[test]
    fn read_refuses_a_text_that_is_not_a_cell() {
        let mut ctx = TestCtx::default();
        assert!(matches!(
            read(&mut ctx, true, "01/04/25 24:00"),
            Err(Signal::Unsupported(_))
        ));
    }
}
