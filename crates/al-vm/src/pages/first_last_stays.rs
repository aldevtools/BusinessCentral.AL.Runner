//! TestPage `First()` and `Last()` of a top-level host with parts that land on the row the host already stands on (al-runner
//! issue 10369). No part runs a trigger and each part keeps the row it stands on; the host runs what its move runs for it
//! (`page_move`). Served through the assumption `first-last-stay-parts` (corpus probe testpage/parts/FirstStayParts.al) on the
//! measured hosts, parts and states; every other stay refuses. Entry points: `host_row_before` (the row and its state before
//! the call, for `test_page_op`) and `first_last_stayed` (after a stay, from `test_page_op`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// The host's row before a First, Last, GoToKey or GoToRecord, to tell a move from a stay, and what a stay is measured on.
pub(super) struct RowBefore {
    pub(super) key: Vec<Value>,
    dirty: bool,
    on_new: bool,
    /// The host values the parts' links read (`link_values`).
    links: Vec<Value>,
}

impl Session {
    /// The row top-level `st` stands on before `name`, when `name` is First, Last, GoToKey or GoToRecord on an open page with
    /// a source table and parts.
    pub(super) fn host_row_before(&self, st: &St, name: PageMethod) -> Result<Option<RowBefore>, Signal> {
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
        let (dirty, on_new) = {
            let s = st.borrow();
            (s.dirty, s.draft || s.cursor == Cursor::NewLine)
        };
        Ok(Some(RowBefore {
            key,
            dirty,
            on_new,
            links: self.link_values(st),
        }))
    }

    /// A First or Last of top-level `st` stayed on the row it stood on (`before`); `waiting` are the parts whose refresh
    /// waited before the call. On BC 29.1 no part runs a trigger, whatever its kind: a FactBox without a SourceTable and its
    /// OnAfterGetCurrRecordEvent subscriber, ListParts linked by the primary key, by another field, by a const term, with a
    /// SubPageView, with a SourceTableView of their own, hidden by a Visible expression, showing no row, without a link, and a
    /// sourced CardPart a page extension adds; and each part keeps its row (testpage/parts/FirstStayParts.al:93-283
    /// FSP_*_OpenViewFirst, FSP_*_OpenEditFirst `first log`; :633 FSP_List_PartNextFirst, :666 FSP_Card_PartNextFirst
    /// `first linked` 12, `first free` 2; :811 FSP_ListInfo_First; :831 FSP_CardLinked_First; :853 FSP_ListWide_FirstStays,
    /// :899 FSP_CardWide_FirstStays; :1012, :1038 FSP_*_EmptyFirst). Last that stays: on a List or Worksheet host (:305
    /// FSP_List_LastStays `last2 log`, :699 FSP_List_SingleRow, :944 FSP_ListWide_LastStays, :1064 FSP_Wks_LastStays,
    /// :1163 FSP_Wks_SingleRow); on the Card, Document and ListPlus host a second Last answers No (:340 FSP_Card_LastStays,
    /// :1097 FSP_Doc_LastStays, :1130 FSP_ListPlus_LastStays `last2 ok`) while after First it answers Yes (:727
    /// FSP_Card_SingleRow), so it refuses.
    /// A First after a SetValue on the host: the Card host saves the row (:755 FSP_Card_DirtyFirst `stored code` NEW), the List
    /// host does not (:783 FSP_List_DirtyFirst `stored code` P1), which is not built, so it refuses.
    pub(super) fn first_last_stayed(
        &mut self,
        st: &St,
        name: PageMethod,
        before: &RowBefore,
        waiting: &[(usize, St)],
    ) -> Result<(), Signal> {
        if let Some(why) = self.stay_unmeasured(st, name, before, waiting) {
            return unsupported(format!(
                "TestPage.{}() that stays on the row of a host with parts {why} (what the parts run is not pinned)",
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
        before: &RowBefore,
        waiting: &[(usize, St)],
    ) -> Option<&'static str> {
        // No PageType is a Card.
        let host_type = self.engine.object_facts[st.borrow().object as usize].page_type_lower();
        let card = matches!(host_type, "" | "card");
        let measured_host = match name {
            PageMethod::First => card || matches!(host_type, "list" | "document" | "listplus" | "worksheet"),
            _ => matches!(host_type, "list" | "worksheet"),
        };
        if !measured_host {
            return Some("on this page type");
        }
        if before.on_new {
            return Some("from a new row");
        }
        if before.dirty && !card {
            return Some("after a change of the row");
        }
        if !waiting.is_empty() || !self.parts_waiting_refresh(st).is_empty() {
            return Some("while a part waits for its refresh");
        }
        if st.borrow().lookup_left.host_followed() {
            return Some("after the host read the row of its part");
        }
        // The probe's host triggers change no value a link reads; a stay whose triggers did is not measured.
        if !Self::same_key(&self.link_values(st), &before.links) {
            return Some("after its triggers changed a value a part's link reads");
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        let parts: Vec<(usize, St)> = {
            let s = st.borrow();
            s.parts
                .iter()
                .chain(s.hidden_parts.iter().filter(|(_, c)| c.borrow().open))
                .cloned()
                .collect()
        };
        parts
            .iter()
            .filter(|(i, _)| !self.part_eliminated(st, *i))
            .find_map(|(i, child)| self.stay_part_unmeasured(page.controls[*i].part_link.as_ref(), child))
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
            if (c.draft || c.cursor == Cursor::NewLine) && !c.window.is_empty() {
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
        let engine = self.engine();
        let page = page_of(&engine, st);
        let rec = self.page_rec(st);
        let r = rec.borrow();
        page.controls
            .iter()
            .filter_map(|c| c.part_link.as_ref())
            .filter(|l| l.provider.is_none())
            .flat_map(|l| l.entries.iter().filter_map(|e| e.host_field()))
            .filter_map(|hf| r.fields.get(hf).cloned())
            .collect()
    }
}
