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
use al_builtins::page_op::PageMethod as M;

/// How a page came to show no row.
enum NoRowState {
    /// OpenView found none, also with one filter set after it (Card_FilterOnNoRow_Value).
    Opened,
    /// The page showed a row and the test's one filter left none.
    Filtered,
}

/// The number of filters the test set on the page since its own OpenView; `None` when it was opened otherwise or made a call other
/// than those of the measured tests: reads of a value, typed reads, `AssertEquals` and `Filter.SetFilter`.
fn cue_filter_calls(st: &St) -> Option<usize> {
    let s = st.borrow();
    if s.host.is_none() && !(s.opened_by_test && s.mode == PageMode::View) {
        return None;
    }
    let calls = Session::test_calls(st)?;
    let other = |c: &TestCall| {
        !matches!(
            c,
            TestCall::Read
                | TestCall::Page(M::Filter)
                | TestCall::Other(M::SetFilter | M::AssertEquals)
                | TestCall::Other(M::AsInteger | M::AsDecimal | M::AsBoolean | M::AsDate | M::AsTime)
        )
    };
    if calls.iter().any(other) {
        return None;
    }
    Some(calls.iter().filter(|c| **c == TestCall::Other(M::SetFilter)).count())
}

/// The text of what `cue_held_without_row` gives.
pub(super) fn held_text(held: &Value) -> String {
    match held {
        Value::Text(_) => String::new(),
        _ => "0".into(),
    }
}

/// `held` converted by a typed read; the Integer 0 is a blank Date (corpus-pr2898:"LT CTR Cue Typed Reads"/Card_AsDate_TypesShownAsZero).
pub(super) fn held_as(held: Value, to: &RtType) -> Result<Value, Signal> {
    match (&held, to) {
        (Value::Integer(0), RtType::Date) => Ok(Value::default_for(to)),
        _ => super::control_as::control_value_as(held, to),
    }
}

