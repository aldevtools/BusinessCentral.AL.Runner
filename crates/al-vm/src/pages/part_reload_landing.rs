//! The row a linked ListPart lands on when its host reads it again: a Find from the key the part holds, inside the new link
//! filters. `parts.rs` (`sync_part`) asks [`Session::part_held_line`] before it points the part at the host's row and
//! [`Session::land_part_from_held_line`] after.
//!
//! The host moved to another record (the link filters changed): `Find('=><')`, so the line itself, else the next, else the
//! previous one. The host stayed (an action, `CurrPage.Update`): the line itself, else the previous one, else the next,
//! `Find('=<>')`. A part on the blank line of an empty view holds the key of that blank line.
//! The part then reads the rows around the landed line (`refill.rs`, `read_reloaded_part_rows_around`).

use super::parts::LINK_GROUP;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

/// The fields of the line a part holds before a reload; Find reads the key fields among them.
pub(super) struct HeldLine(Vec<Value>);

impl Session {
    /// The key linked ListPart `child` holds: its row, or the blank line of its empty view. `None` for a part the rule is not
    /// measured for (its own OnFindRecord or OnNextRecord, a line being typed, a row its OnOpenPage left Rec on).
    pub(super) fn part_held_line(&mut self, host: &St, control: usize, child: &St) -> Result<Option<HeldLine>, Signal> {
        let engine = self.engine();
        let linked = page_of(&engine, host).controls[control]
            .part_link
            .as_ref()
            .is_some_and(|l| {
                l.provider.is_none()
                    && !l.entries.is_empty()
                    && (l.entries.iter()).all(|e| matches!(e, ir::LinkEntry::Field(..) | ir::LinkEntry::Filter(..)))
            });
        // Not measured: a temporary source, marks, the reads of a part in another key with OnAfterGetRecord alone, and a filter
        // of the part's own that names more than one value.
        let measured_view = self.has_source(child) && {
            let rec = self.page_rec(child);
            let r = rec.borrow();
            let c = child.borrow();
            !r.temporary
                && !r.marked_only
                && (r.key == 0 || !self.declares_only_after_get_record(child))
                && r.filters.iter().all(|f| {
                    // One value each: a `field()` or `const()` of the link or of a view (corpus PR 3086), not a `filter()` of a
                    // range or a list. The test's own filter may name any.
                    let one_value = match &f.expr {
                        al_builtins::filter::FilterExpr::Range(Some(a), Some(b)) => {
                            Self::same_values(std::slice::from_ref(a), std::slice::from_ref(b))
                        }
                        al_builtins::filter::FilterExpr::Eq(_) => true,
                        _ => false,
                    };
                    one_value || f.group != LINK_GROUP && c.test_filters.iter().any(|t| t.field == f.field)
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
        Ok(Some(HeldLine(self.page_rec(child).borrow().fields.to_vec())))
    }

    /// The reload is one the cells hold: the host moved to another record, or it stayed and runs an action.
    pub(super) fn part_landing_measured(&self, host: &St, host_moved: bool) -> bool {
        match host_moved {
            true => self.host_move_running.is_some(),
            false => host.borrow().running_action.is_some(),
        }
    }

    /// After an action the host reads its row twice; between the two reads a linked part reads
    /// - with OnAfterGetRecord and OnAfterGetCurrRecord, when the action deleted its shown line: the line it shows instead, twice,
    ///   then OnAfterGetCurrRecord (`RD1 r10 r10 c10 RD1 CD1`), and it holds that line from then on;
    /// - with OnAfterGetRecord alone, when it asked for its own `CurrPage.Update` on a later line: that line
    ///   (`RD1 r20 RD1 CD1`).
    pub(super) fn read_parts_between_host_reads(&mut self, host: &St) -> Result<(), Signal> {
        if !self.action_reads_later_part_rows(host) {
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
                    self.read_later_part_row(child, false)?;
                }
            } else if self.declares(child, "onaftergetrecord") && self.stored_row(&rec)?.is_none() {
                let probe = Rc::new(RefCell::new(rec.borrow().clone()));
                self.ret_used = true;
                let found = self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=<>".into())])?;
                if !matches!(found, Value::Boolean(true)) {
                    continue;
                }
                assume(Assumption::SubformKeepsShownLine);
                let before = self.xrec_before_move(child);
                let landed = probe.borrow().fields.to_vec();
                self.read_refilled_row(child, &rec, &landed)?;
                self.read_refilled_row(child, &rec, &landed)?;
                self.current_record_trigger(child, before)?;
            }
        }
        Ok(())
    }

    /// Lands `child`, which held `held` and has its new link filters, and reads the rows around the landed line.
    /// `false`: the part reads as a part that opens (it lands on the first line of a view, or the view is empty).
    pub(super) fn land_part_from_held_line(
        &mut self,
        child: &St,
        held: HeldLine,
        host_moved: bool,
    ) -> Result<bool, Signal> {
        let rec = self.page_rec(child);
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        probe.borrow_mut().fields = held.0.into();
        let gone = self.stored_row(&probe)?.is_none();
        let held_key = self.row_key(&probe)?;
        let which = if host_moved { "=><" } else { "=<>" };
        self.ret_used = true;
        let found = self.record_op(RecordOp::Find, &probe, &mut [Value::Text(which.into())])?;
        if !matches!(found, Value::Boolean(true)) {
            return Ok(false);
        }
        // A line the action changed so that it left the part's view is not measured.
        if !host_moved && !gone && !Self::same_key(&self.row_key(&probe)?, &held_key) {
            return Ok(false);
        }
        // With OnAfterGetRecord alone the line shown instead of a deleted one is read once more, before the walk
        // (corpus PR 3123 cells: `r10 r10 r30 r10`).
        if !host_moved && gone && self.declares_only_after_get_record(child) {
            assume(Assumption::SubformKeepsShownLine);
            let landed = probe.borrow().fields.to_vec();
            self.read_refilled_row(child, &rec, &landed)?;
        }
        // The landed line, then the lines above it from the nearest up.
        let mut rows = self.rows_from(&probe, -1, usize::MAX)?;
        let at = rows.len() - 1;
        rows.reverse();
        rows.extend(self.rows_from(&probe, 1, load_size() + 1)?.into_iter().skip(1));
        if at == 0 && (host_moved || !exceeds_a_load(rows.len())) {
            return Ok(false);
        }
        if !(host_moved && Self::moved_back_to_last_line(child, rows.len(), at)) {
            assume(Assumption::SubformKeepsShownLine);
        }
        self.read_reloaded_part_rows_around(child, &rows, at)?;
        Ok(true)
    }

    /// The host moved back (Previous or First) and the part landed on the last of at most three lines. The corpus pins the reads
    /// with OnAfterGetRecord alone (corpus:"LT PartReads Open"/LastPrevious_SixParts_ReadsPerPartAfterHostMove) and with
    /// OnAfterGetCurrRecord too (corpus:"LT Y80 SV Tests"/Y80_SV_All_HostPrevious), and the line shown
    /// (corpus:"LT PnG Part Rows"/PartReturnsToFirstRowWhenHostMoves `part-at-d1-again`).
    fn moved_back_to_last_line(child: &St, lines: usize, at: usize) -> bool {
        child.borrow().read_backwards == Some(ReadBackwards::AfterMove) && lines <= 3 && at + 1 == lines
    }
}
