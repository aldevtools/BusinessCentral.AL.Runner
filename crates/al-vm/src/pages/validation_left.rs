//! What the validation triggers of the controls of a page over a temporary table left behind, by the state of Rec before and
//! after each trigger and not by its statements. `filter_eq_text.rs` reads it for a filter text that starts with `=`. Measured
//! by corpus PR 2919 "XA HXW Tests" and the matrix of tests/neighbors/filter-ext-events-review-r2: Business Central keeps the row
//! the test page shows when a trigger leaves Rec on another stored row, the runner shows Rec's until the test lands on a row.
//! Entry points: `noting_validation` (around each trigger), field `PageState::validation_left`.

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::page_op::PageMethod;

/// The worst state since the page opened, in this order.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, PartialOrd, Ord)]
pub enum ValidationLeft {
    /// Rec, its view and its row are as before the triggers, or as the test's landing after them left them.
    #[default]
    AsBefore,
    /// Rec stands on another stored row, and the test has not looked at the page since.
    OtherRow,
    /// Rec has another view or unsaved values, its row is gone, or the test looked at the page while it was on `OtherRow`: the
    /// runner's page differs from Business Central's.
    Unserved,
}

impl ValidationLeft {
    /// The test starts `call` on the page; `empty_action`: it invokes an action whose OnAction has no statement. On
    /// `OtherRow` only that Invoke, a landing and the filter are served: Business Central runs an action on the row the test
    /// page shows, the runner on Rec's (corpus PR 2923 "XA HXR P Tests" `P_NoneM_Show`, `P_NoneM_Modify`).
    pub fn call_started(&mut self, call: TestCall, empty_action: bool) {
        let measured = matches!(
            call,
            TestCall::Page(PageMethod::First | PageMethod::GoToKey | PageMethod::Filter)
                | TestCall::Other(PageMethod::GetFilter | PageMethod::SetFilter)
        );
        if !measured && !(empty_action && call == TestCall::Other(PageMethod::Invoke)) {
            self.looked_at();
        }
    }

    /// The test read or changed something of the page, or of a part of it, that follows the row it shows.
    pub fn looked_at(&mut self) {
        if *self == ValidationLeft::OtherRow {
            *self = ValidationLeft::Unserved;
        }
    }

    /// The test's `call` on the page ended; `landed`: it raised no error and did not answer No.
    pub fn call_ended(&mut self, call: TestCall, landed: bool) {
        let landing = matches!(call, TestCall::Page(PageMethod::First | PageMethod::GoToKey));
        if *self == ValidationLeft::OtherRow && landing {
            *self = match landed {
                true => ValidationLeft::AsBefore,
                false => ValidationLeft::Unserved,
            };
        }
    }
}

impl Session {
    /// Runs `code`, a trigger of the validation of a control of `st` (its own OnValidate, or an OnBeforeValidate or
    /// OnAfterValidate that an extension adds), and notes in `PageState::validation_left` what it left. Only on a page whose
    /// '=' filter reads it (`validation_state_read`), over a temporary Rec: the note reads every row of that table.
    pub(super) fn noting_validation<T>(&mut self, st: &St, code: impl FnOnce(&mut Self) -> T) -> T {
        if !self.has_source(st) || !self.page_rec(st).borrow().temporary || !self.validation_state_read(st) {
            return code(self);
        }
        let before = self.page_rec(st).borrow().working_copy();
        let found = self
            .row_as_stored(&before)
            .and_then(|stored| Ok((stored, self.keys_held(st)?)));
        let result = code(self);
        let left = match found {
            Ok((stored, keys)) => self.left_by_trigger(st, before, stored, keys),
            Err(e) => Err(e),
        }
        .unwrap_or(ValidationLeft::Unserved);
        let mut s = st.borrow_mut();
        s.validation_left = left.max(s.validation_left);
        drop(s);
        result
    }

    /// What a trigger left that found Rec as `before`, whose row in the table was `stored`, the table holding the rows of
    /// `keys`. `OtherRow` only with the same rows: after a trigger that inserted one before the first and moved to it,
    /// Business Central's First lands elsewhere (cell E_InsertFront_Land of the matrix).
    fn left_by_trigger(
        &mut self,
        st: &St,
        before: RecordState,
        stored: Option<Vec<Value>>,
        keys: Vec<Vec<Value>>,
    ) -> Result<ValidationLeft, Signal> {
        let identical = |a: &[Value], b: &[Value]| a.len() == b.len() && a.iter().zip(b).all(|(x, y)| x.identical(y));
        let rec = self.page_rec(st);
        let now = rec.borrow().working_copy();
        let same_marks = now.marks.len() == before.marks.len()
            && now.marks.iter().zip(&before.marks).all(|(a, b)| Self::same_key(a, b));
        if !Self::same_view(&now, &before) || !same_marks {
            return Ok(ValidationLeft::Unserved);
        }
        let unchanged = identical(&now.fields, &before.fields);
        let row = self.row_as_stored(&now)?;
        Ok(match (stored, row) {
            (None, None) if unchanged => ValidationLeft::AsBefore,
            (Some(_), Some(row)) if unchanged || identical(&now.fields, &row) => {
                match self.on_saved_row(&rec, &before)? {
                    true => ValidationLeft::AsBefore,
                    false => {
                        let now_keys = self.keys_held(st)?;
                        match now_keys.len() == keys.len() && now_keys.iter().zip(&keys).all(|(a, b)| identical(a, b)) {
                            true => ValidationLeft::OtherRow,
                            false => ValidationLeft::Unserved,
                        }
                    }
                }
            }
            _ => ValidationLeft::Unserved,
        })
    }

    /// Whether action `idx` of page `st` is one of the page whose OnAction has no statement (action `Nop` of "XA HXR Host").
    pub(super) fn action_does_nothing(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let Some(c) = page_of(&engine, st).controls.get(idx) else {
            return false;
        };
        let routines = &engine.program.objects[st.borrow().object as usize].routines;
        c.owner.is_none()
            && c.ext_triggers.is_empty()
            && c.run_object.is_none()
            && c.trigger("onaction")
                .and_then(|r| routines.get(r))
                .is_some_and(|r| r.body.stmts().iter().all(|s| matches!(s, ir::Stmt::Pos(_))))
    }

    /// The primary keys of the rows the temporary table of the page's Rec holds, in key order, read as no store access.
    fn keys_held(&mut self, st: &St) -> Result<Vec<Vec<Value>>, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let cx = self.cx.clone();
        let rows = self.store_for(&rec)?.read_silently(|s| s.stored_rows(&cx, &table));
        Ok(rows.iter().map(|row| table.primary_key(row)).collect())
    }

    /// The stored row with the primary key of `rec`. The trigger around it sees nothing of the lookup.
    fn row_as_stored(&mut self, rec: &RecordState) -> Result<Option<Vec<Value>>, Signal> {
        let ret_used = self.ret_used;
        let row = self.stored_row(&Rc::new(RefCell::new(rec.working_copy())));
        self.ret_used = ret_used;
        row
    }
}
