//! TestPage `First()` and `Last()` of a top-level host with parts that land on the row the host already stands on (al-runner
//! issue 10369). No part runs a trigger and each part keeps the row it stands on; the host runs what its move runs for it
//! (`page_move`). Served through the assumption `first-last-stay-parts` (corpus probe testpage/parts/FirstStayParts.al) on the
//! measured hosts, modes, parts and states when a part runs code; every other such stay refuses, and a stay over parts that
//! run no code re-reads every part as before (no trigger shows the read; only a part the test moved could). Entry points: `host_row_before` (the row and its state before
//! the call, for `test_page_op`) and `first_last_stayed` (after a stay, from `test_page_op`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_ir::PageType;

/// The host's row before a First, Last, GoToKey or GoToRecord, to tell a move from a stay.
pub(super) struct RowBefore {
    pub(super) key: Vec<Value>,
    /// What a stay of a First or Last is measured on, when a part runs code. A stay over parts that run no code re-reads them
    /// as before: no trigger shows the read (testpage/Y15ReapplyMarksSecondaryKey.al:269 passes through it).
    pub(super) stay: Option<StayBefore>,
}

/// The host's state before a First or Last over parts that run code.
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
    /// A First on a Card host whose change leaves the key and every value a part's link reads as stored.
    CardOutsideKeyAndLinks,
    /// Any other change.
    Other,
}

/// The page stands on a row that is not stored yet, or on the new line.
fn on_new_row(s: &PageState) -> bool {
    s.draft || s.cursor == Cursor::NewLine
}

/// The parts of top-level `st` a stay is measured on: the visible ones and the open hidden ones.
fn stay_parts(st: &St) -> Vec<(usize, St)> {
    let s = st.borrow();
    s.parts
        .iter()
        .chain(s.hidden_parts.iter().filter(|(_, c)| c.borrow().open))
        .cloned()
        .collect()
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
        let stay = if matches!(name, PageMethod::First | PageMethod::Last) && self.parts_run_code(st) {
            Some(self.stay_before(st, name, &key)?)
        } else {
            None
        };
        Ok(Some(RowBefore { key, stay }))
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
            && self.is_card(st)
            && self.change_outside_key_and_links(st, key)?
        {
            RowChange::CardOutsideKeyAndLinks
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
    /// (`draft.rs`); one retyped to the key of the stored row First lands on stays and refuses here.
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
    /// sourced CardPart a page extension adds; and each part keeps its row (testpage/parts/FirstStayParts.al:93-283
    /// FSP_*_OpenViewFirst, FSP_*_OpenEditFirst `first log`; :633 FSP_List_PartNextFirst, :666 FSP_Card_PartNextFirst
    /// `first linked` 12, `first free` 2; :811 FSP_ListInfo_First; :831 FSP_CardLinked_First; :853 FSP_ListWide_FirstStays,
    /// :899 FSP_CardWide_FirstStays; :1012, :1038 FSP_*_EmptyFirst). What the host did before does not matter: a GoToKey, a
    /// filter, an action or a Next and Previous that came back (:375 FSP_List_GoToKeyFirst, :412 FSP_Card_GoToKeyFirst, :449
    /// FSP_List_FilterFirst, :490 FSP_Card_FilterFirst, :531 FSP_List_ActionFirst, :553 FSP_Card_ActionFirst, :575
    /// FSP_List_NextPrevFirst, :604 FSP_Card_NextPrevFirst, :977 FSP_CardWide_NextFirst `first log`). Last that stays: on a
    /// List host (:305 FSP_List_LastStays `last2 log`, :699 FSP_List_SingleRow, :944 FSP_ListWide_LastStays); the Worksheet
    /// host runs its own triggers through a new line there (:1064 FSP_Wks_LastStays `last2 log`, :1163 FSP_Wks_SingleRow
    /// `last log`), which is not built, so it refuses; on the Card, Document and ListPlus host a second Last answers No (:340
    /// FSP_Card_LastStays, :1097 FSP_Doc_LastStays, :1130 FSP_ListPlus_LastStays `last2 ok`) while after First it answers Yes
    /// (:727 FSP_Card_SingleRow), so it refuses. Every cell opens its host with OpenView but for First on the List and Card
    /// host opened with OpenEdit (:261 FSP_List_OpenEditFirst, :283 FSP_Card_OpenEditFirst); other modes refuse.
    /// A First after a SetValue on the host: the Card host (PageType = Card, as measured) saves the row (:755 FSP_Card_DirtyFirst `stored code` NEW, a field
    /// outside the key that no link reads, so a change of the key or of a value a link reads refuses), the List host does not
    /// (:783 FSP_List_DirtyFirst `stored code` P1), which is not built, so it refuses.
    pub(super) fn first_last_stayed(
        &mut self,
        st: &St,
        name: PageMethod,
        before: &StayBefore,
        waiting: &[(usize, St)],
    ) -> Result<(), Signal> {
        if let Some(why) = self.stay_unmeasured(st, name, before, waiting) {
            return unsupported(format!(
                "TestPage.{}() that stays on the row of a host with parts {why} (not measured)",
                name.name()
            ));
        }
        assume(Assumption::FirstLastStayParts);
        Ok(())
    }

    /// Why the stay is outside the measured cells, or `None` when it is measured.
    fn stay_unmeasured(
        &self,
        st: &St,
        name: PageMethod,
        before: &StayBefore,
        waiting: &[(usize, St)],
    ) -> Option<&'static str> {
        let object = st.borrow().object as usize;
        let measured_modes: &[PageMode] = match (name, &self.engine.object_facts[object].page_type) {
            (PageMethod::First, Some(PageType::Card | PageType::List)) => &[PageMode::View, PageMode::Edit],
            (PageMethod::First, Some(PageType::Document | PageType::ListPlus | PageType::Worksheet))
            | (PageMethod::Last, Some(PageType::List)) => &[PageMode::View],
            _ => return Some("on this page type"),
        };
        if !measured_modes.contains(&st.borrow().mode) {
            return Some("opened in this mode");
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
        // measured. Host code that refreshes a part leaves it waiting for its refresh, refused above (neighbor
        // HostUpdatesPart_FirstStays).
        if !Self::same_key(&self.link_values(st), &before.links) {
            return Some("after its triggers changed a value a part's link reads");
        }
        if st.borrow().refresh.asked() {
            return Some("after its triggers asked for a refresh");
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        stay_parts(st)
            .iter()
            .filter(|(i, _)| !self.part_eliminated(st, *i))
            .find_map(|(i, child)| self.stay_part_unmeasured(page.controls[*i].part_link.as_ref(), child))
    }

    /// Some part of top-level `st` that its AccessByPermission keeps runs code when it reads a row.
    fn parts_run_code(&self, st: &St) -> bool {
        stay_parts(st)
            .iter()
            .any(|(i, c)| !self.part_eliminated(st, *i) && self.part_runs_code(c))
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
            // Moves and reads of a part are measured (FSP_*_PartNextFirst); a write, a filter, an action or its own Update not.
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
