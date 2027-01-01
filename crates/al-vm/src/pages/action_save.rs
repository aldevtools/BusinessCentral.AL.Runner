//! Whether the client saves the row around a page action. Entry points: `Session::saves_edit_before_action` (the typed edit,
//! before the trigger) and `Session::client_saves_after_action` (the row, after it).
//!
//! The decision after the action has two inputs: Rec as the trigger found it (`ActionStart`, taken after the save of a typed
//! edit), and the stored row after the action, which shows what the action wrote itself (`RowChange`). Only stored fields
//! count; a FlowField never does, calculated or assigned:
//!
//! | the action | OpenEdit | OpenView |
//! |---|---|---|
//! | changed no stored field of Rec | no save | no save |
//! | changed Rec and wrote it with Modify | no save | no save |
//! | only assigned a stored field of Rec | one save | no save |
//!
//! OnModifyRecord runs only with a save of the client. Served through the assumption
//! document-part-action-calculated-field-not-dirty, on the pages of `Session::save_rule_measured`; every other page keeps
//! the earlier answer (`Session::rec_changed_by_action`, `Session::saved_by_action`), which saves whenever Rec differs from
//! the start and from the stored row, FlowFields included.

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_ir::PageType;

/// What became of the edit the test typed before an action (`Session::save_typed_edit`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum TypedEdit {
    /// The page held no unsaved edit.
    None,
    /// The page reads its row once more before the trigger, as a clean page does.
    RereadOnly,
    /// The save read the page again and loaded its parts.
    LoadedParts,
    /// Any other edit: saved without a read, or left to the reads of OnFindRecord and OnNextRecord.
    Other,
}

/// The row as the action's trigger found it.
pub(super) struct ActionStart {
    /// Rec, after the save of a typed edit and the read before the trigger.
    pub(super) fields: Vec<Value>,
    /// The test typed a value that was not saved when it invoked the action.
    typed: bool,
    /// The stored row held the stored fields of `fields`. False when a typed edit did not reach the store, or when the row
    /// was written elsewhere after the page read it.
    in_store: bool,
}

/// What an action did to the row, by its stored fields.
#[derive(Clone, Copy, PartialEq, Eq)]
enum RowChange {
    /// Nothing: Rec and the stored row are as at the start.
    Nothing,
    /// Rec is as at the start; the action wrote the stored row through another record.
    OtherRecord { committed: bool },
    /// Rec changed, and the stored row holds the change.
    Written,
    /// Rec changed, and the stored row is as at the start.
    Assigned,
}

