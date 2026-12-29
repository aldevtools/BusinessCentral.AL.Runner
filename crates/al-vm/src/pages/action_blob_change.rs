//! Whether an action left changes in Rec for the page to save. `same_values` gives no answer for two Blobs, so a Blob never
//! compares equal; a Blob no stream wrote is no change for Modify (corpus:"LT PnA SF Tests"/Modify_StampsOnlyWhenStoredFieldDiffers
//! Modify_StampsOnlyWhenStoredFieldDiffers), and an action that changes nothing else in Rec saves nothing on a List with
//! Editable = false and ModifyAllowed = false (corpus:"LT RM Read Only Blob Tests"/RM_Blob_OpenView_Open, corpus:"LT RM Read Only Blob Tests"/RM_Plain_OpenView_Open, corpus:"LT RM Read Only Blob Tests"/RM_Blob_OpenEdit_Open, corpus:"LT RM Read Only Blob Tests"/RM_Blob_OpenView_OnlyMessage, corpus:"LT RM Read Only Blob Tests"/RM_Blob_WithValue_OpenView_ReadStack, corpus:"LT RM Read Only Blob Tests"/RM_Blob_WithValue_OpenEdit_ReadStack, corpus:"LT RM Read Only Blob Tests"/KeepMessageHandler). Those pages keep the paths of `save_row`.
//! An editable page (Editable and ModifyAllowed left true) saves nothing there either, with and without a Commit in the action's
//! code, on a List and a Card: the action's own store stays and no OnModifyRecord runs (corpus
//! corpus:"PG R7114 Probe" PG7114_EditableList_ActionModifiesOwnVar_NoCommit and _Commit,
//! PG7114_EditableCard_ActionModifiesOwnVar_NoCommit and _Commit, BC 27.5, 28.5, 29.0; al-runner issue 7114). A Blob a stream wrote is
//! a change and is saved after the action (_ActionWritesBlobOfRec `P.MODR(Open/);T.MOD(Open/)`).

use super::*;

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
        // A FlowField counts here: on the pinned Card and List of corpus:"LT WF3 Flowfield Action" it is a control, filled when
        // the row is read, so CalcFields leaves Rec as it was. Where it does not count: `client_saves_after_action`.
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
}
