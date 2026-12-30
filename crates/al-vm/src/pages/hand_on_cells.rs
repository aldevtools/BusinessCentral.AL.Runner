//! The pages a hand-on of assumption `by-value-validate-hand-on` serves, one row per cell (corpus PR 2060 at c8127ce14,
//! record/filters/ByValueHandOnTableProcedure.al `A_Validate_TabPage_*` and ByValueHandOnView.al `A_Validate_Proc_PageAction_*`,
//! open). The action of the page validates a field of its Rec; the field's OnValidate
//! hands Rec on by value. A page is served when its page type, whether it has a SourceTableView,
//! the route it opened on and the one move the test made on it since are the row of one cell, every fact by equality
//! ([`CELLS`]). A page whose Rec is temporary has no row, and every other page keeps main's answer. The move is noted by `hand_on_route.rs`.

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
    RunModalWithRecord,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Kind {
    Card,
    List,
}

/// One cell: the facts of the page (the cell that has them is the comment of its row).
struct Cell {
    kind: Kind,
    view: bool,
    route: Route,
    after: HandOnMove,
    /// An action assigns before the Validate (`PageFacts::assign`).
    assign: bool,
    /// OnOpenPage holds the flag filter (`PageFacts::open_filter`).
    open_filter: bool,
    /// An action may reach the Validate through a local page procedure (`PageFacts::procedure`): the row has a `Pg_*_OneProcedure`
    /// and `_TwoProcedures` twin in ByValueHandOnPageProcedure.al (corpus PR 2060 at 7087546c0c, the line of the one-procedure test in the
    /// row's comment). A page that calls a procedure is served only on such a row.
    procedure: bool,
}

const fn cell(kind: Kind, view: bool, route: Route, after: HandOnMove) -> Cell {
    Cell {
        kind,
        view,
        route,
        after,
        assign: false,
        open_filter: false,
        procedure: false,
    }
}

impl Cell {
    /// The page of the cell has an action that assigns before the Validate.
    const fn assigns(mut self) -> Self {
        self.assign = true;
        self
    }

    /// The row has procedure twins (`Cell::procedure`).
    const fn procedure(mut self) -> Self {
        self.procedure = true;
        self
    }

    /// The page of the cell has the OnOpenPage filter.
    const fn open_filter(mut self) -> Self {
        self.open_filter = true;
        self
    }
}

use HandOnMove as M;
use Kind::{Card, List};
use Route::{OpenEdit, OpenNew, OpenView, RunModalWithRecord, TrappedRunWithRecord};

