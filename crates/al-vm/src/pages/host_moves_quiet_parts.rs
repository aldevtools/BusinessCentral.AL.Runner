//! TestPage `GoToKey()` and `Filter.SetFilter()` of a top-level List or Card host opened with OpenView, whose parts are the
//! measured kinds (al-runner issue 10448): a part without a SubPageLink keeps its row and runs nothing, a part linked by field
//! terms reads its rows for the host's new row as after a Next (the new row after the old one) or a Previous (before it), and a
//! GoToKey that stays on the row reads no part. Probe testpage/parts/FirstStayParts.al (open corpus pull request 2005)
//! FSP_List_GoToKeyFirst, FSP_Card_GoToKeyFirst (cells 10-11) and FSP_List_FilterFirst, FSP_Card_FilterFirst (cells 12-13),
//! through the assumption `host-move-unlinked-parts-keep`. Every other shape reads every part as main did. Entry points:
//! `quiet_parts_after_go_to_key` (from `test_page_op`) and `quiet_parts_after_set_filter` (from `filter.rs`).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;
use al_ir::PageType;

/// How the parts of a measured host read after its GoToKey or SetFilter.
#[derive(Clone, Copy, PartialEq, Debug)]
pub(super) enum QuietParts {
    /// No part reads: a GoToKey onto the row the host stands on (FSP_List_GoToKeyFirst `gotokey1 log` empty; on the Card host
    /// only the host reads, FSP_Card_GoToKeyFirst `gotokey1 log` `H.AGR1;H.AGCR1;`).
    None,
    /// Only the parts linked by field terms read, from their first row (`backward` false) or their last (`backward` true).
    Linked { backward: bool },
}

impl Session {
    /// After the host's GoToKey `name` from the row `before` (`waiting`: the parts whose refresh waited before it): in a measured
    /// shape the parts read as measured and this returns true; otherwise it reads nothing and returns false (main's way).
    pub(super) fn quiet_parts_after_host_call(
        &mut self,
        st: &St,
        name: PageMethod,
        before: Option<&super::first_last_stays::RowBefore>,
        waiting: &[(usize, St)],
    ) -> Result<bool, Signal> {
        let Some(before) = before else {
            return Ok(false);
        };
        if name != PageMethod::GoToKey || !waiting.is_empty() {
            return Ok(false);
        }
        match self.quiet_parts_after_go_to_key(st, &before.key)? {
            None => Ok(false),
            Some(QuietParts::None) => Ok(true),
            Some(QuietParts::Linked { backward }) => {
                self.during_host_move(HostMove::moved(name), |s| s.sync_parts_after_move(st, backward))?;
                Ok(true)
            }
        }
    }

    /// The host's key before a `Filter.SetFilter` that `quiet_parts_after_set_filter` may serve, or `None`.
    pub(super) fn quiet_parts_key_before_filter(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        let candidate = {
            let s = st.borrow();
            s.host.is_none() && !s.parts.is_empty() && s.open && s.cursor == Cursor::Row && !s.draft
        };
        if !candidate || !self.has_source(st) {
            return Ok(None);
        }
        Ok(Some(self.row_key(&self.page_rec(st))?))
    }

    /// The parts' reads after the host's GoToKey from the row `before` (its key) when the shape is measured, else `None` (main's
    /// way). The GoToKey is the host's first call, or follows one GoToKey and one First (FSP_*_GoToKeyFirst `gotokey2 log`).
    pub(super) fn quiet_parts_after_go_to_key(
        &mut self,
        st: &St,
        before: &[Value],
    ) -> Result<Option<QuietParts>, Signal> {
        let calls = Self::calls_before(st, PageMethod::GoToKey);
        let first_call = matches!(&calls, Some(c) if c.is_empty());
        let after_go_to_key_first = matches!(
            &calls,
            Some(c) if c[..] == [TestCall::Page(PageMethod::GoToKey), TestCall::Page(PageMethod::First)]
        );
        if !(first_call || after_go_to_key_first) || !self.quiet_parts_shape(st)? {
            return Ok(None);
        }
        let now = self.row_key(&self.page_rec(st))?;
        let answer = if Self::same_key(&now, before) {
            // FSP_List_GoToKeyFirst, FSP_Card_GoToKeyFirst `gotokey1 log`: the host's first call, from its first row.
            first_call.then_some(QuietParts::None)
        } else {
            // `gotokey2 log`: from row 1 to row 2, `L.AGR21;L.AGR22;L.AGR21;L.AGR21;L.AGCR21;`, the order of a Next.
            self.old_row_before_new(st, before)?
                .then_some(QuietParts::Linked { backward: false })
        };
        if answer.is_some() {
            assume(Assumption::HostMoveUnlinkedPartsKeep);
        }
        Ok(answer)
    }

