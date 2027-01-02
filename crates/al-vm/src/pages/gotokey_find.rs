//! GoToKey and GoToRecord on lists whose client walks to the key row by row: a list with OnAfterGetCurrRecord only, and the lists
//! that serve their rows from OnFindRecord and OnNextRecord with a full first window of rows.

use super::find_field::{GoneRowEnd, MissFrom};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// What the measured pages of a miss differ in ([`Session::miss_page`]).
pub(super) struct MissPage {
    pub list: bool,
    /// The page itself declares OnAfterGetRecord and OnAfterGetCurrRecord.
    own_row_triggers: bool,
    /// A page extension declares OnAfterGetRecord and OnAfterGetCurrRecord.
    ext_row_triggers: bool,
    /// Editable or InsertAllowed is false.
    pub locked: bool,
}

impl MissPage {
    pub(super) fn row_triggers(&self) -> bool {
        self.own_row_triggers || self.ext_row_triggers
    }
}

/// The walk over the rows that ended in a miss: the key it looked for, and the row, cursor and draft the page goes back to.
pub(super) struct MissWalk<'a> {
    pub want: &'a [Value],
    pub before: (Vec<Value>, Cursor, bool),
}

impl Session {
    /// What GoToKey and GoToRecord answer for a key `page_go_to_key` did not find, whatever made it a miss (no row has the key, a
    /// lowercase text for a Code field, a value of another type; `walk` is `None` for the last two). With the result used: false. With
    /// the result unused the row error: on a part (corpus:"Test TestPart" TestPart_GoToKey_ErrorsForAMissingKeyWhenTheReturnIsDiscarded), and
    /// on a list page (al-runner issue 7412; corpus:"LT K12 Page Run Filters"/Y7412_Run0_StatementForm: a list
    /// without triggers run by Page.Run(0, Rec), the three rows outside the record's filters each `error:The row does not exist
    /// on the TestPage.|TestRowNotFound`; corpus:"LT P82 TestPage"/Navigation_GoToKey `wrong-type` on a list). The same for GoToRecord and
    /// GoToKey on a row the list's OnFindRecord and OnNextRecord skip, and for a key no row has (al-runner issue 7409;
    /// corpus:"LT K12 GoTo Skipped Row"/Y7409_StatementForm_HiddenAndShownRow).
    pub(super) fn go_to_key_miss(
        &mut self,
        st: &St,
        from: &MissFrom,
        walk: Option<MissWalk>,
        result_used: bool,
    ) -> Result<Value, Signal> {
        // A miss is no call the cells made.
        Self::mark_row_one_unmeasured(&mut st.borrow_mut());
        let gone = self.gone_row_end(st, from)?;
        self.refuse_statement_miss_off_list(st, from, gone, result_used)?;
        let walk = match walk {
            None => self.walk_for_no_key(st, from, gone)?,
            walk => walk,
        };
        let own = match &walk {
            Some(w) => self.is_key_of(st, from, w.want)?,
            None => false,
        };
        match gone {
            // A list still holds the gone row, and finds it (assumption row-gone-miss).
            Some(GoneRowEnd::NewLine | GoneRowEnd::SameRow) if own => {
                self.end_on_gone_row(st, from, GoneRowEnd::SameRow)?;
                return Ok(Value::Boolean(true));
            }
            Some(end @ (GoneRowEnd::LastRow | GoneRowEnd::NewLine)) => {
                self.end_on_gone_row(st, from, end)?;
            }
            None | Some(GoneRowEnd::SameRow | GoneRowEnd::NotMeasured) => self.go_back_after_miss(st, walk)?,
        }
        if result_used {
            return Ok(Value::Boolean(false));
        }
        if self.is_measured_card(st, from) {
            assume(Assumption::CardStatementKeyMiss);
        }
        Err(row_not_found())
    }

    /// The miss of a page that neither moves nor reads after it (`part_save_swallowed.rs`): no walk and no gone row, and
    /// no card is a measured one.
    pub(super) fn go_to_key_miss_in_place(&self, st: &St, from: &MissFrom, result_used: bool) -> Result<Value, Signal> {
        self.refuse_statement_miss_off_list(st, from, Some(GoneRowEnd::NotMeasured), result_used)?;
        if result_used {
            return Ok(Value::Boolean(false));
        }
        Err(row_not_found())
    }

