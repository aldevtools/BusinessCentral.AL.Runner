//! The open of a list that reads rows above or before the row it lands on: a modal list landing on its last row reads up
//! (`read_rows_up_from_the_landed_last_row`), the first row above the window (`first_above_the_window`), the rows before the
//! first (`read_rows_before_the_first`). Called from `populate_window_in_view` in `rows.rs`.

use super::*;
use al_builtins::record_op::RecordOp;

impl Session {
    /// Whether the open read of the list is the one `read_rows_up_from_the_landed_last_row` models: a modal list (Page.RunModal with a
    /// record) without OnFindRecord and OnNextRecord, with OnAfterGetRecord and OnAfterGetCurrRecord, in a key other than the
    /// primary key, descending, that landed on the last row of its view with rows above it.
    pub(super) fn opens_on_the_last_row_reading_up(&mut self, st: &St) -> Result<bool, Signal> {
        if !st.borrow().modal || !st.borrow().open_read || !self.reads_once_more_in_its_key(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if rec.borrow().ascending {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        Ok(matches!(self.record_op(RecordOp::Next, &probe, &mut [Value::Integer(-1)])?, Value::Integer(n) if n != 0))
    }

    /// The open read of a modal list in a key other than the primary key, descending, with OnAfterGetRecord and
    /// OnAfterGetCurrRecord, that lands on the last row of its view (a blank record handed to Page.RunModal, `=><`): the client
    /// reads that row and then the rows above it, up to 20, then the row three times before OnAfterGetCurrRecord (corpus master
    /// 930653fe, corpus:"LT WD Modal GoToKey Desc"/WD_ModalGoToKey_Descending_Last `opening log`
    /// `R:D01,R:D02,...,R:D21,R:D01,R:D01,R:D01,C:D01` for 30 rows, corpus:"LT WD Modal GoToKey Desc"/WD_ModalGoToKey_Descending_FiveRows `R:D01,...,R:D05,
    /// R:D01,R:D01,R:D01,C:D01`; al-runner issue 6363). The client then holds those rows, the cursor on the last one.
    pub(super) fn read_rows_up_from_the_landed_last_row(
        &mut self,
        st: &St,
        mut keys: Vec<crate::pages::WindowRow>,
        start: Vec<Value>,
    ) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let mut above = Vec::new();
        while above.len() < Self::WINDOW && self.nav_next(st, -1)? {
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            above.push(crate::pages::WindowRow {
                key,
                stored,
                shown: rec.borrow().fields.to_vec(),
            });
        }
        self.ret_used = true;
        self.record_op(RecordOp::Get, &rec, &mut start.clone())?;
        for _ in 0..3 {
            self.page_trigger(st, "onaftergetrecord", vec![])?;
        }
        let shown = rec.borrow().fields.clone();
        let stored = keys[0].stored.clone();
        keys[0].shown = shown.into_vec();
        self.set_xrec_fields(st, stored);
        above.reverse();
        above.extend(keys);
        let at = (rec.borrow().key, rec.borrow().ascending);
        let mut s = st.borrow_mut();
        s.window = above;
        s.reads_once_more_in = Some(at);
        s.read_up_from_last = ReadUpFromLast::Opened;
        Ok(())
    }

    /// The open read of a descending find list with OnAfterGetCurrRecord whose first row read is the last of the view: the client
    /// asks OnNextRecord(-1) and reads each row above, at most a window of 20 (no OnNextRecord(-1) after the 20th), then reads the
    /// row it opened on, asks OnFindRecord(`=`) and reads it again; OnAfterGetCurrRecord follows (misc/lt-probes-needed-6/
    /// corpus:"LT PnF Find List Moves"/FindList_Descending_3Rows `F(=><);R1;N(1);N(-1);R2;N(-1);R3;N(-1);R1;F(=);R1;C`, corpus:"LT PnF Find List Moves"/FindList_Descending_25Rows
    /// _25Rows `...;R20;N(-1);R21;R1;F(=);R1;C`). The window holds the rows in client order, the cursor on its last row.
    pub(super) fn read_rows_up_from_the_last(
        &mut self,
        st: &St,
        forward: Vec<crate::pages::WindowRow>,
    ) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let mut above = Vec::new();
        let mut whole = true;
        if self.nav_next(st, -1)? {
            loop {
                let key = self.row_key(&rec)?;
                let stored = rec.borrow().fields.to_vec();
                self.populate_current(st)?;
                above.push(crate::pages::WindowRow {
                    key,
                    stored,
                    shown: rec.borrow().fields.to_vec(),
                });
                if above.len() == Self::WINDOW {
                    whole = false;
                    break;
                }
                if !self.nav_next(st, -1)? {
                    break;
                }
            }
        }
        let first = forward[0].clone();
        rec.borrow_mut().fields = first.stored.clone().into();
        // A view of one row: nothing above it, so the row is not read again before `=` (corpus:"LT PnF Find List Moves"/PW_FindList_Descending_1Rows
        // PW_FindList_Descending_1Rows `F(=><);R1;N(1);N(-1);F(=);R1;C`; two rows read it again, corpus:"LT PnF Find List Moves"/PW_FindList_Descending_2Rows).
        if !above.is_empty() {
            self.populate_current(st)?;
        }
        self.nav_find(st, "=")?;
        above.reverse();
        above.extend(forward);
        {
            let mut s = st.borrow_mut();
            s.window = above;
            s.window_read_up = true;
            s.window_whole = whole;
            s.view_read_to_end = true;
        }
        self.page_trigger(st, "onaftergetrecord", vec![])?;
        let shown = rec.borrow().fields.clone();
        let mut s = st.borrow_mut();
        if let Some(last) = s.window.last_mut() {
            last.shown = shown.into_vec();
        }
        drop(s);
        self.set_xrec_fields(st, first.stored);
        Ok(())
    }

