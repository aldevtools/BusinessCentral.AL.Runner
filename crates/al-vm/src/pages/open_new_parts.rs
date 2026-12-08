//! TestPage `OpenNew()` of a top-level List, Card, Document or ListPlus host whose part controls are the measured kinds
//! (`host_moves_quiet_parts.rs` `measured_part_controls`; al-runner issue 10448, from 10394). Probe testpage/parts/
//! FirstStayParts.al (open corpus pull request 2005) FSP_Card_NewLastStays, FSP_Doc_NewLastStays, FSP_ListPlus_NewLastStays
//! (cells 39-41) and FSP_List_NewDirtyFirst (cell 51), through the assumption `host-move-unlinked-parts-keep`. Every other
//! shape opens as main did. Entry points: `linked_list_part_of_new_host` (from `open/landing.rs`), `open_new_answer` (from
//! `first_last_stays.rs` `stay_answer_or_move`, before the call), `open_new_measured_host` (from `draft.rs`, as the new row is
//! stored).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_ir::PageType;

/// BC's answer to a First or Last on a measured host the test opened with OpenNew (`open_new_answer`).
#[derive(Clone, Copy, PartialEq, Debug)]
pub(super) enum OpenNewAnswer {
    /// No: the host keeps its new row and nothing runs.
    No,
    /// Yes, and nothing runs.
    Yes,
    /// The host's own move runs, and no part reads.
    HostMoves,
}

impl Session {
    /// Whether `st` is a ListPart linked by field terms whose host page is the cells' (`measured_part_controls`), top-level and
    /// opened by the test's OpenNew, standing on the new row it started and nobody stored yet: BC runs the part's
    /// OnAfterGetCurrRecord once on its blank row, after the host's (FSP_Card_NewLastStays, FSP_Doc_NewLastStays,
    /// FSP_ListPlus_NewLastStays `open log` `H.AGCR0;L.AGCR0;...`, FSP_List_NewDirtyFirst `H.AGCR0;S.AGCR;S.Sub;L.AGCR0;...`).
    pub(super) fn linked_list_part_of_new_host(&self, st: &St) -> bool {
        let Some((host, control)) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))
        else {
            return false;
        };
        let host_object = host.borrow().object as usize;
        let new_host = {
            let h = host.borrow();
            h.host.is_none()
                && h.opened_by_test
                && h.mode == PageMode::New
                && !h.modal
                && h.draft
                && !h.draft_stored
                && h.draft_from_open
        };
        let linked = page_of(&self.engine(), &host).controls[control]
            .part_link
            .as_ref()
            .is_some_and(|l| !l.entries.is_empty());
        let measured = new_host
            && linked
            && self.has_repeater(st)
            && matches!(
                self.engine.object_facts[host_object].page_type,
                Some(PageType::List | PageType::Card | PageType::Document | PageType::ListPlus)
            )
            && self.measured_part_controls(host_object);
        if measured {
            assume(Assumption::HostMoveUnlinkedPartsKeep);
        }
        measured
    }

    /// BC's answer to the test's First or Last `name` on a host the test opened with OpenNew whose new row was not left
    /// (`OpenNewAnswer`), or `None` for any other call or shape (main's way).
    pub(super) fn open_new_answer(&mut self, st: &St, name: PageMethod) -> Result<Option<OpenNewAnswer>, Signal> {
        if !matches!(name, PageMethod::First | PageMethod::Last) || !self.open_new_measured_host(st) {
            return Ok(None);
        }
        use PageMethod::{First, Last};
        use TestCall::{Page, Write};
        let calls = super::pinned_shape::test_calls_but_reads(&st.borrow());
        let (card, list) = {
            let object = st.borrow().object as usize;
            let page_type = self.engine.object_facts[object].page_type.clone();
            (
                matches!(
                    page_type,
                    Some(PageType::Card | PageType::Document | PageType::ListPlus)
                ),
                page_type == Some(PageType::List),
            )
        };
        let (new_row, stored_by_part, dirty) = {
            let s = st.borrow();
            (
                s.draft && !s.draft_stored && s.draft_from_open,
                s.host_stored_blank_key && s.draft_from_open,
                s.dirty,
            )
        };
        let answer = match calls.as_deref() {
            // FSP_Card_NewLastStays, FSP_Doc_NewLastStays, FSP_ListPlus_NewLastStays `last ok` No, `last log` empty, `last row` 0
            // and `last2` the same: the host keeps its new row, also after a read of a part field stored it on a Card or
            // Document host (`new_host_on_part_access`).
            Some([Page(Last)] | [Page(Last), Page(Last)]) if card && !dirty && (new_row || stored_by_part) => {
                OpenNewAnswer::No
            }
            // `first ok` Yes, `first log` `H.AGR0;H.AGCR0;`, `first linked` empty, `rows` 4: the new row is stored (on the
            // ListPlus host by the First), the host reads it as the first row and no part reads.
            Some([Page(Last), Page(Last), Page(First)]) if card && !dirty && (new_row || stored_by_part) => {
                if new_row {
                    self.store_new_row(st)?;
                }
                OpenNewAnswer::HostMoves
            }
            // FSP_List_NewDirtyFirst `first ok` Yes, `first log` empty, `first row` 0, `first code` NEW, `rows` 4: the First
            // stores the changed new row, which sorts first, and nothing runs; `first2` the same.
            Some([Write(_), Page(First)]) if list && dirty && st.borrow().draft_from_open => {
                self.store_new_row(st)?;
                OpenNewAnswer::Yes
            }
            Some([Write(_), Page(First), Page(First)])
                if list && !dirty && st.borrow().draft_from_open && self.row_stored(st)? =>
            {
                OpenNewAnswer::Yes
            }
            _ => return Ok(None),
        };
        Ok(Some(answer))
    }

    /// The row `st` stands on is in the table.
    fn row_stored(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        Ok(self.stored_row(&rec)?.is_some())
    }

    /// Stores the new row `st` stands on (its page OnInsertRecord and the table's OnInsert), as a field read on a part does
    /// (`new_host_on_part_access`).
    fn store_new_row(&mut self, st: &St) -> Result<(), Signal> {
        st.borrow_mut().dirty = true;
        self.save_row(st)
    }

    /// `st` is a top-level List, Card, Document or ListPlus page with the measured part controls that the test opened with
    /// OpenNew: when its new row is stored, only its linked parts read again; the parts without a link keep their rows and run
    /// nothing (FSP_Card_NewLastStays, FSP_Doc_NewLastStays `last2 log` empty after the read of a part field stored the row,
    /// FSP_List_NewDirtyFirst `setvalue log` empty).
    pub(super) fn open_new_measured_host(&self, st: &St) -> bool {
        let s = st.borrow();
        let object = s.object as usize;
        let measured = s.host.is_none()
            && s.opened_by_test
            && s.mode == PageMode::New
            && !s.modal
            && !s.lookup
            && s.hidden_parts.is_empty()
            && matches!(
                self.engine.object_facts[object].page_type,
                Some(PageType::List | PageType::Card | PageType::Document | PageType::ListPlus)
            )
            && self.measured_part_controls(object);
        if measured {
            assume(Assumption::HostMoveUnlinkedPartsKeep);
        }
        measured
    }
}
