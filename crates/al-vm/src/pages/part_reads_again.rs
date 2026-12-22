//! Why a part of a host reads again after a host control's validate (runner issues 11038, 11049, 10340): the one owner.
//! Two reasons: the validate wrote rows of the table a part shows (`reload_parts_after_host_validate_writes`), and the
//! host's refresh applies the part's link again (`relink_parts_after_validate`; how is `part_kept_view.rs`). Measured by the
//! probe branches probe-part-reload-r1 (corpus PR 2430, host with one part, 203 cells) and p1220-probe-part-reload (no pull
//! request), served under assumption `host-validate-writes-part-rows` until they are pinned.
//!
//! Owner of: what a SetValue did to a part (`ValidateStart`, `part_statements`, `PartWhy`), the one admission of a read
//! (`admit_part_read`; `None` is main's path), the host with one part (`reload_shape`), the order of the reads, and the
//! question main's first-read refusal asks of a reloaded part (`first_read_follows_reload`). The reads themselves are
//! `part_reload_reads.rs`, the host with two parts `part_reload_two_parts.rs`.
//!
//! Not served, main's path stays: a RecordRef write on the part's table, Rename, Truncate, more than one statement on the
//! table, a descending or filtered view, a standing row the write moved out of the view, a part standing on a row after the
//! first of more than 40 rows, a ModifyAll or DeleteAll on a view of 20 rows or more (issue 11066), a validate that asks
//! `CurrPage.Update`; with a relinked part or a second part, every write but the one the probe ran (`admit_part_read`).
use super::part_reload_reads::{PART_LOAD, PartRead};
use super::parts::LINK_GROUP;
use super::*;
use crate::state::{TxWrite, TxWriteKind};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::key_cmp;
use al_builtins::value::WriteLogMark;

/// One statement that changed rows of a table in a SetValue (the rows a ModifyAll or DeleteAll wrote are not listed).
#[derive(Clone)]
struct PartStmt {
    table: u32,
    company: Option<String>,
    kind: TxWriteKind,
    pk: Vec<Value>,
    /// The write ran through a RecordRef.
    through_recordref: bool,
}

/// What the SetValue asked besides its writes.
#[derive(Clone, Copy)]
struct SetValueAsks {
    /// The validate asked for a `CurrPage.Update`.
    update: bool,
    /// A typed row of a part was saved before the validate ran.
    saved_first: bool,
}

/// What a SetValue keeps from before its validate.
pub(super) struct ValidateStart {
    /// The write mark the validate's statements are counted from.
    pub(super) mark: WriteLogMark,
    /// The fields of the record of the page whose control is set (empty without a source table).
    host_row: Vec<Value>,
}

/// Why one part reads again after the validate.
struct PartWhy {
    control: usize,
    part: St,
    /// The validate's statements on the part's source table, in every company.
    stmts: Vec<PartStmt>,
    /// The validate changed a host field the part's link reads, or the link has a Provider.
    link_moved: bool,
}

