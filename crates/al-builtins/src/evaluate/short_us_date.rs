//! `Evaluate` into a Date or DateTime local variable or parameter (`System.EvaluateDateVariable#1`, lowered in al-sema
//! `lower/evaluate_id.rs`), without a number or with number 0, in an en-US session: a short US date with a time after it, and
//! the last error a rejected text leaves when the result is used (corpus:"FE ShortUsDate Tests"; al-runner issues 8643 and
//! 8644). The cells [`pinned`] leaves out rest on assumption `evaluate-date-variable-time-dropped`; where the readers of
//! `evaluate.rs` reject the text too ([`readers_answer`]), only the last error does, and the statement form is theirs. Excepted
//! are the cells `first_probe` names there, whose result rests on the entry too: ` 12:00 PM` after a date that names no day, with
//! a day from 01 to 31; and, but for such a date, into a DateTime `mm/dd/yy` with ` 13:00 PM`, ` 25:00` or `T12:00`, and into a
//! Date `mm/dd/yy` with every tail but ` 25:00`, and `m/d/yy` and `mm/dd/yyyy` with ` 12:00 PM` or ` 1:20 AM`. Every other
//! text, target, number and language keeps those readers. Entry points: `measured`, `read` (by `evaluate_with_max`).

use super::{Parsed, date, datetime};
use crate::assumptions::{Assumption, HitBits, assume};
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
/// rejects it (`13/01/25`, `00/01/25`, `02/30/25`, `01/00/25`, `01/32/25`). The other digit forms are not measured with such a day.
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

/// The cells of the `EveryTimeTail` tests (corpus PR 2879, format-evaluate/EvalShortUsDate.al) `evaluate.rs` does not answer.
fn cell(datetime: bool, ret_used: bool, s: &Shape) -> Option<Cell> {
    // A day that does not exist in another digit form, and a four-digit year no two-digit year can name (the tests have 2025),
    // keep the readers of `evaluate.rs`. A Date with these two tails was measured first: such a day is refused there ([`read`]).
    let first_cells = !datetime && matches!(s.tail, Tail::Pm1200 | Tail::Am0120);
    let near_year = s.form != DateForm::FourDigitYear || matches!(s.date.get(6..8), Some("19" | "20"));
    if !first_cells && (!near_year || (s.form != DateForm::TwoDigits && not_a_day(s.date))) {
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

/// Whether the day of `mm/dd/yy` is one the pinned rejected dates have: 01 to 31.
fn pinned_day(s: &Shape) -> bool {
    s.date.get(3..5).is_some_and(|day| ("01"..="31").contains(&day))
}

/// Whether the readers of `evaluate.rs` give BC's answer for the rejected text of `cell`: false with the result used, else the
/// same error. The result is then no assumption, only the last error a used result leaves.
fn readers_answer(is_datetime: bool, ret_used: bool, s: &Shape, cell: &Cell, text: &str) -> bool {
    // The cells of the first probe, which the pinned tests hold in part: the entry marks their result.
    let two_digits = s.form == DateForm::TwoDigits;
    let first_probe = match (is_datetime, s.tail) {
        (_, Tail::None) => false,
        (_, Tail::Pm1200) if s.bad && pinned_day(s) => true,
        _ if s.bad && pinned_day(s) => false,
        (true, Tail::Pm1300 | Tail::H2500 | Tail::T1200) => two_digits,
        (true, _) | (false, Tail::H2500) => false,
        (false, Tail::Pm1200 | Tail::Am0120) => true,
        (false, _) => two_digits,
    };
    if first_probe {
        return false;
    }
    let read = match is_datetime {
        true => datetime(text, 0, None),
        false => date(text, 0, None, None, true),
    };
    match (cell, read) {
        (Cell::DateOnly, _) => false,
        (_, Ok(Parsed::Rejected)) => ret_used || matches!(cell, Cell::LastError(_)),
        (_, Ok(Parsed::RejectedWith(..))) => ret_used,
        _ => false,
    }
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
    if !ret_used && !pinned(datetime, ret_used, &s) && readers_answer(datetime, ret_used, &s, &c, text) {
        return None;
    }
    Some((s, c))
}

/// Whether `text` is a measured cell for a target of this kind (`datetime`: a DateTime, else a Date), in the en-US session of the
/// probe: GlobalLanguage 1033 and no `CurrReport.FormatRegion` set in a report (every date cell depends on the region).
pub(super) fn measured(c: &dyn Ctx, datetime: bool, text: &str) -> bool {
    crate::format::en_us_session(c) && measured_cell(datetime, c.ret_used(), text).is_some()
}

/// The reading of a text [`measured`] took. The text of a last error left by a used result is the assumption's in every cell:
/// the pinned tests read its code alone. Where only the last error of a cell is the assumption's, every reader of it marks the entry.
pub(super) fn read(c: &mut dyn Ctx, datetime: bool, text: &str) -> Result<Parsed, Signal> {
    let ret_used = c.ret_used();
    let Some((s, cell)) = measured_cell(datetime, ret_used, text) else {
        return unsupported(format!("Evaluate of `{text}` outside the shapes of corpus PR 2879"));
    };
    let marks = match pinned(datetime, ret_used, &s) {
        true => Marks::Text,
        false if readers_answer(datetime, ret_used, &s, &cell, text) => Marks::LastError,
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
            (true, false, "1/4/25 13:00 PM", false),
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
