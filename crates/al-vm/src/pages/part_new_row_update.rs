//! `CurrPage.Update` of a control's OnValidate on a part that stood on its NEW row when the SetValue began: which row the part
//! shows after it, and when the host reads its row again. Entry: [`Session::new_part_row_update`], asked by
//! `host_after_part_update` (parts.rs). Pins: corpus:"LT QJ Part Propagation Tests" QL_*_NewPartRow_* and QN_*_NewPartRow_*; the
//! other shapes: assumption `new-part-row-update` (open corpus pull request 2710, `NPR Tests`, 81 cells).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_ir::PageType;

/// What the refresh of a part's new row is decided by.
pub(super) struct NewRowUpdate {
    /// The blank line as it was set up (xRec) when the SetValue began.
    pub new_line: Vec<Value>,
    /// The typed row is stored now (`CurrPage.Update(true)` inserted it).
    pub stored: bool,
    /// UpdatePropagation = Both.
    pub both: bool,
    /// The host's stored row is no longer the row the host read.
    pub host_changed: bool,
}

impl Session {
    /// The host reads its row before the part with Both, and after it without Both when its stored row changed. The part stays on a
    /// row the update stored, keeps a typed row that is not stored with Both (it reads nothing), and drops it without Both: it reads
    /// its rows from the first and comes back to a blank line. The host page type (Card, Document, ListPlus) changes nothing.
    /// `None`: not a shape of this rule, the caller goes on.
    pub(super) fn new_part_row_update(&mut self, st: &St, host: &St, u: NewRowUpdate) -> Result<Option<bool>, Signal> {
        let page_type = self.engine.object_facts[host.borrow().object as usize].page_type.clone();
        let host_ok = matches!(page_type, Some(PageType::Card | PageType::Document | PageType::ListPlus)) && !self.is_list(host);
        if u.both && !u.stored {
            if !host_ok && !u.host_changed {
                return Ok(None);
            }
            if page_type == Some(PageType::Card) && !u.host_changed {
                assume(Assumption::NewPartRowUpdate);
            }
            st.borrow_mut().refresh.cancel();
            self.host_reads_alone(host)?;
            return Ok(Some(true));
        }
        let rec = self.page_rec(st);
        let rows = self.view_rows(&rec, load_size() + 1)?;
        let part_ok = self.is_list(st)
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord")
            && rows.len() <= load_size();
        let at = if u.stored {
            let table = self.table(&rec)?;
            let held = self.row_key(&rec)?;
            rows.iter().position(|r| Self::same_key(&table.primary_key(r), &held))
        } else {
            Some(0)
        };
        let Some(at) = at.filter(|_| host_ok && part_ok) else {
            if u.stored {
                return Ok(None);
            }
            return unsupported(
                "a part's CurrPage.Update on a new part row, UpdatePropagation not Both, other than a list part without OnFindRecord on a Card, Document or ListPlus host (not pinned)",
            );
        };
        let object = st.borrow().object as usize;
        let observes_new = self.declares(st, "onnewrecord") || self.engine().events.is_subscribed(object, "onnewrecordevent");
        // What the pinned corpus answers, and what the walk of a stored first row answered before (one row, no host read).
        let pinned = if u.stored {
            at == 0 && rows.len() == 1 && (u.both || !u.host_changed)
        } else {
            rows.len() == 1
                && !observes_new
                && (page_type == Some(PageType::Document) || page_type == Some(PageType::Card) && !u.host_changed)
        };
        if !pinned {
            assume(Assumption::NewPartRowUpdate);
        }
        st.borrow_mut().refresh.cancel();
        if u.both {
            self.host_reads_alone(host)?;
        }
        if rows.is_empty() {
            for _ in 0..3 {
                self.land_on_new_line(st)?;
            }
        } else {
            {
                let mut p = st.borrow_mut();
                (p.draft, p.dirty, p.cursor) = (false, false, Cursor::Row);
                p.agr_xrec = Some(u.new_line);
            }
            if !u.stored {
                self.read_refilled_row(st, &rec, &rows[0])?;
            }
            self.read_part_rows_around(st, &rows, at)?;
            if !u.stored {
                // OnNewRecord sees the last row of the view as xRec, as after `New()`.
                self.set_xrec_fields(st, rows[rows.len() - 1].clone());
                self.land_on_new_line(st)?;
            }
        }
        if !u.both && u.host_changed {
            self.host_reads_alone(host)?;
        }
        Ok(Some(true))
    }

    /// The host reads its row again without its parts, its triggers seeing the row read before as xRec.
    fn host_reads_alone(&mut self, host: &St) -> Result<(), Signal> {
        host.borrow_mut().refresh.ask_host_reread(true);
        let r = self.run_refresh(host);
        host.borrow_mut().refresh.host_reread_done();
        r?;
        self.set_xrec(host);
        Ok(())
    }
}
