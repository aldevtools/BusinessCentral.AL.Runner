//! Which pages, opens and keys the cells of the page trigger answers measure (corpus PR 3020, PageTriggerAnswerRules.al
//! and its standalone cells). It is the one gate of assumption `page-trigger-answer-starts-yes` for OnInsertRecord and
//! OnModifyRecord: on every other page the trigger's answer and its end stay as before.
//!
//! | fact | measured |
//! |---|---|
//! | page | a Card or a List without parts, or a ListPart directly on a Card; no AutoSplitKey |
//! | source | a stored table; a temporary one only for the insert at a write on a List or a Card opened with OpenNew |
//! | open | by the test, not modal, for a modify; for an insert the routes of `vetoed_insert.rs`, or a stored key |
//! | key of a new row | typed, not blank |
//! | before an insert | no action of the page invoked; on a List or a part, no move that makes the insert |
//! | temporary Card | the page's own named return value, no extension trigger; the test typed the key, then writes outside it |
//!
//! Entry points: `unmeasured_save` (before the trigger runs), `measured_column` (the page alone),
//! `temporary_card_write`.

use super::pinned_shape::{TestCall, TreeCall};
use super::tree_gap::TreeGap;
use super::vetoed_insert::Column;
use super::*;
use crate::state::UnmeasuredAnswers;
use al_builtins::page_op::PageMethod;

/// The save of the page's row whose trigger answer ran the assumption (`PageState::preset_save`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PresetSave {
    InsertYes,
    Modify,
}

impl Session {
    /// The column of the cells the page of `st` belongs to; `None` for a page type or part nobody measured.
    pub(super) fn measured_column(&self, st: &St) -> Option<Column> {
        if self.has_auto_split_key(st) {
            return None;
        }
        let page_type = |p: &St| self.engine.object_facts[p.borrow().object as usize].page_type_lower();
        let root = Self::tree_root(st).0;
        if !Rc::ptr_eq(&root, st) {
            let part = page_type(st) == "listpart" && page_type(&root) == "card" && root.borrow().host.is_none();
            return (part && self.is_list(st)).then_some(Column::Part);
        }
        match page_type(st) {
            _ if !st.borrow().parts.is_empty() => None,
            "list" if self.is_list(st) => Some(Column::List),
            "card" if !self.is_list(st) => Some(Column::Card),
            _ => None,
        }
    }

