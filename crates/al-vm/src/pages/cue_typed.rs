//! Typed reads and `AssertEquals` of a TestPage control in a cuegroup, and its Value on a page without a row. BC holds a whole number
//! for such a control: 0 for each type whose Value shows `0` (cue_value.rs), an Option's or an Enum's ordinal, the Integer itself; a
//! Decimal stays a Decimal and a label its caption. So `AsInteger` of a Text is 0 whatever the row holds, `AsBoolean` of a Boolean
//! raises "Source: Int32", and `AssertEquals` compares with the shown text (`0`, `999+`).
//!
//! Measured by corpus-pr2898:"LT CTR Cue Typed Reads" for a stored row, a row of blank values and no row, on a Card, a CardPart, a
//! ListPart, a List and a Document opened as a TestPage of their own and on a CardPart a Card shows, for each type in a wide cuegroup
//! on a Card, and on a Card and a List for a filter no row matches and a new row; for a page variable by
//! corpus-pr2890:"LT GFI Other Kinds Tests"/CueSourcesCard_VarBool_AsBoolean and the tests around it. All of it runs under the assumption `cuegroup-typed-reads`.
//! In any other place the control keeps its own value.

use super::cue_value::{cue_type_measured, is_longer_than_a_cue_shows};
use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::iso;
use al_builtins::page_op::PageMethod as M;

/// How a page the test opened with OpenView came to show no row, kept as the test's calls go (`PageState::no_row_by`).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum NoRowBy {
    /// The open found none.
    #[default]
    Open,
    /// The open found none, and the test then set one filter (corpus-pr2898:"LT CTR Cue Typed Reads"/Card_FilterOnNoRow_Value).
    FilterOverNone,
    /// The page showed a row, and the test's one filter left none.
    Filter,
    /// A step no test measures: a second filter, a move, an action or any other call that does not only read.
    Unmeasured,
}

/// The test makes `call` on the page of `s`.
pub(super) fn note_no_row_call(s: &mut PageState, call: TestCall) {
    if Session::call_only_reads(call) {
        return;
    }
    s.no_row_by = match (call, s.no_row_by) {
        (TestCall::Other(M::SetFilter), NoRowBy::Open) if s.cursor == Cursor::None => NoRowBy::FilterOverNone,
        (TestCall::Other(M::SetFilter), NoRowBy::Open) => NoRowBy::Filter,
        _ => NoRowBy::Unmeasured,
    };
}

/// The text of what `cue_held_without_row` gives.
pub(super) fn held_text(held: &Value) -> String {
    match held {
        Value::Text(_) => String::new(),
        _ => "0".into(),
    }
}

/// `held` converted by a typed read of a page without a row; `None` where that is the blank value the read gives anyway, as the
/// number 0 is of a Date (corpus-pr2898:"LT CTR Cue Typed Reads"/Card_NoRow_AsDate).
pub(super) fn held_without_row_as(held: Value, to: &RtType) -> Option<Result<Value, Signal>> {
    if matches!(held, Value::Integer(0)) && zero_is_blank(to) {
        return None;
    }
    assume(Assumption::CuegroupTypedReads);
    Some(super::control_as::control_value_as(held, to))
}

/// Whether a typed read gives the blank value of `to` for the number 0.
fn zero_is_blank(to: &RtType) -> bool {
    matches!(to, RtType::Integer | RtType::Decimal | RtType::Date | RtType::Time)
}

/// The number `n` read as a Date, for the numbers that were read (corpus-pr2898:"LT CTR Cue Typed Reads"/Card_AsDate_Numbers and
/// Card_LongIntegers_AsDate). How BC makes a date of any other is not known.
fn date_of(n: i32) -> Option<Result<Value, Signal>> {
    match n {
        0 => Some(Ok(Value::default_for(&RtType::Date))),
        1 => iso::parse_date("0001-01-02").map(|d| Ok(Value::Date(d, false))),
        1000 => iso::parse_date("0001-05-14").map(|d| Ok(Value::Date(d, false))),
        5 | -100 => Some(Err(error_code("The date is not valid.", "DateInvalid"))),
        _ => None,
    }
}

