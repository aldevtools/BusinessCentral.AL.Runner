//! The reads of a move onto a row the client holds (`read_client_row`), and which held row or blank line a move goes to on a
//! page that serves its rows from OnFindRecord (`held_step`, the one table; entry points `held_move_before_save` and
//! `held_move_after_save`, asked by `page_move`; `held_view_page` is its allowlist, also of the landing of a test filter).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

use crate::pages::pinned_shape::TestCall;
use crate::pages::sourceless_host_filter::ProbeCalls;
use crate::pages::state::row_block::BlankLines;

/// The refusal of a move that meets a held row the table no longer has, where what BC does is not served.
fn gone_held_row<T>() -> Result<T, Signal> {
    unsupported("a move onto a row the client holds that the table no longer has (not pinned)")
}

/// The row trigger sets the held-row moves are measured on: OnFindRecord, OnNextRecord, OnAfterGetRecord, OnAfterGetCurrRecord.
const HELD_TRIGGER_SETS: [[bool; 4]; 5] = [
    [true, false, false, false],
    [true, true, false, false],
    [true, false, true, true],
    [true, true, true, true],
    [false, false, true, true],
];

/// Which blank line the cursor is on: the one `New()` started below a row that is not the last, or one below all rows.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum BlankAt {
    Mid,
    End,
}

/// Where the cursor stands in the rows a page holds.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum HeldAt {
    Row(usize),
    Blank(BlankAt),
    /// The view holds no row.
    NoRow,
}

/// A page that holds the `rows` rows of its whole view, and the blank lines its moves made since the load.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
struct HeldState {
    rows: usize,
    at: HeldAt,
    /// The row the line of `New()` stands below, when that is not the last row.
    mid: Option<usize>,
    /// The blank lines made below all rows (`RowBlock::blank_lines`).
    at_end: u8,
    /// Whether the page has a blank line below its rows.
    has_blank: bool,
    part: bool,
    /// Whether the test filter names one value (`one_value_filter`): the blank line then has the key of the row.
    one_value: bool,
}

/// What a move does on the rows a page holds: it runs the blank line `run_blank` times, then reads the held row `read`. A move
/// that does neither runs nothing and saves nothing.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
struct HeldStep {
    run_blank: u8,
    read: Option<usize>,
    reads: RowReads,
    lands: HeldAt,
    at_end: u8,
    answer: bool,
}

/// How often a move onto a held row runs OnAfterGetRecord on it: before OnFindRecord('=') and after it.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum RowReads {
    /// After it only.
    Once,
    /// Once before it and once after it.
    Twice,
    /// Once before it and twice after it.
    ThreeTimes,
}

/// The one table of the moves on held rows (assumption `page-moves-in-held-rows`). The page is never asked for a row. `None`: not
/// measured.
fn held_step(how: PageMethod, s: &HeldState) -> Option<HeldStep> {
    use BlankAt::{End, Mid};
    use HeldAt::{Blank, NoRow, Row};
    use PageMethod::{First, Last, Next, Previous};
    let stays = |answer| HeldStep {
        run_blank: 0,
        read: None,
        reads: if s.part && s.one_value && s.rows == 1 {
            RowReads::Once
        } else {
            RowReads::Twice
        },
        lands: s.at,
        at_end: s.at_end,
        answer,
    };
    let enter = |row| HeldStep {
        read: Some(row),
        lands: Row(row),
        ..stays(true)
    };
    let onto = |line, at_end| HeldStep {
        run_blank: 1,
        lands: Blank(line),
        at_end,
        ..stays(true)
    };
    let last = s.rows.saturating_sub(1);
    Some(match (how, s.at) {
        (First | Next, NoRow) => stays(false),
        (Last, NoRow) => HeldStep {
            run_blank: if s.has_blank { 2 } else { 0 },
            ..stays(false)
        },
        (First, Row(0)) => stays(true),
        (First, _) => enter(0),
        (Last, Row(i)) if !s.has_blank && i == last => stays(true),
        (Last, _) if !s.has_blank => enter(last),
        (Last, _) => {
            let lines = s.at_end.saturating_add(1);
            HeldStep {
                run_blank: lines,
                at_end: lines,
                ..enter(last)
            }
        }
        (Next, Blank(_)) => stays(false),
        (Next, Row(i)) if s.mid == Some(i) => onto(Mid, s.at_end),
        (Next, Row(i)) if i < last => enter(i + 1),
        (Next, Row(_)) if !s.has_blank => stays(false),
        (Next, Row(_)) => onto(End, s.at_end.max(1)),
        (Previous, Blank(Mid)) => enter(s.mid?),
        (Previous, Blank(End)) => enter(last),
        (Previous, Row(0)) => stays(false),
        (Previous, Row(i)) if s.mid == Some(i - 1) => onto(Mid, s.at_end),
        (Previous, Row(i)) => enter(i - 1),
        _ => return None,
    })
}

/// The page facts the pins of `pinned_step` have.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum PinnedPage {
    /// A List with OnAfterGetRecord and OnAfterGetCurrRecord, opened with OpenEdit.
    ListEdit,
    /// The same List opened with OpenView.
    ListView,
    /// A List with OnFindRecord and OnNextRecord too, opened with OpenView.
    FindListView,
    /// A ListPart with the two row triggers on a host opened with OpenView.
    PartView,
    /// A stored Worksheet with the two row triggers and no blank line, opened with OpenView.
    WorksheetView,
    /// A Worksheet over a temporary source with the two row triggers, opened with OpenView.
    TempWorksheetView,
}

/// Where a row stands in the rows held.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum RowAt {
    Only,
    First,
    Middle,
    Last,
}

