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
//! - `{ListPlus,Card,Document}_{NoPart,Linked,FactBox}_{OpenNew_New,OpenEdit_HostRow_New,OpenEdit_Empty_New}`:
//!   `typed_log` = `[H.OnInsert:///0;]`, Close `[H.OnModify:/N1//0;]`; the part (none, a SubPageLink on the host key, no
//!   link in the FactBoxes) and the route make no difference, and neither do the field type (`*_Code2Typed`, `*_QtyTyped`)
//!   or a second New() (`*_NoPart_OpenNew_NewTwice`); a part with no link in the content area is corpus PR 2213,
//!   pages/parts/NewHostTypedPartCallShapes.al, codeunit 59350 "LT NTC Tests",
//!   `Save_{ListPlus,Card,Document}_{OpenNew_New,OpenEdit_HostRow_New,OpenEdit_Empty_New}`, with the same values;
//! - the focus stays where the test left it: after an edit of the stored row in Code2, Name inserts
//!   (`*_NoPart_OpenEdit_HostRow_Code2ThenNew`), after an edit in Name, Name does not (`*_NoPart_OpenEdit_HostRow_NameThenNew`,
//!   `typed_log` = `[]`, Close `[H.OnInsert:/N1//0;]`), nor does the key after OpenNew (`*_NoPart_OpenNew_New_KeyTyped`);
//! - a page that OpenEdit opened has no focus yet; the cells above that type Name after OpenEdit + New() insert. In every cell
//!   the first field control is the key's, so the focus is taken to stand on it only when it is (`first_control_is_key`).
//!
//! Every fact the cells keep fixed is required by equality (`page_facts_measured`, `host_table_plain`); any other page keeps
//! main's rule (the focus stays on the old row):
//! - the open: the test's own OpenNew or OpenEdit, still as opened (not Page.Run under Trap, RunModal or a mode action);
//! - the page: a ListPlus, Card or Document whose only properties are PageType, SourceTable and UsageCategory (no
//!   DelayedInsert, SourceTableTemporary, SourceTableView, Editable or InsertAllowed), no trigger (the `*_Traced_*` cells
//!   measure only logging OnNewRecord, OnInsertRecord and OnModifyRecord bodies), no action, no page extension;
//! - its controls: groups, fields of Rec whose only property is ApplicationArea and that have no trigger (no variable
//!   control), the first of them on the single key field, and at most one part, with no link or a `field()` link to the
//!   host key, no Provider and no SubPageView;
//! - its Rec at New(): no filter, no marks, not temporary;
//! - the host table: no table extension, no subscriber, fields with no trigger and no property but DataClassification.
//!
//! Entry point: `new_row_takes_focus`, called by `start_draft`.

use super::*;

/// The page properties every page of the cells declares, and nothing else.
const PAGE_PROPERTIES: [&str; 3] = ["pagetype", "sourcetable", "usagecategory"];

impl Session {
    /// For a `New()` on `st`: whether the control that has the focus (or, when none has it, the first field control, which
    /// is the key's) stands in the new row, on the facts the module header lists, each by equality with corpus PRs 2241 and 2213.
    pub(super) fn new_row_takes_focus(&self, st: &St) -> bool {
        let s = st.borrow();
        let opened = s.host.is_none()
            && s.opened_by_test
            && !s.modal
            && s.still_as_opened()
            && matches!(s.mode, PageMode::New | PageMode::Edit);
        let object = s.object as usize;
        drop(s);
        if !opened
            || !matches!(
                self.engine.object_facts[object].page_type,
                Some(al_ir::PageType::ListPlus | al_ir::PageType::Card | al_ir::PageType::Document)
            )
        {
            return false;
        }
        let hrec = self.page_rec(st);
        let Ok(table) = self.table(&hrec) else {
            return false;
        };
        {
            let r = hrec.borrow();
            if r.temporary || !r.filters.is_empty() || r.marked_only {
                return false;
            }
        }
        let engine = self.engine();
        page_facts_measured(&engine, object, &table.keys[0]) && host_table_plain(&engine, table.object as usize)
    }
}

/// Page `object` (object index) has the page facts of every page of the cells; `key` is its source table's primary key.
fn page_facts_measured(engine: &crate::Engine, object: usize, key: &[usize]) -> bool {
    let o = &engine.program.objects[object];
    let Some(page) = o.page.as_ref() else {
        return false;
    };
    if !o
        .properties
        .iter()
        .all(|(k, _)| PAGE_PROPERTIES.iter().any(|p| k.eq_ignore_ascii_case(p)))
        || !page.triggers.is_empty()
        || !page.ext_triggers.is_empty()
        || !page.extensions.is_empty()
        || !page.unsupported.is_empty()
        || !page.action_areas.is_empty()
    {
        return false;
    }
    let plain_field = |c: &ir::Control| {
        matches!(c.binding, ir::Binding::Field(_))
            && c.triggers.is_empty()
            && c.ext_triggers.is_empty()
            && c.props.iter().all(|(k, _)| k.eq_ignore_ascii_case("applicationarea"))
    };
    let plain_part = |c: &ir::Control| {
        c.triggers.is_empty()
            && c.props.iter().all(|(k, _)| {
                ["applicationarea", "subpagelink"]
                    .iter()
                    .any(|p| k.eq_ignore_ascii_case(p))
            })
            && c.part_link.as_ref().is_none_or(|l| {
                l.provider.is_none()
                    && l.view.is_none()
                    && l.consts.is_empty()
                    && match l.entries.as_slice() {
                        [] => true,
                        [ir::LinkEntry::Field(_, hf)] => key == [*hf],
                        _ => false,
                    }
            })
    };
    let controls_plain = page.controls.iter().all(|c| match c.kind {
        ir::ControlKind::Group => c.triggers.is_empty() && c.props.is_empty(),
        ir::ControlKind::Field => plain_field(c),
        ir::ControlKind::Part => plain_part(c),
        _ => false,
    });
    let first_control_is_key = page
        .controls
        .iter()
        .find(|c| c.kind == ir::ControlKind::Field)
        .is_some_and(|c| matches!(c.binding, ir::Binding::Field(f) if key == [f]));
    controls_plain
        && first_control_is_key
        && page.controls.iter().filter(|c| c.kind == ir::ControlKind::Part).count() <= 1
}

/// Table `table` (object index) has no table extension and no subscriber, and its fields (but the platform's own) have no
/// trigger and no property but DataClassification, as the host table of every cell.
fn host_table_plain(engine: &crate::Engine, table: usize) -> bool {
    engine.program.objects[table].table.as_ref().is_some_and(|t| {
        t.extensions.is_empty()
            && t.fields.iter().filter(|f| f.id < 2_000_000_000).all(|f| {
                f.on_validate.is_none()
                    && f.on_lookup.is_none()
                    && f.ext_before_validate.is_empty()
                    && f.ext_after_validate.is_empty()
                    && f.properties
                        .iter()
                        .all(|(k, _)| k.eq_ignore_ascii_case("DataClassification"))
            })
    }) && !engine.events.any_subscriber_of(table)
}