    /// The walk of a card for a lowercase text on a Code key or a value of another type. A card reads its rows for such a key as for any
    /// other key no row has (corpus:"W1 Nav Tests"/GoToKey_Card_WhichRowsAreRead `goto_99_miss` pins a key of the right type;
    /// assumption card-statement-key-miss has these two). A card without them has no mark: [`Session::miss_page`]
    /// leaves out the controls of a page that show a read another way.
    /// `None`: not a settled card of [`Session::miss_page`] on a row it can go back to; the page reads nothing.
    fn walk_for_no_key(
        &mut self,
        st: &St,
        from: &MissFrom,
        gone: Option<GoneRowEnd>,
    ) -> Result<Option<MissWalk<'static>>, Signal> {
        let measured = matches!(gone, None | Some(GoneRowEnd::LastRow));
        let Some(page) = self.miss_page(st).filter(|p| measured && from.settled && !p.list) else {
            return Ok(None);
        };
        if gone.is_none() && page.row_triggers() {
            assume(Assumption::CardStatementKeyMiss);
        }
        let fields = self.page_rec(st).borrow().fields.to_vec();
        self.walk_card_rows(st, None)?;
        Ok(Some(MissWalk {
            want: &[],
            before: (fields, Cursor::Row, false),
        }))
    }

    /// Back to the row the walk started from. A card reads the rows from the first one again
    /// (corpus:"W1 Nav Tests"/GoToKey_Card_WhichRowsAreRead `goto_99_miss`), unless the walk read the one row of a `=>`
    /// cell (`missed_move_read_its_one_row`).
    fn go_back_after_miss(&mut self, st: &St, walk: Option<MissWalk>) -> Result<(), Signal> {
        let Some(MissWalk {
            before: (fields, cursor, draft),
            ..
        }) = walk
        else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        if !self.is_list(st)
            && st.borrow().host.is_none()
            && cursor == Cursor::Row
            && !draft
            && !self.missed_move_read_its_one_row(st)?
        {
            let origin = self.table(&rec)?.primary_key(&fields);
            self.walk_card_rows(st, Some(&origin))?;
        }
        rec.borrow_mut().fields = fields.into();
        let mut s = st.borrow_mut();
        s.cursor = cursor;
        s.draft = draft;
        Ok(())
    }

    /// A page that is neither a list nor a part is pinned for a miss whose result is used only
    /// (corpus:"W1 Nav Tests"/GoToKey_Card_WhichRowsAreRead `goto_99_miss` `No ... id=4`). The statement form raises the row
    /// error on the cards `is_measured_card` names (assumption card-statement-key-miss); any other such page is refused, and so
    /// is one whose row is gone in a way no cell measured.
    fn refuse_statement_miss_off_list(
        &self,
        st: &St,
        from: &MissFrom,
        gone: Option<GoneRowEnd>,
        result_used: bool,
    ) -> Result<(), Signal> {
        let measured = gone != Some(GoneRowEnd::NotMeasured) && self.is_measured_card(st, from);
        if result_used || st.borrow().host.is_some() || self.is_list(st) || measured {
            return Ok(());
        }
        unsupported(
            "GoToKey or GoToRecord, as a statement for a key no row has, on a page that is neither a list nor a part, and is not a card of the measured kind (page type Card without a repeater, no trigger other than OnAfterGetRecord with OnAfterGetCurrRecord, no event subscriber, not on an untouched new record; a card that is locked or has these triggers itself: on a stored row with nothing typed) (not pinned)",
        )
    }

    /// The cards a statement miss was measured on (assumption card-statement-key-miss): a [`MissPage`] that is a card. One that is
    /// locked or declares the row triggers itself was measured on a settled row only. An untouched new record is left out:
    /// BC shows a stored row after that miss (al-runner issue 11846).
    fn is_measured_card(&self, st: &St, from: &MissFrom) -> bool {
        self.miss_page(st)
            .is_some_and(|p| !p.list && !from.untouched_new && (from.settled || !(p.locked || p.own_row_triggers)))
    }

    /// The pages the answers of a miss were measured on, for a key no row has and for a page whose row went away
    /// (corpus-pr2779:"LT FFD GoTo Truncate"/CardGoTo_Edit, corpus-pr2779:"LT FFD Find List View"/FindNextField_Miss_Stmt): not a part of
    /// another page, a list with a repeater or a card without one, no trigger but OnAfterGetRecord with OnAfterGetCurrRecord,
    /// both in the page or both in page extensions, no event subscriber, ModifyAllowed and DeleteAllowed not false, no
    /// control whose read runs a procedure: an AutoFormatExpression of its table field, or its own CaptionClass or
    /// AutoFormatExpression (not measured, al-runner issue 11846). Each caller reads the facts its own cells vary.
    pub(super) fn miss_page(&self, st: &St) -> Option<MissPage> {
        let object = st.borrow().object as usize;
        let list = match self.engine.object_facts[object].page_type {
            Some(al_ir::PageType::List) => true,
            Some(al_ir::PageType::Card) => false,
            _ => return None,
        };
        let engine = self.engine();
        let page = page_of(&engine, st);
        let allowed = |name| flag_denied(&engine, object, name).ok().map(|denied| !denied);
        let own_row_triggers = both_row_triggers(page.triggers.iter().map(|(n, _)| n.as_str()).collect())?;
        let ext_row_triggers = both_row_triggers(page.ext_triggers.iter().map(|(n, _, _)| n.as_str()).collect())?;
        if st.borrow().host.is_some()
            || self.is_list(st) != list
            || own_row_triggers && ext_row_triggers
            || engine.events.any_subscriber_of(object)
            || !allowed("ModifyAllowed")?
            || !allowed("DeleteAllowed")?
            || !self.format_procedure_controls(st).is_empty()
            || self.control_property_calls_procedure(st)
        {
            return None;
        }
        Some(MissPage {
            list,
            own_row_triggers,
            ext_row_triggers,
            locked: !(allowed("Editable")? && allowed("InsertAllowed")?),
        })
    }

    /// A control's own CaptionClass or AutoFormatExpression calls a procedure. Every row read runs it
    /// ([`Session::populate_expressions`]), so AL code can see which rows a page read.
    fn control_property_calls_procedure(&self, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        page_of(&engine, st).controls.iter().any(|c| {
            ["captionclass", "autoformatexpression"].iter().any(|name| {
                let (owner, routine) = match c.prop(name) {
                    Some(&ir::PropVal::Routine(r)) => (c.owner.unwrap_or(object), r),
                    Some(&ir::PropVal::Ext(e, r)) => (e, r),
                    _ => return false,
                };
                calls_a_procedure(engine.program.objects[owner].routines[routine].body.stmts())
            })
        })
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
        let walk = self.stepped_walk_reads_parts(st, &cur, want)?;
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
                if !found {
                    self.sync_parts_passed(st, walk)?;
                }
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
                self.sync_parts_passed(st, walk)?;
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
            // Rows a part read upward: `moves_in_rows_read_up` has already decided the move.
            s.window.holds_over_a_load() && !s.window.whole && !s.window_read_up && !s.window.above_unread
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

/// Whether `stmts`, the routine of a control property, call a procedure.
pub(super) fn calls_a_procedure(stmts: &[ir::Stmt]) -> bool {
    let mut calls = false;
    al_ir::types::for_each_expr_post(stmts, &mut |e| {
        calls |= matches!(e, ir::Expr::Call { .. } | ir::Expr::InterfaceCall { .. });
    });
    calls
}

/// The two triggers the measured pages declare:`Some(false)` none, `Some(true)` both, `None` anything else.
fn both_row_triggers(mut names: Vec<&str>) -> Option<bool> {
    names.sort_unstable();
    match names.as_slice() {
        [] => Some(false),
        ["onaftergetcurrrecord", "onaftergetrecord"] => Some(true),
        _ => None,
    }
}
