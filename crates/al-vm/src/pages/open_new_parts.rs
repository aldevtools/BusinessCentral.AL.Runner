//! TestPage `OpenNew()` of the cells' Card, Document and ListPlus hosts, line for line, over the cells' rows
//! (`first_stay_cells.rs`; al-runner issue 10448, from 10394). Probe testpage/parts/FirstStayParts.al (corpus pull request
//! 2005, merged, not pinned yet) FSP_Card_NewLastStays, FSP_Doc_NewLastStays and FSP_ListPlus_NewLastStays (cells 39-41),
//! through the assumption `host-move-unlinked-parts-keep`. Every other shape, the List host's OpenNew included (cell 51),
//! opens as main did. Entry points: `linked_list_part_of_new_host` (from `open/landing.rs`), `open_new_answer` (from `first_last_stays.rs`
//! `stay_answer_or_move`, before the call), `open_new_store_reads_linked_only` (from `draft.rs`, as the new row is stored) and `refuse_off_open_new_path` (from
//! `dirty_step.rs`, before each test call).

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
    /// The host's own move runs, and no part reads.
    HostMoves,
}

impl Session {
    /// Whether `st` is the cells' linked ListPart of a measured OpenNew host (`open_new_host`) at its open, the host standing
    /// on the new row it started and nobody stored, over the cells' rows: BC runs the part's OnAfterGetCurrRecord once on its
    /// blank row, after the host's (FSP_Card_NewLastStays, FSP_Doc_NewLastStays, FSP_ListPlus_NewLastStays `open log`
    /// `H.AGCR0;L.AGCR0;...`).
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
        if !matches!(name, PageMethod::First | PageMethod::Last) {
            return Ok(None);
        }
        let answer = self.open_new_cell_answer(st)?;
        // After an answer served here, main's First or Last would run from BC's state (`refuse_off_open_new_path`).
        if answer.is_none() && served_on_open_new(&st.borrow()) {
            return unsupported(OFF_PATH);
        }
        Ok(answer)
    }

    /// `open_new_answer` for the cells' calls, or `None`.
    fn open_new_cell_answer(&mut self, st: &St) -> Result<Option<OpenNewAnswer>, Signal> {
        // Every cell only reads the parts (FSP_*_NewLastStays).
        if !self.open_new_host(st) || !self.parts_only_read(st) {
            return Ok(None);
        }
        use PageMethod::{First, Last};
        use TestCall::Page;
        let calls = super::pinned_shape::test_calls_but_reads(&st.borrow());
        let host = self.cells_host(st);
        let list_plus = host == Some(CellsHost::ListPlus);
        let card = matches!(host, Some(CellsHost::Card | CellsHost::Document));
        let (new_row, stored_by_part, dirty) = {
            let s = st.borrow();
            (
                new_row_unstored(&s),
                s.host_stored_blank_key && s.draft_from_open,
                s.dirty,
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
            Some([Page(Last)]) if !dirty && new_row && self.cells_rows(st, false)? => OpenNewAnswer::No,
            Some([Page(Last), Page(Last)]) if !dirty && later && self.cells_rows(st, !new_row)? => OpenNewAnswer::No,
            // `first ok` Yes, `first log` `H.AGR0;H.AGCR0;`, `first linked` empty, `rows` 4: the new row is stored (on the
            // ListPlus host by the First), the host reads it as the first row and no part reads.
            Some([Page(Last), Page(Last), Page(First)]) if !dirty && later && self.cells_rows(st, !new_row)? => {
                if new_row {
                    self.store_new_row(st)?;
                }
                OpenNewAnswer::HostMoves
            }
            _ => return Ok(None),
        };
        super::first_stay_cells::cells_call_served(st);
        Ok(Some(answer))
    }

    /// After a First or Last `open_new_answer` served on the OpenNew host of `st` (its own page or one of its parts), the only
    /// later calls the cells make are reads of the host's and the parts' fields, the host's First and Last (which
    /// `open_new_answer` serves or refuses) and its Close (FSP_Card_NewLastStays, FSP_Doc_NewLastStays,
    /// FSP_ListPlus_NewLastStays). Any other call `call` is refused: main's code would run from BC's state, which main never
    /// reaches, as main answers the first Last Yes and moves where cells 39-41 measure No and keep the new row, so main's whole
    /// sequence is wrong from that first Last (neighbor Card_NewLastLastFirstUnread).
    pub(super) fn refuse_off_open_new_path(st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        let (root, part) = Self::tree_root(st);
        let served = served_on_open_new(&root.borrow());
        let on_path = match call {
            None | Some(TestCall::Read) => true,
            Some(TestCall::Page(PageMethod::Close | PageMethod::First | PageMethod::Last)) => part.is_none(),
            _ => false,
        };
        if served && !on_path {
            return unsupported(OFF_PATH);
        }
        Ok(())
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

    /// `st` is the cells' Card, Document or ListPlus host (`first_stay_cells.rs`), top-level, that the test opened with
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
                Some(CellsHost::Card | CellsHost::Document | CellsHost::ListPlus)
            )
    }

    /// The new row the measured OpenNew host `st` (`open_new_host`) started is stored, now beside the cells' rows, at the point
    /// the cells store it: only its linked parts read again, the parts without a link keep their rows and run nothing. On the
    /// Card and Document host by a read of a part field after one Last (FSP_Card_NewLastStays, FSP_Doc_NewLastStays `last2
    /// log` empty), on the ListPlus host by the First after two Lasts (FSP_ListPlus_NewLastStays `first log`
    /// `H.AGR0;H.AGCR0;`).
    pub(super) fn open_new_store_reads_linked_only(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.open_new_host(st) || !st.borrow().draft_from_open || !self.parts_only_read(st) {
            return Ok(false);
        }
        use PageMethod::{First, Last};
        use TestCall::Page;
        let calls = super::pinned_shape::test_calls_but_reads(&st.borrow());
        let measured = matches!(
            (self.cells_host(st), calls.as_deref()),
            (Some(CellsHost::Card | CellsHost::Document), Some([Page(Last)]))
                | (Some(CellsHost::ListPlus), Some([Page(Last), Page(Last), Page(First)]))
        ) && self.cells_rows(st, true)?;
        if measured {
            assume(Assumption::HostMoveUnlinkedPartsKeep);
        }
        Ok(measured)
    }
}

/// The refusal of a call off the cells' path after an answer `open_new_answer` served.
const OFF_PATH: &str = "a call on a host opened with OpenNew after a First or Last answered as Business Central does, other than \
                        the reads, First, Last and Close of the measured cells (main's code from that state is not pinned)";

/// `open_new_answer` served a First or Last on `s`, an open page the test opened with OpenNew (a closed one may be opened
/// again; only `open_new_answer` counts a served call there;
/// the moves `host_moves_quiet_parts.rs` serves are on pages opened with OpenView).
fn served_on_open_new(s: &PageState) -> bool {
    s.open && s.opened_new_by_test() && s.host.is_none() && s.cells_calls_served > 0
}

/// The page stands on the new row its OpenNew started, which nobody stored yet.
fn new_row_unstored(s: &PageState) -> bool {
    s.draft && !s.draft_stored && s.draft_from_open
}