/// The cells. `view`: the page has a SourceTableView (`sorting(Name) where(Status = const(Open))`). The card opened by OpenNew
/// with a SourceTableView and its key typed (`_CardSourceTableView_OpenNewIdTyped` :492) is not here: BC counts the typed row,
/// the runtime does not.
///
/// Every cell's page also calls an observation codeunit around the Validate (`Reader.Record`, ByValueHandOnTableProcedure.al
/// :277-279 and the like), which no page of a user has and `hand_on_page_shape.rs` does not serve. The served shape stands for the
/// page of the cell without those calls: its declarations and its one Validate (`Rec.Validate(Rec.Code, 'X')` :278, :317, :357, :396,
/// ByValueHandOnEdgeCells.al :307, :357, ByValueHandOnView.al :6814-6932), the Own pages with `Rec.Mode := 1;` before it (ByValueHandOnView.al
/// :5910-5911, :5996-5997). The pages whose OnOpenPage calls `Helper.FillOwn` (the cells with a temporary Rec, ByValueHandOnView.al :3805,
/// :3868) have no row: that call is no cell statement, so a temporary Rec of a page keeps main.
const CELLS: &[Cell] = &[
    // A_Validate_TabPage_CardSourceTableView_OpenEdit :426; twin Pg_Tab_CardSourceTableView_OpenEdit :2476
    cell(Card, true, OpenEdit, M::None).procedure(),
    // A_Validate_TabPage_CardSourceTableView_OpenView :448; twin Pg_Tab_CardSourceTableView_OpenView :2524
    cell(Card, true, OpenView, M::None).procedure(),
    // A_Validate_TabPage_CardSourceTableView_OpenNew :470; twin Pg_Tab_CardSourceTableView_OpenNew :2572
    cell(Card, true, OpenNew, M::None).procedure(),
    // A_Validate_TabPage_Card_OpenEdit :515; twin Pg_Tab_Card_OpenEdit :2668
    cell(Card, false, OpenEdit, M::None).procedure(),
    // A_Validate_TabPage_Card_OpenNewIdTyped :559; twin Pg_Tab_Card_OpenNewIdTyped :2764
    cell(Card, false, OpenNew, M::KeyTyped).procedure(),
    // A_Validate_TabPage_CardSourceTableView_OpenEditGoToKey :582; twin Pg_Tab_CardSourceTableView_OpenEditGoToKey :2812
    cell(Card, true, OpenEdit, M::GoToKey).procedure(),
    // ByValueHandOnView.al A_Validate_Proc_PageAction_CardRunFiltered :2466 (page BVH Own Card :5969-6000: Mode := 1, Validate); twin Pg_Own_CardRunFiltered :3630
    cell(Card, false, TrappedRunWithRecord, M::None).assigns().procedure(),
    // A_Validate_TabPage_Card_RunModalFiltered :814; twin Pg_Tab_Card_RunModalFiltered :3293
    cell(Card, false, RunModalWithRecord, M::None).procedure(),
    // A_Validate_TabPage_ListSourceTableView_OpenEditGoToKeySecondRow :605; twin Pg_Tab_ListSourceTableView_OpenEditGoToKeySecondRow :2860
    cell(List, true, OpenEdit, M::GoToKey).procedure(),
    // A_Validate_TabPage_ListSourceTableView_OpenEditFirstRow :628; twin Pg_Tab_ListSourceTableView_OpenEditFirstRow :2908
    cell(List, true, OpenEdit, M::None).procedure(),
    // A_Validate_TabPage_ListSourceTableView_OpenViewGoToKeySecondRow :650; twin Pg_Tab_ListSourceTableView_OpenViewGoToKeySecondRow :2956
    cell(List, true, OpenView, M::GoToKey).procedure(),
    // A_Validate_TabPage_List_OpenEditGoToKeySecondRow :673; twin Pg_Tab_List_OpenEditGoToKeySecondRow :3004
    cell(List, false, OpenEdit, M::GoToKey).procedure(),
    // A_Validate_TabPage_List_OpenEditFirstRow :696; twin Pg_Tab_List_OpenEditFirstRow :3052
    cell(List, false, OpenEdit, M::None).procedure(),
    // A_Validate_TabPage_List_OpenEditNext :718; twin Pg_Tab_List_OpenEditNext :3100
    cell(List, false, OpenEdit, M::Next).procedure(),
    // A_Validate_TabPage_List_OpenEditLast :741; twin Pg_Tab_List_OpenEditLast :3148
    cell(List, false, OpenEdit, M::Last).procedure(),
    // A_Validate_TabPage_List_RunFilteredGoToKeyThirdRow :787; twin Pg_Tab_List_RunFilteredGoToKeyThirdRow :3244
    cell(List, false, TrappedRunWithRecord, M::GoToKey).procedure(),
    // A_Validate_TabPage_List_RunModalFilteredGoToKeyThirdRow :881; twin Pg_Tab_List_RunModalFilteredGoToKeyThirdRow :3443
    cell(List, false, RunModalWithRecord, M::GoToKey).procedure(),
    // ByValueHandOnView.al A_Validate_Proc_PageAction_ListFilteredInOnOpenPage :2445 (page BVH Own Flag List :5925-5966: Mode := 1, Validate,
    // OnOpenPage FilterGroup(2), SetRange(Flag, true), FilterGroup(0)); twin Pg_Own_ListFilteredInOnOpenPage :3586
    cell(List, false, OpenView, M::GoToKey)
        .assigns()
        .open_filter()
        .procedure(),
    // ByValueHandOnEdgeCells.al A_Validate_EdgeListMove_TrappedRunFilteredGoToKeyMissing :1014 (page BVH Edge List :329-378, the Validate at :357), _TrappedRunUnfilteredGoToKeyMissing :1046 and
    // _TrappedRunFilteredGoToKeyOutsideFilter :1077; no procedure twin
    cell(List, false, TrappedRunWithRecord, M::GoToKeyMissed),
    // ByValueHandOnEdgeCells.al A_Validate_EdgeListMove_OpenEditGoToKeyMissing :1109; no procedure twin
    cell(List, false, OpenEdit, M::GoToKeyMissed),
];

impl PageState {
    /// How this page opened, when it opened on a route a cell has and is still as it opened (`still_as_opened`).
    fn hand_on_route(&self) -> Option<Route> {
        if !self.still_as_opened() {
            return None;
        }
        [
            (self.test_open_edit(), OpenEdit),
            (self.test_open_view(), OpenView),
            (self.opened_new_by_test() && !self.modal && self.host.is_none(), OpenNew),
            (self.trapped_static_run_with_record(), TrappedRunWithRecord),
            (self.static_run_modal_with_record(), RunModalWithRecord),
        ]
        .into_iter()
        .find_map(|(on, route)| on.then_some(route))
    }
}

impl Session {
    /// Whether the page `s`, whose Rec is temporary or not as `temporary` says, is one of [`CELLS`]: a temporary Rec never is.
    pub(crate) fn page_has_hand_on_cell(&self, s: &PageState, temporary: bool) -> bool {
        self.page_is_one_of(s, temporary, CELLS)
    }

    fn page_is_one_of(&self, s: &PageState, temporary: bool, cells: &[Cell]) -> bool {
        let facts = &self.engine.object_facts[s.object as usize];
        // A temporary Rec of a page has no row: the cell pages that have one fill it with `Helper.FillOwn`, no cell statement.
        if temporary {
            return false;
        }
        let kind = match facts.page_type {
            Some(PageType::Card) => Card,
            Some(PageType::List) => List,
            _ => return false,
        };
        let Some(page) = self.page_cell_facts(s.object as usize) else {
            return false;
        };
        // A second Invoke on the page instance: no page cell has it (the codeunit cells :2600-2946 measure two Validates).
        if s.hand_on_invokes > 1 {
            return false;
        }
        let Some(route) = s.hand_on_route() else {
            return false;
        };
        cells.iter().any(|c| {
            c.kind == kind
                && c.view == facts.has_source_table_view
                && c.route == route
                && c.after == s.hand_on_move
                && c.assign == page.assign
                && c.open_filter == page.open_filter
                // A page without a procedure is a direct cell of any row; a page with one needs a row with a twin.
                && (c.procedure || !page.procedure)
        })
    }
}
