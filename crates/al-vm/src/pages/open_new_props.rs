//! `TestPage.OpenNew` of a page over a table whose properties say `Editable = false`, `InsertAllowed = false` or
//! `ModifyAllowed = false` (al-runner issue 10768). The one owner of what those three properties do to the test's OpenNew,
//! and of the `Sorry, the current permissions prevented the action.` denial text OpenNew shares with the API page and the
//! card without a source table. Entries: `open_new_mode` (the mode the open runs in), `refuse_open_new_insert_denied`
//! (after OnOpenPage), `open_new_record_modify_locked` (Editable() of the new record's fields).
//!
//! Measured by corpus PR 2208 (`pages/opennew-findrecord/OpenNewReadOnlyCard.al`, "LT ONR Tests") and its neighbourhood,
//! corpus PR 2212 (`pages/properties/OpenNewReadOnlyNeighbours.al`, "LT ONX Tests"), the same on BC 27.5, 28.5 and 29.0;
//! both merged into corpus master (73a8248, 20f7dd5f), not yet in the corpus pin.
//! Until both are in the corpus pin, every shape below but the two the pinned corpus has runs through the assumption
//! `open-new-page-properties`:
//! - **Editable = false** opens the first row as OpenView does: Card, Document and List (`OpenNew_RoCard_TwoRows`,
//!   `OpenNew_RoDoc_TwoRows`, `OpenNew_RoList_TwoRows`), the triggers of OpenView and no OnNewRecord (`OpenNew_RoTrigCard_TwoRows`
//!   next to `OpenView_RoTrigCard_TwoRows`). No other fact changes it: InsertAllowed true or false and ModifyAllowed = false
//!   beside it (`OpenNew_RoInsOnCard_TwoRows`, `_RoInsOffCard_`, `_RoModOffCard_`), a temporary source filled by OnOpenPage
//!   (`OpenNew_RoTempCard_TwoRows`), the SourceTableView's order and filter (`_RoViewDescCard_`, `_RoViewFilterCard_`),
//!   OnOpenPage's `CurrPage.Editable(true)` (`_RoCodeCard_`), a page extension that says it (`OpenNew_ExtRoCard_TwoRows`) or
//!   adds a field and an OnOpenPage (`_RoExtAddCard_`), CardPageId and DelayedInsert on a List (`_RoCardPageList_`,
//!   `_RoDelayedList_`), an empty table (`OpenNew_RoCard_Empty`), parts (corpus PR 2204 `OpenNew_RoSrcHost`), a List with a
//!   SourceTableView (pinned: corpus:"LT Y41 Sel After Close"/G401_OpenNew_List_SourceTableView, `agcr id=1`).
//! - **InsertAllowed = false** (without Editable = false) refuses the open with `DB:ClientInsertDenied` after OnInit and
//!   OnOpenPage, and the TestPage stays closed: Card, Document, List, a page extension that says it, an empty table
//!   (`OpenNew_InsOffCard_TwoRows`, `OpenNew_InsOffDoc_TwoRows`, `OpenNew_InsOffList_TwoRows`, `OpenNew_ExtInsOffCard_TwoRows`,
//!   `OpenNew_InsOffCard_Empty`, log `init;open` in `OpenNew_InsOffTrigCard_TwoRows`).
//! - **ModifyAllowed = false** (without Editable = false) opens the new record, and its fields read Editable() No while the
//!   page reads Yes: Card, Document, List, a page extension, an empty table (`OpenNew_ModOffCard_TwoRows`,
//!   `OpenNew_ModOffDoc_TwoRows`, `OpenNew_ModOffList_TwoRows`, `OpenNew_ExtModOffCard_TwoRows`, `OpenNew_ModOffCard_Empty`;
//!   the Card is pinned: corpus:"LT AP TestPage Tests"/Ap08_ModifyAllowedFalse_NewRow), and so does the new record `New()`
//!   starts on a Card the test opened with OpenEdit (`OpenEdit_ModOffCard_New`). SetValue still writes the field
//!   (`OpenNew_ModOffCard_SetValue`, Ap08).
//!
//! Only the test's own OpenNew is this rule. An action with `RunPageMode = Create` is another (`RunPageModeCreate_RoCard_TwoRows`
//! opens a new record, `RunPageModeCreate_InsOffCard_TwoRows` the first row) and keeps its own path. Not measured, so on the
//! path they had: other page types; a property given by an expression or by two page extensions; for InsertAllowed = false
//! and ModifyAllowed = false, a temporary source, a SourceTableView and parts; for ModifyAllowed = false, `New()` on another
//! page type or after another open.
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::RtType;

impl Session {
    /// The mode the test's `TestPage.OpenNew` opens page `st` in: View for a Card, a Document or a List that says
    /// `Editable = false` (module header), `mode` otherwise.
    pub(super) fn open_new_mode(&self, st: &St, mode: PageMode) -> PageMode {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        if mode == PageMode::New
            && st.borrow().host.is_none()
            && measured_page_type(&engine, object)
            && says_false(&engine, object, "Editable")
        {
            // A List with a SourceTableView whose own property says it is pinned
            // (corpus:"LT Y41 Sel After Close"/G401_OpenNew_List_SourceTableView); every other shape waits for its probe.
            let g401 = engine.object_facts[object].page_type == Some(al_ir::PageType::List)
                && engine.object_facts[object].has_source_table_view
                && !extension_sets(&engine, object, "Editable");
            if !g401 {
                assume(Assumption::OpenNewPageProperties);
            }
            return PageMode::View;
        }
        mode
    }

