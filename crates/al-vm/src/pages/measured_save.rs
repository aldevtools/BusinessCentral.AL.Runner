//! Which pages, opens and keys the cells of the page trigger answers measure (corpus PR 3020, PageTriggerAnswerRules.al
//! and its standalone cells). It is the one gate of assumption `page-trigger-answer-starts-yes` for OnInsertRecord and
//! OnModifyRecord: on every other page the trigger's answer and its end stay as before.
//!
//! | fact | measured |
//! |---|---|
//! | page | a Card or a List without parts, or a ListPart directly on a Card; no AutoSplitKey |
//! | source | a stored table; a temporary one only for the insert on a List opened with OpenNew |
//! | open | by the test, not modal; else only the insert on the routes of `vetoed_insert.rs` |
//! | key of a new row | typed, not blank |
//!
//! Entry points: `unmeasured_save` (before the trigger runs), `measured_column` (the page alone).

use super::vetoed_insert::Column;
use super::*;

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
            return Ok(!by_test);
        }
        let table = self.table(&rec)?;
        Ok(Self::key_is_blank(&rec, &table)?
            || !by_test && Self::vetoed_insert_route(&root, column, temporary).is_none())
    }
}
