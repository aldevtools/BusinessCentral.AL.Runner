//! Why a part of a host reads again after a host control's validate (runner issues 11038, 11049, 10340): the one owner.
//! Four reasons. (1) The validate wrote rows of the table a part shows (`reload_parts_after_host_validate_writes`). (2) The
//! host's refresh applies the part's link again (`relink_parts_after_validate`; how is `part_kept_view.rs`). (3) The validate
//! turned the part's Visible expression from false to true (`read_parts_turned_visible`). (4) The part's procedure ran the
//! part's `CurrPage.Update` (`read_parts_that_asked_update`). 3 and 4 are assumption `host-validate-part-reads`
//! (corpus-pr2705:"LT PRV Part Reads Again Tests"). 1 and 2 were measured by the
//! probe branches probe-part-reload-r1 (corpus PR 2430, host with one part, 203 cells) and p1220-probe-part-reload (no pull
//! request), served under assumption `host-validate-writes-part-rows` until they are pinned.
//!
//! Owner of: what a SetValue did to a part (`ValidateStart`, `part_statements`, `PartWhy`), the one admission of a read
//! (`admit_part_read`; `None` is main's path), the host with one visible part (`reload_shape`), the order of the reads, and the
//! questions main's first-read refusal asks of a part (`first_read_follows_reload`, `first_read_after_variable_edit`). The reads themselves are
//! `part_reload_reads.rs`, the host with two parts `part_reload_two_parts.rs`.
//!
//! Not served, main's path stays: a RecordRef write on the part's table, Rename, Truncate, more than one statement on the
//! table, a descending or filtered view, a standing row the write moved out of the view, a part standing on a row after the
//! first of more than 40 rows, a ModifyAll or DeleteAll on a view of 20 rows or more (issue 11066), a validate that asks
//! `CurrPage.Update`; with a relinked part or a second part, every write but the ones the probes ran (`admit_part_read`).
//!
//! A Document host and a host with a hidden second part are served for less (`HostShape::OneWrite`): the probe's cells wrote
//! one row statement or one ModifyAll in the part's company, without a relink, a typed row or a `CurrPage.Update`
//! (corpus-pr2470:"LT PRH Document One", "LT PRH Hidden Card" and its ListPlus, Worksheet and Document codeunits).
use super::part_reload_reads::{PART_LOAD, PartRead};
use super::parts::LINK_GROUP;
use super::state::KeptPartView;
use super::*;
use crate::state::{TxWrite, TxWriteKind};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::key_cmp;
use al_builtins::value::WriteLogMark;

const READ_ENTRY: Assumption = Assumption::HostValidatePartReads;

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
    /// The parts their own Visible expression hides, by control, each with the view its client reads with.
    hidden: Vec<(usize, St, KeptPartView)>,
    /// The open parts in the shape `reads_whole_view` admits, each with the row it stands on.
    rows: Vec<(St, Vec<Value>)>,
    /// The parts that read their rows again for this validate.
    read_again: Vec<St>,
    /// The control's own OnValidate asked no `CurrPage.Update`, of the page or of a part, and no part
    /// was hidden by its Visible expression as it began (`mark_parts_left_alone`).
    parts_not_asked: bool,
    /// A part that stands on its new row (`part_new_row_update.rs`).
    pub(super) new_line: Option<super::part_new_row_update::NewLineStart>,
}

