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
use super::part_reload_reads::{PartStmt, SetValueAsks};
use super::*;
use al_builtins::value::WriteLogMark;

impl Session {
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

    /// Forgets which parts of `host` a validate's writes reloaded (`PageState::host_write_served`).
    pub(super) fn clear_write_marks(host: &St) {
        let h = host.borrow();
        for (_, c) in h.parts.iter().chain(h.hidden_parts.iter()) {
            c.borrow_mut().host_write_served = false;
        }
    }

    /// After a SetValue of a control of top-level `host` validated without an error and without `CurrPage.SaveRecord`: the part
    /// whose table the validate wrote reads what the statements changed (`part_reload_reads.rs`). `update_asked`: the validate
    /// asked for a `CurrPage.Update`.
    pub(super) fn reload_parts_after_host_validate_writes(
        &mut self,
        host: &St,
        mark: WriteLogMark,
        update_asked: bool,
    ) -> Result<(), Signal> {
        // The mark of an earlier SetValue ends here: it holds only for the part reads that follow the SetValue that set it.
        Self::clear_write_marks(host);
        let asks = SetValueAsks {
            update: update_asked,
            saved_first: host.borrow().part_pass.saved_first,
        };
        let Some(stmts) = self.part_statements(mark) else {
            return Ok(());
        };
        if stmts.is_empty() || self.reload_two_parts(host, &stmts, update_asked)? {
            return Ok(());
        }
        let tables: Vec<u32> = stmts.iter().map(|s| s.table).collect();
        let Some((idx, child)) = self.reload_shape(host, &tables)? else {
            return Ok(());
        };
        let table = self.table(&self.page_rec(&child))?.object;
        let on_table: Vec<&PartStmt> = stmts.iter().filter(|s| s.table == table).collect();
        if let Some(read) = self.plan_part_read(&child, &on_table, asks)? {
            self.run_part_read(host, idx, &child, read)?;
        }
        Ok(())
    }
}
