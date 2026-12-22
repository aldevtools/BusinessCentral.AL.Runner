//! Which record and mode a page opens on, given the mode a caller asked for and what the page says about itself
//! (`Editable`, `InsertAllowed`, `ModifyAllowed`, its extensions counted): the one owner both routes of a new record ask,
//! `TestPage.OpenNew` (`page_open`) and an action with `RunPageMode = Create` (`run_object_page`). A Create action of a page
//! that cannot insert shows a stored row, editable. `OpenNew` of a page that is not editable shows its first stored row; of a
//! page that cannot insert it fails, and on a StandardDialog or NavigatePage that cannot insert or modify it shows its first
//! stored row. A page that cannot modify takes the new record with read-only fields (`modify_locks_fields`). Every other
//! page, route and property value keeps the mode the caller asked for.
use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The route that asks for a new record.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum OpenRoute {
    /// `TestPage.OpenNew()`.
    TestOpenNew,
    /// An action with `RunPageMode = Create`, however its page is answered.
    CreateAction,
}

/// What the page opens on.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum OpenOn {
    /// The mode the caller asked for.
    AsAsked,
    /// The first row of the page's view, in this mode, with the triggers an open of that mode runs.
    FirstRow(PageMode),
    /// The open fails after OnInit and OnOpenPage (`Session::load_first_row`).
    InsertDenied,
}

/// The page types the pins of this module state; a Worksheet refuses the Create view mode (`refuse_worksheet_create`).
const CARD_DOC_LIST: [al_ir::PageType; 4] = [
    al_ir::PageType::Card,
    al_ir::PageType::Document,
    al_ir::PageType::List,
    al_ir::PageType::ListPlus,
];
const DIALOGS: [al_ir::PageType; 2] = [al_ir::PageType::StandardDialog, al_ir::PageType::NavigatePage];

/// What a page property says, read as the literal `true` or `false` (page and page extension, `effective_prop`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Flag {
    Absent,
    True,
    False,
    /// An expression, a spelling other than `true` or `false`, or several extensions that set it.
    Other,
}

impl Session {
    fn page_flag(&self, st: &St, name: &str) -> Flag {
        let engine = self.engine();
        match effective_prop(&engine, st.borrow().object as usize, name) {
            Ok(None) => Flag::Absent,
            Ok(Some(v)) if v.eq_ignore_ascii_case("true") => Flag::True,
            Ok(Some(v)) if v.eq_ignore_ascii_case("false") => Flag::False,
            _ => Flag::Other,
        }
    }

    /// A page of one of `kinds` over a source table.
    fn source_page(&self, st: &St, kinds: &[al_ir::PageType]) -> bool {
        let object = st.borrow().object as usize;
        self.has_source(st)
            && self.engine.object_facts[object]
                .page_type
                .as_ref()
                .is_some_and(|t| kinds.contains(t))
    }

    /// `source_page` that stands on its own: no host, not modal.
    fn top_source_page(&self, st: &St, kinds: &[al_ir::PageType]) -> bool {
        let own = {
            let s = st.borrow();
            s.host.is_none() && !s.modal
        };
        own && self.source_page(st, kinds)
    }

    /// What `route` opens `st` on when the caller asked for `asked`. Only `PageMode::New` is ever changed.
    pub(super) fn open_on(&self, st: &St, route: OpenRoute, asked: PageMode) -> OpenOn {
        if asked != PageMode::New {
            return OpenOn::AsAsked;
        }
        let (editable, insert) = (self.page_flag(st, "Editable"), self.page_flag(st, "InsertAllowed"));
        match route {
            OpenRoute::TestOpenNew => {
                let card = self.top_source_page(st, &CARD_DOC_LIST);
                let dialog = self.top_source_page(st, &DIALOGS);
                if !card && !dialog {
                    return OpenOn::AsAsked;
                }
                // Editable = false, whatever InsertAllowed and ModifyAllowed say (assumption open-new-editable-false-first-row).
                if editable == Flag::False {
                    // The List with a SourceTableView is pinned (ui-handlers/Y41SelectionAfterClose.al:295 G401_OpenNew_List_SourceTableView).
                    let facts = &self.engine.object_facts[st.borrow().object as usize];
                    if facts.page_type != Some(al_ir::PageType::List) || !facts.has_source_table_view {
                        assume(Assumption::OpenNewEditableFalseFirstRow);
                    }
                    return OpenOn::FirstRow(PageMode::View);
                }
                let modify = self.page_flag(st, "ModifyAllowed");
                if [editable, insert, modify].contains(&Flag::Other) {
                    return OpenOn::AsAsked;
                }
                // A dialog that cannot insert or modify opens on its first row (assumption open-new-dialog-restricted-first-row).
                if dialog && (insert == Flag::False || modify == Flag::False) {
                    assume(Assumption::OpenNewDialogRestrictedFirstRow);
                    return OpenOn::FirstRow(PageMode::Edit);
                }
                if card && insert == Flag::False {
                    assume(Assumption::OpenNewInsertAllowedFalseDenied);
                    return OpenOn::InsertDenied;
                }
                OpenOn::AsAsked
            }
            // InsertAllowed = false, whatever else the page says (assumption run-page-mode-create-insert-off-first-row).
            OpenRoute::CreateAction => {
                if insert == Flag::False && (self.source_page(st, &CARD_DOC_LIST) || self.source_page(st, &DIALOGS)) {
                    assume(Assumption::RunPageModeCreateInsertOffFirstRow);
                    return OpenOn::FirstRow(PageMode::Edit);
                }
                OpenOn::AsAsked
            }
        }
    }

    /// Whether a page that says `ModifyAllowed = false` reads its field controls as not editable on the row it shows now. A
    /// stored row does (corpus:"LT P113 ModifyAllowed"/P113_MA_CardEditable: the page is editable, its controls are not). The
    /// new row does too when `TestPage.OpenNew` started it on a Card, Document, List or ListPlus, when `New()` started it on a
    /// Card without parts that the test opened with OpenEdit, or when a Create action's Card that a `Trap()` caught started it
    /// (assumption new-row-modify-allowed-false-fields-read-only). Any other new row is editable, as it was.
    pub(super) fn modify_locks_fields(&self, st: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        if !flag_denied(&engine, st.borrow().object as usize, "ModifyAllowed")? {
            return Ok(false);
        }
        let (cursor, draft, from_open, from_new, from_create) = {
            let s = st.borrow();
            (
                s.cursor,
                s.draft,
                s.draft_from_open && s.opened_by_test && s.mode == PageMode::New,
                s.draft_from_new && s.opened_by_test && s.mode == PageMode::Edit,
                s.caught_by_trap && s.mode == PageMode::New,
            )
        };
        // The row OpenNew started on a List is its blank line (`PageState::draft_from_open`).
        if !(cursor == Cursor::Row || (cursor == Cursor::NewLine && draft && from_open)) {
            return Ok(false);
        }
        if !draft && cursor == Cursor::Row {
            return Ok(true);
        }
        let card = self.top_source_page(st, &[al_ir::PageType::Card]);
        let by_open = from_open && self.top_source_page(st, &CARD_DOC_LIST);
        let by_new = from_new
            && card
            && page_of(&engine, st)
                .controls
                .iter()
                .all(|c| c.kind != ir::ControlKind::Part);
        let locks = by_open || by_new || (from_create && card);
        if locks {
            assume(Assumption::NewRowModifyAllowedFalseFieldsReadOnly);
        }
        Ok(locks)
    }
}