    /// `First` on a descending find list whose window was read up from its last row (see `read_rows_up_from_the_last`) and
    /// holds a full block: the client reads the top row it holds again, then asks OnNextRecord(-1) and reads each row above until
    /// it answers 0, asks OnFindRecord(`=`) for the top row and reads it again (testpage/PnF06FindListMoves.al:318
    /// FindList_Descending_25Rows `desc25_first` = `R21;N(-1);R22;...;R25;N(-1);F(=);R25;C`). When there is no row above, the top
    /// row is read once more before `=` (:404 PW_FindList_Descending_21Rows `desc21_first` = `R21;N(-1);R21;F(=);R21;C`). A second
    /// full block is refused.
    pub(super) fn first_above_the_window(&mut self, st: &St) -> Result<Option<bool>, Signal> {
        let before = self.xrec_before_move(st);
        let rec = self.page_rec(st);
        let top = st.borrow().window[0].stored.clone();
        rec.borrow_mut().fields = top.into();
        self.populate_current(st)?;
        let mut new_rows = Vec::new();
        while self.nav_next(st, -1)? {
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            new_rows.push(crate::pages::WindowRow {
                key,
                stored,
                shown: rec.borrow().fields.to_vec(),
            });
            if new_rows.len() == Self::WINDOW {
                return unsupported(
                    "First on a descending list with a second full block of rows above the window (not pinned)",
                );
            }
        }
        if new_rows.is_empty() {
            self.populate_current(st)?;
        }
        new_rows.reverse();
        {
            let mut s = st.borrow_mut();
            new_rows.append(&mut s.window);
            s.window = new_rows;
            s.window_whole = true;
        }
        self.nav_find(st, "=")?;
        self.populate_current(st)?;
        let shown = rec.borrow().fields.clone();
        if let Some(w) = st.borrow_mut().window.first_mut() {
            w.shown = shown.into_vec();
        }
        self.current_record_trigger(st, before)?;
        Ok(Some(true))
    }

    /// `First` on a descending find list without row triggers whose open read stopped a full window above the row it opened on
    /// (`PageState::window_top_unread`): the client steps on up from the top row it holds, with OnNextRecord(-1) when the page
    /// declares it, until that answers 0, and asks the page nothing else (testpage/PnF06FindListMoves.al:1248
    /// RK_DescKind_FindNext_25Rows `first = Yes|49|N(-1)=-1:43;N(-1)=-1:45;N(-1)=-1:47;N(-1)=-1:49;N(-1)=0:49;`, _21Rows
    /// `first = Yes|41|N(-1)=0:41;`; :1137 RK_DescKind_Find_25Rows `first = Yes|49|`, AL Runner issue 5739). The walk, Last and the
    /// walk back then ask nothing. A second full window above is not pinned.
    pub(super) fn first_above_the_find_list_window(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let top = st.borrow().window[0].stored.clone();
        rec.borrow_mut().fields = top.into();
        let mut new_rows = Vec::new();
        while self.nav_next(st, -1)? {
            if new_rows.len() == Self::WINDOW {
                return unsupported(
                    "First on a descending find list with a second full window of rows above the open read (not pinned)",
                );
            }
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            new_rows.push(crate::pages::WindowRow {
                key,
                stored,
                shown: rec.borrow().fields.to_vec(),
            });
        }
        new_rows.reverse();
        let mut s = st.borrow_mut();
        new_rows.append(&mut s.window);
        s.window = new_rows;
        s.window_whole = true;
        s.window_top_unread = false;
        let shown = s.window[0].shown.clone();
        let stored = s.window[0].stored.clone();
        drop(s);
        rec.borrow_mut().fields = shown.into();
        self.set_xrec_fields(st, stored);
        Ok(true)
    }

