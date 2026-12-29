//! What a page does after a No vetoed the insert that a SetValue outside the key makes (DelayedInsert off, the page opened
//! with OpenNew, no row with the key stored): corpus PR 3020, the `VetoedWrite*` cells, whoever says the No.
//!
//! The SetValue raises the filtered-view error and the page keeps the typed row as an edit of a row that is not stored.
//! The call that leaves it runs OnModifyRecord and the table's OnModify, and the write finds no row:
//!
//! | call | Card | List | ListPart |
//! |---|---|---|---|
//! | Close | closes, unhandled message | error, stays open | error, stays open |
//! | an action, New, GoToKey, Next | unhandled message, row kept | silent, answers No, row dropped | as List |
//! | Previous | unhandled message, row kept | answers No, no save, row kept | silent, answers No, row dropped |
//! | OK | unhandled message, stays open | silent, stays open | silent, stays open |
//!
//! An action does not run, and no Close here runs OnClosePage. Every other call than a field read is refused.
//!
//! Entry points: `hold_vetoed_insert` (from the draft's insert) and `answer_after_vetoed_insert` (from a page call and a
//! control call).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// The page type the new row belongs to, one column of the table above.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Column {
    Card,
    List,
    Part,
}

/// Where the page stands after the veto.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Step {
    /// The typed row waits for the call that leaves it.
    Kept,
    /// The row was dropped: Close closes without an error.
    Dropped,
    /// No later call but a field read is measured.
    Ended,
}

/// The state of a page tree whose new row was vetoed at a write (on the root, `PageState::vetoed_insert`).
#[derive(Debug, Clone)]
pub struct VetoedInsert {
    column: Column,
    step: Step,
    /// The part that holds the row; `None` for the page itself.
    part: Option<St>,
    /// The typed row. The page shows it after each of the errors, which would else undo the SetValue.
    typed: Vec<Value>,
    /// The insert ran before the SetValue stored its value: `typed` is taken again after the write.
    awaits_value: bool,
}

impl Session {
    /// Whether the insert a SetValue on `st` just made was vetoed and held: its error waits until the value is written.
    pub(super) fn vetoed_insert_awaits_value(st: &St) -> bool {
        let root = Self::tree_root(st).0;
        let r = root.borrow();
        r.vetoed_insert.as_ref().is_some_and(|v| v.awaits_value)
    }

    /// The SetValue whose insert was vetoed has stored its value: the page keeps the row with it (the shown value and
    /// OnModifyRecord's Rec in the `VetoedWrite*` cells).
    pub(super) fn vetoed_insert_value_written(&mut self, st: &St) {
        if !Self::vetoed_insert_awaits_value(st) {
            return;
        }
        let typed = self.page_rec(st).borrow().fields.to_vec();
        let root = Self::tree_root(st).0;
        if let Some(v) = &mut root.borrow_mut().vetoed_insert {
            v.typed = typed;
            v.awaits_value = false;
        }
    }

    /// Keeps the new row of `st` that a No just vetoed at a write, when the page is one of the measured columns. The caller
    /// raises the filtered-view error then.
    pub(super) fn hold_vetoed_insert(&mut self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        let root = Self::tree_root(st).0;
        let hosted = !Rc::ptr_eq(&root, st);
        let list = self.is_list(st);
        let column = match (hosted, list) {
            (true, true) => Column::Part,
            (false, true) if st.borrow().parts.is_empty() => Column::List,
            (false, false) if self.is_card(st) && st.borrow().parts.is_empty() => Column::Card,
            _ => return Ok(false),
        };
        let opened = {
            let r = root.borrow();
            r.opened_by_test && !r.modal && !r.lookup && (hosted || r.mode == PageMode::New)
        };
        if !opened || rec.borrow().temporary || self.stored_row(rec)?.is_some() {
            return Ok(false);
        }
        // The error of the write alone is pinned in one cell; every later call passes the assumption in
        // `answer_after_vetoed_insert`.
        if !self.insert_veto_pinned(st)? {
            assume(Assumption::PageTriggerAnswerStartsYes);
        }
        let key = self.row_key(rec)?;
        {
            let mut s = st.borrow_mut();
            s.draft = false;
            s.dirty = true;
            s.cursor = Cursor::Row;
            s.insert_vetoed_by_ext = Some(key);
        }
        root.borrow_mut().vetoed_insert = Some(VetoedInsert {
            column,
            step: Step::Kept,
            part: hosted.then(|| st.clone()),
            typed: rec.borrow().fields.to_vec(),
            awaits_value: true,
        });
        Ok(true)
    }

    /// What call `m` answers on a page that shows a row whose write failed: this module's, or a swallowed save's
    /// (`part_save_swallowed.rs`). `None`: the call goes its usual way.
    pub(super) fn answer_after_lost_row(
        &mut self,
        st: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
        args: &[Value],
    ) -> Result<Option<Value>, Signal> {
        self.refuse_after_shown_edit(st, m, args.is_empty())?;
        match self.answer_after_vetoed_insert(st, m, target, args.is_empty())? {
            Some(v) => Ok(Some(v)),
            None => self.answer_after_swallowed_part_save(st, m, target, args),
        }
    }