/// Whether the pinned corpus has the move `how` from this state on this page: main serves it, with no assumption. Each row
/// names the test that makes the move, on a page that made no blank line since its load.
fn pinned_step(page: PinnedPage, how: PageMethod, s: &HeldState) -> bool {
    use PageMethod::{First, Last, Next, Previous};
    use PinnedPage::*;
    let at = match s.at {
        HeldAt::Row(_) if s.rows == 1 => RowAt::Only,
        HeldAt::Row(0) => RowAt::First,
        HeldAt::Row(i) if i + 1 == s.rows => RowAt::Last,
        HeldAt::Row(_) => RowAt::Middle,
        _ => return false,
    };
    if s.mid.is_some() || s.at_end != 0 {
        return false;
    }
    matches!(
        (page, how, at),
        // pages/row-page-variable/QiRowPageVar.al:279 QI_RV_List_NewRow, pages/currpage/ListValidateFilterRefresh.al:1105
        // ListBoth_SetRangeKeepsRowUpdateFalse; testpage/ListRowsActionEdit.al:238 EditRow2ThenAction_Ping5Rows_ReadsLogged.
        (ListEdit, Last | Next, RowAt::First)
            // pages/list-key-navigation/SgListKeyMovesTests.al:149 SG_Pk_FourRows_Moves, :187 SG_Pk_OneRow_Open; pages/
            // row-page-variable/QiRowPageVar.al:208 QI_RV_List_Navigation; pages/W1Update.al:780; pages/list-order/
            // AiListOrderTests.al:667 Next_TwoRows_PlainCurr; pages/actions/ActionFilterEmptyView.al:226; pages/
            // PnF05ActionReads.al:296 Action_List_LaterRow; testpage/ListRowsOpenAG.al:401 OpenView_Both5Rows_ReadsAtOpen.
            | (ListView, First, _)
            | (ListView, Last, RowAt::First | RowAt::Middle)
            | (ListView, Next, RowAt::First | RowAt::Middle | RowAt::Last)
            | (ListView, Previous, RowAt::Last)
            // testpage/PnF06FindListMoves.al:274 FindList_Ascending_3Rows, :421 PW_FindList_Ascending_19Rows; pages/extensions/
            // PCCurrRecordReads.al:377 FindList_OnFindRecordAndOnNextRecord; pages/currpage/UpdateOnFindRecord.al:250.
            | (FindListView, First, RowAt::Middle)
            | (FindListView, Last, RowAt::First | RowAt::Middle)
            | (FindListView, Next, RowAt::First)
            | (FindListView, Previous, RowAt::Last)
            // pages/row-page-variable/QiRowPageVar.al:297 QI_RV_Part_Navigation.
            | (PartView, First | Next, RowAt::First)
            | (PartView, Last, RowAt::Middle)
            | (PartView, Previous, RowAt::Last)
            // pages/onopenpage-moves-rec/SyKeyMoves.al:245 Id_FilterMoves.
            | (WorksheetView, First, RowAt::Middle)
            | (WorksheetView, Last | Next, RowAt::First)
            | (WorksheetView, Previous, RowAt::Last)
            // pages/onopenpage-moves-rec/QrMovedTests.al:2896 QR_TempWs_OpenView_RangeFindFirst.
            | (TempWorksheetView, First | Next, RowAt::First)
            | (TempWorksheetView, Previous, RowAt::Middle)
    )
}

impl Session {
    /// The page of `pinned_step` that `st` is, read from the same facts as the trace of the pinned tests: page type, open
    /// mode, source and the declared triggers.
    fn pinned_page(&self, st: &St, s: &HeldState) -> Option<PinnedPage> {
        let [find, next, get, curr] = [
            "onfindrecord",
            "onnextrecord",
            "onaftergetrecord",
            "onaftergetcurrrecord",
        ]
        .map(|t| self.declares(st, t));
        if !(get && curr) || find != next {
            return None;
        }
        let page = st.borrow();
        let kind = self.engine.object_facts[page.object as usize].page_type.clone();
        let temporary = self.page_rec(st).borrow().temporary;
        let listpart = kind == Some(ir::PageType::Other("listpart".into()));
        Some(match (kind, page.mode, temporary, find, s.has_blank, s.part) {
            (Some(ir::PageType::List), PageMode::Edit, false, false, true, false) => PinnedPage::ListEdit,
            (Some(ir::PageType::List), PageMode::View, false, false, false, false) => PinnedPage::ListView,
            (Some(ir::PageType::List), PageMode::View, false, true, false, false) => PinnedPage::FindListView,
            (_, PageMode::View, false, false, false, true) if listpart => PinnedPage::PartView,
            (Some(ir::PageType::Worksheet), PageMode::View, false, false, false, false) => PinnedPage::WorksheetView,
            (Some(ir::PageType::Worksheet), PageMode::View, true, false, true, false) => PinnedPage::TempWorksheetView,
            _ => return None,
        })
    }

    /// Whether the test call that runs now, on the page or on another page of its tree, is one the walks have (assumption
    /// `page-moves-in-held-rows`), or the open itself, which forgets the call (`PageState::forget_pinned_scenario`). Every other
    /// call (GoToKey, GoToRecord, a field search, an action, ...) is not measured.
    pub(super) fn walked_call(st: &St) -> bool {
        use PageMethod as M;
        let (root, _) = Self::tree_root(st);
        let root = root.borrow();
        match root.probe_call {
            None => root.probe_calls == ProbeCalls::Start,
            Some((_, call)) => {
                Self::plain_read(call)
                    || matches!(
                        call,
                        TestCall::Page(M::First | M::Last | M::Next | M::Previous | M::New | M::Filter)
                            | TestCall::Write(_)
                            | TestCall::Other(M::SetFilter)
                    )
            }
        }
    }

    /// A call that reads a control or the page and changes no move after it: the walks read `Value()` after every move, and
    /// with these reads between the moves every step is the same (assumption `page-moves-in-held-rows`: a List and a part of
    /// a Card, OpenEdit and OpenView, First, Next past the end, Last, Previous).
    fn plain_read(call: TestCall) -> bool {
        use PageMethod as M;
        matches!(
            call,
            TestCall::Read
                | TestCall::Other(M::AssertEquals | M::AsInteger | M::Editable | M::Visible | M::Enabled | M::Caption)
                | TestCall::Page(M::Editable)
        )
    }

    /// Whether the held-row moves and the landing of a test filter are measured on `st` for the call that runs now: no refused
    /// entry is pending.
    pub(super) fn held_view_page(&self, st: &St) -> bool {
        let settled = {
            let s = st.borrow();
            s.errors.is_empty() && s.trigger_errors.is_empty()
        };
        settled && Self::walked_call(st) && self.held_page_shape(st) && self.filters_are_the_tests(st)
    }

    /// Whether every filter of the source of `st` but the link of a part is one the test's `TestFilter.SetFilter` set
    /// (a group 0 filter,
    /// `PageState::test_typed_filter`). A filter the page's AL set, in any filter group, is not measured.
    fn filters_are_the_tests(&self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let rec = rec.borrow();
        let s = st.borrow();
        (rec.filters.iter())
            .filter(|f| f.group != super::parts::LINK_GROUP)
            .all(|f| f.group == 0 && s.test_typed_filter(&rec, f.field).is_some())
    }