impl Session {
    /// Whether the typed reads and `AssertEquals` of control `idx` with the value `v` were measured: a control in a cuegroup that is no
    /// label. A DateFormula was not, nor off a Card a type other than Code and Integer in a wide cuegroup.
    fn cue_typed_measured(&self, st: &St, idx: usize, v: &Value) -> bool {
        self.in_cue_group(st, idx)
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

    /// `As<type>` of control `idx` with the value `v` where BC holds 0 for it, a number that is 0 read as a Date
    /// included (corpus-pr2898:"LT CTR Cue Typed Reads"/Card_OpenNew_AsDate); `None` where the control's own value converts.
    pub(super) fn cue_typed_read(&self, st: &St, idx: usize, v: &Value, to: &RtType) -> Option<Result<Value, Signal>> {
        let own = match v {
            Value::Integer(n) | Value::Option(n, _) | Value::Enum(_, n) => *n != 0 || *to != RtType::Date,
            Value::Decimal(_) => true,
            _ => false,
        };
        if own || !self.cue_typed_measured(st, idx, v) {
            return None;
        }
        assume(Assumption::CuegroupTypedReads);
        if !self.cue_source_pinned(st, idx, v) {
            assume(Assumption::CuegroupValueOtherSource);
        }
        Some(held_as(Value::Integer(0), to))
    }

    /// What control `idx` of a page that shows no row holds, where BC was measured: `0` for every type, a Decimal too, when an
    /// OpenView found no row (corpus-pr2898:"LT CTR Cue Typed Reads"/Card_NoRow_Value and the `_NoRow_` tests after it); on a Card
    /// and a List, when the test's one filter took the row the page showed, the same for a type a cue shows as 0 and an empty text
    /// for an Integer, a Decimal, an Option and an Enum (corpus-pr2898:"LT CTR Cue Typed Reads"/Card_FilterWithoutMatch_Value and the
    /// tests after it). `None` after any other call and on any other open: the control reads as one outside a cuegroup.
    pub(super) fn cue_held_without_row(&self, st: &St, idx: usize) -> Result<Option<Value>, Signal> {
        if !self.shows_no_row(st, idx)
            || !self.in_cue_group(st, idx)
            || self.emptied_list_shows_value(st, idx)?
            || self.failed_step_reads_blank(st, idx)
        {
            return Ok(None);
        }
        let Some(field) = self.control_field(st, idx) else {
            return Ok(None);
        };
        let blank = Value::default_for(&field.ty);
        if !self.cue_typed_measured(st, idx, &blank) {
            return Ok(None);
        }
        let number = matches!(
            blank,
            Value::Integer(_) | Value::Decimal(_) | Value::Option(..) | Value::Enum(..)
        );
        let held = match self.cue_no_row_state(st) {
            Some(NoRowState::Opened) => Value::Integer(0),
            Some(NoRowState::Filtered) if number => Value::Text(Default::default()),
            Some(NoRowState::Filtered) => Value::Integer(0),
            None => return Ok(None),
        };
        assume(Assumption::CuegroupTypedReads);
        if !self.cue_source_pinned(st, idx, &blank) {
            assume(Assumption::CuegroupValueOtherSource);
        }
        Ok(Some(held))
    }

    /// How the page of `st` came to show no row, by the calls the test made on it, and on the page that shows it, since the open.
    fn cue_no_row_state(&self, st: &St) -> Option<NoRowState> {
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let filters = match &host {
            None => cue_filter_calls(st)?,
            // Measured with a host that shows no row either (corpus-pr2898:"LT CTR Cue Typed Reads"/CardPartOfCard_NoRow_Value).
            Some(h) if h.borrow().cursor != Cursor::None => return None,
            Some(h) => cue_filter_calls(h)? + cue_filter_calls(st)?,
        };
        let filter_measured = host.is_none() && matches!(self.cue_place(st).kind, Some("card" | "list"));
        match filters {
            0 => Some(NoRowState::Opened),
            1 if filter_measured && st.borrow().filter_over_no_row => Some(NoRowState::Opened),
            1 if filter_measured => Some(NoRowState::Filtered),
            _ => None,
        }
    }

    /// The text `AssertEquals` compares with for control `idx` with the value `v`, where it is not the control's own.
    pub(super) fn cue_assert_text(&self, st: &St, idx: usize, v: &Value) -> Result<Option<String>, Signal> {
        if let Some(held) = self.cue_held_without_row(st, idx)? {
            return Ok(Some(held_text(&held)));
        }
        if self.shows_no_row(st, idx) || self.failed_step_reads_blank(st, idx) {
            return Ok(None);
        }
        let own = match v {
            Value::Integer(n) => {
                let place = self.cue_place(st);
                let shown = place.long_integer_measured && (place.kind.is_some() || !self.in_wide_cue_group(st, idx));
                !(is_longer_than_a_cue_shows(*n) && shown)
            }
            Value::Decimal(_) => true,
            _ => !self.cue_typed_measured(st, idx, v),
        };
        if own || !self.in_cue_group(st, idx) {
            return Ok(None);
        }
        assume(Assumption::CuegroupTypedReads);
        Ok(match self.cue_value_shown(st, idx, v)? {
            Some(Value::Text(shown)) => Some(shown.to_string()),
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
            _ if self.shows_no_row(st, idx) => unsupported(
                "AssertEquals of a value that is no Text on a control in a cuegroup without a row (BC raises an exception no AL code catches)",
            ),
            Some(to @ (RtType::Integer | RtType::Option(_) | RtType::Enum(_))) => {
                match ops::convert(expected.clone(), &to)? {
                    Value::Integer(n) | Value::Option(n, _) | Value::Enum(_, n) => Ok(Some(n.to_string())),
                    other => unsupported(format!(
                        "AssertEquals of {} on a control in a cuegroup",
                        other.describe()
                    )),
                }
            }
            _ => unsupported(
                "AssertEquals of a value that is no Text on a control in a cuegroup that shows 0 (BC raises an Evaluate error or an exception no AL code catches)",
            ),
        }
    }
}
