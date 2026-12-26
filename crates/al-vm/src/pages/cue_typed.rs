//! Typed reads and `AssertEquals` of a TestPage control in a cuegroup, and its Value on a page without a row. BC holds a whole number
//! for such a control: 0 for each type whose Value shows `0` (cue_value.rs), an Option's or an Enum's ordinal, the Integer itself; a
//! Decimal stays a Decimal and a label its caption. So `AsInteger` of a Text is 0 whatever the row holds, `AsBoolean` of a Boolean
//! raises "Source: Int32", and `AssertEquals` compares with the shown text (`0`, `999+`).
//!
//! Measured by corpus-pr99999:"LT CTR Cue Typed Reads" for a stored row, a row of blank values and no row, on a Card, a CardPart, a
//! ListPart, a List and a Document opened as a TestPage of their own and on a CardPart a Card shows, and for each type in a wide
//! cuegroup on a Card; for a page variable by corpus-pr2890:"LT GFI Other Kinds Tests"/CueSourcesCard_VarBool_AsBoolean and the tests
//! around it. All of it runs under the assumption `cuegroup-typed-reads`. In any other place the control keeps its own value.

use super::cue_value::{cue_type_measured, is_longer_than_a_cue_shows};
use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// Whether the typed reads and `AssertEquals` of control `idx` with the value `v` were measured: a control in a cuegroup that is no
    /// label. A DateFormula was not.
    fn cue_typed_measured(&self, st: &St, idx: usize, v: &Value) -> bool {
        self.in_cue_group(st, idx)
            && !matches!(page_of(&self.engine(), st).controls[idx].binding, ir::Binding::Caption)
            && !matches!(v, Value::DateFormula(_))
            && self.cue_place(st).kind.is_some_and(|kind| {
                matches!(v, Value::Decimal(_)) || cue_type_measured(kind, self.in_wide_cue_group(st, idx), v)
            })
    }

    /// `As<type>` of control `idx` with the value `v` where BC holds 0 for it; `None` where the control's own value converts. `AsDate`
    /// is blank (corpus-pr99999:"LT CTR Cue Typed Reads"/Card_AsDate_TypesShownAsZero).
    pub(super) fn cue_typed_read(&self, st: &St, idx: usize, v: &Value, to: &RtType) -> Option<Result<Value, Signal>> {
        if matches!(
            v,
            Value::Integer(_) | Value::Decimal(_) | Value::Option(..) | Value::Enum(..)
        ) || !self.cue_typed_measured(st, idx, v)
        {
            return None;
        }
        assume(Assumption::CuegroupTypedReads);
        Some(match to {
            RtType::Date => Ok(Value::default_for(to)),
            _ => super::control_as::control_value_as(Value::Integer(0), to),
        })
    }

    /// Whether control `idx` sits in a cuegroup of a page that shows no row: BC shows `0` for every type, a Decimal too
    /// (corpus-pr99999:"LT CTR Cue Typed Reads"/Card_NoRow_Value and the `_NoRow_` tests after it).
    pub(super) fn cue_shows_zero_without_row(&self, st: &St, idx: usize) -> Result<bool, Signal> {
        if !self.shows_no_row(st, idx)
            || self.emptied_list_shows_value(st, idx)?
            || self.failed_step_reads_blank(st, idx)
        {
            return Ok(false);
        }
        let zero = self
            .control_field(st, idx)
            .is_some_and(|f| self.cue_typed_measured(st, idx, &Value::default_for(&f.ty)));
        if zero {
            assume(Assumption::CuegroupTypedReads);
        }
        Ok(zero)
    }

    /// The text `AssertEquals` compares with for control `idx` with the value `v`, where it is not the control's own.
    pub(super) fn cue_assert_text(&self, st: &St, idx: usize, v: &Value) -> Result<Option<String>, Signal> {
        if self.cue_shows_zero_without_row(st, idx)? {
            return Ok(Some("0".into()));
        }
        if self.shows_no_row(st, idx) || self.failed_step_reads_blank(st, idx) {
            return Ok(None);
        }
        let own = match v {
            Value::Integer(n) => !(is_longer_than_a_cue_shows(*n) && self.cue_place(st).long_integer_measured),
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
            Some(RtType::Text(_) | RtType::Code(_) | RtType::Decimal) => Ok(None),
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
