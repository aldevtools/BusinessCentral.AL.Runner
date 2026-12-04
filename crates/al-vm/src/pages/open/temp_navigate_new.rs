//! TestPage.OpenNew() of a NavigatePage whose OnOpenPage inserted rows into Rec (al-runner issue 7811): the page shows the
//! row Rec stands on as OpenEdit would, and a SetValue edits it instead of inserting a new one. And the Close error of a
//! Card opened so, whose insert hits the row OnOpenPage inserted (code TestWrapped). Two shapes run it: Microsoft's SMTP
//! Account Wizard (`open_new_wizard_shape`) and the probe's pages, compared line for line (`open_new_probe_page`). Runs
//! under assumption `open-new-temp-navigate-page-edits-inserted-row` until the corpus bump pins
//! OpenNewTempOnOpenPageRow.al (corpus 4623dffc). Entry points: `open_new_on_onopenpage_row` (by `load_first_row`),
//! `open_new_card_close_code` (by the TestPage Close).

use super::*;
use crate::pages::pinned_body::{Callees, Names, callees_are, page_lines, table_is};

impl Session {
    /// Whether OpenNew of this page opens on the row OnOpenPage inserted, and with which `with_record` (`load_first_row`);
    /// `None`: the OpenNew it had (a new row, OnNewRecord). How it opened: the test's own OpenNew of a top-level page, not
    /// modal, not in lookup mode, no record handed. Then one of two shapes:
    /// - the probe's NavigatePages (`open_new_probe_page`), Rec without filter standing, as stored, on the last row of a
    ///   view of one row (OpenNewTempOnOpenPageRow.al:306, :363, :485 over a database table) or two rows (:525
    ///   NavTempTwo_OpenNew_SetValue_Close shows the second): it opens on that row;
    /// - `open_new_wizard_shape`: it opens as before.
    pub(super) fn open_new_on_onopenpage_row(&mut self, st: &St) -> Result<Option<bool>, Signal> {
        let opened = {
            let s = st.borrow();
            s.test_opened_new && s.host.is_none() && !s.modal && !s.lookup && s.set_record.is_none()
        };
        if !opened {
            return Ok(None);
        }
        if self.open_new_probe_page(st, al_ir::PageType::NavigatePage, PROBE_NAVIGATE_PAGES)? {
            let rec = self.page_rec(st);
            if !rec.borrow().filters.is_empty() || rec.borrow().marked_only {
                return Ok(None);
            }
            let Some(stored) = self.stored_row(&rec)? else {
                return Ok(None);
            };
            let rows = self.view_rows(&rec, 3)?;
            let on_last = Self::same_values(&stored, &rec.borrow().fields)
                && matches!(rows.len(), 1 | 2)
                && rows.last().is_some_and(|last| Self::same_values(last, &stored));
            return Ok(on_last.then_some(true));
        }
        Ok(self.open_new_wizard_shape(st)?.then_some(false))
    }