    /// What call `m` on `st` (on `target` of it, or on the page itself) does while the tree has a vetoed new row (module
    /// header). `None`: the page has none, or the call reads a field.
    fn answer_after_vetoed_insert(
        &mut self,
        st: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
        reads: bool,
    ) -> Result<Option<Value>, Signal> {
        use PageMethod::*;
        let root = Self::tree_root(st).0;
        let Some(VetoedInsert {
            column,
            step,
            part,
            typed,
            ..
        }) = root.borrow().vetoed_insert.clone()
        else {
            return Ok(None);
        };
        assume(Assumption::PageTriggerAnswerStartsYes);
        let holder = part.unwrap_or_else(|| root.clone());
        if step != Step::Dropped {
            self.page_rec(&holder).borrow_mut().fields = typed.into();
            // The handle of `OK()`; the Invoke on it is the call.
            if reads && (m == Value && target.is_some() || m == OK && target.is_none()) {
                return Ok(None);
            }
        }
        let on_holder = Rc::ptr_eq(&holder, st);
        let on_root = Rc::ptr_eq(&root, st);
        let kind = self.target_kind(st, target);
        let ok = matches!(target, Some(ControlTarget::BuiltIn(n)) if n == "OK");
        let not_measured =
            || unsupported("a call on a page after its OnInsertRecord vetoed the insert of a SetValue (not pinned)");
        match (step, target, m) {
            (Step::Dropped, None, Close) if on_root => {
                self.end_vetoed_insert(&root);
                Ok(Some(super::Value::Null))
            }
            (Step::Kept, None, Close) if on_root => {
                let failed = self.save_vetoed_insert(&holder)?;
                if column == Column::Card {
                    self.end_vetoed_insert(&root);
                    return Err(self.not_available());
                }
                Self::vetoed_insert_step(&root, Step::Ended);
                Err(error_code(&failed, "TestWrapped"))
            }
            (Step::Kept, None, New | GoToKey | Next | Previous) if on_holder => {
                let answer = if m == New {
                    super::Value::Null
                } else {
                    super::Value::Boolean(false)
                };
                if column == Column::List && m == Previous {
                    return Ok(Some(answer));
                }
                self.leave_vetoed_insert(&root, &holder, column, Step::Dropped)?;
                Ok(Some(answer))
            }
            (Step::Kept, Some(_), Invoke) if kind == Some(ir::ControlKind::Action) => {
                self.leave_vetoed_insert(&root, &holder, column, Step::Dropped)?;
                Ok(Some(super::Value::Null))
            }
            (Step::Kept, Some(_), Invoke) if ok && on_root => {
                self.leave_vetoed_insert(&root, &holder, column, Step::Ended)?;
                Ok(Some(super::Value::Null))
            }
            _ => not_measured(),
        }
    }

    /// A call other than Close leaves the row: a Card raises and keeps it, a list goes to `next`.
    fn leave_vetoed_insert(&mut self, root: &St, holder: &St, column: Column, next: Step) -> Result<(), Signal> {
        self.save_vetoed_insert(holder)?;
        if column == Column::Card {
            if next == Step::Ended {
                Self::vetoed_insert_step(root, Step::Ended);
            }
            return Err(self.not_available());
        }
        Self::vetoed_insert_step(root, next);
        Ok(())
    }

    /// The message BC shows for a card whose row is gone (corpus PR 3020, `VetoedWriteCardClose`: no MessageHandler, so it
    /// is an error). What the call does after a handler took it is not measured.
    fn not_available(&mut self) -> Signal {
        const TEXT: &str =
            "The record that you tried to open is not available. The page will close or show the next record.";
        match self.ui_message(TEXT.into()) {
            Err(e) => e,
            Ok(()) => Signal::Unsupported(
                "a MessageHandler took the message of a card whose vetoed new row is gone (not pinned)".into(),
            ),
        }
    }

    fn vetoed_insert_step(root: &St, step: Step) {
        if let Some(v) = &mut root.borrow_mut().vetoed_insert {
            v.step = step;
        }
    }

    /// The tree closes without OnClosePage.
    fn end_vetoed_insert(&mut self, root: &St) {
        root.borrow_mut().vetoed_insert = None;
        self.mark_closed(root);
    }

    /// The modify of the row that is not stored: OnModifyRecord and the table's OnModify run, and what they wrote is rolled
    /// back with the write. Gives the text of the failure; every other end is refused or is the triggers' own error.
    fn save_vetoed_insert(&mut self, holder: &St) -> Result<String, Signal> {
        holder.borrow_mut().dirty = true;
        match self.save_row(holder) {
            Err(Signal::Error(e)) if e.code == "DB:RecordNotFound" => Ok(e.message.to_string()),
            Err(e) => Err(e),
            Ok(()) => unsupported(
                "the save of a new row after its OnInsertRecord vetoed the insert of a SetValue ended without an error (not pinned)",
            ),
        }
    }
}
