//! TestPage.OpenNew() of a NavigatePage whose OnOpenPage inserted rows into Rec (al-runner issue 7811): the page shows the
//! row Rec stands on as OpenEdit would, and a SetValue edits it instead of inserting a new one; and the Close error of a Card
//! over a temporary source opened so, whose insert hits the row OnOpenPage inserted (code TestWrapped). Runs under
//! assumption `open-new-temp-navigate-page-edits-inserted-row` until the corpus bump pins OpenNewTempOnOpenPageRow.al
//! (corpus 4623dffc). Entry points: `open_new_on_onopenpage_row` (by `load_first_row`), `open_new_card_close_code` (by
//! the TestPage Close).

use super::*;

impl Session {
    /// The entry condition of the rule: every fact is what the shapes that need it have, and all of them are required.
    /// Every other page keeps the OpenNew it had (a new row, OnNewRecord).
    /// - the reporter's repro (al-runner issue 7811, page "Probe Setup Guide") and Microsoft's Email - SMTP Connector,
    ///   page "SMTP Account Wizard" (`SMTP Account Auth Tests`, TestAccountNameValidation, TestOAuth2FlowWithoutCustomOAuth
    ///   and the other wizard tests, which pass on BC), and the probe of corpus PR 1325 at corpus 4623dffc
    ///   (pages/opennew-findrecord/OpenNewTempOnOpenPageRow.al, pages 64863, 64864, 64866 and 64867): PageType
    ///   NavigatePage, no property outside the ones these pages declare (Caption, Permissions, `Extensible = false`,
    ///   `Editable = true`, ApplicationArea, UsageCategory, `SourceTableTemporary = true`), no part, no page extension, no
    ///   subscriber of the page; the page's own triggers one of the measured sets (`MEASURED_TRIGGERS`);
    /// - the source table: no TableType, no OnInsert, OnModify or OnRename trigger, no table extension, no subscriber. Field
    ///   triggers and OnDelete stay allowed on purpose: Microsoft's table SMTP Account has OnValidate triggers on four fields
    ///   and an OnDelete trigger, and the wizard tests above type into those fields (al-runner PR 7816 review, round 3);
    /// - how it opened: the test's own OpenNew of a top-level page, not modal, not in lookup mode, no record handed;
    /// - after OnOpenPage: Rec has no filter and stands, as stored, on the last row of a view of one row (:306, :363, :485
    ///   over a database table) or two rows (:525 NavTempTwo_OpenNew_SetValue_Close shows the second).
    pub(super) fn open_new_on_onopenpage_row(&mut self, st: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let opened = {
            let s = st.borrow();
            s.test_opened_new && s.host.is_none() && !s.modal && !s.lookup && s.set_record.is_none()
        };
        let page_ok = engine.object_facts[object].page_type == Some(al_ir::PageType::NavigatePage)
            && measured_triggers(page)
            && page.extensions.is_empty()
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(object)
            && !page.controls.iter().any(|c| c.kind == al_ir::ControlKind::Part)
            && engine.program.objects[object].properties.iter().all(|(k, v)| {
                let v = v.trim();
                match k.to_ascii_lowercase().as_str() {
                    "pagetype" | "sourcetable" | "caption" | "permissions" | "applicationarea" | "usagecategory" => {
                        true
                    }
                    "sourcetabletemporary" | "editable" => v.eq_ignore_ascii_case("true"),
                    "extensible" => v.eq_ignore_ascii_case("false"),
                    _ => false,
                }
            });
        if !(opened && page_ok) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if !rec.borrow().filters.is_empty() || rec.borrow().marked_only {
            return Ok(false);
        }
        let t = self.table(&rec)?;
        let table_ok = ["OnInsert", "OnModify", "OnRename"]
            .iter()
            .all(|n| self.table_trigger(&t, n).is_none())
            && engine.program.objects[t.object as usize]
                .table
                .as_ref()
                .is_some_and(|x| x.extensions.is_empty())
            && !engine.events.any_subscriber_of(t.object as usize)
            && !engine.program.objects[t.object as usize]
                .properties
                .iter()
                .any(|(k, _)| k.eq_ignore_ascii_case("TableType"));
        if !table_ok {
            return Ok(false);
        }
        let Some(stored) = self.stored_row(&rec)? else {
            return Ok(false);
        };
        let rows = self.view_rows(&rec, 3)?;
        Ok(Self::same_values(&stored, &rec.borrow().fields)
            && matches!(rows.len(), 1 | 2)
            && rows.last().is_some_and(|last| Self::same_values(last, &stored)))
    }

