//! GoToKey and GoToRecord on lists whose client walks to the key row by row: a list with OnAfterGetCurrRecord only, and the lists
//! that serve their rows from OnFindRecord and OnNextRecord with a full first window of rows.

use super::*;
use al_builtins::page_op::PageMethod;

impl Session {
    /// What GoToKey and GoToRecord answer for a key `page_go_to_key` did not find, whatever made it a miss (no row has the key, a
    /// lowercase text for a Code field, a value of another type). With the result used: false. With the result unused the row
    /// error: on a part (corpus:"Test TestPart" TestPart_GoToKey_ErrorsForAMissingKeyWhenTheReturnIsDiscarded), and
    /// on a list page (al-runner issue 7412; corpus:"LT K12 Page Run Filters"/Y7412_Run0_StatementForm: a list
    /// without triggers run by Page.Run(0, Rec), the three rows outside the record's filters each `error:The row does not exist
    /// on the TestPage.|TestRowNotFound`; corpus:"LT P82 TestPage"/Navigation_GoToKey `wrong-type` on a list). The same for GoToRecord and
    /// GoToKey on a row the list's OnFindRecord and OnNextRecord skip, and for a key no row has (al-runner issue 7409;
    /// corpus:"LT K12 GoTo Skipped Row"/Y7409_StatementForm_HiddenAndShownRow).
    pub(super) fn go_to_key_miss(&self, st: &St, result_used: bool) -> Result<Value, Signal> {
        self.refuse_statement_miss_off_list(st, result_used)?;
        if result_used {
            return Ok(Value::Boolean(false));
        }
        Err(row_not_found())
    }

    /// A page that is neither a list nor a part (a Card, a Document) is pinned for a miss whose result is used only
    /// (corpus:"W1 Nav Tests"/GoToKey_Card_WhichRowsAreRead `goto_99_miss` `No ... id=4`). Whether the statement form
    /// raises the row error there, as it does on a list, nothing pins: refused, before the walk back to the row it started from.
    pub(super) fn refuse_statement_miss_off_list(&self, st: &St, result_used: bool) -> Result<(), Signal> {
        if result_used || st.borrow().host.is_some() || self.is_list(st) {
            return Ok(());
        }
        unsupported(
            "GoToKey, GoToRecord or the move back of a Find...Field call, as a statement for a key no row has, on a page that is neither a list nor a part (not pinned)",
        )
    }

    /// GoToKey on a list that declares OnAfterGetCurrRecord and no OnAfterGetRecord: from a row other than the first the client goes to the
    /// first row, then steps on row by row until the key is there, each arrival one current-record read; standing on the first row it
    /// does not read that row again (testpage/ListRowsWindow.al:GoToKeyLastThenRow2_OnlyCurr41Rows `C2;...;C41`, then
    /// back to row 2: `C1;C2`). A key the list does not hold walks every row the same way and then moves back to the row it started
    /// from, one more read unless that is the last row; the answer is false, and with the result unused the row error
    /// (corpus:"LT Y61 GoToKey Edges"/G613_Current_Miss_FromFirstRow `C:002;C:003;C:001`, corpus:"LT Y61 GoToKey Edges"/G613_Current_Miss_FromLaterRow
    /// G613_Current_Miss_FromLaterRow `C:001;C:002;C:003` from the last row and `C:001;C:002;C:003;C:002` from row 2, corpus:"LT Y61 GoToKey Edges"/G613_Current_Miss_OneRow one row:
    /// nothing read, corpus:"LT Y61 GoToKey Edges"/G613_Current_Temp_GoToRecord_HitAndMiss a temporary source). A key equal to the row the cursor stands on (not the first) is not pinned.
    ///
    /// Standing on the first row it holds, a key it does not find, because the test stored a row before that row while the page was
    /// open (corpus:"LT Y65 GTR Tests"/Y65_GoToRecord_GetCurrRecord `test inserts A, no action` `on B |error:...|
    /// TestRowNotFound|now B`), also takes the walk above; the reads of that miss are not pinned (assumption action-inserted-rows-held).
    pub(super) fn go_to_key_current_only(
        &mut self,
        st: &St,
        want: &[Value],
        result_used: bool,
    ) -> Result<Option<bool>, Signal> {
        if !self.declares(st, "onaftergetcurrrecord")
            || self.declares(st, "onaftergetrecord")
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
        let cur = self.row_key(&rec)?;
        let on_first = st.borrow().window.first().is_some_and(|w| Self::same_key(&w.key, &cur));
        if Self::same_key(&cur, want) && !on_first {
            return Ok(None);
        }
        let origin_fields = rec.borrow().fields.clone();
        let mut found = false;
        let mut at = true;
        if !on_first {
            at = self.nav_find(st, "-")?;
            if at {
                st.borrow_mut().cursor = Cursor::Row;
                let r = self.arrive(st);
                self.torn_down_on_error(st, r)?;
                found = Self::same_key(&self.row_key(&rec)?, want);
            }
        }
        while at && !found {
            at = self.nav_next(st, 1)?;
            if !at {
                break;
            }
            let r = self.arrive(st);
            self.torn_down_on_error(st, r)?;
            found = Self::same_key(&self.row_key(&rec)?, want);
            if !found {
                self.sync_parts_stepped(st)?;
            }
        }
        if !found {
            if !Self::same_key(&self.row_key(&rec)?, &cur) {
                rec.borrow_mut().fields = origin_fields;
                let r = self.arrive(st);
                self.torn_down_on_error(st, r)?;
            }
            if !result_used {
                return Err(row_not_found());
            }
            return Ok(Some(false));
        }
        Ok(Some(true))
    }

