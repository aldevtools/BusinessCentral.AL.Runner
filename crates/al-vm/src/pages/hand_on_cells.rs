//! The pages a hand-on of assumption `by-value-validate-hand-on` serves, one row per cell (corpus PR 2060 at c8127ce14,
//! record/filters/ByValueHandOnTableProcedure.al `A_Validate_TabPage_*` and ByValueHandOnView.al `A_Validate_Proc_PageAction_*`,
//! `A_Validate_Proc_TempPageAction_*`, open). The action of the page validates a field of its Rec; the field's OnValidate
//! hands Rec on by value. A page is served when its page type, whether its Rec is temporary, whether it has a SourceTableView,
//! the route it opened on and the one move the test made on it since are the row of one cell, every fact by equality
//! ([`CELLS`]). Every other page keeps main's answer. The move is noted by `hand_on_route.rs`.

use super::PageState;
use crate::Session;
use al_ir::PageType;

/// What the test did to the page since it opened, apart from reading a field, invoking an action and closing: the cells have
/// at most one of these.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum HandOnMove {
    #[default]
    None,
    /// A GoToKey that returned true on a stored row.
    GoToKey,
    /// A GoToKey that returned false: the page stays on the row it held.
    GoToKeyMissed,
    Next,
    Last,
    First,
    /// The first field of the primary key of a card the test's OpenNew opened, typed once with a new key.
    KeyTyped,
    /// Any other call, or a second move: no cell has it.
    Off,
}

/// How the page opened.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Route {
    OpenEdit,
    OpenView,
    OpenNew,
    TrappedRunWithRecord,
    TrappedRunWithoutRecord,
    RunModalWithRecord,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Kind {
    Card,
    List,
    Worksheet,
}

/// One cell: the facts of the page (the cell that has them is the comment of its row).
struct Cell {
    kind: Kind,
    temporary: bool,
    view: bool,
    route: Route,
    after: HandOnMove,
}

const fn cell(kind: Kind, temporary: bool, view: bool, route: Route, after: HandOnMove) -> Cell {
    Cell {
        kind,
        temporary,
        view,
        route,
        after,
    }
}

use HandOnMove as M;
use Kind::{Card, List, Worksheet};
use Route::{OpenEdit, OpenNew, OpenView, RunModalWithRecord, TrappedRunWithRecord, TrappedRunWithoutRecord};

/// The cells. `view`: the page has a SourceTableView (`sorting(Name) where(Status = const(Open))`). The card opened by OpenNew
/// with a SourceTableView and its key typed (`_CardSourceTableView_OpenNewIdTyped` :492) is not here: BC counts the typed row,
/// the runtime does not.
const CELLS: &[Cell] = &[
    // A_Validate_TabPage_CardSourceTableView_OpenEdit :426
    cell(Card, false, true, OpenEdit, M::None),
    // A_Validate_TabPage_CardSourceTableView_OpenView :448
    cell(Card, false, true, OpenView, M::None),
    // A_Validate_TabPage_CardSourceTableView_OpenNew :470
    cell(Card, false, true, OpenNew, M::None),
    // A_Validate_TabPage_Card_OpenEdit :515
    cell(Card, false, false, OpenEdit, M::None),
    // A_Validate_TabPage_Card_OpenNewIdTyped :559
    cell(Card, false, false, OpenNew, M::KeyTyped),
    // A_Validate_TabPage_CardSourceTableView_OpenEditGoToKey :582
    cell(Card, false, true, OpenEdit, M::GoToKey),
    // ByValueHandOnView.al A_Validate_Proc_PageAction_CardRunFiltered :2466
    cell(Card, false, false, TrappedRunWithRecord, M::None),
    // A_Validate_TabPage_Card_RunModalFiltered :814
    cell(Card, false, false, RunModalWithRecord, M::None),
    // A_Validate_TabPage_ListSourceTableView_OpenEditGoToKeySecondRow :605
    cell(List, false, true, OpenEdit, M::GoToKey),
    // A_Validate_TabPage_ListSourceTableView_OpenEditFirstRow :628
    cell(List, false, true, OpenEdit, M::None),
    // A_Validate_TabPage_ListSourceTableView_OpenViewGoToKeySecondRow :650
    cell(List, false, true, OpenView, M::GoToKey),
    // A_Validate_TabPage_List_OpenEditGoToKeySecondRow :673
    cell(List, false, false, OpenEdit, M::GoToKey),
    // A_Validate_TabPage_List_OpenEditFirstRow :696
    cell(List, false, false, OpenEdit, M::None),
    // A_Validate_TabPage_List_OpenEditNext :718
    cell(List, false, false, OpenEdit, M::Next),
    // A_Validate_TabPage_List_OpenEditLast :741
    cell(List, false, false, OpenEdit, M::Last),
    // A_Validate_TabPage_List_RunFilteredGoToKeyThirdRow :787
    cell(List, false, false, TrappedRunWithRecord, M::GoToKey),
    // A_Validate_TabPage_List_RunModalFilteredGoToKeyThirdRow :881
    cell(List, false, false, RunModalWithRecord, M::GoToKey),
    // ByValueHandOnView.al A_Validate_Proc_PageAction_ListFilteredInOnOpenPage :2445
    cell(List, false, false, OpenView, M::GoToKey),
    // ByValueHandOnEdgeCells.al A_Validate_EdgeListMove_TrappedRunFilteredGoToKeyMissing :1014, _TrappedRunUnfilteredGoToKeyMissing :1046 and
    // _TrappedRunFilteredGoToKeyOutsideFilter :1077
    cell(List, false, false, TrappedRunWithRecord, M::GoToKeyMissed),
    // ByValueHandOnEdgeCells.al A_Validate_EdgeListMove_OpenEditGoToKeyMissing :1109
    cell(List, false, false, OpenEdit, M::GoToKeyMissed),
    // ByValueHandOnView.al A_Validate_Proc_TempPageAction_ListGroup0Filter :3805
    cell(List, true, false, OpenView, M::GoToKey),
    // ByValueHandOnView.al A_Validate_Proc_TempPageAction_CardGroup0Filter :3868
    cell(Card, true, false, TrappedRunWithoutRecord, M::None),
];

