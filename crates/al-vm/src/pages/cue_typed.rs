//! Typed reads and `AssertEquals` of a TestPage control in a cuegroup, and its Value on a page without a row. BC holds a whole number
//! for such a control: 0 for each type whose Value shows `0` (cue_value.rs), an Option's or an Enum's ordinal, the Integer itself; a
//! Decimal stays a Decimal and a label its caption. So `AsInteger` of a Text is 0 whatever the row holds, `AsBoolean` of a Boolean
//! raises "Source: Int32", and `AssertEquals` compares with the shown text (`0`, `999+`).
//!
//! Measured on every page kind of `is_measured_page` and in every part of `has_measured_cue_parts`, in a plain and a wide cuegroup, for a
//! field, a variable, an expression, a FlowField, a control of a page extension and one with a number format or HideValue, with a stored
//! row, a new one and none, by the control's name and its id (corpus-pr3315:"TP Cue Place Tests", corpus-pr3315:"TP Cue Place Part Tests",
//! corpus-pr2898:"LT CTR Cue Typed Reads"). Which calls leave a page without a row as it is: `note_no_row_call`
//! (corpus-pr3315:"TP Cue No Row Calls"), and any call on its part (corpus-pr3315:"TP Cue Host Card Tests"). All of it runs under the
//! assumption `cuegroup-typed-reads`. In any other place the control keeps its own value.

use super::auto_format_writer_cell::ControlRead;
use super::cue_value::{is_longer_than_a_cue_shows, shows_zero_or_number};
use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod as M;

/// Why a page shows no row, kept as the test's calls go (`PageState::no_row_by`).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct NoRowBy {
    why: Why,
    /// The test set a filter.
    filtered: bool,
    /// The test moved, set a second filter or invoked an action without code since, which changes nothing on a Card and a List
    /// (corpus-pr3315:"TP Cue No Row Calls"/Card_NoRow_First_Reads and the tests around it).
    steps: bool,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
enum Why {
    /// The open found none.
    #[default]
    Open,
    /// The page showed a row, and a filter of the test left none.
    Filter,
    /// After a call no test measures.
    Unmeasured,
}

