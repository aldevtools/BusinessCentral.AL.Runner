//! CalcDate at the ends of the date range (0001-01-01 to 9999-12-31): which formulas raise "The date is not valid." (code
//! DateInvalid), and which results from the closing date C9999-12-31 stay closing dates. Each cell is pinned by
//! corpus:"LT DtT CalcDate A"/CalcDate_Text_Overload_Errors or by corpus:"LT DtT CalcDate Overflow"
//! (cited per cell as CalcDateOverflow.al:LINE), and the DateFormula cells measured by corpus PR 2002 (assumption
//! `calcdate-formula-calendar-ends`). Every other shape at the ends is refused.
//!
//! CalcDate at the ends of the date range: the cells that raise DateInvalid (bases 0001-01-01 and
//! 0001-01-02, a last step past the range) and the closing results from C9999-12-31; every other
//! shape there refuses. Entry points: `low_base`, `past_edge`, `first_day_result`, `closing_result`.

use super::{LAST_DAY, Term, Unit};
use crate::assumptions::Assumption;
use crate::native::{Signal, raise, unsupported};

/// The overload of CalcDate a call went through: a text formula (with or without a date) or a DateFormula.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum Overload {
    Text,
    Formula,
}

/// The date a CalcDate call counts from: its day number (1 = 0001-01-01) and whether it is a closing date.
#[derive(Debug, Clone, Copy)]
pub(super) struct Base {
    pub day: i32,
    pub closing: bool,
}

/// 0001-01-01 and 0001-01-02.
const FIRST_DAY: i32 = 1;
const SECOND_DAY: i32 = 2;

fn date_invalid<T>() -> Result<T, Signal> {
    crate::native::date_invalid()
}

/// A DateFormula cell that corpus PR 2002 measures and no merged case pins: DateInvalid, flagged.
fn date_invalid_assumed<T>() -> Result<T, Signal> {
    crate::assumptions::assume(Assumption::CalcDateFormulaCalendarEnds);
    date_invalid()
}

/// The literals 00010101D and 00010102D are no valid dates: evaluating one raises DateInvalid, so the days 1 and 2 reach no
/// value through a literal (assumption `date-literal-first-two-days`, corpus PR 2002 LowerEnd_Base00010101_EachStep and
/// LowerEnd_Base00010102_EachStep; 00010103D is valid, LowerEnd_Base00010103_EachStep). The one owner of this rule: the lowering of a
/// literal asks it.
pub fn literal_day_invalid(day: i32) -> bool {
    matches!(day, FIRST_DAY | SECOND_DAY)
}

/// `CalcDate('<+10000Y>', D)`: the year step is above 9999 and BC raises the "too large" formula error with the sign in the
/// message (code Evaluate; corpus:"LT DtT CalcDate Overflow"/CodeunitRun_OverflowCases_ReturnFalse, corpus:"LT DtT CalcDate Overflow"/TryFunction_OverflowCases_ReturnFalse, cases 4 and 9). Measured with the date omitted (Today) and with
/// Today: a defined date that is not a closing date and is after 0001-01-02, through the text overload. The undefined date
/// raised its own error before this runs; the low bases were refused by [`low_base`]; on a closing date the formula goes on to
/// [`past_edge`], which refuses it. Other numbers above 9999 also go on (refused past the range, a date inside it).
pub(super) fn year_step_too_large(formula: &str, base: Base, overload: Overload) -> Result<(), Signal> {
    let measured = matches!((formula, overload, base.closing), ("<+10000Y>", Overload::Text, false));
    if measured && base.day > SECOND_DAY {
        return raise(super::numbers::message("+10000Y"), "Evaluate");
    }
    Ok(())
}

