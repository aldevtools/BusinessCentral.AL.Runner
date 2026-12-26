//! TestPage `First()` and `Last()` of a top-level host with parts that land on the row the host already stands on (al-runner
//! issue 10369). No part runs a trigger and each part keeps the row it stands on; the host runs what its move runs for it
//! (`page_move`), except where that move does not give BC's host answer: a Last that answers No, a First that leaves the
//! changed row unsaved, a Last through the new line (`HostAnswer`, built before the move by `stay_answer`). The stays the
//! probe testpage/parts/FirstStayParts.al measures are one table (`measured_stay`), served through
//! the assumption `first-last-stay-parts` when a part runs code or a part the test moved stands off its first row
//! (`parts_show_a_stay`). Nothing here refuses: every other stay re-reads the parts as main did, also where a part the test
//! moved stands off its first row and the re-read takes it back to it. A measured stay over parts that run no code and that
//! stand where the test left them re-reads them as well; that shows neither in a trigger nor in a row
//! (testpage/Y15ReapplyMarksSecondaryKey.al:269 passes through it), only in the host answers above, which then stay main's.
//! A Worksheet over a temporary table that stays on its row after `Filter.SetFilter` is a second
//! table of cells (`sheet_stay_measured`, assumption `filter-stay-parts`): no part runs a trigger there either.
//! Entry points: `host_row_before_filter` and `filter_stayed` (from `filter.rs`), `host_row_before` (the row and its state before the call, for `test_page_op`), `stay_answer_or_move` (the
//! call itself) and `first_last_stayed` (after a stay, from `test_page_op`).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp, PageRecv};
use al_builtins::record_op::RecordOp;
use al_ir::PageType;

/// The host's row before a First, Last, GoToKey or GoToRecord, to tell a move from a stay.
pub(super) struct RowBefore {
    pub(super) key: Vec<Value>,
    /// What a stay of a First or Last is measured on.
    pub(super) stay: Option<StayBefore>,
}

/// The host's state before a First or Last.
pub(super) struct StayBefore {
    change: RowChange,
    on_new: bool,
    /// The host values the parts' links read (`link_values`).
    links: Vec<Value>,
    /// The test's First or Last before this one stayed (`PageState::first_last_stay`).
    after_stay: bool,
}

/// What the client changed on the host's row before the call.
#[derive(PartialEq)]
enum RowChange {
    Unchanged,
    /// A change that leaves the key and every value a part's link reads as stored.
    OutsideKeyAndLinks,
    /// Any other change.
    Other,
}

/// What the probe measures of a stay.
enum StayShape {
    /// Measured, and the host's own move gives BC's answer: served after it.
    Measured,
    /// Measured, with a host answer the host's own move does not give: served before it (`stay_answer`).
    Answer(HostAnswer),
    /// Not measured: it re-reads the parts as main did.
    Unmeasured,
}

/// BC's answer on the host at a stay its own move does not give.
#[derive(Clone, Copy)]
enum HostAnswer {
    /// Last answers No and runs nothing (FSP_Card_LastStays `last2 ok` No, `last2 log` empty).
    LastNo,
    /// First answers Yes, runs nothing and leaves the changed row unsaved (FSP_List_DirtyFirst `first log` empty, `first code`
    /// NEW, `stored code` P1).
    KeepUnsaved,
    /// Last answers Yes and runs the host's OnAfterGetCurrRecord on its blank new line `passes` times, then OnAfterGetRecord
    /// twice and OnAfterGetCurrRecord on the row (FSP_Wks_EditLastStays `last2 log` `H.AGCR0;H.AGCR0;H.AGR3;H.AGR3;H.AGCR3;`).
    ThroughNewLine { passes: u8 },
}

/// How the test moved a part since it opened (`part_moves`).
#[derive(PartialEq, Clone, Copy)]
enum PartMoves {
    None,
    /// With Next only, as measured (FirstStayParts.al FSP_*_PartNextFirst, FSP_*_EditPartNextFirst,
    /// FSP_List_PartNextLast).
    NextOnly,
    /// Onto a new line with one New and nothing else, as measured (FirstStayParts.al FSP_List_PartNewFirst,
    /// FSP_Card_PartNewFirst).
    NewOnly,
    /// With this one First, Last, Previous, GoToKey or GoToRecord and nothing else, as measured (FSP_List_PartFirstFirst to
    /// FSP_Card_PartGoToRecFirst of corpus-pr2005:"TP FSP First Stay Tests", cells 81-90).
    One(PageMethod),
    /// With another method, or the calls were too many to keep.
    Other,
}

/// The host's calls before the running First or Last, reads and the open aside (`host_before`).
#[derive(Clone, Copy, PartialEq)]
enum HostBefore {
    /// None (FSP_*_SingleRowLast: Last as the first call on the one row; `stay_shape` takes no other first-call Last).
    NoCall,
    /// One Last that moved (FSP_*_LastStays: Last moves to the last row, Last again stays).
    Last,
    /// One Last that stayed (FSP_*_SingleRowLast: Last on the one row, Last again).
    LastStayed,
    /// One First that stayed (FSP_*_OpenViewFirst `first2 log`; FSP_*_SingleRow: First, then Last on the one row).
    FirstStayed,
    /// One action (FSP_*_ActionFirst).
    Action,
    /// Next, then Previous (FSP_*_NextPrevFirst).
    NextPrevious,
    /// Next, then First (FSP_CardWide_NextFirst; on the List host the FSP_List_NextFirstFirst*Rows cells of
    /// corpus-pr2005:"TP FSP First Stay Tests").
    NextFirst,
    /// A GoToKey onto the row the host stood on, its first row, served by `host_moves_quiet_parts.rs`
    /// (FSP_*_GoToKeyFirst `first log`).
    GoToKey,
    /// A Filter.SetFilter that left one row, served by `host_moves_quiet_parts.rs` (FSP_*_FilterFirst `first log`).
    SetFilter,
    /// A Filter.SetFilter, a First and a SetFilter that cleared the filter, both SetFilters served by
    /// `host_moves_quiet_parts.rs` (FSP_*_FilterFirst `first2 log`).
    SetFilterFirstSetFilter,
    /// Two Lasts (FSP_*_SingleRowLast `first log`).
    LastLast,
    /// One SetValue (FSP_Card_DirtyFirst, FSP_NoType_DirtyFirst, FSP_List_DirtyFirst, FSP_List_ViewDirtyFirst).
    SetValue,
    /// A First that stayed, then a SetValue (FSP_Doc_DirtyFirst, FSP_ListPlus_DirtyFirst, FSP_Wks_DirtyFirst).
    FirstStayedSetValue,
    /// Others, which no cell measures.
    Other,
}