impl Session {
    /// Whether the typed reads and `AssertEquals` of control `idx` with the value `v` were measured: a control in a cuegroup that is no
    /// label, on a page with a source table. A DateFormula was not, nor off a Card a type other than Code and Integer in a wide cuegroup.
    fn cue_typed_measured(&self, st: &St, idx: usize, v: &Value) -> bool {
        self.in_cue_group(st, idx)
            && self.has_source(st)
            && !matches!(page_of(&self.engine(), st).controls[idx].binding, ir::Binding::Caption)
            && !matches!(v, Value::DateFormula(_))
            && self.cue_place(st).kind.is_some_and(|kind| {
                if kind != "card" && self.in_wide_cue_group(st, idx) {
                    matches!(v, Value::Code(_) | Value::Integer(_))
                } else {
                    matches!(v, Value::Decimal(_)) || cue_type_measured(kind, false, v)
                }
            })
    }

    /// `As<type>` of control `idx` with the value `v` where BC reads the number the cue shows, 0 or an Integer's, an Option's or an
    /// Enum's as a Date; `None` where the control's own value gives the answer.
    pub(super) fn cue_typed_read(&self, st: &St, idx: usize, v: &Value, to: &RtType) -> Option<Result<Value, Signal>> {
        let number = match v {
            Value::Integer(n) | Value::Option(n, _) | Value::Enum(_, n) if *to == RtType::Date => *n,
            Value::Integer(_) | Value::Option(..) | Value::Enum(..) | Value::Decimal(_) => return None,
            _ => 0,
        };
        // A blank value of the type read, and a 0 or a text of 0, read as that anyway.
        let reads_zero = match (v, to) {
            (Value::Date(n, _), RtType::Date) => *n == 0,
            (Value::Time(n), RtType::Time) => *n == 0,
            (Value::BigInteger(n), RtType::Integer | RtType::Decimal) => *n == 0,
            (Value::Boolean(b), RtType::Integer | RtType::Decimal) => !b,
            (Value::Text(t) | Value::Code(t), RtType::Integer | RtType::Decimal) => t.as_str() == "0",
            _ => false,
        };
        if reads_zero || !self.cue_typed_measured(st, idx, v) {
            return None;
        }
        let answer = if *to == RtType::Date {
            date_of(number)?
        } else {
            super::control_as::control_value_as(Value::Integer(0), to)
        };
        assume(Assumption::CuegroupTypedReads);
        if !self.cue_source_pinned(st, idx, v) {
            assume(Assumption::CuegroupValueOtherSource);
        }
        Some(answer)
    }

    /// What control `idx` of a page that shows no row holds, where BC was measured: `0` for every type, a Decimal too, when an
    /// OpenView found no row (corpus-pr2898:"LT CTR Cue Typed Reads"/Card_NoRow_Value and the `_NoRow_` tests after it); on a Card
    /// and a List, when the test's one filter took the row the page showed, the same for a type a cue shows as 0 and an empty text
    /// for an Integer, a Decimal, an Option and an Enum (corpus-pr2898:"LT CTR Cue Typed Reads"/Card_FilterWithoutMatch_Value and the
    /// tests after it). `None` after any other step, on any other open, and for a control that shows no Normal field of the source
    /// table, that a page extension adds or that has a number format of its own: it reads as one outside a cuegroup. The caller
    /// marks the assumption where its answer is not that one.
    pub(super) fn cue_held_without_row(&self, st: &St, idx: usize) -> Result<Option<Value>, Signal> {
        if !self.shows_no_row(st, idx)
            || !self.in_cue_group(st, idx)
            || self.emptied_list_shows_value(st, idx)
            || self.failed_step_reads_blank(st, idx)
        {
            return Ok(None);
        }
        let Some(field) = self.control_field(st, idx) else {
            return Ok(None);
        };
        let blank = Value::default_for(&field.ty);
        if !self.cue_typed_measured(st, idx, &blank)
            || !self.cue_source_pinned(st, idx, &blank)
            || self.cue_has_a_number_format(st, idx)
        {
            return Ok(None);
        }
        let number = matches!(
            blank,
            Value::Integer(_) | Value::Decimal(_) | Value::Option(..) | Value::Enum(..)
        );
        Ok(match self.cue_no_row_by(st) {
            NoRowBy::Unmeasured => None,
            NoRowBy::Filter if number => Some(Value::Text(Default::default())),
            _ => Some(Value::Integer(0)),
        })
    }