    /// Whether page `st` is, line for line (`pinned_body::page_lines`), one of the probe's `pages` with `PageType =
    /// page_type`, its source table one of the probe's tables (`PROBE_TABLES`) and the procedure it calls the probe's log
    /// (`PROBE_CALLEES`); nothing subscribes to the page, the table or the log.
    fn open_new_probe_page(&mut self, st: &St, page_type: al_ir::PageType, pages: &[&[&str]]) -> Result<bool, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        // Rendering the page is the costly part: every other page type stops here.
        if engine.object_facts[object].page_type.as_ref() != Some(&page_type) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?.object as usize;
        let mut callees = Callees::new();
        let Some(have) = page_lines(&engine.program, object, &mut callees) else {
            return Ok(false);
        };
        let page_type = format!("PageType = {page_type:?}");
        Ok(!engine.events.any_subscriber_of(object)
            && have.first() == Some(&page_type)
            && pages.iter().any(|want| {
                let mut names = Names::default();
                names.lines_are(&have[1..], want)
                    && PROBE_TABLES
                        .iter()
                        .any(|t| table_is(&engine, table, t, &mut Callees::new(), &mut names))
                    && callees_are(&engine, &callees, &PROBE_CALLEES, &mut names)
            }))
    }

    /// Microsoft's wizard shape (the rule as it was before the probe): every fact is what both shapes that need it have, and all are required.
    /// - the reporter's repro (al-runner issue 7811, page "Probe Setup Guide") and Microsoft's Email - SMTP Connector,
    ///   page "SMTP Account Wizard" (`SMTP Account Auth Tests`, TestAccountNameValidation, TestOAuth2FlowWithoutCustomOAuth
    ///   and the other wizard tests, which pass on BC): PageType NavigatePage, `SourceTableTemporary = true`, no property
    ///   outside the ones both pages declare (Caption, Permissions, `Extensible = false`, `Editable = true`, ApplicationArea,
    ///   UsageCategory), no part, the page's only own trigger OnOpenPage (`Rec.Init(); Rec.Insert();`), no page extension,
    ///   no subscriber of the page;
    /// - the source table: no TableType, no OnInsert, OnModify or OnRename trigger, no table extension, no subscriber. Field
    ///   triggers and OnDelete stay allowed on purpose: Microsoft's table SMTP Account has OnValidate triggers on four fields
    ///   and an OnDelete trigger, and the wizard tests above type into those fields (al-runner PR 7816 review, round 3);
    /// - after OnOpenPage: Rec has no filter and stands, as stored, on the one row of the temporary table, and that row holds
    ///   the values of `Init()` (a blank key and every field's InitValue).
    fn open_new_wizard_shape(&mut self, st: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let page_ok = engine.object_facts[object].page_type == Some(al_ir::PageType::NavigatePage)
            && page.triggers.len() == 1
            && page.triggers[0].0.eq_ignore_ascii_case("onopenpage")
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
            })
            && engine.program.objects[object]
                .properties
                .iter()
                .any(|(k, _)| k.eq_ignore_ascii_case("SourceTableTemporary"));
        if !page_ok {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if !rec.borrow().temporary || !rec.borrow().filters.is_empty() || rec.borrow().marked_only {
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
        // The system fields (SystemId and the audit fields, ids from 2000000000) are set by the insert.
        let init = self.initial_fields(t.object as usize);
        let user = |v: &[Value]| -> Vec<Value> {
            v.iter()
                .zip(t.fields.iter())
                .filter(|(_, f)| f.id < 2_000_000_000)
                .map(|(v, _)| v.clone())
                .collect()
        };
        Ok(Self::same_values(&stored, &rec.borrow().fields)
            && Self::same_values(&user(&stored), &user(&init))
            && self.view_row_count(st)? == 1)
    }
}

impl Session {
    /// The Close's result of a Card the test opened with OpenNew whose OnOpenPage inserted a row: when the insert of the new row
    /// fails because that row holds the same key, the error keeps its text and gets the code TestWrapped
    /// (OpenNewTempOnOpenPageRow.al:407 CardTemp_OpenNew_SetValue_Close, :446 CardTempLogged_OpenNew_SetValue_Close at corpus
    /// 4623dffc). Only the probe's pages 64865 and 64868 (`open_new_probe_page`), a top-level page that is not modal, not in
    /// lookup mode and not run by a handler; every other result stays.
    pub(super) fn open_new_card_close_code(&mut self, st: &St, r: Result<Value, Signal>) -> Result<Value, Signal> {
        let Err(Signal::Error(mut e)) = r else { return r };
        let saved = self
            .pages
            .close_save_error
            .as_ref()
            .is_some_and(|s| s.code == e.code && s.message == e.message);
        let opened = {
            let s = st.borrow();
            s.opened_by_test
                && s.mode == crate::pages::PageMode::New
                && s.host.is_none()
                && s.parts.is_empty()
                && !s.modal
                && !s.lookup
                && s.set_record.is_none()
        };
        if saved
            && opened
            && e.code == "DB:RecordExists"
            && self.ui_state.page_handler_depth == 0
            && self.open_new_probe_page(st, al_ir::PageType::Card, PROBE_CARD_PAGES)?
        {
            al_builtins::assumptions::assume(
                al_builtins::assumptions::Assumption::OpenNewTempNavigatePageEditsInsertedRow,
            );
            e.code = "TestWrapped".into();
        }
        Err(Signal::Error(e))
    }
}