    /// The test's `TestPage.OpenNew` of a Card, a Document or a List over a database table that says `InsertAllowed = false`
    /// fails after OnOpenPage (module header). Called where the first row would be read; the open then leaves the TestPage
    /// closed.
    pub(super) fn refuse_open_new_insert_denied(&self, st: &St) -> Result<(), Signal> {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        if !st.borrow().test_opened_new
            || st.borrow().host.is_some()
            || !st.borrow().parts.is_empty()
            || !self.plain_database_source(st)
            || !measured_page_type(&engine, object)
            || !says_false(&engine, object, "InsertAllowed")
        {
            return Ok(());
        }
        assume(Assumption::OpenNewPageProperties);
        Err(self.open_new_insert_denied(st)?)
    }

    /// Whether the new record page `st` stands on is one whose fields ModifyAllowed = false locks (module header): the record
    /// the test's OpenNew of a Card, a Document or a List started, or the one `New()` started on a Card the test opened with
    /// OpenEdit, over a database table without a SourceTableView or parts.
    pub(super) fn open_new_record_modify_locked(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let page_type = engine.object_facts[object].page_type.clone();
        let (route, open_new_card) = {
            let s = st.borrow();
            let started =
                s.draft && s.opened_by_test && s.new_line_entry == array_element_editable::NewLineEntry::Started;
            let open_new = s.draft_from_open && s.mode == PageMode::New && measured_page_type(&engine, object);
            let new_on_edit_card =
                s.new_by_call && s.mode == PageMode::Edit && page_type == Some(al_ir::PageType::Card);
            let route = started && s.host.is_none() && s.parts.is_empty() && (open_new || new_on_edit_card);
            (route, open_new && page_type == Some(al_ir::PageType::Card))
        };
        let locked = route
            && self.plain_database_source(st)
            && !says_false(&engine, object, "Editable")
            && says_false(&engine, object, "ModifyAllowed");
        // OpenNew of a Card whose own property says it is pinned (corpus:"LT AP TestPage Tests"/Ap08_ModifyAllowedFalse_NewRow
        // `editable` No); every other shape waits for its probe.
        if locked && !(open_new_card && !extension_sets(&engine, object, "ModifyAllowed")) {
            assume(Assumption::OpenNewPageProperties);
        }
        locked
    }

    /// The error of a `TestPage.OpenNew` the page denies: `Sorry, the current permissions prevented the action. (Page <id>
    /// <name> Insert: <app>)`, code DB:ClientInsertDenied (corpus PR 2208 `OpenNew_InsOffCard_TwoRows`,
    /// corpus:"LT CF Page Leads"/TryApiTrueClose, corpus:"LT P146 Page Expr SetValue"/QG_NoSource_OpenNew_StepLog).
    /// A page without an id is not pinned.
    pub(super) fn open_new_insert_denied(&self, st: &St) -> Result<Signal, Signal> {
        let engine = self.engine();
        let o = &engine.program.objects[st.borrow().object as usize];
        let Some(id) = o.id else {
            return unsupported("OpenNew of a page without an id (the error text is not pinned)");
        };
        let app = engine
            .program
            .apps
            .get(o.app as usize)
            .map(|a| a.name.clone())
            .unwrap_or_default();
        Ok(error_code(
            format!(
                "Sorry, the current permissions prevented the action. (Page {id} {} Insert: {app})",
                o.name
            ),
            "DB:ClientInsertDenied",
        ))
    }

    /// Page `st` shows a database table (not SourceTableTemporary) without a SourceTableView: the source the InsertAllowed and
    /// ModifyAllowed cells measured.
    fn plain_database_source(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let o = &engine.program.objects[object];
        let source = o.rec_slot.and_then(|s| o.globals.get(s)).map(|g| &g.ty);
        // The flag of Rec's type is SourceTableTemporary (`al_sema` `assemble.rs`).
        matches!(source, Some(RtType::Record(_, false))) && !engine.object_facts[object].has_source_table_view
    }
}

/// A Card, a Document or a List: the page types the cells measured.
fn measured_page_type(engine: &Engine, object: usize) -> bool {
    matches!(
        engine.object_facts[object].page_type,
        Some(al_ir::PageType::Card | al_ir::PageType::Document | al_ir::PageType::List)
    )
}

/// Whether page property `name` is the literal `false`, as the page says it or as the one page extension that sets it says it
/// (the shapes the cells measured). Two extensions that set it, or a value that is not a literal, answer false: those pages keep
/// the path they had. Never refuses.
fn says_false(engine: &Engine, object: usize, name: &str) -> bool {
    effective_prop(engine, object, name)
        .ok()
        .flatten()
        .is_some_and(|v| v.eq_ignore_ascii_case("false"))
}

/// Whether a page extension of the page sets property `name`.
fn extension_sets(engine: &Engine, object: usize, name: &str) -> bool {
    engine.program.objects[object].page.as_ref().is_some_and(|p| {
        p.extensions.iter().any(|&e| {
            engine.program.objects[e]
                .properties
                .iter()
                .any(|(k, _)| k.eq_ignore_ascii_case(name))
        })
    })
}
