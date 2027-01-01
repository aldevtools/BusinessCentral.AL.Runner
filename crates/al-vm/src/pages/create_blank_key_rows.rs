//! The refusals left on a page a measured Create action opened, while the table of one of its parts holds rows of the blank key.
//!
//! Three things BC does on such a page are not modeled; each ends in a wrong trace or a wrong stored row, so the call refuses:
//! - a List stores its new row not when the SetValue leaves the started field but at the next write, action or Close
//!   (corpus-pr3214:"RPM Create Part Typed Later"/Y_L_HM has the row stored before the typed value), and a host action on it
//!   starts the row again;
//! - a Document does the same after a host action ran on the untouched new row;
//! - a host action after a linked field left the filters of the Create action: BC writes the filter value back after it
//!   (corpus-pr3214:"RPM Create Part Typed Later"/Y_F_HSHA: the row is stored with H2 and ends with H1).
//!
//! Without rows of the blank key, and after a call that stored the host on the way every new host is stored, the page keeps
//! the answer any other page gives (al-runner issue 12845).

use al_builtins::filter::FilterExpr;
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;
use al_builtins::value::Value;
use al_ir as ir;

use super::trapped_card_blank_part::blank_part_host_refusal;
use super::*;

/// How far the calls of the test came on a Create page whose part table holds rows of the blank key.
#[derive(Clone, Copy, PartialEq, Eq, Default, Debug)]
pub enum BlankKeyRows {
    /// No such rows, no such page, or the host was stored on the way every new host is stored.
    #[default]
    None,
    /// The rows exist and no call read a part yet. A List stays here.
    Unreached,
    /// A FactBox was read first, which stores nothing.
    Reached,
    /// A host action ran on the untouched new row.
    ActedOn,
}

impl Session {
    /// Part `child` opens or reads again: notes on its Create host whether its table holds rows of the blank key.
    pub(super) fn note_blank_key_rows(&mut self, child: &St) -> Result<(), Signal> {
        let host = child.borrow().host.as_ref().and_then(|(h, c)| Some((h.upgrade()?, *c)));
        let Some((host, control)) = host else { return Ok(()) };
        if host.borrow().blank_key_rows != BlankKeyRows::None
            || !super::new_row_links::unsaved_host(&host.borrow())
            || !self.all_link_values(&host, control, true).unwrap_or(false)
        {
            return Ok(());
        }
        let engine = self.engine();
        let Some(link) = page_of(&engine, &host).controls[control].part_link.as_ref() else {
            return Ok(());
        };
        let rec = self.page_rec(child);
        let mut probe = rec.borrow().working_copy();
        let table = self.table(&rec)?;
        for entry in &link.entries {
            if let ir::LinkEntry::Field(field, _) = entry {
                let blank = Value::default_for(&table.fields[*field].ty);
                let filter = Self::link_filter(*field, FilterExpr::Range(Some(blank.clone()), Some(blank)));
                probe.filters.retain(|f| f.group != filter.group || f.field != *field);
                probe.filters.push(filter);
            }
        }
        let empty = self.record_op(RecordOp::IsEmpty, &Rc::new(RefCell::new(probe)), &mut [])?;
        if matches!(empty, Value::Boolean(false)) {
            host.borrow_mut().blank_key_rows = BlankKeyRows::Unreached;
        }
        Ok(())
    }

    /// The test calls `m` on a part of `host`; `stores`: the part is one whose calls store the new host.
    pub(super) fn note_blank_key_part_call(&self, host: &St, m: PageMethod, writes: bool, stores: bool) {
        let first_read = !writes
            && (Self::field_read(m) || matches!(m, PageMethod::First | PageMethod::Visible | PageMethod::Editable));
        if first_read && host.borrow().blank_key_rows == BlankKeyRows::Unreached && !self.is_list_page(host) {
            host.borrow_mut().blank_key_rows = if stores {
                BlankKeyRows::None
            } else {
                BlankKeyRows::Reached
            };
        }
    }

    /// The new row of `st` is about to be stored because the focus left the started field (`activate`).
    pub(super) fn blank_key_host_activated(&self, st: &St, setting_value: bool) -> Result<(), Signal> {
        let rows = st.borrow().blank_key_rows;
        if rows == BlankKeyRows::ActedOn || rows != BlankKeyRows::None && self.is_list_page(st) {
            return blank_part_host_refusal(if setting_value {
                PageMethod::SetValue
            } else {
                PageMethod::Activate
            });
        }
        if rows == BlankKeyRows::Reached || !setting_value {
            st.borrow_mut().blank_key_rows = BlankKeyRows::None;
        }
        Ok(())
    }

    /// The test invokes an action of `st` itself.
    pub(super) fn blank_key_host_action(&self, st: &St) -> Result<(), Signal> {
        if st.borrow().blank_key_rows == BlankKeyRows::None {
            return Ok(());
        }
        let untouched = super::new_row_links::unsaved_host(&st.borrow()) && !st.borrow().dirty;
        let list_edit = self.is_list_page(st) && (untouched || st.borrow().dirty);
        if list_edit || self.left_create_filters(st)? {
            return blank_part_host_refusal(PageMethod::Invoke);
        }
        if untouched && st.borrow().blank_key_rows == BlankKeyRows::Unreached {
            st.borrow_mut().blank_key_rows = BlankKeyRows::ActedOn;
        }
        Ok(())
    }

    /// Whether the row `st` shows lies outside the filters its Create action gave it.
    pub(super) fn left_create_filters(&self, st: &St) -> Result<bool, Signal> {
        let Some(filters) = st.borrow().create_action_filters.clone() else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let rec = rec.borrow();
        Ok(!al_builtins::filter::all_match(&filters, &rec.fields)?)
    }
}