/// The test makes `call` on the page of `s`; `empty_action`: it invokes an action whose code does nothing.
pub(super) fn note_no_row_call(s: &mut PageState, call: TestCall, empty_action: bool) {
    if Session::call_only_reads(call) {
        return;
    }
    let by = &mut s.no_row_by;
    match call {
        TestCall::Other(M::SetFilter) => {
            by.steps |= std::mem::replace(&mut by.filtered, true);
            // A filter over no row leaves the reason (corpus-pr3315:"TP Cue Place Tests"/Card_Plain_FilterOnNoRow).
            if s.cursor != Cursor::None && by.why == Why::Open {
                by.why = Why::Filter;
            }
        }
        TestCall::Page(M::First | M::Last | M::Next | M::Previous | M::GoToKey) => by.steps = true,
        // corpus-pr3315:"TP Cue No Row Calls"/Card_NoRow_Action_Reads.
        _ if empty_action => by.steps = true,
        _ => by.why = Why::Unmeasured,
    }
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

impl Session {
    /// Whether the typed reads and `AssertEquals` of control `idx` with the value `v` were measured: a control in a plain or a wide
    /// cuegroup that is no label, whatever it shows and whatever format or HideValue it states, on every page kind and in every part of
    /// `cue_place` (corpus-pr3315:"TP Cue Place Tests", corpus-pr3315:"TP Cue Place Part Tests"). A page without a source table was
    /// measured on a Card only (corpus-pr3315:"TP Cue Page Kinds"/NoSource_Plain_AsInteger), a DateFormula nowhere, and the new row of a
    /// dialog right after OpenNew only.
    fn cue_typed_measured(&self, st: &St, idx: usize, v: &Value) -> bool {
        self.cue_reads_measured(st, idx) && (matches!(v, Value::Decimal(_)) || shows_zero_or_number(v))
    }

    /// `cue_typed_measured` for any value. GetField by the control's id reads the same there
    /// (corpus-pr3315:"TP Cue Place Tests"/NavigatePage_Plain_ByName).
    pub(super) fn cue_reads_measured(&self, st: &St, idx: usize) -> bool {
        self.in_cue_group(st, idx) && {
            let place = self.cue_place(st);
            (place.by_value || place.measured && self.cue_without_row(st, idx))
                && (place.card || self.has_source(st))
                && !matches!(self.control_type(st, idx, &Value::Null), Some(RtType::DateFormula))
                && !matches!(page_of(&self.engine(), st).controls[idx].binding, ir::Binding::Caption)
        }
    }

    /// `As<type>` of control `idx` with the value `v` where BC reads the 0 the cue shows, or an Enum's ordinal 1 as a Date
    /// (corpus-pr2898:"LT CTR Cue Typed Reads"/Card_AsDate_Numbers); `None` where the control's own value gives the answer, as an
    /// Integer's and an Option's does.
    pub(super) fn cue_typed_read(&self, st: &St, idx: usize, v: &Value, to: &RtType) -> Option<Result<Value, Signal>> {
        if self.cue_without_row(st, idx) {
            match self.cue_variable_without_row(st, idx, v) {
                Ok(Some(held)) => {
                    return Some(held_without_row_as(held, to).unwrap_or_else(|| Ok(Value::default_for(to))));
                }
                Ok(None) => {}
                Err(e) => return Some(Err(e)),
            }
            // After a step no test measures the control's own value gives the answer.
            if self.cue_no_row_by(st) == Why::Unmeasured {
                return None;
            }
        }
        let number = match v {
            Value::Enum(_, n @ 1..) | Value::Option(n @ 2.., _) if *to == RtType::Date => *n,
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
        let answer = match (number, to) {
            (0, RtType::Date) => Ok(Value::default_for(to)),
            _ => super::control_as::control_value_as(Value::Integer(number), to),
        };
        assume(Assumption::CuegroupTypedReads);
        if !self.cue_source_pinned(st, idx, v, self.in_wide_cue_group(st, idx)) {
            assume(Assumption::CuegroupValueOtherSource);
        }
        Some(answer)
    }

    /// What control `idx` of a page that shows no row holds: `0` for every type, a Decimal too, when the open found no row
    /// (corpus-pr3315:"TP Cue Place Tests"/Card_Plain_NoRow and the `_NoRow` tests after it), and after a filter of the test took the row the
    /// page showed the same for a type a cue shows as 0 and an empty text for an Integer, a Decimal, an Option and an Enum
    /// (corpus-pr3315:"TP Cue Place Tests"/Card_Plain_FilterWithoutMatch). A page variable holds 0 there whatever its value `v` is
    /// (corpus-pr3315:"TP Cue Read Tests"/OpenVariable_NoRow_Reads). `None` after any call `cue_no_row_by` does not know. The caller marks
    /// the assumption where its answer is not the one of a control outside a cuegroup.
    pub(super) fn cue_held_without_row(&self, st: &St, idx: usize, v: Option<&Value>) -> Result<Option<Value>, Signal> {
        if !self.cue_without_row(st, idx)
            || !self.in_cue_group(st, idx)
            || self.emptied_list_shows_value(st, idx)
            || self.failed_step_reads_blank(st, idx)
        {
            return Ok(None);
        }
        let field = self.control_field(st, idx).map(|f| Value::default_for(&f.ty));
        let Some(blank) = field.as_ref().or(v) else {
            return Ok(None);
        };
        if !self.cue_typed_measured(st, idx, blank) {
            return Ok(None);
        }
        let number = matches!(
            blank,
            Value::Integer(_) | Value::Decimal(_) | Value::Option(..) | Value::Enum(..)
        );
        Ok(match self.cue_no_row_by(st) {
            Why::Unmeasured => None,
            Why::Filter if number => Some(Value::Text(Default::default())),
            _ => Some(Value::Integer(0)),
        })
    }

    /// Whether control `idx` stands on a page that shows no row, whatever the control shows.
    fn cue_without_row(&self, st: &St, idx: usize) -> bool {
        let s = st.borrow();
        self.in_cue_group(st, idx)
            && (s.cursor == Cursor::None && !s.gone_blank_shows_line
                || s.mode == PageMode::New
                    && s.opened_by_test
                    && s.no_row_by == NoRowBy::default()
                    && self.has_source(st)
                    && self.cue_has_no_new_row(st))
    }

    /// What control `idx` that shows a page variable or an expression, now `v`, holds on a page without a row, where a read of `v` in a
    /// cue gives another answer: the cue shows a Text, a Boolean and a Date as 0 in both, and a number as 0 or an empty text.
    fn cue_variable_without_row(&self, st: &St, idx: usize, v: &Value) -> Result<Option<Value>, Signal> {
        let held = self.cue_held_without_row(st, idx, Some(v))?;
        let differs = |held: &Value| match v {
            Value::Integer(n) | Value::Option(n, _) | Value::Enum(_, n) => *n != 0 || matches!(held, Value::Text(_)),
            _ => matches!(v, Value::Decimal(_)),
        };
        Ok(held.filter(differs).inspect(|_| assume(Assumption::CuegroupTypedReads)))
    }

    /// The Value of control `idx` that shows a page variable or an expression, now `v`, on a page without a row.
    pub(super) fn cue_variable_value_without_row(
        &self,
        st: &St,
        idx: usize,
        v: &Value,
    ) -> Result<Option<String>, Signal> {
        let shown = self.cue_held_without_row(st, idx, Some(v))?.as_ref().map(held_text);
        Ok(shown.inspect(|_| assume(Assumption::CuegroupTypedReads)))
    }

    /// Why the page of `st` shows no row: a page the test opened, with OpenView, OpenEdit or an OpenNew that gives no row, and a part
    /// that no call touched on a page opened with OpenView, whether that page shows a row or not
    /// (corpus-pr3315:"TP Cue Place Part Tests"/CardPartOfCard_Plain_PartWithoutRow).
    fn cue_no_row_by(&self, st: &St) -> Why {
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let by = st.borrow().no_row_by;
        let measured = match &host {
            Some(h) => {
                let h = h.borrow();
                let untouched = NoRowBy::default();
                h.opened_by_test && h.mode == PageMode::View && h.no_row_by == untouched && by == untouched
            }
            None => {
                st.borrow().opened_by_test && (!by.steps || matches!(self.cue_place(st).kind, Some("card" | "list")))
            }
        };
        if measured { by.why } else { Why::Unmeasured }
    }

    /// The Value control `idx` of a page without a row shows, where it is not the empty text.
    pub(super) fn cue_value_without_row(&self, st: &St, idx: usize) -> Result<Option<String>, Signal> {
        let shown = self.cue_held_without_row(st, idx, None)?.as_ref().map(held_text);
        Ok(shown
            .filter(|s| !s.is_empty())
            .inspect(|_| assume(Assumption::CuegroupTypedReads)))
    }

    /// Whether `AssertEquals` of `expected` was measured against a cue that holds `v`. Where BC ends the test (`cue_expected_text`) a Card
    /// has the only cells (corpus-pr2898:"LT CTR Cue Typed Reads"/Card_AssertEquals_ConvertedValue).
    fn cue_assert_measured(&self, st: &St, idx: usize, v: &Value, expected: &Value) -> bool {
        let number = matches!(
            v,
            Value::Integer(_) | Value::Decimal(_) | Value::Option(..) | Value::Enum(..)
        );
        matches!(expected, Value::Text(_) | Value::Code(_))
            || matches!(v, Value::Text(_) | Value::Code(_))
            || number && !self.cue_without_row(st, idx)
            || self.cue_place(st).card
    }

    /// The text `AssertEquals` of `expected` compares with for control `idx` with the value `v`, where it is not the control's own.
    pub(super) fn cue_assert_text(
        &mut self,
        st: &St,
        idx: usize,
        v: &Value,
        expected: &Value,
    ) -> Result<Option<String>, Signal> {
        if !self.in_cue_group(st, idx) || !self.cue_assert_measured(st, idx, v, expected) {
            return Ok(None);
        }
        if let Some(held) = self.cue_held_without_row(st, idx, Some(v))? {
            let shown = held_text(&held);
            // The text of a field's control without a row is empty anyway.
            if !shown.is_empty() || !self.shows_no_row(st, idx) {
                assume(Assumption::CuegroupTypedReads);
            }
            return Ok(Some(shown));
        }
        if self.cue_without_row(st, idx) || self.failed_step_reads_blank(st, idx) {
            return Ok(None);
        }
        if !self.cue_typed_measured(st, idx, v) {
            return Ok(None);
        }
        let shown = match v {
            // Marked only where the control's own text is another one.
            Value::Integer(n) if !is_longer_than_a_cue_shows(*n) => {
                self.cue_integer_in_full(st, idx, *n, ControlRead::AssertEquals)?
            }
            _ => self.cue_value_shown(st, idx, v)?,
        };
        let shown = match shown {
            Some(Value::Text(shown)) => Some(shown.to_string()),
            _ => None,
        };
        match v {
            Value::Decimal(_) if shown.is_none() => {
                return self.control_text_for(st, idx, v, ControlRead::AssertEquals).map(Some);
            }
            Value::Decimal(_) => {}
            Value::Integer(n) if !is_longer_than_a_cue_shows(*n) => {}
            _ if shown.is_some() => assume(Assumption::CuegroupTypedReads),
            _ => {}
        }
        Ok(shown)
    }

    /// The type of control `idx`, which holds `v`. Against a cue (`in_cue`) an expression without a type of its own has the type of its
    /// value (corpus-pr3315:"TP Cue Read Tests"/Expression_AssertEquals_Numbers).
    pub(super) fn cue_control_type(&self, st: &St, idx: usize, v: &Value, in_cue: bool) -> Option<RtType> {
        self.control_type(st, idx, v).or_else(|| match v {
            _ if !in_cue => None,
            Value::Integer(_) | Value::Option(..) => Some(RtType::Integer),
            Value::Enum(id, _) => Some(RtType::Enum(*id)),
            Value::Text(_) => Some(RtType::Text(None)),
            Value::Code(_) => Some(RtType::Code(None)),
            Value::Decimal(_) => {
                assume(Assumption::CuegroupTypedReads);
                Some(RtType::Decimal)
            }
            _ => None,
        })
    }

    /// The text of an expected value that `converted` holds as the control's type. Against a cue (`in_cue`) a Text stands as it is, also
    /// where the control hides its value (corpus-pr3315:"TP Cue Read Tests"/HideValue_AssertEquals_OtherTypes).
    pub(super) fn cue_or_control_text(
        &mut self,
        st: &St,
        idx: usize,
        converted: Value,
        in_cue: bool,
    ) -> Result<String, Signal> {
        match &converted {
            Value::Text(t) | Value::Code(t) if in_cue => Ok(t.to_string()),
            Value::Decimal(_) if in_cue => match self.cue_decimal_text(st, idx, &converted, ControlRead::Other)? {
                Some(text) => Ok(text),
                None => self.control_text(st, idx, &converted),
            },
            other => self.control_text(st, idx, other),
        }
    }

    /// The text of `expected`, which is no Text, against control `idx` whose text is `cue_assert_text`: a number as BC writes
    /// the ordinal or the Integer (`1000`, never `999+`). On a Text, a Code or a Decimal control the caller's own conversion holds
    /// (Card_AssertEquals_ConvertedValue). On any other type BC ends the test with an exception no AL code catches; an Integer
    /// raises an Evaluate error on some of them, which is not written here.
    pub(super) fn cue_expected_text(
        &mut self,
        st: &St,
        idx: usize,
        v: &Value,
        expected: &Value,
    ) -> Result<Option<String>, Signal> {
        match self.cue_control_type(st, idx, v, true) {
            Some(RtType::Text(_) | RtType::Code(_)) => Ok(None),
            Some(RtType::Decimal) if !self.cue_without_row(st, idx) => Ok(None),
            _ if self.cue_without_row(st, idx) => Err(super::control_as::uncatchable("AssertEquals")),
            Some(to @ (RtType::Integer | RtType::Option(_) | RtType::Enum(_))) => {
                match ops::convert(expected.clone(), &to)? {
                    Value::Integer(n) => {
                        // Marks the assumption where the control's own number format writes another text.
                        self.cue_integer_in_full(st, idx, n, ControlRead::AssertEquals)?;
                        Ok(Some(n.to_string()))
                    }
                    Value::Option(n, _) | Value::Enum(_, n) => Ok(Some(n.to_string())),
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
