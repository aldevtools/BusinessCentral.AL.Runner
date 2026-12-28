//! What the parts of a host read while a GoToKey or GoToRecord walks the host's rows from the first one to the row it finds
//! (`Session::page_go_to_key` in `rows.rs`, `go_to_key_current_only` in `gotokey_find.rs`): for each row the walk passes whose lines they do not already show, the parts read
//! their rows again in the shapes of `WalkParts`. Every other host keeps the reads it had: its parts read only at the row the walk finds.
//!
//! what a host's parts read at each row a GoToKey or GoToRecord walk passes: a Document host's parts
//! (corpus:"LT QJ Part Propagation Tests"), the empty part of a List host in a cell of corpus pull request 1378,
//! the part of a Card host at a GoToRecord to a later row and at its repeat (corpus:"PG PRC Tests"),
//! and the FactBoxes of a temporary Worksheet at a GoToKey (`temp_sheet_parts.rs`)
//! (`WalkParts`, the passed row as `HostMove::passing`). Entry points: `walk_reads_parts`,
//! `sync_parts_passed` (by `part_held_row.rs` `pass_host_row`), `stepped_walk_reads_parts` (by `gotokey_find.rs`
//! `go_to_key_current_only` and `rows_client.rs` `go_to_key_in_client_rows`).

use super::*;
use al_builtins::page_op::PageMethod;

/// A host whose parts read again at each row the walk passes.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum WalkParts {
    /// A Document host (pages/parts/QjPartPropagation.al:1183 QL_Both_GoToKey_Counts `log-gotokey-h2-again` = H1 with the
    /// part's reads, then H2 with them; :1210 QL_Default_GoToKey_Counts).
    DocumentHost,
    /// A top-level List host whose ListPart showed no row and landed in a cell of a host with the page triggers of probe 1378, at
    /// a GoToRecord that is the test's first call since the open (`Session::passed_row_cell`).
    TriggerCellList,
    /// The logging cells' cards at a second GoToRecord onto a later host row, where the host stands then
    /// (`part_kept_view.rs` `goto_walk_reads_parts`): their part follows each row the walk passes.
    GoToRecordAgain,
    /// The same cards at the GoToRecord that first walks from the first row to that row.
    GoToRecordForward,
    /// A temporary Worksheet at a GoToKey (`temp_sheet_parts.rs` `sheet_walk_measured`).
    TempSheet,
}

impl Session {
    /// Whether the parts of `st` read again at each row the walk passes, and in which shape (see the module).
    pub(super) fn walk_reads_parts(
        &mut self,
        st: &St,
        stood_on: &[Value],
        want: &[Value],
    ) -> Result<Option<WalkParts>, Signal> {
        let document = {
            let object = st.borrow().object as usize;
            self.engine.object_facts[object].page_type == Some(al_ir::PageType::Document)
        } && !self.is_list(st)
            && st.borrow().host.is_none()
            && !st.borrow().parts.is_empty();
        if document {
            return Ok(Some(WalkParts::DocumentHost));
        }
        if self.trigger_cell_walk(st) {
            return Ok(Some(WalkParts::TriggerCellList));
        }
        if self.sheet_walk_measured(st, stood_on, want)? {
            return Ok(Some(WalkParts::TempSheet));
        }
        self.goto_walk_reads_parts(st, stood_on, want)
    }

    /// The walk of `st` passes a row whose lines its parts do not show: in the shape `walk`, they read their rows there. On the
    /// List host of `WalkParts::TriggerCellList` only where the part lands in a cell there (`passed_row_cell`); elsewhere it
    /// reads nothing, as before. Sets `walk_synced_parts` when the parts read.
    pub(super) fn sync_parts_passed(&mut self, st: &St, walk: Option<WalkParts>) -> Result<(), Signal> {
        let synced = match walk {
            Some(WalkParts::DocumentHost | WalkParts::TempSheet) => {
                self.walk_part_read(st, |s| s.sync_parts_of_host_rows(st))?;
                true
            }
            // The kept view comes back at each passed row, as at the row found
            // (`GoToRecord_LogCard_RefillOnI1_ThenGoToRecordAgain_LogsRowTriggersAgain`, corpus:"PG PRC Tests").
            Some(WalkParts::GoToRecordAgain | WalkParts::GoToRecordForward) => self
                .during_host_move(HostMove::moved(PageMethod::GoToRecord), |s| {
                    s.sync_parts(st).map(|()| true)
                })?,
            Some(WalkParts::TriggerCellList) => {
                self.during_host_move(HostMove::passing(PageMethod::GoToRecord), |s| {
                    let cell = s.passed_row_cell(st)?;
                    if cell {
                        s.sync_parts_of_host_rows(st)?;
                    }
                    Ok(cell)
                })?
            }
            None => false,
        };
        if synced {
            st.borrow_mut().walk_synced_parts = true;
        }
        Ok(())
    }

    /// A list with OnAfterGetCurrRecord steps from its first row to the key one row at a time (`go_to_key_current_only`,
    /// `go_to_key_in_client_rows`): the shape in which its parts read at each row it passes (`sync_parts_passed`). Every other
    /// host's parts read nothing there, as before.
    pub(super) fn stepped_walk_reads_parts(
        &mut self,
        st: &St,
        stood_on: &[Value],
        want: &[Value],
    ) -> Result<Option<WalkParts>, Signal> {
        if self.trigger_cell_walk(st) {
            return Ok(Some(WalkParts::TriggerCellList));
        }
        Ok(self
            .sheet_walk_measured(st, stood_on, want)?
            .then_some(WalkParts::TempSheet))
    }
}