    /// Whether the save of the row of `st` that is about to run the trigger `name` is one no cell measures: its answer and
    /// its end then stay as before the assumption.
    pub(super) fn unmeasured_save(&mut self, st: &St, name: &str) -> Result<bool, Signal> {
        if !self.has_source(st) {
            return Ok(true);
        }
        let Some(column) = self.measured_column(st) else {
            return Ok(true);
        };
        let root = Self::tree_root(st).0;
        // The save of a kept row belongs to the write whose insert the gate let through.
        if root.borrow().vetoed_insert.is_some() {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let temporary = rec.borrow().temporary;
        let by_test = {
            let r = root.borrow();
            r.opened_by_test && !r.modal && !r.lookup && !temporary
        };
        if name != "oninsertrecord" {
            // The row an extension's No kept out at an insert that went main's way is not stored: its modify goes the same way.
            let kept_out = st.borrow().insert_vetoed_by_ext.clone();
            let same = matches!(&kept_out, Some(k) if Self::same_key(k, &self.row_key(&rec)?));
            return Ok(!by_test || same);
        }
        let table = self.table(&rec)?;
        if Self::key_is_blank(&rec, &table)? || Self::unmeasured_insert_history(&root, column) {
            return Ok(true);
        }
        if Self::vetoed_insert_route(&root, column, temporary).is_some() || self.temporary_card_write(st) {
            return Ok(false);
        }
        // A Card after OpenEdit and New is measured with a stored key only (the standalone `E W k1` cells).
        Ok(!by_test || self.gate_read(|s| s.stored_row(&rec))?.is_none())
    }

    /// What no cell measures of the save that is about to run the trigger `name`: the whole save, or else single answers.
    pub(super) fn measure_save(&mut self, st: &St, name: &str) -> Result<(bool, UnmeasuredAnswers), Signal> {
        let unmeasured = self.pages.stale_row || self.unmeasured_save(st, name)?;
        let answers = match unmeasured {
            true => Default::default(),
            false => self.unmeasured_answers(st, name)?,
        };
        Ok((unmeasured, answers))
    }

    /// The answers of a measured save's trigger that no cell has: an insert after a call that raised, an insert on a
    /// stored key (a ListPart under a host opened with OpenNew is measured), and a modify of a part's row that a call on
    /// a control of the host page saves.
    fn unmeasured_answers(&mut self, st: &St, name: &str) -> Result<UnmeasuredAnswers, Signal> {
        let mut unmeasured = UnmeasuredAnswers::default();
        let root = Self::tree_root(st).0;
        let part = !Rc::ptr_eq(&root, st);
        if name == "onmodifyrecord" {
            let last = root.borrow().tree_calls.last().copied();
            if let Some(c) = last.filter(|c| part && c.part.is_none() && c.control.is_some()) {
                unmeasured.no = true;
                unmeasured.yes = c.call == TestCall::Other(PageMethod::Invoke);
            }
            return Ok(unmeasured);
        }
        unmeasured.no = root.borrow().tree_calls.iter().any(|c| c.failed);
        let rec = self.page_rec(st);
        let temporary = rec.borrow().temporary;
        if !temporary
            && !(part && root.borrow().mode == PageMode::New)
            && self.gate_read(|s| s.stored_row(&rec))?.is_some()
        {
            unmeasured.yes = true;
            unmeasured.no |= !self.page_property_true(st, "DelayedInsert");
        }
        Ok(unmeasured)
    }

    /// Calls on the page before an insert that no cell has: an action of the page was invoked, or the insert is made by
    /// a move on a list.
    fn unmeasured_insert_history(root: &St, column: Column) -> bool {
        use PageMethod::{First, Invoke, Last, Next, Previous};
        let r = root.borrow();
        let action = |c: &TreeCall| c.call == TestCall::Other(Invoke) && c.control.is_some();
        let moving = matches!(
            r.tree_calls.last().map(|c| c.call),
            Some(TestCall::Page(First | Last | Next | Previous))
        );
        r.tree_calls.iter().any(action) || column != Column::Card && moving
    }

    /// Marks `st` when the answer of its save ran the assumption.
    pub(super) fn mark_preset_save(&mut self, st: &St, name: &str, answer: Option<bool>) {
        let mark = match name {
            "oninsertrecord" if answer != Some(false) => PresetSave::InsertYes,
            // An action saves the new row again: the page still stands on it.
            "onmodifyrecord" if st.borrow().preset_save != Some(PresetSave::InsertYes) => PresetSave::Modify,
            _ => return,
        };
        if self.pages.preset_ran {
            st.borrow_mut().preset_save = Some(mark);
        }
    }

    /// The calls after such a save that BC answers in a way the runner does not have: a Next off a row the preset Yes
    /// inserted on a list (BC goes to a blank new row), and a move back on a list after the test wrote records itself (BC
    /// shows the row as it was read before).
    pub(super) fn refuse_after_preset_save(&mut self, st: &St, m: PageMethod) -> Result<(), Signal> {
        use PageMethod::{First, Last, Next, Previous};
        let Some(mark) = st.borrow().preset_save else {
            return Ok(());
        };
        let root = Self::tree_root(st).0;
        let what = match m {
            Next if mark == PresetSave::InsertYes && self.is_list(st) => "Next() off the new row of a list",
            First | Last | Next | Previous
                if mark == PresetSave::Modify && self.is_list(st) && Self::test_wrote_between_calls(&root) =>
            {
                "a move on a list after the test wrote records"
            }
            _ => return Ok(()),
        };
        unsupported(format!(
            "{what} after a page trigger that answered the save of this row (not pinned)"
        ))
    }

    fn test_wrote_between_calls(root: &St) -> bool {
        !matches!(root.borrow().tree_gap, TreeGap::None | TreeGap::DeletedOtherTable)
    }

    /// The one cell of a temporary Card: corpus PR 3020, Insert_VetoedOnTemporaryCard_SetValueRaises. No cell measures what
    /// the page holds after it, an insert that another call makes, or another form of the trigger.
    pub(super) fn temporary_card_write(&self, st: &St) -> bool {
        let opened = {
            let s = st.borrow();
            s.opened_by_test && !s.modal && !s.lookup && s.mode == PageMode::New
        };
        if !opened || self.measured_column(st) != Some(Column::Card) || !self.page_rec(st).borrow().temporary {
            return false;
        }
        let engine = self.engine.clone();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let named = page.triggers.iter().any(|(n, r)| {
            let routine = &engine.program.objects[object].routines[*r];
            n == "oninsertrecord"
                && !super::has_exit(&routine.body)
                && routine
                    .ret_local
                    .is_some_and(|l| ir::walk::assigned_on_every_run(&routine.body, &ir::Place::Local(l)))
        });
        named
            && !page.ext_triggers.iter().any(|(n, ..)| n == "oninsertrecord")
            && matches!(Self::test_calls_all_succeeded(st).as_deref(), Some([TestCall::Write(k), TestCall::Write(f)])
                if !self.control_outside_key(st, *k) && self.control_outside_key(st, *f))
    }
}
