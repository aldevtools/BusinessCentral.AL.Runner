//! Reads past the client's window of 20 rows that run to the end of a long view: `Last` past a full window, the `New` of a
//! list longer than a window (`draft.rs`), and the open of a tree whose view is longer than the window
//! (corpus:"PNL Last On Long List", al-runner issues 7475 and 7421).
//!
//! Reads past the window of 20 rows that run to the end of a long view: `Last` past a full window
//! (one block, or the whole view on the scenario corpus:"PNL Last On Long List" pins,
//! `last_reads_long_view_pinned`; any list, find page or not, on the state it starts from, `last_walks_to_end`, assumption
//! `last-long-list-code`), the read `New` makes on a long list, and the open of a collapsed
//! tree over a temporary source longer than a window. Entry points: `last_past_the_window`,
//! `read_block_past_the_window`, `tree_open_reads_on`.

use super::pinned_shape::{PinnedCode, TestCall};
use super::*;
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

impl Session {
    /// `Last` on a list whose window of 20 rows is full: the client reads the last row it holds again, then the rows after it in
    /// one block, and settles on the last of them (a page with OnFindRecord asks `=` for it). Pinned for 25 rows by
    /// corpus:"LT PnF Find List Moves"/FindList_Ascending_25Rows `asc25_last`
    /// (`R20;N(1);R21;...;N(1);R25;N(1);F(=);R25;C`) and FindList_PlainDescending `plain25_last` (`R6;R5;R4;R3;R2;R1;R1;C`). A
    /// block of 20 new rows, a descending view of a page with OnFindRecord, and a list with the blank line are not pinned.
    pub(super) fn last_past_the_window(&mut self, st: &St, find_page: bool) -> Result<Option<bool>, Signal> {
        let rec = self.page_rec(st);
        let pinned = self.last_reads_long_view_pinned(st, find_page)?;
        let walked = if pinned.is_none() {
            self.last_walks_to_end(st)?
        } else {
            None
        };
        let whole = pinned.or(walked);
        // On the pinned page an OpenEdit reads the same (corpus:"PNL Last On Long List"/OpenEdit_100Rows_Last `81: 20..100`): that page
        // has no OnNewRecord, so the blank line is not seen on the way. Every other list with the blank line keeps the earlier
        // move.
        if (st.borrow().new_line && whole.is_none()) || st.borrow().window_eof || (find_page && !rec.borrow().ascending)
        {
            return Ok(None);
        }
        let before = self.xrec_before_move(st);
        self.read_block_past_the_window(st, whole, walked.is_some())?;
        // A function column runs after the OnAfterGetRecord of the row read again and after the OnAfterGetCurrRecord of the shown row
        // (assumption `last-long-list-code`, probe cells walk steps 1a); `last_walks_to_end` served only a page that declares both.
        let columns = if walked.is_some() {
            self.expression_columns(st)
        } else {
            Vec::new()
        };
        if walked.is_some() {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::LastLongListCode);
        }
        st.borrow_mut().function_columns_walked = !columns.is_empty();
        // Without OnAfterGetCurrRecord the move ends with the block: `=` is not asked and the row is not read again
        // (pages/list-order/AiListOrderTests.al:958 Paging_Last_Nav `last_log` ends `R:R1025;N:1=0`).
        if !self.declares(st, "onaftergetcurrrecord") {
            return Ok(Some(true));
        }
        if find_page {
            self.nav_find(st, "=")?;
        }
        self.populate_current(st)?;
        self.note_current_row_exprs(st, &columns)?;
        // In a key other than the primary key the row is read once more (corpus:"LT SG List Key Moves" SG_Key_ThirtyRows_Moves `last`:
        // the block, then R01 three times; corpus bump PR 738).
        if self.still_reads_once_more(st) {
            self.populate_current(st)?;
        }
        self.current_record_trigger(st, before)?;
        self.note_current_row_exprs(st, &columns)?;
        Ok(Some(true))
    }

    /// Runs the function columns `columns` for the row Rec stands on (none: nothing).
    fn note_current_row_exprs(&mut self, st: &St, columns: &[usize]) -> Result<(), Signal> {
        if columns.is_empty() {
            return Ok(());
        }
        let key = self.row_key(&self.page_rec(st))?;
        self.note_row_exprs(st, key, columns)
    }

    /// The client reads the last row it holds again, then the rows after it in one block (up to 20, the failing last call of
    /// OnNextRecord included) and ends on the last of them with the window holding the whole view. Used by `Last` and by `New` on a
    /// list longer than a window (corpus:"LT ListRows ActionNew"/NewRowThenAction_Ping30Rows_ReadsLogged: 12 reads
    /// after `New()` on 30 rows, the last row of the window, the ten rows after it, and the blank line). A second full block, and a view
    /// of exactly one window, are refused. With `pinned_rows` (the rows a pinned long view holds past the window, see
    /// `last_reads_long_view_pinned` and `tree_open_reads_on_pinned`) the reads go on to the end of the view in one go; a view
    /// that then gives more rows than that is not the pinned one and is refused (a safety net, the predicates counted the rows).
    pub(super) fn read_block_past_the_window(
        &mut self,
        st: &St,
        pinned_rows: Option<usize>,
        guarded: bool,
    ) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let (last_key, last_stored) = {
            let w = &st.borrow().window[Self::WINDOW - 1];
            (w.key.clone(), w.stored.clone())
        };
        rec.borrow_mut().fields = last_stored.clone().into();
        // The walk's rows run the function columns after each row's OnAfterGetRecord, but the first one, the row read again
        // (`read_row_into_window`; probe cells walk steps 1a). The 21 to 39 rows of main's path keep main's answer: they run none.
        let columns = if guarded {
            self.expression_columns(st)
        } else {
            Vec::new()
        };
        let controls = (!columns.is_empty()).then_some(columns);
        self.populate_current(st)?;
        if guarded {
            self.walk_row_undisturbed(st, &last_key, &last_stored)?;
        }
        let mut new_rows = 0;
        loop {
            if !self.nav_next(st, 1)? {
                break;
            }
            let row = self.read_row_into_window(st, controls.as_deref())?;
            if guarded {
                self.walk_row_undisturbed(st, &row.key, &row.stored)?;
            }
            st.borrow_mut().window.push(row);
            new_rows += 1;
            match pinned_rows {
                None if new_rows == Self::WINDOW => {
                    return unsupported(
                        "a list with a second full block of rows past the window (the reads are not pinned)",
                    );
                }
                Some(n) if new_rows > n => {
                    return unsupported("a long view that grew while the client read it to its end (not pinned)");
                }
                _ => {}
            }
        }
        st.borrow_mut().window_eof = true;
        st.borrow_mut().window_whole = true;
        if new_rows == 0 {
            return unsupported("a list of exactly one window (the reads past it are not pinned)");
        }
        Ok(())
    }

    /// The walk's own check after each row it reads: a row trigger (OnAfterGetRecord, an extension's, OnNextRecord, OnFindRecord) left
    /// Rec on the row just read, with the plain view and the row as stored. A body that moves Rec, changes its filters or writes the row
    /// has no cell (`docs/probes-needed.md`, `last-long-list-code`, cell TB): the walk then refuses mid-run. No body is read.
    fn walk_row_undisturbed(&mut self, st: &St, key: &[Value], stored: &[Value]) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let on_row = Self::same_key(key, &self.row_key(&rec)?) && self.rec_view_is(st, 0);
        let as_stored = on_row
            && self
                .stored_row(&rec)?
                .is_some_and(|now| Self::same_values(stored, &now));
        if as_stored {
            return Ok(());
        }
        unsupported(
            "a row trigger moved Rec, changed its view or wrote the row during the walk to the end (not measured)",
        )
    }

    /// `Last` past a full window reads the last row it holds again, then every row after it in one go (corpus
    /// pages/long-list-open/LastOnLongList.al `reads of Last`). The rule runs only on the pinned scenario; the rows the view
    /// holds past the window when it is that one, else `None` and the earlier behavior (the refusal of a second block, or the
    /// move of a list with the blank line). Every fact below is what the pin has, and all of them are required:
    /// - the page (page 63432, :92): PageType List; no property but its source table; a stored table without code, in its
    ///   primary key, ascending, no filter, no marks; its only code the page trigger OnAfterGetRecord; a repeater of fields of
    ///   Rec; no part, no action, no page extension, no subscriber (`page_code_is`); not a tree; on its own, not a part;
    /// - how it opened and how many rows the view holds: `TestPage.OpenView` with 41 to 100 rows (:253 41 rows `22: 20..41`,
    ///   :269 61 rows `42: 20..61`, :285 100 rows `81: 20..100`); `TestPage.OpenEdit` with 100 rows (:306); a Page variable
    ///   after `Editable(false)` and `LookupMode(true)`, run modally, with 41 to 100 rows (:341, :362, :383); the static
    ///   `Page.RunModal(Page::X, Rec)` with 100 rows (:411);
    /// - where it stands: on the first row of the view, the window the first 20 rows of the view as they are stored, nothing
    ///   typed, no new row;
    /// - what the test did since the open: read control values and `Editable()` (:218, :424), then this `Last`.
    fn last_reads_long_view_pinned(&mut self, st: &St, find_page: bool) -> Result<Option<usize>, Signal> {
        const CODE: PinnedCode = PinnedCode {
            triggers: &["onaftergetrecord"],
            control_triggers: &[],
            properties: &[],
            action_props: None,
            part_props: None,
            table_triggers: &[],
            action_groups: false,
        };
        let rec = self.page_rec(st);
        let calls = match Self::test_calls(st).as_deref() {
            Some([before @ .., TestCall::Page(PageMethod::Last)]) => before
                .iter()
                .all(|c| matches!(c, TestCall::Read | TestCall::Page(PageMethod::Editable))),
            _ => false,
        };
        // The row counts each pinned way to open the page is pinned for.
        let rows = {
            let s = st.borrow();
            let blank_line = s.new_line;
            match (
                s.opened_by_test,
                s.mode,
                s.modal,
                s.lookup,
                s.modal_run,
                s.editable_preset,
            ) {
                (true, PageMode::View, false, false, ModalRun::Other, None) if !blank_line => Some(41..=100),
                (true, PageMode::Edit, false, false, ModalRun::Other, None) if blank_line => Some(100..=100),
                (false, PageMode::Edit, true, true, ModalRun::Variable, Some(false)) if !blank_line => Some(41..=100),
                (false, PageMode::Edit, true, true, ModalRun::Static, None) if !blank_line => Some(100..=100),
                _ => None,
            }
        };
        let Some(rows) = rows else {
            return Ok(None);
        };
        let shape = calls
            && !find_page
            && self.is_list_page(st)
            && self.tree_indentation(st).is_none()
            && st.borrow().host.is_none()
            && !rec.borrow().temporary
            && self.rec_view_is(st, 0)
            && self.page_code_is(st, &CODE)?;
        if !shape || !self.stands_on_first_row_of_unread_view(st)? {
            return Ok(None);
        }
        let n = self.view_row_count(st)?;
        Ok(rows.contains(&n).then(|| n as usize - Self::WINDOW))
    }

    /// `Last` on a list whose first window of 20 rows is full and whose view holds 40 rows or more in total (the one place where
    /// `read_block_past_the_window` refuses without `pinned_rows`): the client reads the last row of the window again, then every
    /// row after it, then the last row once more (assumption `last-long-list-code`, corpus PR 2357 LastOnLongListCode.al, 27 cells
    /// at 41, 61 and 100 rows; `ReadTriggerLongListCells.al` at 61 rows). The walk does not read the row count (measured at 41,
    /// 61 and 100 with no difference), the page's code, its parts, extensions, properties or how the page was opened: the entry
    /// reads only the state the walk starts from. Every fact is required:
    /// - the page: PageType List, not a tree, on its own (not a part). A page with OnFindRecord and OnNextRecord walks the same
    ///   way: `read_block_past_the_window` asks OnNextRecord(1) per row and `last_past_the_window` asks OnFindRecord('=') once
    ///   at the end (LastOnLongListFindPage.al of the probe, BC 27.5, 28.5 and 29.0 equal: `R20;N(1)=1;R21;...;R<last>;N(1)=0;F(=)=Yes;R<last>;C<last>`);
    /// - the view: a table the program stores (`source_is_platform_table`), no column whose source is an expression
    ///   (`expression_columns`: a function column runs after each row read, probe cells walk steps 1a), the primary key, ascending, no filter, no marks (`rec_view_is`), no blank line;
    /// - how it came to be: opened by the test or run modally (cell RT), the test having made only the calls of `CALLS` since (cell PC);
    /// - where it stands: on the first row of the view, the window the first 20 rows as stored, nothing typed.
    ///
    /// A row trigger that moves Rec, changes its view or writes the row is not read from its body: `walk_row_undisturbed` checks the
    /// state after each row (cell TB). The rows the view holds past the window, else `None`: the answer of `last_reads_long_view_pinned` or the earlier behavior.
    fn last_walks_to_end(&mut self, st: &St) -> Result<Option<usize>, Signal> {
        // The calls the test made since the open: reads and moves inside the rows the client holds (corpus:"LT ListRows OpenAG"/
        // OpenView_OnlyRec5Rows_ReadsAtOpen, "LT F3 List Cursor"/Nav_TwelveRows_OpenLastPreviousFirstNext, ReadTriggerLongListCells.al:190-192),
        // `Editable` (LastOnLongList.al:341), and this `Last`. An action, a typed value or a write has no cell (cell PC).
        const CALLS: &[TestCall] = &[
            TestCall::Read,
            TestCall::Page(PageMethod::Editable),
            TestCall::Page(PageMethod::Next),
            TestCall::Page(PageMethod::Previous),
            TestCall::Page(PageMethod::First),
            TestCall::Page(PageMethod::Last),
        ];
        // With a function column no move comes before this `Last`: a move's own calls of the function are not pinned (probe cells walk
        // steps 1a measured `Last` right after the open).
        const CALLS_FN: &[TestCall] = &[
            TestCall::Read,
            TestCall::Page(PageMethod::Editable),
            TestCall::Page(PageMethod::Last),
        ];
        let rec = self.page_rec(st);
        let columns = self.expression_columns(st);
        // The routes with a cell: OpenView and OpenEdit of the test, a Page variable or the static RunModal (LastOnLongList.al:253-411,
        // LastOnLongListCode.al). A page run by `Page.Run` and caught by a trap or a handler has none (cell RT).
        let route = {
            let s = st.borrow();
            s.opened_by_test || s.modal
        };
        let shape = route
            && self.is_list_page(st)
            && self.tree_indentation(st).is_none()
            && st.borrow().host.is_none()
            && !st.borrow().new_line
            && !rec.borrow().temporary
            && self.rec_view_is(st, 0)
            && Self::test_calls_since_open_only(st, if columns.is_empty() { CALLS } else { CALLS_FN });
        // A table the platform computes (cell VT) keeps main's answer, and so does a page with a function column that the cells do not
        // have: those have OnAfterGetRecord and OnAfterGetCurrRecord and no part.
        let columns_measured = columns.is_empty()
            || (st.borrow().parts.is_empty()
                && self.declares(st, "onaftergetrecord")
                && self.declares(st, "onaftergetcurrrecord"));
        if !shape || self.source_is_platform_table(&rec)? || !columns_measured {
            return Ok(None);
        }
        let n = self.view_row_count(st)? as usize;
        if n < 2 * Self::WINDOW || !self.stands_on_first_row_of_unread_view(st)? {
            return Ok(None);
        }
        Ok(Some(n - Self::WINDOW))
    }

    /// Whether the table the page reads is one the platform computes.
    fn source_is_platform_table(&mut self, rec: &Rec) -> Result<bool, Signal> {
        let table = self.table(rec)?;
        Ok(self.store.is_virtual(&table))
    }

    /// Whether the page stands as a pinned long view does right after it opened: on the first row of the view, a stored row with
    /// nothing typed, with the first window read from the start of the view (`window_is_start_of_unread_view`).
    fn stands_on_first_row_of_unread_view(&mut self, st: &St) -> Result<bool, Signal> {
        let stands = {
            let s = st.borrow();
            s.cursor == Cursor::Row && !s.draft && !s.dirty && s.window_from_start
        };
        Ok(stands && self.window_is_start_of_unread_view(st)?)
    }

    /// Whether the window is the first 20 rows of the view, each as it is stored now, with rows left to read, and Rec is on the
    /// first of them.
    fn window_is_start_of_unread_view(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let on_first = {
            let s = st.borrow();
            !s.window_eof && s.window.len() == Self::WINDOW && Self::same_key(&s.window[0].key, &self.row_key(&rec)?)
        };
        if !on_first {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        let mut more = matches!(
            self.record_op(RecordOp::FindSet, &probe, &mut [])?,
            Value::Boolean(true)
        );
        for i in 0..Self::WINDOW {
            let same = more && {
                let s = st.borrow();
                Self::same_key(&s.window[i].key, &self.row_key(&probe)?)
                    && Self::same_values(&s.window[i].stored, &probe.borrow().fields)
            };
            if !same {
                return Ok(false);
            }
            self.ret_used = true;
            more = matches!(self.record_op(RecordOp::Next, &probe, &mut [Value::Integer(1)])?, Value::Integer(n) if n != 0);
        }
        Ok(more)
    }

    /// The open of a collapsed tree over a temporary source whose view is longer than the window: after the window and the row
    /// it opens on, the client reads the last row of the window again and then every row after it, and opens on the row it
    /// stood on (corpus:"PNL Last On Long List"/Tree_TempSource_60Rows_OpenView_Walk#'reads of the open' Tree_TempSource_60Rows_OpenView_Walk `reads of the open` `62: 1..20,1,20..60`,
    /// `opened on` 1; the walk then goes over the 12 rows without a parent and reads nothing). Only on that scenario
    /// (`tree_open_reads_on_pinned`); every other tree keeps the open window only, as before.
    pub(super) fn tree_open_reads_on(&mut self, st: &St) -> Result<(), Signal> {
        let Some(rows) = self.tree_open_reads_on_pinned(st)? else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        let opened_on = rec.borrow().fields.clone();
        self.read_block_past_the_window(st, Some(rows), false)?;
        rec.borrow_mut().fields = opened_on;
        Ok(())
    }

    /// The entry condition of the tree rule: the rows the view holds past the window on the pinned scenario, else `None`.
    /// Every fact is what corpus:"PNL Last On Long List"/Tree_TempSource_60Rows_OpenView_Walk has, and all of them are required:
    /// - the page (page 63433, corpus:page:"PNL LL Tree"): PageType List, Editable = false, a temporary source without code, in its primary key,
    ///   ascending, no filter, no marks; ShowAsTree over an Integer field of Rec; its only code the page triggers OnOpenPage
    ///   and OnAfterGetRecord; a repeater of fields of Rec; no part, no action, no page extension, no subscriber
    ///   (`page_code_is`); on its own;
    /// - how it opened: `TestPage.OpenView`, no call of the test since;
    /// - the rows: 60, every fifth one from the first at level 0 and the four after each at level 1 (corpus:page:"PNL LL Tree"/OnOpenPage), so the tree shows 12;
    /// - where it stands: OnOpenPage left Rec on the first row of the view (:159), and the window is the first 20 rows.
    fn tree_open_reads_on_pinned(&mut self, st: &St) -> Result<Option<usize>, Signal> {
        const CODE: PinnedCode = PinnedCode {
            triggers: &["onopenpage", "onaftergetrecord"],
            control_triggers: &[],
            properties: &["sourcetabletemporary", "editable"],
            action_props: None,
            part_props: None,
            table_triggers: &[],
            action_groups: false,
        };
        const ROWS: usize = 60;
        let rec = self.page_rec(st);
        let object = st.borrow().object as usize;
        let opened = {
            let s = st.borrow();
            s.opened_by_test
                && s.mode == PageMode::View
                && !s.modal
                && !s.lookup
                && s.host.is_none()
                && s.test_calls.is_empty()
        };
        let shape = opened
            && self.is_list_page(st)
            && rec.borrow().temporary
            && self.rec_view_is(st, 0)
            && super::flag_denied(&self.engine(), object, "Editable")?
            && self.page_code_is(st, &CODE)?;
        if !shape {
            return Ok(None);
        }
        let Some(level) = self.tree_level_field(st)? else {
            return Ok(None);
        };
        let rows = self.tree_rows(&rec, level)?;
        let levels = rows.len() == ROWS && rows.iter().enumerate().all(|(i, (_, l))| *l == i32::from(i % 5 != 0));
        Ok((levels && self.window_is_start_of_unread_view(st)?).then_some(ROWS - Self::WINDOW))
    }
}
