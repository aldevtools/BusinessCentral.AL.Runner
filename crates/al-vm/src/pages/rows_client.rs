//! The reads of a move onto a row the client holds (`read_client_row`), split out of rows.rs.

use super::*;
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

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
            return unsupported("a move onto a row the client holds that the table no longer has (not pinned)");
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
        // The same on every host whose view a landing holds, whatever its other triggers (probe 8230, WorksheetLandingTriggers.al
        // Cell_W_n___drop, Cell_Wf____drop, Cell_Wfn___drop, Cell_Df____drop, Cell_Dfn___drop, Cell_Lfn___drop `nextlog`,
        // `firstlog` = `-`).
        if !self.declares(st, "onaftergetcurrrecord")
            && (self.declares(st, "onaftergetrecord")
                || self.filtered_find_list_without_row_triggers(st)
                || st.borrow().landing_holds_view)
        {
            let shown = st.borrow().window[target].shown.clone();
            rec.borrow_mut().fields = shown.into();
            self.set_xrec(st);
            return Ok(());
        }
        self.reread_held_row(st, target)?;
        self.populate_current_pair_first(st)?;
        if self.declares(st, "onfindrecord") {
            self.nav_find(st, "=")?;
        }
        self.populate_current(st)?;
        if once_more {
            self.populate_current(st)?;
        }
        let shown = rec.borrow().fields.clone();
        if let Some(w) = st.borrow_mut().window.get_mut(target) {
            w.shown = shown.into_vec();
        }
        self.current_record_trigger(st, before)
    }

    /// OnFindRecord(`=`) belongs to the OnAfterGetCurrRecord that ends an arrival on a row: a host with both is asked it
    /// first. A host with OnAfterGetRecord too is asked by its window read (`populate_window`) or by `read_client_row_in`; here
    /// the host without it, at every arrival (`arrive`): at a plain open (probe 8230, WorksheetLandingTriggers.al
    /// Cell_Df__c_drop `open` = `H.Find:=><;H.Find:=;H.AGCR:1;`) and on the first row of a landing (Cell_Wf__c_drop,
    /// Cell_Wfn_c_drop, Cell_Df__c_drop `log2` = `H.Find:-;H.Find:=;H.AGCR:1;`; assumption `testfilter-eq-text-open-edit`).
    pub(super) fn find_before_current_record(&mut self, st: &St) -> Result<(), Signal> {
        if self.declares(st, "onfindrecord")
            && self.declares(st, "onaftergetcurrrecord")
            && !self.declares(st, "onaftergetrecord")
        {
            self.find_eq_before_current_record(st)?;
        }
        Ok(())
    }

    /// OnFindRecord(`=`) of the host, asked before its OnAfterGetCurrRecord on an arrival (the rule of `find_before_current_record`).
    pub(super) fn find_eq_before_current_record(&mut self, st: &St) -> Result<(), Signal> {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TestfilterEqTextOpenEdit);
        self.nav_find(st, "=")?;
        Ok(())
    }

    /// Whether `how` is a move the rows a landing holds answer (`PageState::landing_holds_view`): Next onto a held row, or
    /// First from a row below the first. The arrival is `read_client_row_in`: no OnAfterGetCurrRecord, nothing; with it,
    /// OnAfterGetRecord, OnFindRecord(`=`), OnAfterGetRecord (each when declared), then OnAfterGetCurrRecord (probe 8230,
    /// WorksheetLandingTriggers.al Cell_W_n_c_drop `nextlog` = `H.AGCR:2;`, Cell_Wf__c_drop, Cell_Wfn_c_drop, Cell_Df__c_drop
    /// `H.Find:=;H.AGCR:2;`, Cell_W__ac_drop `H.AGR:2;H.AGR:2;H.AGCR:2;`, Cell_Wf_ac_drop, Cell_Wfnac_drop
    /// `H.AGR:2;H.Find:=;H.AGR:2;H.AGCR:2;`; assumption `testfilter-eq-text-open-edit`). Last, Previous, First on the first row
    /// and Next on the last row are not measured there and keep the move they had.
    pub(super) fn landed_view_move(&mut self, st: &St, how: PageMethod) -> Result<bool, Signal> {
        if !st.borrow().landing_holds_view || st.borrow().cursor != Cursor::Row {
            return Ok(false);
        }
        let key = self.row_key(&self.page_rec(st))?;
        let s = st.borrow();
        let Some(at) = s.window.iter().position(|w| Self::same_key(&w.key, &key)) else {
            return Ok(false);
        };
        let last = at + 1 == s.window.len();
        drop(s);
        Ok(match how {
            PageMethod::Next => !last || self.landing_ends_on_new_line(st),
            PageMethod::First => at > 0,
            _ => false,
        })
    }

    /// First from the blank line the walk of `landing_ends_on_new_line` reached: the first row the landing holds, read as an arrival
    /// from the client's rows (probe 8230 rule 2, WorksheetLandingTriggers.al Cell_Wfn___drop_unch_r3 `firstlog` = `-`,
    /// Cell_Wfnac_drop_unch_r3 `H.AGR:3;H.Find:=;H.AGR:3;H.AGCR:3;`; assumption `testfilter-eq-text-open-edit`).
    pub(super) fn first_off_landed_new_line(&mut self, st: &St) -> Result<bool, Signal> {
        {
            let mut s = st.borrow_mut();
            s.draft = false;
            s.cursor = Cursor::Row;
        }
        self.read_client_row(st, 0)?;
        Ok(true)
    }

    /// Whether Next from the last row onto the new-row line asks a host with OnNextRecord that is no Worksheet: only the temporary
    /// Worksheet is pinned (`C:;`), so this walk is refused (`NEW_LINE_WITH_NEXT_RECORD`).
    pub(super) fn next_onto_line_unpinned(&self, st: &St) -> bool {
        st.borrow().new_line && self.declares(st, "onnextrecord") && !self.is_worksheet(st)
    }

    /// Whether the rows a landing holds end on the blank line of a Worksheet: Next from the last row goes onto it and asks the host
    /// nothing, whichever triggers it declares (probe 8230 rule 2, WorksheetLandingTriggers.al Cell_Wfn___drop_unch_r3,
    /// Cell_Wfnac_drop_unch_r3 `nextlog` = `-`; assumption `testfilter-eq-text-open-edit`). A List keeps its own end.
    pub(super) fn landing_ends_on_new_line(&self, st: &St) -> bool {
        let s = st.borrow();
        s.landing_holds_view && s.new_line && self.is_worksheet(st)
    }

    pub(super) fn go_to_key_in_client_rows(&mut self, st: &St, want: &[Value]) -> Result<Option<bool>, Signal> {
        if !self.declares(st, "onaftergetcurrrecord")
            || !self.declares(st, "onaftergetrecord")
            || self.declares(st, "onfindrecord")
            || self.declares(st, "onnextrecord")
            || !self.is_list(st)
            || st.borrow().host.is_some()
            || st.borrow().cursor != Cursor::Row
            || st.borrow().draft
            || st.borrow().stale
            || !st.borrow().window_from_start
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
        let mut found = false;
        if origin != 0 {
            let r = self.arrive_held(st, 0);
            self.torn_down_on_error(st, r)?;
            found = at_key(self, 0) == Some(true);
        }
        let mut idx = 1;
        let mut gone_seen = false;
        while !found && idx < st.borrow().window.len() {
            // The key asked for was deleted by code after the list read it, and the cursor stands on the first row: the first step
            // of the scan is a move onto a gone row (corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_GoToKeyDeleted, corpus:"LT Y80 Gone Row Tests"/Y80_Moved_NoNew_GoToKeyDeleted
            // Y80_Moved_NoNew_GoToKeyDeleted); the scan goes on over the rows the page holds afterwards.
            if idx == 1 && origin == 0 && !gone_seen && at_key(self, 1) == Some(true) {
                gone_seen = self.moved_onto_deleted(st, PageMethod::Next, 0, 1, false)?.is_some();
                if gone_seen {
                    continue;
                }
            }
            let r = self.arrive_held(st, idx);
            self.torn_down_on_error(st, r)?;
            found = at_key(self, idx) == Some(true);
            idx += 1;
        }
        // A miss whose walk ended on the row the list stood on stays there without another move (pages/
        // corpus:"LT SU Refill Key Tests" Id_Filter_Refill `goto 1 outside` `No/4:R2;R2;C2;R3;R3;C3;R4;R4;C4;`).
        let last = st.borrow().window.len() - 1;
        if !found && gone_seen && st.borrow().new_line {
            // The scan over the rows ends on the new-row line (Y80_Moved_All_GoToKeyDeleted `...R:40;R:40;C:40;N:0;C:0;R:10;R:10;C:10`).
            self.land_on_new_line(st)?;
            let mut s = st.borrow_mut();
            s.draft = false;
            s.cursor = Cursor::Row;
        }
        if !found && origin != last {
            let r = self.arrive_held(st, origin);
            self.torn_down_on_error(st, r)?;
        }
        Ok(Some(found))
    }
}
