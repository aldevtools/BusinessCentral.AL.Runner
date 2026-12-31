//! The row a linked ListPart lands on when its host reads it again: a Find from the key the part holds, inside the new link
//! filters. `parts.rs` (`sync_part`) asks [`Session::part_held_line`] before it points the part at the host's row and
//! [`Session::land_part_from_held_line`] after.
//!
//! The host moved to another record (the link filters changed): `Find('=><')`, so the line itself, else the next, else the
//! previous one. That Find starts from the row the part read last (`PageState::last_row_read`): the shown line, but after a walk
//! of a part with OnAfterGetRecord alone the top row it read. The host stayed (an action, `CurrPage.Update`): the shown line
//! itself, else a line beside it ([`Session::line_after_action`]). A part on the blank line of an empty view holds the key of that
//! blank line. The part then reads the rows around the landed line (`refill.rs`, `read_reloaded_part_rows_around`).
//!
//! A part linked by const() values alone keeps a later line over a host move and reads nothing
//! ([`Session::part_stays_over_host_move`]). A link with a filter() entry is not served.

use super::parts::LINK_GROUP;
use super::*;
use crate::state::TxWriteKind;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

/// The row a part read last, from which a move of its host finds (`PageState::last_row_read`).
#[derive(Clone, Default)]
pub(crate) enum LastRowRead {
    /// The row it shows.
    #[default]
    Shown,
    /// Another row: the top one of the walk that read it again.
    Row(Vec<Value>),
    /// A test call moved in the part since its rows were read: the shown row is not it.
    TestMoved,
}

/// The line a part holds before a reload.
pub(super) struct HeldLine {
    /// Its fields; Find reads the key fields among them.
    fields: Vec<Value>,
    /// It is the blank line of an empty view.
    blank: bool,
    /// The row it read last (`PageState::last_row_read`).
    last_read: LastRowRead,
    /// Its test filter is served at a host action, not over a move of the host.
    action_only: bool,
}

/// What became of the line a part held.
#[derive(Clone, Copy, PartialEq, Eq)]
enum LineNow {
    /// Stored and in the view.
    Kept,
    /// Stored, no longer in the view.
    LeftView,
    Renamed,
    Deleted,
    /// The host moved: the part holds a line of the row before.
    OfOtherHostRow,
}

impl Session {
    /// The key linked ListPart `child` holds: its row, or the blank line of its empty view. `None` for a part the rule is not
    /// measured for (its own OnFindRecord or OnNextRecord, a line being typed, a row its OnOpenPage left Rec on).
    pub(super) fn part_held_line(&mut self, host: &St, control: usize, child: &St) -> Result<Option<HeldLine>, Signal> {
        let engine = self.engine();
        let linked = page_of(&engine, host).controls[control]
            .part_link
            .as_ref()
            .is_some_and(|l| {
                // A filter() entry, also of one value, has no cell.
                l.provider.is_none()
                    && !l.entries.is_empty()
                    && (l.entries.iter().enumerate())
                        .all(|(n, e)| matches!(e, ir::LinkEntry::Field(..)) || l.consts.contains(&n))
            });
        // Not measured: a temporary source, marks, the reads of a part in another key with OnAfterGetRecord alone, and a filter
        // of the part's own that names more than one value. A filter the test set changes nothing at a host action, whatever
        // it names (assumed, corpus PR 3123 cells); over a move of the host only `<>X` on a part with OnAfterGetCurrRecord is
        // measured (BC walks the host records, which is not modelled for the other filters).
        let current_record = self.declares(child, "onaftergetcurrrecord");
        let mut action_only = false;
        let measured_view = self.has_source(child) && {
            let rec = self.page_rec(child);
            let r = rec.borrow();
            let c = child.borrow();
            !r.temporary
                && !r.marked_only
                && (r.key == 0 || !self.declares_only_after_get_record(child))
                && r.filters.iter().all(|f| {
                    // One value each: a `field()` or `const()` of the link or of a view (corpus PR 3086), not a `filter()` of a
                    // range or a list.
                    if f.group != LINK_GROUP && c.test_filters.iter().any(|t| t.field == f.field) {
                        action_only |= !(current_record && matches!(f.expr, al_builtins::filter::FilterExpr::Ne(_)));
                        return true;
                    }
                    match &f.expr {
                        al_builtins::filter::FilterExpr::Range(Some(a), Some(b)) => {
                            Self::same_values(std::slice::from_ref(a), std::slice::from_ref(b))
                        }
                        al_builtins::filter::FilterExpr::Eq(_) => true,
                        _ => false,
                    }
                })
        };
        let stands = {
            let c = child.borrow();
            (c.cursor == Cursor::Row && !c.draft && !c.dirty) || Self::on_untouched_blank_line(&c)
        };
        if !linked
            || !stands
            || !measured_view
            || !self.top_level_document_host(host)
            || !self.is_list(child)
            || self.declares(child, "onaftergetcurrrecord") && !self.declares(child, "onaftergetrecord")
            || self.declares(child, "onfindrecord")
            || self.declares(child, "onnextrecord")
            || self.moved_rec_part_kept(child)?
            || !self.part_in_order_of_its_views(child)?
        {
            return Ok(None);
        }
        Ok(Some(HeldLine {
            fields: self.page_rec(child).borrow().fields.to_vec(),
            blank: child.borrow().cursor != Cursor::Row,
            last_read: child.borrow().last_row_read.clone(),
            action_only,
        }))
    }

