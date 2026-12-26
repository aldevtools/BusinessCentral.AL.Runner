//! What the OTHER parts of a host read after `CurrPage.Update` on the new row of one of its parts (`part_new_row_update.rs`
//! decides that update and calls this file). With UpdatePropagation Both every other part reads with the host. Without it the
//! client reads only the row that changed, in each part that holds it: the stored part row in a list part over the same table,
//! the host's row in a part over the host's table. Assumption `new-part-row-update` (corpus pull request 2724, `NPX Two Parts Tests`,
//! `NPX Other Part Tests`).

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

/// Parts of a host with their control numbers.
type Parts = Vec<(usize, St)>;

impl Session {
    /// The parts of `host` but `st`, in control order: the ones before `st`, the ones after it.
    pub(super) fn other_parts(host: &St, st: &St) -> (Parts, Parts) {
        let parts = host.borrow().parts.clone();
        let own = parts.iter().position(|(_, p)| Rc::ptr_eq(p, st)).unwrap_or(0);
        let after = parts[parts.len().min(own + 1)..].to_vec();
        (parts[..own].to_vec(), after)
    }

    /// UpdatePropagation Both: each of `parts` reads its rows as after a move of the host. A part on its blank line comes back to
    /// it: over an empty view it lands there three times, as the updated part does (`TwoBoth_0Rows_UpdateFalse_*`
    /// `O.AGCR(0 x=0)` three times), after the row the update stored once more (`TwoBoth_0Rows_UpdateTrue_*`). A list part stays on
    /// a later row of its view (`NPX Other Part Tests` TwoBoth_3Rows_OtherOn2_*).
    pub(super) fn parts_read_with_host(&mut self, host: &St, parts: &[(usize, St)]) -> Result<(), Signal> {
        if !parts.is_empty() {
            assume(Assumption::NewPartRowUpdate);
        }
        for (control, part) in parts {
            let on_blank_line = {
                let p = part.borrow();
                p.open && p.cursor == Cursor::NewLine
            } && self.has_source(part);
            if on_blank_line {
                let rec = self.page_rec(part);
                // Its OnFindRecord is asked first (`H3_FindBoth_0Rows_UpdateFalse` `O.FIND(=>< false 0) O.AGCR(0 ..)`).
                if self.view_rows(&rec, 1)?.is_empty()
                    && !(self.declares(part, "onfindrecord") && self.nav_find(part, "=><")?)
                {
                    for _ in 0..3 {
                        self.land_on_new_line(part)?;
                    }
                    continue;
                }
            }
            if self.part_reads_around_its_row(part)? {
                continue;
            }
            self.sync_part(host, *control, part)?;
            if on_blank_line {
                self.land_on_new_line(part)?;
            }
        }
        Ok(())
    }