impl PageState {
    /// How this page opened, when it opened on a route a cell has and is still as it opened (`still_as_opened`).
    fn hand_on_route(&self) -> Option<Route> {
        if !self.still_as_opened() {
            return None;
        }
        let trapped_without_record =
            self.caught_by_trap && self.trapped_run == Some(super::page_run_close::PageRunCall::StaticWithoutRecord);
        [
            (self.test_open_edit(), OpenEdit),
            (self.test_open_view(), OpenView),
            (self.opened_new_by_test() && !self.modal && self.host.is_none(), OpenNew),
            (self.trapped_static_run_with_record(), TrappedRunWithRecord),
            (trapped_without_record, TrappedRunWithoutRecord),
            (self.static_run_modal_with_record(), RunModalWithRecord),
        ]
        .into_iter()
        .find_map(|(on, route)| on.then_some(route))
    }
}

/// The pages whose Rec a by-value parameter keeps the source of (`Session::row_source_carried`): the Rec passed as `Helper.Pass(Rec)`
/// from the page's action, the parameter validated (corpus PR 2060 at c8127ce14, ByValueHandOnEdgeCells.al). Stored Rec, no
/// SourceTableView.
const BY_VALUE_CELLS: &[Cell] = &[
    // A_Validate_EdgeByValuePage_CardOpenEdit :940
    cell(Card, false, false, OpenEdit, M::None),
    // A_Validate_EdgeByValuePage_ListFirst :964
    cell(List, false, false, OpenEdit, M::First),
    // A_Validate_EdgeByValuePage_WorksheetOpenEdit :990
    cell(Worksheet, false, false, OpenEdit, M::None),
];

impl Session {
    /// Whether the page `s`, whose Rec is temporary or not as `temporary` says, is one of [`CELLS`].
    pub(crate) fn page_has_hand_on_cell(&self, s: &PageState, temporary: bool) -> bool {
        self.page_is_one_of(s, temporary, CELLS)
    }

    /// Whether the page `s` is one of [`BY_VALUE_CELLS`]: a by-value copy of its stored Rec keeps the source of its row.
    pub(crate) fn page_has_by_value_cell(&self, s: &PageState, temporary: bool) -> bool {
        self.page_is_one_of(s, temporary, BY_VALUE_CELLS)
    }

    /// Whether the page `s` declares what the pages of the cells declare and nothing else (corpus PR 2060 at c8127ce14,
    /// ByValueHandOnTableProcedure.al :249-406, ByValueHandOnEdgeCells.al :290-700, ByValueHandOnView.al :5908-6929): the
    /// page properties PageType, ApplicationArea, UsageCategory, SourceTable, SourceTableTemporary, SourceTableView and
    /// DelayedInsert, the page trigger OnOpenPage, the control trigger OnAction, and no page extension. A page with a
    /// control OnValidate, an OnAfterGetRecord that changes Rec, `Editable = false` or another property, trigger or extension
    /// has no cell: it keeps main's answer.
    fn page_declares_only_cell_parts(&self, s: &PageState) -> bool {
        const PROPERTIES: [&str; 7] = [
            "pagetype",
            "applicationarea",
            "usagecategory",
            "sourcetable",
            "sourcetabletemporary",
            "sourcetableview",
            "delayedinsert",
        ];
        let object = &self.engine.program.objects[s.object as usize];
        let Some(page) = object.page.as_ref() else {
            return false;
        };
        object
            .properties
            .iter()
            .all(|(k, _)| PROPERTIES.iter().any(|p| k.eq_ignore_ascii_case(p)))
            && page.triggers.iter().all(|(n, _)| n == "onopenpage")
            && page.extensions.is_empty()
            && page.ext_triggers.is_empty()
            && page
                .controls
                .iter()
                .all(|c| c.ext_triggers.is_empty() && c.triggers.iter().all(|(n, _)| n == "onaction"))
    }

    fn page_is_one_of(&self, s: &PageState, temporary: bool, cells: &[Cell]) -> bool {
        let facts = &self.engine.object_facts[s.object as usize];
        let kind = match facts.page_type {
            Some(PageType::Card) => Card,
            Some(PageType::List) => List,
            Some(PageType::Worksheet) => Worksheet,
            _ => return false,
        };
        if !self.page_declares_only_cell_parts(s) {
            return false;
        }
        let Some(route) = s.hand_on_route() else {
            return false;
        };
        cells.iter().any(|c| {
            c.kind == kind
                && c.temporary == temporary
                && c.view == facts.has_source_table_view
                && c.route == route
                && c.after == s.hand_on_move
        })
    }
}