/// The lines after `PageType` of the probe's pages (`pinned_body::page_lines`; OpenNewTempOnOpenPageRow.al at corpus
/// 4623dffc). `«T»` is the source table's name. Pages 64863 (:68) and 64865 (:140): OnOpenPage alone.
const PROBE_PAGE_TEMP: &[&str] = &[
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "field Label in - = Label {applicationarea=All}",
    "trigger onopenpage: begin Rec.Init(); Rec.Insert(); end",
];
/// Pages 64864 (:89) and 64868 (:217): OnOpenPage and the logging row triggers.
const PROBE_PAGE_LOGGED: &[&str] = &[
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "field Label in - = Label {applicationarea=All}",
    "trigger onopenpage: begin Rec.Init(); Rec.Insert(); end",
    "trigger onnewrecord: begin Log.Add('N'); end",
    "trigger onaftergetcurrrecord: begin Log.Add(('C:' + Rec.\"Label\")); end",
    "trigger oninsertrecord: begin Log.Add(('I:' + Rec.\"Label\")); exit(true); end",
    "trigger onmodifyrecord: begin Log.Add(('M:' + Rec.\"Label\")); exit(true); end",
    "trigger onclosepage: begin Log.Add(((('X:' + Format(Rec.Count())) + ':') + Rec.\"Label\")); end",
];
/// Page 64866 (:161): page 64863 over the database table.
const PROBE_PAGE_DB: &[&str] = &[
    "SourceTable = \"«T»\"",
    "field Label in - = Label {applicationarea=All}",
    "trigger onopenpage: begin Rec.Init(); Rec.Insert(); end",
];
/// Page 64867 (:181): two rows inserted, OnClosePage logs.
const PROBE_PAGE_TWO: &[&str] = &[
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "field No in - = No {applicationarea=All}",
    "field Label in - = Label {applicationarea=All}",
    "trigger onopenpage: begin Rec.Init(); Rec.\"No\" := 1; Rec.\"Label\" := 'first'; Rec.Insert(); Rec.Init(); Rec.\"No\" := 2; \
     Rec.\"Label\" := 'second'; Rec.Insert(); end",
    "trigger onclosepage: begin Log.Add(((((('X:' + Format(Rec.Count())) + ':') + Format(Rec.\"No\")) + ':') + \
     Rec.\"Label\")); end",
];

const PROBE_NAVIGATE_PAGES: &[&[&str]] = &[PROBE_PAGE_TEMP, PROBE_PAGE_LOGGED, PROBE_PAGE_DB, PROBE_PAGE_TWO];
const PROBE_CARD_PAGES: &[&[&str]] = &[PROBE_PAGE_TEMP, PROBE_PAGE_LOGGED];

/// The probe's tables 64860 "PGON Setting" (:23) and 64861 "PGON Numbered" (:36) (`pinned_body::table_lines`).
const PROBE_TABLES: &[&[&str]] = &[
    &[
        "DataClassification = SystemMetadata",
        "field 1 \"Id\": Guid",
        "field 2 \"Label\": Text[30]",
        "key \"Id\" {Clustered=true}",
    ],
    &[
        "DataClassification = SystemMetadata",
        "field 1 \"No\": Integer",
        "field 2 \"Label\": Text[30]",
        "key \"No\" {Clustered=true}",
    ],
];

/// Add of the probe's log codeunit 64862 "PGON Log" (`«L»`, :49-:59; `pinned_body::callees_are`).
const PROBE_CALLEES: [&str; 1] = ["\"«L»\".Add: begin Entries := (Entries + (Entry + ' ')); end"];
