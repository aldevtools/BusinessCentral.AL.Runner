//! The insert a top-level card makes after `TestPage.OpenNew` and a typed key, for the xRec of the insert triggers of the table
//! extensions of Location (assumption `xrec-ext-triggers-page-caller`, `records/page_insert_xrec.rs`; corpus probe `XRecPageCallerTests.al`,
//! corpus PR 2189). BC inserts the row at the TestPage step after the key, never at the SetValue of the key, and the extensions'
//! triggers get the page's xRec: the blank new record, or the record after the page's OnNewRecord.
//!
//! The page's facts, each by equality: open in mode New on a draft row, a Card with no part, no host and a source table, the
//! row's whole primary key typed, and the test call that makes the insert ([`Session::insert_cause_measured`]), one of the
//! measured ones: a SetValue of a field outside the key on a page without DelayedInsert (`Card_OpenNew_CodeAndName`,
//! `CardOnNewKey_OpenNew_Name`), `Close` (`Card_OpenNew_CodeOnly`, `CardDel_OpenNew_Key_Close`, `CardDel_OpenNew_KeyName_Close`,
//! `CardDelOnNewKey_OpenNew_Name_Close`), `New()` (`Card_OpenNew_Key_New`, `CardDel_OpenNew_Key_New`,
//! `StdLocationCard_OpenNew_Key_New`) and an action of a page with DelayedInsert (`CardDel_OpenNew_Key_Action`, with only the
//! key typed: [`Session::save_delayed_card_before_action`] makes that insert at the action, as BC does, where DelayedInsert
//! otherwise leaves the row to `Close`). Before that call the test did only `OpenNew` and SetValue. A list, a part, any other
//! call (Next, GoToKey, OK, an action of a page without DelayedInsert, a SetValue of the key) and a card that inserts before its key is
//! typed (a Name typed first: the runtime's page inserts a blank-key row there) keep the refusing xRec.
//! The record side adds the table and the call site.

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

impl Session {
    /// `Insert(true)` of the page's `rec`, as the page makes it when the key is typed on the draft row of a card opened with
    /// OpenNew, with the extensions' insert triggers getting the page's xRec when the shape is the measured one.
    pub(super) fn insert_typed_card_row(&mut self, st: &St, rec: &Rec) -> Result<Value, Signal> {
        let caller = {
            let s = st.borrow();
            let card = s.open && s.mode == PageMode::New && s.draft && s.host.is_none() && s.parts.is_empty();
            drop(s);
            // An error of the property read (several page extensions set DelayedInsert) keeps main's plain insert: no refusal here.
            let delayed = if card {
                self.card_draft_delayed(st).unwrap_or(None)
            } else {
                None
            };
            (delayed.is_some_and(|(d, _)| self.insert_cause_measured(st, d)) && self.key_typed(rec))
                .then(|| self.card_insert_caller(rec, self.page_xrec_fields(st)))
                .flatten()
                .or_else(|| {
                    let part = self.linked_list_part(st);
                    part.then(|| Self::part_insert_caller(rec, self.page_xrec_fields(st)))
                })
        };
        let outer = std::mem::replace(&mut self.pages.card_insert, caller);
        let inserted = self.record_op(RecordOp::Insert, rec, &mut [Value::Boolean(true)]);
        self.pages.card_insert = outer;
        inserted
    }
}