/// The host of a stay as the probe varies it: its page type, and a Worksheet that cannot show a new line apart.
#[derive(Clone, Copy)]
enum StayHost {
    List,
    Card,
    Document,
    ListPlus,
    Worksheet,
    /// A Worksheet whose InsertAllowed is false, so it shows no new line.
    WorksheetNoInsert,
    /// A Worksheet whose Editable is false, so it shows no new line.
    WorksheetReadOnly,
    /// A page without a PageType: the probe measures it in cells 58-63 (FSP_NoType_*), each with the Card host's values.
    NoPageType,
}

/// How the test opened the host, of the opens the probe measures.
#[derive(Clone, Copy)]
enum StayOpen {
    View,
    Edit,
}

/// What the test did before the stay, of the states the probe measures.
#[derive(Clone, Copy)]
enum StayFrom {
    /// Nothing that changed the host's row or moved a part (an action, a Next and Previous that came back count as nothing).
    Nothing,
    /// The test moved a part with Next.
    PartNext,
    /// The test moved one linked part onto a new line with New.
    PartNew,
    /// The test moved each part it moved with the same one call (`PartMoves::One`).
    PartOne,
    /// A SetValue changed a host field outside the key and the values the links read.
    SetValue,
}

/// BC's answer at a stay the probes measure (testpage/parts/FirstStayParts.al, by test), or
/// `None` when they measure none. In every measured stay no part runs a trigger and each part keeps its row; the host runs
/// what its move runs (`Measured`), or answers as `HostAnswer` says (`Answer`).
fn measured_stay(
    call: PageMethod,
    host: StayHost,
    open: StayOpen,
    from: StayFrom,
    before: HostBefore,
) -> Option<StayShape> {
    use StayFrom::*;
    use StayHost::*;
    use StayOpen::*;
    Some(match (call, host, open, from) {
        // As the first call: FSP_*_OpenViewFirst, FSP_List_OpenEditFirst, FSP_Card_OpenEditFirst, FSP_NoType_OpenEditFirst,
        // FSP_*_SingleRow, FSP_Card_EditSingleRow, the first First of FSP_Wks_DirtyFirst, FSP_Doc_DirtyFirst,
        // FSP_ListPlus_DirtyFirst, FSP_WksNoInsert_SingleRow, FSP_ListInfo_First, FSP_CardLinked_First, FSP_*Wide_FirstStays,
        // FSP_*Wide_EmptyFirst `first log`.
        (PageMethod::First, List | Card | Document | ListPlus | Worksheet | NoPageType, View | Edit, Nothing)
        | (PageMethod::First, WorksheetNoInsert, View, Nothing)
            if before == HostBefore::NoCall =>
        {
            StayShape::Measured
        }
        // After a First that stayed: FSP_*_OpenViewFirst, FSP_NoType_OpenViewFirst `first2 log` on three rows; on two and ten
        // rows FSP_*_OpenViewFirstTwoRows and FSP_*_OpenViewFirstTenRows of corpus-pr2005:"TP FSP First Stay Tests"
        // (corpus-pr2005:"TP FSP First Stay Tests"/FSP_Wks_OpenViewFirstTenRows#'first2 log').
        (PageMethod::First, List | Card | Document | ListPlus | Worksheet | NoPageType, View, Nothing)
            if before == HostBefore::FirstStayed =>
        {
            StayShape::Measured
        }
        // After other calls: FSP_*_ActionFirst (an action), FSP_*_NextPrevFirst (Next, Previous), FSP_CardWide_NextFirst
        // (Next, First), FSP_List_SingleRowLast (Last, Last); on two and ten rows FSP_*_ActionFirstTwoRows,
        // FSP_*_NextPrevFirstTwoRows and their TenRows cells of corpus-pr2005:"TP FSP First Stay Tests", and Next, First on the List and
        // Card host on two, three and ten rows (corpus-pr2005:"TP FSP First Stay Tests"/FSP_List_NextFirstFirstThreeRows#'first2 log' and
        // the FSP_*_NextFirstFirst*Rows cells beside it). After a GoToKey onto the current row, FSP_List_GoToKeyFirst
        // `first log` empty, FSP_Card_GoToKeyFirst `H.AGR1;H.AGCR1;`; after a SetFilter to one row and after the filter
        // cleared, FSP_List_FilterFirst `first log`, `first2 log` empty, FSP_Card_FilterFirst `H.AGR2;H.AGCR2;`,
        // `H.AGR1;H.AGCR1;`, the linked part on the row the clear left it on (`first2 linked` 12).
        (PageMethod::First, List | Card, View, Nothing)
            if matches!(
                (host, before),
                (
                    _,
                    HostBefore::Action
                        | HostBefore::NextPrevious
                        | HostBefore::NextFirst
                        | HostBefore::GoToKey
                        | HostBefore::SetFilter
                        | HostBefore::SetFilterFirstSetFilter
                ) | (List, HostBefore::LastLast)
            ) =>
        {
            StayShape::Measured
        }
        // FSP_List_PartNextFirst, FSP_Card_PartNextFirst `first linked` 12, `first free` 2; FSP_Doc_PartNextFirst,
        // FSP_ListPlus_PartNextFirst, FSP_Wks_PartNextFirst, FSP_NoType_PartNextFirst, FSP_List_EditPartNextFirst,
        // FSP_Card_EditPartNextFirst: the host's first call.
        (PageMethod::First, List | Card | Document | ListPlus | Worksheet | NoPageType, View, PartNext)
        | (PageMethod::First, List | Card, Edit, PartNext)
            if before == HostBefore::NoCall =>
        {
            StayShape::Measured
        }
        // The parts keep the rows the test moved them to with one First, Last, Previous, GoToKey or GoToRecord each, the host's
        // first call: on the List host FSP_List_PartFirstFirst to FSP_List_PartGoToRecFirst of corpus-pr2005:"TP FSP First Stay Tests"
        // (corpus-pr2005:"TP FSP First Stay Tests"/FSP_List_PartLastFirst#'first linked' 12), on the Card host the FSP_Card_Part*First
        // cells beside them (corpus-pr2005:"TP FSP First Stay Tests"/FSP_Card_PartLastFirst#'first free' 2).
        (PageMethod::First, List | Card, View, PartOne) if before == HostBefore::NoCall => StayShape::Measured,
        // The part stays on its new line and nothing is inserted: FSP_List_PartNewFirst, FSP_Card_PartNewFirst
        // `first linked` 0, `stored children` 2, the host's first call.
        (PageMethod::First, List | Card, Edit, PartNew) if before == HostBefore::NoCall => StayShape::Measured,
        // The row is saved: FSP_Card_DirtyFirst, FSP_NoType_DirtyFirst (SetValue, First), FSP_Doc_DirtyFirst,
        // FSP_ListPlus_DirtyFirst (First, SetValue, First) `stored code` NEW; on two and ten rows the FSP_Card_*, FSP_NoType_*,
        // FSP_Doc_* and FSP_ListPlus_DirtyFirst*Rows cells of corpus-pr2005:"TP FSP First Stay Tests"
        // (corpus-pr2005:"TP FSP First Stay Tests"/FSP_Doc_DirtyFirstTenRows#'stored code').
        (PageMethod::First, Card | NoPageType, Edit, SetValue) if before == HostBefore::SetValue => StayShape::Measured,
        (PageMethod::First, Document | ListPlus, Edit, SetValue) if before == HostBefore::FirstStayedSetValue => {
            StayShape::Measured
        }
        // FSP_List_DirtyFirst, FSP_List_ViewDirtyFirst (SetValue, First), FSP_Wks_DirtyFirst (First, SetValue, First)
        // `first log` empty, `first code` NEW, `stored code` P1: the row is not saved; on two and ten rows the FSP_List_*,
        // FSP_List_View* and FSP_Wks_DirtyFirst*Rows cells of corpus-pr2005:"TP FSP First Stay Tests"
        // (corpus-pr2005:"TP FSP First Stay Tests"/FSP_Wks_DirtyFirstTenRows#'stored code').
        (PageMethod::First, List | Worksheet, View | Edit, SetValue)
            if matches!(
                (host, open, before),
                (List, _, HostBefore::SetValue) | (Worksheet, Edit, HostBefore::FirstStayedSetValue)
            ) =>
        {
            StayShape::Answer(HostAnswer::KeepUnsaved)
        }
        // After two Lasts on one row: FSP_List_EditSingleRowLast, FSP_Wks_SingleRowLast, FSP_Wks_EditSingleRowLast
        // `first log` empty; FSP_Card_SingleRowLast, FSP_Doc_SingleRowLast, FSP_ListPlus_SingleRowLast, FSP_NoType_SingleRowLast
        // and their OpenEdit cells `first log` H.AGR1;H.AGCR1;.
        (PageMethod::First, List, Edit, Nothing)
        | (PageMethod::First, Worksheet | Card | Document | ListPlus | NoPageType, View | Edit, Nothing)
            if before == HostBefore::LastLast =>
        {
            StayShape::Measured
        }
        // Every Last the probe measures is the first call or follows one Last or one First. On a List: FSP_List_LastStays,
        // FSP_ListWide_LastStays, FSP_List_SingleRowLast `last2 log` and FSP_List_PartNextLast `last linked` 32 after a Last;
        // FSP_List_SingleRow `last log` after a First; FSP_List_SingleRowLast `last log` as the first call. On a Worksheet
        // that shows no new line: FSP_WksNoInsert_LastStays, FSP_WksReadOnly_LastStays `last2 log` after a Last,
        // FSP_WksNoInsert_SingleRow `last log` after a First.
        (PageMethod::Last, List, View, Nothing) if before == HostBefore::NoCall || after_one(before) => {
            StayShape::Measured
        }
        (PageMethod::Last, WorksheetNoInsert, View, Nothing) if after_one(before) => StayShape::Measured,
        (PageMethod::Last, WorksheetReadOnly, View, Nothing) | (PageMethod::Last, List, View, PartNext)
            if before == HostBefore::Last =>
        {
            StayShape::Measured
        }
        // Through the new line twice after a Last: FSP_Wks_LastStays, FSP_Wks_EditLastStays (after one that moved),
        // FSP_Wks_SingleRowLast, FSP_Wks_EditSingleRowLast, FSP_List_EditSingleRowLast (after one that stayed) `last2 log`
        // `H.AGCR0;H.AGCR0;H.AGR1;H.AGR1;H.AGCR1;`.
        (PageMethod::Last, Worksheet | List, View | Edit, Nothing)
            if matches!(
                (host, open, before),
                (Worksheet, _, HostBefore::Last | HostBefore::LastStayed) | (List, Edit, HostBefore::LastStayed)
            ) =>
        {
            StayShape::Answer(HostAnswer::ThroughNewLine { passes: 2 })
        }
        // Once as the first call: FSP_Wks_SingleRowLast, FSP_Wks_EditSingleRowLast, FSP_List_EditSingleRowLast `last log`
        // `H.AGCR0;H.AGR1;H.AGR1;H.AGCR1;`; after a First: FSP_Wks_SingleRow `last log`, the same.
        (PageMethod::Last, Worksheet | List, View | Edit, Nothing)
            if matches!(
                (host, open, before),
                (Worksheet, _, HostBefore::NoCall)
                    | (Worksheet, View, HostBefore::FirstStayed)
                    | (List, Edit, HostBefore::NoCall)
            ) =>
        {
            StayShape::Answer(HostAnswer::ThroughNewLine { passes: 1 })
        }
        // No and nothing after a Last that moved or stayed: FSP_Card_LastStays, FSP_Doc_LastStays, FSP_ListPlus_LastStays,
        // FSP_NoType_LastStays, FSP_*_EditLastStays, FSP_*_SingleRowLast and FSP_*_EditSingleRowLast `last2 ok`, `last2 log`.
        (PageMethod::Last, Card | Document | ListPlus | NoPageType, View | Edit, Nothing) if after_last(before) => {
            StayShape::Answer(HostAnswer::LastNo)
        }
        // Yes and the host's triggers: FSP_Card_SingleRowLast, FSP_Doc_SingleRowLast, FSP_ListPlus_SingleRowLast,
        // FSP_NoType_SingleRowLast and their OpenEdit cells `last log` H.AGR1;H.AGCR1; as the first call; FSP_Card_SingleRow,
        // FSP_Card_EditSingleRow, FSP_Doc_SingleRow, FSP_ListPlus_SingleRow, FSP_NoType_SingleRow `last log` after a First.
        (PageMethod::Last, Card | Document | ListPlus | NoPageType, View | Edit, Nothing)
            if before == HostBefore::NoCall =>
        {
            StayShape::Measured
        }
        (PageMethod::Last, Card, View | Edit, Nothing)
        | (PageMethod::Last, Document | ListPlus | NoPageType, View, Nothing)
            if before == HostBefore::FirstStayed =>
        {
            StayShape::Measured
        }
        _ => return None,
    })
}