impl Session {
    /// Rec of page `st` before the action's trigger; `None` where the page stands on no stored row.
    pub(super) fn action_start(&mut self, st: &St, typed: bool) -> Result<Option<ActionStart>, Signal> {
        if !self.has_source(st) || st.borrow().cursor != Cursor::Row || st.borrow().draft {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        self.action_start_on(&rec, typed).map(Some)
    }

    /// The start of an action on the row `rec` read.
    pub(super) fn action_start_on(&mut self, rec: &Rec, typed: bool) -> Result<ActionStart, Signal> {
        let fields = rec.borrow().fields.to_vec();
        let in_store = match self.stored_row(rec)? {
            Some(stored) => self.same_stored_fields(rec, &fields, &stored)?,
            None => false,
        };
        Ok(ActionStart {
            fields,
            typed,
            in_store,
        })
    }

    /// Saves the edit the client sends before action `idx` (a control SetValue left the page dirty), and says how.
    pub(super) fn save_typed_edit(&mut self, st: &St, idx: usize, was_dirty: bool) -> Result<TypedEdit, Signal> {
        if !was_dirty {
            return Ok(TypedEdit::None);
        }
        let engine = self.engine();
        let on_action = page_of(&engine, st).controls[idx].trigger("onaction").is_some();
        let no_run_object = page_of(&engine, st).controls[idx].run_object.is_none();
        let finds = self.declares(st, "onfindrecord");
        let nexts = self.declares(st, "onnextrecord");
        let on_row = self.has_source(st)
            && st.borrow().open
            && st.borrow().cursor == Cursor::Row
            && !st.borrow().draft
            && no_run_object
            && on_action;
        // The saved row is read again: OnAfterGetRecord of the base runs before the
        // action (corpus:"Probe Page Ext Base Access"/ExtensionControls_BoundToBaseVariables_ReadAndWriteThem, where the base
        // copies a variable an extension control set into a variable the action logs).
        // A page with OnAfterGetRecord reads that row as a clean page does, and nothing more
        // (corpus:"PC Reads Probe"/Card_DirtyPage_ReadsAfterEachAction and
        // List_DirtyPage_ReadsAfterEachAction: one OnAfterGetRecord before the action body, no
        // OnAfterGetCurrRecord); the reads after it follow in the caller.
        // After a GoToKey that moved a list without OnAfterGetCurrRecord a SetValue before the action changes nothing in what it
        // reads, also on a list with OnFindRecord and OnNextRecord (pages/list-order/QgGoToKeyNextCall.al:477
        // Nav_GoToKey_ThenSetValue_ThenAction `action_log` as in Nav_GoToKey_ThenActionWithoutUpdate_Twice).
        let goto_nav = st.borrow().after_goto.active()
            && self.is_list(st)
            && finds
            && nexts
            && !self.declares(st, "onaftergetcurrrecord");
        if self.declares(st, "onaftergetrecord")
            && (!finds && !nexts || finds && self.declares(st, "onaftergetcurrrecord") || goto_nav)
            && on_row
        {
            if st.borrow().host.is_none() {
                // The edit reaches the server with the action, so the rows read after it hold it
                // (Name reads 'dirty' after the action in the same tests).
                self.save_row(st)?;
            }
            return Ok(TypedEdit::RereadOnly);
        }
        // A top-level card with OnAfterGetCurrRecord and without OnAfterGetRecord saves the edit before the action and reads
        // nothing before its trigger (corpus master 97c29f86, corpus:"LT Y17 SR Tests"/PgSave_ActionDeletesEditedRow_Card
        // PgSave_ActionDeletesEditedRow_Card `invoke log` `P.OnModifyRecord:A/edited;T.OnModify:A/edited/No;P.Finish:A/edited;...`).
        // The Documents that do the same: `saves_edit_before_action`.
        if st.borrow().host.is_none()
            && on_row
            && (self.is_card(st)
                && self.declares(st, "onaftergetcurrrecord")
                && !self.declares(st, "onaftergetrecord")
                && !finds
                && !nexts
                || self.saves_edit_before_action(st))
        {
            self.save_row(st)?;
            return Ok(TypedEdit::Other);
        }
        if finds || nexts {
            return Ok(TypedEdit::Other);
        }
        let runs_trigger = no_run_object
            && (on_action
                || !self.ext_action_triggers(st, idx, "onbeforeaction").is_empty()
                || !self.ext_after_action(st, idx).is_empty());
        self.save_edit_and_refresh(st, runs_trigger)?;
        st.borrow_mut().refresh.cancel();
        Ok(TypedEdit::LoadedParts)
    }

    /// Whether the client saves a typed edit before the action's trigger and reads nothing in between, on a Document that
    /// declares OnAfterGetCurrRecord alone, or OnFindRecord with OnNextRecord. The caller handles the other trigger sets.
    /// Measured with and without parts, on a real and on a temporary Rec, and with OnModifyRecord on a page with
    /// OnAfterGetCurrRecord: with parts, or without parts on a temporary Rec
    /// (document-part-action-calculated-field-not-dirty).
    pub(super) fn saves_edit_before_action(&mut self, st: &St) -> bool {
        let measured = self.edit_saved_first_measured(st);
        if measured {
            assume(Assumption::DocumentPartActionCalculatedFieldNotDirty);
        }
        measured
    }

    /// Whether the client saves the row after the action. `stored`: the row with Rec's key after the action. `deleted`: the
    /// action deleted the row.
    pub(super) fn client_saves_after_action(
        &mut self,
        st: &St,
        start: &ActionStart,
        stored: Option<&[Value]>,
        deleted: bool,
    ) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        // A change the action saved itself (`Rec.Modify()` in the action) is not saved again: the page runs no OnModify for
        // it (corpus:"W2 Glob Tests"/Modify_ActionCallsModifyItself).
        let saved = self.saved_by_action(st, &rec, stored)?;
        let changed = self.rec_changed_by_action(st, &start.fields, deleted, start.typed)?;
        if !changed || saved || deleted {
            return Ok(false);
        }
        let Some(change) = self.row_change(&rec, &start.fields, stored)? else {
            return Ok(true);
        };
        if self.pinned_document_view(st, start, change) {
            return Ok(false);
        }
        if !start.in_store || !self.save_rule_measured(st, start.typed, change) {
            return Ok(true);
        }
        assume(Assumption::DocumentPartActionCalculatedFieldNotDirty);
        Ok(false)
    }

