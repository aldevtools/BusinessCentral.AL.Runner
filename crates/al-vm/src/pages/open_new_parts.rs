//! TestPage `OpenNew()` of the cells' List, Card, Document and ListPlus hosts, line for line, over the cells' rows
//! (`first_stay_cells.rs`; al-runner issue 10448, from 10394). Probe testpage/parts/FirstStayParts.al (corpus pull request
//! 2005, merged, not pinned yet) FSP_Card_NewLastStays, FSP_Doc_NewLastStays, FSP_ListPlus_NewLastStays (cells 39-41) and
//! FSP_List_NewDirtyFirst (cell 51), through the assumption `host-move-unlinked-parts-keep`. Every other shape opens as main
//! did. Entry points: `linked_list_part_of_new_host` (from `open/landing.rs`), `open_new_answer` (from `first_last_stays.rs`
//! `stay_answer_or_move`, before the call), `open_new_store_reads_linked_only` (from `draft.rs`, as the new row is stored).

use super::first_stay_cells::{CellsHost, CellsPart};
use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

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
    /// Whether `st` is the cells' linked ListPart of a measured OpenNew host (`open_new_host`) at its open, the host standing
    /// on the new row it started and nobody stored, over the cells' rows: BC runs the part's OnAfterGetCurrRecord once on its
    /// blank row, after the host's (FSP_Card_NewLastStays, FSP_Doc_NewLastStays, FSP_ListPlus_NewLastStays `open log`
    /// `H.AGCR0;L.AGCR0;...`, FSP_List_NewDirtyFirst `H.AGCR0;S.AGCR;S.Sub;L.AGCR0;...`).
    pub(super) fn linked_list_part_of_new_host(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(false);
        };
        let new_row = new_row_unstored(&host.borrow());
        // At the open only: the test has made no call on the host yet.
        let at_open = matches!(super::pinned_shape::test_moves(&host.borrow()).as_deref(), Some([]));
        let measured = new_row
            && at_open
            && self.open_new_host(&host)
            && self.cells_part(&host, st) == Some(CellsPart::Linked)
            && self.cells_rows(&host, false)?;
        if measured {
            assume(Assumption::HostMoveUnlinkedPartsKeep);
        }
        Ok(measured)
    }

    /// BC's answer to the test's First or Last `name` on a host the test opened with OpenNew whose new row was not left
    /// (`OpenNewAnswer`), or `None` for any other call or shape (main's way).
    pub(super) fn open_new_answer(&mut self, st: &St, name: PageMethod) -> Result<Option<OpenNewAnswer>, Signal> {
        // Every cell only reads the parts (FSP_*_NewLastStays, FSP_List_NewDirtyFirst).
        if !matches!(name, PageMethod::First | PageMethod::Last) || !self.open_new_host(st) || !self.parts_only_read(st)
        {
            return Ok(None);
        }
        use PageMethod::{First, Last};
        use TestCall::{Page, Write};
        let calls = super::pinned_shape::test_calls_but_reads(&st.borrow());
        let host = self.cells_host(st);
        let list_plus = host == Some(CellsHost::ListPlus);
        let card = matches!(host, Some(CellsHost::Card | CellsHost::Document));
        let list = host == Some(CellsHost::List);
        let (new_row, stored_by_part, dirty, from_open) = {
            let s = st.borrow();
            (
                new_row_unstored(&s),
                s.host_stored_blank_key && s.draft_from_open,
                s.dirty,
                s.draft_from_open,
            )
        };
        // The row states the cells have: the first Last on the new row nobody stored; on the Card and Document host the later
        // calls after the read of a part field stored it (`new_host_on_part_access`), on the ListPlus host still on the new row.
        let later = (card && stored_by_part) || (list_plus && new_row);
        // Each First or Last before this one was served (`PageState::cells_calls_served`).
        let served = st.borrow().cells_calls_served as usize;
        let earlier = calls.as_deref().map_or(usize::MAX, |c| {
            c[..c.len().saturating_sub(1)]
                .iter()
                .filter(|c| matches!(c, Page(First | Last)))
                .count()
        });
        if served != earlier {
            return Ok(None);
        }
        let answer = match calls.as_deref() {
            // FSP_Card_NewLastStays, FSP_Doc_NewLastStays, FSP_ListPlus_NewLastStays `last ok` No, `last log` empty, `last row` 0
            // and `last2` the same: the host keeps its new row.
            Some([Page(Last)]) if (card || list_plus) && !dirty && new_row && self.cells_rows(st, false)? => {
                OpenNewAnswer::No
            }
            Some([Page(Last), Page(Last)]) if !dirty && later && self.cells_rows(st, !new_row)? => OpenNewAnswer::No,
            // `first ok` Yes, `first log` `H.AGR0;H.AGCR0;`, `first linked` empty, `rows` 4: the new row is stored (on the
            // ListPlus host by the First), the host reads it as the first row and no part reads.
            Some([Page(Last), Page(Last), Page(First)]) if !dirty && later && self.cells_rows(st, !new_row)? => {
                if new_row {
                    self.store_new_row(st)?;
                }
                OpenNewAnswer::HostMoves
            }
            // FSP_List_NewDirtyFirst `first ok` Yes, `first log` empty, `first row` 0, `first code` NEW, `rows` 4: the First
            // stores the changed new row, which sorts first, and nothing runs; `first2` the same.
            Some([Write(c), Page(First)])
                if list && dirty && from_open && self.measured_write(st, *c)? && self.cells_rows(st, !new_row)? =>
            {
                self.store_new_row(st)?;
                OpenNewAnswer::Yes
            }
            Some([Write(c), Page(First), Page(First)])
                if list && !dirty && from_open && self.measured_write(st, *c)? && self.cells_rows(st, true)? =>
            {
                OpenNewAnswer::Yes
            }
            _ => return Ok(None),
        };
        super::first_stay_cells::cells_call_served(st);
        Ok(Some(answer))
    }

    /// The test's SetValue on the control at `control` of `st` is the write cell 51 measures: on a field outside the primary
    /// key, a Text or Code argument (FSP_List_NewDirtyFirst writes the text 'NEW' to the blank ParentCode) that the field takes
    /// as a value that is not blank, where the new row held the blank value. The value before is the fresh row's: the cells'
    /// pages and table set no field of the new row, and this SetValue is the test's only change (`test_calls_but_reads`).
    /// The decision reads the SetValue's own record (`PageState::last_set_value`), so the store during its activation and the
    /// Firsts after it decide alike. Any other argument (a number, an Option, a Duration, ...) or value keeps main's answer.
    fn measured_write(&mut self, st: &St, control: usize) -> Result<bool, Signal> {
        let ir::Binding::Field(pos) = page_of(&self.engine(), st).controls[control].binding else {
            return Ok(false);
        };
        let Some((at, arg @ (Value::Text(_) | Value::Code(_)))) = st.borrow().last_set_value.clone() else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let table = rec.borrow().table as usize;
        let def = self.table(&rec)?;
        if at != control || def.keys[0].contains(&pos) {
            return Ok(false);
        }
        // A text the field cannot take (too long) is not the cell's write; the SetValue raises as before.
        let Ok(written) = al_builtins::ops::convert(arg, &def.fields[pos].ty) else {
            return Ok(false);
        };
        let blank = self.initial_fields(table)[pos].clone();
        Ok(!Self::same_values(
            std::slice::from_ref(&written),
            std::slice::from_ref(&blank),
        ))
    }

    /// The test made no call on a part of `st` but reads: on the Card and Document host a read of a part field is what stores
    /// the new row (`new_host_on_part_access`; FSP_Card_NewLastStays, FSP_Doc_NewLastStays `last linked`).
    fn parts_only_read(&self, st: &St) -> bool {
        st.borrow()
            .parts
            .iter()
            .all(|(_, c)| super::pinned_shape::test_calls_only_reads(&c.borrow()))
    }

    /// Stores the new row `st` stands on (its page OnInsertRecord and the table's OnInsert), as a field read on a part does
    /// (`new_host_on_part_access`).
    fn store_new_row(&mut self, st: &St) -> Result<(), Signal> {
        st.borrow_mut().dirty = true;
        self.save_row(st)
    }

    /// `st` is the cells' List, Card, Document or ListPlus host (`first_stay_cells.rs`), top-level, that the test opened with
    /// OpenNew and did not make read-only, with no part hidden.
    fn open_new_host(&self, st: &St) -> bool {
        let opened = {
            let s = st.borrow();
            s.host.is_none()
                && s.opened_by_test
                && s.mode == PageMode::New
                && !s.modal
                && !s.lookup
                && !s.mode_switched_since_open
                && !s.editable_off
                && s.editable_set_later.is_none()
                && s.hidden_parts.is_empty()
        };
        opened
            && matches!(
                self.cells_host(st),
                Some(CellsHost::List | CellsHost::Card | CellsHost::Document | CellsHost::ListPlus)
            )
    }

    /// The new row the measured OpenNew host `st` (`open_new_host`) started is stored, now beside the cells' rows, at the point
    /// the cells store it: only its linked parts read again, the parts without a link keep their rows and run nothing. On the
    /// Card and Document host by a read of a part field after one Last (FSP_Card_NewLastStays, FSP_Doc_NewLastStays `last2
    /// log` empty), on the ListPlus host by the First after two Lasts (FSP_ListPlus_NewLastStays `first log`
    /// `H.AGR0;H.AGCR0;`), on the List host by the SetValue cell 51 measures (`measured_write`) or the First after it
    /// (FSP_List_NewDirtyFirst `setvalue log`, `first log` empty).
    pub(super) fn open_new_store_reads_linked_only(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.open_new_host(st) || !st.borrow().draft_from_open || !self.parts_only_read(st) {
            return Ok(false);
        }
        use PageMethod::{First, Last};
        use TestCall::{Page, Write};
        let calls = super::pinned_shape::test_calls_but_reads(&st.borrow());
        let measured = match (self.cells_host(st), calls.as_deref()) {
            (Some(CellsHost::Card | CellsHost::Document), Some([Page(Last)]))
            | (Some(CellsHost::ListPlus), Some([Page(Last), Page(Last), Page(First)])) => true,
            (Some(CellsHost::List), Some([Write(c)] | [Write(c), Page(First)])) => self.measured_write(st, *c)?,
            _ => false,
        } && self.cells_rows(st, true)?;
        if measured {
            assume(Assumption::HostMoveUnlinkedPartsKeep);
        }
        Ok(measured)
    }
}

/// The page stands on the new row its OpenNew started, which nobody stored yet.
fn new_row_unstored(s: &PageState) -> bool {
    s.draft && !s.draft_stored && s.draft_from_open
}
