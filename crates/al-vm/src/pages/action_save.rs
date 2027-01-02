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

    /// Whether the client saves a typed edit before the action's trigger and reads nothing in between, on a Document that
    /// declares OnAfterGetCurrRecord alone, or OnFindRecord with OnNextRecord. The caller handles the other trigger sets.
    /// Measured with and without parts, on a real and on a temporary Rec, and with OnModifyRecord on a page with
    /// OnAfterGetCurrRecord: with parts, or without parts on a temporary Rec
    /// (document-part-action-calculated-field-not-dirty).
    pub(super) fn saves_edit_before_action(&mut self, st: &St) -> Result<bool, Signal> {
        if self.edit_saved_first_measured(st) {
            assume(Assumption::DocumentPartActionCalculatedFieldNotDirty);
            return Ok(true);
        }
        let caught = self.caught_document_saves_first(st)?;
        if caught {
            assume(Assumption::RunObjectCreateOntoView);
        }
        Ok(caught)
    }

    /// A Document with a part and OnAfterGetCurrRecord alone that the test caught with Trap(): a measured Create action opened
    /// it, or `Page.Run(Id, Rec)`. BC stores the typed value, then runs the action
    /// (corpus-pr3214:"RPM Create Part Typed Later"/Y_F_HMHA, with Page.Run
    /// corpus-pr3214:"RPM Create Part Typed Later"/Z_R_A and corpus-pr3214:"RPM Create Part Typed Later"/Z_R_C, with a
    /// content part corpus-pr3214:"RPM Create Part Typed Later"/Q_D_A, and corpus-pr3214:"RPM Create Part Typed Later"/Z_F_A).
    /// A temporary record handed to `Page.Run` answers the same (corpus-pr3214:"RPM Create Part Typed Later"/T_Plain, T_TPlain),
    /// and so does a page or an extension with OnModifyRecord, which runs before the store and, where it answers false, stops
    /// it (corpus-pr3214:"RPM Create Part Typed Later"/R_Mod, T_Mod, C_Mod, R_ModF, T_ModF, C_ModF, R_Ext, R_ExtF, T_TModF).
    /// A row that left the filters of the Create action goes the earlier way (`create_blank_key_rows.rs`), and so does a typed
    /// value the stored row already holds after Page.Run. Such a value is refused on a host that had rows of the blank key.
    fn caught_document_saves_first(&mut self, st: &St) -> Result<bool, Signal> {
        let caught = {
            let s = st.borrow();
            s.caught_by_trap
                && !s.modal
                && s.host.is_none()
                && !s.parts.is_empty()
                && s.mode != PageMode::View
                && !s.mode_switched_since_open
                && (s.create_action_filters.is_some()
                    || s.trapped_run == Some(super::page_run_close::PageRunCall::StaticWithRecord))
        };
        if !(caught
            && self.page_type(st) == Some(&PageType::Document)
            && self.row_triggers(st) == [false, true, false, false]
            && self.own_after_get_curr_record_alone(st)
            && !self.modify_record_subscribed(st)
            && !self.left_create_filters(st)?)
        {
            return Ok(false);
        }
        if !self.action_start_on(&self.page_rec(st), true)?.in_store {
            return Ok(true);
        }
        self.refuse_blank_key_host_retyped(st)?;
        // A retyped value on a page a Create action opened: BC runs no OnAfterGetCurrRecord before the action's trigger (and no
        // OnModifyRecord), so the edit is dropped and the caller's save has nothing to store (neighbor cells
        // `sell_then_ship_twice` and `BlankHost_SameValueAfterPartRead`, measured on a local BC). Not measured, and left as
        // on any other page: every edit `note_typed_on_created_row` does not mark, Page.Run, a page with an extension or a
        // subscriber, a row the page moved to, a value changed and set back, and a row the insert has not saved yet.
        let measured = {
            let s = st.borrow();
            s.create_action_filters.is_some()
                && s.retyped_on_created_row
                && !s.set_value_changed
                && !s.inserted_row_unsaved
                && self.on_started_row(st, &s)
        };
        if !measured || !self.unextended_unsubscribed(st) {
            return Ok(false);
        }
        let mut s = st.borrow_mut();
        s.dirty = false;
        s.set_value_held = false;
        Ok(true)
    }

    /// The page itself declares OnAfterGetCurrRecord, and neither an extension nor a subscriber adds one: no cell has those.
    fn own_after_get_curr_record_alone(&self, st: &St) -> bool {
        const NAME: &str = "onaftergetcurrrecord";
        let engine = self.engine();
        let object = st.borrow().object as usize;
        self.declares(st, NAME)
            && !page_of(&engine, st).ext_triggers.iter().any(|(n, ..)| n == NAME)
            && !engine.events.is_subscribed(object, "onaftergetcurrrecordevent")
    }

    /// The test typed into control `idx` of a page a Create action opened. Marks the edit as retyped when it is the only one
    /// since the last save (`alone`) and the test gave this field the same value before on this row, and the field is as in the
    /// cells of `caught_document_saves_first`: a Code field outside the key that no part links, without a table relation and
    /// without validation code on the table or the control.
    pub(super) fn note_typed_on_created_row(&mut self, st: &St, idx: usize, alone: bool) -> Result<(), Signal> {
        if st.borrow().create_action_filters.is_none() || !self.has_source(st) {
            return Ok(());
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        st.borrow_mut().retyped_on_created_row = false;
        let ir::Binding::Field(pos) = page.controls[idx].binding else {
            return Ok(());
        };
        let value = rec.borrow().fields[pos].clone();
        let links = page.controls.iter().filter_map(|c| c.part_link.as_ref());
        let linked = links.flat_map(|l| &l.entries).any(|e| e.host_field() == Some(pos));
        let plain = !linked
            && matches!(table.fields[pos].ty, al_builtins::value::RtType::Code(_))
            && !table.keys[0].contains(&pos)
            && self.control_runs_no_validate(st, idx)
            && self.validation_code(&table, pos)? == (false, false, false);
        let mut s = st.borrow_mut();
        let before = s.typed_on_created_row.iter().position(|(f, _)| *f == pos);
        let same = before.is_some_and(|i| {
            let typed = std::slice::from_ref(&s.typed_on_created_row[i].1);
            Self::same_values(typed, std::slice::from_ref(&value))
        });
        s.retyped_on_created_row = alone && plain && same;
        match before {
            Some(i) => s.typed_on_created_row[i].1 = value,
            None => s.typed_on_created_row.push((pos, value)),
        }
        Ok(())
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