    /// The end of the open read of a list with OnFindRecord, OnNextRecord and OnAfterGetRecord (no OnAfterGetCurrRecord) whose
    /// view ended inside the window and whose OnNextRecord(-1) from the first row read answered a step: the client reads each
    /// row it steps back to and asks OnNextRecord(-1) again until it answers 0; the cursor stays on the row read first, and the
    /// rows the client holds now start at the first row of the view (corpus:"LT AI List Navigation Order"/OpenOnRow_SetPositionInOnOpenPage
    /// OpenOnRow_SetPositionInOnOpenPage `...;R:R1006;N:1=0;R:R1004;N:-1=-1;R:R1003;N:-1=-1;R:R1002;N:-1=-1;R:R1001;N:-1=0`,
    /// `current` R1004, `first_log` empty). `forward` holds the rows read from the cursor on. Pinned for a page of its own with 6
    /// rows; a part, and more rows than a window in all, are refused.
    ///
    /// `full`: the first window was full. A page of its own and a part step back the same way over the rows above it
    /// (corpus:"LT AI List Paging Order"/PageRun_RecordOnTenthOfForty_Nav, corpus:"LT AI List Paging Order"/OpenOnRow_TenthOfForty_Pos: 20 rows from R1010, 9 rows
    /// above; corpus:"LT PnF Find List Moves"/SF_DayHost_RunWithFilter_OpensPart). A step back that reaches a window of rows
    /// above stops there and asks no more: pinned for a page of its own (corpus:"LT AI List Paging Order"/PageRun_RecordOnThirtiethOfSixty_Nav,
    /// `open` ends `N:-1=-1;R:R1010`), not for a part (assumption list-open-full-window-rows-before, corpus PR 1823
    /// WD_DayHost_RunModal_PartOpensOnDayThirty_StepsBackTwentyRows). Moves on the rows it then holds: `held_above.rs`.
    pub(super) fn read_rows_before_the_first(
        &mut self,
        st: &St,
        forward: Vec<crate::pages::WindowRow>,
        full: bool,
    ) -> Result<(), Signal> {
        // A ListPart with a full first window reads as a page of its own (corpus:"LT PnF Find List Moves"/SF_DayHost_RunWithFilter_OpensPart
        // SF_DayHost_RunWithFilter_OpensPart; al-runner issue 5887); so does the read of a part's refill from its host's control,
        // whatever its window (`part_refill_from_host.rs`).
        let refill = matches!(
            st.borrow().host_refill,
            crate::pages::part_refill_from_host::HostRefill::Reading
        );
        if st.borrow().host.is_some() && !full && !refill {
            return unsupported(
                "the open read of a part with OnFindRecord and OnNextRecord that has rows before the first one read (not pinned)",
            );
        }
        let rec = self.page_rec(st);
        let mut before = Vec::new();
        let mut stopped = false;
        loop {
            if !full && !refill && before.len() + forward.len() >= Self::WINDOW {
                return unsupported(
                    "the open read of a list that steps back over more rows than a window holds (not pinned)",
                );
            }
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            before.push(crate::pages::WindowRow {
                key,
                stored,
                shown: rec.borrow().fields.to_vec(),
            });
            // The refill's step back stops there after a short first window too (PartRefillFromHostVariable.al
            // RunModal_LengthTwoOnDayHundredOf120_FewRowsAfterFullWindowBefore: 10 rows, then 20 back, `...;R61;`).
            if (full || refill) && before.len() == Self::WINDOW {
                if st.borrow().host.is_some() && !refill {
                    al_builtins::assumptions::assume(
                        al_builtins::assumptions::Assumption::ListOpenFullWindowRowsBefore,
                    );
                }
                stopped = true;
                break;
            }
            if !self.nav_next(st, -1)? {
                break;
            }
        }
        before.reverse();
        let first = forward[0].clone();
        rec.borrow_mut().fields = first.shown.into();
        self.set_xrec_fields(st, first.stored);
        before.extend(forward);
        let mut s = st.borrow_mut();
        let triggers_at_open = s.triggers_run;
        s.window_held_above = full.then_some(HeldAbove {
            rows: before.len(),
            stopped,
            triggers_at_open,
            stepped_up: false,
            at_end: false,
            top_read_last: true,
            previous_on_top_row: None,
            update_asked: false,
        });
        s.window = before;
        Ok(())
    }
}