    /// TestPage.Close() of a Card over a temporary source that the test opened with OpenNew, whose insert of the new row
    /// fails because OnOpenPage inserted a row with the same key: the error keeps its text and gets the code TestWrapped
    /// (OpenNewTempOnOpenPageRow.al:407 CardTemp_OpenNew_SetValue_Close, :446 CardTempLogged_OpenNew_SetValue_Close at
    /// corpus 4623dffc; pages 64865 and 64868). Only that page shape: PageType Card, the page's own triggers one of the
    /// measured sets, no part, no page extension, no subscriber, a top-level page that is not modal and not run by a handler.
    fn open_new_card_insert_exists(&mut self, st: &St, e: &AlError) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let opened = {
            let s = st.borrow();
            s.mode == crate::pages::PageMode::New
                && s.host.is_none()
                && s.parts.is_empty()
                && !s.modal
                && !s.lookup
                && s.set_record.is_none()
        };
        let rec = self.page_rec(st);
        let temporary = rec.borrow().temporary;
        opened
            && temporary
            && e.code == "DB:RecordExists"
            && e.message.starts_with("The record in table ")
            && engine.object_facts[object].page_type == Some(al_ir::PageType::Card)
            && measured_triggers(page)
            && page.extensions.is_empty()
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(object)
            && !page.controls.iter().any(|c| c.kind == al_ir::ControlKind::Part)
            && self.ui_state.page_handler_depth == 0
    }
}

impl Session {
    /// The Close's result for `open_new_card_insert_exists`: the error of the failed save gets the code TestWrapped; every
    /// other result stays.
    pub(super) fn open_new_card_close_code(&mut self, st: &St, r: Result<Value, Signal>) -> Result<Value, Signal> {
        let Err(Signal::Error(mut e)) = r else { return r };
        let saved = self
            .pages
            .close_save_error
            .as_ref()
            .is_some_and(|s| s.code == e.code && s.message == e.message);
        if saved && self.open_new_card_insert_exists(st, &e) {
            al_builtins::assumptions::assume(
                al_builtins::assumptions::Assumption::OpenNewTempNavigatePageEditsInsertedRow,
            );
            e.code = "TestWrapped".into();
        }
        Err(Signal::Error(e))
    }
}

/// The page trigger sets the probe measured (OpenNewTempOnOpenPageRow.al at corpus 4623dffc): OnOpenPage alone (pages 64863,
/// 64865, 64866, and Microsoft's SMTP Account Wizard), OnOpenPage with OnClosePage (64867), and OnOpenPage with OnNewRecord,
/// OnAfterGetCurrRecord, OnInsertRecord, OnModifyRecord and OnClosePage (64864, 64868).
const MEASURED_TRIGGERS: [&[&str]; 3] = [
    &["onopenpage"],
    &["onclosepage", "onopenpage"],
    &[
        "onaftergetcurrrecord",
        "onclosepage",
        "oninsertrecord",
        "onmodifyrecord",
        "onnewrecord",
        "onopenpage",
    ],
];

fn measured_triggers(page: &al_ir::Page) -> bool {
    let mut names: Vec<String> = page.triggers.iter().map(|(n, _)| n.to_ascii_lowercase()).collect();
    names.sort_unstable();
    MEASURED_TRIGGERS
        .iter()
        .any(|set| names.iter().map(String::as_str).eq(set.iter().copied()))
}