/// One Last, whether it moved or stayed.
fn after_last(before: HostBefore) -> bool {
    matches!(before, HostBefore::Last | HostBefore::LastStayed)
}

/// One Last, or one First that stayed.
fn after_one(before: HostBefore) -> bool {
    after_last(before) || before == HostBefore::FirstStayed
}

/// The host's calls before the running one (`pinned_shape::test_calls_but_reads`), the open aside; `after_stay` is
/// `StayBefore::after_stay`.
fn host_before(st: &St, after_stay: bool) -> HostBefore {
    let Some(calls) = super::pinned_shape::test_moves(&st.borrow()) else {
        return HostBefore::Other;
    };
    let served = st.borrow().cells_calls_served;
    use PageMethod::{First, GoToKey, Invoke, Last, Next, Previous, SetFilter};
    use TestCall::{Other, Page, Write};
    match calls[..] {
        [_] => HostBefore::NoCall,
        [Page(Last), _] if after_stay => HostBefore::LastStayed,
        [Page(Last), _] => HostBefore::Last,
        [Page(First), _] if after_stay => HostBefore::FirstStayed,
        [Other(Invoke), _] => HostBefore::Action,
        [Page(Next), Page(Previous), _] => HostBefore::NextPrevious,
        [Page(Next), Page(First), _] => HostBefore::NextFirst,
        [Page(Last), Page(Last), _] => HostBefore::LastLast,
        // Only where `host_moves_quiet_parts.rs` served each GoToKey or SetFilter as the cells measure it, and this module the
        // First between them (`PageState::cells_calls_served`).
        [Page(GoToKey), _] if served == 1 => HostBefore::GoToKey,
        [Other(SetFilter), _] if served == 1 => HostBefore::SetFilter,
        [Other(SetFilter), Page(First), Other(SetFilter), _] if served == 3 => HostBefore::SetFilterFirstSetFilter,
        [Write(_), _] => HostBefore::SetValue,
        [Page(First), Write(_), _] if after_stay => HostBefore::FirstStayedSetValue,
        _ => HostBefore::Other,
    }
}

