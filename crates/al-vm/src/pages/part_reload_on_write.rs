//! A host field's validate that wrote rows of the table a ListPart shows: the part reads inside the SetValue (al-runner issues
//! 11038, 11049). Which parts are a measured shape is decided here; what each reads is `part_reload_reads.rs`. Measured by the
//! probe branches probe-part-reload-r1 (corpus PR 2430, host with one part, 203 cells) and p1220-probe-part-reload (no pull
//! request), served under assumption `host-validate-writes-part-rows` until they are pinned.
//!
//! Owner of: which tables a SetValue's validate wrote (`part_statements`), and the host's one part
//! (`reload_parts_after_host_validate_writes`, entry condition `Self::reload_shape`) and the one question main's first-read
//! refusal asks of a reloaded part (`first_read_follows_reload`). A host with two parts goes first to
//! `part_reload_two_parts.rs`, which plans every written part with the same `plan_part_read` and keeps main's path for both
//! when one is not served.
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

    /// The saves a SetValue of a control of `st` makes before its validate (a part's typed row, the host's row), and the write mark
    /// the validate's statements are counted from: the saves are the part's or the host's own edit, not statements of the
    /// validate (probe-part-reload-r1 S2 `Row_Plain`: the typed row's save reads nothing after it). Notes whether a save wrote.
    pub(super) fn save_before_host_edit(&mut self, st: &St) -> Result<WriteLogMark, Signal> {
        // A mark of an earlier SetValue ends with this one (a first read after an edit that reloaded nothing saves as main does).
        Self::clear_write_marks(st);
        let before = self.tx.write_log_mark();
        self.save_parts_before_host_edit(st)?;
        self.save_host_before_part_edit(st)?;
        st.borrow_mut().part_pass.saved_first = self.tx.writes_since(before).is_some_and(|w| !w.is_empty());
        Ok(self.tx.write_log_mark())
    }

    /// The first field read on `child` while its `host` holds an edit, after the host's validate wrote the part's rows and the
    /// part reloaded: main refuses it (whether the host saves first is not pinned); it runs only where the reload's whole
    /// answer equals BC's on every measured major (probe-part-reload-r1: the cells that read the part first and the
    /// `NoRead` cells). The facts, each by equality: the reload marked the part, the host did not start as OpenNew nor stands
    /// on a new row, every SubPageLink entry of the part is a `PartField = field(HostField)` entry, its view holds fewer rows
    /// than the runner's window (BC loads 40), and each row its window holds shows the stored values (a trigger that assigns
    /// Rec changes the star count of S4 ModAll, which main's load adds up). Else main's refusal stays (issue 11066).
    pub(super) fn first_read_follows_reload(&mut self, host: &St, child: &St) -> Result<bool, Signal> {
        if !child.borrow().host_write_served {
            return Ok(false);
        }
        let (new_host, control) = {
            let h = host.borrow();
            let control = h
                .parts
                .iter()
                .chain(h.hidden_parts.iter())
                .find(|(_, c)| Rc::ptr_eq(c, child))
                .map(|(i, _)| *i);
            (h.draft_from_open || h.draft, control)
        };
        let engine = self.engine();
        let page = page_of(&engine, host);
        let field_links = control.is_some_and(|i| {
            page.controls[i]
                .part_link
                .as_ref()
                .is_none_or(|l| l.entries.iter().all(|e| matches!(e, al_ir::LinkEntry::Field(..))))
        });
        let shows_stored = child
            .borrow()
            .window
            .iter()
            .all(|r| Self::same_values(&r.shown, &r.stored));
        if new_host || !field_links || !shows_stored {
            return Ok(false);
        }
        let rec = self.page_rec(child);
        Ok(self.view_rows(&rec, Self::WINDOW)?.len() < Self::WINDOW)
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
