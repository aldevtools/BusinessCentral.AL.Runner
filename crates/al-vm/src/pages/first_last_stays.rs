//! TestPage `First()` and `Last()` of a top-level host with parts that land on the row the host already stands on (al-runner
//! issue 10369). No part runs a trigger and each part keeps the row it stands on; the host runs what its move runs for it
//! (`page_move`). The stays the probe testpage/parts/FirstStayParts.al measures are one table (`measured_stay`): a stay
//! with BC's answer built is served through the assumption `first-last-stay-parts`; one whose answer is not built (a Last on
//! a host other than a List or a Worksheet without a new line, a First after a SetValue that does not save) refuses. Any
//! other stay re-reads every part as main did, unless the test moved a part: the re-read would take it back to its first row
//! where BC keeps it (FSP_List_PartNextFirst `first linked` 12), so that stay refuses. A stay over parts that run no code and
//! that the test did not move re-reads them too, which shows neither in a trigger nor in a row
//! (testpage/Y15ReapplyMarksSecondaryKey.al:269 passes through it). Entry points: `host_row_before` (the row and its state
//! before the call, for `test_page_op`) and `first_last_stayed` (after a stay, from `test_page_op`).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_ir::PageType;

/// The host's row before a First, Last, GoToKey or GoToRecord, to tell a move from a stay.
pub(super) struct RowBefore {
    pub(super) key: Vec<Value>,
    /// What a stay of a First or Last is measured on, when a part runs code or the test moved a part.
    pub(super) stay: Option<StayBefore>,
}

