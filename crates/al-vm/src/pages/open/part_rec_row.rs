//! Which row a part opens on when its Rec stands on a row other than the first of its view as its host opens: the host's
//! code left it there (`part_rec_left_by_host`, pinned for one shape), or the part's OnOpenPage moved it there
//! (`note_part_rec_moved`; served for one cell by `open_part_on_rec_for_cell`, refused otherwise by
//! `refuse_part_off_the_row_left`: al-runner issue 10534).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

/// Rec of a part before its OnOpenPage: the primary key, and the primary key of the row it last read.
pub(super) type PartRecMark = (Vec<Value>, Option<Vec<Value>>);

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

    /// Rec of part `st` with a source table: its primary key and the row it last read. `note_part_rec_moved` compares the
    /// mark from before the part's OnOpenPage with Rec after it and its event. `None` for any other page.
    pub(super) fn part_rec_mark(&self, st: &St, has_source: bool) -> Result<Option<PartRecMark>, Signal> {
        if !has_source || st.borrow().host.is_none() {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let pk = self.row_key(&rec)?;
        let read = rec.borrow().position.as_ref().map(|p| p.to_vec());
        Ok(Some((pk, read)))
    }

    /// The part's OnOpenPage (its own, an extension's, or a subscriber of its event) moved Rec: another primary key, or a row
    /// read that Rec did not stand on before (a Get of the blank key's row moves it too). Rec as the host's code left it
    /// before is no move (review of runner PR 10543, H3 and H4).
    pub(super) fn note_part_rec_moved(&self, st: &St, before: Option<PartRecMark>) -> Result<(), Signal> {
        let Some((pk, read)) = before else {
            return Ok(());
        };
        let Some((now_pk, now_read)) = self.part_rec_mark(st, true)? else {
            return Ok(());
        };
        let same_read = match (&read, &now_read) {
            (None, None) => true,
            (Some(a), Some(b)) => Self::same_key(a, b),
            _ => false,
        };
        st.borrow_mut().part_rec_moved_by_onopenpage = !Self::same_key(&pk, &now_pk) || !same_read;
        Ok(())
    }

    /// At the open read of a part without OnFindRecord whose OnOpenPage moved Rec (`note_part_rec_moved`): when the host, the
    /// part and the asks of the host's read are the cell of probe PR 2071 (pages/parts/PartOpenReadsTwiceOpenPage.al:806
    /// OpenEdit_ListPlus_PlainPartGetDay2 `open` `2|O2;U(G);P2;...;P21;P2;P1;P2;...`, its OnOpenPage ending with `Rec.Get` on
    /// day 2, :453; `part_open_pins.rs` `part_opens_on_rec_for_cell`), the part opens on the row Rec stands on: the rows from
    /// it on, the row again, the rows above, then the row once more, as a list whose OnOpenPage left Rec there
    /// (`open_part_on_host_row`). True when it opened so, under assumption `plain-part-get-later-row`.
    pub(super) fn open_part_on_rec_for_cell(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.part_open_running
            || !st.borrow().part_rec_moved_by_onopenpage
            || self.declares(st, "onfindrecord")
            || !self.part_opens_on_rec_for_cell(st)?
        {
            return Ok(false);
        }
        st.borrow_mut().part_rec_moved_by_onopenpage = false;
        assume(Assumption::PlainPartGetLaterRow);
        self.open_part_on_host_row(st)?;
        Ok(true)
    }

    /// At the first-row lookup of the open read of a part without OnFindRecord, after the rule of a host that shows no row
    /// (`landing.rs` `page_first_row_from`): the primary key Rec stands on when the part's OnOpenPage moved it
    /// (`note_part_rec_moved`), for `refuse_part_off_the_row_left`; `None` otherwise. Clears the mark.
    pub(in crate::pages) fn take_part_rec_left(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        let moved = std::mem::take(&mut st.borrow_mut().part_rec_moved_by_onopenpage);
        if !moved || !self.part_open_running || st.borrow().host.is_none() || self.declares(st, "onfindrecord") {
            return Ok(None);
        }
        Ok(Some(self.row_key(&self.page_rec(st))?))
    }

    /// The lookup found the first row of the part's view: when the part's OnOpenPage left Rec on another row (`left`,
    /// `take_part_rec_left`), refused (al-runner issue 10534: the runner read such a part from its first row). BC opens the
    /// plain ListPart of probe PR 2071 on the row its OnOpenPage got (`open_part_on_rec_for_cell`), but that cell measures
    /// only one host and part; no other shape is measured. A Rec the part's OnOpenPage left alone, a Rec on the first row and
    /// a view with no row keep main's path.
    pub(in crate::pages) fn refuse_part_off_the_row_left(
        &self,
        st: &St,
        left: Option<Vec<Value>>,
    ) -> Result<(), Signal> {
        match left {
            Some(key) if !Self::same_key(&key, &self.row_key(&self.page_rec(st))?) => unsupported(
                "the open read of a part whose OnOpenPage left Rec on a row other than the first of its view (which row it opens on is not pinned; corpus probe PR 2071 measures one host only)",
            ),
            _ => Ok(()),
        }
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
