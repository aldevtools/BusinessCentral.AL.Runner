//! TestPage `First()` and `Last()` of a top-level host with parts that land on the row the host already stands on (al-runner
//! issue 10369). No part runs a trigger and each part keeps the row it stands on; the host runs what its move runs for it
//! (`page_move`). Served through the assumption `first-last-stay-parts` (corpus probe testpage/parts/FirstStayParts.al) on the
//! measured hosts, opens, parts and states when a part runs code or the test moved a part; a measured stay whose result is
//! not built (a Last on a host other than a List, a First after a SetValue on a List host) refuses. Any other stay re-reads every part
//! as before, as main did, unless the test moved a part: the re-read would take it back to its first row where BC keeps it
//! (FSP_List_PartNextFirst `first linked` 12), so that stay refuses. A stay over parts that run no code and that the test did
//! not move re-reads them too, which shows neither in a trigger nor in a row (testpage/Y15ReapplyMarksSecondaryKey.al:269
//! passes through it). Entry points: `host_row_before` (the row and its state before the call, for `test_page_op`) and
//! `first_last_stayed` (after a stay, from `test_page_op`).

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
    /// A First on a Card or List host whose change leaves the key and every value a part's link reads as stored.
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
    /// With Next only, as measured (FirstStayParts.al FSP_List_PartNextFirst, FSP_Card_PartNextFirst).
    NextOnly,
    /// With another method, or the calls were too many to keep.
    Other,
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
            Some(self.stay_before(st, name, &key)?)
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

    /// What a stay of `name` (First or Last) on the row `key` of `st` is measured on.
    fn stay_before(&mut self, st: &St, name: PageMethod, key: &[Value]) -> Result<StayBefore, Signal> {
        let (dirty, on_new) = {
            let s = st.borrow();
            (s.dirty, on_new_row(&s))
        };
        let change = if !dirty {
            RowChange::Unchanged
        } else if name == PageMethod::First
            && !on_new
            && matches!(self.host_type(st), PageType::Card | PageType::List)
            && self.change_outside_key_and_links(st, key)?
        {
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
    /// assumption, by test: FSP_*_OpenViewFirst, FSP_*_OpenEditFirst `first log`; FSP_List_PartNextFirst,
    /// FSP_Card_PartNextFirst `first linked` 12, `first free` 2; FSP_ListInfo_First; FSP_CardLinked_First;
    /// FSP_ListWide_FirstStays, FSP_CardWide_FirstStays; FSP_*_EmptyFirst), whether or not the part runs code: a part runs
    /// nothing either way, and the row it keeps does not depend on it. A part the test moved with Next keeps the row it moved
    /// to (`first linked` 12); other moves of a part are not measured. What the host did before does not matter: an action or
    /// a Next and Previous that came back (FSP_*_ActionFirst, FSP_*_NextPrevFirst, FSP_CardWide_NextFirst `first log`); a
    /// GoToKey or a filter too on BC (FSP_*_GoToKeyFirst, FSP_*_FilterFirst), though here those fail before the First, as on
    /// main (al-runner issue 10391). Last that stays: on a List host (FSP_List_LastStays
    /// `last2 log`, FSP_List_SingleRow, FSP_ListWide_LastStays); the Worksheet host runs its own triggers through a new line
    /// there (FSP_Wks_LastStays `last2 log`, FSP_Wks_SingleRow `last log`), which is not built and refuses; on the Card,
    /// Document and ListPlus host a second Last answers No (FSP_Card_LastStays, FSP_Doc_LastStays, FSP_ListPlus_LastStays
    /// `last2 ok`) while after First it answers Yes (FSP_Card_SingleRow), which is not built either and refuses. Every cell opens its host with the
    /// test's own OpenView but for First on the List and Card host opened with OpenEdit (FSP_List_OpenEditFirst,
    /// FSP_Card_OpenEditFirst). A First after a SetValue on the host: the Card host (PageType = Card, as
    /// measured) saves the row (FSP_Card_DirtyFirst `stored code` NEW, a field outside the key that no link reads, so a change
    /// of the key or of a value a link reads is not measured), the List host does not (FSP_List_DirtyFirst `stored code` P1),
    /// which is not built and refuses. A page without a PageType is a Card page.
    ///
    /// Returns whether the stay was served. A measured stay whose result is not built refuses. Any other stay re-reads the parts as main did (`false`), unless the test moved a
    /// part, which the re-read would take back to its first row where BC keeps it: that stay refuses.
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

    /// Whether the stay is measured, measured with a result that is not built (main's re-read gives another one, so it
    /// refuses), or not measured.
    fn stay_shape(
        &self,
        st: &St,
        name: PageMethod,
        before: &StayBefore,
        waiting: &[(usize, St)],
    ) -> Result<StayShape, Signal> {
        if let Some(why) = self.stay_unmeasured(st, name, before, waiting) {
            return Ok(StayShape::Unmeasured(why));
        }
        Ok(match (name, self.host_type(st)) {
            // The probe's Worksheet host offers a new line; one that cannot insert or edit is not measured.
            (PageMethod::Last, PageType::Worksheet) if self.denies_new_line(st)? => {
                StayShape::Unmeasured("on a Worksheet host that cannot insert or edit")
            }
            (PageMethod::Last, PageType::Worksheet) => {
                StayShape::NotBuilt("on a Worksheet host, which runs its own triggers through a new line")
            }
            (PageMethod::Last, PageType::Card | PageType::Document | PageType::ListPlus) => StayShape::NotBuilt(
                "on this page type, where Last answers No after a Last and runs the host after a First",
            ),
            (PageMethod::First, PageType::List) if before.change == RowChange::OutsideKeyAndLinks => {
                StayShape::NotBuilt("after a SetValue on a List host, which does not save the row")
            }
            _ => StayShape::Measured,
        })
    }

    /// Top-level `st` cannot show a new line: its page denies InsertAllowed or Editable.
    fn denies_new_line(&self, st: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let not_editable = engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("Editable") && v.trim().eq_ignore_ascii_case("false"));
        Ok(not_editable || flag_denied(&engine, object, "InsertAllowed")?)
    }

    /// The PageType of `st`; a page without one is a Card page.
    fn host_type(&self, st: &St) -> PageType {
        let facts = &self.engine.object_facts[st.borrow().object as usize];
        facts.page_type.clone().unwrap_or(PageType::Card)
    }

    /// Why the stay is outside the measured cells, or `None` when it is measured.
    fn stay_unmeasured(
        &self,
        st: &St,
        name: PageMethod,
        before: &StayBefore,
        waiting: &[(usize, St)],
    ) -> Option<&'static str> {
        let measured_opens: &[fn(&PageState) -> bool] = match (name, self.host_type(st)) {
            (PageMethod::First, PageType::Card | PageType::List) => {
                &[PageState::test_open_view, PageState::test_open_edit]
            }
            (PageMethod::First, PageType::Document | PageType::ListPlus | PageType::Worksheet)
            | (
                PageMethod::Last,
                PageType::List | PageType::Card | PageType::Document | PageType::ListPlus | PageType::Worksheet,
            ) => &[PageState::test_open_view],
            _ => return Some("on this page type"),
        };
        {
            let s = st.borrow();
            if s.lookup || s.mode_switched_since_open || !measured_opens.iter().any(|opened| opened(&s)) {
                return Some("opened in this way");
            }
        }
        if before.on_new {
            return Some("from a new row");
        }
        if before.change == RowChange::Other {
            return Some("after a change of the row");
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
        Self::open_parts_with_hidden(st)
            .iter()
            .filter(|(i, _)| !self.part_eliminated(st, *i))
            .find_map(|(i, child)| self.stay_part_unmeasured(page.controls[*i].part_link.as_ref(), child))
    }

    /// A stay shows on the parts of top-level `st` that a literal `Visible = false` leaves in (`part_eliminated`): one runs
    /// code when it reads a row, or the test moved one, which a re-read would take back to its first row.
    fn parts_show_a_stay(&self, st: &St) -> bool {
        self.kept_parts(st)
            .iter()
            .any(|c| self.part_runs_code(c) || part_moves(&c.borrow()) != PartMoves::None)
    }

    /// The test moved a part of top-level `st` that a literal `Visible = false` leaves in.
    fn parts_moved(&self, st: &St) -> bool {
        self.kept_parts(st)
            .iter()
            .any(|c| part_moves(&c.borrow()) != PartMoves::None)
    }

    /// The open parts of top-level `st` that a literal `Visible = false` leaves in (`part_eliminated`).
    fn kept_parts(&self, st: &St) -> Vec<St> {
        Self::open_parts_with_hidden(st)
            .into_iter()
            .filter(|(i, _)| !self.part_eliminated(st, *i))
            .map(|(_, c)| c)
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
