//! The row a linked ListPart lands on when its host reads it again: a Find from the key the part holds, inside the new link
//! filters. `parts.rs` (`sync_part`) asks [`Session::part_held_line`] before it points the part at the host's row and
//! [`Session::land_part_from_held_line`] after.
//!
//! The host moved to another record (the link filters changed): `Find('=><')`, so the line itself, else the next, else the
//! previous one. The host stayed (an action, `CurrPage.Update`): the line itself, else the previous one, else the next,
//! `Find('=<>')`. A part on the blank line of an empty view holds the key of that blank line.
//! The part then reads the rows around the landed line (`refill.rs`, `read_reloaded_part_rows_around`).

use super::*;
use al_builtins::record_op::RecordOp;

/// The fields of the line a part holds before a reload; Find reads the key fields among them.
pub(super) struct HeldLine(Vec<Value>);

impl Session {
    /// The key linked ListPart `child` holds: its row, or the blank line of its empty view. `None` for a part the rule is not
    /// measured for (its own OnFindRecord or OnNextRecord, a line being typed, a row its OnOpenPage left Rec on).
    pub(super) fn part_held_line(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
    ) -> Result<Option<HeldLine>, Signal> {
        let engine = self.engine();
        let linked = page_of(&engine, host).controls[control]
            .part_link
            .as_ref()
            .is_some_and(|l| !l.entries.is_empty());
        let stands = {
            let c = child.borrow();
            (c.cursor == Cursor::Row && !c.draft && !c.dirty) || Self::on_untouched_blank_line(&c)
        };
        if !linked
            || !stands
            || !self.has_source(child)
            || !self.is_list(child)
            || self.declares(child, "onfindrecord")
            || self.declares(child, "onnextrecord")
            || self.moved_rec_part_kept(child)?
        {
            return Ok(None);
        }
        Ok(Some(HeldLine(self.page_rec(child).borrow().fields.to_vec())))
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
        let which = if host_moved { "=><" } else { "=<>" };
        self.ret_used = true;
        let found = self.record_op(RecordOp::Find, &probe, &mut [Value::Text(which.into())])?;
        if !matches!(found, Value::Boolean(true)) {
            return Ok(false);
        }
        // The landed line, then the lines above it from the nearest up.
        let mut rows = self.rows_from(&probe, -1, usize::MAX)?;
        let at = rows.len() - 1;
        rows.reverse();
        rows.extend(self.rows_from(&probe, 1, load_size() + 1)?.into_iter().skip(1));
        if at == 0 && (host_moved || !exceeds_a_load(rows.len())) {
            return Ok(false);
        }
        self.read_reloaded_part_rows_around(child, &rows, at)?;
        Ok(true)
    }
}
