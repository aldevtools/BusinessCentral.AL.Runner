//! Which record and mode a page opens on, given the mode a caller asked for and what the page says about itself
//! (`Editable`, `InsertAllowed`, `ModifyAllowed`): the one owner both routes of a new record ask, `TestPage.OpenNew`
//! (`page_open`) and an action with `RunPageMode = Create` that a `TestPage.Trap` catches (`run_object_page`). A page that is
//! not editable cannot take a new record: it shows its first stored row. A page that cannot insert refuses the new record; an
//! action's run of it shows the first stored row, editable. A page that cannot modify takes the new record with read-only
//! fields (`modify_locks_new_row`). Every other page, route and property value keeps the mode the caller asked for.
//! Each rule below names the facts its pins state; a fact the pins do not state keeps the earlier result.
use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The route that asks for a new record.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum OpenRoute {
    /// `TestPage.OpenNew()`.
    TestOpenNew,
    /// An action with `RunPageMode = Create` whose page a `TestPage.Trap()` of the test catches.
    TrappedAction,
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

/// The page types the pins of this module state.
const CARD_DOC_LIST: [al_ir::PageType; 3] = [al_ir::PageType::Card, al_ir::PageType::Document, al_ir::PageType::List];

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

    /// A Card, Document or List over a source table, opened with no host, not modal and with no part control: the pages the
    /// pins below state (corpus-pr2208:"LT ONR Tests", corpus-pr2212:"LT ONX Tests": none has a part).
    fn plain_source_page(&self, st: &St, kinds: &[al_ir::PageType]) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let s = st.borrow();
        s.host.is_none()
            && !s.modal
            && self.has_source(st)
            && engine.object_facts[object]
                .page_type
                .as_ref()
                .is_some_and(|t| kinds.contains(t))
            && page_of(&engine, st)
                .controls
                .iter()
                .all(|c| c.kind != ir::ControlKind::Part)
    }

    /// What `route` opens `st` on when the caller asked for `asked`. Only `PageMode::New` is ever changed.
    pub(super) fn open_on(&self, st: &St, route: OpenRoute, asked: PageMode) -> OpenOn {
        if asked != PageMode::New {
            return OpenOn::AsAsked;
        }
        let (editable, insert) = (self.page_flag(st, "Editable"), self.page_flag(st, "InsertAllowed"));
        let engine = self.engine();
        let object = st.borrow().object as usize;
        match route {
            OpenRoute::TestOpenNew => {
                // A List that says Editable = false and has a SourceTableView opens on its first row as OpenView does, with no
                // OnNewRecord (ui-handlers/Y41SelectionAfterClose.al:295 G401_OpenNew_List_SourceTableView, `agcr id=1`, shown 1;
                // the shape of Purchase Invoices). It is the one pinned shape of this rule, and the only one that may have parts.
                let pinned_list = editable == Flag::False
                    && engine.object_facts[object].page_type == Some(al_ir::PageType::List)
                    && engine.object_facts[object].has_source_table_view
                    && st.borrow().host.is_none();
                if pinned_list {
                    return OpenOn::FirstRow(PageMode::View);
                }
                if !self.plain_source_page(st, &CARD_DOC_LIST) {
                    return OpenOn::AsAsked;
                }
                // Editable = false, whatever InsertAllowed and ModifyAllowed say (assumption open-new-editable-false-first-row).
                if editable == Flag::False {
                    assume(Assumption::OpenNewEditableFalseFirstRow);
                    return OpenOn::FirstRow(PageMode::View);
                }
                // InsertAllowed = false on a page whose Editable is true or absent and whose ModifyAllowed is true or absent
                // (assumption open-new-insert-allowed-false-denied).
                let modify = self.page_flag(st, "ModifyAllowed");
                if matches!(editable, Flag::Absent | Flag::True)
                    && insert == Flag::False
                    && matches!(modify, Flag::Absent | Flag::True)
                {
                    assume(Assumption::OpenNewInsertAllowedFalseDenied);
                    return OpenOn::InsertDenied;
                }
                OpenOn::AsAsked
            }
            OpenRoute::TrappedAction => {
                // A Card that says InsertAllowed = false and has no page extension, no Editable and no ModifyAllowed: the action's
                // run shows the first row, editable, as OpenEdit does (assumption run-page-mode-create-insert-off-card-first-row).
                let own_flags_only = engine.program.objects[object]
                    .page
                    .as_ref()
                    .is_some_and(|p| p.extensions.is_empty());
                if insert == Flag::False
                    && editable == Flag::Absent
                    && self.page_flag(st, "ModifyAllowed") == Flag::Absent
                    && own_flags_only
                    && self.plain_source_page(st, &[al_ir::PageType::Card])
                {
                    assume(Assumption::RunPageModeCreateInsertOffCardFirstRow);
                    return OpenOn::FirstRow(PageMode::Edit);
                }
                OpenOn::AsAsked
            }
        }
    }

    /// Whether a page that says `ModifyAllowed = false` reads its field controls as not editable on the row it shows now. A stored
    /// row does (corpus:"LT P113 ModifyAllowed"/P113_MA_CardEditable: the page is editable, its controls are not). The new row
    /// of a Card, Document or List that the test started with `TestPage.OpenNew` does as well, and so does the new row `New()` starts on
    /// a Card the test opened with OpenEdit (assumption new-row-modify-allowed-false-fields-read-only, corpus-pr2212:"LT ONX Tests"/
    /// OpenNew_ModOffCard_TwoRows, OpenNew_ModOffDoc_TwoRows, OpenNew_ModOffList_TwoRows, OpenNew_ExtModOffCard_TwoRows, OpenNew_ModOffCard_Empty,
    /// OpenEdit_ModOffCard_New). Any other new row (a new line of a List, a page a handler answers) is editable, as it was.
    pub(super) fn modify_locks_fields(&self, st: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        if !flag_denied(&engine, st.borrow().object as usize, "ModifyAllowed")? {
            return Ok(false);
        }
        let (cursor, draft, from_open, from_new, edit) = {
            let s = st.borrow();
            (
                s.cursor,
                s.draft,
                s.draft_from_open && s.opened_by_test && s.mode == PageMode::New,
                s.draft_from_new && s.opened_by_test && s.mode == PageMode::Edit,
                s.mode == PageMode::Edit,
            )
        };
        // The row OpenNew started on a List is its blank line (`PageState::draft_from_open`).
        if !(cursor == Cursor::Row || (cursor == Cursor::NewLine && draft && from_open)) {
            return Ok(false);
        }
        if !draft && cursor == Cursor::Row {
            return Ok(true);
        }
        let by_open = from_open && self.plain_source_page(st, &CARD_DOC_LIST);
        let by_new = from_new && edit && self.plain_source_page(st, &[al_ir::PageType::Card]);
        if by_open || by_new {
            assume(Assumption::NewRowModifyAllowedFalseFieldsReadOnly);
        }
        Ok(by_open || by_new)
    }
}