/// CalcDate on the base 0001-01-01 or 0001-01-02 (a date, not a closing date, with a text formula): the measured formulas raise
/// DateInvalid, also those whose result is in range. Any other formula, overload or closing date on these two bases is refused.
/// `Ok(())` for every later base.
pub(super) fn low_base(terms: &[Term], base: Base, overload: Overload) -> Result<(), Signal> {
    use Term::{Edge, Step};
    use Unit::{Day, Year};
    if base.day > SECOND_DAY {
        return Ok(());
    }
    match (base.closing, overload, base.day, terms) {
        // corpus:"LT DtT CalcDate A"/CalcDate_Text_Overload_Errors (`<-1D>` from 0001-01-01).
        (false, Overload::Text, FIRST_DAY, [Step(Day, -1)]) => date_invalid(),
        // corpus:"LT DtT CalcDate Overflow"/CodeunitRun_BoundaryCases, corpus:"LT DtT CalcDate Overflow"/TryFunction_BoundaryCases (`<+0D>`, `<+1D>`, `<-CY>`) and corpus:"LT DtT CalcDate Overflow"/CodeunitRun_OverflowCases_ReturnFalse, corpus:"LT DtT CalcDate Overflow"/TryFunction_OverflowCases2_ReturnFalse (`<-1Y>`).
        (false, Overload::Text, FIRST_DAY, [Step(Day, 0 | 1) | Edge { unit: Year, end: false } | Step(Year, -1)]) => {
            date_invalid()
        }
        // corpus:"LT DtT CalcDate Overflow"/CodeunitRun_MinDateNeighbors, corpus:"LT DtT CalcDate Overflow"/TryFunction_MinDateNeighbors (`<+0D>`, `<-1D>`, `<-2D>` from 0001-01-02).
        (false, Overload::Text, SECOND_DAY, [Step(Day, -2..=0)]) => date_invalid(),
        // corpus-pr2002:"CalcDate Formula Overflow"/LowerEnd_Base00010102_EachStep (`<-1D>` from 0001-01-02, a DateFormula).
        (false, Overload::Formula, SECOND_DAY, [Step(Day, -1)]) => date_invalid_assumed(),
        _ => unsupported(
            "CalcDate on the base 0001-01-01 or 0001-01-02 with this formula, overload or a closing date (not measured)",
        ),
    }
}

/// The last term of `terms`, a step, took the date past 9999-12-31 (a positive step) or before 0001-01-01 (a negative one).
/// The measured cells raise DateInvalid; the rest stays refused.
pub(super) fn past_edge<T>(terms: &[Term], base: Base, overload: Overload) -> Result<T, Signal> {
    use Term::{Edge, Step};
    use Unit::{Day, Month, Quarter, Week, Year};
    match (base.closing, overload, terms) {
        // corpus:"LT DtT CalcDate A"/CalcDate_Text_Overload_Errors (`<1D>`), corpus:"LT DtT CalcDate A"/CalcDate_Text_Overload_Errors (`<1Y>` from 9999-01-01), corpus:"LT DtT CalcDate A"/CalcDate_Text_Overload_Errors (`<1M>`), corpus:"LT DtT CalcDate A"/CalcDate_Text_Overload_Errors (`<1W>`) from 9999-12-31.
        (false, Overload::Text, [Step(Day | Week | Month | Year, 1)]) => date_invalid(),
        // corpus:"LT DtT CalcDate A"/CalcDate_Text_Overload_Errors (`<-1Y>` from 0001-06-01).
        (false, Overload::Text, [Step(Year, -1)]) => date_invalid(),
        // corpus:"LT DtT CalcDate Overflow"/CodeunitRun_MinDateNeighbors, corpus:"LT DtT CalcDate Overflow"/TryFunction_MinDateNeighbors (`<+9999Y>` from Today). Other step sizes are not measured.
        (false, Overload::Text, [Step(Year, 9999)]) => date_invalid(),
        // corpus:"LT DtT CalcDate Overflow"/CodeunitRun_OverflowCases_ReturnFalse, corpus:"LT DtT CalcDate Overflow"/TryFunction_OverflowCases_ReturnFalse (`<CM+1D>` from 9999-12-31).
        (false, Overload::Text, [Edge { unit: Month, end: true }, Step(Day, 1)]) => date_invalid(),
        // corpus:"LT DtT CalcDate Overflow"/CodeunitRun_OverflowCases_ReturnFalse, corpus:"LT DtT CalcDate Overflow"/TryFunction_OverflowCases2_ReturnFalse (the DateFormula `<+1Y>` from 9999-12-31).
        (false, Overload::Formula, [Step(Year, 1)]) => date_invalid(),
        // corpus-pr2002:"CalcDate Formula Overflow"/DateFormula_PastLastDay, DateFormula_FromMidDecember9999 (a DateFormula whose last term is
        // a step of 1 in any unit, or `<CM+1D>`, past 9999-12-31).
        (
            false,
            Overload::Formula,
            [Step(Day | Week | Month | Quarter, 1)] | [Edge { unit: Month, end: true }, Step(Day, 1)],
        ) => date_invalid_assumed(),
        // corpus:"LT DtT CalcDate Overflow"/CodeunitRun_OverflowCases_ReturnFalse, corpus:"LT DtT CalcDate Overflow"/TryFunction_OverflowCases2_ReturnFalse (`<+1D>` from C9999-12-31).
        (true, Overload::Text, [Step(Day, 1)]) if base.day == LAST_DAY => date_invalid(),
        _ => unsupported("CalcDate result outside 0001-9999 (error text not pinned)"),
    }
}