    /// List part `part` reads its rows around the row it stands on and stays there: on a later row than the first of its view, and
    /// on the first one when it has OnFindRecord (`H3_FindBoth_3Rows_*` `O.FIND(=> true 10000)`). A part without OnAfterGetCurrRecord
    /// reads its row once more at the host's close instead of twice at the end of the walk (`H3_NoAGCRBoth_3Rows_OtherOn2_*`).
    /// `false`: another place, or its view does not end in one load.
    fn part_reads_around_its_row(&mut self, part: &St) -> Result<bool, Signal> {
        let stands = {
            let p = part.borrow();
            p.open && p.cursor == Cursor::Row && !p.draft && !p.dirty
        };
        let finds = self.declares(part, "onfindrecord");
        let reads_current = self.declares(part, "onaftergetcurrrecord");
        if !stands || !self.list_part(part) || finds && !reads_current {
            return Ok(false);
        }
        let rec = self.page_rec(part);
        let (key, table) = (self.row_key(&rec)?, self.table(&rec)?);
        let rows = self.view_rows(&rec, load_size() + 1)?;
        let at = rows.iter().position(|r| Self::same_key(&table.primary_key(r), &key));
        let Some(at) = at.filter(|at| (*at > 0 || finds) && rows.len() <= load_size()) else {
            return Ok(false);
        };
        if reads_current {
            self.read_other_part_rows_around(part, &rows, at)?;
        } else {
            self.read_part_rows_after_host_update(part, &rows, at)?;
            part.borrow_mut().reread_at_close = true;
        }
        Ok(true)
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
            if !part.borrow().open || !self.has_source(part) {
                continue;
            }
            let reads_current = self.declares(part, "onaftergetcurrrecord");
            let rec = self.page_rec(part);
            let (table, temporary) = (rec.borrow().table, rec.borrow().temporary);
            if temporary {
                continue;
            }
            match (changed.part, changed.host) {
                (Some(row), _) if table == part_table && self.list_part(part) => {
                    self.part_reads_stored_row(host, *control, part, row)?;
                }
                // No row of its own changed: a part without OnAfterGetCurrRecord on a later row than its first still reads its row at
                // the close (`H3_NoAGCR_3Rows_OtherOn2_UpdateFalse` `close log`).
                (None, _) if table == part_table && self.list_part(part) && !reads_current => {
                    let later = part.borrow().cursor == Cursor::Row && !self.on_first_row_of_view(&rec)?;
                    part.borrow_mut().reread_at_close = later;
                }
                (_, Some(row))
                    if table == host_table
                        && reads_current
                        && part.borrow().cursor == Cursor::Row
                        && Self::same_key(&self.row_key(&rec)?, &self.row_key(&self.page_rec(host))?) =>
                {
                    let read = PartRead::Row {
                        row: row.to_vec(),
                        stands: true,
                    };
                    self.part_reads_row(host, *control, part, read)?;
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
            // The second read is the one of the current record: without OnAfterGetCurrRecord there is none
            // (`H3_NoAGCR_0Rows_UpdateTrue` `item log`).
            return if self.declares(part, "onaftergetcurrrecord") {
                self.part_reads_row(host, control, part, PartRead::Row { row, stands: true })
            } else {
                Ok(())
            };
        }
        self.part_reads_row(host, control, part, PartRead::Row { row, stands: false })?;
        part.borrow_mut().reread_at_close = true;
        Ok(())
    }

    /// A test call on part `st` while another part of its host keeps the typed line `CurrPage.Update(false)` left unstored: Business
    /// Central stores that line at the call (`NPX Other Part Tests` TwoBoth_3Rows_UpdateFalse_HostSame_None `item read log`
    /// `L.INSR(15000`), the runner only at the close.
    pub(super) fn refuse_call_beside_kept_line(st: &St) -> Result<(), Signal> {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(());
        };
        let kept = host.borrow().parts.iter().any(|(_, p)| {
            let line = p.borrow();
            !Rc::ptr_eq(p, st) && line.update_kept_line && line.draft && line.dirty
        });
        if kept {
            return unsupported(
                "a test call on a part of a Card, Worksheet or List host while another part keeps a typed new line that its CurrPage.Update(false), UpdatePropagation Both, did not store (not pinned)",
            );
        }
        Ok(())
    }

    /// One read of `part`: its OnAfterGetCurrRecord sees the xRec it saw the time before (`O.AGCR(15000 NEW x=0)` from the first
    /// row, `x=10000` from the second, `NPX Other Part Tests` Two_3Rows_OtherOn2_UpdateTrue_HostSame); from another row the next
    /// move then sees the row the part stands on (Two_3Rows_UpdateTrue_HostSame_OtherNext `O.AGCR(20000 R2 x=10000)`).
    fn part_reads_row(&mut self, host: &St, control: usize, part: &St, read: PartRead) -> Result<(), Signal> {
        assume(Assumption::NewPartRowUpdate);
        let elsewhere = matches!(read, PartRead::Row { stands: false, .. });
        let (own, held) = {
            let mut p = part.borrow_mut();
            let seen = p.agcr_saw_xrec.clone();
            // From its blank line too (`Two_0Rows_UpdateTrue_HostSame` `item log` `O.AGCR(10000 NEW x=0)`).
            p.agcr_after_new = false;
            (
                std::mem::replace(&mut p.agcr_xrec, seen),
                elsewhere.then(|| std::mem::take(&mut p.window)),
            )
        };
        let finds = self.declares(part, "onfindrecord");
        self.part_reads(host, control, part, read, finds)?;
        if let Some(held) = held {
            // The part's list does not hold the new row yet: `Next` goes to the row that stood below before
            // (Two_3Rows_UpdateTrue_HostSame_OtherNext `extra log` `O.AGR(20000`).
            let mut p = part.borrow_mut();
            (p.agcr_xrec, p.window) = (own, held);
        }
        Ok(())
    }
}