    /// What the action did to the row, or `None` where the table above does not say it: another primary key in Rec, a changed
    /// field that is neither stored nor a FlowField, a temporary Rec, no stored row, or a stored row that changed and does not
    /// hold what Rec holds.
    fn row_change(
        &mut self,
        rec: &Rec,
        start: &[Value],
        stored: Option<&[Value]>,
    ) -> Result<Option<RowChange>, Signal> {
        let Some(stored) = stored else {
            return Ok(None);
        };
        let table = self.table(rec)?;
        let now = rec.borrow().fields.to_vec();
        if rec.borrow().temporary || !Self::same_key(&table.primary_key(&now), &table.primary_key(start)) {
            return Ok(None);
        }
        let schema = self.engine.program.objects[table.object as usize]
            .table
            .as_ref()
            .expect("table");
        let other_changed = table.fields.iter().enumerate().any(|(i, field)| {
            !field.stored
                && schema.fields.get(i).is_none_or(|field| field.calc.is_none())
                && !Self::same_values(&now[i..=i], &start[i..=i])
        });
        if other_changed {
            return Ok(None);
        }
        let rec_changed = !self.same_stored_fields(rec, &now, start)?;
        let row_changed = !self.same_stored_fields(rec, stored, start)?;
        Ok(match (rec_changed, row_changed) {
            (false, false) => Some(RowChange::Nothing),
            (false, true) => Some(RowChange::OtherRecord {
                committed: self.tx.open.writes.is_empty(),
            }),
            (true, false) => Some(RowChange::Assigned),
            (true, true) if self.same_stored_fields(rec, &now, stored)? => Some(RowChange::Written),
            (true, true) => None,
        })
    }

    /// Whether `a` and `b`, two rows of `rec`'s table, hold the same stored fields.
    pub(super) fn same_stored_fields(&self, rec: &Rec, a: &[Value], b: &[Value]) -> Result<bool, Signal> {
        let table = self.table(rec)?;
        Ok(a.len() == b.len()
            && a.len() == table.fields.len()
            && (table.fields.iter().enumerate())
                .all(|(i, field)| !field.stored || Self::same_but_unwritten_blobs(&a[i..=i], &b[i..=i])))
    }