/// A result of 0001-01-01 from a base after 0001-01-02 is not measured (from 0001-01-02, `<-1D>` raises DateInvalid,
/// corpus:"LT DtT CalcDate Overflow"/CodeunitRun_MinDateNeighbors): refused. Every other result in range is kept.
pub(super) fn first_day_result(day: i32) -> Result<(), Signal> {
    if day == FIRST_DAY {
        return unsupported("CalcDate result 0001-01-01 from a later base (not measured)");
    }
    Ok(())
}

/// Whether the result is a closing date: from C9999-12-31, the text formulas `<+0D>`, `<-1D>` and `<CY>` give closing dates
/// (corpus:"LT DtT CalcDate Overflow"/ClosingDate_Results_StayClosing). Every other result is a plain date, as before (not measured for other closing dates).
pub(super) fn closing_result(terms: &[Term], base: Base, overload: Overload) -> bool {
    use Term::{Edge, Step};
    base.closing
        && base.day == LAST_DAY
        && overload == Overload::Text
        && matches!(
            terms,
            [Step(Unit::Day, 0 | -1)
                | Edge {
                    unit: Unit::Year,
                    end: true
                }]
        )
}

#[cfg(test)]
mod tests {
    use crate::assumptions;
    use crate::format::day_from_civil;
    use crate::native::Signal;
    use crate::native::tests::{call, t};
    use crate::value::Value;

    fn date(y: i32, m: u32, d: u32) -> Value {
        Value::Date(day_from_civil(y, m, d), false)
    }
    fn closing(y: i32, m: u32, d: u32) -> Value {
        Value::Date(day_from_civil(y, m, d), true)
    }
    /// CalcDate with a text formula, and whether it marked any assumption.
    fn calc(formula: &str, base: Value) -> (Result<Value, Signal>, bool) {
        assumptions::clear_hits();
        let r = call("System.CalcDate#2", vec![t(formula), base]);
        (r, !assumptions::take_hits().is_empty())
    }
    #[track_caller]
    fn date_invalid(r: (Result<Value, Signal>, bool), assumed: bool) {
        match r {
            (Err(Signal::Error(e)), flag) => {
                assert_eq!(
                    (e.message.as_str(), e.code.as_str()),
                    ("The date is not valid.", "DateInvalid")
                );
                assert_eq!(flag, assumed, "assumption mark");
            }
            other => panic!("{other:?}"),
        }
    }
    #[track_caller]
    fn refused(r: (Result<Value, Signal>, bool)) {
        assert!(
            matches!(r, (Err(Signal::Unsupported(_)), false)),
            "{r:?} should be a refusal"
        );
    }

    #[test]
    fn the_calcdate_al_cells_raise() {
        // corpus:"LT DtT CalcDate A"/CalcDate_Text_Overload_Errors.
        date_invalid(calc("<1D>", date(9999, 12, 31)), false);
        date_invalid(calc("<1W>", date(9999, 12, 31)), false);
        date_invalid(calc("<1M>", date(9999, 12, 31)), false);
        date_invalid(calc("<1Y>", date(9999, 1, 1)), false);
        date_invalid(calc("<-1Y>", date(1, 6, 1)), false);
        date_invalid(calc("<-1D>", date(1, 1, 1)), false);
    }

