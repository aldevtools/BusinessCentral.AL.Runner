//! TestPage `First()` and `Last()` of a top-level host with parts that land on the row the host already stands on (al-runner
//! issue 10369). No part runs a trigger and each part keeps the row it stands on; the host runs what its move runs for it
//! (`page_move`). The stays the probe testpage/parts/FirstStayParts.al measures are one table (`measured_stay`): a stay
//! with BC's answer built is served through the assumption `first-last-stay-parts`; one whose answer is not built (a Last
//! after a Last on a host other than a List or a Worksheet without a new line; a Last on a host that shows a new line, a
//! Worksheet or a List opened with OpenEdit; a First after a SetValue that does not save) refuses. The probe measures a
//! Last only as the first call, after one Last or after one First. Any
//! other stay re-reads every part as main did, unless a part the test moved stands off its first row: the re-read would take
//! it back where BC keeps it (FSP_List_PartNextFirst `first linked` 12; a part on a new line, FSP_List_PartNewFirst `first
//! linked` 0), so that stay refuses. A measured stay over parts that
//! run no code and that stand where the test left them re-reads them, which shows neither in a trigger nor in a row
//! (testpage/Y15ReapplyMarksSecondaryKey.al:269 passes through it); one whose answer is not built refuses there too. Entry
//! points: `host_row_before` (the row and its state before the call, for `test_page_op`) and `first_last_stayed` (after a
//! stay, from `test_page_op`).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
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
    /// Measured and served.
    Measured,
    /// Measured, with a result that is not built: it refuses.
    NotBuilt(&'static str),
    /// Not measured: it re-reads the parts as main did, or refuses when that would move a part the test moved.
    Unmeasured(&'static str),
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
    /// With another method, or the calls were too many to keep.
    Other,
}

/// The host's calls before the running First or Last, reads and the open aside (`host_before`).
#[derive(Clone, Copy, PartialEq)]
enum HostBefore {
    /// None (FSP_*_SingleRowLast: Last as the first call on the one row; `stay_shape` takes no other first-call Last).
    NoCall,
    /// One Last, which moved or stayed (FSP_*_LastStays: Last moves to the last row, Last again stays; FSP_*_SingleRowLast:
    /// Last on the one row, Last again).
    Last,
    /// One First that stayed (FSP_*_OpenViewFirst `first2 log`; FSP_*_SingleRow: First, then Last on the one row).
    FirstStayed,
    /// One action (FSP_*_ActionFirst).
    Action,
    /// Next, then Previous (FSP_*_NextPrevFirst).
    NextPrevious,
    /// Next, then First (FSP_CardWide_NextFirst).
    NextFirst,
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
    /// A SetValue changed a host field outside the key and the values the links read.
    SetValue,
}

/// BC's answer at a stay the probe measures (testpage/parts/FirstStayParts.al, by test), or `None` when it measures none.
/// The answer is built (`Measured`) where no part runs a trigger, each part keeps its row and the host runs what its move
/// runs (`page_move`); otherwise `NotBuilt`.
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
        // After a First that stayed: FSP_*_OpenViewFirst, FSP_NoType_OpenViewFirst `first2 log`.
        (PageMethod::First, List | Card | Document | ListPlus | Worksheet | NoPageType, View, Nothing)
            if before == HostBefore::FirstStayed =>
        {
            StayShape::Measured
        }
        // After other calls: FSP_*_ActionFirst (an action), FSP_*_NextPrevFirst (Next, Previous), FSP_CardWide_NextFirst (Next,
        // First), FSP_List_SingleRowLast (Last, Last).
        (PageMethod::First, List | Card, View, Nothing)
            if matches!(
                (host, before),
                (_, HostBefore::Action | HostBefore::NextPrevious)
                    | (Card, HostBefore::NextFirst)
                    | (List, HostBefore::LastLast)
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
        // The part stays on its new line and nothing is inserted: FSP_List_PartNewFirst, FSP_Card_PartNewFirst
        // `first linked` 0, `stored children` 2, the host's first call.
        (PageMethod::First, List | Card, Edit, PartNew) if before == HostBefore::NoCall => StayShape::Measured,
        // The row is saved: FSP_Card_DirtyFirst, FSP_NoType_DirtyFirst (SetValue, First), FSP_Doc_DirtyFirst,
        // FSP_ListPlus_DirtyFirst (First, SetValue, First) `stored code` NEW.
        (PageMethod::First, Card | NoPageType, Edit, SetValue) if before == HostBefore::SetValue => StayShape::Measured,
        (PageMethod::First, Document | ListPlus, Edit, SetValue) if before == HostBefore::FirstStayedSetValue => {
            StayShape::Measured
        }
        // FSP_List_DirtyFirst, FSP_List_ViewDirtyFirst (SetValue, First), FSP_Wks_DirtyFirst (First, SetValue, First)
        // `stored code` P1 while the page shows NEW.
        (PageMethod::First, List | Worksheet, View | Edit, SetValue)
            if matches!(
                (host, open, before),
                (List, _, HostBefore::SetValue) | (Worksheet, Edit, HostBefore::FirstStayedSetValue)
            ) =>
        {
            StayShape::NotBuilt("after a SetValue on a List or Worksheet host, which does not save the row")
        }
        // Every Last the probe measures is the first call or follows one Last or one First. On a List: FSP_List_LastStays,
        // FSP_ListWide_LastStays, FSP_List_SingleRowLast `last2 log` and FSP_List_PartNextLast `last linked` 32 after a Last;
        // FSP_List_SingleRow `last log` after a First; FSP_List_SingleRowLast `last log` as the first call. On a Worksheet
        // that shows no new line: FSP_WksNoInsert_LastStays, FSP_WksReadOnly_LastStays `last2 log` after a Last,
        // FSP_WksNoInsert_SingleRow `last log` after a First.
        (PageMethod::Last, List, View, Nothing)
            if matches!(before, HostBefore::NoCall | HostBefore::Last | HostBefore::FirstStayed) =>
        {
            StayShape::Measured
        }
        (PageMethod::Last, WorksheetNoInsert, View, Nothing)
            if matches!(before, HostBefore::Last | HostBefore::FirstStayed) =>
        {
            StayShape::Measured
        }
        (PageMethod::Last, WorksheetReadOnly, View, Nothing) | (PageMethod::Last, List, View, PartNext)
            if before == HostBefore::Last =>
        {
            StayShape::Measured
        }
        // Through the new line: FSP_Wks_LastStays, FSP_Wks_EditLastStays, FSP_Wks_SingleRowLast, FSP_Wks_EditSingleRowLast
        // `last2 log` after a Last; FSP_Wks_SingleRow `last log` after a First; FSP_Wks_SingleRowLast,
        // FSP_Wks_EditSingleRowLast, FSP_List_EditSingleRowLast `last log` as the first call (a List opened with OpenEdit
        // measures a Last after a Last only after one that stayed, FSP_List_EditSingleRowLast `last2 log`, which the refusal
        // of the first Last never reaches).
        (PageMethod::Last, Worksheet | List, View | Edit, Nothing)
            if matches!(
                (host, open, before),
                (Worksheet, _, HostBefore::Last | HostBefore::NoCall)
                    | (Worksheet, View, HostBefore::FirstStayed)
                    | (List, Edit, HostBefore::NoCall)
            ) =>
        {
            StayShape::NotBuilt(NEW_LINE_LAST_NOT_BUILT)
        }
        // No after a Last that moved or stayed: FSP_Card_LastStays, FSP_Doc_LastStays, FSP_ListPlus_LastStays,
        // FSP_NoType_LastStays, FSP_*_EditLastStays, FSP_*_SingleRowLast and FSP_*_EditSingleRowLast `last2 ok`.
        (PageMethod::Last, Card | Document | ListPlus | NoPageType, View | Edit, Nothing)
            if before == HostBefore::Last =>
        {
            StayShape::NotBuilt(LAST_NOT_BUILT)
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

/// Why a measured Last after a Last on a Card, Document or ListPlus host or a host without a PageType refuses.
const LAST_NOT_BUILT: &str = "on this page type, where Last answers No after a Last";

/// Why a measured Last on a host that shows a new line refuses.
const NEW_LINE_LAST_NOT_BUILT: &str =
    "on a Worksheet host or a List host opened with OpenEdit, which runs its own triggers through a new line";

/// The host's calls before the running one (`pinned_shape::test_calls_but_reads`), the open aside; `after_stay` is
/// `StayBefore::after_stay`.
fn host_before(st: &St, after_stay: bool) -> HostBefore {
    let Some(calls) = super::pinned_shape::test_calls_but_reads(&st.borrow()) else {
        return HostBefore::Other;
    };
    let calls: Vec<TestCall> = calls
        .into_iter()
        .filter(|c| !matches!(c, TestCall::Page(PageMethod::OpenView | PageMethod::OpenEdit)))
        .collect();
    use PageMethod::{First, Invoke, Last, Next, Previous};
    use TestCall::{Other, Page, Write};
    match calls[..] {
        [_] => HostBefore::NoCall,
        [Page(Last), _] => HostBefore::Last,
        [Page(First), _] if after_stay => HostBefore::FirstStayed,
        [Other(Invoke), _] => HostBefore::Action,
        [Page(Next), Page(Previous), _] => HostBefore::NextPrevious,
        [Page(Next), Page(First), _] => HostBefore::NextFirst,
        [Page(Last), Page(Last), _] => HostBefore::LastLast,
        [Write(_), _] => HostBefore::SetValue,
        [Page(First), Write(_), _] if after_stay => HostBefore::FirstStayedSetValue,
        _ => HostBefore::Other,
    }
}

/// The page stands on a row that is not stored yet, or on the new line.
fn on_new_row(s: &PageState) -> bool {
    s.draft || s.cursor == Cursor::NewLine
}

/// Why a part the test or its own Update changed is outside the measured cells.
const PART_CHANGED: &str = "with a part the test or its own Update changed";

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
    if c.test_calls_overflow {
        return PartMoves::Other;
    }
    let mut moves = PartMoves::None;
    for call in &c.test_calls {
        match call {
            TestCall::Page(PageMethod::Next) if moves != PartMoves::NewOnly => moves = PartMoves::NextOnly,
            TestCall::Page(PageMethod::New) if moves == PartMoves::None => moves = PartMoves::NewOnly,
            TestCall::Page(
                PageMethod::Next
                | PageMethod::First
                | PageMethod::Last
                | PageMethod::Previous
                | PageMethod::GoToKey
                | PageMethod::GoToRecord
                | PageMethod::New,
            )
            | TestCall::Other(PageMethod::FindFirstField | PageMethod::FindNextField | PageMethod::FindPreviousField) =>
            {
                return PartMoves::Other;
            }
            _ => {}
        }
    }
    moves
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
    /// FSP_*_NextPrevFirst, FSP_CardWide_NextFirst `first log`); a GoToKey or a filter too on BC (FSP_*_GoToKeyFirst,
    /// FSP_*_FilterFirst), though here those fail before the First, as on main (al-runner issue 10391). A page without a
    /// PageType gives the Card host's values (FSP_NoType_*).
    ///
    /// Returns whether the stay was served; which stays are served, refused or re-read as main did (`false`) is the module
    /// comment's. A measured stay whose result is not built refuses whether or not a part runs code: its answer is the
    /// host's (FSP_Card_LastStays `last2 ok`).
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
        match self.stay_shape(st, name, before, waiting)? {
            StayShape::Measured if self.parts_show_a_stay(st)? => {
                assume(Assumption::FirstLastStayParts);
                Ok(true)
            }
            StayShape::NotBuilt(why) => unsupported(format!(
                "TestPage.{}() that stays on the row of a host with parts {why} (measured, not built)",
                name.name()
            )),
            StayShape::Unmeasured(why) if self.parts_left_first_row(st)? => unsupported(format!(
                "TestPage.{}() that stays on the row of a host with parts {why} (not measured), where a re-read would move a part the test moved",
                name.name()
            )),
            StayShape::Measured | StayShape::Unmeasured(_) => Ok(false),
        }
    }

    /// Whether the stay is measured (`measured_stay`), measured with a result that is not built (main's re-read gives
    /// another one, so it refuses), or not measured.
    fn stay_shape(
        &mut self,
        st: &St,
        name: PageMethod,
        before: &StayBefore,
        waiting: &[(usize, St)],
    ) -> Result<StayShape, Signal> {
        let Some(host) = self.stay_host(st)? else {
            return Ok(StayShape::Unmeasured("on this page type"));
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
                _ => return Ok(StayShape::Unmeasured("opened in this way")),
            }
        };
        if let Some(why) = self.stay_unmeasured(st, before, waiting) {
            return Ok(StayShape::Unmeasured(why));
        }
        let from = match (&before.change, self.parts_moved(st)?) {
            (RowChange::Unchanged, PartMoves::None) => StayFrom::Nothing,
            (RowChange::Unchanged, PartMoves::NextOnly) => StayFrom::PartNext,
            (RowChange::Unchanged, PartMoves::NewOnly) => StayFrom::PartNew,
            (RowChange::Unchanged, PartMoves::Other) => {
                return Ok(StayShape::Unmeasured("after moves of parts in another way"));
            }
            (RowChange::OutsideKeyAndLinks, PartMoves::None) => StayFrom::SetValue,
            (RowChange::OutsideKeyAndLinks, _) => {
                return Ok(StayShape::Unmeasured("after a SetValue and a move of a part"));
            }
            (RowChange::Other, _) => return Ok(StayShape::Unmeasured("after a change of the row")),
        };
        let host_before = host_before(st, before.after_stay);
        // Every Last the probe measures as the first call stays on a host with one row (FSP_*_SingleRowLast): on more rows it
        // stays only where the host's own code moved it to its last row, which no cell measures.
        if name == PageMethod::Last && host_before == HostBefore::NoCall && self.view_row_count(st)? != 1 {
            return Ok(StayShape::Unmeasured(
                "as the first call on a host with more than one row",
            ));
        }
        // Every First after earlier calls the probe measures stays on a host with three rows (FSP_*_OpenViewFirst `first2
        // log`, FSP_*_ActionFirst, FSP_*_NextPrevFirst, FSP_CardWide_NextFirst, FSP_*_DirtyFirst), but the List's after two
        // Lasts on its one row (FSP_List_SingleRowLast `first log`): on one row a Next or a Previous before it answers No.
        let measured_rows = if host_before == HostBefore::LastLast { 1 } else { 3 };
        if name == PageMethod::First && host_before != HostBefore::NoCall && self.view_row_count(st)? != measured_rows {
            return Ok(StayShape::Unmeasured(
                "after earlier calls on a host with a number of rows no cell measures",
            ));
        }
        Ok(
            measured_stay(name, host, open, from, host_before).unwrap_or(StayShape::Unmeasured(
                "on this page type after this open and these calls",
            )),
        )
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

    /// Why the stay is outside the measured cells in a way other than its host, open and earlier calls, or `None`.
    fn stay_unmeasured(&mut self, st: &St, before: &StayBefore, waiting: &[(usize, St)]) -> Option<&'static str> {
        if before.on_new {
            return Some("from a new row");
        }
        if !waiting.is_empty() || !self.parts_waiting_refresh(st).is_empty() {
            return Some("while a part waits for its refresh");
        }
        if st.borrow().lookup_left.host_followed() {
            return Some("after the host read the row of its part");
        }
        // The probe's host triggers change no value a link reads and ask for no refresh; a stay whose triggers did is not
        // measured. Host code that refreshes a part leaves it waiting for its refresh, caught above (neighbor
        // HostUpdatesPart_FirstStays).
        if !Self::same_values(&self.link_values(st), &before.links) {
            return Some("after its triggers changed a value a part's link reads");
        }
        if st.borrow().refresh.asked() {
            return Some("after its triggers asked for a refresh");
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        for (i, child) in self.kept_parts(st) {
            if let Some(why) = self.stay_part_unmeasured(page.controls[i].part_link.as_ref(), &child) {
                return Some(why);
            }
        }
        None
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
        let on_first = s.window_from_start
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
    /// new line with New and none other (FSP_*_PartNewFirst move the linked part only), not at all, or in another way.
    fn parts_moved(&mut self, st: &St) -> Result<PartMoves, Signal> {
        let moved = self.moved_parts(st)?;
        Ok(match moved[..] {
            [] => PartMoves::None,
            [(PartMoves::NewOnly, _)] => PartMoves::NewOnly,
            _ if moved.iter().all(|(m, _)| *m == PartMoves::NextOnly) => PartMoves::NextOnly,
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

    /// Why part `child` (linked by `link`) is outside the measured cells, or `None`.
    fn stay_part_unmeasured(&mut self, link: Option<&ir::PartLink>, child: &St) -> Option<&'static str> {
        let engine = self.engine();
        let part_type = engine.object_facts[child.borrow().object as usize].page_type_lower();
        if !matches!(part_type, "cardpart" | "listpart") {
            return Some("with a part of this page type");
        }
        let moves = part_moves(&child.borrow());
        {
            let c = child.borrow();
            if !c.open || c.dirty || !c.parts.is_empty() || !c.hidden_parts.is_empty() {
                return Some("with a part that is closed, changed or holds parts");
            }
        }
        if moves == PartMoves::NewOnly {
            return self.new_line_part_unmeasured(link, child, part_type);
        }
        // A part on a new line is measured only after the test's one New (`new_line_part_unmeasured`).
        if on_new_row(&child.borrow()) && self.page_view_has_rows(child) {
            return Some("with a part on a new line");
        }
        // Moves with Next and reads of a part are measured (FSP_*_PartNextFirst); other moves, a write, a filter, an action or
        // its own Update not.
        if moves == PartMoves::Other {
            return Some("with a part the test moved other than with Next");
        }
        if part_changed(&child.borrow()) {
            return Some(PART_CHANGED);
        }
        self.part_rows_unmeasured(link, child)
    }

    /// Why part `child` (linked by `link`, of page type `part_type`), which the test moved onto its new line with one New, is
    /// outside FSP_*_PartNewFirst: there a linked ListPart with rows (FirstStayPartsPages.al "TP FSP Linked Part", linked by a
    /// field, without OnNewRecord) stands on that new line and the test made no call on it but the New and reads. The part is
    /// open, unchanged and holds no parts (`stay_part_unmeasured`).
    fn new_line_part_unmeasured(
        &mut self,
        link: Option<&ir::PartLink>,
        child: &St,
        part_type: &str,
    ) -> Option<&'static str> {
        if part_type != "listpart" {
            return Some("with a part of this page type on a new line");
        }
        if !on_new_row(&child.borrow()) || !self.page_view_has_rows(child) {
            return Some("with a part a New left without rows or off its new line");
        }
        {
            let c = child.borrow();
            if part_changed(&c) {
                return Some(PART_CHANGED);
            }
            if link.is_none_or(|l| !l.entries.iter().any(|e| e.host_field().is_some())) {
                return Some("with a part not linked by a field on a new line");
            }
        }
        if self.declares(child, "onnewrecord") {
            return Some("with a part that runs OnNewRecord on a new line");
        }
        self.part_rows_unmeasured(link, child)
    }

    /// Why the rows part `child` (linked by `link`) shows are outside the measured cells: it finds them itself, or its link
    /// has a provider or a filter term.
    fn part_rows_unmeasured(&self, link: Option<&ir::PartLink>, child: &St) -> Option<&'static str> {
        if self.declares(child, "onfindrecord") || self.declares(child, "onnextrecord") {
            return Some("with a part that finds its own rows");
        }
        let link = link?;
        if link.provider.is_some() {
            return Some("with a part linked through a provider");
        }
        let unmeasured_entry = link.entries.iter().enumerate().any(|(k, e)| match e {
            ir::LinkEntry::Field(..) => false,
            ir::LinkEntry::Filter(..) => !link.consts.contains(&k),
            ir::LinkEntry::FieldFilter(..) => true,
        });
        unmeasured_entry.then_some("with a part linked by a filter term")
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