    /// A list that serves its rows from OnFindRecord and holds its whole view goes to a row it
    /// holds as a move does (corpus:"PC Reads Probe"/FindList_OnFindRecordAndOnNextRecord
    /// `gotokey_2`, a table of 3 rows).
    pub(super) fn go_to_key_find_list_held(
        &mut self,
        st: &St,
        want: &[Value],
        result_used: bool,
    ) -> Result<Option<bool>, Signal> {
        let rec = self.page_rec(st);
        if self.declares(st, "onfindrecord")
            && self.declares(st, "onaftergetrecord")
            && self.is_list(st)
            && st.borrow().cursor == Cursor::Row
            && !st.borrow().draft
            && !st.borrow().stale
        {
            let held = {
                let s = st.borrow();
                s.window
                    .short_from_start()
                    .then(|| s.window.iter().position(|w| Self::same_key(&w.key, want)))
                    .flatten()
            };
            if let Some(at) = held {
                // With OnAfterGetCurrRecord the client steps from the first row to the key one move at a time (pages/lt-ai-list-
                // corpus:"LT AI List Navigation Order"/GoToRecord_BeforeAnyNavigation_NavCurr `R:R1002;F:==Yes;R:R1002;C:R1002;R:R1003;
                // ...;C:R1004`). Pinned from the first row onto a later one; from another row not. Onto the first row while
                // standing on it the row is read as by a move (not pinned, kept as before: corpus:"ALT Page Update Gone Test"/List_DeletedByAction_PassThroughFind_OnlyRow
                // List_DeletedByAction_PassThroughFind_OnlyRow does not observe those reads).
                if self.declares(st, "onaftergetcurrrecord") && at > 0 {
                    let cur = self.row_key(&rec)?;
                    let on_first = st.borrow().window.first().is_some_and(|w| Self::same_key(&w.key, &cur));
                    if !on_first {
                        return unsupported(
                            "GoToKey on a find list with OnAfterGetCurrRecord from a row other than the first (the reads are not pinned)",
                        );
                    }
                    for i in 1..=at {
                        self.read_client_row(st, i)?;
                    }
                    return Ok(Some(true));
                }
                self.read_client_row(st, at)?;
                return Ok(Some(true));
            }
            if let Some(found) = self.go_to_key_past_a_full_find_window(st, want)? {
                return Ok(Some(found));
            }
            if let Some(found) = self.go_to_key_find_list_curr(st, want, result_used)? {
                return Ok(Some(found));
            }
            // Other shapes with a full window of rows: what the client asks the page for is not pinned.
            if st.borrow().window.holds_a_load() {
                return unsupported(
                    "GoToKey on a list that serves its rows from OnFindRecord, with a full window of rows (the rows the client asks for are not implemented)",
                );
            }
        }
        Ok(None)
    }