/// The host's state before a First or Last over parts of which one runs code or was moved by the test.
pub(super) struct StayBefore {
    change: RowChange,
    on_new: bool,
    /// The host values the parts' links read (`link_values`).
    links: Vec<Value>,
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

/// How the test moved a part since it opened.
#[derive(PartialEq)]
enum PartMoves {
    None,
    /// With Next only, as measured (FirstStayParts.al FSP_*_PartNextFirst, FSP_*_EditPartNextFirst,
    /// FSP_List_PartNextLast).
    NextOnly,
    /// With another method, or the calls were too many to keep.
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
    /// A SetValue changed a host field outside the key and the values the links read.
    SetValue,
}

/// BC's answer at a stay the probe measures (testpage/parts/FirstStayParts.al, by test), or `None` when it measures none.
/// The answer is built (`Measured`) where no part runs a trigger, each part keeps its row and the host runs what its move
/// runs (`page_move`); otherwise `NotBuilt`.
fn measured_stay(call: PageMethod, host: StayHost, open: StayOpen, from: StayFrom) -> Option<StayShape> {
    use StayFrom::*;
    use StayHost::*;
    use StayOpen::*;
    Some(match (call, host, open, from) {
        // FSP_*_OpenViewFirst, FSP_List_OpenEditFirst, FSP_Card_OpenEditFirst, FSP_Card_EditSingleRow, the first First of
        // FSP_Wks_DirtyFirst, FSP_Doc_DirtyFirst, FSP_ListPlus_DirtyFirst, FSP_WksNoInsert_SingleRow `first log`.
        (PageMethod::First, List | Card | Document | ListPlus | Worksheet, View | Edit, Nothing)
        | (PageMethod::First, WorksheetNoInsert, View, Nothing) => StayShape::Measured,
        // FSP_List_PartNextFirst, FSP_Card_PartNextFirst `first linked` 12, `first free` 2; FSP_Doc_PartNextFirst,
        // FSP_ListPlus_PartNextFirst, FSP_Wks_PartNextFirst, FSP_List_EditPartNextFirst, FSP_Card_EditPartNextFirst.
        (PageMethod::First, List | Card | Document | ListPlus | Worksheet, View, PartNext)
        | (PageMethod::First, List | Card, Edit, PartNext) => StayShape::Measured,
        // The row is saved: FSP_Card_DirtyFirst, FSP_Doc_DirtyFirst, FSP_ListPlus_DirtyFirst `stored code` NEW.
        (PageMethod::First, Card | Document | ListPlus, Edit, SetValue) => StayShape::Measured,
        // FSP_List_DirtyFirst, FSP_List_ViewDirtyFirst, FSP_Wks_DirtyFirst `stored code` P1 while the page shows NEW.
        (PageMethod::First, List, View | Edit, SetValue) | (PageMethod::First, Worksheet, Edit, SetValue) => {
            StayShape::NotBuilt("after a SetValue on a List or Worksheet host, which does not save the row")
        }
        // FSP_List_LastStays, FSP_List_SingleRow, FSP_ListWide_LastStays `last2 log`; FSP_WksNoInsert_LastStays,
        // FSP_WksReadOnly_LastStays, FSP_WksNoInsert_SingleRow; FSP_List_PartNextLast `last linked` 32.
        (PageMethod::Last, List | WorksheetNoInsert | WorksheetReadOnly, View, Nothing)
        | (PageMethod::Last, List, View, PartNext) => StayShape::Measured,
        // FSP_Wks_LastStays, FSP_Wks_EditLastStays `last2 log`, FSP_Wks_SingleRow `last log`.
        (PageMethod::Last, Worksheet, View | Edit, Nothing) => {
            StayShape::NotBuilt("on a Worksheet host, which runs its own triggers through a new line")
        }
        // FSP_Card_LastStays, FSP_Doc_LastStays, FSP_ListPlus_LastStays, FSP_*_EditLastStays `last2 ok` No;
        // FSP_Card_SingleRow, FSP_Card_EditSingleRow `last ok` Yes and `last log` H.AGR1;H.AGCR1;.
        (PageMethod::Last, Card | Document | ListPlus, View | Edit, Nothing) => {
            StayShape::NotBuilt("on this page type, where Last answers No after a Last and runs the host after a First")
        }
        _ => return None,
    })
}

/// The page stands on a row that is not stored yet, or on the new line.
fn on_new_row(s: &PageState) -> bool {
    s.draft || s.cursor == Cursor::NewLine
}

/// How the test moved part `c` since it opened (`test_calls`).
fn part_moves(c: &PageState) -> PartMoves {
    if c.test_calls_overflow {
        return PartMoves::Other;
    }
    let mut moves = PartMoves::None;
    for call in &c.test_calls {
        match call {
            TestCall::Page(PageMethod::Next) => moves = PartMoves::NextOnly,
            TestCall::Page(
                PageMethod::First
                | PageMethod::Last
                | PageMethod::Previous
                | PageMethod::GoToKey
                | PageMethod::GoToRecord,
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
        let stay = if matches!(name, PageMethod::First | PageMethod::Last) && self.parts_show_a_stay(st) {
            Some(self.stay_before(st, &key)?)
        } else {
            None
        };
        Ok(Some(RowBefore { key, stay }))
    }

    /// `before` when `st` stands on that row again after the move.
    pub(super) fn stayed_on<'a>(
        &self,
        st: &St,
        before: Option<&'a RowBefore>,
    ) -> Result<Option<&'a RowBefore>, Signal> {
        Ok(match before {
            Some(b) if Self::same_key(&self.row_key(&self.page_rec(st))?, &b.key) => Some(b),
            _ => None,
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
        Ok(Self::same_key(&self.link_values_of(st, &stored), &self.link_values(st)))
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
    /// PageType is a Card page.
    ///
    /// Returns whether the stay was served. A measured stay whose result is not built refuses. Any other stay re-reads the
    /// parts as main did (`false`), unless the test moved a part, which the re-read would take back to its first row where BC
    /// keeps it: that stay refuses.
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
            StayShape::Measured => {
                assume(Assumption::FirstLastStayParts);
                Ok(true)
            }
            StayShape::NotBuilt(why) => unsupported(format!(
                "TestPage.{}() that stays on the row of a host with parts {why} (measured, not built)",
                name.name()
            )),
            StayShape::Unmeasured(why) if self.parts_moved(st) => unsupported(format!(
                "TestPage.{}() that stays on the row of a host with parts {why} (not measured), where a re-read would move a part the test moved",
                name.name()
            )),
            StayShape::Unmeasured(_) => Ok(false),
        }
    }

    /// Whether the stay is measured (`measured_stay`), measured with a result that is not built (main's re-read gives
    /// another one, so it refuses), or not measured.
    fn stay_shape(
        &self,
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
        let from = match (&before.change, self.parts_moved(st)) {
            (RowChange::Unchanged, false) => StayFrom::Nothing,
            (RowChange::Unchanged, true) => StayFrom::PartNext,
            (RowChange::OutsideKeyAndLinks, false) => StayFrom::SetValue,
            (RowChange::OutsideKeyAndLinks, true) => {
                return Ok(StayShape::Unmeasured("after a SetValue and a move of a part"));
            }
            (RowChange::Other, _) => return Ok(StayShape::Unmeasured("after a change of the row")),
        };
        Ok(measured_stay(name, host, open, from).unwrap_or(StayShape::Unmeasured(
            "on this page type after this open and these calls",
        )))
    }

    /// The host `st` as the probe varies it, or `None` for a page type it does not measure; a page without a PageType is a
    /// Card page.
    fn stay_host(&self, st: &St) -> Result<Option<StayHost>, Signal> {
        let object = st.borrow().object as usize;
        let page_type = self.engine.object_facts[object]
            .page_type
            .clone()
            .unwrap_or(PageType::Card);
        Ok(Some(match page_type {
            PageType::List => StayHost::List,
            PageType::Card => StayHost::Card,
            PageType::Document => StayHost::Document,
            PageType::ListPlus => StayHost::ListPlus,
            PageType::Worksheet if flag_denied(&self.engine(), object, "Editable")? => StayHost::WorksheetReadOnly,
            PageType::Worksheet if flag_denied(&self.engine(), object, "InsertAllowed")? => StayHost::WorksheetNoInsert,
            PageType::Worksheet => StayHost::Worksheet,
            _ => return Ok(None),
        }))
    }

    /// Why the stay is outside the measured cells in a way other than its host, open and earlier calls, or `None`.
    fn stay_unmeasured(&self, st: &St, before: &StayBefore, waiting: &[(usize, St)]) -> Option<&'static str> {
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
        if !Self::same_key(&self.link_values(st), &before.links) {
            return Some("after its triggers changed a value a part's link reads");
        }
        if st.borrow().refresh.asked() {
            return Some("after its triggers asked for a refresh");
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        self.kept_parts(st)
            .iter()
            .find_map(|(i, child)| self.stay_part_unmeasured(page.controls[*i].part_link.as_ref(), child))
    }

    /// A stay shows on the parts of top-level `st` that a literal `Visible = false` leaves in (`part_eliminated`): one runs
    /// code when it reads a row, or the test moved one, which a re-read would take back to its first row.
    fn parts_show_a_stay(&self, st: &St) -> bool {
        self.kept_parts(st)
            .iter()
            .any(|(_, c)| self.part_runs_code(c) || part_moves(&c.borrow()) != PartMoves::None)
    }

    /// The test moved a part of top-level `st` that a literal `Visible = false` leaves in.
    fn parts_moved(&self, st: &St) -> bool {
        self.kept_parts(st)
            .iter()
            .any(|(_, c)| part_moves(&c.borrow()) != PartMoves::None)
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
    fn stay_part_unmeasured(&self, link: Option<&ir::PartLink>, child: &St) -> Option<&'static str> {
        let part_type = self.engine.object_facts[child.borrow().object as usize].page_type_lower();
        if !matches!(part_type, "cardpart" | "listpart") {
            return Some("with a part of this page type");
        }
        {
            let c = child.borrow();
            if !c.open || c.dirty || !c.parts.is_empty() || !c.hidden_parts.is_empty() {
                return Some("with a part that is closed, changed or holds parts");
            }
            if on_new_row(&c) && !c.window.is_empty() {
                return Some("with a part on a new line");
            }
            // Moves with Next and reads of a part are measured (FSP_*_PartNextFirst); other moves, a write, a filter, an action
            // or its own Update not.
            if part_moves(&c) == PartMoves::Other {
                return Some("with a part the test moved other than with Next");
            }
            if c.part_kept_view.kept().is_some() || !c.part_kept_view.untouched_since_open() {
                return Some("with a part the test or its own Update changed");
            }
        }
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
