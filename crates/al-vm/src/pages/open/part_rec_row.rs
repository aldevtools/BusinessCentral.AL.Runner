//! Which row a part opens on when its Rec stands on a row other than the first of its view as its host opens: the
//! host's code left it there (`part_rec_left_by_host`, pinned for one shape), or the part's OnOpenPage moved it there
//! (`note_part_rec_moved`; opened there in the states probe PRs 2071, 2119, 2150, 2164 and 2167 measured by
//! `open_part_on_moved_rec`, al-runner issue 10534; any other state keeps main's read from the first row, review of
//! runner PR 10543, round 3, HIGH 6). Its second read at the open: `part_refill_at_open.rs` `reread_moved_rec_part`.

use super::super::host_moves_quiet_parts::sorted_by_primary_key;
use super::super::part_refill_from_host::{AsksInHostCall, HostRefill, RefillFrom};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

/// Rec of a part before its OnOpenPage: the primary key, the primary key of the row it last read, whether a row of its
/// temporary source has that primary key, and whether Rec's order is the page's own (`own_order_before`).
pub(super) type PartRecMark = (Vec<Value>, Option<Vec<Value>>, bool, bool);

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
        let unlinked = page_of(&self.engine(), &host).controls[control].part_unlinked();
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
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        self.ret_used = true;
        if !matches!(
            self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=".into())])?,
            Value::Boolean(true)
        ) {
            return Ok(false);
        }
        Ok(!self.on_first_row_of_view(&rec)?)
    }

    /// Rec of part `st` with a source table: its primary key, the row it last read, over a temporary source whether a
    /// row has its primary key (asked of the store, no read), and whether its order is the page's own
    /// (`own_order_before`). `note_part_rec_moved` compares the mark from before the part's OnOpenPage with Rec after
    /// it and its event. `None` for any other page.
    pub(super) fn part_rec_mark(&mut self, st: &St, has_source: bool) -> Result<Option<PartRecMark>, Signal> {
        if !has_source || st.borrow().host.is_none() {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let pk = self.row_key(&rec)?;
        let read = rec.borrow().position.as_ref().map(|p| p.to_vec());
        let on_row = rec.borrow().temporary && self.row_exists(&rec)?;
        let state = rec.borrow().working_copy();
        let own_order = self.own_order_before(st, &state)?;
        Ok(Some((pk, read, on_row, own_order)))
    }

    /// Rec of part `st` before its OnOpenPage is in the page's own order: the primary key ascending without marks, or
    /// the second key descending the part's SourceTableView sets (`sorting(...) order(descending)`, no `where`), with
    /// no filter, mark, SubPageView or other sort, the key and direction the view itself gives (`view_order`), and no
    /// order the host's code set on Rec before the part's open (`PageState::part_order_set_before_view`; review of
    /// runner PR 10543, round 6, HIGH 1). Probe PR 2167 pages/parts/PartOpenOnMovedRecOrderMoves.al, the same on each
    /// supported major, Rec left on row 5 of rows 1 to 7: `OpenEdit_ViewListPart_SecondKeyDesc_GetRow5`
    /// `5|O5;P5;P5;P4;P3;P2;P1;P5;P6;P7;`, `close` `P5;`, and `OpenEdit_ViewCardPart_SecondKeyDesc_GetRow5`
    /// `5|O5;P5;P5;`, the reads of the same order set by the part's OnOpenPage. An order the host's code set on the
    /// part's Rec before its open (`OpenEdit_CodeListPart_SecondKeyDesc_GetRow5`: BC reads the part in the primary key
    /// ascending, `5|K;O5;P5;P6;P7;P5;P4;P3;P2;P1;`) is not the page's own: it keeps main's path, with or without a
    /// SourceTableView (the view over such an order was not measured).
    fn own_order_before(&mut self, st: &St, r: &RecordState) -> Result<bool, Signal> {
        if st.borrow().part_order_set_before_view {
            return Ok(false);
        }
        if Self::in_primary_key_ascending(r) {
            return Ok(true);
        }
        let object = st.borrow().object as usize;
        let Some(raw) = self.object_property(object, "SourceTableView") else {
            return Ok(false);
        };
        let v = raw.to_ascii_lowercase().replace(char::is_whitespace, "");
        let shape = v.contains("sorting(")
            && v.contains("order(descending)")
            && !v.contains("where(")
            && self.sub_page_view(st).is_none()
            && r.key != 0
            && !r.ascending
            && r.filters.is_empty()
            && r.marks.is_empty()
            && !r.marked_only
            && r.adhoc.is_none()
            && r.field_descending == 0;
        if !shape {
            return Ok(false);
        }
        Ok(self.view_order(r, &raw)? == (r.key, r.ascending))
    }

    /// A copy of `r` in the primary key ascending.
    fn in_primary_order(r: &RecordState) -> Rec {
        let mut c = r.working_copy();
        c.key = 0;
        c.ascending = true;
        c.adhoc = None;
        c.field_descending = 0;
        Rc::new(RefCell::new(c))
    }

    /// Whether the record of part `st` is in the order the part opens in: the one its control's SubPageView names, then the
    /// halves its own SourceTableView names (`open_page` applies them in that order), else the primary key ascending.
    pub(in crate::pages) fn part_in_order_of_its_views(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let now = rec.borrow().working_copy();
        if now.adhoc.is_some() || now.field_descending != 0 {
            return Ok(false);
        }
        let object = st.borrow().object as usize;
        let sub_view = self.sub_page_view(st).map(|v| crate::views::sub_page_view_text(&v));
        let source_view = self.object_property(object, "SourceTableView");
        let copy = Self::in_primary_order(&now);
        let table = self.table(&copy)?;
        if let Some(view) = &sub_view {
            self.set_view_in(&copy, &table, view, Some(parts::LINK_GROUP), false, true, false)?;
        }
        if let Some(raw) = source_view {
            let view = crate::views::page_source_view(&table, &crate::views::property_view(&raw))?.view;
            self.set_view_in(&copy, &table, &view, Some(2), sub_view.is_some(), false, false)?;
        }
        let c = copy.borrow();
        Ok(c.adhoc.is_none() && c.field_descending == 0 && (c.key, c.ascending) == (now.key, now.ascending))
    }

    /// The key and direction view `raw` (a SourceTableView) gives a record like `r` that is in the primary key
    /// ascending, read off a copy of it.
    fn view_order(&mut self, r: &RecordState, raw: &str) -> Result<(usize, bool), Signal> {
        let copy = Self::in_primary_order(r);
        let table = self.table(&copy)?;
        let view = crate::views::property_view(raw.trim());
        self.set_view_in(&copy, &table, &view, Some(2), false, false, false)?;
        let c = copy.borrow();
        Ok((c.key, c.ascending))
    }

    /// Before part `st` applies its SubPageView and SourceTableView at its open: whether its Rec is in an order other
    /// than the primary key ascending, which only the host's code before the part's open can have set
    /// (`PageState::part_order_set_before_view`). The order the host's code gives a part in a measured state does not
    /// reach its OnOpenPage: Rec starts it in the order of the part's SourceTableView, or the primary key ascending
    /// without one (`part_order_reset_measured`). Probe PR 2186 pages/parts/PartOpenMovedRecOrderProvenance.al, the
    /// same on each supported major, Rec left on row 5 of rows 1 to 7: `OpenEdit_HostSeqDesc_PartRestoresKey_NoView`
    /// and `OpenEdit_HostPkDesc_PartKeepsOrder_NoView` `open` `5|K;S(No.,Yes);O5;E(No.,Yes);P5;P6;P7;P5;P4;P3;P2;P1;`,
    /// `OpenEdit_HostSeqDesc_PartKeepsOrder_ViewSeqDesc` `5|K;S(Seq,No);O5;E(Seq,No);P5;P5;P4;P3;P2;P1;P5;P6;P7;`. Rec
    /// is reset to that order here (`part_order_reset`). It stays so where `part_order_reset_stays` or the part then
    /// opens on the later row its OnOpenPage left Rec on; on every other path Rec gets the host's order back, as on
    /// main (`restore_part_order`). Any other state keeps main's path (`part_order_set_before_view`).
    pub(in crate::pages) fn note_part_order_before_view(&mut self, st: &St, has_source: bool) -> Result<(), Signal> {
        if !has_source || st.borrow().host.is_none() {
            return Ok(());
        }
        let (set, host_order) = {
            let rec = self.page_rec(st);
            let r = rec.borrow();
            let plain = r.filters.is_empty()
                && r.marks.is_empty()
                && !r.marked_only
                && r.adhoc.is_none()
                && r.field_descending == 0;
            (
                !Self::in_primary_key_ascending(&r),
                plain.then_some((r.key, r.ascending)),
            )
        };
        let reset = match host_order {
            Some(order) if set => self.part_order_reset_measured(st, order)?,
            _ => false,
        };
        {
            let mut s = st.borrow_mut();
            s.part_order_set_before_view = set && !reset;
            s.part_order_reset = None;
        }
        if let (true, Some((key, ascending))) = (reset, host_order) {
            assume(Assumption::PlainPartGetLaterRow);
            let rec = self.page_rec(st);
            let mut r = rec.borrow_mut();
            r.key = 0;
            r.ascending = true;
            let written = r.filter_generation.order();
            st.borrow_mut().part_order_reset = Some((key, ascending, written));
        }
        Ok(())
    }

    /// The reset of the host's `order` on part `st` stays whatever its OnOpenPage did: Seq descending (the second key)
    /// on a ListPart without a page extension, a subscriber, a SourceTableView or OnAfterGetCurrRecord (probe PR 2516
    /// pages/parts/PartOpenMovedRecEdges.al:37, "none of these bodies keeps the host's descending order"). That file
    /// measured no CardPart, other order or extension.
    fn part_order_reset_stays(&self, st: &St, order: (usize, bool)) -> bool {
        let object = st.borrow().object as usize;
        order == (1, false)
            && self.engine.object_facts[object].page_type_lower() == "listpart"
            && self.object_property(object, "SourceTableView").is_none()
            && !self.declares(st, "onaftergetcurrrecord")
    }

    /// Part `st` gets back the order the host's code set, which its open reset (`note_part_order_before_view`), when
    /// the reset does not stay (`part_order_reset_stays`), the part has no SourceTableView (its order replaces the
    /// host's) and the OnOpenPage wrote no key or direction on Rec.
    fn restore_part_order(&self, st: &St) {
        let Some((key, ascending, written)) = st.borrow_mut().part_order_reset.take() else {
            return;
        };
        let object = st.borrow().object as usize;
        if self.part_order_reset_stays(st, (key, ascending))
            || self.object_property(object, "SourceTableView").is_some()
        {
            return;
        }
        let rec = self.page_rec(st);
        let mut r = rec.borrow_mut();
        // The order alone: MarkedOnly writes no key or direction, so the host's order still comes back over it.
        if sorted_by_primary_key(&r) && r.filter_generation.order() == written {
            r.key = key;
            r.ascending = ascending;
        }
    }

    /// The host's code set `order` (key, ascending) on the part `st`'s Rec before its open, and the open resets it: the
    /// cells of probe PR 2186 `PartOpenMovedRecOrderProvenance.al`, each by its order and SourceTableView, on a
    /// ListPlus host the test's OpenEdit opened, with a ListPart or CardPart over a temporary source without a link
    /// that has an OnOpenPage, no OnFindRecord or OnNextRecord, and no page extension or event subscriber (no cell has
    /// one):
    /// - the second key descending (key 1): no view, or `sorting("No.")` ascending, ListPart (A2, A4, A5, A6) and
    ///   CardPart (A8, A9); `sorting(Seq) order(descending)` ListPart (A11);
    /// - the primary key descending: no view, ListPart (A3, A4b).
    ///
    /// A view with a `where`, another sorting, a third key, a SubPageView, or any other pair keeps main's path.
    fn part_order_reset_measured(&mut self, st: &St, order: (usize, bool)) -> Result<bool, Signal> {
        #[derive(Clone, Copy, PartialEq)]
        enum View {
            None,
            PkAscending,
            SecondDescending,
        }
        let Some((host, control)) = (st.borrow().host.as_ref()).and_then(|(h, c)| h.upgrade().map(|h| (h, *c))) else {
            return Ok(false);
        };
        let facts = &self.engine.object_facts;
        let card = match &facts[st.borrow().object as usize].page_type {
            Some(al_ir::PageType::Other(t)) if t == "listpart" => false,
            Some(al_ir::PageType::Other(t)) if t == "cardpart" => true,
            _ => return Ok(false),
        };
        let host_ok = matches!(
            facts[host.borrow().object as usize].page_type,
            Some(al_ir::PageType::ListPlus)
        ) && host.borrow().test_open_edit();
        let part_ok = page_of(&self.engine(), &host).controls[control].part_unlinked()
            && self.page_rec(st).borrow().temporary
            && self.unextended_unsubscribed(st)
            && self.declares(st, "onopenpage")
            && ["onfindrecord", "onnextrecord"].iter().all(|t| !self.declares(st, t));
        if !host_ok || !part_ok || self.sub_page_view(st).is_some() {
            return Ok(false);
        }
        let view = match self.object_property(st.borrow().object as usize, "SourceTableView") {
            None => Some(View::None),
            Some(raw)
                if raw
                    .to_ascii_lowercase()
                    .replace(char::is_whitespace, "")
                    .contains("where(") =>
            {
                None
            }
            Some(raw) => {
                let rec = self.page_rec(st).borrow().working_copy();
                match self.view_order(&rec, &raw)? {
                    (0, true) => Some(View::PkAscending),
                    (1, false) => Some(View::SecondDescending),
                    _ => None,
                }
            }
        };
        Ok(matches!(
            (order, card, view),
            ((1, false), _, Some(View::None | View::PkAscending))
                | ((1, false), false, Some(View::SecondDescending))
                | ((0, false), false, Some(View::None))
        ))
    }

    /// The part's OnOpenPage (its own, an extension's, or a subscriber of its event) moved Rec: another primary key, a
    /// row read that Rec did not stand on before (a Get of the blank key's row moves it too), or a row of its temporary
    /// source inserted at the primary key Rec kept (probe PR 2119 OpenEdit_ListPlus_NoAsk_ZeroKeptInsert: rows 1, 2,
    /// -2, -1 and 0 inserted, Rec on the blank key it had, `open` `0|O0;P0;P1;P2;P0;P-1;P-2;`, `close` `P0;`). Rec as
    /// the host's code left it before is no move (review of runner PR 10543, H3 and H4). When Rec's order was the
    /// page's own before (`own_order_before`), the order it has now is the page's or its OnOpenPage's
    /// (`PageState::part_view_set_by_onopenpage`).
    pub(super) fn note_part_rec_moved(&mut self, st: &St, before: Option<PartRecMark>) -> Result<(), Signal> {
        let Some((pk, read, on_row, own_order_before)) = before else {
            return Ok(());
        };
        let Some((now_pk, now_read, now_on_row, _)) = self.part_rec_mark(st, true)? else {
            return Ok(());
        };
        st.borrow_mut().part_view_set_by_onopenpage =
            own_order_before.then(|| self.page_rec(st).borrow().working_copy());
        let same_read = match (&read, &now_read) {
            (None, None) => true,
            (Some(a), Some(b)) => Self::same_key(a, b),
            _ => false,
        };
        let moved = !Self::same_key(&pk, &now_pk) || !same_read || (!on_row && now_on_row);
        st.borrow_mut().part_rec_moved_by_onopenpage = moved;
        if !moved {
            self.restore_part_order(st);
        }
        Ok(())
    }

    /// At the open read of a part whose OnOpenPage moved Rec (`note_part_rec_moved`), in a state the probes measured
    /// (`moved_rec_open_measured`): the part opens on the row Rec stands on, as a list whose OnOpenPage left Rec there
    /// (`open_part_on_moved_row`). A ListPart reads the rows from it on, the row again, then the rows above; a CardPart
    /// reads the row. The host's close reads that row when the part read another one last
    /// (`read_refilled_parts_on_close`). Probe PR 2071 (pages/parts/PartOpenReadsTwiceOpenPage.al:806
    /// OpenEdit_ListPlus_PlainPartGetDay2 `open` `2|O2;U(G);P2;...;P21;P2;P1;...`, `close` `P2;`) and probe PR 2119
    /// (pages/parts/PartOpenOnGetRowShapes.al, codeunit 71988 "LT OPF Shape Tests", the same on each supported major):
    /// OpenView_ListPlus_PlainPartGetDay2, OpenEdit_ListPlus_TwoHostRows_PlainPartGetDay2,
    /// OpenEdit_ListPlus_UpdateTrue_PlainPartGetDay2, OpenEdit_Card_PlainPartGetDay2,
    /// OpenEdit_ListPlus_ExtensionOnOpenPageGetDay2, OpenEdit_ListPlus_LinkedStoredPartGetDay2 (the same log),
    /// OpenEdit_ListPlus_NoAsk_PlainPartGetDay2 (`2|O2;P2;...;P21;P2;P1;`, `close` `P2;`),
    /// OpenEdit_ListPlus_CardPartGetDay2 (`2|O2;U(G);P2;P2;`, `close` empty), Rec on the blank key
    /// (OpenEdit_ListPlus_NoAsk_BlankKeyGetRow0 `0|O0;P0;P1;P2;P0;P-1;P-2;`, `close` `P0;`), in a view the OnOpenPage
    /// filtered (OpenEdit_ListPlus_NoAsk_RangeGetDay7 `7|O7;P7;...;P26;P7;P6;P5;`), left by Insert
    /// (OpenEdit_ListPlus_NoAsk_InsertLeavesDay2), on a Document host (OpenEdit_Document_LinkedStoredPartGetDay2), and
    /// a part with OnAfterGetCurrRecord (OpenView_Card_NoAsk_TwoDaysGetDay2_CurrRecord `2|O2;P2;P1;P2;P2;C2;`, `close`
    /// empty; OpenEdit_ListPlus_GetDay2_CurrRecord). Probe PR 2150 (pages/parts/PartOpenOnMovedRecLimits.al, codeunit
    /// 76768 "LT OPL Limit Tests", the same on each supported major) measured the limits: the facts together (OpenView,
    /// a CardPart and Update(true) on the stored, linked Document cell, `OpenView_Document_StoredCardPart_UpdateTrue`
    /// `2|O2;U(G);P2;P2;`); 1 to 21 rows above the row and 0 to 21 below it (`OpenEdit_ListPlus_NoAsk_Above21_Below5`
    /// `22|O22;P22;...;P27;P22;P21;...;P2;`: the rows above stop after twenty; `OpenEdit_ListPlus_NoAsk_Above2_Below21`
    /// `3|O3;P3;...;P22;P3;P2;P1;`), with the ask too; Rec moved by a subscriber of OnOpenPageEvent, a second part, an
    /// editable part whose asked procedure modifies the row, a global OnAfterGetRecord sets (each the log of the 2071
    /// cell); a Worksheet host (`OpenEdit_Worksheet_NoAsk_Rows3GetDay2` `2|O2;P2;P3;P2;P1;`, `close` `P2;`). True when
    /// it opened so, under assumption `plain-part-get-later-row`; any other state keeps main's path.
    pub(super) fn open_part_on_moved_rec(&mut self, st: &St) -> Result<bool, Signal> {
        let served = self.open_part_on_moved_rec_measured(st)?;
        if served {
            st.borrow_mut().part_order_reset = None;
        } else {
            self.restore_part_order(st);
        }
        Ok(served)
    }

    fn open_part_on_moved_rec_measured(&mut self, st: &St) -> Result<bool, Signal> {
        let moved = std::mem::take(&mut st.borrow_mut().part_rec_moved_by_onopenpage);
        let set_view = st.borrow_mut().part_view_set_by_onopenpage.take();
        // An order the host's code set that the open did not reset (`part_order_reset_measured`) keeps main's path,
        // whatever order the part's own view gives Rec after it.
        let reset = st.borrow().part_order_reset;
        let stays = reset.is_some_and(|(key, ascending, _)| self.part_order_reset_stays(st, (key, ascending)));
        if stays && moved {
            self.move_part_rec_back_into_view(st)?;
        }
        if st.borrow().part_order_set_before_view
            || !self.part_open_running
            || !moved
            || !self.moved_rec_open_measured(st, set_view.as_ref())?
        {
            return Ok(false);
        }
        let row_one = self.on_first_row_of_view(&self.page_rec(st))?;
        // A reset that does not stay is measured on a later row alone (PR 2186's cells): on row 1 the host's order
        // comes back.
        if row_one && (reset.is_some() && !stays || !self.moved_rec_row_one_measured(st)) {
            return Ok(false);
        }
        // On row 1 the open reads as main's from the first row, so main reads it; the part is marked for the calls
        // after it (probe PR 2516 pages/parts/PartOpenMovedRecCodeCalls.al:41).
        if !row_one {
            assume(Assumption::PlainPartGetLaterRow);
            self.open_part_on_moved_row(st)?;
        }
        let rec = self.page_rec(st);
        let opened = super::super::state::MovedRecOpen {
            key: self.row_key(&rec)?,
            changes: self.store_changes(&rec),
            view: Rc::new(rec.borrow().working_copy()),
            row_one,
        };
        let mut s = st.borrow_mut();
        s.part_opened_on_moved_rec = Some(opened);
        s.host_refill = HostRefill::Done(RefillFrom::MovedRec, AsksInHostCall::default());
        Ok(!row_one)
    }

    /// Part `st`, whose host-set order the open reset and whose OnOpenPage left Rec past the last row of its filtered
    /// view: Rec stands on that last row, and the part opens as on it (probe PR 2516
    /// pages/parts/PartOpenMovedRecEdges.al:1041: rows 1 to 7 filled by the OnOpenPage, then `SetRange` 2 to 6 with Rec
    /// on row 7, `open` `6|...;P6;P5;P4;P3;P2;`, `close` `P6;`). Any other Rec keeps main's path.
    fn move_part_rec_back_into_view(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        if rec.borrow().filters.is_empty() {
            return Ok(());
        }
        for (which, found) in [("=", false), (">", false), ("<", true)] {
            let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
            self.ret_used = true;
            let answer = self.record_op(RecordOp::Find, &probe, &mut [Value::Text(which.into())])?;
            if matches!(answer, Value::Boolean(true)) != found {
                return Ok(());
            }
            if found {
                assume(Assumption::PlainPartGetLaterRow);
                // The row the part's `Rec` stands on when it opens.
                let last = probe.borrow().transfer(al_builtins::marks::Transfer::PageRun);
                *rec.borrow_mut() = last;
            }
        }
        Ok(())
    }

    /// Part `st`, whose OnOpenPage read row 1 and left Rec there, is the shape whose calls the cells measured on row 1:
    /// a ListPart without OnAfterGetCurrRecord (no row-1 cell has one, and an asking host's second read would run it
    /// again) over a temporary source without a link in the primary key ascending, on a ListPlus host the test's
    /// OpenEdit opened (probe PR 2516: pages/parts/PartOpenMovedRecCodeCalls.al:41, PartOpenMovedRecSequences.al:45,
    /// PartOpenOnMovedRecCalls.al:50, the `OpenEdit_N{10,30,60}R1_*` cells).
    fn moved_rec_row_one_measured(&self, st: &St) -> bool {
        let Some((host, control)) = (st.borrow().host.as_ref()).and_then(|(h, c)| h.upgrade().map(|h| (h, *c))) else {
            return false;
        };
        let facts = &self.engine.object_facts;
        let list_part = facts[st.borrow().object as usize].page_type_lower() == "listpart";
        let list_plus = matches!(
            facts[host.borrow().object as usize].page_type,
            Some(al_ir::PageType::ListPlus)
        );
        let rec = self.page_rec(st);
        // Each cell has its host's one part.
        let one_part = (page_of(&self.engine(), &host).controls.iter())
            .filter(|c| c.kind == ir::ControlKind::Part)
            .count()
            == 1;
        list_part
            && !self.declares_or_ext_declares(st, "onaftergetcurrrecord")
            && list_plus
            && one_part
            && host.borrow().test_open_edit()
            && page_of(&self.engine(), &host).controls[control].part_unlinked()
            && rec.borrow().temporary
            && Self::in_primary_key_ascending(&rec.borrow())
    }

    /// The states of probe PRs 2071, 2119 and 2150 (`open_part_on_moved_rec`): a ListPart or CardPart without
    /// OnFindRecord and OnNextRecord, over a temporary source without a link or a stored one linked by fields alone, on
    /// a ListPlus, Card, Document or Worksheet host the test's own OpenEdit or OpenView opened, on a row; its
    /// OnOpenPage (its own, an extension's or a subscriber's) left Rec on a row of its view (the first one:
    /// `moved_rec_row_one_measured`), the view read on the primary key ascending without marks, or another order probe
    /// PRs 2150, 2164 and 2167 measured (`other_order_measured`). Any other order keeps main's path (review of runner
    /// PR 10543, round 4, HIGH 2 and 3). `set_view`: Rec as its OnOpenPage left it, when the order is the OnOpenPage's
    /// (`PageState::part_view_set_by_onopenpage`).
    fn moved_rec_open_measured(&mut self, st: &St, set_view: Option<&RecordState>) -> Result<bool, Signal> {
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
        // The primary key ascending without marks is measured, and the other orders of `other_order_measured`. Any
        // other order keeps main's path.
        let order = Self::in_primary_key_ascending(&rec.borrow()) || self.other_order_measured(st, &host, set_view);
        if !part_type
            || !host_type
            || !route
            || !source
            || !order
            || ["onfindrecord", "onnextrecord"]
                .iter()
                .any(|t| self.declares_or_ext_declares(st, t))
            || self.declares_or_ext_declares(st, "onaftergetcurrrecord") != self.declares(st, "onaftergetcurrrecord")
        {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        self.ret_used = true;
        Ok(matches!(
            self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=".into())])?,
            Value::Boolean(true)
        ))
    }

    /// Rec is in the primary key ascending without marks.
    pub(in crate::pages) fn in_primary_key_ascending(r: &RecordState) -> bool {
        sorted_by_primary_key(r) && !r.marked_only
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

    /// A part over a temporary source without a link, on a ListPlus host the test's OpenEdit opened, in an order other
    /// than the primary key ascending without marks that probe PRs 2150, 2164 and 2167 measured: it opens on the row
    /// its OnOpenPage left Rec on as in the primary key ascending, and in a second key it reads that row once before
    /// its open read (the read is `open_on_rec_moved_by_onopenpage`'s for a temporary source in another key). Measured,
    /// the same on each supported major:
    /// - a ListPart in a second key read descending, probe PR 2150 codeunit 76768 "LT OPL Limit Tests"
    ///   `OpenEdit_ListPlus_Desc_Above1_Below5` `6|O6;P6;P6;P5;P4;P3;P2;P1;P6;P7;`, `close` `P6;`, the view 7 to 1;
    ///   `..._Desc_Above21_Below5`, `..._Desc_Above2_Below21` (review of runner PR 10543, round 4, HIGH 3);
    /// - probe PR 2164 pages/parts/PartOpenOnMovedRecCloses.al, rows 1 to 7, Rec left on row 5: a ListPart in a second
    ///   key ascending `OpenEdit_ListPart_NoAsk_SecondKeyAsc_GetRow5` `5|O5;P5;P5;P6;P7;P5;P4;P3;P2;P1;`, `close`
    ///   `P5;`; in the primary key descending `..._NoAsk_PrimaryKeyDesc_GetRow5` `5|O5;P5;P4;P3;P2;P1;P5;P6;P7;`;
    ///   marked rows 2, 4, 5 and 6 `..._NoAsk_MarkedOnly_GetRow5` `5|O5;P5;P6;P5;P4;P2;`; a CardPart in a second key
    ///   either way `OpenEdit_CardPart_NoAsk_SecondKeyAsc_GetRow5` and `..._SecondKeyDesc_GetRow5` `5|O5;P5;P5;`,
    ///   `close` empty; marked `OpenEdit_CardPart_NoAsk_MarkedOnly_GetRow5` `5|O5;P5;`;
    /// - with one `Update(false)` the host's OnAfterGetRecord asked, the part reads the same again
    ///   (`part_refill_at_open.rs` `reread_moved_rec_part`): `OpenEdit_ListPart_UpdateFalse_SecondKeyAsc_GetRow5` and
    ///   `..._SecondKeyDesc_GetRow5` the block twice after `U(G)`, `OpenEdit_CardPart_UpdateFalse_<order>_GetRow5` too.
    ///   The ask repeats the open read in each order measured with it, so it is served in every order here;
    /// - probe PR 2167 pages/parts/PartOpenOnMovedRecOrderMoves.al, the same rows: each order on a part with
    ///   OnAfterGetCurrRecord, which reads the row once more in a second key before that trigger (`rows.rs`)
    ///   (`OpenEdit_CurrListPart_SecondKeyAsc_GetRow5` `...;P1;P5;P5;P5;C5;`, `..._PrimaryKeyDesc_GetRow5`
    ///   `...;P7;P5;P5;C5;`, `OpenEdit_CurrCardPart_SecondKeyDesc_GetRow5` `5|O5;P5;P5;C5;`, `close` empty); the second
    ///   key descending set by the part's SourceTableView (`own_order_before`); and the part's First, Last, Next and
    ///   Previous in each order before the host's close (`OpenEdit_ListPart_SecondKeyDesc_PartNext_ThenClose` `next`
    ///   `Yes|4|`, `close` `P4;`);
    /// - probe PR 2173 pages/parts/PartOpenOnMovedRecCounts.al, rows before and after Rec from 0 to 21 in the second
    ///   key ascending, on marked rows and in the primary key descending (review of runner PR 10543, round 5, HIGH 8):
    ///   the same window as in the second key descending (`OpenEdit_ListPart_PrimaryKeyDesc_Above21_Below5`
    ///   `6|O6;P6;P5;...;P1;P6;...;P26;`, `OpenEdit_ListPart_SecondKeyAsc_Above2_Below21`
    ///   `3|O3;P3;P3;P4;...;P22;P3;P2;P1;`); a CardPart in the primary key descending too
    ///   (`OpenEdit_CardPart_PrimaryKeyDesc_Above1_Below0` `1|O1;P1;`, `..._Above21_Below21` `22|O22;P22;`).
    ///
    /// The order as the page or its OnOpenPage left it (`set_view`: Rec in the page's own order before the OnOpenPage,
    /// and the same view still) is part of the gate (review of runner PR 10543, round 4b, HIGH 3). Another order (marks
    /// in another key or order, an ad hoc key or a field read descending), an order the host's code set before the open
    /// or one set after the OnOpenPage, another host or route keeps main's path.
    fn other_order_measured(&self, st: &St, host: &St, set_view: Option<&RecordState>) -> bool {
        let part_type = match &self.engine.object_facts[st.borrow().object as usize].page_type {
            Some(al_ir::PageType::Other(t)) => t.clone(),
            _ => return false,
        };
        let list_plus = matches!(
            self.engine.object_facts[host.borrow().object as usize].page_type,
            Some(al_ir::PageType::ListPlus)
        );
        let rec = self.page_rec(st);
        let r = rec.borrow();
        let order = match (r.key != 0, r.ascending, r.marked_only) {
            // A second key, either way.
            (true, _, false) => true,
            // The primary key descending.
            (false, false, false) => true,
            // Marked rows on the primary key ascending.
            (false, true, true) => true,
            _ => false,
        };
        (part_type == "listpart" || part_type == "cardpart")
            && list_plus
            && host.borrow().test_open_edit()
            && set_view.is_some_and(|v| Self::same_view(v, &r))
            && r.temporary
            && r.adhoc.is_none()
            && r.field_descending == 0
            && order
    }

    /// The test's Last on CardPart `st`, opened on the row its OnOpenPage left Rec on and standing there (again), in a
    /// state whose moves were measured (`moved_rec_part_moves_measured`): it answers No and reads nothing; its Next
    /// after it lands on the next row (probe PR 2164 pages/parts/PartOpenOnMovedRecCloses.al
    /// `OpenEdit_CardPart_NoAsk_PartLastThenNext_ThenClose` `last` `No|2|`, `next` `Yes|3|P3;`, `close` empty; probe PR
    /// 2167 `OpenEdit_CardPart_<order>_PartLast_ThenClose` `last` `No|5|` in each order; probe PR 2173
    /// `OpenEdit_CardPart_NoAsk_PartNextPreviousLast_ThenClose` `last` `No|2|` after Next then Previous,
    /// `OpenEdit_LinkedCardPart_NoAsk_PartLast_ThenClose` `No|12|`). Any other part or state keeps main's path.
    pub(in crate::pages) fn moved_rec_card_part_last_stays(&mut self, st: &St) -> Result<bool, Signal> {
        let card_part = matches!(
            &self.engine.object_facts[st.borrow().object as usize].page_type,
            Some(al_ir::PageType::Other(t)) if t == "cardpart"
        );
        if !card_part || !self.moved_rec_part_moves_measured(st) {
            return Ok(false);
        }
        self.moved_rec_part_kept(st)
    }

    /// Part `st` opened on the row its OnOpenPage left Rec on and not read again since (`RefillFrom::MovedRec`), in a
    /// state probe PRs 2164, 2167 and 2173 moved it in: a host the test's OpenEdit opened, no OnAfterGetCurrRecord on
    /// the part or an extension of it, only calls the moved-Rec close takes so far (`after_open_calls_measured`), and a
    /// ListPlus host with the part over a temporary source without a link, or a CardPart linked by fields over a stored
    /// source on a Document host (probe PR 2173 `OpenEdit_LinkedCardPart_NoAsk_PartLast_ThenClose`). Its moves were
    /// measured as the first call after the open and after other moves of the part (probe PR 2173
    /// `OpenEdit_NoAsk_PartNextThenLast_ThenClose`, `OpenEdit_CardPart_NoAsk_PartNextPreviousLast_ThenClose`; review of
    /// runner PR 10543, round 5, HIGH 3 and 4).
    pub(in crate::pages) fn moved_rec_part_moves_measured(&self, st: &St) -> bool {
        self.moved_rec_part_measured_as(st, false)
    }

    /// `moved_rec_part_moves_measured`; `linked_list`: a ListPart over a stored source linked by fields on a ListPlus
    /// host is measured too (the cells of probe PR 2239 pages/parts/PartOpenMovedRecSequences.al
    /// `OpenEdit_LinkedStoredPart_ HostNoteValidateUpdateTrue`).
    pub(in crate::pages) fn moved_rec_part_measured_as(&self, st: &St, linked_list: bool) -> bool {
        let Some((host, control)) = (st.borrow().host.as_ref()).and_then(|(h, c)| h.upgrade().map(|h| (h, *c))) else {
            return false;
        };
        let facts = &self.engine.object_facts;
        let card_part = matches!(
            &facts[st.borrow().object as usize].page_type,
            Some(al_ir::PageType::Other(t)) if t == "cardpart"
        );
        let host_type = facts[host.borrow().object as usize].page_type.clone();
        let temporary = self.page_rec(st).borrow().temporary;
        let source = match page_of(&self.engine(), &host).controls[control].part_link.as_ref() {
            Some(l) if l.view.is_some() || l.provider.is_some() => false,
            Some(l) if !l.entries.is_empty() => {
                let by_fields = l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..)));
                let on = match (card_part, &host_type) {
                    (true, Some(al_ir::PageType::Document)) => true,
                    (false, Some(al_ir::PageType::ListPlus)) => linked_list,
                    _ => false,
                };
                !temporary && on && by_fields
            }
            _ => temporary && matches!(host_type, Some(al_ir::PageType::ListPlus)),
        };
        let h = host.borrow();
        matches!(st.borrow().host_refill, HostRefill::Done(RefillFrom::MovedRec, _))
            && h.test_open_edit()
            && source
            && h.calls_after_open.moves().is_some()
            && !self.declares_or_ext_declares(st, "onaftergetcurrrecord")
    }

    /// The open read of a part on the row its OnOpenPage left Rec on, as `open_part_on_host_row`. A part without
    /// OnAfterGetCurrRecord leaves out the reads of that row after the rows above (`part_row_read_deferred`): BC reads
    /// it once at the part's next read or its host's close (`OpenEdit_ListPlus_NoAsk_PlainPartGetDay2` `open` ends
    /// `P2;P1;`, `close` `P2;`). With OnAfterGetCurrRecord it reads the row twice and runs that trigger there, as a
    /// list does (`OpenEdit_ListPlus_GetDay2_CurrRecord` `...;P21;P2;P1;P2;P2;C2;`, `close` empty).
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