    /// The parts' reads after the host's `Filter.SetFilter` from the row `before` when the shape is measured, else `None`. The
    /// SetFilter is the host's first call (FSP_*_FilterFirst `filter log`: to row 2, which leaves row 1 out of the view, the order
    /// of a Next), or follows one SetFilter and one First (`clear log`: back to row 1 before row 2, the order of a Previous).
    pub(super) fn quiet_parts_after_set_filter(
        &mut self,
        st: &St,
        before: &[Value],
    ) -> Result<Option<QuietParts>, Signal> {
        let set_filter = TestCall::Other(PageMethod::SetFilter);
        let answer = match Self::calls_before(st, PageMethod::SetFilter) {
            Some(c) if c.is_empty() => !self.view_holds(st, before)?,
            Some(c) if c[..] == [set_filter, TestCall::Page(PageMethod::First)] => {
                !self.old_row_before_new(st, before)? && self.view_holds(st, before)?
            }
            _ => return Ok(None),
        };
        if !answer || !self.quiet_parts_shape(st)? {
            return Ok(None);
        }
        let backward = self.view_holds(st, before)?;
        assume(Assumption::HostMoveUnlinkedPartsKeep);
        Ok(Some(QuietParts::Linked { backward }))
    }

    /// The test's calls on `st` before the running one, reads left out, when the running one is `running` (a SetFilter is noted
    /// as another method of the filter, `TestCall::Other`); `None` when they were too many to keep.
    fn calls_before(st: &St, running: PageMethod) -> Option<Vec<TestCall>> {
        let mut calls = super::pinned_shape::test_calls_but_reads(&st.borrow())?;
        // `Host.Filter` is noted as a call of its own before the SetFilter on it.
        calls.retain(|c| !matches!(c, TestCall::Page(PageMethod::OpenView | PageMethod::Filter)));
        match calls.pop()? {
            TestCall::Page(m) | TestCall::Other(m) if m == running => Some(calls),
            _ => None,
        }
    }

    /// The host `st` and its parts are the cells' (FirstStayPartsPages.al "TP FSP List Host" and "TP FSP Card Host"): a List or
    /// Card host the test opened with OpenView, that it did not make read-only, with only open parts that are a CardPart without a
    /// SourceTable or link, or a ListPart with a SourceTable, without a link or linked by field terms only, and that find no rows
    /// of their own and were not called by the test.
    fn quiet_parts_shape(&mut self, st: &St) -> Result<bool, Signal> {
        {
            let s = st.borrow();
            if !s.test_open_view()
                || s.lookup
                || s.mode_switched_since_open
                || s.editable_off
                || s.editable_set_later.is_some()
                || !s.hidden_parts.is_empty()
                || s.parts.is_empty()
            {
                return Ok(false);
            }
        }
        if !self.parts_waiting_refresh(st).is_empty() {
            return Ok(false);
        }
        let object = st.borrow().object as usize;
        if !matches!(
            self.engine.object_facts[object].page_type,
            Some(PageType::List | PageType::Card)
        ) {
            return Ok(false);
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        let parts = st.borrow().parts.clone();
        for (i, child) in parts {
            let link = page.controls[i]
                .part_link
                .as_ref()
                .filter(|l| !l.entries.is_empty() || l.provider.is_some() || l.view.is_some());
            let part_type = engine.object_facts[child.borrow().object as usize].page_type_lower();
            let has_source = self.has_source(&child);
            let measured_kind = match (part_type, link) {
                ("cardpart", None) => !has_source,
                ("listpart", None) => has_source,
                ("listpart", Some(l)) => {
                    has_source
                        && l.provider.is_none()
                        && l.view.is_none()
                        && l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..)))
                }
                _ => false,
            };
            let untouched = {
                let c = child.borrow();
                c.open
                    && !c.dirty
                    && c.parts.is_empty()
                    && c.test_calls.iter().all(|t| *t == TestCall::Read)
                    && c.part_kept_view.kept().is_none()
            };
            if !measured_kind
                || !untouched
                || self.declares(&child, "onfindrecord")
                || self.declares(&child, "onnextrecord")
            {
                return Ok(false);
            }
        }
        Ok(true)
    }

    /// The stored row `key` passes the filters of the view `st` shows now.
    fn view_holds(&mut self, st: &St, key: &[Value]) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        probe.borrow_mut().filters.clear();
        let mut pk = key.to_vec();
        self.ret_used = true;
        if !matches!(self.record_op(RecordOp::Get, &probe, &mut pk)?, Value::Boolean(true)) {
            return Ok(false);
        }
        let row = probe.borrow().fields.to_vec();
        let filters = rec.borrow().filters.clone();
        al_builtins::filter::row_passes(&row, &filters)
    }

    /// The row `old` comes before the row `st` stands on now, in a view sorted by the primary key, ascending, with no ad hoc
    /// sort (as the cells' hosts are).
    fn old_row_before_new(&mut self, st: &St, old: &[Value]) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let primary_ascending = {
            let r = rec.borrow();
            r.key == 0 && r.ascending && r.adhoc.is_none() && r.field_descending == 0
        };
        let now = self.row_key(&rec)?;
        Ok(primary_ascending && al_builtins::filter::key_cmp(old, &now) == std::cmp::Ordering::Less)
    }
}