/// The page stands on a row that is not stored yet, or on the new line.
fn on_new_row(s: &PageState) -> bool {
    s.draft || s.cursor == Cursor::NewLine
}

/// Part `c` kept a view of its own, or the test or its own code touched it in a way the probe does not measure
/// (`note_kept_view_touch`). A New ends what the part kept untouched, so a part the test moved onto its new line counts as
/// changed when it got another call than the New and reads.
fn part_changed(c: &PageState) -> bool {
    let new = TestCall::Page(PageMethod::New);
    let touched = if c.test_calls.contains(&new) {
        !c.test_calls.iter().all(|t| *t == new || *t == TestCall::Read)
    } else {
        !c.part_kept_view.untouched_since_open()
    };
    c.part_kept_view.kept().is_some() || touched
}

/// How the test moved part `c` since it opened (`test_calls`).
fn part_moves(c: &PageState) -> PartMoves {
    use PageMethod::{First, GoToKey, GoToRecord, Last, New, Next, Previous};
    if c.test_calls_overflow {
        return PartMoves::Other;
    }
    let moves: Vec<PageMethod> = c
        .test_calls
        .iter()
        .filter_map(|call| match call {
            TestCall::Page(m @ (Next | First | Last | Previous | GoToKey | GoToRecord | New))
            | TestCall::Other(
                m @ (PageMethod::FindFirstField | PageMethod::FindNextField | PageMethod::FindPreviousField),
            ) => Some(*m),
            _ => None,
        })
        .collect();
    match moves[..] {
        [] => PartMoves::None,
        _ if moves.iter().all(|m| *m == Next) => PartMoves::NextOnly,
        [New] => PartMoves::NewOnly,
        [m @ (First | Last | Previous | GoToKey | GoToRecord)] => PartMoves::One(m),
        _ => PartMoves::Other,
    }
}

impl Session {
    /// The row top-level `st` stands on before `name`, when `name` is First, Last, GoToKey or GoToRecord on an open page with
    /// a source table and parts.
    pub(super) fn host_row_before(&mut self, st: &St, name: PageMethod) -> Result<Option<RowBefore>, Signal> {
        let candidate = matches!(
            name,
            PageMethod::First | PageMethod::Last | PageMethod::GoToKey | PageMethod::GoToRecord
        ) && st.borrow().host.is_none()
            && !st.borrow().parts.is_empty()
            && st.borrow().open;
        if !candidate || !self.has_source(st) {
            return Ok(None);
        }
        let key = self.row_key(&self.page_rec(st))?;
        let stay = if matches!(name, PageMethod::First | PageMethod::Last) {
            Some(self.stay_before(st, &key)?)
        } else {
            None
        };
        Ok(Some(RowBefore { key, stay }))
    }