    #[test]
    fn the_calcdate_overflow_cells_raise_unmarked() {
        // corpus:"LT DtT CalcDate Overflow"/CodeunitRun_OverflowCases_ReturnFalse, corpus:"LT DtT CalcDate Overflow"/CodeunitRun_BoundaryCases, corpus:"LT DtT CalcDate Overflow"/CodeunitRun_MinDateNeighbors.
        date_invalid(calc("<CM+1D>", date(9999, 12, 31)), false);
        date_invalid(calc("<+9999Y>", date(2026, 11, 13)), false);
        date_invalid(calc("<+1D>", closing(9999, 12, 31)), false);
        date_invalid(calc("<+0D>", date(1, 1, 1)), false);
        date_invalid(calc("<-CY>", date(1, 1, 1)), false);
        date_invalid(calc("<-2D>", date(1, 1, 2)), false);
        assumptions::clear_hits();
        let r = call(
            "System.CalcDate#1",
            vec![Value::DateFormula("<+1Y>".into()), date(9999, 12, 31)],
        );
        date_invalid((r, !assumptions::take_hits().is_empty()), false);
        let (r, flag) = calc("<+10000Y>", date(2026, 11, 13));
        let Err(Signal::Error(e)) = r else { panic!("{r:?}") };
        assert!(!flag && e.code == "Evaluate" && e.message.starts_with("The date formula '+10000Y' contains"));
    }

    #[test]
    fn closing_results_from_c9999_12_31_stay_closing_only_for_the_measured_formulas() {
        // corpus:"LT DtT CalcDate Overflow"/ClosingDate_Results_StayClosing.
        let last = day_from_civil(9999, 12, 31);
        assert!(matches!(calc("<-1D>", closing(9999, 12, 31)), (Ok(Value::Date(d, true)), false) if d == last - 1));
        assert!(matches!(calc("<CY>", closing(9999, 12, 31)), (Ok(Value::Date(d, true)), false) if d == last));
        // Not measured: the earlier answer, a plain date.
        assert!(matches!(
            calc("<-1M>", closing(9999, 12, 31)),
            (Ok(Value::Date(_, false)), false)
        ));
        let d = day_from_civil(2024, 1, 30);
        assert!(matches!(calc("<-1D>", closing(2024, 1, 31)), (Ok(Value::Date(x, false)), false) if x == d));
    }

    #[test]
    fn neighbors_inside_the_range_keep_their_answer() {
        let last = day_from_civil(9999, 12, 31);
        assert!(matches!(calc("<+1D>", date(9999, 12, 30)), (Ok(Value::Date(d, false)), false) if d == last));
        assert!(matches!(calc("<+1Y>", date(9998, 12, 31)), (Ok(Value::Date(d, false)), false) if d == last));
        let second = day_from_civil(1, 1, 2);
        assert!(matches!(calc("<-1D>", date(1, 1, 3)), (Ok(Value::Date(d, false)), false) if d == second));
    }

    #[test]
    fn plus_10000y_on_the_undefined_date_keeps_the_undefined_date_error() {
        let (r, flag) = calc("<+10000Y>", Value::Date(0, false));
        let Err(Signal::Error(e)) = r else { panic!("{r:?}") };
        assert_eq!(e.code, "Argument");
        assert!(
            !flag
                && e.message
                    .starts_with("You cannot base a date calculation on an undefined date.")
        );
    }

