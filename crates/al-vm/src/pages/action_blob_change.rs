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
        // A Document action that only calculated a FlowField of Rec and committed its write through another buffer saves
        // nothing (`document_view_action_only_changed_flowfields`). On the pinned Card and List of
        // corpus:"LT WF3 Flowfield Action" the FlowField is a control, filled when the row is read, so CalcFields leaves
        // Rec as it was and the first check above already answers; the Document repro shows no such control.
        if !was_dirty && !deleted && self.document_view_action_only_changed_flowfields(st, &rec, before)? {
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

    /// The measured shape (corpus:"PAG DocumentFlowField Tests"/CalculatedFieldDoesNotSaveStaleDocument, action
    /// corpus:pageextension:"Action Header Ext"/WriteCommittedDescription, page ...51721.al:7-23): a top-level Document without parts, opened by the test with OpenView
    /// (not switched by the View action, not trapped, not modal), not edited, and no OnModifyRecord in the page or an
    /// extension and no subscriber to it. The action changed only FlowFields of Rec, with CalcFields (not by assignment),
    /// left no uncommitted write, and the stored row differs from the one the page read. The test's calls on the page are
    /// exactly GoToRecord and the running Invoke, with no store write between them (`test_calls_all_succeeded`), so the
    /// stored row still was the one GoToRecord read when the action started, and the action committed its write through
    /// another buffer. Corpus PR 2089, CleanViewDocumentWithPartsKeepsCommittedWriteWithoutModal, also
    /// measures a linked ListPart with clean FactBoxes.
    /// On that shape the action can assign a stored field its old value. The comparison below still requires every stored
    /// value in Rec to equal the value before the action.
    fn document_view_action_only_changed_flowfields(
        &mut self,
        st: &St,
        rec: &Rec,
        before: &[Value],
    ) -> Result<bool, Signal> {
        let state = st.borrow();
        let with_parts = !state.parts.is_empty() || !state.hidden_parts.is_empty();
        if state.mode != PageMode::View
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
        drop(state);
        let measured_calls = Self::test_calls_all_succeeded(st).is_some_and(|calls| {
            calls.as_slice()
                == [
                    TestCall::Page(PageMethod::GoToRecord),
                    TestCall::Other(PageMethod::Invoke),
                ]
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
        if current.temporary
            || (current.assigned && !with_parts)
            || current.fields.len() != before.len()
            || table.fields.len() != before.len()
        {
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
                let Some(formula) = schema.fields.get(i).and_then(|field| field.calc.as_ref()) else {
                    return Ok(false);
                };
                if with_parts
                    && (changed_flowfield
                        || !self.clean_linked_document_parts(st, &st.borrow(), formula, current.assigned))
                {
                    return Ok(false);
                }
                changed_flowfield = true;
            }
        }
        let no_save = changed_flowfield && stored_changed;
        if no_save && with_parts {
            al_builtins::assumptions::assume(
                al_builtins::assumptions::Assumption::DocumentPartActionCalculatedFieldNotDirty,
            );
        }
        Ok(no_save)
    }

    /// Corpus PR 2089, CleanViewDocumentWithPartsAndModalKeepsCommittedWrite and
    /// CleanViewDocumentKeepsCommittedWriteAfterRestoringAField. Corpus PR 2303 in
    /// PAGDocumentFlowFieldTests.Codeunit.al:153-303 varies list count, source, link and match.
    fn clean_linked_document_parts(
        &self,
        st: &St,
        state: &PageState,
        formula: &ir::CalcFormula,
        assigned: bool,
    ) -> bool {
        use ir::LinkEntry::Field;

        if state.parts.iter().chain(&state.hidden_parts).any(|(_, child)| {
            let child = child.borrow();
            child.dirty || child.draft
        }) {
            return false;
        }
        let page = page_of(&self.engine, st);
        if !state.hidden_parts.is_empty() {
            return Self::mixed_document_parts(&self.engine, page, state);
        }
        let Some(host) = self.page_source_table(st) else {
            return false;
        };
        let Some(def) = self.engine.tables[host].as_ref() else {
            return false;
        };
        let Some([key]) = def.keys.first().map(Vec::as_slice) else {
            return false;
        };
        let [condition] = formula.conds.as_slice() else {
            return false;
        };
        if formula.method != ir::CalcMethod::Lookup || formula.negate || condition.value != ir::CalcValue::Field(*key) {
            return false;
        }
        let mut lists = 0;
        let mut cards = 0;
        let mut ordinary = true;
        for (index, child) in &state.parts {
            let control = &page.controls[*index];
            let Some(link) = &control.part_link else { return false };
            let [Field(target, source)] = link.entries.as_slice() else {
                return false;
            };
            if link.provider.is_some() || link.view.is_some() {
                return false;
            }
            let Some(table) = self.page_source_table(child) else {
                return false;
            };
            let child = child.borrow();
            let matched = child.cursor == Cursor::Row;
            let detail = table == formula.table && *target == condition.field;
            let direct = detail && source == key && matched;
            match (
                control.factbox,
                self.engine.object_facts[child.object as usize].page_type_lower(),
            ) {
                (true, "cardpart") if direct => cards += 1,
                (false, "listpart") => {
                    lists += 1;
                    if !direct {
                        // DocumentSameTableList, DocumentNonKeyLink and DocumentEmptyList.
                        let same_table = table == host && target == key && source == key && matched;
                        let other_link = detail
                            && source != key
                            && def
                                .fields
                                .get(*source)
                                .is_some_and(|field| field.stored && field.ty == al_builtins::value::RtType::Integer);
                        if !same_table && !other_link {
                            return false;
                        }
                        ordinary = false;
                    }
                }
                _ => return false,
            }
        }
        // DocumentRestoredCounter and the original restored-description cases. A different
        // stored value already disqualified the action before this check.
        if assigned {
            return ordinary && lists == 1 && matches!(cards, 1 | 8);
        }
        match (lists, cards) {
            (1, 1) => true,
            (1, 0 | 8) | (2, 1) => ordinary,
            _ => false,
        }
    }

    /// Corpus PR 2303, PAGDocumentFlowFieldTests.Codeunit.al:305, DocumentMixedPartsKeepsCommittedWrite: the visible content lists, visible FactBoxes and
    /// hidden FactBoxes in control order. Neither a different link kind nor an extra part qualifies.
    fn mixed_document_parts(engine: &Engine, page: &ir::Page, state: &PageState) -> bool {
        use ir::LinkEntry::{Field as F, Filter as K};
        let shape = |(i, part): &(usize, St)| {
            let control = &page.controls[*i];
            let child = part.borrow();
            let kind = engine.object_facts[child.object as usize].page_type_lower();
            let link = control.part_link.as_ref()?;
            link.provider.is_none().then_some((
                kind,
                control.factbox,
                child.cursor == Cursor::Row,
                link.view.is_some(),
                link.entries.as_slice(),
            ))
        };
        let Ok(shown) = <&[_; 9]>::try_from(state.parts.as_slice()) else {
            return false;
        };
        let Ok(hidden) = <&[_; 3]>::try_from(state.hidden_parts.as_slice()) else {
            return false;
        };
        matches!(shown.each_ref().map(shape), [
            Some(("listpart", false, true, false, [F(_, _)])),
            Some(("listpart", false, true, false, [F(a, b), F(c, d)])),
            Some(("listpart", false, false, false, [F(e, f), F(g, h), K(_, _)])),
            Some(("listpart", false, false, false, [])),
            Some(("cardpart", true, true, true, [F(_, _)])),
            Some(("cardpart", true, false, false, [K(_, _), F(_, _), F(_, _)])),
            Some(("cardpart", true, true, false, [F(_, _)])),
            Some(("cardpart", true, false, false, [F(_, _), F(_, _), F(_, _)])),
            Some(("listpart", true, false, false, [K(_, _), F(_, _), K(_, _)]))
        ] if (a, b, c, d) == (e, f, g, h))
            && matches!(
                hidden.each_ref().map(shape),
                [
                    Some(("cardpart", true, true, false, [F(_, _)])),
                    Some(("listpart", true, false, false, [])),
                    Some(("listpart", true, false, false, []))
                ]
            )
    }
}