    /// The pages and changes the cells of document-part-action-calculated-field-not-dirty measured. Each answers that the
    /// client does not save.
    fn save_rule_measured(&self, st: &St, typed: bool, change: RowChange) -> bool {
        use RowChange::*;
        let modify_trigger = self.declares_or_ext_declares(st, "onmodifyrecord");
        if self.modify_record_subscribed(st) {
            return false;
        }
        if typed {
            return match change {
                Nothing => self.typed_action_without_change_measured(st),
                OtherRecord { committed: true } | Written => {
                    self.edited_document_measured(st) && self.row_triggers_measured(st)
                }
                _ => false,
            };
        }
        let Some(edit) = Self::open_mode(st) else {
            return false;
        };
        let Some(page_type) = self.page_type(st).cloned() else {
            return false;
        };
        if self.hosted_list_part(st) {
            return edit && change == Nothing && !modify_trigger && self.row_triggers(st) == [false; 4];
        }
        let (by_test, caught) = {
            let s = st.borrow();
            (
                s.opened_by_test && !s.modal && !s.caught_by_trap && s.host.is_none(),
                (s.modal || s.caught_by_trap) && s.host.is_none(),
            )
        };
        if caught {
            return page_type == PageType::Document
                && !modify_trigger
                && self.row_triggers(st) == [false; 4]
                && change == (OtherRecord { committed: true });
        }
        if !by_test || !self.row_triggers_measured(st) {
            return false;
        }
        if modify_trigger {
            return matches!(page_type, PageType::Card | PageType::Document)
                && (matches!(
                    (edit, change),
                    (true, Nothing) | (false, OtherRecord { committed: true })
                )
                    // OpenView, on a Document with parts and one of the measured row trigger sets
                    // (corpus-pr3000:"APH Host Trigger Save Tests"/CM_View_Calc and the RM, RCM and FM cells alike).
                    || (!edit && change == Nothing && self.row_triggered(st)));
        }
        match page_type {
            PageType::Document => match change {
                Nothing | OtherRecord { .. } => true,
                Assigned => !edit && self.row_triggers(st) == [false; 4],
                Written => false,
            },
            PageType::Card => {
                matches!(
                    (edit, change),
                    (_, Nothing | OtherRecord { .. } | Written) | (false, Assigned)
                )
            }
            PageType::List => matches!(
                (edit, change),
                (_, Nothing | Written) | (true, OtherRecord { committed: true })
            ),
            PageType::Worksheet | PageType::ListPlus => edit && change == Nothing,
            _ => false,
        }
    }

    /// Whether the page is in the mode its open gave it: `Some(true)` for Edit, `Some(false)` for View.
    fn open_mode(st: &St) -> Option<bool> {
        let s = st.borrow();
        match s.mode {
            PageMode::Edit if !s.mode_switched_since_open => Some(true),
            PageMode::View if !s.mode_switched_since_open => Some(false),
            _ => None,
        }
    }

    /// The page of the cells with a typed edit: a top-level Document the test opened, with no subscriber to
    /// OnModifyRecord. BC takes a typed value on a page opened with OpenView too and saves it the same way; that is measured
    /// with parts, OnAfterGetCurrRecord alone and no OnModifyRecord.
    fn edited_document(&self, st: &St) -> bool {
        let opened = {
            let s = st.borrow();
            s.opened_by_test && !s.modal && !s.caught_by_trap && s.host.is_none()
        };
        opened
            && self.page_type(st) == Some(&PageType::Document)
            && !self.modify_record_subscribed(st)
            && match Self::open_mode(st) {
                Some(true) => true,
                Some(false) => {
                    !st.borrow().parts.is_empty()
                        && !self.declares_or_ext_declares(st, "onmodifyrecord")
                        && self.row_triggers(st) == [false, true, false, false]
                }
                None => false,
            }
    }

    /// The cells where an action writes after a typed edit: Edit mode, parts and no OnModifyRecord.
    fn edited_document_measured(&self, st: &St) -> bool {
        self.edited_document(st)
            && Self::open_mode(st) == Some(true)
            && !st.borrow().parts.is_empty()
            && !self.declares_or_ext_declares(st, "onmodifyrecord")
    }

    fn edit_saved_first_measured(&self, st: &St) -> bool {
        let modify = self.declares_or_ext_declares(st, "onmodifyrecord");
        self.edited_document(st)
            && match self.row_triggers(st) {
                // With OnModifyRecord and no part, measured on a temporary Rec only
                // (corpus-pr3000:"APH Host Trigger Save Tests"/Temp_GuardSolo).
                [false, true, false, false] => {
                    !modify || !st.borrow().parts.is_empty() || self.page_rec(st).borrow().temporary
                }
                [false, false, true, true] => !modify,
                _ => false,
            }
    }

