//! The reads of a move onto a row the client holds (`read_client_row`), split out of rows.rs.

use super::open::CurrentListener;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

/// The refusal of a move that meets a held row the table no longer has, where what BC does is not served.
fn gone_held_row<T>() -> Result<T, Signal> {
    unsupported("a move onto a row the client holds that the table no longer has (not pinned)")
}

impl Session {
    /// A move onto a row the client holds reads that row from the table again, so a change made elsewhere since the window
    /// was read shows (corpus:"W1 Update Tests"/List_BufferLeftByOnAfterGetRecord_AfterTheStoredRowChanged `name_row2 =
    /// changed`; corpus:"LT PnG Refresh"/BufferEditOfOnAfterGetRecordOnAList). Pinned for a page that
    /// reads its rows from the table; a page with OnFindRecord or OnNextRecord keeps the row it holds (what the client asks
    /// such a page for is not pinned). A held row the table no longer has is refused (not pinned).
    pub(super) fn reread_held_row(&mut self, st: &St, target: usize) -> Result<(), Signal> {
        if self.declares(st, "onfindrecord") || self.declares(st, "onnextrecord") {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let mut key = st.borrow().window[target].key.clone();
        self.ret_used = true;
        if !matches!(self.record_op(RecordOp::Get, &rec, &mut key)?, Value::Boolean(true)) {
            let stored = st.borrow().window[target].stored.clone();
            rec.borrow_mut().fields = stored.into();
            return gone_held_row();
        }
        let fresh = rec.borrow().fields.clone();
        if let Some(w) = st.borrow_mut().window.get_mut(target) {
            w.stored = fresh.into_vec();
        }
        Ok(())
    }

    /// The reads of a move onto row `target` of the rows the client holds (see `move_in_client_rows`).
    pub(super) fn read_client_row(&mut self, st: &St, target: usize) -> Result<(), Signal> {
        // First, Last, GoToKey and GoToRecord in a key other than the primary key read the row once more too
        // (corpus:"LT SG List Key Moves" SG_Key_FourRows_Moves `last`, `first`, `gotokey_b`, `gotorecord_c`).
        let once_more = self.still_reads_once_more(st);
        self.read_client_row_in(st, target, once_more)
    }

    pub(super) fn read_client_row_in(&mut self, st: &St, target: usize, once_more: bool) -> Result<(), Signal> {
        let before = self.xrec_before_move(st);
        self.read_client_row_from(st, target, once_more, before)
    }

    /// `read_client_row_in` where OnAfterGetCurrRecord sees `before` as xRec: the row the cursor left, when the page's
    /// xRec no longer holds it.
    pub(super) fn read_client_row_from(
        &mut self,
        st: &St,
        target: usize,
        once_more: bool,
        before: Option<Vec<Value>>,
    ) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let stored = st.borrow().window[target].stored.clone();
        rec.borrow_mut().fields = stored.into();
        // A list with OnAfterGetRecord alone reads nothing when the cursor moves onto a row the client holds (testpage/
        // corpus:"LT ListRows OpenAG"/OpenView_OnlyRec5Rows_ReadsAtOpen `after-next-total = 0`).
        // The same holds with OnFindRecord and OnNextRecord declared: corpus:"LT F3 List Cursor"/Nav_TwelveRows_OpenLastPreviousFirstNext
        // Nav_TwelveRows_OpenLastPreviousFirstNext (`after_last`, `after_previous3`, `after_first`, `after_next2` all empty).
        // A list (or list part) with OnFindRecord, a filtered SourceTableView and no row trigger asks the page nothing either
        // (corpus branch al-runtime-rs-staging-qc eca98051, corpus:"LT QC Find View Tests"/ViewList_FirstNextLastPrevious,
        // corpus:"LT QC Find View Tests"/NextList_NextLog, corpus:"LT QC Find View Tests"/DocPart_OpenEdit_LinesOfH2: the logs are empty).
        if !self.current_record_heard(st)
            && (self.declares(st, "onaftergetrecord") || self.filtered_find_list_without_row_triggers(st))
        {
            let shown = st.borrow().window[target].shown.clone();
            rec.borrow_mut().fields = shown.into();
            self.set_xrec(st);
            return Ok(());
        }
        self.assume_subscriber_heard(st);
        // The function columns of a list whose `Last` walked them run after the row's last read and after the current-record
        // trigger, on every step onto a held row (`held_view_steps.rs`: `R<p>;R<p>;F<p>;C<p>;F<p>`).
        let columns = self.walk_columns(st);
        self.reread_held_row(st, target)?;
        self.populate_current_pair_first(st)?;
        if once_more {
            self.populate_current(st)?;
        }
        if self.declares(st, "onfindrecord") {
            if once_more {
                // Only corpus PR 2632 (the KeyFind cells) measures the extra read before OnFindRecord('=').
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::LastLongListCode);
            }
            self.nav_find(st, "=")?;
        }
        self.populate_current(st)?;
        self.note_current_row_exprs(st, &columns)?;
        let shown = rec.borrow().fields.clone();
        if let Some(w) = st.borrow_mut().window.get_mut(target) {
            w.shown = shown.into_vec();
        }
        self.current_record_trigger(st, before)?;
        self.note_current_row_exprs(st, &columns)
    }

    /// Whether the client's moves over one or more whole loads with the end of the view not known are measured (assumption
    /// `last-long-list-code`, corpus PR 2632, cells `<page>_<rows><mode>_G<key>` and `_N19`). Every fact is one the cells have:
    /// - the page: PageType List of its own, not a tree, no part, no function column, no StyleExpr; rows in the primary key,
    ///   ascending, not temporary, no marks (`plain_order`); OnAfterGetRecord; a current-row listener or none (`Unmeasured` is
    ///   not measured); OnFindRecord with OnNextRecord and no listener, or neither; with the blank line no OnNewRecord;
    /// - the state: on a stored row with nothing typed, the rows held read from the first row of the view on, each of them
    ///   still in the table.
    pub(super) fn moves_by_loads(&mut self, st: &St) -> bool {
        let stands = {
            let s = st.borrow();
            s.window.whole_loads_from_start()
                && !s.window.whole
                && s.cursor == Cursor::Row
                && !s.draft
                && !s.dirty
                && !s.stale
                && s.parts.is_empty()
                && s.host.is_none()
                && s.moved_rec_open_partial.is_none()
                && s.read_up_from_last == ReadUpFromLast::Off
                && !s.window_top_unread
                && !s.window_read_up
                && s.window_held_above.is_none()
        };
        if !stands {
            return false;
        }
        self.page_moves_by_loads(st) && self.held_rows_alive(st)
    }

    /// The page of `moves_by_loads`, the part no move changes.
    pub(super) fn page_moves_by_loads(&mut self, st: &St) -> bool {
        let listener = self.current_record_listener(st);
        let finds = self.declares(st, "onfindrecord");
        listener != CurrentListener::Unmeasured
            && self.row_read_heard(st)
            && finds == self.declares(st, "onnextrecord")
            && (!finds || listener == CurrentListener::Nobody)
            && self.is_list_page(st)
            && self.tree_indentation(st).is_none()
            && st.borrow().host.is_none()
            && Self::plain_order(&self.page_rec(st))
            && !(st.borrow().new_line && self.declares(st, "onnewrecord"))
            && !self.page_has_control_property(st, "styleexpr")
            && self.expression_columns(st, true).is_empty()
    }

    /// Whether Next onto row `target` makes the client read the next load first (cells Plain_45V_N19 `19..40`, Curr_45V_N19
    /// `20..40`), and flags it. A find list has no cell for Next, a view that ends with the rows held reads nothing without a
    /// listener (cell Plain_20V_G20): both keep the older answer.
    pub(super) fn move_loads_on(&mut self, st: &St, target: usize) -> Result<bool, Signal> {
        let loads = st.borrow().window.loads_on_at(target)
            && self.moves_by_loads(st)
            && !self.declares(st, "onfindrecord")
            && (self.current_record_heard(st) || self.row_follows_the_last_held(st)?);
        // Every step has its pin, so the chain counts as measured: the step loads at arrival as a GoToKey step onto the last
        // row held does (corpus:"LT TW Block Edge Tests"/GoToKeyLastRowOfFullBlockFullBlockAfter) and as Next does on a find
        // list without row triggers (corpus:"LT PnF Find List Moves"/RK_Asc_FindNext_25Rows). The whole chain agrees with
        // cells Curr_45V_N19 and Plain_45V_N19 of corpus PR 2632.
        if loads && !self.own_listener_or_none(st) {
            assume(Assumption::LastLongListCode);
        }
        Ok(loads)
    }

    /// Nobody outside the page's own code hears the current row.
    pub(super) fn own_listener_or_none(&self, st: &St) -> bool {
        matches!(
            self.current_record_listener(st),
            CurrentListener::Nobody | CurrentListener::Page
        )
    }

    /// Flags a move between the rows of several loads, which only corpus PR 2632 measures (cells Curr_45V_G20_P_L,
    /// Plain_45V_G20_N_L). Next onto a held row that is not the last one is pinned: without a listener nothing is read
    /// (corpus:"LT TW Block Edge Tests"/GoToKeyInsideBlockControl), and the page's own triggers read the row as on any list
    /// (corpus:"LT PnG Refresh"/BW_GetRow2_FromRow3_InsideFirstWindow, `log-next`).
    pub(super) fn assume_move_over_loads(&mut self, st: &St, how: PageMethod, target: usize) {
        let pinned = how == PageMethod::Next && target + 1 < st.borrow().window.len() && self.own_listener_or_none(st);
        if !pinned {
            assume(Assumption::LastLongListCode);
        }
    }

    /// Whether the view has a row after the last one the client holds; no trigger runs and Rec is left as it was.
    fn row_follows_the_last_held(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(last) = st.borrow().window.last().map(|w| w.stored.clone()) else {
            return Ok(false);
        };
        let probe = Rc::new(RefCell::new(self.page_rec(st).borrow().clone()));
        probe.borrow_mut().fields = last.into();
        self.ret_used = true;
        let moved = self.record_op(RecordOp::Next, &probe, &mut [Value::Integer(1)])?;
        Ok(matches!(moved, Value::Integer(n) if n != 0))
    }

    /// GoToKey onto a held row of a page where nobody hears the current row (`moves_by_loads`): nothing is read (cell
    /// Find_45V_G5), but onto the last row held the client reads the next load (cells Plain_45V_G20 and Find_45V_G20 `19..40`).
    /// `None`: a list without the find triggers whose rows held answer without a read, or a view that ends with them.
    pub(super) fn go_to_key_by_loads(&mut self, st: &St, want: &[Value]) -> Result<Option<bool>, Signal> {
        let Some(target) = Self::held_row_at(st, want) else {
            return Ok(None);
        };
        let finds = self.declares(st, "onfindrecord");
        let loads = st.borrow().window.loads_on_at(target);
        if !(loads || finds)
            || self.current_record_listener(st) != CurrentListener::Nobody
            || !self.moves_by_loads(st)
            || (loads && !self.row_follows_the_last_held(st)?)
        {
            return Ok(None);
        }
        assume(Assumption::LastLongListCode);
        self.arrive_held(st, target)?;
        Ok(Some(true))
    }

    pub(super) fn go_to_key_in_client_rows(&mut self, st: &St, want: &[Value]) -> Result<Option<bool>, Signal> {
        if !self.current_record_heard(st)
            || !self.row_read_heard(st)
            || self.declares(st, "onfindrecord")
            || self.declares(st, "onnextrecord")
            || !self.is_list(st)
            || st.borrow().host.is_some()
            || st.borrow().cursor != Cursor::Row
            || st.borrow().draft
            || st.borrow().stale
            || !st.borrow().window.from_start
            || st.borrow().window.is_empty()
        {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let Some(origin) = st.borrow().window.iter().position(|w| Self::same_key(&w.key, &key)) else {
            return Ok(None);
        };
        let at_key = |s: &Self, i: usize| -> Option<bool> {
            super::rows::s_window_key(s, st, i).map(|k| Self::same_key(&k, want))
        };
        // A key equal to the first row the list stands on: the reads are not pinned, the generic move stays.
        if origin == 0 && at_key(self, 0) == Some(true) {
            return Ok(None);
        }
        let grows = self.grows_one_block(st)?;
        st.borrow_mut().window.by_last = false;
        // The row the list stood on; `None` once the scan of a block has dropped it because the table lost it.
        let mut origin = Some(origin);
        let mut found = false;
        if origin != Some(0) {
            // The First step: onto a gone first row of a block it is the First move (corpus PR 2470).
            let from = origin.unwrap_or(0);
            let gone_first = grows && !self.held_row_alive(st, 0)?;
            let rows = st.borrow().window.len();
            if gone_first
                && self
                    .moved_onto_deleted(st, PageMethod::First, from, 0, false)?
                    .is_some()
            {
                origin = Some(from - (rows - st.borrow().window.len()));
            } else {
                let r = self.arrive_held(st, 0);
                self.torn_down_on_error(st, r)?;
            }
            found = at_key(self, 0) == Some(true);
            self.sync_parts_on_scan_step(st, found)?;
        }
        let mut idx = 1;
        let mut gone_seen = false;
        while !found && idx < st.borrow().window.len() {
            // The key asked for was deleted by code after the list read it, and the cursor stands on the first row: the first step
            // of the scan is a move onto a gone row (corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_GoToKeyDeleted, corpus:"LT Y80 Gone Row Tests"/Y80_Moved_NoNew_GoToKeyDeleted
            // Y80_Moved_NoNew_GoToKeyDeleted); the scan goes on over the rows the page holds afterwards.
            if idx == 1 && origin == Some(0) && !gone_seen && at_key(self, 1) == Some(true) {
                gone_seen = self.moved_onto_deleted(st, PageMethod::Next, 0, 1, false)?.is_some();
                if gone_seen {
                    continue;
                }
            }
            // A held row the table no longer has: the scan steps over it as Next does (corpus PR 2470).
            if grows
                && !self.held_row_alive(st, idx)?
                && self.held_row_alive(st, idx - 1)?
                && self
                    .moved_onto_deleted(st, PageMethod::Next, idx - 1, idx, false)?
                    .is_some()
            {
                origin = match origin {
                    Some(o) if o == idx => None,
                    o => o.map(|o| o - usize::from(idx < o)),
                };
                continue;
            }
            // The end of the block is the end of the view: the scan asks no further. A gone last row held reaches this
            // only behind another gone row, which is not measured (assumption `list-moves-grow-one-block`): the refusal
            // of a gone row stays.
            if grows && idx + 1 == st.borrow().window.len() {
                if !self.held_row_alive(st, idx)? {
                    return gone_held_row();
                }
                if st.borrow().window.eof {
                    assume(Assumption::ListMovesGrowOneBlock);
                }
            }
            let r = self.arrive_held(st, idx);
            self.torn_down_on_error(st, r)?;
            found = at_key(self, idx) == Some(true);
            self.sync_parts_on_scan_step(st, found)?;
            idx += 1;
        }
        if found {
            return Ok(Some(true));
        }
        // A miss while the table has lost the row the list stood on: BC scans the rows a second time (not served,
        // assumption `list-moves-grow-one-block`), so the refusal of a gone row stays.
        let Some(origin) = origin else {
            return gone_held_row();
        };
        if grows && !self.held_row_alive(st, origin)? {
            return gone_held_row();
        }
        // A miss whose walk ended on the row the list stood on stays there without another move (pages/
        // corpus:"LT SU Refill Key Tests" Id_Filter_Refill `goto 1 outside` `No/4:R2;R2;C2;R3;R3;C3;R4;R4;C4;`).
        let last = st.borrow().window.len() - 1;
        // A miss of a block goes over the blank line back to the row the list stood on, with the last row held as the xRec
        // of its OnAfterGetCurrRecord (corpus PR 2470).
        if grows || (gone_seen && st.borrow().new_line) {
            if grows {
                assume(Assumption::ListMovesGrowOneBlock);
            }
            // The scan over the rows ends on the new-row line (Y80_Moved_All_GoToKeyDeleted `...R:40;R:40;C:40;N:0;C:0;R:10;R:10;C:10`).
            self.land_on_new_line(st)?;
            {
                let mut s = st.borrow_mut();
                s.draft = false;
                s.cursor = Cursor::Row;
                if grows {
                    // The reads after the blank line start over: OnAfterGetRecord sees a blank row as xRec.
                    s.agr_xrec = None;
                }
            }
            if grows {
                let left = st.borrow().window[last].stored.clone();
                self.set_xrec(st);
                let r = self.read_client_row_from(st, origin, false, Some(left));
                self.torn_down_on_error(st, r)?;
                return Ok(Some(false));
            }
        }
        if origin != last {
            let r = self.arrive_held(st, origin);
            self.torn_down_on_error(st, r)?;
        }
        Ok(Some(false))
    }
}
