//! FindFirstField, FindNextField and FindPreviousField on a part whose link is not applied (`no_row.rs`): which lines the
//! search looks at, and whether a miss is an error when the test does not use the result. GoToKey and GoToRecord are
//! `go_to_key_without_link`.
//!
//! | part     | stands on      | call              | looks at                                   | a miss as a statement |
//! |----------|----------------|-------------------|--------------------------------------------|-----------------------|
//! | ListPart | untouched line | FindFirstField    | no line                                    | raises                |
//! | ListPart | untouched line | FindNext/Previous | no line                                    | no error              |
//! | ListPart | typed line     | FindFirstField    | the typed line, unsaved; then the next one | raises                |
//! | ListPart | typed line     | FindNextField     | the line below, after the save             | raises                |
//! | ListPart | typed line     | FindPreviousField | no line                                    | no error              |
//! | CardPart | blank or a row | FindFirstField    | every row of the table                     | raises                |
//! | CardPart | blank or a row | FindNextField     | the rows after it                          | raises                |
//! | CardPart | blank or a row | FindPreviousField | the rows before it, from the blank none    | raises where it looked at one |
//!
//! After a miss the part goes back to the line or row it stood on, where the search left it. A CardPart that stood on the
//! blank record has none: it stays on the last row.
//!
//! Cells: `FNDL_*` and `FNDC_*` (a page with OnAfterGetCurrRecord), `TFNDL_*` and `TFNDC_*` (without), corpus PR 2615.

use super::held_lines::HeldLines;
use super::*;
use al_builtins::page_op::PageMethod;

impl Session {
    /// The search `how` for the line whose control `idx` shows `wanted`, on part `st` whose link is not applied. `None` for any
    /// other part. A search that had no line to look at answers No and is never an error.
    pub(in crate::pages) fn find_field_without_link(
        &mut self,
        st: &St,
        how: PageMethod,
        idx: usize,
        wanted: &Value,
    ) -> Result<Option<Value>, Signal> {
        let Some(pc) = self.part_without_link(st) else {
            return Ok(None);
        };
        let result_used = self.ret_used;
        let stood_on = if pc.list_part || st.borrow().cursor == Cursor::Row {
            Some(self.row_key(&self.page_rec(st))?)
        } else {
            None
        };
        let step = if how == PageMethod::FindPreviousField {
            PageMethod::Previous
        } else {
            PageMethod::Next
        };
        let first = how == PageMethod::FindFirstField;
        let mut left = false;
        let mut at = if !first {
            left = self.moves(st, step)?;
            left
        } else if pc.list_part {
            self.moves(st, PageMethod::First)? || Self::on_typed_first_line(st)
        } else {
            self.moves(st, PageMethod::First)?;
            left = self.moves(st, PageMethod::Next)?;
            left
        };
        let looked = at || first;
        while at {
            let here = self.control_value(st, idx)?;
            if Self::variant_matches(&here, wanted) {
                return Ok(Some(Value::Boolean(true)));
            }
            at = self.moves(st, step)?;
            left |= at;
        }
        if left && let Some(key) = stood_on {
            self.go_to_key_without_link(st, &key)?;
        }
        self.go_to_key_miss(st, result_used || !looked).map(Some)
    }

    /// The answer of the move `how` on part `st`.
    fn moves(&mut self, st: &St, how: PageMethod) -> Result<bool, Signal> {
        Ok(matches!(self.page_move(st, how)?, Value::Boolean(true)))
    }

    /// Whether the ListPart `st` stands on its first line and a value typed on it is not saved: First() leaves that line and
    /// answers No, a search looks at it (`FNDL_typed_FFu`).
    fn on_typed_first_line(st: &St) -> bool {
        let s = st.borrow();
        s.dirty && s.held_lines.as_ref().is_some_and(HeldLines::on_first_line)
    }
}
