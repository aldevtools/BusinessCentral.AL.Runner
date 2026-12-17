//! OnNewRecord at the open of a page the test opens with OpenEdit or OpenNew, over a table whose filters hide every row (corpus
//! PR 2359, file pages/newrecord-error/NreOpenModes.al, al-runner issue 6924). Two assumptions, one shape each:
//!
//! `open-edit-new-record-error`: OpenEdit of an editable List or Card whose OnOpenPage (or a subscriber of OnOpenPageEvent)
//! filters its table, which holds rows, to none. OnNewRecord runs for the blank row and raises `Error(..)`: the error does not
//! come out of OpenEdit, it becomes the last error (`GetLastErrorText`, kept through Close until `ClearLastError`), the page
//! stays open and `First()` answers No. A List stops its landing at the error (one OnNewRecord run, two when it does not
//! raise); a Card runs OnNewRecord at the open and again at the First() that follows, raising or not (`card_first_lands_again`).
//! Entries: `open_edit_new_record_error` (called by `land_on_new_line_over_empty_view`) and `card_first_lands_again` (called
//! by `page_move_inner`).
//!
//! `open-new-read-only-list`: OpenNew of a List with `Editable = false` runs no OnNewRecord, quiet or raising, and the open
//! raises nothing (`serve_open_new_read_only_list`, called by `open_page_rows`); it opens on the view's rows as OpenView does.
//!
//! Not measured, so main's answer stays: an error of any other code, of a page extension's OnNewRecord, of an OnNewRecordEvent
//! subscriber or of OnAfterGetCurrRecord; a trigger that wrote to the database; Document, ListPlus and Worksheet pages; a
//! page with other triggers or properties; a temporary table; a view of an empty table; a host or parts; modal runs.
use super::*;

/// The page properties the probe's pages set (NreOpenModes.al pages 91174-91177), and nothing else.
const MEASURED_PAGE_PROPERTIES: &[&str] = &[
    "PageType",
    "SourceTable",
    "ApplicationArea",
    "UsageCategory",
    "Editable",
];
/// The page triggers the probe's pages declare.
const MEASURED_PAGE_TRIGGERS: &[&str] = &["onopenpage", "onnewrecord"];

impl Session {
    /// The page `st` is one of the probe's: a top-level List or Card the test opened as `mode`, with only the measured
    /// properties (`Editable` only as `false`, and only when `read_only`), the measured triggers (its own OnNewRecord among them),
    /// no extension, no part, no subscriber of its OnNewRecord or OnAfterGetCurrRecord events, no tree, not modal, not a lookup.
    fn new_record_probe_page(&self, st: &St, mode: PageMode, read_only: bool) -> bool {
        let object = st.borrow().object as usize;
        let page_type = self.engine.object_facts[object].page_type.clone();
        let own_code = {
            let engine = self.engine();
            let page = page_of(&engine, st);
            page.extensions.is_empty()
                && page.ext_triggers.is_empty()
                && page.triggers.iter().any(|(n, _)| n == "onnewrecord")
                && page
                    .triggers
                    .iter()
                    .all(|(n, _)| MEASURED_PAGE_TRIGGERS.contains(&n.as_str()))
                && !engine.events.is_subscribed(object, "onnewrecordevent")
                && !engine.events.is_subscribed(object, "onaftergetcurrrecordevent")
                && !page
                    .controls
                    .iter()
                    .any(|c| c.kind == ir::ControlKind::Repeater && c.prop("editable").is_some())
                && engine.program.objects[object]
                    .properties
                    .iter()
                    .all(|(k, _)| MEASURED_PAGE_PROPERTIES.iter().any(|m| m.eq_ignore_ascii_case(k)))
        };
        let read_only_now = self
            .object_property(object, "Editable")
            .is_some_and(|v| v.eq_ignore_ascii_case("false"));
        let editable_ok = if read_only {
            read_only_now
        } else {
            self.object_property(object, "Editable").is_none()
        };
        let opened = {
            let s = st.borrow();
            s.opened_by_test && s.mode == mode && !s.modal && !s.lookup && s.host.is_none() && s.parts.is_empty()
        };
        opened
            && own_code
            && editable_ok
            && self.has_source(st)
            && !self.is_request_page(st)
            && self.tree_indentation(st).is_none()
            && match page_type {
                Some(al_ir::PageType::List) => true,
                Some(al_ir::PageType::Card) => !read_only,
                _ => false,
            }
    }

    /// The filters of the page's Rec hide every row of a database table that holds rows.
    fn filters_hide_every_row(&mut self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let hidden = {
            let r = rec.borrow();
            !r.temporary && !r.filters.is_empty()
        };
        hidden && self.page_table_has_rows(st) == Some(true)
    }

    /// Whether error `e` of OnNewRecord, raised while `st` landed on its blank row at the open, is a measured cell.
    /// `writes` is the write mark before the landing.
    pub(super) fn open_edit_new_record_error(
        &mut self,
        st: &St,
        e: &al_builtins::native::AlError,
        writes: (i64, u64),
    ) -> bool {
        e.code == "Dialog"
            && self.write_mark() == writes
            && self.new_record_probe_page(st, PageMode::Edit, false)
            && self.filters_hide_every_row(st)
    }

    /// The First() of a Card the test opened with OpenEdit over a view with no row lands on the blank record once more: OnNewRecord
    /// runs again (corpus PR 2359, Card_OpenEdit `OnOpenPage;OnNewRecord;open;OnNewRecord;first=No`). Only a page that opened on its
    /// blank record (`blank_on_open`) and still stands there.
    pub(in crate::pages) fn card_first_lands_again(&mut self, st: &St) -> bool {
        let on_blank = {
            let s = st.borrow();
            s.blank_on_open && s.cursor == Cursor::None
        };
        on_blank
            && self.is_card(st)
            && self.new_record_probe_page(st, PageMode::Edit, false)
            && self.filters_hide_every_row(st)
    }

    /// The First() of `card_first_lands_again`: lands on the blank record again (an error of OnNewRecord is held as at the open)
    /// and answers No. `None`: not the measured shape.
    pub(in crate::pages) fn first_on_blank_card(&mut self, st: &St) -> Result<Option<bool>, Signal> {
        if !self.card_first_lands_again(st) {
            return Ok(None);
        }
        self.land_on_new_line_over_empty_view(st)?;
        {
            let mut s = st.borrow_mut();
            s.cursor = Cursor::None;
            s.draft = false;
            s.blank_on_open = true;
        }
        Self::assume_open_edit_new_record_error();
        Ok(Some(false))
    }

    /// OpenNew of a List with `Editable = false` runs no OnNewRecord and opens on the view's own rows, as OpenView does (corpus
    /// PR 2359, ListRO_OpenNew_Rows_Quiet and _Raise for the trigger; ListRO_OpenNew_ThenFirst, _ThenNext, _ThenField and
    /// _ThenGoToRecord for the page after it, with rows and with none). The open therefore loads the first row as OpenView does.
    pub(in crate::pages) fn serve_open_new_read_only_list(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.new_record_probe_page(st, PageMode::New, true) {
            return Ok(false);
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::OpenNewReadOnlyList);
        self.load_first_row(st, PageMode::View, false)?;
        Ok(true)
    }

    pub(super) fn assume_open_edit_new_record_error() {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::OpenEditNewRecordError);
    }
}
