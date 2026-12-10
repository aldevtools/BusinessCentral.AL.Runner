//! Which row a part opens on when its Rec stands on a row other than the first of its view as its host opens: the host's
//! code left it there (`part_rec_left_by_host`, pinned for one shape), or the part's OnOpenPage did
//! (`open_part_on_row_left_by_onopenpage`, served for one cell, refused otherwise: al-runner issue 10534).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

impl Session {
    /// A ListPart over a temporary source, without SubPageLink, SubPageView, OnOpenPage, OnFindRecord and OnNextRecord, in a
    /// host without a source table whose OnOpenPage filled the part and left its Rec on a row other than the first of the
    /// view: true when the part opens on that row, as a list whose OnOpenPage left Rec there does
    /// (`open_on_rec_moved_by_onopenpage`). Pinned by corpus:"LT Y15 Part Refresh Tests"/Y15_PartRefresh_TwoRowsPartOnFirst
    /// Y15_PartRefresh_TwoRowsPartOnFirst (`open log` `AGR2;AGR1;AGR2;AGR2;AGCR2`, `at open` `2/B`: rows 1 and 2 inserted, the
    /// last insert leaves Rec on row 2). Another host or part keeps the first row, as before (not pinned).
    pub(super) fn part_rec_left_by_host(&mut self, st: &St) -> Result<bool, Signal> {
        let Some((host, control)) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))
        else {
            return Ok(false);
        };
        let host_has_source = {
            let object = host.borrow().object as usize;
            self.engine.program.objects[object].rec_slot.is_some()
        };
        let unlinked = page_of(&self.engine(), &host).controls[control]
            .part_link
            .as_ref()
            .is_none_or(|l| l.entries.is_empty() && l.view.is_none() && l.provider.is_none());
        let list_part = matches!(
            &self.engine.object_facts[st.borrow().object as usize].page_type,
            Some(al_ir::PageType::Other(t)) if t == "listpart"
        );
        let rec = self.page_rec(st);
        if host_has_source
            || !unlinked
            || !list_part
            || !rec.borrow().temporary
            || rec.borrow().key != 0
            || ["onopenpage", "onfindrecord", "onnextrecord"]
                .iter()
                .any(|t| self.declares(st, t))
        {
            return Ok(false);
        }
        if self.on_blank_key(&rec)? {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        if !matches!(
            self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=".into())])?,
            Value::Boolean(true)
        ) {
            return Ok(false);
        }
        Ok(!self.on_first_row_of_view(&rec)?)
    }

    /// A part without OnFindRecord, read as its host opens, whose OnOpenPage (its own or an extension's) left Rec on a row with a
    /// key that is not blank and is not the first row of its view (al-runner issue 10534: the runner read it from its first
    /// row). BC opens the plain ListPart of probe PR 2071 on that row (pages/parts/PartOpenReadsTwiceOpenPage.al:806
    /// OpenEdit_ListPlus_PlainPartGetDay2 `open` `2|O2;U(G);P2;...;P21;P2;P1;P2;...`, its OnOpenPage ending with `Rec.Get` on
    /// day 2, :453), reading the rows from it on, then the rows above, then it once more, as a list whose OnOpenPage left Rec
    /// there (`open_part_on_host_row`). That cell measures only a host whose OnAfterGetRecord asks the part's
    /// `CurrPage.Update(false)` (`part_open_pins.rs` `part_opens_on_rec_for_cell`): true when the part opened so, under
    /// assumption `plain-part-get-later-row`; every other such part is refused. A part whose rows come from OnFindRecord opens
    /// on what that trigger finds, not on Rec (`page_first_row`), and keeps its path: false.
    pub(super) fn open_part_on_row_left_by_onopenpage(&mut self, st: &St) -> Result<bool, Signal> {
        if st.borrow().host.is_none()
            || !self.part_open_running
            || !self.has_source(st)
            || !self.declares_or_ext_declares(st, "onopenpage")
            || self.declares(st, "onfindrecord")
        {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if self.on_blank_key(&rec)? {
            return Ok(false);
        }
        let first = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        if !matches!(
            self.record_op(RecordOp::FindFirst, &first, &mut [])?,
            Value::Boolean(true)
        ) || Self::same_key(&self.row_key(&first)?, &self.row_key(&rec)?)
        {
            return Ok(false);
        }
        if !self.part_opens_on_rec_for_cell(st)? {
            return unsupported(
                "the open read of a part whose OnOpenPage left Rec on a row other than the first of its view (which row it opens on is not pinned; corpus probe PR 2071 measures one host only)",
            );
        }
        assume(Assumption::PlainPartGetLaterRow);
        self.open_part_on_host_row(st)?;
        Ok(true)
    }

    /// Whether `rec` stands on the blank primary key of its table.
    fn on_blank_key(&mut self, rec: &Rec) -> Result<bool, Signal> {
        let key = self.row_key(rec)?;
        let table = self.table(rec)?;
        let blank: Vec<Value> = table.keys[0]
            .iter()
            .map(|&f| self.default_value(&table.fields[f].ty))
            .collect();
        Ok(Self::same_key(&key, &blank))
    }

    /// Opens the part on the row the host's code left its Rec on (`part_rec_left_by_host`), as a list opens on the row its
    /// OnOpenPage left Rec on.
    pub(in crate::pages) fn open_part_on_host_row(&mut self, st: &St) -> Result<(), Signal> {
        st.borrow_mut().part_on_host_row = true;
        let r = self.open_on_rec_moved_by_onopenpage(st);
        st.borrow_mut().part_on_host_row = false;
        r
    }

    /// The open read of `st` follows the rules of a part: a part, unless it opens on the row the host's code left its Rec on,
    /// which reads as a list opened on the row its OnOpenPage left Rec on (corpus:"LT Y15 Part Refresh Tests"/Y15_PartRefresh_TwoRowsPartOnFirst `AGR2;AGR1;AGR2;AGR2;
    /// AGCR2`, as QrMovedTests.al:331 QR_List_OpenView_SetRangeFindLast `O:D;R:D;R:C;R:B;R:D;R:D;C:D;`).
    pub(in crate::pages) fn reads_as_part(&self, st: &St) -> bool {
        st.borrow().host.is_some() && !st.borrow().part_on_host_row
    }
}
