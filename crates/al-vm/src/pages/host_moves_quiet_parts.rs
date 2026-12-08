//! TestPage `GoToKey()` and `Filter.SetFilter()` of a top-level List or Card host opened with OpenView, whose parts are the
//! measured kinds (al-runner issue 10448): a part without a SubPageLink keeps its row and runs nothing, a part linked by field
//! terms reads its rows for the host's new row as after a Next (the new row after the old one) or a Previous (before it), and a
//! GoToKey that stays on the row reads no part. Probe testpage/parts/FirstStayParts.al (open corpus pull request 2005)
//! FSP_List_GoToKeyFirst, FSP_Card_GoToKeyFirst (cells 10-11) and FSP_List_FilterFirst, FSP_Card_FilterFirst (cells 12-13),
//! through the assumption `host-move-unlinked-parts-keep`. A part's own GoToKey or GoToRecord onto its second and last row reads
//! that row as its Last does (FSP_*_PartGoToKeyFirst, FSP_*_PartGoToRecFirst, cells 84, 85, 89, 90). Every other shape reads
//! every part as main did. The part kinds are one predicate, `measured_part_controls`, which `open_new_parts.rs` shares. Entry points: `quiet_parts` (from `test_page_op`), `const_link_part_keeps` (from `parts.rs`, a host's Next, First or Last), `quiet_parts_key_before_filter`
//! and `quiet_parts_after_set_filter` (from `filter.rs`), `part_go_to_key_held` (from `rows.rs`).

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
    /// After the host's GoToKey from the row `before` (`waiting`: the parts whose refresh waited before it): in a measured shape
    /// the parts read as measured and this returns true; otherwise it reads nothing and returns false (main's way).
    pub(super) fn quiet_parts(
        &mut self,
        st: &St,
        before: Option<&super::first_last_stays::RowBefore>,
        waiting: &[(usize, St)],
    ) -> Result<bool, Signal> {
        let Some(before) = before else {
            return Ok(false);
        };
        if !waiting.is_empty() {
            return Ok(false);
        }
        let name = PageMethod::GoToKey;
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

    /// A GoToKey or GoToRecord (`want`) of part `st` of a measured host (`quiet_parts_shape`) from the first of its two rows onto
    /// the second: it reads that row as its Last does, OnAfterGetRecord twice and OnAfterGetCurrRecord there (FSP_List_PartGoToKeyFirst,
    /// FSP_List_PartGoToRecFirst, FSP_Card_PartGoToKeyFirst, FSP_Card_PartGoToRecFirst `move log` `L.AGR12;L.AGR12;L.AGCR12;
    /// U.AGR2;U.AGR2;U.AGCR2;`, as FSP_List_PartLastFirst), and answers Yes. `None` for any other shape (main's scan).
    pub(super) fn part_go_to_key_held(&mut self, st: &St, want: &[Value]) -> Result<Option<bool>, Signal> {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(None);
        };
        let part_shape = {
            let s = st.borrow();
            s.cursor == Cursor::Row && !s.draft && !s.stale && s.window_from_start && s.window.len() == 2
        };
        if !part_shape
            || host.borrow().host.is_some()
            || !self.declares(st, "onaftergetrecord")
            || !self.declares(st, "onaftergetcurrrecord")
            || !self.is_list(st)
        {
            return Ok(None);
        }
        let now = self.row_key(&self.page_rec(st))?;
        let (on_first, second_wanted) = {
            let s = st.borrow();
            (
                Self::same_key(&s.window[0].key, &now),
                Self::same_key(&s.window[1].key, want),
            )
        };
        // Each cell moves the test's first part call on it; a part the test called before is not measured.
        let first_call = matches!(
            super::pinned_shape::test_calls_but_reads(&st.borrow()).as_deref(),
            Some([TestCall::Page(PageMethod::GoToKey | PageMethod::GoToRecord)])
        );
        if !on_first || !second_wanted || !first_call || !self.quiet_parts_shape_but(&host, st)? {
            return Ok(None);
        }
        self.read_client_row(st, 1)?;
        st.borrow_mut().cursor = Cursor::Row;
        assume(Assumption::HostMoveUnlinkedPartsKeep);
        Ok(Some(true))
    }

    /// Part `child` at control `i` of top-level `st` is a ListPart linked by `const` terms only (no Provider, no SubPageView), and
    /// the host is a List or Card page the test opened with OpenView, moving with the test's Next, First or Last: the part reads
    /// nothing and keeps its rows (FSP_ListWide_LastStays `last log`, FSP_CardWide_NextFirst `next log`, `first log`: no `C.`
    /// entry, cells 28-29). Any other such move keeps main's refusal.
    pub(super) fn const_link_part_keeps(&mut self, st: &St, i: usize, child: &St) -> bool {
        let engine = self.engine();
        let only_consts = page_of(&engine, st).controls[i].part_link.as_ref().is_some_and(|l| {
            l.provider.is_none()
                && l.view.is_none()
                && !l.entries.is_empty()
                && (0..l.entries.len()).all(|k| l.consts.contains(&k))
        });
        let object = st.borrow().object as usize;
        let host = {
            let s = st.borrow();
            s.test_open_view() && !s.lookup && !s.mode_switched_since_open
        } && matches!(
            self.engine.object_facts[object].page_type,
            Some(PageType::List | PageType::Card)
        );
        let call = super::pinned_shape::test_calls_but_reads(&st.borrow()).and_then(|c| c.last().copied());
        let measured = only_consts
            && host
            && engine.object_facts[child.borrow().object as usize].page_type_lower() == "listpart"
            && matches!(
                call,
                Some(TestCall::Page(PageMethod::Next | PageMethod::First | PageMethod::Last))
            );
        if measured {
            assume(Assumption::HostMoveUnlinkedPartsKeep);
        }
        measured
    }

    /// The move of top-level `host` reads part `child` as the cells measure it (FSP_ListWide_LastStays, FSP_CardWide_NextFirst):
    /// a List or Card host the test opened with OpenView, moving with its Next, First or Last, and a ListPart linked by field
    /// terms only (no Provider, no SubPageView).
    pub(super) fn measured_move_host(&self, host: &St, child: &St) -> bool {
        let object = host.borrow().object as usize;
        let open = {
            let h = host.borrow();
            h.host.is_none() && h.test_open_view() && !h.lookup && !h.mode_switched_since_open
        };
        let call = super::pinned_shape::test_calls_but_reads(&host.borrow()).and_then(|c| c.last().copied());
        let engine = self.engine();
        let linked = child.borrow().host.as_ref().is_some_and(|(_, i)| {
            page_of(&engine, host).controls[*i].part_link.as_ref().is_some_and(|l| {
                l.provider.is_none()
                    && l.view.is_none()
                    && !l.entries.is_empty()
                    && l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..)))
            })
        });
        open && linked
            && matches!(
                self.engine.object_facts[object].page_type,
                Some(PageType::List | PageType::Card)
            )
            && engine.object_facts[child.borrow().object as usize].page_type_lower() == "listpart"
            && matches!(
                call,
                Some(TestCall::Page(PageMethod::Next | PageMethod::First | PageMethod::Last))
            )
    }

    /// A Worksheet over a stored table that the test opened with OpenView, top-level, with the measured part controls
    /// (`measured_part_controls`), offers its new line as one opened with OpenEdit does: its Last from the first row passes
    /// through it (FSP_Wks_LastStays `last log` `H.AGCR0;H.AGR3;...`) and Next from the last row goes onto it (FSP_Wks_SingleRow
    /// `next ok` Yes, `next log` `H.AGCR0;...`), cells 32 and 35.
    pub(super) fn worksheet_view_new_line(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let measured = {
            let s = st.borrow();
            s.host.is_none() && s.opened_by_test && !s.modal && !s.lookup && s.mode == PageMode::View
        } && self.measured_part_controls(object);
        if measured {
            assume(Assumption::HostMoveUnlinkedPartsKeep);
        }
        measured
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
        self.quiet_parts_shape_except(st, None)
    }

    /// `quiet_parts_shape` of `host` while its part `moving` makes the test's call: each part may have made one GoToKey or
    /// GoToRecord, as in the cells.
    fn quiet_parts_shape_but(&mut self, host: &St, moving: &St) -> Result<bool, Signal> {
        self.quiet_parts_shape_except(host, Some(moving))
    }

    fn quiet_parts_shape_except(&mut self, st: &St, moving: Option<&St>) -> Result<bool, Signal> {
        // Where the parts were not called, a host's own call is measured; where a part is moving, the host made none.
        {
            let s = st.borrow();
            if !s.test_open_view()
                || s.lookup
                || s.mode_switched_since_open
                || s.editable_off
                || s.editable_set_later.is_some()
                || !s.hidden_parts.is_empty()
            {
                return Ok(false);
            }
        }
        let object = st.borrow().object as usize;
        if !matches!(
            self.engine.object_facts[object].page_type,
            Some(PageType::List | PageType::Card)
        ) || !self.measured_part_controls(object)
            || !self.parts_waiting_refresh(st).is_empty()
        {
            return Ok(false);
        }
        let parts = st.borrow().parts.clone();
        if parts.len()
            != page_of(&self.engine(), st)
                .controls
                .iter()
                .filter(|c| c.part_page.is_some())
                .count()
        {
            return Ok(false);
        }
        Ok(parts.iter().all(|(_, child)| {
            let c = child.borrow();
            c.open
                && !c.dirty
                && c.parts.is_empty()
                && c.part_kept_view.kept().is_none()
                && match moving {
                    // The cells move both parts, each with one GoToKey or GoToRecord.
                    Some(_) => matches!(
                        super::pinned_shape::test_calls_but_reads(&c).as_deref(),
                        Some([] | [TestCall::Page(PageMethod::GoToKey | PageMethod::GoToRecord)])
                    ),
                    None => c.test_calls.iter().all(|t| *t == TestCall::Read),
                }
        }))
    }

    /// The part controls of page `object` are the cells' (FirstStayPartsPages.al: "TP FSP Info Part", "TP FSP Linked Part",
    /// "TP FSP Free Part"): at least one, none with a Visible property, each a CardPart without a SourceTable or link, or a
    /// ListPart with a SourceTable, without a link or linked by field terms only (no Provider, no SubPageView), that finds no
    /// rows of its own and declares no page property but the plain ones and Editable (no SourceTableTemporary, no
    /// SourceTableView).
    pub(super) fn measured_part_controls(&self, object: usize) -> bool {
        let engine = self.engine();
        let Some(page) = engine.program.objects[object].page.as_ref() else {
            return false;
        };
        let mut parts = page
            .controls
            .iter()
            .filter_map(|c| c.part_page.map(|p| (c, p)))
            .peekable();
        parts.peek().is_some()
            && parts.all(|(c, p)| {
                let link = c
                    .part_link
                    .as_ref()
                    .filter(|l| !l.entries.is_empty() || l.provider.is_some() || l.view.is_some());
                let has_source = engine.program.objects[p].rec_slot.is_some();
                let finds_rows = engine.program.objects[p].page.as_ref().is_none_or(|pg| {
                    pg.triggers
                        .iter()
                        .any(|(n, _)| n == "onfindrecord" || n == "onnextrecord")
                });
                let kind = match (engine.object_facts[p].page_type_lower(), link) {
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
                let plain = engine.program.objects[p].properties.iter().all(|(k, _)| {
                    let k = k.to_ascii_lowercase();
                    super::pinned_shape::PLAIN_PROPERTIES.contains(&k.as_str()) || k == "editable"
                });
                kind && plain && !finds_rows && c.prop("visible").is_none()
            })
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