impl ValidateStart {
    /// Sets `parts_not_asked` after the OnValidate of `host` returned; `host_not_asked`: the control's own OnValidate ran and
    /// asked no `CurrPage.Update` of the page. Before `read_parts_turned_visible`, which takes `hidden`.
    pub(super) fn note_parts_not_asked(&mut self, host: &St, host_not_asked: bool) {
        let h = host.borrow();
        let ran = h.filters_before_validate.as_ref().and_then(|v| v.ran.as_ref());
        self.parts_not_asked =
            host_not_asked && self.hidden.is_empty() && ran.is_some_and(|r| r.part_updates.is_empty());
    }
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

/// What `reload_shape` found: the visible part, the hidden part that reads beside it, and the rules their reads follow.
struct OnePartHost {
    shape: HostShape,
    visible: (usize, St),
    hidden: Option<(usize, St)>,
}

/// The host a part belongs to: the shape whose probe the reads rest on.
#[derive(Clone, Copy, PartialEq, Eq)]
enum HostShape {
    /// A Card, ListPlus or Worksheet with one part (probe-part-reload-r1).
    OnePart,
    /// A Document with one part, or one visible part beside a hidden one: only the writes their probe cells ran.
    OneWrite,
    /// Two parts (probe-part-reload-two-parts).
    TwoParts,
}

impl Session {
    /// The visible part of `host` that shows a table of `tables`, with the hidden part that reads beside it, when the host is a
    /// measured one: a top-level Card, ListPlus, Worksheet or Document with exactly one visible part, that part a ListPart on a
    /// stored (not temporary) table, standing on a row that holds no edit, declaring OnAfterGetRecord and OnAfterGetCurrRecord
    /// and neither OnFindRecord nor OnNextRecord, with no page extension and no subscriber. A second part is measured only when
    /// `hidden_second` admits it; a third part is not.
    fn reload_shape(&mut self, host: &St, tables: &[u32]) -> Result<Option<OnePartHost>, Signal> {
        let all: Vec<(usize, St)> = {
            let h = host.borrow();
            h.parts.iter().chain(h.hidden_parts.iter()).cloned().collect()
        };
        let (mut visible, mut unseen) = (Vec::new(), Vec::new());
        for (i, c) in all {
            if self.control_visible(host, i)? {
                visible.push((i, c));
            } else {
                unseen.push((i, c));
            }
        }
        let [(control, part)] = visible.as_slice() else {
            return Ok(None);
        };
        let host_type = {
            let h = host.borrow();
            let page_type = self.engine.object_facts[h.object as usize].page_type.clone();
            (h.host.is_none() && h.open).then_some(page_type).flatten()
        };
        let document = host_type == Some(al_ir::PageType::Document);
        let measured_host = document
            || matches!(
                host_type,
                Some(al_ir::PageType::Card | al_ir::PageType::ListPlus | al_ir::PageType::Worksheet)
            );
        let Some(table) = self.listpart_shape(part)? else {
            return Ok(None);
        };
        if !measured_host || !self.declares_row_triggers(part) || !tables.contains(&table) {
            return Ok(None);
        }
        let hidden = match unseen.as_slice() {
            [] => None,
            [second] => {
                let Some(second_table) = self.hidden_second(host, (*control, part), second)? else {
                    return Ok(None);
                };
                // Over the same table it reads like the visible part; over a table nothing wrote it runs nothing.
                if second_table != table && tables.contains(&second_table) {
                    return Ok(None);
                }
                Some((second_table == table).then(|| second.clone()))
            }
            _ => return Ok(None),
        };
        let shape = if document || hidden.is_some() {
            HostShape::OneWrite
        } else {
            HostShape::OnePart
        };
        Ok(Some(OnePartHost {
            shape,
            visible: (*control, part.clone()),
            hidden: hidden.flatten(),
        }))
    }

    /// The source table object of the second part `second` of a host when it is the probe's hidden one: hidden from the open
    /// on, after the visible part `first`, a measured part with both row triggers and no row of its view before the one it
    /// holds, both parts linked
    /// by the same single `field(HostField)` entry. It may use the visible part's page or another one, on every host type
    /// (corpus-pr2470:"LT PRH Hidden Card" and the same codeunits of the other three: cells HS, HT, HH).
    fn hidden_second(&mut self, host: &St, first: (usize, &St), second: &(usize, St)) -> Result<Option<u32>, Signal> {
        let (control, part) = second;
        let at_open = {
            let h = host.borrow();
            h.hidden_parts.iter().any(|(_, c)| Rc::ptr_eq(c, part))
                && h.parts.iter().any(|(_, c)| Rc::ptr_eq(c, first.1))
        };
        let linked = match (self.one_field_link(host, first.0), self.one_field_link(host, *control)) {
            (Some(a), Some(b)) => a == b,
            _ => false,
        };
        let Some(table) = self.listpart_shape(part)? else {
            return Ok(None);
        };
        let shape = at_open
            && first.0 < *control
            && linked
            && self.declares_row_triggers(part)
            && self.no_row_before_current(part)?;
        Ok(shape.then_some(table))
    }