    /// An action that changes no stored field after a typed edit: the pages of `edit_saved_first_measured`, and without
    /// OnModifyRecord also a page with no row trigger, or with parts and OnAfterGetRecord.
    fn typed_action_without_change_measured(&self, st: &St) -> bool {
        self.edit_saved_first_measured(st)
            || self.edited_document(st)
                && !self.declares_or_ext_declares(st, "onmodifyrecord")
                && match self.row_triggers(st) {
                    [false, false, false, false] => true,
                    [true, _, false, false] => !st.borrow().parts.is_empty(),
                    _ => false,
                }
    }

    /// A ListPart without OnModifyRecord on a Card the test opened.
    fn hosted_list_part(&self, st: &St) -> bool {
        let Some(host) = st.borrow().host.as_ref().and_then(|(host, _)| host.upgrade()) else {
            return false;
        };
        let opened = {
            let s = host.borrow();
            s.opened_by_test && !s.modal && !s.caught_by_trap && s.host.is_none()
        };
        opened
            && self.page_type(&host) == Some(&PageType::Card)
            && self.page_type(st) == Some(&PageType::Other("listpart".into()))
    }

    /// OnAfterGetRecord, OnAfterGetCurrRecord, OnFindRecord, OnNextRecord: which the page or an extension of it declares.
    fn row_triggers(&self, st: &St) -> [bool; 4] {
        [
            "onaftergetrecord",
            "onaftergetcurrrecord",
            "onfindrecord",
            "onnextrecord",
        ]
        .map(|name| self.declares_or_ext_declares(st, name))
    }

    /// No row trigger, or on a Document with parts one of the measured sets.
    fn row_triggers_measured(&self, st: &St) -> bool {
        matches!(self.row_triggers(st), [false, false, false, false]) || self.row_triggered(st)
    }

    /// A Document with parts that declares OnAfterGetRecord, OnAfterGetCurrRecord, both, or OnFindRecord with
    /// OnNextRecord.
    fn row_triggered(&self, st: &St) -> bool {
        matches!(
            self.row_triggers(st),
            [true, _, false, false] | [false, true, false, false] | [false, false, true, true]
        ) && self.page_type(st) == Some(&PageType::Document)
            && !st.borrow().parts.is_empty()
    }

    fn modify_record_subscribed(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.engine.events.is_subscribed(object, "onmodifyrecordevent")
    }

    /// The pinned shape itself, which needs no assumption (corpus:"PAG DocumentFlowField Tests"/CalculatedFieldDoesNotSaveStaleDocument,
    /// action corpus:pageextension:"Action Header Ext"/WriteCommittedDescription): a top-level Document without parts, opened by the test with
    /// OpenView, not edited, no OnModifyRecord and no subscriber to it. The action calculated FlowFields of Rec, assigned
    /// nothing, and committed its write through another record. The test's calls are exactly GoToRecord and this Invoke.
    fn pinned_document_view(&self, st: &St, start: &ActionStart, change: RowChange) -> bool {
        let opened = {
            let s = st.borrow();
            s.opened_by_test && !s.modal && !s.caught_by_trap && s.host.is_none() && s.parts.is_empty()
        };
        opened
            && !start.typed
            && change == (RowChange::OtherRecord { committed: true })
            && Self::open_mode(st) == Some(false)
            && self.page_type(st) == Some(&PageType::Document)
            && !self.page_rec(st).borrow().assigned
            && !self.declares_or_ext_declares(st, "onmodifyrecord")
            && !self.modify_record_subscribed(st)
            && Self::test_calls_all_succeeded(st).is_some_and(|calls| {
                calls.as_slice()
                    == [
                        TestCall::Page(PageMethod::GoToRecord),
                        TestCall::Other(PageMethod::Invoke),
                    ]
            })
    }
}