impl Session {
    /// The new row of an open card over a table, not a part: `(delayed, plain)`, whether the page has DelayedInsert and whether it
    /// has no page extension and no view of its own; `None` when the page is not that shape.
    pub(super) fn card_draft_delayed(&self, st: &St) -> Result<Option<(bool, bool)>, Signal> {
        if !st.borrow().open || !st.borrow().draft || st.borrow().host.is_some() || !st.borrow().parts.is_empty() {
            return Ok(None);
        }
        if !self.has_source(st) || !self.is_card(st) || self.is_request_page(st) {
            return Ok(None);
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let delayed =
            effective_prop(&engine, object, "DelayedInsert")?.is_some_and(|v| v.trim().eq_ignore_ascii_case("true"));
        let extended = engine.program.objects[object]
            .page
            .as_ref()
            .is_some_and(|p| !p.extensions.is_empty());
        // A filtered view stamps the new row (corpus:"W2 Glob Tests" FilterStamp_*): not this shape.
        let own_props_pinned = ["SourceTableView", "SourceTableTemporary", "Editable", "InsertAllowed"]
            .iter()
            .all(|p| effective_prop(&engine, object, p).ok().flatten().is_none());
        Ok(Some((delayed, !extended && own_props_pinned)))
    }

    /// The test call that makes the insert is a measured one (see the module header), with only `OpenNew` and SetValue before it.
    fn insert_cause_measured(&self, st: &St, delayed: bool) -> bool {
        let (cause, before) = {
            let s = st.borrow();
            let Some((cause, before)) = s.test_calls.split_last().filter(|_| !s.test_calls_overflow) else {
                return false;
            };
            (*cause, before.to_vec())
        };
        // Only OpenNew and SetValue before the cause, the key typed at most once, and then before every other field.
        let key_write = |c: &TestCall| matches!(c, TestCall::Write(i) if !self.control_outside_key(st, *i));
        let typed_only = before
            .iter()
            .all(|c| matches!(c, TestCall::Write(_) | TestCall::Page(PageMethod::OpenNew)))
            && match before.iter().filter(|c| key_write(c)).count() {
                0 => true,
                1 => before
                    .iter()
                    .find(|c| matches!(c, TestCall::Write(_)))
                    .is_some_and(key_write),
                _ => false,
            };
        typed_only
            && match cause {
                TestCall::Page(PageMethod::Close | PageMethod::New) => true,
                TestCall::Other(PageMethod::Invoke) => delayed,
                TestCall::Write(control) => !delayed && self.control_outside_key(st, control),
                _ => false,
            }
    }

    /// The action `idx` of a DelayedInsert card whose new row holds only its typed key stores the row before it runs, as BC does
    /// (corpus PR 2189 `CardDel_OpenNew_Key_Action`: the insert triggers log right after the action, not at `Close`). Only for the
    /// measured shape (the measured caller of [`Session::card_insert_caller`], an action with OnAction and no RunObject); every other
    /// DelayedInsert card keeps its row until `Close`.
    pub(super) fn save_delayed_card_before_action(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        let engine = self.engine();
        let control = &page_of(&engine, st).controls[idx];
        // Main read no page property before an action: check the action first, and a failed DelayedInsert read (several page
        // extensions set it) keeps main's answer, the row stays until Close.
        if !st.borrow().dirty || control.run_object.is_some() || control.trigger("onaction").is_none() {
            return Ok(());
        }
        if self.card_draft_delayed(st).unwrap_or(None) != Some((true, true)) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let fresh = self.initial_fields(table.object as usize);
        let key_only = {
            let r = rec.borrow();
            (0..r.fields.len())
                .filter(|f| !table.keys[0].contains(f))
                .all(|f| Self::same_values(std::slice::from_ref(&r.fields[f]), std::slice::from_ref(&fresh[f])))
        };
        let measured = key_only
            && self.key_typed(&rec)
            && self.insert_cause_measured(st, true)
            && self.card_insert_caller(&rec, Vec::new()).is_some();
        if measured {
            assume(Assumption::XRecExtTriggersPageCaller);
            self.save_row(st)?;
        }
        Ok(())
    }

    /// No field of the primary key of `rec`'s table holds its type's default value.
    pub(super) fn key_typed(&self, rec: &Rec) -> bool {
        let Ok(table) = self.table(rec) else {
            return false;
        };
        let r = rec.borrow();
        table.keys[0].iter().all(|&k| {
            let blank = Value::default_for(&table.fields[k].ty);
            !Self::same_values(std::slice::from_ref(&r.fields[k]), std::slice::from_ref(&blank))
        })
    }
}
