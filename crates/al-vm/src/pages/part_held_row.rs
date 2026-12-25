//! The row a part holds while its host moves: what the part's next landing reads as xRec.
//!
//! One rule: a part on its untouched blank line holds the last row it stood on, over any number of host rows without part
//! rows; a part that never stood on a row holds none. OnNewRecord of a landing on a blank line, of New() after it and the insert
//! read that row (a blank record when there is none), OnAfterGetCurrRecord of a landing on a row reads it too (the new line
//! with only its link values when there is none). A GoToKey or GoToRecord reads the host rows from the first one: at each row
//! it passes that has part rows the part holds one of them, the last row at the first host row and the first row at a later one.
//!
//! Next: corpus:"LT QJ Part Propagation Tests"/QN_EmptyPart_HostNext_ThenNextAgain `log-move = S.AGCR(50000 r=5 x=3)`, from H3
//! without lines after H2's line 30000 r=3. GoToKey, GoToRecord, Previous, First and Last on a Card and a Document host: corpus PR 2803,
//! codeunit "TBL QXP Move Tests" (assumption `xrec-ext-triggers-part-caller`: a read of such an xRec flags the test).
//! The triggers a part runs at the rows such a walk passes belong to `walk_parts.rs`. Entry points: `note_held_row`
//! (`parts.rs` `sync_parts_with`), `hold_rows_passed` (`rows.rs` `page_go_to_key`).

use super::*;
use al_builtins::assumptions::Assumption;
use al_builtins::record_op::RecordOp;

const UNDER: Assumption = Assumption::XRecExtTriggersPartCaller;

/// The row a part on its blank line hands to its next landing.
#[derive(Clone, Debug)]
pub struct HeldRow {
    row: Vec<Value>,
    /// The page's xRec as the host's move left the blank line: a landing that reads the same values is no assumption.
    blank_line: Vec<Value>,
    /// The host moved with Next, which the merged corpus measures for a held row and for a landing on a blank line.
    pinned: bool,
}

impl Session {
    /// The host of `child` moves and `child` reads again: a part on its untouched blank line hands on the row it holds.
    pub(super) fn note_held_row(&mut self, child: &St) {
        let next = (self.host_move_running).is_some_and(|m| m.method == al_builtins::page_op::PageMethod::Next);
        let row = {
            let c = child.borrow();
            (c.open && Self::on_untouched_blank_line(&c))
                .then(|| c.empty_part_xrec.clone())
                .flatten()
        };
        let row = row.filter(|_| next || self.linked_list_part(child));
        child.borrow_mut().held_row = row.map(|row| HeldRow {
            row,
            blank_line: self.page_xrec_fields(child),
            pinned: next,
        });
    }

    fn on_untouched_blank_line(c: &PageState) -> bool {
        c.cursor == Cursor::NewLine && c.draft && !c.dirty && c.window.is_empty()
    }

    /// Before the refill of `child` looks for a row: xRec as OnAfterGetCurrRecord of a landing on a row reads it.
    pub(super) fn held_row_into_xrec(&mut self, child: &St) -> Result<(), Signal> {
        let Some(held) = child.borrow().held_row.clone() else {
            return Ok(());
        };
        let table = self.page_rec(child).borrow().table as usize;
        let mut row = self.initial_fields(table).into_vec();
        let none = Self::same_values(&held.row, &row);
        if !none {
            row = held.row;
        } else if self.linked_list_part(child) {
            for (pos, value) in self.filter_stamps(child)?.1 {
                row[pos] = value;
            }
        }
        let measured = held.pinned && !(none && self.linked_list_part(child));
        self.mark_held_xrec(child, !measured && !Self::same_values(&row, &held.blank_line));
        self.set_xrec_fields(child, row);
        Ok(())
    }

    /// The row `st` holds as it lands on a blank line: the one its host's move handed on, else xRec, the row it stood on.
    pub(super) fn held_row_on_blank_landing(&mut self, st: &St) -> Vec<Value> {
        let held = st.borrow().held_row.clone();
        let Some(held) = held else {
            return self.page_xrec_fields(st);
        };
        self.mark_held_xrec(st, !held.pinned && !Self::same_values(&held.row, &held.blank_line));
        held.row
    }

    /// After the refill of `child`: on a row, xRec is that row again and measured.
    pub(super) fn held_row_landed(&mut self, child: &St) {
        child.borrow_mut().held_row = None;
        if child.borrow().cursor == Cursor::Row {
            self.mark_held_xrec(child, false);
        }
    }

    /// Whether a read of the page's xRec flags the test under [`UNDER`].
    fn mark_held_xrec(&self, st: &St, on: bool) {
        if let Some(x) = self.page_xrec_record(st) {
            let mut x = x.borrow_mut();
            if on {
                x.buffer_assumption.get_or_insert(UNDER);
            } else if x.buffer_assumption == Some(UNDER) {
                x.buffer_assumption = None;
            }
        }
    }

    /// A GoToKey or GoToRecord of `host` passes the row in its Rec, whose lines the parts do not show: each linked list part of a
    /// Card or Document host holds a row of it from here on, when it has one. `first`: the first row of the host's view.
    pub(super) fn hold_rows_passed(&mut self, host: &St, first: bool) -> Result<(), Signal> {
        let parts = host.borrow().parts.clone();
        for (control, child) in parts {
            if !child.borrow().open || !self.linked_list_part(&child) {
                continue;
            }
            let engine = self.engine();
            let Some(link) = page_of(&engine, host).controls[control].part_link.as_ref() else {
                continue;
            };
            let (fresh, fields) = self.link_filters(host, control, &child, link)?;
            let probe = Rc::new(RefCell::new(self.page_rec(&child).borrow().clone()));
            {
                let mut p = probe.borrow_mut();
                p.filters
                    .retain(|f| !(f.group == super::parts::LINK_GROUP && fields.contains(&f.field)));
                p.filters.extend(fresh);
            }
            let end = if first { RecordOp::FindLast } else { RecordOp::FindFirst };
            self.ret_used = true;
            if !matches!(self.record_op(end, &probe, &mut [])?, Value::Boolean(true)) {
                continue;
            }
            let row = probe.borrow().fields.to_vec();
            let blank = Self::on_untouched_blank_line(&child.borrow());
            if blank {
                child.borrow_mut().empty_part_xrec = Some(row);
            } else if !Self::same_values(&self.page_xrec_fields(&child), &row) {
                self.set_xrec_fields(&child, row);
                self.mark_held_xrec(&child, true);
            }
        }
        Ok(())
    }
}
