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
//!
//! On a page with a part that is no list, a write into such a part, and a move, write or action on any part, end the rules of a
//! Create action for the page (`leave_create`): no cell that the runner serves measures them there (al-runner issue 13035).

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

/// The calls on a part that read it and neither move, write nor act on it.
fn part_read(m: PageMethod) -> bool {
    Session::field_read(m)
        || matches!(
            m,
            PageMethod::AssertEquals
                | PageMethod::Visible
                | PageMethod::Editable
                | PageMethod::Enabled
                | PageMethod::Caption
        )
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
        if self.part_table_has_rows(&host, control, child, false)? {
            let mut s = host.borrow_mut();
            s.blank_key_rows = BlankKeyRows::Unreached;
            s.blank_rows_noted = true;
            drop(s);
            if self.is_list_page(&host) {
                self.note_create_step_refusal(super::create_refused_step::LIST_HOST_PART_ROWS);
            }
        }
        Ok(())
    }

    /// An action after the test typed the value the stored row already holds. BC runs no OnAfterGetCurrRecord before the
    /// action's trigger, the runner would (al-runner issue 12785), so a host that had rows of the blank key refuses.
    pub(super) fn refuse_blank_key_host_retyped(&self, st: &St) -> Result<(), Signal> {
        if st.borrow().blank_rows_noted {
            return blank_part_host_refusal(PageMethod::Invoke);
        }
        Ok(())
    }

    /// The new row of `st` started. BC runs the OnAfterGetCurrRecord of a part less often than the runner where the part shows
    /// no row for the values the host holds while its table has rows of the blank key
    /// (corpus-pr3246:"RPM Create Empty Part"/Open_Only: four times, the runner six). Such a host is then no page of a Create
    /// action for any rule of this area: each call answers as on any other new host, which links the blank value.
    pub(super) fn leave_create_over_empty_part(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().create_action_filters.is_none() {
            return Ok(());
        }
        let parts = st.borrow().parts.clone();
        for (control, part) in parts {
            if self.has_source(&part)
                && self.all_link_values(st, control, true).unwrap_or(false)
                && self.runs_after_get_curr_record(&part)
                && self.part_table_has_rows(st, control, &part, false)?
                && !self.part_table_has_rows(st, control, &part, true)?
            {
                st.borrow_mut().create_action_filters = None;
                return Ok(());
            }
        }
        Ok(())
    }

    /// The test writes into a part of `host` that is no list, and every step before it has an answer on any other new host
    /// (`refuse_after_create_step`). BC's answer is measured (corpus-pr3246:"RPM Create Part Card Write") and not served
    /// (al-runner issue 13035): from this write on the host is no page of a Create action for any rule of this area, as in
    /// `leave_create_over_empty_part`.
    pub(super) fn leave_create_at_card_part_write(&mut self, host: &St) -> Result<(), Signal> {
        self.leave_create(host, false)
    }

    /// The test uses a part of `host`, unsaved or, for a write, stored: any call but a read (`part_read`). Every measured cell
    /// of such a call is on a page whose parts are all lists (corpus-pr3192:"RPM Create Part Other Calls",
    /// corpus-pr3214:"RPM Create Part Typed Later"). On a page that also has another part the host is from this call on no page
    /// of a Create action, so a CardPart write that follows finds the rows, the line and the host any other new host has. Not
    /// after a step such a host refuses: the page keeps its rules, and the CardPart write refuses. `stores`: the call stores
    /// the host itself, which links the parts again.
    pub(super) fn leave_create_at_part_use(
        &mut self,
        host: &St,
        m: PageMethod,
        writes: bool,
        stores: bool,
    ) -> Result<bool, Signal> {
        let parts = host.borrow().parts.clone();
        if !writes && part_read(m)
            || self.pages.create_step_refusal.is_some()
            || parts.iter().all(|(_, part)| self.is_list(part))
        {
            return Ok(false);
        }
        self.leave_create(host, !stores)?;
        Ok(true)
    }

    /// `host` is no page of a Create action any more. While it is not stored, and nothing was typed or `typed_too`, every part
    /// that links the values the row started with goes back to the blank link. A part linked through another part keeps what it
    /// shows when the host is stored, so a page with such a part links again after the test typed too.
    fn leave_create(&mut self, host: &St, typed_too: bool) -> Result<(), Signal> {
        let (rows, unsaved, untouched, parts) = {
            let h = host.borrow();
            let unsaved = super::new_row_links::unsaved_host(&h);
            (h.blank_key_rows, unsaved, unsaved && !h.dirty, h.parts.clone())
        };
        let typed_too = typed_too || parts.iter().any(|(c, _)| self.part_provider(host, *c).is_some());
        let relink = untouched || unsaved && typed_too;
        // A part linked through another part follows it, so it comes after those.
        let (mut linked, mut provided) = (Vec::new(), Vec::new());
        for (control, part) in parts {
            let provider = self.part_provider(host, control);
            if relink && self.links_started_values(host, provider.unwrap_or(control)) {
                if provider.is_some() { &mut provided } else { &mut linked }.push((control, part));
            }
        }
        host.borrow_mut().create_action_filters = None;
        for (control, part) in linked.iter().chain(&provided) {
            self.sync_part(host, *control, part)?;
        }
        if untouched && rows == BlankKeyRows::Reached {
            host.borrow_mut().new_host_part_rows = false;
        }
        Ok(())
    }

    fn runs_after_get_curr_record(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.declares_or_ext_declares(st, "onaftergetcurrrecord")
            || self.engine().events.is_subscribed(object, "onaftergetcurrrecordevent")
    }

    /// Whether the table of `child` holds rows for the link of part `control` with the values the new row of `host` holds
    /// (`started`), or with the blank ones. A link that also has a `const`, `filter` or `field(filter())` entry answers false
    /// for the values the row holds, which keeps the answer of any other new host. BC answers otherwise there
    /// (corpus-pr3246:"RPM Create Part Blank Rows"/Const_Rows, Const_NoRows), which the runner does not serve (issue 13008).
    fn part_table_has_rows(&mut self, host: &St, control: usize, child: &St, started: bool) -> Result<bool, Signal> {
        let engine = self.engine();
        let Some(link) = page_of(&engine, host).controls[control].part_link.as_ref() else {
            return Ok(false);
        };
        let rec = self.page_rec(child);
        let mut probe = rec.borrow().working_copy();
        let table = self.table(&rec)?;
        for entry in &link.entries {
            let ir::LinkEntry::Field(field, host_field) = entry else {
                if started {
                    return Ok(false);
                }
                continue;
            };
            let ty = &table.fields[*field].ty;
            let value = match started.then(|| self.started_value(host, child, *host_field)).flatten() {
                Some(value) => crate::ops::convert(value, ty)?,
                None => Value::default_for(ty),
            };
            let filter = Self::link_filter(*field, FilterExpr::Range(Some(value.clone()), Some(value)));
            probe.filters.retain(|f| f.group != filter.group || f.field != *field);
            probe.filters.push(filter);
        }
        let empty = self.record_op(RecordOp::IsEmpty, &Rc::new(RefCell::new(probe)), &mut [])?;
        Ok(matches!(empty, Value::Boolean(false)))
    }

    /// The test calls `m` on a part of `host`; `stores`: the part is one whose calls store the new host.
    pub(super) fn note_blank_key_part_call(&self, host: &St, m: PageMethod, writes: bool, stores: bool) {
        let first_read = !writes
            && (Self::field_read(m) || matches!(m, PageMethod::First | PageMethod::Visible | PageMethod::Editable));
        if first_read && host.borrow().blank_key_rows == BlankKeyRows::Unreached && !self.is_list_page(host) {
            let mut s = host.borrow_mut();
            s.blank_rows_noted = false;
            s.blank_key_rows = if stores {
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

    /// The test moves `st`. BC answers No and stays on the new row for GoToKey and GoToRecord on a List, which refuse, and for
    /// Last on a Document or Card (corpus-pr3246:"RPM Create Part Blank Rows"/Card_Rows_LastAndValues), which answers so:
    /// true, and the caller does not move. Measured on the untouched row, with no part read and no action before, on a page
    /// without OnFindRecord and OnNextRecord. After a SetValue, which such a host refused before these rules, no move is
    /// measured: it refuses. Every other state moves as any other new host.
    pub(super) fn blank_key_host_move(&self, st: &St, m: PageMethod) -> Result<bool, Signal> {
        let on_new_row = super::new_row_links::unsaved_host(&st.borrow());
        let rows = st.borrow().blank_key_rows;
        if rows == BlankKeyRows::None || !on_new_row {
            return Ok(false);
        }
        let typed = rows != BlankKeyRows::Reached && !st.borrow().set_controls.is_empty();
        let is_list = self.is_list_page(st);
        if typed || is_list && matches!(m, PageMethod::GoToKey | PageMethod::GoToRecord) {
            return blank_part_host_refusal(m).map(|()| false);
        }
        Ok(!is_list
            && m == PageMethod::Last
            && rows == BlankKeyRows::Unreached
            && !st.borrow().dirty
            && !self.declares_or_ext_declares(st, "onfindrecord")
            && !self.declares_or_ext_declares(st, "onnextrecord"))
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