    /// The reload is one the cells hold: the host moved to another record, or it stayed and runs an action.
    pub(super) fn part_landing_measured(&self, host: &St, host_moved: bool) -> bool {
        match host_moved {
            true => self.host_move_running.is_some(),
            false => host.borrow().running_action.is_some(),
        }
    }

    /// The host moved and the link of `child` names no field of the host, only `const()` values: the part keeps its line and
    /// reads nothing. Measured on a later line; a part on its first line reads as a part that opens.
    pub(super) fn part_stays_over_host_move(&mut self, host: &St, control: usize, child: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let by_const = (page_of(&engine, host).controls[control].part_link.as_ref())
            .is_some_and(|l| l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Filter(..))));
        if self.host_move_running.is_none() || !by_const || self.part_on_later_row(child)?.is_none() {
            return Ok(false);
        }
        assume(Assumption::SubformKeepsShownLine);
        Ok(true)
    }

    /// After an action the host reads its row twice; between the two reads a linked part reads
    /// - with OnAfterGetRecord and OnAfterGetCurrRecord, when the action deleted its shown line: the line it shows instead, twice,
    ///   then OnAfterGetCurrRecord (`RD1 r10 r10 c10 RD1 CD1`), and it holds that line from then on;
    /// - with OnAfterGetRecord alone, when it asked for its own `CurrPage.Update` on a later line: that line
    ///   (`RD1 r20 RD1 CD1`).
    ///
    /// A host without row triggers has the reads of the part too. The host is open on a stored row and its OnAction ran.
    pub(super) fn read_parts_between_host_reads(&mut self, host: &St) -> Result<(), Signal> {
        let engine = self.engine();
        let measured = {
            let h = host.borrow();
            let ran = h.running_action.is_some_and(|i| {
                let action = &page_of(&engine, host).controls[i];
                action.run_object.is_none() && action.trigger("onaction").is_some()
            });
            ran && h.open && h.cursor == Cursor::Row && !h.draft
        };
        if !measured {
            return Ok(());
        }
        let parts = host.borrow().parts.clone();
        for (control, child) in &parts {
            if child.borrow().cursor != Cursor::Row || self.part_held_line(host, *control, child)?.is_none() {
                continue;
            }
            let rec = self.page_rec(child);
            if self.declares_only_after_get_record(child) {
                if child.borrow().refresh.asked() {
                    let _read = self.read_later_part_row(child, false)?;
                }
            } else if self.declares(child, "onaftergetrecord") && self.stored_row(&rec)?.is_none() {
                let probe = Rc::new(RefCell::new(rec.borrow().clone()));
                if self.line_after_action(host, &probe, false)? != Some(LineNow::Deleted) {
                    continue;
                }
                assume(Assumption::SubformKeepsShownLine);
                let before = self.xrec_before_move(child);
                let landed = probe.borrow().fields.to_vec();
                // A part in another key reads the line once more (`r20 r20 r20 c20`).
                let reads = if rec.borrow().key == 0 { 2 } else { 3 };
                for _ in 0..reads {
                    self.read_refilled_row(child, &rec, &landed)?;
                }
                self.current_record_trigger(child, before)?;
            }
        }
        Ok(())
    }

    /// Moves `probe`, which holds the fields of the line a part held when the running action of `host` started, onto the line
    /// the part shows after it (`blank`: it held the blank line of an empty view):
    /// - the line is stored and in the view: that line, at its new place when the action changed a sort field;
    /// - the line was deleted, or it was the blank line: the previous line, else the next, `Find('=<>')`;
    /// - the line was renamed or left the view: the next line in key order, else the previous one.
    ///
    /// `None`: the view is empty, or the writes of the action do not tell a delete from a rename (not measured).
    fn line_after_action(&mut self, host: &St, probe: &Rec, blank: bool) -> Result<Option<LineNow>, Signal> {
        let held = probe.borrow().fields.to_vec();
        let ascending = probe.borrow().ascending;
        let now = match self.stored_row(probe)? {
            Some(stored) => {
                let key = self.row_key(probe)?;
                probe.borrow_mut().fields = stored.into();
                // `Find('=')` alone also finds a row outside the filters.
                if self.finds(probe, "=<>")? && Self::same_key(&self.row_key(probe)?, &key) {
                    return Ok(Some(LineNow::Kept));
                }
                probe.borrow_mut().fields = held.into();
                LineNow::LeftView
            }
            None if blank => LineNow::Deleted,
            None => match self.line_gone_by(host, probe)? {
                Some(gone) => gone,
                None => return Ok(None),
            },
        };
        let which = match now {
            LineNow::LeftView | LineNow::Renamed if ascending => "=><",
            _ => "=<>",
        };
        Ok(self.finds(probe, which)?.then_some(now))
    }

    /// How the running action of `host` removed the line `probe` holds: deleted or renamed. `None` when its writes hold both or
    /// neither, or a Commit in the action emptied the log.
    fn line_gone_by(&mut self, host: &St, probe: &Rec) -> Result<Option<LineNow>, Signal> {
        let key = self.row_key(probe)?;
        let mark = host.borrow().log_before_action;
        let Some(writes) = mark.and_then(|m| self.tx.writes_since(m)) else {
            return Ok(None);
        };
        let p = probe.borrow();
        let (mut deleted, mut renamed) = (false, false);
        for w in writes.iter().filter(|w| w.table == p.table && w.company == p.company) {
            match w.kind {
                TxWriteKind::Delete => deleted |= Self::same_key(&w.pk, &key),
                TxWriteKind::DeleteAll | TxWriteKind::Truncate => deleted = true,
                TxWriteKind::Rename => renamed |= Self::same_key(&w.pk, &key),
                TxWriteKind::Other => renamed = true,
                TxWriteKind::Insert | TxWriteKind::Modify | TxWriteKind::ModifyAll => {}
            }
        }
        Ok(match (deleted, renamed) {
            (true, false) => Some(LineNow::Deleted),
            (false, true) => Some(LineNow::Renamed),
            _ => None,
        })
    }

    fn finds(&mut self, probe: &Rec, which: &str) -> Result<bool, Signal> {
        self.ret_used = true;
        let found = self.record_op(RecordOp::Find, probe, &mut [Value::Text(which.into())])?;
        Ok(matches!(found, Value::Boolean(true)))
    }

    /// Lands `child`, which held `held` and has its new link filters, and reads the rows around the landed line.
    /// `false`: the part reads as a part that opens (it lands on the first line of a view, or the view is empty).
    pub(super) fn land_part_from_held_line(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
        held: HeldLine,
        host_moved: bool,
    ) -> Result<bool, Signal> {
        // A part without OnAfterGetCurrRecord in which the test moved does not land from the shown line: BC 28 lands from the
        // row it read, not from the one the test moved to (lines 10, 20, 30, on 20: 15 among 15, 25, 35, with
        // OnAfterGetRecord and with no row trigger; a local observation, not a corpus case). Main's answer stays.
        if host_moved
            && (held.action_only
                || matches!(held.last_read, LastRowRead::TestMoved) && !self.declares(child, "onaftergetcurrrecord"))
        {
            return Ok(false);
        }
        let rec = self.page_rec(child);
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        // A move of the host finds from the row the part read last, an action keeps the shown line.
        let (from, from_shown) = match held.last_read {
            LastRowRead::Row(row) if host_moved => {
                let shown = Self::same_values(&row, &held.fields);
                (row, shown)
            }
            _ => (held.fields, true),
        };
        probe.borrow_mut().fields = from.into();
        let now = match host_moved {
            true => self.finds(&probe, "=><")?.then_some(LineNow::OfOtherHostRow),
            false => self.line_after_action(host, &probe, held.blank)?,
        };
        let Some(now) = now else {
            return Ok(false);
        };
        // The landed line, then the lines above it from the nearest up.
        let mut rows = self.rows_from(&probe, -1, usize::MAX)?;
        let at = rows.len() - 1;
        rows.reverse();
        rows.extend(self.rows_from(&probe, 1, load_size() + 1)?.into_iter().skip(1));
        // A reload that needs a further load, of the lines above or of the line and those below it, is not served: main's
        // answer stays. How many loads such a part reads depends on the lines it held before.
        if exceeds_a_load(at) || exceeds_a_load(rows.len() - at) {
            return Ok(false);
        }
        // With OnAfterGetRecord alone the line shown instead of a deleted one is read once more, before the walk
        // (corpus PR 3123 cells: `r10 r10 r30 r10`).
        if now == LineNow::Deleted && self.declares_only_after_get_record(child) {
            assume(Assumption::SubformKeepsShownLine);
            let landed = probe.borrow().fields.to_vec();
            self.read_refilled_row(child, &rec, &landed)?;
        }
        // On the first line a part in the primary key reads as a part that opens. In another key it differs after a move of
        // the host, and on a view of one line also after an action that keeps it.
        let first_line_measured = rec.borrow().key != 0
            && self.declares(child, "onaftergetcurrrecord")
            && (host_moved || now == LineNow::Kept && rows.len() == 1);
        if at == 0 && !first_line_measured {
            return Ok(false);
        }
        let pinned = match host_moved {
            // The pins have a link by field() alone, and a part that shows the row it read last.
            true => {
                from_shown
                    && self.link_by_fields_only(host, control)
                    && self.shown_by_link_alone(child)
                    && Self::moved_back_to_last_line(child, rows.len(), at)
            }
            false => now == LineNow::Kept && rows.len() <= 3 && self.kept_line_reads_pinned(host, child),
        };
        if !pinned {
            assume(Assumption::SubformKeepsShownLine);
        }
        self.read_reloaded_part_rows_around(child, &rows, at, now == LineNow::Kept)?;
        Ok(true)
    }

    /// Whether a reload around the line `child` stands on would need a further load (`land_part_from_held_line`).
    pub(super) fn part_needs_a_further_load(&mut self, child: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(child);
        let above = self.rows_from(&rec, -1, load_size() + 2)?.len() - 1;
        let from_line = self.rows_from(&rec, 1, load_size() + 1)?.len();
        Ok(exceeds_a_load(above) || exceeds_a_load(from_line))
    }

    /// [`Self::shown_by_link_alone`] of a part without a SubPageView.
    pub(super) fn part_without_view(&self, child: &St) -> bool {
        self.sub_page_view(child).is_none() && self.shown_by_link_alone(child)
    }

    /// Whether the rows of part `child` are in the primary key ascending with no filter outside the link group. A SubPageView
    /// condition is in that group too; the link replaces one on its own field (corpus:"LT Y80 SV Tests"/Y80_SV_All_HostPrevious).
    fn shown_by_link_alone(&self, child: &St) -> bool {
        let rec = self.page_rec(child);
        let r = rec.borrow();
        r.key == 0 && r.ascending && r.adhoc.is_none() && r.filters.iter().all(|f| f.group == LINK_GROUP)
    }

    /// The reads of a line kept over an action that asked for `CurrPage.Update` of the host, with one part that has OnAfterGetRecord
    /// alone and a link by field() (corpus:"LT WF3 Host Update"/WF3_Doc_Line2_Action and the other seven `_Action` tests there).
    fn kept_line_reads_pinned(&self, host: &St, child: &St) -> bool {
        let h = host.borrow();
        let [(control, _)] = h.parts.as_slice() else {
            return false;
        };
        self.part_without_view(child)
            && h.hidden_parts.is_empty()
            && h.hidden_ask.host_asked_update(h.updates_asked)
            && self.link_by_fields_only(host, *control)
            && self.declares_only_after_get_record(child)
    }

    /// The host moved back (Previous or First) and the part landed on the last of at most three lines. The corpus pins the reads
    /// with OnAfterGetRecord alone (corpus:"LT PartReads Open"/LastPrevious_SixParts_ReadsPerPartAfterHostMove) and with
    /// OnAfterGetCurrRecord too (corpus:"LT Y80 SV Tests"/Y80_SV_All_HostPrevious), and the line shown
    /// (corpus:"LT PnG Part Rows"/PartReturnsToFirstRowWhenHostMoves `part-at-d1-again`).
    fn moved_back_to_last_line(child: &St, lines: usize, at: usize) -> bool {
        child.borrow().read_backwards == Some(ReadBackwards::AfterMove) && lines <= 3 && at + 1 == lines
    }
}