    /// `before` when `st` stands on that row again after the move. After a First or Last it notes whether it stayed
    /// (`PageState::first_last_stay`).
    pub(super) fn stayed_on<'a>(
        &self,
        st: &St,
        before: Option<&'a RowBefore>,
    ) -> Result<Option<&'a RowBefore>, Signal> {
        let stayed = match before {
            Some(b) if Self::same_key(&self.row_key(&self.page_rec(st))?, &b.key) => Some(b),
            _ => None,
        };
        if before.is_some_and(|b| b.stay.is_some()) {
            st.borrow_mut().first_last_stay = stayed.is_some();
        }
        Ok(stayed)
    }

    /// The row top-level `st` stands on before a `Filter.SetFilter` of the test (`filter_stayed`), or `None` without a stored row.
    pub(super) fn host_row_before_filter(&mut self, st: &St) -> Result<Option<RowBefore>, Signal> {
        let Some(key) = self.quiet_parts_key_before_filter(st)? else {
            return Ok(None);
        };
        let stay = Some(self.stay_before(st, &key)?);
        Ok(Some(RowBefore { key, stay }))
    }

    /// After a `Filter.SetFilter` of the test on `st`, which stood on the row `before`: whether the page still shows that row in
    /// a measured shape (`sheet_stay_measured`). No part reads then, whether the text set a filter (corpus PR 2870 `TestFilter_SetFilter_PartOpen*`
    /// `set3`) or none (`set2`; corpus PR 2669 `*_S1_Bool0`, `*_S1_EqOrder` `set`).
    pub(super) fn filter_stayed(&mut self, st: &St, before: &RowBefore) -> Result<bool, Signal> {
        let Some(stay) = &before.stay else {
            return Ok(false);
        };
        if st.borrow().cursor != Cursor::Row || !Self::same_key(&self.row_key(&self.page_rec(st))?, &before.key) {
            return Ok(false);
        }
        self.sheet_stay_measured(st, stay)
    }

    /// `st` is a Worksheet with InsertAllowed = false over a temporary table that the test opened with OpenEdit or OpenView, its row unchanged, and each
    /// part a CardPart or ListPart linked by a field that the test did not move: BC runs no trigger of a part when such a page
    /// stays on its row after a filter (corpus PR 2669 "WGP Tests" `*_S1_*` `set`: OnAfterGetCurrRecord, OnFindRecord,
    /// OnAfterGetRecord and a page background task; corpus PR 2870 `TestFilter_SetFilter_PartOpen*`, `TestFilter_SetFilter_All*` and corpus PR 2822 `PartExt_*`: a part
    /// that another app extends). No code runs when the host reads a row (`host_code_reads_rows`). Only a part that runs code
    /// shows it: another one reads its rows as main did.
    fn sheet_stay_measured(&mut self, st: &St, before: &StayBefore) -> Result<bool, Signal> {
        let opened = Self::opened_by_test_for_edit_or_view(&st.borrow());
        let sheet = matches!(self.stay_host(st)?, Some(StayHost::WorksheetNoInsert));
        if !opened
            || !sheet
            || !self.page_rec(st).borrow().temporary
            || before.change != RowChange::Unchanged
            || self.stay_unmeasured(st, before, &[], true)
            || self.parts_moved(st)? != PartMoves::None
            || self.host_code_reads_rows(st)
        {
            return Ok(false);
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        let parts = self.kept_parts(st);
        let linked = |i: usize| {
            let link = page.controls[i].part_link.as_ref();
            link.is_some_and(|l| l.entries.iter().any(|e| e.host_field().is_some()))
        };
        if !parts.iter().all(|(i, _)| linked(*i)) || !parts.iter().any(|(_, c)| self.part_runs_code(c)) {
            return Ok(false);
        }
        assume(Assumption::FilterStayParts);
        Ok(true)
    }

    /// Code runs when page `st` itself reads a row: OnAfterGetRecord or OnAfterGetCurrRecord of the page or of an extension of it,
    /// or a subscriber of one of their events. No host of the measured cells of `sheet_stay_measured` has any.
    fn host_code_reads_rows(&self, st: &St) -> bool {
        const ROW_TRIGGERS: [&str; 2] = ["onaftergetrecord", "onaftergetcurrrecord"];
        let engine = self.engine();
        let object = st.borrow().object as usize;
        ROW_TRIGGERS.iter().any(|name| {
            self.declares(st, name)
                || page_of(&engine, st).ext_triggers.iter().any(|(n, ..)| n == name)
                || engine.events.is_subscribed(object, &format!("{name}event"))
        })
    }

    /// What a stay of a First or Last on the row `key` of `st` is measured on.
    fn stay_before(&mut self, st: &St, key: &[Value]) -> Result<StayBefore, Signal> {
        let (dirty, on_new) = {
            let s = st.borrow();
            (s.dirty, on_new_row(&s))
        };
        let change = if !dirty {
            RowChange::Unchanged
        } else if !on_new && self.change_outside_key_and_links(st, key)? {
            RowChange::OutsideKeyAndLinks
        } else {
            RowChange::Other
        };
        Ok(StayBefore {
            change,
            on_new,
            links: self.link_values(st),
            after_stay: st.borrow().first_last_stay,
        })
    }

    /// The changed row of `st` keeps the key `key` of the row as read (xRec), and the stored row with that key holds the values
    /// the parts' links read: the change reached neither. A key retyped to one that is not stored refuses in the save first
    /// (`draft.rs`); one retyped to the key of the stored row First lands on stays and is not served here.
    fn change_outside_key_and_links(&mut self, st: &St, key: &[Value]) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let read = Rc::new(RefCell::new(rec.borrow().clone()));
        read.borrow_mut().fields = self.page_xrec_fields(st).into();
        if !Self::same_key(&self.row_key(&read)?, key) {
            return Ok(false);
        }
        let Some(stored) = self.stored_row(&rec)? else {
            return Ok(false);
        };
        Ok(Self::same_values(
            &self.link_values_of(st, &stored),
            &self.link_values(st),
        ))
    }

    /// A First or Last of top-level `st` stayed on the row it stood on (`before`); `waiting` are the parts whose refresh
    /// waited before the call. On BC no part runs a trigger, whatever its kind: a FactBox without a SourceTable and its
    /// OnAfterGetCurrRecordEvent subscriber, ListParts linked by the primary key, by another field, by a const term, with a
    /// SubPageView, with a SourceTableView of their own, hidden by a Visible expression, showing no row, without a link, and a
    /// sourced CardPart a page extension adds; and each part keeps its row (testpage/parts/FirstStayParts.al, the probe of the
    /// assumption: FSP_*_OpenViewFirst `first log`; FSP_ListInfo_First; FSP_CardLinked_First; FSP_ListWide_FirstStays,
    /// FSP_CardWide_FirstStays; FSP_*_EmptyFirst; the other cells by test in `measured_stay`), whether or not the part runs
    /// code. What the host did before does not matter: an action or a Next and Previous that came back (FSP_*_ActionFirst,
    /// FSP_*_NextPrevFirst, FSP_CardWide_NextFirst `first log`); a GoToKey or a filter too (FSP_*_GoToKeyFirst,
    /// FSP_*_FilterFirst), where `host_moves_quiet_parts.rs` served each one (`host_before`). A page without a
    /// PageType gives the Card host's values (FSP_NoType_*).
    ///
    /// Returns whether the stay was served: a `Measured` stay over parts that show it (`parts_show_a_stay`), or an `Answer` stay
    /// `stay_answer` answered before the call. Every other stay was the host's own move and re-reads the parts as main did
    /// (`false`).
    pub(super) fn first_last_stayed(
        &mut self,
        st: &St,
        name: PageMethod,
        before: &RowBefore,
        waiting: &[(usize, St)],
    ) -> Result<bool, Signal> {
        let Some(before) = &before.stay else {
            return Ok(false);
        };
        let answered = std::mem::take(&mut st.borrow_mut().stay_answered);
        match self.stay_shape(st, name, before, waiting)? {
            StayShape::Measured if self.parts_show_a_stay(st)? => {
                assume(Assumption::FirstLastStayParts);
                // The First after a served GoToKey or SetFilter: the second one is served only after it
                // (`host_moves_quiet_parts.rs`).
                if matches!(
                    host_before(st, before.after_stay),
                    HostBefore::GoToKey | HostBefore::SetFilter
                ) {
                    super::first_stay_cells::cells_call_served(st);
                }
                Ok(true)
            }
            // `stay_answer` gave the host BC's answer before the call; without it the host's move gave main's.
            StayShape::Answer(_) => Ok(answered),
            StayShape::Measured | StayShape::Unmeasured => Ok(false),
        }
    }

    /// The test client's call `name` on `st` (`test_page_op_inner`), or BC's answer on the host when a First or Last stays on
    /// a measured shape whose answer the host's own move does not give (`stay_answer`). `before` and `waiting` are
    /// `first_last_stayed`'s.
    pub(super) fn stay_answer_or_move(
        &mut self,
        method: PageOp,
        st: &St,
        args: &mut [Value],
        before: Option<&RowBefore>,
        waiting: &[(usize, St)],
    ) -> Result<Value, Signal> {
        if method.recv() == PageRecv::Page {
            return self.test_page_op_inner(method, st, args);
        }
        st.borrow_mut().stay_answered = false;
        if let Some(moved) = self.marked_view_stays(st, method.method())? {
            return Ok(Value::Boolean(moved));
        }
        if let Some(answer) = self.stay_answer(st, method.method(), before, waiting)? {
            st.borrow_mut().stay_answered = true;
            return Ok(answer);
        }
        let r = self.test_page_op_inner(method, st, args)?;
        if let Value::Boolean(answer) = r {
            self.marked_view_moved(st, method.method(), answer)?;
        }
        if method.method() == PageMethod::Next && matches!(r, Value::Boolean(false)) {
            st.borrow_mut().next_answered_no = true;
        }
        Ok(r)
    }

    /// BC's answer on the host (`HostAnswer`) when First or Last `name` lands on the row `st` stands on (`lands_on_its_row`)
    /// in a shape whose answer the host's own move does not give, or `None`. The parts are then `first_last_stayed`'s, after
    /// the call: a Last that answers No moves nothing, so they keep their rows and run nothing.
    fn stay_answer(
        &mut self,
        st: &St,
        name: PageMethod,
        before: Option<&RowBefore>,
        waiting: &[(usize, St)],
    ) -> Result<Option<Value>, Signal> {
        let Some(stay) = before.and_then(|b| b.stay.as_ref()) else {
            return Ok(None);
        };
        let StayShape::Answer(answer) = self.stay_shape(st, name, stay, waiting)? else {
            return Ok(None);
        };
        if !self.lands_on_its_row(st, name)? || !self.parts_show_a_stay(st)? {
            return Ok(None);
        }
        let held = {
            let key = self.row_key(&self.page_rec(st))?;
            st.borrow().window.iter().position(|w| Self::same_key(&w.key, &key))
        };
        let answer = match (answer, held) {
            (HostAnswer::LastNo, _) => {
                st.borrow_mut().first_last_stay = true;
                false
            }
            (HostAnswer::KeepUnsaved, _) => true,
            (HostAnswer::ThroughNewLine { passes }, Some(at)) => {
                for _ in 0..passes {
                    self.land_on_new_line(st)?;
                    let mut s = st.borrow_mut();
                    s.draft = false;
                    s.cursor = Cursor::Row;
                }
                self.read_client_row(st, at)?;
                true
            }
            (HostAnswer::ThroughNewLine { .. }, None) => return Ok(None),
        };
        assume(Assumption::FirstLastStayParts);
        Ok(Some(Value::Boolean(answer)))
    }

    /// First (`name`) or Last of `st` lands on the row it stands on: the first or the last row of its view has its key. A host
    /// that finds its own rows is left to its move.
    fn lands_on_its_row(&mut self, st: &St, name: PageMethod) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        let find = if name == PageMethod::First {
            RecordOp::FindFirst
        } else {
            RecordOp::FindLast
        };
        self.ret_used = true;
        if !matches!(self.record_op(find, &probe, &mut [])?, Value::Boolean(true)) {
            return Ok(false);
        }
        Ok(Self::same_key(&self.row_key(&probe)?, &key))
    }

    /// Whether the stay is measured with the host's own answer, measured with an answer `stay_answer` builds
    /// (`measured_stay`), or not measured: on another page type, open or state, after other part moves or another change of
    /// the row, after other calls.
    fn stay_shape(
        &mut self,
        st: &St,
        name: PageMethod,
        before: &StayBefore,
        waiting: &[(usize, St)],
    ) -> Result<StayShape, Signal> {
        let Some(host) = self.stay_host(st)? else {
            return Ok(StayShape::Unmeasured);
        };
        let open = {
            let s = st.borrow();
            match (
                s.lookup || s.mode_switched_since_open,
                s.test_open_view(),
                s.test_open_edit(),
            ) {
                (false, true, _) => StayOpen::View,
                (false, _, true) => StayOpen::Edit,
                _ => return Ok(StayShape::Unmeasured),
            }
        };
        if self.stay_unmeasured(st, before, waiting, false) {
            return Ok(StayShape::Unmeasured);
        }
        let from = match (&before.change, self.parts_moved(st)?) {
            (RowChange::Unchanged, PartMoves::None) => StayFrom::Nothing,
            (RowChange::Unchanged, PartMoves::NextOnly) => StayFrom::PartNext,
            (RowChange::Unchanged, PartMoves::NewOnly) => StayFrom::PartNew,
            (RowChange::Unchanged, PartMoves::One(_)) => StayFrom::PartOne,
            (RowChange::OutsideKeyAndLinks, PartMoves::None) => StayFrom::SetValue,
            (RowChange::Unchanged, PartMoves::Other) | (RowChange::OutsideKeyAndLinks, _) | (RowChange::Other, _) => {
                return Ok(StayShape::Unmeasured);
            }
        };
        let host_before = host_before(st, before.after_stay);
        // Each cell's Next moved the host (FirstStayParts.al FSP_*_NextPrevFirst, FSP_CardWide_NextFirst; the
        // FSP_*_NextPrevFirst*Rows and FSP_*_NextFirstFirst*Rows cells of corpus-pr2005:"TP FSP First Stay Tests"): one that
        // answered No, on the last row, is not measured (neighbors Report_List_SingleRowNextPrevFirst,
        // Report_List_SingleRowNextFirstFirst).
        if matches!(host_before, HostBefore::NextPrevious | HostBefore::NextFirst) && st.borrow().next_answered_no {
            return Ok(StayShape::Unmeasured);
        }
        // After a served GoToKey or SetFilter, the host and its rows are still the cells' (`host_moves_quiet_parts.rs`).
        if matches!(
            host_before,
            HostBefore::GoToKey | HostBefore::SetFilter | HostBefore::SetFilterFirstSetFilter
        ) && !self.quiet_moves_still_measured(st)?
        {
            return Ok(StayShape::Unmeasured);
        }
        // Every Last the probe measures as the first call stays on a host with one row (FSP_*_SingleRowLast): on more rows it
        // stays only where the host's own code moved it to its last row, which no cell measures.
        if name == PageMethod::Last && host_before == HostBefore::NoCall && self.view_row_count(st)? != 1 {
            return Ok(StayShape::Unmeasured);
        }
        // A First after earlier calls gives the same answer on two, three and ten rows (cells 91-129 of
        // corpus-pr2005:"TP FSP First Stay Tests"), so no row count is gated.
        Ok(measured_stay(name, host, open, from, host_before).unwrap_or(StayShape::Unmeasured))
    }

    /// The host `st` as the probe varies it, or `None` for a page type or state it does not measure: a page made read-only by
    /// CurrPage.Editable, and a Worksheet that denies both Editable and InsertAllowed.
    fn stay_host(&self, st: &St) -> Result<Option<StayHost>, Signal> {
        {
            let s = st.borrow();
            if s.editable_off || s.editable_set_later.is_some() {
                return Ok(None);
            }
        }
        let object = st.borrow().object as usize;
        let page_type = self.engine.object_facts[object].page_type.clone();
        let engine = self.engine();
        Ok(Some(match page_type {
            None => StayHost::NoPageType,
            Some(PageType::List) => StayHost::List,
            Some(PageType::Card) => StayHost::Card,
            Some(PageType::Document) => StayHost::Document,
            Some(PageType::ListPlus) => StayHost::ListPlus,
            Some(PageType::Worksheet) => match (
                flag_denied(&engine, object, "Editable")?,
                flag_denied(&engine, object, "InsertAllowed")?,
            ) {
                (false, false) => StayHost::Worksheet,
                (true, false) => StayHost::WorksheetReadOnly,
                (false, true) => StayHost::WorksheetNoInsert,
                (true, true) => return Ok(None),
            },
            _ => return Ok(None),
        }))
    }

    /// The stay is outside the measured cells in a way other than its host, open and earlier calls: on a host that finds its
    /// own rows (no cell's host declares OnFindRecord or OnNextRecord; neighbors Report_FindCard_*), from a new row, while a
    /// part waits for its refresh, after the host read the row of its part, or with a part outside them
    /// (`stay_part_unmeasured`; `parts_find`: a part that finds its own rows is measured).
    fn stay_unmeasured(&mut self, st: &St, before: &StayBefore, waiting: &[(usize, St)], parts_find: bool) -> bool {
        if self.finds_own_rows(st)
            || before.on_new
            || !waiting.is_empty()
            || !self.parts_waiting_refresh(st).is_empty()
            || st.borrow().lookup_left.host_followed()
        {
            return true;
        }
        // The probe's host triggers change no value a link reads and ask for no refresh; a stay whose triggers did is not
        // measured. Host code that refreshes a part leaves it waiting for its refresh, caught above (neighbor
        // HostUpdatesPart_FirstStays).
        if !Self::same_values(&self.link_values(st), &before.links) || st.borrow().refresh.asked() {
            return true;
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        self.kept_parts(st).into_iter().any(|(i, child)| {
            (!parts_find && self.finds_own_rows(&child))
                || self.stay_part_unmeasured(page.controls[i].part_link.as_ref(), &child)
        })
    }

    /// A stay shows on the parts of top-level `st` that a literal `Visible = false` leaves in (`part_eliminated`): one runs
    /// code when it reads a row, or `parts_left_first_row`. A host's own move leaves no codeless part off its first row: after
    /// a move back only a part with OnAfterGetCurrRecord stands on its last row (`populate_window_backwards`).
    fn parts_show_a_stay(&mut self, st: &St) -> Result<bool, Signal> {
        Ok(self.kept_parts(st).iter().any(|(_, c)| self.part_runs_code(c)) || self.parts_left_first_row(st)?)
    }

    /// Part `c` stands off the first row of its view, where a re-read would take it back. A part on a new line stands off it
    /// when its view holds a row (`page_view_has_rows`: a re-read leaves the new line, where BC keeps it:
    /// FSP_*_PartNewFirst `first linked` 0); one whose view holds none stays on its new line through a re-read (neighbor
    /// EmptyPartNew_FirstStays). A part that holds no row, or stands on the first row of a window read from the start (a
    /// one-row part after Next, or one the host's move re-read forward), would not move either.
    fn part_off_first_row(&mut self, c: &St) -> Result<bool, Signal> {
        if on_new_row(&c.borrow()) {
            return Ok(self.page_view_has_rows(c));
        }
        let key = self.row_key(&self.page_rec(c))?;
        let s = c.borrow();
        let on_first = s.window.from_start
            && s.cursor == Cursor::Row
            && s.window.first().is_some_and(|w| Self::same_key(&w.key, &key));
        Ok(!s.window.is_empty() && !on_first)
    }

    /// The parts of top-level `st` that a literal `Visible = false` leaves in and that the test moved: how (`part_moves`), and
    /// whether the part stands off the first row of its view (`part_off_first_row`).
    fn moved_parts(&mut self, st: &St) -> Result<Vec<(PartMoves, bool)>, Signal> {
        let mut moved = Vec::new();
        for (_, c) in self.kept_parts(st) {
            let moves = part_moves(&c.borrow());
            if moves != PartMoves::None {
                moved.push((moves, self.part_off_first_row(&c)?));
            }
        }
        Ok(moved)
    }

    /// How the test moved the parts (`moved_parts`) taken together: with Next only (any number of them), one of them onto a
    /// new line with New and none other (FSP_*_PartNewFirst move the linked part only), each with the same one call
    /// (`PartMoves::One`), not at all, or in another way.
    fn parts_moved(&mut self, st: &St) -> Result<PartMoves, Signal> {
        let moved = self.moved_parts(st)?;
        Ok(match moved[..] {
            [] => PartMoves::None,
            [(PartMoves::NewOnly, _)] => PartMoves::NewOnly,
            _ if moved.iter().all(|(m, _)| *m == PartMoves::NextOnly) => PartMoves::NextOnly,
            [(PartMoves::One(m), _), ..] if moved.iter().all(|(each, _)| *each == PartMoves::One(m)) => {
                PartMoves::One(m)
            }
            _ => PartMoves::Other,
        })
    }

    /// A part the test moved stands off the first row of its view (`moved_parts`).
    fn parts_left_first_row(&mut self, st: &St) -> Result<bool, Signal> {
        Ok(self.moved_parts(st)?.iter().any(|(_, off)| *off))
    }

    /// The open parts of top-level `st` that a literal `Visible = false` leaves in (`part_eliminated`), by control index.
    fn kept_parts(&self, st: &St) -> Vec<(usize, St)> {
        Self::open_parts_with_hidden(st)
            .into_iter()
            .filter(|(i, _)| !self.part_eliminated(st, *i))
            .collect()
    }

    /// Part `child` runs code when it reads a row: a page trigger of its own, a page extension or a subscriber.
    fn part_runs_code(&self, child: &St) -> bool {
        let engine = self.engine();
        !page_of(&engine, child).triggers.is_empty() || !self.unextended_unsubscribed(child)
    }

    /// Part `child` (linked by `link`) is outside the measured cells: of another page type, closed, changed or holding parts,
    /// on a new line other than by the test's one New, moved in a way no cell measures, or showing rows no cell measures.
    fn stay_part_unmeasured(&mut self, link: Option<&ir::PartLink>, child: &St) -> bool {
        let engine = self.engine();
        let part_type = engine.object_facts[child.borrow().object as usize].page_type_lower();
        if !matches!(part_type, "cardpart" | "listpart") {
            return true;
        }
        let moves = part_moves(&child.borrow());
        {
            let c = child.borrow();
            if !c.open || c.dirty || !c.parts.is_empty() || !c.hidden_parts.is_empty() {
                return true;
            }
        }
        if moves == PartMoves::NewOnly {
            return self.new_line_part_unmeasured(link, child, part_type);
        }
        // A part on a new line is measured only after the test's one New (`new_line_part_unmeasured`).
        if on_new_row(&child.borrow()) && self.page_view_has_rows(child) {
            return true;
        }
        // Moves with Next (FSP_*_PartNextFirst) and reads of a part are measured, and one First, Last, Previous, GoToKey or
        // GoToRecord of a ListPart (corpus-pr2005:"TP FSP First Stay Tests" cells 81-90 move the two ListParts only); other
        // moves, a write, a filter, an action or its own Update not.
        if moves == PartMoves::Other || (matches!(moves, PartMoves::One(_)) && part_type != "listpart") {
            return true;
        }
        part_changed(&child.borrow()) || Self::part_rows_unmeasured(link)
    }

    /// Part `child` (linked by `link`, of page type `part_type`), which the test moved onto its new line with one New, is
    /// outside FSP_*_PartNewFirst: there a linked ListPart with rows (FirstStayPartsPages.al "TP FSP Linked Part", linked by a
    /// field, without OnNewRecord) stands on that new line and the test made no call on it but the New and reads. The part is
    /// open, unchanged and holds no parts (`stay_part_unmeasured`).
    fn new_line_part_unmeasured(&mut self, link: Option<&ir::PartLink>, child: &St, part_type: &str) -> bool {
        // Another page type, a New that left the part without rows or off its new line, a part changed since, one not linked
        // by a field, or one that runs OnNewRecord.
        part_type != "listpart"
            || !on_new_row(&child.borrow())
            || !self.page_view_has_rows(child)
            || part_changed(&child.borrow())
            || link.is_none_or(|l| !l.entries.iter().any(|e| e.host_field().is_some()))
            || self.declares(child, "onnewrecord")
            || Self::part_rows_unmeasured(link)
    }

    /// Page `st` declares OnFindRecord or OnNextRecord.
    fn finds_own_rows(&self, st: &St) -> bool {
        self.declares(st, "onfindrecord") || self.declares(st, "onnextrecord")
    }

    /// The rows part `child` (linked by `link`) shows are outside the measured cells: its link has a provider or a filter term.
    fn part_rows_unmeasured(link: Option<&ir::PartLink>) -> bool {
        let Some(link) = link else {
            return false;
        };
        link.provider.is_some()
            || link.entries.iter().enumerate().any(|(k, e)| match e {
                ir::LinkEntry::Field(..) => false,
                ir::LinkEntry::Filter(..) => !link.consts.contains(&k),
                ir::LinkEntry::FieldFilter(..) => true,
            })
    }

    /// The host values the `field(...)` entries of the parts' links read, in control order (provider links read no host value).
    fn link_values(&self, st: &St) -> Vec<Value> {
        let fields = self.page_rec(st).borrow().fields.to_vec();
        self.link_values_of(st, &fields)
    }

    /// `link_values` read from the host row `fields`.
    fn link_values_of(&self, st: &St, fields: &[Value]) -> Vec<Value> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        page.controls
            .iter()
            .filter_map(|c| c.part_link.as_ref())
            .filter(|l| l.provider.is_none())
            .flat_map(|l| l.entries.iter().filter_map(|e| e.host_field()))
            .filter_map(|hf| fields.get(hf).cloned())
            .collect()
    }
}