    #[test]
    fn shapes_not_measured_are_refused() {
        // Other formulas, a closing date or the DateFormula overload on the base 0001-01-01 or 0001-01-02.
        refused(calc("<CM>", date(1, 1, 1)));
        refused(calc("<+1D>", date(1, 1, 2)));
        refused(calc("<-1D>", closing(1, 1, 2)));
        let r = call(
            "System.CalcDate#1",
            vec![Value::DateFormula("<+0D>".into()), date(1, 1, 1)],
        );
        assert!(matches!(r, Err(Signal::Unsupported(_))), "{r:?}");
        // A result of 0001-01-01 from a later base.
        refused(calc("<-2D>", date(1, 1, 3)));
        // Past the range: a quarter step, a step that is not the last term, a number above 9999, other closing dates, a
        // negative step of days, and a DateFormula other than `<+1Y>`.
        refused(calc("<+1Q>", date(9999, 12, 31)));
        refused(calc("<+1D-1D>", date(9999, 12, 31)));
        refused(calc("<+10001Y>", date(2026, 11, 13)));
        // Step sizes not measured past the range (only 1, pinned, and `<+9999Y>`).
        refused(calc("<+2D>", date(9999, 12, 30)));
        refused(calc("<+2W>", date(9999, 12, 30)));
        refused(calc("<+2M>", date(9999, 11, 15)));
        refused(calc("<+2Y>", date(9998, 6, 1)));
        refused(calc("<+9999D>", date(9999, 12, 31)));
        // `<+10000Y>` on a base not measured: a closing date and 0001-01-01 refuse.
        refused(calc("<+10000Y>", closing(2024, 1, 31)));
        refused(calc("<+10000Y>", date(1, 1, 1)));
        refused(calc("<+2D>", closing(9999, 12, 30)));
        refused(calc("<+1M>", closing(9999, 12, 31)));
        refused(calc("<-5D>", date(1, 1, 3)));
        // The DateFormula overload: a step size not measured, a closing date base, and the base 0001-01-01.
        for (f, base) in [
            ("<+2D>", date(9999, 12, 30)),
            ("<+1D>", closing(9999, 12, 31)),
            ("<+1D-1D>", date(9999, 12, 31)),
            ("<-2D>", date(1, 1, 2)),
            ("<-1D>", date(1, 1, 1)),
            ("<-1D>", closing(1, 1, 2)),
        ] {
            let r = call("System.CalcDate#1", vec![Value::DateFormula(f.into()), base]);
            assert!(matches!(r, Err(Signal::Unsupported(_))), "{f}: {r:?}");
        }
    }

    /// CalcDate with a DateFormula, and whether it marked `calcdate-formula-calendar-ends`.
    fn calc_formula(formula: &str, base: Value) -> (Result<Value, Signal>, bool) {
        assumptions::clear_hits();
        let r = call("System.CalcDate#1", vec![Value::DateFormula(formula.into()), base]);
        (r, !assumptions::take_hits().is_empty())
    }

    #[test]
    fn the_dateformula_cells_of_corpus_pr_2002_raise_flagged() {
        // corpus-pr2002:"CalcDate Formula Overflow"/DateFormula_PastLastDay, DateFormula_FromMidDecember9999.
        for f in ["<1D>", "<1W>", "<1M>", "<1Q>", "<CM+1D>"] {
            date_invalid(calc_formula(f, date(9999, 12, 31)), true);
        }
        for f in ["<1M>", "<1Q>", "<CM+1D>"] {
            date_invalid(calc_formula(f, date(9999, 12, 15)), true);
        }
        // `<1Y>` is pinned from 9999-12-31 (the earlier cell, unmarked); from 9999-12-15 it takes the same cell.
        date_invalid(calc_formula("<1Y>", date(9999, 12, 31)), false);
        date_invalid(calc_formula("<1Y>", date(9999, 12, 15)), false);
        // LowerEnd_Base00010102_EachStep: `<-1D>` from 0001-01-02.
        date_invalid(calc_formula("<-1D>", date(1, 1, 2)), true);
    }

    #[test]
    fn the_dateformula_controls_stay_in_range_unmarked() {
        // corpus-pr2002:"CalcDate Formula Overflow"/DateFormula_FromMidDecember9999, DateFormula_OntoLastDay, LowerEnd_Base00010103_EachStep.
        let last = day_from_civil(9999, 12, 31);
        let day = |m: u32, d: u32| day_from_civil(9999, m, d);
        assert!(
            matches!(calc_formula("<1D>", date(9999, 12, 15)), (Ok(Value::Date(x, false)), false) if x == day(12, 16))
        );
        assert!(
            matches!(calc_formula("<1M>", date(9999, 11, 15)), (Ok(Value::Date(x, false)), false) if x == day(12, 15))
        );
        assert!(matches!(calc_formula("<CM>", date(9999, 12, 15)), (Ok(Value::Date(x, false)), false) if x == last));
        assert!(matches!(calc_formula("<1Y>", date(9998, 12, 31)), (Ok(Value::Date(x, false)), false) if x == last));
        let second = day_from_civil(1, 1, 2);
        assert!(matches!(calc_formula("<-1D>", date(1, 1, 3)), (Ok(Value::Date(x, false)), false) if x == second));
    }
}
