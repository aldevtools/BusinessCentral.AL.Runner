//! Where the focus stands after a TestPage `New()` on a page that shows one row (a ListPlus, Card or Document host): on the
//! control that had it, now a control of the new row, so the next SetValue on another control outside the key inserts the new
//! row with that field still blank (al-runner issue 10822).
//!
//! The client inserts a new row when the focus moves from a control of the row to a control outside the key
//! (`Session::activate`, corpus:"TPBK Tests" Card_BlankKey_NonKeyWrite_InsertsTheRowBeforeClose). On a List, New() leaves the
//! focus on the control of the row the cursor left, so the first move does not insert (corpus:"TPBK Tests"
//! List_NewRow_FocusStaysOnTheOldRowUntilTwoControlsOfTheNewRowTakeIt; `start_draft` keeps that rule). On a page without a
//! repeater the same control stands in the new row: corpus PR 2241, testpage/new-setvalue-insert/NewSetValueInsertShapes.al,
//! codeunit 62928 "NSI Tests", measured the same on 27.5, 28.5 and 29.0:
//! - `{ListPlus,Card,Document}_{NoPart,Unlinked,Linked,FactBox}_{OpenNew_New,OpenEdit_HostRow_New,OpenEdit_Empty_New}`:
//!   `typed_log` = `[H.OnInsert:///0;]`, Close `[H.OnModify:/N1//0;]`; the part (none, no link, SubPageLink, FactBox) and the
//!   route make no difference, and neither do the field type (`*_Code2Typed`, `*_QtyTyped`), the page's OnNewRecord,
//!   OnInsertRecord and OnModifyRecord (`*_Traced_OpenNew_New`) or a second New() (`*_NoPart_OpenNew_NewTwice`);
//! - the focus stays where the test left it: after an edit of the stored row in Code2, Name inserts
//!   (`*_NoPart_OpenEdit_HostRow_Code2ThenNew`), after an edit in Name, Name does not (`*_NoPart_OpenEdit_HostRow_NameThenNew`,
//!   `typed_log` = `[]`, Close `[H.OnInsert:/N1//0;]`), nor does the key after OpenNew, where the focus is on the key's control
//!   (`*_NoPart_OpenNew_New_KeyTyped`);
//! - a page that OpenEdit opened has no focus yet; the cells above that type Name after OpenEdit + New() insert, so the focus is
//!   taken to stand on the first field control, as at OpenNew;
//! - a List and a Worksheet page do not insert (`{List,Worksheet}_*`), nor does a DelayedInsert page (`*_Delayed_OpenNew_New`,
//!   which `activate` already leaves alone).
//!
//! Only the measured facts are served; any other page keeps main's rule (the focus stays on the old
//! row): a page opened in another way than the test's own OpenNew or OpenEdit (Page.Run under Trap among them), another page
//! type, more than one part, or a part with a Provider. Entry point: `new_row_takes_focus`, called by `start_draft`.

use super::*;

impl Session {
    /// For a `New()` on `st`: whether the control that has the focus (or, when none has it, the first field control) stands in
    /// the new row. Only the facts corpus PR 2241 holds, each by equality: a top-level ListPlus, Card or Document page without
    /// a repeater, opened by the test's own OpenNew or OpenEdit and still as opened (not modal, never in lookup mode, no Edit or
    /// View action since), with at most one part, and that part without a Provider.
    pub(super) fn new_row_takes_focus(&self, st: &St) -> bool {
        let s = st.borrow();
        let opened = s.host.is_none()
            && s.opened_by_test
            && !s.modal
            && s.still_as_opened()
            && matches!(s.mode, PageMode::New | PageMode::Edit);
        let page_type = self.engine.object_facts[s.object as usize].page_type.clone();
        drop(s);
        if !opened
            || !matches!(
                page_type,
                Some(al_ir::PageType::ListPlus | al_ir::PageType::Card | al_ir::PageType::Document)
            )
        {
            return false;
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        let parts: Vec<&ir::Control> = page
            .controls
            .iter()
            .filter(|c| c.kind == ir::ControlKind::Part)
            .collect();
        !page.controls.iter().any(|c| c.kind == ir::ControlKind::Repeater)
            && parts.len() <= 1
            && parts
                .iter()
                .all(|c| c.part_link.as_ref().is_none_or(|l| l.provider.is_none()))
    }
}
