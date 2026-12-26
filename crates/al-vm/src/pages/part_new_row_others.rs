//! What the OTHER parts of a host read after `CurrPage.Update` on the new row of one of its parts (`part_new_row_update.rs`
//! decides that update and calls this file). With UpdatePropagation Both every other part reads with the host. Without it the
//! client reads only the row that changed, in each part that holds it: the stored part row in a list part over the same table,
//! the host's row in a part over the host's table. Assumption `new-part-row-update` (corpus pull request 2724, `NPX Two Parts Tests`).

use super::part_reload_reads::PartRead;
use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The rows an update without UpdatePropagation Both changed.
pub(super) struct ChangedRows<'a> {
    /// The part's row the update stored.
    pub part: Option<&'a [Value]>,
    /// The host's stored row, when the part's code changed it.
    pub host: Option<&'a [Value]>,
}

impl Session {
    /// The parts of `host` but `st`, in control order: the ones before `st`, the ones after it.
    pub(super) fn other_parts(host: &St, st: &St) -> (Vec<(usize, St)>, Vec<(usize, St)>) {
        let parts = host.borrow().parts.clone();
        let own = parts.iter().position(|(_, p)| Rc::ptr_eq(p, st)).unwrap_or(0);
        let after = parts[parts.len().min(own + 1)..].to_vec();
        (parts[..own].to_vec(), after)
    }

    /// UpdatePropagation Both: each of `parts` reads its rows as after a move of the host. A part on its blank line comes back to
    /// it: over an empty view it lands there three times, as the updated part does (`TwoBoth_0Rows_UpdateFalse_*`
    /// `O.AGCR(0 x=0)` three times), after the row the update stored once more (`TwoBoth_0Rows_UpdateTrue_*`).
    pub(super) fn parts_read_with_host(&mut self, host: &St, parts: &[(usize, St)]) -> Result<(), Signal> {
        for (control, part) in parts {
            let on_blank_line = {
                let p = part.borrow();
                p.open && p.cursor == Cursor::NewLine
            } && self.has_source(part);
            if on_blank_line {
                assume(Assumption::NewPartRowUpdate);
                let rec = self.page_rec(part);
                if self.view_rows(&rec, 1)?.is_empty() {
                    for _ in 0..3 {
                        self.land_on_new_line(part)?;
                    }
                    continue;
                }
            }
            self.sync_part(host, *control, part)?;
            if on_blank_line {
                self.land_on_new_line(part)?;
            }
        }
        Ok(())
    }

    /// Without UpdatePropagation Both: each of `parts` that holds a changed row reads it.
    pub(super) fn parts_read_changed_rows(
        &mut self,
        host: &St,
        parts: &[(usize, St)],
        changed: &ChangedRows,
        part_table: u32,
    ) -> Result<(), Signal> {
        let host_table = self.page_rec(host).borrow().table;
        for (control, part) in parts {
            if !part.borrow().open || !self.has_source(part) || !self.declares(part, "onaftergetcurrrecord") {
                continue;
            }
            let rec = self.page_rec(part);
            let (table, temporary) = (rec.borrow().table, rec.borrow().temporary);
            if temporary {
                continue;
            }
            match (changed.part, changed.host) {
                (Some(row), _) if table == part_table && self.list_part(part) => {
                    self.part_reads_stored_row(host, *control, part, row)?;
                }
                (_, Some(row)) if table == host_table && part.borrow().cursor == Cursor::Row => {
                    if Self::same_key(&self.row_key(&rec)?, &self.row_key(&self.page_rec(host))?) {
                        self.part_reads_row(host, *control, part, PartRead::Row { row: row.to_vec(), stands: true })?;
                    }
                }
                _ => {}
            }
        }
        Ok(())
    }

    /// List part `part` reads `row`, which another part over its table stored. On a row of its own it reads `row` twice and
    /// OnAfterGetCurrRecord, stays on its row and reads that at the host's close (`Two_3Rows_UpdateTrue_*` `close log`
    /// `O.AGR(10000 R1 x=15000)`). On its blank line it comes to stand on `row` and reads it once more (`Two_0Rows_UpdateTrue_*`).
    fn part_reads_stored_row(&mut self, host: &St, control: usize, part: &St, row: &[Value]) -> Result<(), Signal> {
        let rec = self.page_rec(part);
        let table = self.table(&rec)?;
        let key = table.primary_key(row);
        let in_view = (self.view_rows(&rec, load_size())?.iter()).any(|r| Self::same_key(&table.primary_key(r), &key));
        if !in_view || part.borrow().dirty {
            return Ok(());
        }
        let row = row.to_vec();
        if part.borrow().cursor == Cursor::NewLine {
            {
                let mut p = part.borrow_mut();
                (p.draft, p.cursor) = (false, Cursor::Row);
            }
            self.part_reads_row(host, control, part, PartRead::Replaced { row: row.clone() })?;
            return self.part_reads_row(host, control, part, PartRead::Row { row, stands: true });
        }
        self.part_reads_row(host, control, part, PartRead::Row { row, stands: false })?;
        part.borrow_mut().reread_at_close = true;
        Ok(())
    }

    /// One read of `part`: its OnAfterGetCurrRecord sees a blank xRec (`O.AGCR(15000 NEW x=0)`, `B.AGCR(t=2 x.t=0)`).
    fn part_reads_row(&mut self, host: &St, control: usize, part: &St, read: PartRead) -> Result<(), Signal> {
        assume(Assumption::NewPartRowUpdate);
        part.borrow_mut().agcr_xrec = None;
        self.part_reads(host, control, part, read)
    }
}