    /// The pages the held-row moves and the landing of a test filter are measured on: a Worksheet or List of its own, or the only
    /// part of a Card or Document, a ListPart linked by fields without a Provider; opened by the test with OpenEdit or OpenView;
    /// one of the row trigger sets of `HELD_TRIGGER_SETS` and no OnNewRecord, OnInsertRecord or OnDeleteRecord; no page
    /// extension, no subscriber, no SourceTableView, no tree; the primary key, ascending. A stored source without OnOpenPage;
    /// an OnFindRecord of `held_finds_are_plain`.
    pub(super) fn held_page_shape(&self, st: &St) -> bool {
        if !matches!(
            Self::part_host_opened(st),
            Some((true, PageMode::Edit | PageMode::View, false, false))
        ) || !self.is_list(st)
            || !self.has_source(st)
        {
            return false;
        }
        let triggers = [
            "onfindrecord",
            "onnextrecord",
            "onaftergetrecord",
            "onaftergetcurrrecord",
        ]
        .map(|t| self.declares(st, t));
        let (in_order, temporary) = {
            let rec = self.page_rec(st);
            let r = rec.borrow();
            (r.key == 0 && r.ascending, r.temporary)
        };
        let facts = |p: &St| &self.engine.object_facts[p.borrow().object as usize];
        let kind = |p: &St| facts(p).page_type.clone();
        let host = st.borrow().host.clone();
        let place = match host {
            None => {
                matches!(kind(st), Some(ir::PageType::Worksheet | ir::PageType::List)) && st.borrow().parts.is_empty()
            }
            Some((host, control)) => host.upgrade().is_some_and(|host| {
                let engine = self.engine();
                let linked = page_of(&engine, &host).controls[control]
                    .part_link
                    .as_ref()
                    .is_some_and(|l| {
                        l.provider.is_none()
                            && l.view.is_none()
                            && !l.entries.is_empty()
                            && l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..)))
                    });
                linked
                    && host.borrow().host.is_none()
                    && host.borrow().parts.len() == 1
                    && matches!(kind(&host), Some(ir::PageType::Card | ir::PageType::Document))
                    && kind(st) == Some(ir::PageType::Other("listpart".into()))
                    && self.unextended_unsubscribed(&host)
                    && page_of(&engine, &host).triggers.is_empty()
            }),
        };
        place
            && in_order
            && HELD_TRIGGER_SETS.contains(&triggers)
            && !["onnewrecord", "oninsertrecord", "ondeleterecord"]
                .iter()
                .any(|t| self.declares(st, t))
            && (triggers == [true; 4] || !self.declares(st, "onmodifyrecord"))
            && (temporary || !self.declares(st, "onopenpage"))
            && !facts(st).has_source_table_view
            && self.unextended_unsubscribed(st)
            && self.tree_indentation(st).is_none()
            && (!triggers[0] || self.held_finds_are_plain(st))
    }

    /// Whether OnFindRecord of `st` answers what `Rec.Find(Which)` gives for every Which that a served step asks: `-` when a test
    /// filter lands, and `=` when a row with a row trigger becomes current. The read of a part after a host move takes the
    /// answer to `=><` as it comes, as every other read after a host move does.
    fn held_finds_are_plain(&self, st: &St) -> bool {
        self.onfindrecord_is_a_plain_find(st, "-")
            && (!self.declares(st, "onaftergetcurrrecord") || self.onfindrecord_is_a_plain_find(st, "="))
    }

    /// Notes a call of the test on `st`: the blank lines of `st` and of its parts stay known only while every call is one the
    /// walks have. A value typed on a line of `New()`, a refused entry, a call no walk has, and a host move that leaves a changed,
    /// filtered or blank line of the part end that. A block of a load or more ends it on a page of its own; on a part one that is not the whole view is not counted until the host moves (`BlankLines::over_a_load`, the `_H20f` and `_H40f` walks).
    pub(super) fn note_held_call(&self, st: &St, call: TestCall) {
        use PageMethod as M;
        let walked = Self::walked_call(st);
        let mut s = st.borrow_mut();
        let typed_line = matches!(call, TestCall::Write(_)) && s.cursor == Cursor::NewLine;
        let refused = !s.errors.is_empty() || !s.trigger_errors.is_empty();
        let on_part = s.host.is_some();
        let over_a_load = s.window.holds_a_load() && !(on_part && s.window.holds_the_view());
        if !walked || typed_line || refused || over_a_load && !on_part {
            s.window.blank_lines = None;
        }
        if let (true, Some(lines)) = (over_a_load, s.window.blank_lines.as_mut()) {
            lines.over_a_load = true;
        }
        if Self::plain_read(call) {
            return;
        }
        let host_moves = matches!(call, TestCall::Page(M::First | M::Next | M::Previous));
        for (_, part) in &s.parts {
            let linked_only = self.has_source(part) && self.linked_only(part);
            let mut part = part.borrow_mut();
            let on_line = part.cursor == Cursor::NewLine && !part.window.is_empty();
            if !host_moves || !linked_only || part.dirty || on_line {
                part.window.blank_lines = None;
            }
        }
    }

    /// Whether the source of `st` has, besides the link of a part, one filter, of one value.
    fn one_value_filter(&self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let rec = rec.borrow();
        let mut own = rec.filters.iter().filter(|f| f.group != super::parts::LINK_GROUP);
        own.next()
            .is_some_and(|f| crate::platform::mat::single_value_of(&f.expr).is_some())
            && own.next().is_none()
    }

    /// Whether no filter but the link of a part is on the source of `st`.
    fn linked_only(&self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let rec = rec.borrow();
        rec.filters.iter().all(|f| f.group == super::parts::LINK_GROUP)
    }

    /// A load of the rows of `st`: the open and a move of its host start the blank lines again, a test filter where
    /// `held_filter_lands` says so.
    pub(super) fn note_held_load(&self, st: &St) {
        use PageMethod as M;
        let (root, on_part) = Self::tree_root(st);
        let call = root.borrow().probe_call;
        let known = st.borrow().window.blank_lines.is_some();
        let lines = match call {
            None => self.held_view_page(st).then(BlankLines::default),
            Some((false, TestCall::Page(M::First | M::Next | M::Previous))) if on_part.is_some() && known => {
                Some(BlankLines::default())
            }
            Some((_, TestCall::Other(M::SetFilter))) => return,
            _ => None,
        };
        st.borrow_mut().window.blank_lines = lines;
    }

    /// Whether a test filter lands on `st` as the walks have it: on the first row of a view that ends inside one load, or, for one
    /// filter value, on no row (not on a part opened with OpenView).
    pub(super) fn held_filter_lands(&mut self, st: &St) -> Result<bool, Signal> {
        let counted = |lines: &BlankLines| !lines.over_a_load;
        let mut lands = st.borrow().window.blank_lines.as_ref().is_some_and(counted) && self.held_view_page(st);
        if lands {
            let rec = self.page_rec(st);
            let rows = self.view_rows(&rec, load_size())?.len();
            let one_value = self.one_value_filter(st);
            let s = st.borrow();
            let empty_measured = one_value && (s.host.is_none() || s.mode == PageMode::Edit);
            lands = !fills_a_load(rows) && (rows > 0 || empty_measured);
        }
        st.borrow_mut().window.blank_lines = lands.then(BlankLines::default);
        Ok(lands && self.declares(st, "onfindrecord"))
    }

    /// The OnNextRecord(-1) of a find page without a row trigger after its rows are loaded: at the open and after a move of the
    /// host. The caller leaves it out after a landing from the start of the view (`landed_from_view_start`).
    /// `held_part_only`: only `held_part_of_one_row` asks for it, so OnNextRecord runs under
    /// `page-moves-in-held-rows`.
    pub(super) fn probe_back_after_load(&mut self, st: &St, held_part_only: bool) -> Result<(), Signal> {
        if held_part_only && self.declares(st, "onnextrecord") {
            assume(Assumption::PageMovesInHeldRows);
        }
        self.nav_next(st, -1)?;
        Ok(())
    }

    /// Whether the moves on `st` see its blank line as the walks have it (`held_blank_line`). A page opened for edit that allows no
    /// insert is not measured.
    pub(super) fn held_line_measured(&self, st: &St) -> bool {
        let s = st.borrow();
        match s.mode {
            PageMode::Edit => s.new_line,
            PageMode::View => !s.new_line || self.page_rec(st).borrow().temporary,
            _ => false,
        }
    }

    /// Whether an open page of `held_view_page` has a blank line below its rows: with OpenEdit, and a Worksheet with OpenView
    /// too. On a stored Worksheet opened with OpenView only the served moves and the filter landing see it: every other path
    /// keeps `PageState::new_line`, which is not set there.
    /// A Worksheet declared without the line has none (pages/onopenpage-moves-rec/SyKeyMoves.al:273 Id_FilterMoves, a
    /// Worksheet with `Editable = false`: `last` = `4:R4;R4;C4;`).
    pub(super) fn held_blank_line(&mut self, st: &St) -> Result<bool, Signal> {
        let worksheet_view = {
            let s = st.borrow();
            if s.new_line {
                return Ok(true);
            }
            s.window.blank_lines.is_some()
                && s.mode == PageMode::View
                && self.engine.object_facts[s.object as usize].page_type == Some(ir::PageType::Worksheet)
        };
        Ok(worksheet_view && self.declares_new_line(st)?)
    }

    /// A move of the test client; the blank lines it made are kept, whoever served it.
    pub(super) fn test_move(&mut self, st: &St, how: PageMethod) -> Result<Value, Signal> {
        let step = self.held_state(st)?.and_then(|s| held_step(how, &s));
        let answer = self.page_move(st, how)?;
        let mut s = st.borrow_mut();
        match (step, s.window.blank_lines.as_mut()) {
            (Some(step), Some(lines)) if matches!(answer, Value::Boolean(a) if a == step.answer) => {
                lines.at_end = step.at_end;
                lines.on_new_line = step.lands == HeldAt::Blank(BlankAt::Mid);
            }
            (None, Some(lines)) if lines.over_a_load => {}
            _ => s.window.blank_lines = None,
        }
        drop(s);
        Ok(answer)
    }

    /// `New()` of the test client: a line below the row it leaves. A second one while the first stands is not measured.
    pub(super) fn test_new(&mut self, st: &St) -> Result<Value, Signal> {
        let state = self.held_state(st)?.filter(|_| st.borrow().mode == PageMode::Edit);
        let answer = self.new_action(st)?;
        let mut s = st.borrow_mut();
        let mut lines = s.window.blank_lines.take();
        match (state.map(|s| (s.at, s.mid, s.rows)), lines.as_mut()) {
            (Some((HeldAt::Row(i), None, rows)), Some(l)) if i + 1 < rows => {
                l.below = Some(s.window[i].key.clone());
                l.on_new_line = true;
            }
            (Some((HeldAt::Row(_), None, _)), Some(l)) => l.at_end = l.at_end.saturating_add(1),
            (Some((HeldAt::Blank(_), ..)), Some(_)) => {}
            _ => lines = None,
        }
        s.window.blank_lines = lines;
        drop(s);
        Ok(answer)
    }

    /// The state of a page whose rows held are the rows of its view now (`RowBlock::holds_the_view`); `None` when they are not (code
    /// stored or deleted a row since the load: not measured), or when a call no walk has came before.
    fn held_state(&mut self, st: &St) -> Result<Option<HeldState>, Signal> {
        let (lines, cursor, draft, dirty, whole, part) = {
            let s = st.borrow();
            let whole = !s.stale && (s.window.is_empty() || s.window.holds_the_view());
            (
                s.window.blank_lines.clone(),
                s.cursor,
                s.draft,
                s.dirty,
                whole,
                s.host.is_some(),
            )
        };
        let Some(lines) = lines.filter(|l| whole && !l.over_a_load) else {
            return Ok(None);
        };
        if !self.held_view_page(st) || !self.held_line_measured(st) {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let held_rows = st.borrow().window.len();
        let view: Vec<_> = (self.view_rows(&rec, held_rows + 1)?.iter())
            .map(|r| table.primary_key(r))
            .collect();
        let current = self.row_key(&rec)?;
        let one_value = self.one_value_filter(st);
        let s = st.borrow();
        let held = view.len() == held_rows && view.iter().zip(s.window.iter()).all(|(k, w)| Self::same_key(k, &w.key));
        if !held {
            return Ok(None);
        }
        let row = |key: &[Value]| view.iter().position(|k| Self::same_key(k, key));
        let mid = lines.below.as_deref().and_then(row);
        let at = match cursor {
            Cursor::Row if view.is_empty() => None,
            _ if view.is_empty() => (!dirty).then_some(HeldAt::NoRow),
            Cursor::Row if !draft => row(&current).map(HeldAt::Row),
            Cursor::NewLine if dirty => None,
            Cursor::NewLine if lines.on_new_line => mid.map(|_| HeldAt::Blank(BlankAt::Mid)),
            Cursor::NewLine if lines.at_end > 0 => Some(HeldAt::Blank(BlankAt::End)),
            _ => None,
        };
        drop(s);
        let has_blank = self.held_blank_line(st)?;
        Ok(at.map(|at| HeldState {
            rows: view.len(),
            at,
            mid,
            at_end: lines.at_end,
            has_blank,
            part,
            one_value,
        }))
    }

    /// Whether `how` is a Last from a row of a part that runs more than one blank line (`held_step`): the first Last of a load
    /// (`part_last_first`) runs one.
    pub(super) fn held_later_last(&mut self, st: &St, how: PageMethod) -> Result<bool, Signal> {
        if how != PageMethod::Last || st.borrow().host.is_none() {
            return Ok(false);
        }
        Ok((self.held_state(st)?)
            .filter(|s| matches!(s.at, HeldAt::Row(_)))
            .and_then(|s| held_step(how, &s))
            .is_some_and(|step| step.run_blank > 1))
    }

    /// `how` where it leaves no row, so it saves nothing. `None`: the move goes on.
    pub(super) fn held_move_before_save(&mut self, st: &St, how: PageMethod) -> Result<Option<bool>, Signal> {
        self.run_held_step(st, how, false)
    }

    /// `how` from a held row, after the row it leaves was saved. `None`: the step is not measured.
    pub(super) fn held_move_after_save(&mut self, st: &St, how: PageMethod) -> Result<Option<bool>, Signal> {
        self.run_held_step(st, how, true)
    }

    fn run_held_step(&mut self, st: &St, how: PageMethod, saved: bool) -> Result<Option<bool>, Signal> {
        let Some(state) = self.held_state(st)? else {
            return Ok(None);
        };
        let Some(step) = held_step(how, &state) else {
            return Ok(None);
        };
        // What the pinned corpus has is main's, with no assumption.
        if self
            .pinned_page(st, &state)
            .is_some_and(|page| pinned_step(page, how, &state))
        {
            return Ok(None);
        }
        let leaves_row =
            matches!(state.at, HeldAt::Row(_)) && step.lands != state.at || step.run_blank > 0 && state.rows > 0;
        if leaves_row != saved && matches!(state.at, HeldAt::Row(_)) {
            return Ok(None);
        }
        assume(Assumption::PageMovesInHeldRows);
        if matches!(state.at, HeldAt::Blank(_)) && step.lands != state.at {
            st.borrow_mut().take_after_new();
        }
        for _ in 0..step.run_blank {
            self.land_on_new_line(st)?;
        }
        if let Some(row) = step.read {
            {
                let mut s = st.borrow_mut();
                s.draft = false;
                s.cursor = Cursor::Row;
            }
            self.read_client_row_in(st, row, step.reads)?;
        }
        if let (HeldAt::Blank(BlankAt::Mid), true, Some(row)) = (step.lands, step.run_blank > 0, state.mid) {
            // Back on the line below that row, as `New()` left it.
            let mut s = st.borrow_mut();
            let anchor = s.window[row].shown.clone();
            s.after_new = Some(anchor);
        }
        Ok(Some(step.answer))
    }

    /// Whether `st` is a page of `held_view_page` with OnFindRecord, with its blank line as the walks have it.
    pub(super) fn held_find_page(&self, st: &St) -> bool {
        self.declares(st, "onfindrecord") && self.held_line_measured(st) && self.held_view_page(st)
    }

    /// A part of `held_find_page` while the test moves its host with one of the moves the `_H` walks have.
    pub(super) fn held_find_part(&self, st: &St) -> bool {
        use PageMethod as M;
        let (root, on_part) = Self::tree_root(st);
        let host_moves = matches!(
            root.borrow().probe_call,
            Some((false, TestCall::Page(M::First | M::Next | M::Previous)))
        );
        on_part.is_some() && host_moves && self.held_find_page(st)
    }

    /// A part of `held_find_part` whose view is one row.
    pub(super) fn held_part_of_one_row(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        Ok(self.held_find_part(st) && self.view_rows(&rec, 2)?.len() == 1)
    }

    /// The number of rows of the view of `rec`, up to one load: the one length condition of the stamp and the reads of a part
    /// after a host move (assumption `page-moves-in-held-rows`). `None`: a longer view, which keeps main's answer (BC reads it
    /// in blocks, not served).
    fn held_part_rows(&mut self, rec: &Rec) -> Result<Option<usize>, Signal> {
        let rows = self.view_rows(rec, load_size() + 1)?.len();
        Ok((!exceeds_a_load(rows)).then_some(rows))
    }

    /// The host moves off a row whose part shows no row and no blank line: Rec is the blank record with the link value of the
    /// host's old row on it, and OnFindRecord(`=><`) starts there. So the way from a host row without lines back to one before it
    /// lands on the last line (assumption `page-moves-in-held-rows`, step `14 HFirst` of the `_View_H` walks). `sync_part` asks
    /// it before the link filters `fields` become `fresh`; the view they give has at most one load (`held_part_rows`).
    pub(super) fn held_part_leaves_empty_view(
        &mut self,
        st: &St,
        fields: &[usize],
        fresh: &[FieldFilter],
    ) -> Result<(), Signal> {
        let no_row = {
            let s = st.borrow();
            s.cursor == Cursor::None && s.window.is_empty()
        };
        if no_row && self.held_find_part(st) {
            let view = Rc::new(RefCell::new(self.page_rec(st).borrow().clone()));
            Self::set_link_filters(&mut view.borrow_mut(), fields, fresh.to_vec());
            if self.held_part_rows(&view)?.is_some() {
                assume(Assumption::PageMovesInHeldRows);
                self.stamp_from_filters(st, false)?;
            }
        }
        Ok(())
    }

    /// The read of a part that lands on the last row of its view (`landed`, the only row read down), as after a host move: it reads
    /// every row above, then the row it landed on again, and holds the whole view (assumption `page-moves-in-held-rows`, step
    /// `14 HFirst` of the `_H` walks, `02 HFirst` of `_H20`). `false`: another part, a view of one row, or one longer than
    /// `held_part_rows` answers.
    pub(super) fn held_part_reads_up(&mut self, st: &St, landed: &[WindowRow]) -> Result<bool, Signal> {
        let [last] = landed else {
            return Ok(false);
        };
        if !self.held_find_part(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if !self.held_part_rows(&rec)?.is_some_and(|rows| rows >= 2) {
            return Ok(false);
        }
        assume(Assumption::PageMovesInHeldRows);
        let mut held = Vec::new();
        while self.nav_next(st, -1)? {
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            held.push(WindowRow {
                key,
                stored,
                shown: rec.borrow().fields.to_vec(),
            });
        }
        held.reverse();
        held.push(last.clone());
        rec.borrow_mut().fields = last.stored.clone().into();
        let row_triggers = self.declares(st, "onaftergetrecord");
        if row_triggers {
            self.populate_current(st)?;
            self.nav_find(st, "=")?;
        }
        rec.borrow_mut().fields = last.shown.clone().into();
        self.set_xrec_fields(st, last.stored.clone());
        {
            let mut s = st.borrow_mut();
            s.window.set_rows(held);
            s.window.read_to_end = true;
            s.window.whole = true;
        }
        if row_triggers {
            self.page_trigger(st, "onaftergetrecord", vec![])?;
        }
        Ok(true)
    }

    /// A move onto a row the client holds reads that row from the table again, so a change made elsewhere since the window
    /// was read shows (corpus:"W1 Update Tests"/List_BufferLeftByOnAfterGetRecord_AfterTheStoredRowChanged `name_row2 =
    /// changed`; corpus:"LT PnG Refresh"/BufferEditOfOnAfterGetRecordOnAList). Pinned for a page that
    /// reads its rows from the table; a page with OnFindRecord or OnNextRecord keeps the row it holds (what the client asks
    /// such a page for is not pinned). A held row the table no longer has is refused (not pinned).
    pub(super) fn reread_held_row(&mut self, st: &St, target: usize) -> Result<(), Signal> {
        if self.declares(st, "onfindrecord") || self.declares(st, "onnextrecord") {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let mut key = st.borrow().window[target].key.clone();
        self.ret_used = true;
        if !matches!(self.record_op(RecordOp::Get, &rec, &mut key)?, Value::Boolean(true)) {
            let stored = st.borrow().window[target].stored.clone();
            rec.borrow_mut().fields = stored.into();
            return gone_held_row();
        }
        let fresh = rec.borrow().fields.clone();
        if let Some(w) = st.borrow_mut().window.get_mut(target) {
            w.stored = fresh.into_vec();
        }
        Ok(())
    }

    /// The reads of a move onto row `target` of the rows the client holds (see `move_in_client_rows`).
    pub(super) fn read_client_row(&mut self, st: &St, target: usize) -> Result<(), Signal> {
        let reads = self.moved_row_reads(st);
        self.read_client_row_in(st, target, reads)
    }

    /// First, Last, GoToKey and GoToRecord in a key other than the primary key read the row once more too
    /// (corpus:"LT SG List Key Moves" SG_Key_FourRows_Moves `last`, `first`, `gotokey_b`, `gotorecord_c`).
    fn moved_row_reads(&self, st: &St) -> RowReads {
        if self.still_reads_once_more(st) {
            RowReads::ThreeTimes
        } else {
            RowReads::Twice
        }
    }

    pub(super) fn read_client_row_in(&mut self, st: &St, target: usize, reads: RowReads) -> Result<(), Signal> {
        let before = self.xrec_before_move(st);
        self.read_client_row_from(st, target, reads, before)
    }

    /// `read_client_row_in` where OnAfterGetCurrRecord sees `before` as xRec: the row the cursor left, when the page's
    /// xRec no longer holds it.
    pub(super) fn read_client_row_from(
        &mut self,
        st: &St,
        target: usize,
        reads: RowReads,
        before: Option<Vec<Value>>,
    ) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let stored = st.borrow().window[target].stored.clone();
        rec.borrow_mut().fields = stored.into();
        // A list with OnAfterGetRecord alone reads nothing when the cursor moves onto a row the client holds (testpage/
        // corpus:"LT ListRows OpenAG"/OpenView_OnlyRec5Rows_ReadsAtOpen `after-next-total = 0`).
        // The same holds with OnFindRecord and OnNextRecord declared: corpus:"LT F3 List Cursor"/Nav_TwelveRows_OpenLastPreviousFirstNext
        // Nav_TwelveRows_OpenLastPreviousFirstNext (`after_last`, `after_previous3`, `after_first`, `after_next2` all empty).
        // A list (or list part) with OnFindRecord, a filtered SourceTableView and no row trigger asks the page nothing either
        // (corpus branch al-runtime-rs-staging-qc eca98051, corpus:"LT QC Find View Tests"/ViewList_FirstNextLastPrevious,
        // corpus:"LT QC Find View Tests"/NextList_NextLog, corpus:"LT QC Find View Tests"/DocPart_OpenEdit_LinesOfH2: the logs are empty).
        // So do the pages with OnFindRecord and no row trigger of `held_view_page` (assumption `page-moves-in-held-rows`).
        if !self.declares(st, "onaftergetcurrrecord")
            && (self.declares(st, "onaftergetrecord")
                || self.filtered_find_list_without_row_triggers(st)
                || self.held_view_page(st))
        {
            let shown = st.borrow().window[target].shown.clone();
            rec.borrow_mut().fields = shown.into();
            self.set_xrec(st);
            return Ok(());
        }
        self.reread_held_row(st, target)?;
        if reads != RowReads::Once {
            self.populate_current_pair_first(st)?;
        }
        if self.declares(st, "onfindrecord") {
            self.nav_find(st, "=")?;
        }
        self.populate_current(st)?;
        if reads == RowReads::ThreeTimes {
            self.populate_current(st)?;
        }
        let shown = rec.borrow().fields.clone();
        if let Some(w) = st.borrow_mut().window.get_mut(target) {
            w.shown = shown.into_vec();
        }
        self.current_record_trigger(st, before)
    }

    pub(super) fn go_to_key_in_client_rows(&mut self, st: &St, want: &[Value]) -> Result<Option<bool>, Signal> {
        if !self.declares(st, "onaftergetcurrrecord")
            || !self.declares(st, "onaftergetrecord")
            || self.declares(st, "onfindrecord")
            || self.declares(st, "onnextrecord")
            || !self.is_list(st)
            || st.borrow().host.is_some()
            || st.borrow().cursor != Cursor::Row
            || st.borrow().draft
            || st.borrow().stale
            || !st.borrow().window.from_start
            || st.borrow().window.is_empty()
        {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let Some(origin) = st.borrow().window.iter().position(|w| Self::same_key(&w.key, &key)) else {
            return Ok(None);
        };
        let at_key = |s: &Self, i: usize| -> Option<bool> {
            super::rows::s_window_key(s, st, i).map(|k| Self::same_key(&k, want))
        };
        // A key equal to the first row the list stands on: the reads are not pinned, the generic move stays.
        if origin == 0 && at_key(self, 0) == Some(true) {
            return Ok(None);
        }
        let grows = self.grows_one_block(st)?;
        st.borrow_mut().window.by_last = false;
        // The row the list stood on; `None` once the scan of a block has dropped it because the table lost it.
        let mut origin = Some(origin);
        let mut found = false;
        if origin != Some(0) {
            // The First step: onto a gone first row of a block it is the First move (corpus PR 2470).
            let from = origin.unwrap_or(0);
            let gone_first = grows && !self.held_row_alive(st, 0)?;
            let rows = st.borrow().window.len();
            if gone_first
                && self
                    .moved_onto_deleted(st, PageMethod::First, from, 0, false)?
                    .is_some()
            {
                origin = Some(from - (rows - st.borrow().window.len()));
            } else {
                let r = self.arrive_held(st, 0);
                self.torn_down_on_error(st, r)?;
            }
            found = at_key(self, 0) == Some(true);
        }
        let mut idx = 1;
        let mut gone_seen = false;
        while !found && idx < st.borrow().window.len() {
            // The key asked for was deleted by code after the list read it, and the cursor stands on the first row: the first step
            // of the scan is a move onto a gone row (corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_GoToKeyDeleted, corpus:"LT Y80 Gone Row Tests"/Y80_Moved_NoNew_GoToKeyDeleted
            // Y80_Moved_NoNew_GoToKeyDeleted); the scan goes on over the rows the page holds afterwards.
            if idx == 1 && origin == Some(0) && !gone_seen && at_key(self, 1) == Some(true) {
                gone_seen = self.moved_onto_deleted(st, PageMethod::Next, 0, 1, false)?.is_some();
                if gone_seen {
                    continue;
                }
            }
            // A held row the table no longer has: the scan steps over it as Next does (corpus PR 2470).
            if grows
                && !self.held_row_alive(st, idx)?
                && self.held_row_alive(st, idx - 1)?
                && self
                    .moved_onto_deleted(st, PageMethod::Next, idx - 1, idx, false)?
                    .is_some()
            {
                origin = match origin {
                    Some(o) if o == idx => None,
                    o => o.map(|o| o - usize::from(idx < o)),
                };
                continue;
            }
            // The end of the block is the end of the view: the scan asks no further. A gone last row held reaches this
            // only behind another gone row, which is not measured (assumption `list-moves-grow-one-block`): the refusal
            // of a gone row stays.
            if grows && idx + 1 == st.borrow().window.len() {
                if !self.held_row_alive(st, idx)? {
                    return gone_held_row();
                }
                if st.borrow().window.eof {
                    assume(Assumption::ListMovesGrowOneBlock);
                }
            }
            let r = self.arrive_held(st, idx);
            self.torn_down_on_error(st, r)?;
            found = at_key(self, idx) == Some(true);
            idx += 1;
        }
        if found {
            return Ok(Some(true));
        }
        // A miss while the table has lost the row the list stood on: BC scans the rows a second time (not served,
        // assumption `list-moves-grow-one-block`), so the refusal of a gone row stays.
        let Some(origin) = origin else {
            return gone_held_row();
        };
        if grows && !self.held_row_alive(st, origin)? {
            return gone_held_row();
        }
        // A miss whose walk ended on the row the list stood on stays there without another move (pages/
        // corpus:"LT SU Refill Key Tests" Id_Filter_Refill `goto 1 outside` `No/4:R2;R2;C2;R3;R3;C3;R4;R4;C4;`).
        let last = st.borrow().window.len() - 1;
        // A miss of a block goes over the blank line back to the row the list stood on, with the last row held as the xRec
        // of its OnAfterGetCurrRecord (corpus PR 2470).
        if grows || (gone_seen && st.borrow().new_line) {
            if grows {
                assume(Assumption::ListMovesGrowOneBlock);
            }
            // The scan over the rows ends on the new-row line (Y80_Moved_All_GoToKeyDeleted `...R:40;R:40;C:40;N:0;C:0;R:10;R:10;C:10`).
            self.land_on_new_line(st)?;
            {
                let mut s = st.borrow_mut();
                s.draft = false;
                s.cursor = Cursor::Row;
                if grows {
                    // The reads after the blank line start over: OnAfterGetRecord sees a blank row as xRec.
                    s.agr_xrec = None;
                }
            }
            if grows {
                let left = st.borrow().window[last].stored.clone();
                self.set_xrec(st);
                let r = self.read_client_row_from(st, origin, RowReads::Twice, Some(left));
                self.torn_down_on_error(st, r)?;
                return Ok(Some(false));
            }
        }
        if origin != last {
            let r = self.arrive_held(st, origin);
            self.torn_down_on_error(st, r)?;
        }
        Ok(Some(false))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn text(step: Option<HeldStep>) -> String {
        let Some(s) = step else { return "None".into() };
        let to = match s.lands {
            HeldAt::Row(i) => i.to_string(),
            HeldAt::Blank(BlankAt::Mid) => "mid".into(),
            HeldAt::Blank(BlankAt::End) => "end".into(),
            HeldAt::NoRow => "none".into(),
        };
        let answer = if s.answer { "Yes" } else { "No" };
        let how = if s.read.is_some() { "read" } else { "at" };
        format!("{answer} {how} {to} C{} end{}", s.run_blank, s.at_end)
    }

    /// First, Last, Next and Previous from each state of a view of three rows, as the walks have them (assumption
    /// `page-moves-in-held-rows`; the corpus pins them once pull request 2821 lands).
    #[test]
    #[rustfmt::skip]
    fn the_table_of_held_moves_is_the_one_the_walks_show() {
        use BlankAt::{End, Mid};
        use HeldAt::{Blank, NoRow, Row};
        let table = [
            (false, None, 0, Row(0), ["Yes at 0 C0 end0", "Yes read 2 C0 end0", "Yes read 1 C0 end0", "No at 0 C0 end0"]),
            (false, None, 0, Row(1), ["Yes read 0 C0 end0", "Yes read 2 C0 end0", "Yes read 2 C0 end0", "Yes read 0 C0 end0"]),
            (false, None, 0, Row(2), ["Yes read 0 C0 end0", "Yes at 2 C0 end0", "No at 2 C0 end0", "Yes read 1 C0 end0"]),
            (false, None, 0, NoRow, ["No at none C0 end0", "No at none C0 end0", "No at none C0 end0", "None"]),
            (true, None, 0, Row(0), ["Yes at 0 C0 end0", "Yes read 2 C1 end1", "Yes read 1 C0 end0", "No at 0 C0 end0"]),
            (true, None, 0, Row(1), ["Yes read 0 C0 end0", "Yes read 2 C1 end1", "Yes read 2 C0 end0", "Yes read 0 C0 end0"]),
            (true, None, 0, Row(2), ["Yes read 0 C0 end0", "Yes read 2 C1 end1", "Yes at end C1 end1", "Yes read 1 C0 end0"]),
            (true, None, 2, Row(0), ["Yes at 0 C0 end2", "Yes read 2 C3 end3", "Yes read 1 C0 end2", "No at 0 C0 end2"]),
            (true, None, 2, Row(1), ["Yes read 0 C0 end2", "Yes read 2 C3 end3", "Yes read 2 C0 end2", "Yes read 0 C0 end2"]),
            (true, None, 2, Row(2), ["Yes read 0 C0 end2", "Yes read 2 C3 end3", "Yes at end C1 end2", "Yes read 1 C0 end2"]),
            (true, None, 1, Blank(End), ["Yes read 0 C0 end1", "Yes read 2 C2 end2", "No at end C0 end1", "Yes read 2 C0 end1"]),
            (true, None, 2, Blank(End), ["Yes read 0 C0 end2", "Yes read 2 C3 end3", "No at end C0 end2", "Yes read 2 C0 end2"]),
            (true, None, 0, NoRow, ["No at none C0 end0", "No at none C2 end0", "No at none C0 end0", "None"]),
            (true, Some(0), 0, Row(0), ["Yes at 0 C0 end0", "Yes read 2 C1 end1", "Yes at mid C1 end0", "No at 0 C0 end0"]),
            (true, Some(0), 0, Row(1), ["Yes read 0 C0 end0", "Yes read 2 C1 end1", "Yes read 2 C0 end0", "Yes at mid C1 end0"]),
            (true, Some(0), 0, Row(2), ["Yes read 0 C0 end0", "Yes read 2 C1 end1", "Yes at end C1 end1", "Yes read 1 C0 end0"]),
            (true, Some(0), 0, Blank(Mid), ["Yes read 0 C0 end0", "Yes read 2 C1 end1", "No at mid C0 end0", "Yes read 0 C0 end0"]),
            (true, Some(0), 2, Row(0), ["Yes at 0 C0 end2", "Yes read 2 C3 end3", "Yes at mid C1 end2", "No at 0 C0 end2"]),
            (true, Some(0), 2, Row(1), ["Yes read 0 C0 end2", "Yes read 2 C3 end3", "Yes read 2 C0 end2", "Yes at mid C1 end2"]),
            (true, Some(0), 2, Row(2), ["Yes read 0 C0 end2", "Yes read 2 C3 end3", "Yes at end C1 end2", "Yes read 1 C0 end2"]),
            (true, Some(0), 2, Blank(Mid), ["Yes read 0 C0 end2", "Yes read 2 C3 end3", "No at mid C0 end2", "Yes read 0 C0 end2"]),
            (true, Some(0), 1, Blank(End), ["Yes read 0 C0 end1", "Yes read 2 C2 end2", "No at end C0 end1", "Yes read 2 C0 end1"]),
            (true, Some(1), 0, Row(0), ["Yes at 0 C0 end0", "Yes read 2 C1 end1", "Yes read 1 C0 end0", "No at 0 C0 end0"]),
            (true, Some(1), 0, Row(1), ["Yes read 0 C0 end0", "Yes read 2 C1 end1", "Yes at mid C1 end0", "Yes read 0 C0 end0"]),
            (true, Some(1), 0, Row(2), ["Yes read 0 C0 end0", "Yes read 2 C1 end1", "Yes at end C1 end1", "Yes at mid C1 end0"]),
            (true, Some(1), 0, Blank(Mid), ["Yes read 0 C0 end0", "Yes read 2 C1 end1", "No at mid C0 end0", "Yes read 1 C0 end0"]),
            (true, Some(1), 2, Row(0), ["Yes at 0 C0 end2", "Yes read 2 C3 end3", "Yes read 1 C0 end2", "No at 0 C0 end2"]),
            (true, Some(1), 2, Row(1), ["Yes read 0 C0 end2", "Yes read 2 C3 end3", "Yes at mid C1 end2", "Yes read 0 C0 end2"]),
            (true, Some(1), 2, Row(2), ["Yes read 0 C0 end2", "Yes read 2 C3 end3", "Yes at end C1 end2", "Yes at mid C1 end2"]),
            (true, Some(1), 2, Blank(Mid), ["Yes read 0 C0 end2", "Yes read 2 C3 end3", "No at mid C0 end2", "Yes read 1 C0 end2"]),
            (true, Some(1), 1, Blank(End), ["Yes read 0 C0 end1", "Yes read 2 C2 end2", "No at end C0 end1", "Yes read 2 C0 end1"]),
        ];
        for (has_blank, mid, at_end, at, want) in table {
            let rows = if at == NoRow { 0 } else { 3 };
            let state = HeldState { rows, at, mid, at_end, has_blank, part: false, one_value: false };
            let moves = [PageMethod::First, PageMethod::Last, PageMethod::Next, PageMethod::Previous];
            assert_eq!(moves.map(|how| text(held_step(how, &state))), want, "{state:?}");
        }
        // One row: Last runs every line made and one more, also on a part. On a part with a test filter of one
        // value, each move back onto the row leaves out the read before OnFindRecord('=') (walks CPFGC_Edit_O1a, _O3a, _Ra; a
        // filter 3..9 that shows one row reads twice, _Re).
        let one = |at_end, at, one_value| HeldState { rows: 1, at, mid: None, at_end, has_blank: true, part: true, one_value };
        let moves = |s| [PageMethod::Last, PageMethod::Previous].map(|how| held_step(how, &s).map(|m| (m.run_blank, m.read, m.reads)));
        assert_eq!(moves(one(0, Row(0), false)), [Some((1, Some(0), RowReads::Twice)), Some((0, None, RowReads::Twice))]);
        assert_eq!(moves(one(1, Blank(End), false)), [Some((2, Some(0), RowReads::Twice)), Some((0, Some(0), RowReads::Twice))]);
        assert_eq!(moves(one(1, Blank(End), true)), [Some((2, Some(0), RowReads::Once)), Some((0, Some(0), RowReads::Once))]);
        assert_eq!(moves(one(2, Row(0), true)), [Some((3, Some(0), RowReads::Once)), Some((0, None, RowReads::Once))]);
    }
}
