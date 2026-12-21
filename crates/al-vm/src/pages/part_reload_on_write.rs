//! A host field's validate that wrote rows of the table a ListPart shows: the part reloads inside the SetValue (al-runner
//! issue 11038). Measured by the probe branch p1220-probe-part-reload, `HostValidateWritesPartRowsMatrix.al` (local BC, identical on every supported major), served under assumption
//! `host-validate-writes-part-rows` until its pull request is pinned.
//!
//! Owner of: which tables a SetValue's validate wrote (`written_tables`), and the reload of the host's one part
//! (`reload_parts_after_host_validate_writes`, entry condition `Self::reload_shape`). The reload is two reads of the part's
//! rows: where it stands (`reread_part_in_place`, matrix A :626, C :675, Pos1 :785), then from its first row (`sync_part`);
//! the part stays on the row it stood on (Pos1 `after part` D/NEW2/3), and moves to its first row when the validate deleted
//! that row (Pos2 :815, `sync_part` only). After a `CurrPage.Update` of the validate only the read from the first row is
//! added (Upd1 :1077, Upd2 :1103: three groups where the Update gave two). A host with two parts is not served: the cells
//! with two parts (E :701, Doc1 to Doc3 :1129-:1191) read two groups, three groups or four, and no one rule for the
//! count of reads and the lazy read of the second part (`agr D;agr D;agcr D;agcr ;`) fits them; main's path stays there.
use super::*;
use crate::state::{TxWrite, TxWriteKind};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::WriteLogMark;

const ENTRY: Assumption = Assumption::HostValidateWritesPartRows;

impl Session {
    /// The tables the Record writes since `mark` changed, by a statement that changes rows (Insert, Modify, Delete, Rename and
    /// ModifyAll, also over no row: Src5 :1018). `None` when a Commit ended the transaction since `mark` (the log is
    /// incomplete: main's path stays).
    pub(super) fn written_tables(&self, mark: WriteLogMark) -> Option<Vec<u32>> {
        let writes: &[TxWrite] = self.tx.writes_since(mark)?;
        let mut tables: Vec<u32> = writes
            .iter()
            .filter(|w| {
                !w.through_recordref
                    && matches!(
                        w.kind,
                        TxWriteKind::Insert
                            | TxWriteKind::Modify
                            | TxWriteKind::Delete
                            | TxWriteKind::Rename
                            | TxWriteKind::ModifyAll
                    )
            })
            .map(|w| w.table)
            .collect();
        tables.sort_unstable();
        tables.dedup();
        Some(tables)
    }

    /// The one part of `host` that shows a table of `tables`, when the host is a measured one: a top-level Card, ListPlus or
    /// Worksheet with exactly one visible part, that part a ListPart on a stored (not temporary) table, standing on a row that
    /// holds no edit, declaring OnAfterGetRecord and OnAfterGetCurrRecord and neither OnFindRecord nor OnNextRecord, with no
    /// page extension and no subscriber.
    fn reload_shape(&mut self, host: &St, tables: &[u32]) -> Result<Option<(usize, St)>, Signal> {
        let all: Vec<(usize, St)> = {
            let h = host.borrow();
            h.parts.iter().chain(h.hidden_parts.iter()).cloned().collect()
        };
        let mut visible = Vec::new();
        for (i, c) in all {
            if self.control_visible(host, i)? {
                visible.push((i, c));
            }
        }
        // A host with hidden parts that `reload_two_parts` does not serve keeps this rule while only one part is visible.
        let [(idx, child)] = visible.as_slice() else {
            return Ok(None);
        };
        let measured_host = {
            let h = host.borrow();
            h.host.is_none()
                && h.open
                && matches!(
                    self.engine.object_facts[h.object as usize].page_type,
                    Some(al_ir::PageType::Card | al_ir::PageType::ListPlus | al_ir::PageType::Worksheet)
                )
        };
        let Some(table_object) = self.listpart_shape(child)? else {
            return Ok(None);
        };
        let shape =
            measured_host && self.declares(child, "onaftergetrecord") && self.declares(child, "onaftergetcurrrecord");
        Ok((shape && tables.contains(&table_object)).then(|| (*idx, child.clone())))
    }

    /// The source table object of part `child` when it is a measured part of either rule: an open ListPart on a stored (not
    /// temporary) table, standing on a row that holds no edit, with neither OnFindRecord nor OnNextRecord, no page extension and
    /// no subscriber.
    pub(super) fn listpart_shape(&mut self, child: &St) -> Result<Option<u32>, Signal> {
        let engine = self.engine();
        let o = child.borrow().object as usize;
        let list_part =
            matches!(&self.engine.object_facts[o].page_type, Some(al_ir::PageType::Other(t)) if t == "listpart");
        if !list_part || !self.has_source(child) {
            return Ok(None);
        }
        let page = page_of(&engine, child);
        let c = child.borrow();
        let rec = self.page_rec(child);
        let r = rec.borrow();
        let shape = c.open
            && !r.temporary
            && c.cursor == Cursor::Row
            && !c.draft
            && !c.dirty
            && !self.declares(child, "onfindrecord")
            && !self.declares(child, "onnextrecord")
            && page.extensions.is_empty()
            && !self.engine.events.any_subscriber_of(o);
        let Some(def) = self.engine.tables[r.table as usize].as_ref() else {
            return Ok(None);
        };
        Ok(shape.then_some(def.object))
    }

    /// After a SetValue of a control of top-level `host` validated without an error and without `CurrPage.SaveRecord`: the part
    /// whose table the validate wrote reloads. `update_asked`: the validate asked for a `CurrPage.Update`.
    pub(super) fn reload_parts_after_host_validate_writes(
        &mut self,
        host: &St,
        mark: WriteLogMark,
        update_asked: bool,
    ) -> Result<(), Signal> {
        let Some(tables) = self.written_tables(mark) else {
            return Ok(());
        };
        if tables.is_empty() || self.reload_two_parts(host, &tables, update_asked)? {
            return Ok(());
        }
        let Some((idx, child)) = self.reload_shape(host, &tables)? else {
            return Ok(());
        };
        let rec = self.page_rec(&child);
        let stands = self.stored_row(&rec)?;
        let rows = self.view_rows(&rec, usize::MAX)?;
        let table = self.table(&rec)?;
        let on_first = match (&stands, rows.first()) {
            (Some(cur), Some(first)) => Self::same_key(&table.primary_key(cur), &table.primary_key(first)),
            _ => false,
        };
        // Measured: the part standing on a row of its view after the validate: one read where it stands, then one from the first
        // row (A, C, Pos1, Src1, Src5, WS1, LP2, two rows), and after an Update of the validate only the read from the first row
        // when it stands on the first row (Upd1, Upd2); the part whose row the validate deleted: the read from the first row
        // only (Pos2, one row). Each read is the part's own open read, so the count of rows sets only its size (the logs of the
        // two-row cells and the one-row cell fit it); counts above two have no measured log (assumption text). An empty view
        // keeps main's path (no cell).
        if rows.is_empty() {
            return Ok(());
        }
        match (&stands, update_asked) {
            (Some(_), false) => {
                assume(ENTRY);
                self.reread_part_in_place(&child)?;
            }
            (Some(_), true) if on_first => assume(ENTRY),
            (None, _) => assume(ENTRY),
            _ => return Ok(()),
        }
        self.sync_part(host, idx, &child)?;
        child.borrow_mut().host_write_served = true;
        if let Some(current) = stands {
            rec.borrow_mut().fields = current.clone().into();
            self.set_xrec_fields(&child, current);
        }
        Ok(())
    }
}