/// The host a part belongs to: the shape whose probe the reads rest on.
#[derive(Clone, Copy, PartialEq, Eq)]
enum HostShape {
    /// One visible part (probe-part-reload-r1).
    OnePart,
    /// Two parts (probe-part-reload-two-parts).
    TwoParts,
}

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
    pub(super) fn save_before_host_edit(&mut self, st: &St) -> Result<ValidateStart, Signal> {
        // A mark of an earlier SetValue ends with this one (a first read after an edit that reloaded nothing saves as main does).
        Self::clear_write_marks(st);
        let before = self.tx.write_log_mark();
        self.save_parts_before_host_edit(st)?;
        self.save_host_before_part_edit(st)?;
        st.borrow_mut().part_pass.saved_first = self.tx.writes_since(before).is_some_and(|w| !w.is_empty());
        let host_row = if self.has_source(st) {
            self.page_rec(st).borrow().fields.to_vec()
        } else {
            Vec::new()
        };
        Ok(ValidateStart {
            mark: self.tx.write_log_mark(),
            host_row,
        })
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

    /// The statements since `mark` that change rows of a table, in order: every Record and RecordRef write, with the writes a ModifyAll or a
    /// DeleteAll made to its rows (and the triggers they ran) left out. `None` when a Commit ended the transaction since
    /// `mark` (the log is incomplete: main's path stays).
    fn part_statements(&self, mark: WriteLogMark) -> Option<Vec<PartStmt>> {
        let writes: &[TxWrite] = self.tx.writes_since(mark)?;
        let mut out = Vec::new();
        let mut i = 0;
        while i < writes.len() {
            let w = &writes[i];
            i += 1 + w.bulk.map_or(0, |b| b.entries);
            out.push(PartStmt {
                table: w.table,
                company: w.company.clone(),
                kind: w.kind,
                pk: w.pk.clone(),
                through_recordref: w.through_recordref,
            });
        }
        Some(out)
    }

    /// The one admission: the read part `why.part` gives its statements, `None` when they are not a measured shape (main's
    /// path stays). `asks`: what the SetValue asked besides its writes.
    fn admit_part_read(
        &mut self,
        shape: HostShape,
        why: &PartWhy,
        asks: SetValueAsks,
    ) -> Result<Option<PartRead>, Signal> {
        let child = &why.part;
        let rec = self.page_rec(child);
        let table = self.table(&rec)?;
        let company = rec.borrow().company.clone();
        // No probe wrote a part's table through a RecordRef.
        if why.stmts.iter().any(|s| s.through_recordref) {
            return Ok(None);
        }
        // Two parts: the probe's validates ran a ModifyAll in the part's company and nothing else
        // (corpus-pr2431:"LT PRT Card Tests").
        if shape == HostShape::TwoParts
            && !why
                .stmts
                .iter()
                .all(|s| s.kind == TxWriteKind::ModifyAll && s.company == company)
        {
            return Ok(None);
        }
        // A relinked part: the probe wrote with one ModifyAll, of the new or the old link's lines, in the part's own company
        // (corpus-pr2430:"LT PRR S6 Relink" `S6_RelinkModNew`, `S6_RelinkModOld`).
        let own_modify_all =
            matches!(why.stmts.as_slice(), [s] if s.kind == TxWriteKind::ModifyAll && s.company == company);
        if why.link_moved && !own_modify_all {
            return Ok(None);
        }
        let stand_pk = table.primary_key(&rec.borrow().fields);
        let standing = self.stored_row(&rec)?;
        // The primary key's order, and no view other than the link (a SourceTableView or a descending sort is not served).
        let plain_view = {
            let r = rec.borrow();
            r.ascending && r.key == 0 && r.filters.iter().all(|f| f.group == LINK_GROUP)
        };
        let view = self.view_rows(&rec, usize::MAX)?;
        let rows = &view[..view.len().min(PART_LOAD + 1)];
        let key = |r: &[Value]| table.primary_key(r);
        // The standing row is stored but the view no longer holds it: a write moved it out (not measured).
        let left_view = standing.is_some() && !view.iter().any(|r| Self::same_key(&key(r), &stand_pk));
        if rows.is_empty() || !plain_view || left_view {
            return Ok(None);
        }
        let first_is_standing = Self::same_key(&key(&rows[0]), &stand_pk);
        // The part stands on its first row, or on another of a view the load holds whole.
        let placed = standing.is_some() && (first_is_standing || rows.len() <= PART_LOAD);
        let by_key = |pk: &[Value]| rows.iter().find(|r| Self::same_key(&key(r), pk)).cloned();
        // The pass over the part's rows is the part's own load or a walk of its view: BC loads 40 rows and the runner's window is
        // 20, so views of the window's size or more keep main's answer (S1Counts N20 and N60 ModAll differ in the set log; issue 11066).
        let pass_ok = placed && rows.len() < Self::WINDOW;
        let (own, other): (Vec<&PartStmt>, Vec<&PartStmt>) = why.stmts.iter().partition(|s| s.company == company);
        let read = match (own.as_slice(), other.as_slice()) {
            // A validate that asks `CurrPage.Update` gives one pass over the part's rows whatever it wrote (S5 `PgUpdBefore` and
            // `PgUpdAfter`: ModAll, Insert, Delete, NoWrite): the host's refresh reads it, the statements add no read.
            _ if asks.update => None,
            ([], [o]) if o.kind == TxWriteKind::ModifyAll => {
                standing.filter(|_| pass_ok).map(|stand| PartRead::Pass { stand })
            }
            ([], [o]) if o.kind == TxWriteKind::Insert => standing.map(|row| PartRead::Row { row, stands: true }),
            ([s], []) if s.kind == TxWriteKind::ModifyAll => {
                standing.filter(|_| pass_ok).map(|stand| PartRead::Pass { stand })
            }
            ([s], []) if s.kind == TxWriteKind::Modify && placed => by_key(&s.pk).map(|row| PartRead::Row {
                stands: Self::same_key(&s.pk, &stand_pk),
                row,
            }),
            // A view of one row before the insert walks onto the new row with one read (`rB99;cB99`), a longer one with two
            // (`rB02;rB02;cB02`, S1 N1 against N2 and N5 `Ins`): only the longer views are served. The client holds an inserted
            // row after the rows it had, whatever its key (corpus PR 2420 `PartRows_InsertRow`: B, D, then C), so only a new row
            // that sorts last is served: the part's rows stay in key order.
            ([s], [])
                if s.kind == TxWriteKind::Insert
                    && placed
                    && rows.len() > 2
                    && rows.last().is_some_and(|r| Self::same_key(&key(r), &s.pk)) =>
            {
                by_key(&s.pk).map(|row| PartRead::Row { row, stands: false })
            }
            ([s], []) if s.kind == TxWriteKind::Delete && standing.is_some() => {
                (!Self::same_key(&s.pk, &stand_pk)).then_some(PartRead::Gone)
            }
            ([s], []) if s.kind == TxWriteKind::Delete => {
                // The row before the one that went in the whole view, else the first.
                let before = view
                    .iter()
                    .rev()
                    .find(|r| key_cmp(&key(r), &s.pk).is_lt())
                    .or(view.first());
                before.map(|row| PartRead::Replaced { row: row.clone() })
            }
            ([s], []) if s.kind == TxWriteKind::DeleteAll && pass_ok => standing.map(|stand| PartRead::Pass { stand }),
            ([s], []) if s.kind == TxWriteKind::DeleteAll && rows.len() < Self::WINDOW => rows
                .iter()
                .find(|r| key_cmp(&key(r), &stand_pk).is_gt())
                .map(|row| PartRead::Pass { stand: row.clone() }),
            _ => None,
        };
        // A row saved before the validate changes the reads that follow a single row's write (S2 `Row_ModOther`: the walk reads
        // `rB02;cB02` where an untyped part reads `rB02;rB02;cB02`): only the pass of a ModifyAll is measured with it.
        Ok(read.filter(|r| !asks.saved_first || matches!(r, PartRead::Pass { .. })))
    }

    /// After a SetValue of a control of top-level `host` validated without an error and without `CurrPage.SaveRecord`: each
    /// part whose table the validate wrote reads what `admit_part_read` admits. `update_asked`: the validate asked for a
    /// `CurrPage.Update`.
    pub(super) fn reload_parts_after_host_validate_writes(
        &mut self,
        host: &St,
        start: ValidateStart,
        update_asked: bool,
    ) -> Result<(), Signal> {
        // The mark of an earlier SetValue ends here: it holds only for the part reads that follow the SetValue that set it.
        Self::clear_write_marks(host);
        let asks = SetValueAsks {
            update: update_asked,
            saved_first: host.borrow().part_pass.saved_first,
        };
        let Some(stmts) = self.part_statements(start.mark) else {
            return Ok(());
        };
        if stmts.is_empty() || self.reload_two_parts(host, &stmts, &start, asks)? {
            return Ok(());
        }
        let tables: Vec<u32> = stmts.iter().map(|s| s.table).collect();
        let Some((control, part)) = self.reload_shape(host, &tables)? else {
            return Ok(());
        };
        let table = self.table(&self.page_rec(&part))?.object;
        let why = self.part_why(host, control, part, table, &stmts, &start);
        if let Some(read) = self.admit_part_read(HostShape::OnePart, &why, asks)? {
            self.run_part_read(host, why.control, &why.part, read)?;
        }
        Ok(())
    }

    fn part_why(
        &mut self,
        host: &St,
        control: usize,
        part: St,
        table: u32,
        stmts: &[PartStmt],
        start: &ValidateStart,
    ) -> PartWhy {
        let stmts = stmts.iter().filter(|s| s.table == table).cloned().collect();
        let engine = self.engine();
        let link = page_of(&engine, host).controls[control].part_link.as_ref();
        let link_moved = link.is_some_and(|l| {
            l.provider.is_some()
                || l.entries.iter().filter_map(al_ir::LinkEntry::host_field).any(|f| {
                    let now = self.page_rec(host).borrow().fields[f].clone();
                    !Self::same_values(std::slice::from_ref(&start.host_row[f]), std::slice::from_ref(&now))
                })
        });
        PartWhy {
            control,
            part,
            stmts,
            link_moved,
        }
    }

    /// The reads of a measured two-part host (`two_part_host`). `true` when the host is one: a SetValue its reads do not admit
    /// keeps main's path for both parts.
    fn reload_two_parts(
        &mut self,
        host: &St,
        stmts: &[PartStmt],
        start: &ValidateStart,
        asks: SetValueAsks,
    ) -> Result<bool, Signal> {
        if asks.update {
            return Ok(false);
        }
        let tables: Vec<u32> = stmts.iter().map(|s| s.table).collect();
        let Some(parts) = self.two_part_host(host, &tables)? else {
            return Ok(false);
        };
        // Every written part is planned first: a part whose statements are not measured keeps main's path with its sibling.
        let mut reads = Vec::new();
        for (control, part, table) in parts {
            let why = self.part_why(host, control, part, table, stmts, start);
            let read = if why.stmts.is_empty() {
                None
            } else {
                match self.admit_part_read(HostShape::TwoParts, &why, asks)? {
                    Some(read) => Some(read),
                    None => return Ok(true),
                }
            };
            reads.push((why, read));
        }
        assume(Assumption::HostValidateTwoPartsReload);
        self.run_deferred_part_pass(host)?;
        for (why, read) in reads {
            match read {
                Some(read) => self.run_part_read(host, why.control, &why.part, read)?,
                None => why.part.borrow_mut().host_write_served = true,
            }
        }
        Ok(true)
    }

    /// The link again of the parts of `host` after a SetValue whose control's own OnValidate ran: a part that opened inside
    /// its host, whose host stands where it opened and that the test did not touch since (`part_kept_view.rs` `link_again`).
    pub(super) fn relink_parts_after_validate(&mut self, host: &St) -> Result<(), Signal> {
        if host.borrow().host.is_some() || self.host_move_running.is_some() {
            return Ok(());
        }
        let parts = host.borrow().parts.clone();
        for (idx, child) in parts {
            let due = {
                let c = child.borrow();
                let kept = &c.part_kept_view;
                c.open && kept.opened().is_some() && kept.host_unmoved() && kept.untouched_since_open_but_early_writes()
            };
            if due {
                self.link_again(host, idx, &child)?;
            }
        }
        Ok(())
    }
}