    /// GoToKey for a key past a full window of a list with OnFindRecord, OnNextRecord and OnAfterGetRecord (no OnAfterGetCurrRecord)
    /// that holds its first 20 rows: the client reads the last two rows it holds again, without asking the page, then asks
    /// OnNextRecord(1) and reads each row after them to the end of the view; the cursor lands on the key without another read
    /// (corpus:"LT AI List Paging Order"/Paging_GoToKey_Nav `R:R1019;R:R1020;N:1=1;R:R1021;...;R:R1025;N:1=0`, 25
    /// rows). The walk on from there asks nothing (corpus:"LT AI List Paging Order"/Paging_GoToKeyThenWalk_Nav). A second full block and a key the view does
    /// not have are refused (not pinned). `None` when the page or its window is not of that kind.
    pub(super) fn go_to_key_past_a_full_find_window(
        &mut self,
        st: &St,
        want: &[Value],
    ) -> Result<Option<bool>, Signal> {
        let shape = {
            let s = st.borrow();
            s.host.is_none() && s.window.one_load_from_start() && !s.window.whole
        };
        if !shape
            || !self.declares(st, "onnextrecord")
            || self.declares(st, "onaftergetcurrrecord")
            || self.in_window(st, want)
        {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        for i in load_size() - 2..load_size() {
            let stored = st.borrow().window[i].stored.clone();
            rec.borrow_mut().fields = stored.into();
            self.populate_current(st)?;
            let shown = rec.borrow().fields.clone();
            st.borrow_mut().window[i].shown = shown.into_vec();
        }
        let mut new_rows = 0;
        while self.nav_next(st, 1)? {
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            let shown = rec.borrow().fields.to_vec();
            st.borrow_mut()
                .window
                .push(crate::pages::WindowRow { key, stored, shown });
            new_rows += 1;
            if is_a_load(new_rows) {
                return unsupported(
                    "GoToKey past a second full block of rows of a find list (the reads are not pinned)",
                );
            }
        }
        {
            let mut s = st.borrow_mut();
            s.window.eof = true;
            s.window.whole = true;
            s.window.read_to_end = true;
        }
        let at = st.borrow().window.iter().position(|w| Self::same_key(&w.key, want));
        let Some(at) = at else {
            return unsupported(
                "GoToKey for a key a find list does not hold, past a full window (the reads are not pinned)",
            );
        };
        let shown = st.borrow().window[at].shown.clone();
        rec.borrow_mut().fields = shown.into();
        self.set_xrec(st);
        Ok(Some(true))
    }
    /// GoToKey / GoToRecord on a list with OnFindRecord, OnNextRecord, OnAfterGetRecord and OnAfterGetCurrRecord that holds a full
    /// first window of rows (the shape of Item List): from the first row the client steps to the next rows one move at a time
    /// (`R:x;F:==Yes;R:x;C:x`); arriving on the last row it holds it first reads that row and the rest of the view with
    /// OnNextRecord(1) (`R:R020;N:1=1;R:R021;...;R:R030;N:1=0`), then moves on. From another row the walk starts with a move to the
    /// first row; a key the view does not have walks every row and goes back to the row it started from and answers false. Pinned for 30
    /// rows by testpage/Y41GoToKeyFindListCurr.al:157 GK_FindList_Curr_PastWindow_GoToRecord, :178 _GoToKey, :199
    /// _LastRow, :213 _Missing, :227 _FromOtherRow (the second walk), :253 _ThenNext, and by pages/lt-y61-page-probes/
    /// corpus:"LT Y61 GoToKey Edges": corpus:"LT Y61 GoToKey Edges"/G613_Find_45Rows_KeyInSecondBlock a key in the second block of 45 rows (arriving on row 20 reads one full block of 20 more rows,
    /// `R:020;N:1=1;R:021;...;R:040`), corpus:"LT Y61 GoToKey Edges"/G613_Find_25Rows_KeyIsFirstRow the first row while standing on it reads nothing and from row 10 is one move, corpus:"LT Y61 GoToKey Edges"/G613_Find_25Rows_KeyIsCurrentRow_NotFirst the
    /// current row (not the first) walks from the first row, corpus:"LT Y61 GoToKey Edges"/G613_Find_25Rows_Miss_FromLaterRow a miss from row 10 walks back to row 10 (`...;R:010;F:==Yes;R:010;
    /// C:010`), and with the result unused raises the row error after the same walk over the view now held whole; a third block of
    /// rows and views of exactly 20 and 40 rows read the same way (corpus:"LT Y72 Find Pages Edges"). `None` when the page or its window is not of
    /// that kind.
    pub(super) fn go_to_key_find_list_curr(
        &mut self,
        st: &St,
        want: &[Value],
        result_used: bool,
    ) -> Result<Option<bool>, Signal> {
        let shape = {
            let s = st.borrow();
            s.host.is_none() && s.cursor == Cursor::Row && !s.draft && !s.stale && s.window.a_load_or_more_from_start()
        };
        let triggers = [
            "onfindrecord",
            "onnextrecord",
            "onaftergetrecord",
            "onaftergetcurrrecord",
        ];
        if !shape || !self.is_list(st) || !triggers.iter().all(|t| self.declares(st, t)) {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let cur = self.row_key(&rec)?;
        let Some(origin) = st.borrow().window.iter().position(|w| Self::same_key(&w.key, &cur)) else {
            return Ok(None);
        };
        let first_is_want = Self::same_key(&st.borrow().window[0].key, want);
        if first_is_want && origin == 0 {
            return Ok(Some(true));
        }
        let mut found = false;
        if origin != 0 {
            let r = self.arrive_held(st, 0);
            self.torn_down_on_error(st, r)?;
            found = first_is_want;
        }
        let mut idx = 1;
        // Arriving on the last row held reads the next block of up to 20 rows, the third and later blocks too, and a view of exactly
        // 20 or 40 rows reads `N:1=0` there (corpus:"LT Y72 Find Pages Edges"/FindList_GoToKey_ThirdBlock, corpus:"LT Y72 Find Pages Edges"/FindList_GoToKey_ThirdBlock_FromSecondBlock
        // _FromSecondBlock, corpus:"LT Y72 Find Pages Edges"/FindList_GoToKey_Exactly20 _Exactly20, corpus:"LT Y72 Find Pages Edges"/FindList_GoToKey_Exactly40 _Exactly40, corpus:"LT Y72 Find Pages Edges"/FindList_GoToKey_Exactly21 _Exactly21, corpus:"LT Y72 Find Pages Edges"/FindList_GoToKey_ThirdBlock_Missing _ThirdBlock_Missing).
        while !found && idx < st.borrow().window.len() {
            let r = self.arrive_held(st, idx);
            self.torn_down_on_error(st, r)?;
            found = Self::same_key(&st.borrow().window[idx].key, want);
            idx += 1;
        }
        if !found {
            let r = self.arrive_held(st, origin);
            self.torn_down_on_error(st, r)?;
            if !result_used {
                return Err(row_not_found());
            }
        }
        Ok(Some(found))
    }

    /// Whether a move on a list that holds more than its first window of rows, not its whole view, is not pinned (`move_in_client_rows`
    /// leaves it to the generic move). Pinned: Next between rows held below the second block of a find list with OnFindRecord,
    /// OnNextRecord, OnAfterGetRecord and OnAfterGetCurrRecord, after a GoToKey walked into it (pages/lt-y61-page-probes/
    /// corpus:"LT Y61 GoToKey Edges"/G613_Find_45Rows_KeyInSecondBlock `next log` = `R:034;F:==Yes;R:034;C:034`). Next onto the last row held
    /// (which reads another block) and the other moves are not.
    pub(super) fn window_past_first_block_unpinned(&mut self, st: &St, how: PageMethod) -> Result<bool, Signal> {
        let past = {
            let s = st.borrow();
            s.window.holds_over_a_load() && !s.window.whole && !s.window_read_up
        };
        let triggers = [
            "onfindrecord",
            "onnextrecord",
            "onaftergetrecord",
            "onaftergetcurrrecord",
        ];
        if !past
            || how != PageMethod::Next
            || st.borrow().host.is_some()
            || !triggers.iter().all(|t| self.declares(st, t))
        {
            return Ok(past);
        }
        let key = self.row_key(&self.page_rec(st))?;
        let s = st.borrow();
        let at = s.window.iter().position(|w| Self::same_key(&w.key, &key));
        Ok(!at.is_some_and(|at| at + 2 < s.window.len()))
    }
}