    /// No row of the view of part `child` sorts before the row it holds: it stands on the first one, or the validate deleted
    /// the first one while it stood there.
    fn no_row_before_current(&mut self, child: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(child);
        let rows = self.view_rows(&rec, 1)?;
        let table = self.table(&rec)?;
        let current = table.primary_key(&rec.borrow().fields);
        Ok(rows
            .first()
            .is_some_and(|f| !key_cmp(&table.primary_key(f), &current).is_lt()))
    }

    fn declares_row_triggers(&self, part: &St) -> bool {
        self.declares(part, "onaftergetrecord") && self.declares(part, "onaftergetcurrrecord")
    }

    /// The `SubPageLink` of the part control `control` of `host` when it is one `PartField = field(HostField)` entry, with no
    /// Provider and no view.
    pub(super) fn one_field_link(&mut self, host: &St, control: usize) -> Option<al_ir::LinkEntry> {
        let engine = self.engine();
        let link = page_of(&engine, host).controls[control].part_link.as_ref()?;
        match (link.provider.is_none() && link.view.is_none(), link.entries.as_slice()) {
            (true, [entry @ al_ir::LinkEntry::Field(..)]) => Some(entry.clone()),
            _ => None,
        }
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
        let mut hidden = Vec::new();
        for (control, part) in self.parts_own_visible_hides(st)? {
            let held = part.borrow().part_kept_view.client().cloned();
            hidden.extend(held.map(|view| (control, part, view)));
        }
        let mut rows = Vec::new();
        for (control, part) in self.shown_and_hidden_parts(st) {
            let key = self.page_rec(&part).borrow().key;
            if self.reads_whole_view(st, control, &part, key)? && part.borrow().cursor == Cursor::Row {
                let row = self.page_rec(&part).borrow().fields.to_vec();
                rows.push((part, row));
            }
        }
        Ok(ValidateStart {
            mark: self.tx.write_log_mark(),
            host_row,
            hidden,
            rows,
            read_again: Vec::new(),
            parts_not_asked: false,
            new_line: self.new_line_start(st),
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
        Ok(!fills_a_load(self.view_rows(&rec, load_size())?.len()))
    }

    /// The first field read on `child` while its `host` holds an edit of a page variable alone, not of Rec: BC saves nothing
    /// and runs no trigger (corpus-pr2906:"LT SFL Tests" Page_SetSelectionFilter_NoCurr_Validate_Read_ShptRow_InvRow,
    /// _PlainNoCurr_Validate_Read_ShptRow_InvRow, _BaseShape_Validate_Read_ShptRow_InvRow, `log RS` is empty). The facts of those
    /// cells: a ListPlus on a stored row, with OnOpenPage as its only trigger or with none
    /// (corpus-pr2922:"LT R1B VNoOpen Tests"/Page_NoRowR1_VNoOpen_Read), runs modal as a lookup (`edit_limits_measured`); the
    /// test's only call on it but for value reads is one SetValue of a control bound to a page variable, which left Rec as it
    /// was; its OnValidate read the part's rows again, or asked nothing of the part (`mark_parts_left_alone`); the parts are
    /// linked by fields. Main's refusal stays for an OnValidate that asks a part for an Update or turns it visible without
    /// that read, for a part left alone whose page AL code took, and for a part with
    /// OnAfterGetCurrRecord (_SortKey_, the open log lacks two runs, issue 11574).
    pub(super) fn first_read_after_variable_edit(&self, host: &St, child: &St) -> bool {
        use super::pinned_shape::TestCall;
        let engine = self.engine();
        let page = page_of(&engine, host);
        let h = host.borrow();
        let mut calls = h.tree_calls.iter().filter(|c| c.call != TestCall::Read);
        let variable_typed = match (calls.next(), calls.next()) {
            (Some(c), None) => {
                let bound_to_variable = |i: usize| matches!(page.controls[i].binding, al_ir::Binding::Var(_));
                c.part.is_none() && !c.failed && matches!(c.call, TestCall::Write(i) if bound_to_variable(i))
            }
            _ => false,
        };
        let served = child.borrow().read_by_validate
            && variable_typed
            && h.cursor == Cursor::Row
            && !h.draft
            && !h.tree_calls_unknown
            && !h.set_value_changed_rec
            && h.modal
            && h.lookup
            && self.page_type(host) == Some(&al_ir::PageType::ListPlus)
            && edit_limits_measured(&engine, h.object as usize)
            && page.triggers.iter().all(|(n, _)| n == "onopenpage")
            && self.unextended_unsubscribed(host)
            && !self.any_part_declares(host, "onaftergetcurrrecord")
            && child
                .borrow()
                .host
                .as_ref()
                .is_some_and(|&(_, i)| self.linked_by_fields_only(host, i));
        if served {
            assume(Assumption::HostVariableEditPartRead);
        }
        served
    }

    /// Whether the part control `control` of `host` has a SubPageLink, every entry of it `PartField = field(HostField)`.
    pub(super) fn linked_by_fields_only(&self, host: &St, control: usize) -> bool {
        let engine = self.engine();
        let link = page_of(&engine, host).controls[control].part_link.as_ref();
        link.is_some_and(|l| l.entries.iter().all(|e| matches!(e, al_ir::LinkEntry::Field(..))))
    }

    /// Whether the page of a part control of `host`, visible or not, declares trigger `name` (lower case). The part controls are
    /// asked and not the open parts: a closed host holds none.
    pub(super) fn any_part_declares(&self, host: &St, name: &str) -> bool {
        let engine = self.engine();
        let mut parts = page_of(&engine, host).controls.iter().filter_map(|c| c.part_page);
        parts.any(|o| {
            let page = engine.program.objects[o].page.as_ref();
            page.is_some_and(|p| p.triggers.iter().any(|(n, _)| n == name))
        })
    }

    /// Forgets which parts of `host` a validate's writes reloaded (`PageState::host_write_served`) and which it read again or left alone
    /// (`PageState::read_by_validate`).
    pub(super) fn clear_write_marks(host: &St) {
        let h = host.borrow();
        for (_, c) in h.parts.iter().chain(h.hidden_parts.iter()) {
            let mut c = c.borrow_mut();
            c.host_write_served = false;
            c.read_by_validate = false;
        }
    }

    /// Marks (`PageState::read_by_validate`) each part that a validate which asked nothing of the parts left alone: in a shape
    /// `reads_whole_view` admits, on a row, whose page no code took since the host opened (`part_reached_by_code`), with no
    /// extension or subscriber, and no statement wrote its table. BC runs no
    /// trigger of it and its first read gives the row it stands on (corpus-pr2922:"LT R1B VIdle Tests"/Page_NoRowR1_VIdle_Read).
    fn mark_parts_left_alone(&mut self, host: &St, stmts: &[PartStmt]) -> Result<(), Signal> {
        for (control, part) in self.shown_and_hidden_parts(host) {
            let (key, table) = {
                let rec = self.page_rec(&part);
                let r = rec.borrow();
                (r.key, r.table)
            };
            if part.borrow().cursor == Cursor::Row
                && !part.borrow().part_reached_by_code
                && stmts.iter().all(|s| s.table != table)
                && self.unextended_unsubscribed(&part)
                && self.reads_whole_view(host, control, &part, key)?
            {
                part.borrow_mut().read_by_validate = true;
            }
        }
        Ok(())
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
        // A Document and a host with a hidden part: one statement of the kinds the cells ran, nothing around it.
        let one_write = matches!(
            why.stmts.as_slice(),
            [s] if s.company == company
                && matches!(s.kind, TxWriteKind::ModifyAll | TxWriteKind::Insert | TxWriteKind::Modify | TxWriteKind::Delete)
        );
        if shape == HostShape::OneWrite && (!one_write || why.link_moved || asks.update || asks.saved_first) {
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
        // (corpus-pr2430:"LT PRR S6 Relink" `S6_RelinkModNew`, `S6_RelinkModOld`). Of two parts, a relinked one over a table
        // nothing wrote reads its rows again too (corpus-pr2470:"LT PRH Relinked Card" `Card_NKT_MOVENEW`).
        let unwritten_relink = shape == HostShape::TwoParts && why.link_moved && why.stmts.is_empty();
        let own_modify_all =
            matches!(why.stmts.as_slice(), [s] if s.kind == TxWriteKind::ModifyAll && s.company == company);
        if why.link_moved && !own_modify_all && !unwritten_relink {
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
        let pass_ok = placed && !fills_a_load(rows.len());
        let (own, other): (Vec<&PartStmt>, Vec<&PartStmt>) = why.stmts.iter().partition(|s| s.company == company);
        let read = match (own.as_slice(), other.as_slice()) {
            // A validate that asks `CurrPage.Update` gives one pass over the part's rows whatever it wrote (S5 `PgUpdBefore` and
            // `PgUpdAfter`: ModAll, Insert, Delete, NoWrite): the host's refresh reads it, the statements add no read.
            _ if asks.update => None,
            ([], []) if unwritten_relink => standing.filter(|_| pass_ok).map(|stand| PartRead::Pass { stand }),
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
            ([s], []) if s.kind == TxWriteKind::DeleteAll && !fills_a_load(rows.len()) => rows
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
        for part in &start.read_again {
            part.borrow_mut().read_by_validate = true;
        }
        let asks = SetValueAsks {
            update: update_asked,
            saved_first: host.borrow().part_pass.saved_first,
        };
        let Some(stmts) = self.part_statements(start.mark) else {
            return Ok(());
        };
        if start.parts_not_asked {
            self.mark_parts_left_alone(host, &stmts)?;
        }
        if stmts.is_empty() || self.reload_two_parts(host, &stmts, &start, asks)? {
            return Ok(());
        }
        let tables: Vec<u32> = stmts.iter().map(|s| s.table).collect();
        let Some(found) = self.reload_shape(host, &tables)? else {
            return Ok(());
        };
        // Every reading part is planned first: one whose read is not measured keeps main's path with its sibling.
        let mut reads = Vec::new();
        for (control, part) in std::iter::once(found.visible).chain(found.hidden) {
            // One read serves the turn or the Update and the writes (corpus-pr2705:"LT PRV Part Reads Cells Tests"/H5_LfP_4RowsHidden_mV).
            if start.read_again.iter().any(|p| Rc::ptr_eq(p, &part)) {
                continue;
            }
            let table = self.table(&self.page_rec(&part))?.object;
            let why = self.part_why(host, control, part, table, &stmts, &start);
            let Some(read) = self.admit_part_read(found.shape, &why, asks)? else {
                return Ok(());
            };
            reads.push((why, read));
        }
        for (why, read) in reads {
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
    /// keeps main's path for both parts, except with a second part that was never shown, which `reload_shape` measures too.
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
        let Some((parts, never_shown)) = self.two_part_host(host, &tables)? else {
            return Ok(false);
        };
        // Every written part is planned first: a part whose statements are not measured keeps main's path with its sibling.
        let mut reads = Vec::new();
        for (control, part, table) in parts {
            let why = self.part_why(host, control, part, table, stmts, start);
            let read = if why.stmts.is_empty() && !why.link_moved {
                None
            } else {
                match self.admit_part_read(HostShape::TwoParts, &why, asks)? {
                    Some(read) => Some(read),
                    None => return Ok(!never_shown),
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

    /// The parts of `host` with a source table: a part without one has no rows to read again.
    fn shown_and_hidden_parts(&self, host: &St) -> Vec<(usize, St)> {
        let h = host.borrow();
        let parts = h.parts.iter().chain(h.hidden_parts.iter());
        parts.filter(|(_, part)| self.has_source(part)).cloned().collect()
    }

    /// The parts of `host`, in control order, that their own Visible expression hides now, inside groups that are visible (a
    /// group that turns visible makes its part read nothing: corpus-pr2705:"LT PRV Part Reads Cells Tests"/H6_GrpT_4RowsHidden_V,
    /// H6_GrpOwnT_4RowsHidden_V).
    fn parts_own_visible_hides(&mut self, host: &St) -> Result<Vec<(usize, St)>, Signal> {
        let mut parts = self.shown_and_hidden_parts(host);
        parts.sort_by_key(|(control, _)| *control);
        let mut out = Vec::new();
        for (control, part) in parts {
            let client_key = part.borrow().part_kept_view.client().map_or(0, |view| view.key);
            let by_expression = matches!(
                page_of(&self.engine(), host).controls[control].prop("visible"),
                Some(al_ir::PropVal::Routine(_))
            );
            if by_expression
                && self.reads_whole_view(host, control, &part, client_key)?
                && self.groups_visible(host, control)?
                && !self.prop_bool_now(host, control, "visible", true)?
            {
                out.push((control, part));
            }
        }
        Ok(out)
    }

    /// The validate's code moved Rec of a part of `host` off the row its client stands on: the part notes that row.
    pub(super) fn note_parts_moved_by_code(&mut self, start: &ValidateStart) -> Result<(), Signal> {
        for (part, row) in &start.rows {
            let rec = self.page_rec(part);
            let table = self.table(&rec)?;
            if !Self::same_key(&table.primary_key(&rec.borrow().fields), &table.primary_key(row)) {
                part.borrow_mut().part_kept_view.note_rec_moved(row.clone());
            }
        }
        Ok(())
    }

    /// Reason 3: a part whose own Visible expression the validate turned from false to true reads its rows from the row its
    /// Rec stands on, under the view its client reads with (`PartKeptView::client`): a filter, a key or a direction the code
    /// set on Rec without an Update is gone, a filter of the test and MarkedOnly stay
    /// (corpus-pr2705:"LT PRV Part Reads Again Tests"/Full_4RowsHidden_VF, corpus-pr2705:"LT PRV Part Reads Cells Tests"/H1_LfT_4RowsHidden_f_V,
    /// H3_LfT_4RowsHidden_M_V, H4_LfT_4RowsHidden_A_V, H4_LfT_4RowsHidden_K_V, H4_LfT_4RowsHidden_O_V).
    pub(super) fn read_parts_turned_visible(&mut self, host: &St, start: &mut ValidateStart) -> Result<(), Signal> {
        for (control, part, held) in std::mem::take(&mut start.hidden) {
            if !(self.reads_whole_view(host, control, &part, held.key)? && self.control_visible(host, control)?) {
                continue;
            }
            if !self.declares(&part, "onaftergetcurrrecord") && !self.turns_from_no_or_first_row(&part)? {
                continue;
            }
            assume(READ_ENTRY);
            let rec = self.page_rec(&part);
            let (filters, key, ascending) = {
                let r = rec.borrow();
                (r.filters.clone(), r.key, r.ascending)
            };
            self.part_view_as_held(host, control, &part, held)?;
            self.read_part_from_its_row(&part, "=><")?;
            // The part's own Update in the same validate reads the code's view after this read.
            if part.borrow().refresh.asked_by_update() {
                let mut r = rec.borrow_mut();
                (r.filters, r.key, r.ascending) = (filters, key, ascending);
            }
            start.read_again.push(part);
        }
        Ok(())
    }

    /// The turns measured on a part without OnAfterGetCurrRecord: it stands on no row or on the first row it holds, and asked no
    /// Update of its own (corpus-pr2906:"LT SFL Tests"/Page_SetSelectionFilter_NoCurr_Validate_ShptRow_InvRow,
    /// corpus-pr2906:"LT SFL Tests"/Page_SetSelectionFilter_PlainNoCurr_Validate_ShptRow_InvRow, corpus-pr2906:"LT SFL Tests"/Page_SetSelectionFilter_BaseShape_Validate_ShptRow_InvRow).
    fn turns_from_no_or_first_row(&mut self, part: &St) -> Result<bool, Signal> {
        if part.borrow().refresh.asked_by_update() {
            return Ok(false);
        }
        let rec = self.page_rec(part);
        let key = self.row_key(&rec)?;
        let c = part.borrow();
        Ok(c.cursor != Cursor::Row || c.window.first().is_some_and(|w| Self::same_key(&w.key, &key)))
    }

    /// Reason 4: a part that asked its own `CurrPage.Update` in the validate (`part_updates`) reads its rows from the row it
    /// stands on, under the filters its Rec holds; also a part that stays hidden. A part on no row is asked `=><`. The argument
    /// of Update and the number of calls change nothing: one read (corpus-pr2705:"LT PRW Update Calls Tests"/Calls_LfT_4RowsShown_W,
    /// Calls_LfT_4RowsShown_UU, _WW, _UW, _WU, _WUW, Calls_LfP_4RowsShown_W, _UU).
    pub(super) fn read_parts_that_asked_update(
        &mut self,
        host: &St,
        part_updates: &[(usize, bool)],
        start: &mut ValidateStart,
    ) -> Result<(), Signal> {
        let mut asked: Vec<usize> = part_updates.iter().map(|(control, _)| *control).collect();
        asked.sort_unstable();
        asked.dedup();
        for control in asked {
            let mut parts = self.shown_and_hidden_parts(host).into_iter();
            let Some((_, part)) = parts.find(|(i, _)| *i == control) else {
                continue;
            };
            let key = self.page_rec(&part).borrow().key;
            // No Update of a part without OnAfterGetCurrRecord is measured.
            if part.borrow().refresh.asked_by_update()
                && self.declares(&part, "onaftergetcurrrecord")
                && self.reads_whole_view(host, control, &part, key)?
            {
                let which = match (part.borrow().cursor, self.page_rec(&part).borrow().ascending) {
                    (Cursor::Row, true) => "=>",
                    (Cursor::Row, false) => "=<",
                    _ => "=><",
                };
                assume(READ_ENTRY);
                part.borrow_mut().refresh.cancel();
                self.read_part_from_client_row(&part, which)?;
                start.read_again.push(part);
            }
        }
        Ok(())
    }

    /// The parts the cells of reasons 3 and 4 measure: an open ListPart over a stored table, with OnAfterGetRecord
    /// and both or none of OnFindRecord and OnNextRecord, with or without OnAfterGetCurrRecord, no part of its own, no Provider link, no extension,
    /// no subscriber and no unsaved edit; its host is a top-level ListPlus, Card or Document in edit mode that stands on a
    /// row, of a stored or a temporary source table (corpus-pr2705:"LT PRW Host Table Tests"/Host_TmpLfT_4RowsHidden_V, Host_TmpCdT_4RowsShown_U,
    /// Host_TmpDcT_4RowsShown_W). The part itself may stand on a row, on none, or on the untouched new line of an empty part (not under a modal host).
    /// `key` is the key the read uses: the client's at a turn (H4_LfP_4RowsHidden_KV, _K_V), Rec's at an Update; another key than the
    /// primary key needs OnFindRecord.
    fn reads_whole_view(&mut self, host: &St, control: usize, part: &St, key: usize) -> Result<bool, Signal> {
        let engine = self.engine();
        let page = page_of(&engine, part);
        let object = part.borrow().object as usize;
        let host_ok = {
            let h = host.borrow();
            let host_type = engine.object_facts[h.object as usize].page_type.as_ref();
            h.host.is_none()
                && h.mode == PageMode::Edit
                && h.cursor == Cursor::Row
                && !h.draft
                && matches!(
                    host_type,
                    Some(al_ir::PageType::ListPlus | al_ir::PageType::Card | al_ir::PageType::Document)
                )
        };
        let part_ok = {
            let c = part.borrow();
            // The new line an empty editable part shows since its open is no edit (Editable_0RowsHidden_V).
            let new_line_untouched = c.draft && c.placeholder_line && c.new_line;
            c.open
                && (!c.draft || new_line_untouched)
                && !c.dirty
                && c.parts.is_empty()
                && !(c.new_line && host.borrow().modal)
        };
        let link = page_of(&engine, host).controls[control].part_link.as_ref();
        Ok(host_ok
            && self.has_source(host)
            && part_ok
            && link.is_none_or(|l| l.provider.is_none())
            && engine.object_facts[object]
                .page_type
                .as_ref()
                .is_some_and(|t| t.lower() == "listpart")
            && !self.page_rec(part).borrow().temporary
            && (key == 0 || self.declares(part, "onfindrecord"))
            && page.extensions.is_empty()
            && !engine.events.any_subscriber_of(object)
            && self.declares(part, "onaftergetrecord")
            && self.declares(part, "onfindrecord") == self.declares(part, "onnextrecord"))
    }
}

/// Whether page `object` limits edits as the hosts of corpus-pr2906:"LT SFL Tests" do: InsertAllowed, ModifyAllowed and
/// DeleteAllowed all `false` (the host of the _BaseShape_ cells) or none of them declared (the hosts of the other cells), next
/// to the plain properties alone.
fn edit_limits_measured(engine: &Engine, object: usize) -> bool {
    const LIMITS: [&str; 3] = ["insertallowed", "modifyallowed", "deleteallowed"];
    let properties = &engine.program.objects[object].properties;
    let limits = || {
        properties
            .iter()
            .filter(|(k, _)| LIMITS.contains(&k.to_ascii_lowercase().as_str()))
    };
    super::pinned_shape::properties_within(engine, object, &LIMITS)
        && matches!(limits().count(), 0 | 3)
        && limits().all(|(_, v)| v.eq_ignore_ascii_case("false"))
}
