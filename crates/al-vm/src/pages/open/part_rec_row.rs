//! Which row a part opens on when its Rec stands on a row other than the first of its view as its host opens: the host's
//! code left it there (`part_rec_left_by_host`, pinned for one shape), or the part's OnOpenPage moved it there
//! (`note_part_rec_moved`; opened there in the states probe PRs 2071, 2119 and 2150 measured by `open_part_on_moved_rec`,
//! al-runner issue 10534; any other state keeps main's read from the first row, review of runner PR 10543, round 3, HIGH 6).
//! Its second read at the open: `part_refill_at_open.rs` `reread_moved_rec_part`.

use super::super::part_refill_from_host::{HostRefill, RefillFrom};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

/// Rec of a part before its OnOpenPage: the primary key, the primary key of the row it last read, and whether a row of its
/// temporary source has that primary key.
pub(super) type PartRecMark = (Vec<Value>, Option<Vec<Value>>, bool);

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

    /// Rec of part `st` with a source table: its primary key, the row it last read and, over a temporary source, whether a
    /// row has its primary key (asked of the store, no read). `note_part_rec_moved` compares the mark from before the part's
    /// OnOpenPage with Rec after it and its event. `None` for any other page.
    pub(super) fn part_rec_mark(&mut self, st: &St, has_source: bool) -> Result<Option<PartRecMark>, Signal> {
        if !has_source || st.borrow().host.is_none() {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let pk = self.row_key(&rec)?;
        let read = rec.borrow().position.as_ref().map(|p| p.to_vec());
        let on_row = rec.borrow().temporary && self.row_exists(&rec)?;
        Ok(Some((pk, read, on_row)))
    }

    /// The part's OnOpenPage (its own, an extension's, or a subscriber of its event) moved Rec: another primary key, a row
    /// read that Rec did not stand on before (a Get of the blank key's row moves it too), or a row of its temporary source
    /// inserted at the primary key Rec kept (probe PR 2119 OpenEdit_ListPlus_NoAsk_ZeroKeptInsert: rows 1, 2, -2, -1 and 0
    /// inserted, Rec on the blank key it had, `open` `0|O0;P0;P1;P2;P0;P-1;P-2;`, `close` `P0;`). Rec as the host's code left
    /// it before is no move (review of runner PR 10543, H3 and H4).
    pub(super) fn note_part_rec_moved(&mut self, st: &St, before: Option<PartRecMark>) -> Result<(), Signal> {
        let Some((pk, read, on_row)) = before else {
            return Ok(());
        };
        let Some((now_pk, now_read, now_on_row)) = self.part_rec_mark(st, true)? else {
            return Ok(());
        };
        let same_read = match (&read, &now_read) {
            (None, None) => true,
            (Some(a), Some(b)) => Self::same_key(a, b),
            _ => false,
        };
        st.borrow_mut().part_rec_moved_by_onopenpage =
            !Self::same_key(&pk, &now_pk) || !same_read || (!on_row && now_on_row);
        Ok(())
    }

    /// At the open read of a part whose OnOpenPage moved Rec (`note_part_rec_moved`), in a state the probes measured
    /// (`moved_rec_open_measured`): the part opens on the row Rec stands on, as a list whose OnOpenPage left Rec there
    /// (`open_part_on_moved_row`). A ListPart reads the rows from it on, the row again, then the rows above; a CardPart reads
    /// the row. The host's close reads that row when the part read another one last (`read_refilled_parts_on_close`). Probe PR 2071
    /// (pages/parts/PartOpenReadsTwiceOpenPage.al:806 OpenEdit_ListPlus_PlainPartGetDay2 `open` `2|O2;U(G);P2;...;P21;P2;P1;...`,
    /// `close` `P2;`) and probe PR 2119 (pages/parts/PartOpenOnGetRowShapes.al, codeunit 71988 "LT OPF Shape Tests", the same
    /// on each supported major): OpenView_ListPlus_PlainPartGetDay2, OpenEdit_ListPlus_TwoHostRows_PlainPartGetDay2,
    /// OpenEdit_ListPlus_UpdateTrue_PlainPartGetDay2, OpenEdit_Card_PlainPartGetDay2, OpenEdit_ListPlus_ExtensionOnOpenPageGetDay2,
    /// OpenEdit_ListPlus_LinkedStoredPartGetDay2 (the same log), OpenEdit_ListPlus_NoAsk_PlainPartGetDay2 (`2|O2;P2;...;P21;P2;P1;`,
    /// `close` `P2;`), OpenEdit_ListPlus_CardPartGetDay2 (`2|O2;U(G);P2;P2;`, `close` empty), Rec on the blank key
    /// (OpenEdit_ListPlus_NoAsk_BlankKeyGetRow0 `0|O0;P0;P1;P2;P0;P-1;P-2;`, `close` `P0;`), in a view the OnOpenPage
    /// filtered (OpenEdit_ListPlus_NoAsk_RangeGetDay7 `7|O7;P7;...;P26;P7;P6;P5;`), left by Insert
    /// (OpenEdit_ListPlus_NoAsk_InsertLeavesDay2), on a Document host (OpenEdit_Document_LinkedStoredPartGetDay2), and a part
    /// with OnAfterGetCurrRecord (OpenView_Card_NoAsk_TwoDaysGetDay2_CurrRecord `2|O2;P2;P1;P2;P2;C2;`, `close` empty;
    /// OpenEdit_ListPlus_GetDay2_CurrRecord). Probe PR 2150 (pages/parts/PartOpenOnMovedRecLimits.al, codeunit 76768 "LT OPL
    /// Limit Tests", the same on each supported major) measured the limits: the facts together (OpenView, a CardPart and
    /// Update(true) on the stored, linked Document cell, `OpenView_Document_StoredCardPart_UpdateTrue` `2|O2;U(G);P2;P2;`); 1 to
    /// 21 rows above the row and 0 to 21 below it (`OpenEdit_ListPlus_NoAsk_Above21_Below5` `22|O22;P22;...;P27;P22;P21;...;P2;`:
    /// the rows above stop after twenty; `OpenEdit_ListPlus_NoAsk_Above2_Below21` `3|O3;P3;...;P22;P3;P2;P1;`), with the ask too;
    /// Rec moved by a subscriber of OnOpenPageEvent, a second part, an editable part whose asked procedure modifies the row, a
    /// global OnAfterGetRecord sets (each the log of the 2071 cell); a Worksheet host (`OpenEdit_Worksheet_NoAsk_Rows3GetDay2`
    /// `2|O2;P2;P3;P2;P1;`, `close` `P2;`). True when it opened so, under assumption `plain-part-get-later-row`; any other
    /// state keeps main's path.
    pub(super) fn open_part_on_moved_rec(&mut self, st: &St) -> Result<bool, Signal> {
        let moved = std::mem::take(&mut st.borrow_mut().part_rec_moved_by_onopenpage);
        if !self.part_open_running || !moved || !self.moved_rec_open_measured(st)? {
            return Ok(false);
        }
        assume(Assumption::PlainPartGetLaterRow);
        self.open_part_on_moved_row(st)?;
        let rec = self.page_rec(st);
        let opened = super::super::state::MovedRecOpen {
            key: self.row_key(&rec)?,
            changes: self.store_changes(&rec),
            view: rec.borrow().clone(),
        };
        let mut s = st.borrow_mut();
        s.part_opened_on_moved_rec = Some(opened);
        s.host_refill = HostRefill::Done(RefillFrom::MovedRec);
        Ok(true)
    }

    /// The states of probe PRs 2071, 2119 and 2150 (`open_part_on_moved_rec`): a ListPart or CardPart without OnFindRecord and
    /// OnNextRecord, over a temporary source without a link or a stored one linked by fields alone, on a ListPlus, Card,
    /// Document or Worksheet host the test's own OpenEdit or OpenView opened, on a row; its OnOpenPage (its own, an extension's
    /// or a subscriber's) left Rec on a row of its view other than the first, the view read on the primary key ascending
    /// without marks, or the ListPart in a second key read descending that probe PR 2150 measured (`in_its_key_measured`).
    /// Any other order keeps main's path (review of runner PR 10543, round 4, HIGH 2 and 3).
    fn moved_rec_open_measured(&mut self, st: &St) -> Result<bool, Signal> {
        let Some((host, control)) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))
        else {
            return Ok(false);
        };
        let facts = &self.engine.object_facts;
        let part_type = matches!(
            &facts[st.borrow().object as usize].page_type,
            Some(al_ir::PageType::Other(t)) if t == "listpart" || t == "cardpart"
        );
        let host_type = matches!(
            facts[host.borrow().object as usize].page_type,
            Some(
                al_ir::PageType::ListPlus
                    | al_ir::PageType::Card
                    | al_ir::PageType::Document
                    | al_ir::PageType::Worksheet
            )
        );
        let route = {
            let h = host.borrow();
            h.still_as_opened() && (h.test_open_edit() || h.test_open_view()) && h.cursor == Cursor::Row
        };
        let rec = self.page_rec(st);
        let temporary = rec.borrow().temporary;
        let source = match page_of(&self.engine(), &host).controls[control].part_link.as_ref() {
            Some(l) if l.view.is_some() || l.provider.is_some() => false,
            Some(l) if !l.entries.is_empty() => {
                !temporary && l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..)))
            }
            _ => temporary,
        };
        // The primary key ascending without marks is measured, and the ListPart over a temporary source in a second key read
        // descending on a ListPlus host the test's OpenEdit opened, with no Update asked (`in_its_key_measured`). Any other
        // order keeps main's path.
        let order = {
            let r = rec.borrow();
            r.key == 0 && r.adhoc.is_none() && r.ascending && r.field_descending == 0 && !r.marked_only
        } || self.in_its_key_measured(st, &host);
        if !part_type
            || !host_type
            || !route
            || !source
            || !order
            || ["onfindrecord", "onnextrecord"].iter().any(|t| self.declares(st, t))
        {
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

    /// A ListPart over a temporary source without a link, in a second key read descending without marks, on a ListPlus host the
    /// test's OpenEdit opened, whose OnOpenPage left Rec on a row other than the first, with no Update asked: it opens on that
    /// row and reads it once before its open read, which then reads as on the primary key ascending (probe PR 2150, codeunit
    /// 76768 "LT OPL Limit Tests", the same on each supported major: `OpenEdit_ListPlus_Desc_Above1_Below5` `6|O6;P6;P6;P5;P4;
    /// P3;P2;P1;P6;P7;`, `close` `P6;`, the view 7 to 1; `..._Desc_Above21_Below5` `6|O6;P6;P6;P5;...;P1;P6;P7;...;P26;`;
    /// `..._Desc_Above2_Below21` `22|O22;P22;P22;P21;...;P3;P22;P23;P24;`; review of runner PR 10543, round 4, HIGH 3). The
    /// read before is `open_on_rec_moved_by_onopenpage`'s for a temporary source in another key. The second key ascending, a
    /// CardPart and the ask are not measured: main's path.
    fn in_its_key_measured(&self, st: &St, host: &St) -> bool {
        let list_part = matches!(
            &self.engine.object_facts[st.borrow().object as usize].page_type,
            Some(al_ir::PageType::Other(t)) if t == "listpart"
        );
        let list_plus = matches!(
            self.engine.object_facts[host.borrow().object as usize].page_type,
            Some(al_ir::PageType::ListPlus)
        );
        let rec = self.page_rec(st);
        let r = rec.borrow();
        list_part
            && list_plus
            && host.borrow().test_open_edit()
            && !st.borrow().refresh.asked()
            && r.temporary
            && r.key != 0
            && r.adhoc.is_none()
            && !r.ascending
            && r.field_descending == 0
            && !r.marked_only
    }

    /// The open read of a part on the row its OnOpenPage left Rec on, as `open_part_on_host_row`. A part without
    /// OnAfterGetCurrRecord leaves out the reads of that row after the rows above (`part_row_read_deferred`): BC reads it once
    /// at the part's next read or its host's close (`OpenEdit_ListPlus_NoAsk_PlainPartGetDay2` `open` ends `P2;P1;`, `close`
    /// `P2;`). With OnAfterGetCurrRecord it reads the row twice and runs that trigger there, as a list does
    /// (`OpenEdit_ListPlus_GetDay2_CurrRecord` `...;P21;P2;P1;P2;P2;C2;`, `close` empty).
    pub(in crate::pages) fn open_part_on_moved_row(&mut self, st: &St) -> Result<(), Signal> {
        let deferred = !self.declares(st, "onaftergetcurrrecord");
        st.borrow_mut().part_row_read_deferred = deferred;
        let r = self.open_part_on_host_row(st);
        st.borrow_mut().part_row_read_deferred = false;
        r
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
