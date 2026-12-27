//! Whether an action left changes in Rec for the page to save. `same_values` gives no answer for two Blobs, so a Blob never
//! compares equal; a Blob no stream wrote is no change for Modify (corpus:"LT PnA SF Tests"/Modify_StampsOnlyWhenStoredFieldDiffers
//! Modify_StampsOnlyWhenStoredFieldDiffers), and an action that changes nothing else in Rec saves nothing on a List with
//! Editable = false and ModifyAllowed = false (corpus:"LT RM Read Only Blob Tests"/RM_Blob_OpenView_Open, corpus:"LT RM Read Only Blob Tests"/RM_Plain_OpenView_Open, corpus:"LT RM Read Only Blob Tests"/RM_Blob_OpenEdit_Open, corpus:"LT RM Read Only Blob Tests"/RM_Blob_OpenView_OnlyMessage, corpus:"LT RM Read Only Blob Tests"/RM_Blob_WithValue_OpenView_ReadStack, corpus:"LT RM Read Only Blob Tests"/RM_Blob_WithValue_OpenEdit_ReadStack, corpus:"LT RM Read Only Blob Tests"/KeepMessageHandler). Those pages keep the paths of `save_row`.
//! An editable page (Editable and ModifyAllowed left true) saves nothing there either, with and without a Commit in the action's
//! code, on a List and a Card: the action's own store stays and no OnModifyRecord runs (corpus
//! corpus:"PG R7114 Probe" PG7114_EditableList_ActionModifiesOwnVar_NoCommit and _Commit,
//! PG7114_EditableCard_ActionModifiesOwnVar_NoCommit and _Commit, BC 27.5, 28.5, 29.0; al-runner issue 7114). A Blob a stream wrote is
//! a change and is saved after the action (_ActionWritesBlobOfRec `P.MODR(Open/);T.MOD(Open/)`).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// Whether Rec of page `st` differs from `before` (Rec as the action found it) after the action. `deleted`: the action
    /// deleted the row.
    pub(super) fn rec_changed_by_action(
        &mut self,
        st: &St,
        before: &[Value],
        deleted: bool,
        was_dirty: bool,
    ) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        if Self::same_values(&rec.borrow().fields, before) {
            return Ok(false);
        }
        // A Document action that only changed a FlowField of Rec and committed its write through another buffer saves
        // nothing (`document_action_only_changed_flowfields`). On the pinned Card and List of
        // corpus:"LT WF3 Flowfield Action" the FlowField is a control, filled when the row is read, so CalcFields leaves
        // Rec as it was and the first check above already answers; the Document repro shows no such control.
        if !deleted && self.document_action_only_changed_flowfields(st, &rec, before, was_dirty)? {
            return Ok(false);
        }
        // A row the action changed and then deleted (a codeunit that modifies and deletes Rec: Make Order, Post) is not
        // written again on a card: the card closes (`settle_after_action`) and nothing is re-inserted (corpus master 97c29f86,
        // corpus:"LT Y17 SR Tests"/PgSave_ActionDeletesEditedRow_Card `stored` `B/b/No;`, corpus:"LT Y17 SR Tests"/PgSave_ActionDeletesRow_NoEdit_Card
        // without the edit). A list then moves on with reads the gone-row path does not model yet (corpus:"LT Y17 SR Tests"/PgSave_ActionDeletesEditedRow_List_Next
        // PgSave_ActionDeletesEditedRow_List_Next `P.AGR:B;P.AGR:B;P.AGCR:B/b;` twice, the row edited before the action):
        // refused. Without an edit before the action a list keeps the path it had (no corpus test pins its reads; Microsoft's
        // Sales and Purchase Batch Document Posting tests post a row of a list this way).
        if deleted && was_dirty && self.is_list(st) {
            return unsupported(
                "a list whose row an action changed and then deleted (the reads after the action are not pinned)",
            );
        }
        if deleted || !Self::same_but_unwritten_blobs(&rec.borrow().fields, before) {
            return Ok(true);
        }
        let object = st.borrow().object as usize;
        let engine = self.engine();
        if flag_denied(&engine, object, "ModifyAllowed")? || flag_denied(&engine, object, "Editable")? {
            // `save_row` decides these (corpus:"LT RM Read Only Blob Tests"; page-unwritten-blob-no-change-not-editable).
            return Ok(true);
        }
        Ok(false)
    }

    /// After an action the client saves the row only when a stored field of Rec differs from its value when the action
    /// started; a FlowField never counts, whether calculated or assigned. Served (corpus:"PAG DocumentFlowField Tests"/CalculatedFieldDoesNotSaveStaleDocument,
    /// pageextension 51721; document-part-action-calculated-field-not-dirty): a top-level Document opened by the test (not
    /// switched by the View action, not trapped, not modal), with or without parts, with no OnModifyRecord and no
    /// subscriber to it, no uncommitted write, and Rec not temporary. The test's calls are GoToRecord and the running
    /// Invoke in View mode, or, with parts, GoToRecord, one SetValue (saved before the action) and Invoke in Edit mode. Every stored
    /// field of Rec equals `before`, a FlowField differs, and the stored row differs from `before`.
    fn document_action_only_changed_flowfields(
        &mut self,
        st: &St,
        rec: &Rec,
        before: &[Value],
        was_dirty: bool,
    ) -> Result<bool, Signal> {
        let state = st.borrow();
        let edit = state.mode == PageMode::Edit;
        if !(edit || state.mode == PageMode::View)
            || was_dirty != edit
            || !state.opened_by_test
            || state.mode_switched_since_open
            || state.caught_by_trap
            || state.modal
            || state.host.is_some()
            || self.engine.object_facts[state.object as usize].page_type != Some(ir::PageType::Document)
            || !self.tx.open.writes.is_empty()
        {
            return Ok(false);
        }
        let object = state.object as usize;
        let has_parts = !state.parts.is_empty();
        drop(state);
        // BC measured the edited row only on a page with parts (DirtyDocumentWithPartsSavesEditBeforeAction).
        if edit && !has_parts {
            return Ok(false);
        }
        let measured_calls = Self::test_calls_all_succeeded(st).is_some_and(|calls| {
            matches!(
                (edit, calls.as_slice()),
                (
                    false,
                    [
                        TestCall::Page(PageMethod::GoToRecord),
                        TestCall::Other(PageMethod::Invoke)
                    ]
                ) | (
                    true,
                    [
                        TestCall::Page(PageMethod::GoToRecord),
                        TestCall::Write(_),
                        TestCall::Other(PageMethod::Invoke)
                    ]
                )
            )
        });
        if !measured_calls {
            return Ok(false);
        }
        if self.declares_or_ext_declares(st, "onmodifyrecord")
            || self.engine.events.is_subscribed(object, "onmodifyrecordevent")
        {
            return Ok(false);
        }
        let table = self.table(rec)?;
        let Some(stored) = self.stored_row(rec)? else {
            return Ok(false);
        };
        let current = rec.borrow();
        if current.temporary || current.fields.len() != before.len() || table.fields.len() != before.len() {
            return Ok(false);
        }
        let same = |a, b| Self::same_values(std::slice::from_ref(a), std::slice::from_ref(b));
        let schema = self.engine.program.objects[table.object as usize]
            .table
            .as_ref()
            .expect("table");
        let mut changed_flowfield = false;
        let mut stored_changed = false;
        for (i, field) in table.fields.iter().enumerate() {
            if field.stored {
                if !same(&current.fields[i], &before[i]) {
                    return Ok(false);
                }
                stored_changed |= !same(&stored[i], &before[i]);
            } else if !same(&current.fields[i], &before[i]) {
                if schema.fields.get(i).is_none_or(|field| field.calc.is_none()) {
                    return Ok(false);
                }
                changed_flowfield = true;
            }
        }
        let served = changed_flowfield && stored_changed;
        // A View-mode page without parts and an unassigned Rec is the pinned shape itself.
        if served && (edit || has_parts || current.assigned) {
            assume(Assumption::DocumentPartActionCalculatedFieldNotDirty);
        }
        Ok(served)
    }
}