    /// How the page of `st` came to show no row. A part counts when the page that shows it shows no row either, both since the open
    /// (corpus-pr2898:"LT CTR Cue Typed Reads"/CardPartOfCard_NoRow_Value); a filter counts on a Card and a List of its own.
    fn cue_no_row_by(&self, st: &St) -> NoRowBy {
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let opened = |s: &PageState| s.opened_by_test && s.mode == PageMode::View;
        let by = st.borrow().no_row_by;
        let measured = match &host {
            Some(h) => {
                let h = h.borrow();
                opened(&h) && h.cursor == Cursor::None && h.no_row_by == NoRowBy::Open && by == NoRowBy::Open
            }
            None => {
                opened(&st.borrow())
                    && (by == NoRowBy::Open || matches!(self.cue_place(st).kind, Some("card" | "list")))
            }
        };
        if measured { by } else { NoRowBy::Unmeasured }
    }

    /// The Value control `idx` of a page without a row shows, where it is not the empty text.
    pub(super) fn cue_value_without_row(&self, st: &St, idx: usize) -> Result<Option<String>, Signal> {
        let shown = self.cue_held_without_row(st, idx)?.as_ref().map(held_text);
        Ok(shown
            .filter(|s| !s.is_empty())
            .inspect(|_| assume(Assumption::CuegroupTypedReads)))
    }

    /// The text `AssertEquals` compares with for control `idx` with the value `v`, where it is not the control's own.
    pub(super) fn cue_assert_text(&self, st: &St, idx: usize, v: &Value) -> Result<Option<String>, Signal> {
        if let Some(held) = self.cue_held_without_row(st, idx)? {
            let shown = held_text(&held);
            // The text of a control without a row is empty anyway.
            if !shown.is_empty() {
                assume(Assumption::CuegroupTypedReads);
            }
            return Ok(Some(shown));
        }
        if self.shows_no_row(st, idx) || self.failed_step_reads_blank(st, idx) {
            return Ok(None);
        }
        // A long ordinal was not compared, nor a long Integer off the page kinds of `cue_typed_measured` or in a format of its own.
        let measured = match v {
            Value::Decimal(_) => false,
            Value::Integer(n) => self.cue_shows_short(st, idx, *n),
            Value::Option(n, _) | Value::Enum(_, n) => !is_longer_than_a_cue_shows(*n),
            _ => true,
        };
        if !measured || !self.cue_typed_measured(st, idx, v) {
            return Ok(None);
        }
        Ok(match self.cue_value_shown(st, idx, v)? {
            Some(Value::Text(shown)) => {
                assume(Assumption::CuegroupTypedReads);
                Some(shown.to_string())
            }
            _ => None,
        })
    }

    /// The text of `expected`, which is no Text, against control `idx` whose text is `cue_assert_text`: a number as BC writes
    /// the ordinal or the Integer (`1000`, never `999+`). On a Text, a Code or a Decimal control the caller's own conversion holds
    /// (Card_AssertEquals_ConvertedValue). On any other type BC ends the test with an exception no AL code catches; an Integer
    /// raises an Evaluate error on some of them, which is not written here.
    pub(super) fn cue_expected_text(
        &self,
        st: &St,
        idx: usize,
        v: &Value,
        expected: &Value,
    ) -> Result<Option<String>, Signal> {
        match self.control_type(st, idx, v) {
            Some(RtType::Text(_) | RtType::Code(_)) => Ok(None),
            Some(RtType::Decimal) if !self.shows_no_row(st, idx) => Ok(None),
            _ if self.shows_no_row(st, idx) => Err(super::control_as::uncatchable("AssertEquals")),
            Some(to @ (RtType::Integer | RtType::Option(_) | RtType::Enum(_))) => {
                match ops::convert(expected.clone(), &to)? {
                    Value::Integer(n) | Value::Option(n, _) | Value::Enum(_, n) => Ok(Some(n.to_string())),
                    other => unsupported(format!(
                        "AssertEquals of {} on a control in a cuegroup",
                        other.describe()
                    )),
                }
            }
            _ if matches!(expected, Value::Integer(_)) => unsupported(
                "AssertEquals of an Integer on a control in a cuegroup that shows 0 (BC raises an Evaluate error or an exception no AL code catches)",
            ),
            _ => Err(super::control_as::uncatchable("AssertEquals")),
        }
    }
}
