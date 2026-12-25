//! The steps on a list whose whole view the client holds. `held_visits` is the one rule for every step: the rows and blank
//! lines the client visits, in order. A row visit is a move onto a held row (`read_client_row`) on a page with
//! OnAfterGetCurrRecord and reads nothing without it; a blank visit is `blank_line_visit`. The row count and how the client
//! got where it stands do not matter, except for `Last` on the last row.
//!
//! | step (from row `at` of rows 0..n) | walk | way back after a miss |
//! |---|---|---|
//! | FindFirstField | every row (row 0 without a visit when the client is on it); the blank line | `at`, unless the walk ended there |
//! | FindNextField | the rows after `at`; the blank line | the same |
//! | FindPreviousField | the rows before `at`, last first | `at`, when the walk was not empty |
//! | GoToKey, GoToRecord to row k | rows 0 to k, not row 0 when the client is on it | |
//! | Next, Previous, First | the row it goes onto; past either end nothing | |
//! | Next on the last row, a list with the blank line | the blank line, OnNextRecord not asked | |
//! | Last on the last row | on a list with the blank line: it twice (once when GoToKey or the open put the cursor there), row n-1 | |
//! | Last elsewhere | the blank line, row n-1 | |
//!
//! From the blank line: FindFirstField walks every row and the blank line, FindNextField nothing, FindPreviousField every row
//! and returns to the blank line. A search stops at the first row that shows the value and compares the blank line like a row
//! (`search_blank_line`); a function column shows the value the client noted, the search does not run it. Measured by the
//! cells of corpus PR 2632 (pages/long-list-open/LastOnLongListHeldView.al) and corpus PR 2406, assumption
//! `last-long-list-code`.
//!
//! The kinds of list served are the variants of `HeldKind`. These keep the older answers; the first three are measured and the
//! rule does not give what BC does there (issue 11446):
//! - a view with a row the table no longer has (`held_rows_alive`);
//! - a descending list with OnFindRecord;
//! - before the client asked for the row after exactly one load: a list with OnFindRecord of kind `OtherKey`, `Part` or
//!   `Styled`, or with the blank line;
//! - a view the client does not hold whole;
//! - two differences from `Plain` at once, and a filter by code, on another field or on more than one (not measured);
//! - from the blank line itself every kind but `Plain` without OnFindRecord (not measured).
//!
//! Entry points: `held_move`, `held_go_to`, `held_find`, `walk_columns`, `columns_to_walk`, `blank_line_read`,
//! `blank_line_columns`, `sync_parts_on_scan_step`.

use super::open::CurrentListener;
use super::state::{ReadUpFromLast, RowExprs};
use super::*;
use crate::pages::LoadRows;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// One thing the client does on a held view.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum Visit {
    Row(usize),
    Blank,
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum HeldStep {
    FindFirst,
    FindNext,
    FindPrevious,
    GoTo(usize),
    Next,
    Previous,
    First,
    Last,
}

/// The views these steps serve, each with one difference from `Plain`. What is not served: the head of this file.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum HeldKind {
    /// In the primary key, ascending, without a filter, on a page of its own; OnFindRecord and OnNextRecord both or neither.
    Plain,
    /// One filter, which the test set with `TestPage.Filter.SetFilter`, on the only field of the primary key.
    Filtered,
    /// A list part, the only part of a Card without a source table, without a link.
    Part,
    /// In another key of the table, ascending.
    OtherKey,
    /// In the primary key, descending, without OnFindRecord.
    Descending,
    /// OnFindRecord without OnNextRecord.
    FindAlone,
    /// A control has a StyleExpr.
    Styled,
}

/// Where the client stands: `at` is `None` on the blank line.
#[derive(Clone, Copy, Debug)]
pub(super) struct HeldPosition {
    kind: HeldKind,
    pub rows: usize,
    pub at: Option<usize>,
    /// `Last` put the cursor on the last row (`RowBlock::by_last`).
    pub by_last: bool,
    pub blank_line: bool,
}

/// The walk of `step` and the way back after a search that found no row (the table above).
pub(super) fn held_visits(step: HeldStep, pos: HeldPosition) -> (Vec<Visit>, Option<Visit>) {
    let HeldPosition {
        rows: n,
        at,
        by_last,
        blank_line,
        ..
    } = pos;
    let blank = blank_line.then_some(Visit::Blank);
    let row = Visit::Row;
    let skip_first = usize::from(at == Some(0));
    // The way back to `origin` after a walk that ended on the blank line or on the last row.
    let back_from_end = |origin: usize| (blank_line || origin + 1 != n).then_some(row(origin));
    let (walk, back): (Vec<Visit>, Option<Visit>) = match step {
        // A search from the blank line ends back on it: that visit is no way back.
        HeldStep::FindFirst => {
            let walk = (skip_first..n).map(row).chain(blank).collect();
            (walk, at.and_then(back_from_end))
        }
        HeldStep::FindNext => match at {
            Some(i) => ((i + 1..n).map(row).chain(blank).collect(), back_from_end(i)),
            None => (Vec::new(), None),
        },
        HeldStep::FindPrevious => {
            let walk: Vec<Visit> = (0..at.unwrap_or(n)).rev().map(row).collect();
            let back = (!walk.is_empty()).then(|| at.map_or(Visit::Blank, row));
            (walk, back)
        }
        HeldStep::GoTo(k) => ((skip_first..=k).map(row).collect(), None),
        HeldStep::Next => (at.filter(|i| i + 1 < n).map(|i| row(i + 1)).into_iter().collect(), None),
        HeldStep::Previous => (at.and_then(|i| i.checked_sub(1)).map(row).into_iter().collect(), None),
        HeldStep::First => (vec![row(0)], None),
        HeldStep::Last => {
            let on_end = at.is_none_or(|i| i + 1 == n);
            let blanks = match (on_end, at.is_none() || by_last) {
                _ if !blank_line => 0,
                (true, true) => 2,
                _ => 1,
            };
            let last = (!on_end || blank_line).then_some(row(n - 1));
            (std::iter::repeat_n(Visit::Blank, blanks).chain(last).collect(), None)
        }
    };
    (walk, back)
}

impl Session {
    /// The view is in the primary key, ascending, without marks, of a stored table.
    pub(super) fn plain_order(rec: &Rec) -> bool {
        let r = rec.borrow();
        r.key == 0 && r.adhoc.is_none() && r.ascending && r.field_descending == 0 && !r.marked_only && !r.temporary
    }

    /// The function columns a step onto a held row runs: those the `Last` of this page walked, else on a held view every one
    /// the client runs itself. A page without OnAfterGetCurrRecord reads nothing there and shows the value the walk noted
    /// (corpus LastOnLongListAfterLastMatrix.al `Shape_NoCurrFn_41Rows_View_LGk5` `s2Log` = `0:`).
    pub(super) fn walk_columns(&mut self, st: &St) -> Vec<usize> {
        let columns = self.columns_of_a_visit(st);
        if !columns.is_empty() {
            assume(Assumption::LastLongListCode);
        }
        columns
    }

    fn columns_of_a_visit(&mut self, st: &St) -> Vec<usize> {
        if !self.current_record_heard(st) {
            return Vec::new();
        }
        let walked = st.borrow().last_walk.as_ref().map(|w| w.columns.clone());
        match walked {
            Some(columns) => columns,
            None if self.holds_view(st) => self.columns_to_walk(st),
            None => Vec::new(),
        }
    }

    /// The function columns `Last` and the steps after it run themselves: every one but those the page runs after each of its row
    /// triggers, as a page with parts does (`fn_controls.rs`).
    pub(super) fn columns_to_walk(&mut self, st: &St) -> Vec<usize> {
        let by_trigger = self.fn_log_controls(st);
        let mut columns = self.expression_columns(st, true);
        columns.retain(|c| !by_trigger.contains(c));
        columns
    }

    /// The client holds the whole view, from its first row to its end, of a list page of a measured kind (`held_kind`), with no
    /// row being typed. A list with parts is measured only from a window of rows on.
    /// A row trigger that only a page extension declares is not measured: the moves of `rows.rs` answer. One runs at every step
    /// in corpus:"LT SS Page Caption Assign"/Caption_AssignedInPageAndExtension_List.
    fn holds_view(&mut self, st: &St) -> bool {
        self.held_view(st).is_some()
    }

    fn held_view(&mut self, st: &St) -> Option<HeldKind> {
        let s = st.borrow();
        // A block shorter than a load ended its view; a longer one holds it whole once a read showed the end.
        // A walk onto the blank line ended the view too.
        let ended = s.window.eof || !s.window.holds_a_load() || s.cursor == Cursor::NewLine;
        let alone = s.window.from_start
            && !s.window.is_empty()
            && (s.parts.is_empty() || s.window.holds_a_load())
            && !s.dirty
            && (!s.draft || s.cursor == Cursor::NewLine)
            && !s.stale
            && s.moved_rec_open_partial.is_none()
            && s.read_up_from_last == ReadUpFromLast::Off
            && !s.window_top_unread
            && s.window_held_above.is_none_or(|h| h.rows != s.window.len())
            && matches!(s.cursor, Cursor::Row | Cursor::NewLine);
        // A list of exactly one load holds its view when no row follows it (`read_unread_end`).
        let one_load = !ended && s.window.holds_one_load();
        let rows = s.window.len();
        drop(s);
        let holds = alone
            && (ended || (one_load && self.view_row_count(st).is_ok_and(|n| n as usize == rows)))
            && self.held_rows_alive(st);
        if holds { self.held_kind(st, one_load) } else { None }
    }

    /// Whether the table still has every row the client holds. It is asked at every step, so the rows are read only when the
    /// table changed or the client holds another number of rows (`RowBlock::alive_at`).
    pub(super) fn held_rows_alive(&mut self, st: &St) -> bool {
        let rows = st.borrow().window.len();
        let now = self.page_table_stamp(st).map(|stamp| (stamp, rows));
        if now.is_some() && st.borrow().window.alive_at == now {
            return true;
        }
        let alive = (0..rows).all(|i| matches!(self.held_row_alive(st, i), Ok(true)));
        st.borrow_mut().window.alive_at = now.filter(|_| alive);
        alive
    }

    /// A number that changes when the rows of the page's table change: for a table whose rows are computed, at any write.
    fn page_table_stamp(&mut self, st: &St) -> Option<u64> {
        let rec = self.page_rec(st);
        let engine = self.engine();
        let table = engine.tables[rec.borrow().table as usize].as_ref()?;
        let cx = self.cx_for(&rec, table).ok()?;
        let store = self.store_for(&rec).ok()?;
        Some(if store.is_virtual(table) {
            store.change_counter()
        } else {
            store.table_stamp(&cx, table)
        })
    }

    /// The kind of the list page `st`; `None` keeps the older answers. `unread_end`: the client has not asked for the row after
    /// the last one it holds.
    fn held_kind(&mut self, st: &St, unread_end: bool) -> Option<HeldKind> {
        let row_triggers = ["onaftergetrecord", "onaftergetcurrrecord"];
        let part = st.borrow().host.is_some();
        let page_type = al_ir::PageType::from_text(if part { "listpart" } else { "list" });
        if !self.is_page_type(st, &page_type)
            || self.tree_indentation(st).is_some()
            || self.declares(st, "onaftergetrecord") != self.declares_or_ext_declares(st, "onaftergetrecord")
            // A listener outside the page's code: the moves in `rows_client.rs` answer (`current_record_listener`).
            || !matches!(self.current_record_listener(st), CurrentListener::Nobody | CurrentListener::Page)
        {
            return None;
        }
        let finds = self.declares(st, "onfindrecord");
        let find_alone = finds != self.declares(st, "onnextrecord");
        let styled = self.page_has_control_property(st, "styleexpr");
        let (blank, on_blank) = {
            let s = st.borrow();
            (s.new_line, s.cursor == Cursor::NewLine)
        };
        let rec = self.page_rec(st);
        let (filtered, other_key, descending) = {
            let r = rec.borrow();
            if r.temporary || r.marked_only || r.adhoc.is_some() || r.field_descending != 0 {
                return None;
            }
            (!r.filters.is_empty(), r.key != 0, !r.ascending)
        };
        let kind = match (part, filtered, other_key, descending, find_alone, styled) {
            (false, false, false, false, false, false) => HeldKind::Plain,
            (false, true, false, false, false, false) if self.filtered_by_the_test_only(st, &rec) => HeldKind::Filtered,
            (true, false, false, false, false, false) if self.only_part_of_a_bare_card(st) => HeldKind::Part,
            (false, false, true, false, false, false) => HeldKind::OtherKey,
            (false, false, false, true, false, false) if !finds => HeldKind::Descending,
            (false, false, false, false, true, false) if finds => HeldKind::FindAlone,
            (false, false, false, false, false, true) => HeldKind::Styled,
            _ => return None,
        };
        let served_unread = !blank && matches!(kind, HeldKind::Plain | HeldKind::Filtered | HeldKind::FindAlone);
        if finds && unread_end && !served_unread {
            return None;
        }
        // The blank line: a plain list, with OnFindRecord too, a filtered and a styled one without it; never with OnNewRecord.
        // From the blank line itself only the plain list without OnFindRecord is measured.
        let blank_measured = match kind {
            HeldKind::Plain => !finds || !on_blank,
            HeldKind::Filtered | HeldKind::Styled => !finds && !on_blank,
            _ => false,
        };
        if blank && (!blank_measured || self.declares_or_ext_declares(st, "onnewrecord")) {
            return None;
        }
        // The other kinds are measured with a row trigger, without function columns and without parts.
        let bare = st.borrow().parts.is_empty() && self.expression_columns(st, true).is_empty();
        // A view of one row is measured on the plain list only (corpus PR 2632).
        let rows_measured = st.borrow().window.len() > 1;
        let measured =
            kind == HeldKind::Plain || (bare && rows_measured && row_triggers.iter().any(|t| self.declares(st, t)));
        measured.then_some(kind)
    }

    /// The view has one filter, which the test typed (`PageState::test_filters`), on the only field of the primary key.
    fn filtered_by_the_test_only(&self, st: &St, rec: &Rec) -> bool {
        let r = rec.borrow();
        let [filter] = r.filters.as_slice() else {
            return false;
        };
        filter.group == 0
            && self.engine.tables[r.table as usize]
                .as_ref()
                .is_some_and(|t| t.keys[0] == [filter.field])
            && st.borrow().test_filters.iter().any(|t| t.field == filter.field)
    }

    /// The host of list part `st` is a Card without a source table and has no other part.
    fn only_part_of_a_bare_card(&self, st: &St) -> bool {
        let Some(host) = st.borrow().host.as_ref().and_then(|(host, _)| host.upgrade()) else {
            return false;
        };
        let alone = host.borrow().parts.len() == 1;
        alone && !self.has_source(&host) && self.is_page_type(&host, &al_ir::PageType::Card)
    }

    /// The held row with primary key `key`.
    pub(super) fn held_row_at(st: &St, key: &[Value]) -> Option<usize> {
        st.borrow().window.iter().position(|w| Self::same_key(&w.key, key))
    }

    /// Where the client stands on a view it holds whole; `None` when it holds none, or Rec is not one of its rows.
    fn held_position(&mut self, st: &St) -> Result<Option<HeldPosition>, Signal> {
        let Some(kind) = self.held_view(st) else {
            // After `Last` over exactly one load, a row gone since: the older answers after it are wrong (corpus PR 2632, cells
            // GDelView_20R_Lst_GkM, GDelFind_20R_Lst_Last2).
            let last_over_one_load = st.borrow().window.last_over_one_load;
            if last_over_one_load && !self.held_rows_alive(st) {
                return Err(Self::one_load_not_pinned());
            }
            return Ok(None);
        };
        let at = if st.borrow().cursor == Cursor::NewLine {
            None
        } else {
            let key = self.row_key(&self.page_rec(st))?;
            match Self::held_row_at(st, &key) {
                Some(at) => Some(at),
                None => return Ok(None),
            }
        };
        let s = st.borrow();
        Ok(Some(HeldPosition {
            kind,
            rows: s.window.len(),
            at,
            by_last: s.window.by_last,
            blank_line: s.new_line,
        }))
    }

    /// A list with OnNextRecord that holds exactly one load has not asked for the row after it: the first visit of the last row
    /// or of the blank line reads the last row and asks (`R20;N(1)=0;R20;F(=)=Yes;R20;C20`). With OnAfterGetRecord alone and
    /// without the blank line the row the client stands on is read before (`R19;R20;N(1)=0`). Corpus PR 2632, the 20-row cells.
    fn read_unread_end(&mut self, st: &St, visit: Visit) -> Result<(), Signal> {
        let (unread, rows, blank) = {
            let s = st.borrow();
            (!s.window.eof && s.window.holds_one_load(), s.window.len(), s.new_line)
        };
        // The open of a descending find list has asked for the end (`R1;N(1)=0;N(-1)=-1;...`).
        let ascending = self.page_rec(st).borrow().ascending;
        if !unread
            || !ascending
            || !matches!(visit, Visit::Blank) && visit != Visit::Row(rows - 1)
            || !self.declares(st, "onnextrecord")
        {
            return Ok(());
        }
        assume(Assumption::LastLongListCode);
        if !blank && !self.current_record_heard(st) {
            self.populate_current(st)?;
        }
        self.load_after_last_held(st, LoadRows::ToEnd)?;
        Ok(())
    }

    /// One visit of the walk or the way back of a step.
    fn run_visit(&mut self, st: &St, visit: Visit) -> Result<(), Signal> {
        let end = self.read_unread_end(st, visit);
        self.torn_down_on_error(st, end)?;
        let r = match visit {
            Visit::Blank => self.blank_line_visit(st).map(|_| ()),
            Visit::Row(i) => {
                let before = self.xrec_before_move(st);
                {
                    let mut s = st.borrow_mut();
                    s.draft = false;
                    s.cursor = Cursor::Row;
                }
                if self.current_record_heard(st) {
                    // In another key (`HeldKind::OtherKey`) the client reads the row once more (corpus PR 2632, the KeyView and KeyFind cells).
                    let once_more = self.page_rec(st).borrow().key != 0;
                    self.read_client_row_from(st, i, once_more, before)
                } else {
                    let shown = st.borrow().window[i].shown.clone();
                    self.page_rec(st).borrow_mut().fields = shown.into();
                    self.set_xrec(st);
                    Ok(())
                }
            }
        };
        self.torn_down_on_error(st, r)
    }

    /// Flags the run, unless the merged corpus pins the reads of the step: a page without OnAfterGetCurrRecord reads nothing,
    /// and one with it reads the row it goes onto. Function columns flag where they run (`walk_columns`, `blank_line_visit`),
    /// a search that found nothing in `assume_miss`.
    fn assume_held_step(&mut self, st: &St, step: HeldStep, pos: HeldPosition) {
        let reads_rows = self.declares(st, "onaftergetrecord");
        let finds = self.declares(st, "onfindrecord");
        let current = self.current_record_heard(st);
        let loaded = st.borrow().window.holds_a_load();
        let on_end = pos.at.is_none_or(|i| i + 1 == pos.rows);
        let pinned = match step {
            // Only the probe has another key of a find list (each row read three times), and a move onto the last row of exactly
            // one load.
            _ if pos.kind == HeldKind::OtherKey && finds => false,
            // Nor does the corpus pin a list of exactly one load with OnAfterGetRecord alone.
            _ if reads_rows && !current && st.borrow().window.holds_one_load() => false,
            HeldStep::GoTo(row)
                if reads_rows && current && row + 1 == pos.rows && st.borrow().window.holds_one_load() =>
            {
                false
            }
            // A list part: the older answer to GoToKey and to a search from the first row read other rows, so did `Last` on the
            // last row. On the kinds other than `Plain` the older answer to `Last` stands but in another key.
            HeldStep::GoTo(_)
                if pos.kind == HeldKind::Part && !finds && (reads_rows || pos.at == Some(0)) && current =>
            {
                false
            }
            HeldStep::Last if pos.kind == HeldKind::Part && on_end && current => false,
            HeldStep::Last if pos.kind == HeldKind::OtherKey && on_end && current && pos.rows > 1 => false,
            // A search after Last on exactly one load is measured by the probe only. With the blank line, or without
            // OnAfterGetRecord, the older answer is the same.
            HeldStep::FindFirst | HeldStep::FindNext | HeldStep::FindPrevious
                if reads_rows && !current && pos.by_last && !pos.blank_line && st.borrow().window.holds_one_load() =>
            {
                false
            }
            // That nothing asks a find page for the row before the first one is measured by the probe only.
            HeldStep::Previous if finds && pos.at == Some(0) => false,
            HeldStep::GoTo(_) if !current => reads_rows || !finds || !loaded,
            // A find page without row triggers is asked nothing: `walk_log`, `last_log`, `previous_log`, `first_log` are empty in
            // corpus:"LT QC Find View Tests"/ViewList_FirstNextLastPrevious (pages/triggers). The open and GoToKey on an unfiltered
            // one: corpus:"LT ListRows OpenNone"/OpenView_FindNext5Rows_ReadsAtOpen.
            // An unfiltered one with both find triggers and no row trigger is measured by the probe only.
            HeldStep::Next | HeldStep::Previous | HeldStep::First | HeldStep::Last if !current && !loaded => {
                !finds || reads_rows
            }
            HeldStep::FindPrevious if !current && pos.at.is_none() => !reads_rows,
            HeldStep::FindPrevious if !current && finds && loaded => false,
            HeldStep::Previous if !current && finds && loaded => false,
            _ if !current => reads_rows || !finds,
            _ if finds && !reads_rows => false,
            // On the last row of a find page Next asks nothing (corpus:"LT PnF Find List Moves"/PW_GoToKey_Ascending_25Rows
            // `next` = 25|).
            HeldStep::Next => !finds || !st.borrow().window.holds_one_load(),
            HeldStep::First | HeldStep::Previous => true,
            // From a later row the client starts again at the first one, as a miss does (`miss log`):
            // corpus:"LT Y61 GoToKey Edges"/G613_Find_25Rows_Miss_FromLaterRow.
            HeldStep::GoTo(row) if finds => match pos.at {
                Some(0) => row > 0,
                at => loaded && at.is_some(),
            },
            HeldStep::GoTo(_) => pos.at.is_some() || !reads_rows,
            HeldStep::Last if on_end && pos.blank_line => pos.at.is_some() && !pos.by_last,
            HeldStep::Last if on_end => reads_rows && !finds && !loaded,
            HeldStep::Last => !reads_rows || !loaded,
            // That a search from the first row of a find page does not ask for that row again is measured by the probe only.
            HeldStep::FindFirst if finds && pos.at == Some(0) => false,
            HeldStep::FindFirst | HeldStep::FindNext | HeldStep::FindPrevious => pos.at.is_some() || !reads_rows,
        };
        if !pinned {
            assume(Assumption::LastLongListCode);
        }
    }

    /// Flags the run for the way back of a search that found nothing, unless the merged corpus pins it: to the first row, or
    /// one row down from it, it reads what the moves of the search back read; to a later row after a walk down it is the one
    /// visit of the start row a missed GoToKey makes. That a search backwards does not ask a find page for the row before the
    /// first one is measured by the probe only.
    fn assume_miss(&mut self, st: &St, step: HeldStep, pos: HeldPosition) {
        let reads_rows = self.declares(st, "onaftergetrecord");
        let finds = self.declares(st, "onfindrecord");
        let loaded = st.borrow().window.holds_a_load();
        let backwards = step == HeldStep::FindPrevious;
        let pinned = match pos.at {
            Some(_) if pos.kind == HeldKind::Part => false,
            Some(0) if finds => reads_rows && !loaded && !backwards && !pos.blank_line && pos.rows > 1,
            Some(0) => !pos.blank_line || !reads_rows || backwards,
            Some(1) if backwards => !finds,
            // corpus:"LT Y61 GoToKey Edges"/G613_Find_25Rows_Miss_FromLaterRow `miss log` ends R:010;F:==Yes;R:010;C:010.
            Some(i) if finds => reads_rows && loaded && !backwards && !pos.blank_line && i + 1 < pos.rows,
            // corpus:"LT PnG GoTo Scan"/GoToKeyMiss `log-miss` (both row triggers) and "LT Y61 GoToKey Edges"/
            // G613_Current_Miss_FromLaterRow `unused log` = C:001;C:002;C:003;C:002. From the last row there is no way back
            // (its `miss log`, and G613_Current_Miss_OneRow `miss log`, which is empty).
            // Both show a missed GoToKey; the same way back of a missed field search is measured by the probe only.
            Some(_) => false,
            None => false,
        };
        let moves_back = self.current_record_heard(st) || (backwards && pos.at.is_none());
        if !pinned && (moves_back || (finds && (!reads_rows || backwards))) {
            assume(Assumption::LastLongListCode);
        }
    }

    /// First, Last, Next and Previous on a held view; `None`: not that shape, or a move the walk onto the blank line answers.
    pub(super) fn held_move(&mut self, st: &St, how: PageMethod) -> Result<Option<bool>, Signal> {
        if !matches!(
            how,
            PageMethod::First | PageMethod::Last | PageMethod::Next | PageMethod::Previous
        ) {
            return Ok(None);
        }
        let Some(pos) = self.held_position(st)? else {
            return Ok(None);
        };
        let step = match (how, pos.at) {
            (PageMethod::Next, Some(i)) if i + 1 < pos.rows || !pos.blank_line => HeldStep::Next,
            // Next on the last row of a list with the blank line walks onto it; without OnNextRecord `rows.rs` answers.
            (PageMethod::Next, Some(_)) if self.declares(st, "onnextrecord") => {
                self.assume_blank_unasked(st);
                return Ok(Some(self.walk_onto_new_line(st)?));
            }
            (PageMethod::Previous, Some(_)) => HeldStep::Previous,
            // First on the first row or on the blank line keeps the older answers.
            (PageMethod::First, Some(i)) if i > 0 => HeldStep::First,
            (PageMethod::Last, _) => HeldStep::Last,
            _ => return Ok(None),
        };
        let (walk, _) = held_visits(step, pos);
        self.assume_held_step(st, step, pos);
        // The pages `last_past_the_window` answers: with OnAfterGetRecord, without the blank line.
        let over_one_load = {
            let s = st.borrow();
            !s.window.eof && s.window.holds_one_load() && !pos.blank_line && self.declares(st, "onaftergetrecord")
        };
        st.borrow_mut().window.by_last = false;
        for visit in &walk {
            self.run_visit(st, *visit)?;
        }
        if step == HeldStep::Last {
            let window = &mut st.borrow_mut().window;
            window.by_last = true;
            window.last_over_one_load |= over_one_load;
            return Ok(Some(true));
        }
        Ok(Some(!walk.is_empty()))
    }

    /// GoToKey and GoToRecord onto a row of a held view; false: not that shape, or the view has no such key.
    pub(super) fn held_go_to(&mut self, st: &St, want: &[Value]) -> Result<bool, Signal> {
        let Some(pos) = self.held_position(st)? else {
            return Ok(false);
        };
        let Some(row) = Self::held_row_at(st, want) else {
            return Ok(false);
        };
        let step = HeldStep::GoTo(row);
        let (walk, _) = held_visits(step, pos);
        self.assume_held_step(st, step, pos);
        st.borrow_mut().window.by_last = false;
        for visit in walk {
            self.run_visit(st, visit)?;
            // The parts read at every row passed; at the row found the call itself makes them read.
            if visit != Visit::Row(row) && !st.borrow().parts.is_empty() {
                self.sync_parts(st)?;
            }
        }
        Ok(true)
    }

    /// Whether a search or GoToRecord right after a GoToKey on a list without OnAfterGetCurrRecord goes over a held view:
    /// the client reads nothing for the GoToKey (corpus PR 2632, the G cells). The step itself must answer: GoToRecord onto a
    /// held row, a search with a noted value of every function column on every row. Any other keeps main's refusal.
    pub(super) fn held_after_goto(&mut self, st: &St, step: PageMethod, args: &[Value]) -> bool {
        let answers = match step {
            PageMethod::GoToRecord => match args.first() {
                Some(Value::Record(target)) => {
                    let key = self.row_key(target);
                    key.is_ok_and(|key| Self::held_row_at(st, &key).is_some())
                }
                _ => false,
            },
            PageMethod::FindFirstField | PageMethod::FindNextField | PageMethod::FindPreviousField => {
                let columns = self.expression_columns(st, true);
                let s = st.borrow();
                let noted = |c: &usize| s.window.iter().all(|w| Self::noted_row_value(st, &w.key, *c).is_some());
                columns.iter().all(noted)
            }
            _ => false,
        };
        let held = answers && self.holds_view(st);
        if held {
            assume(Assumption::LastLongListCode);
        }
        held
    }

    fn held_search(how: PageMethod) -> HeldStep {
        match how {
            PageMethod::FindFirstField => HeldStep::FindFirst,
            PageMethod::FindNextField => HeldStep::FindNext,
            _ => HeldStep::FindPrevious,
        }
    }

    /// FindFirstField, FindNextField or FindPreviousField on a held view: whether it found `wanted` in control `idx`, and
    /// whether there was a row to look at; `None`: not that shape.
    pub(super) fn held_find(
        &mut self,
        st: &St,
        how: PageMethod,
        idx: usize,
        wanted: &Value,
    ) -> Result<Option<(bool, bool)>, Signal> {
        let step = Self::held_search(how);
        let Some(pos) = self.held_position(st)? else {
            return Ok(None);
        };
        let (walk, back) = held_visits(step, pos);
        // The client looks at the row it stands on without a read: a search from the first row that starts there.
        let from_here = step == HeldStep::FindFirst && pos.at == Some(0);
        let noted = self.expression_columns(st, true).contains(&idx);
        if noted && !self.values_noted(st, idx, from_here, &walk) {
            return Ok(None);
        }
        if from_here && self.held_row_shows(st, 0, idx, noted, wanted)? {
            // Main's answer and reads, but for a find page, which main asks for the row again; with OnAfterGetRecord alone it does not.
            if self.declares(st, "onfindrecord")
                && (self.declares(st, "onaftergetcurrrecord") || !self.declares(st, "onaftergetrecord"))
            {
                assume(Assumption::LastLongListCode);
            }
            self.assume_noted_column(st, noted);
            return Ok(Some((true, true)));
        }
        self.assume_held_step(st, step, pos);
        self.assume_noted_column(st, noted && !walk.is_empty());
        st.borrow_mut().window.by_last = false;
        let searched = from_here || !walk.is_empty();
        for visit in walk {
            let found = match visit {
                Visit::Blank => {
                    self.assume_blank_unasked(st);
                    self.search_blank_line(st, idx, noted, wanted, pos.at.is_none())?
                }
                Visit::Row(row) => {
                    self.run_visit(st, visit)?;
                    self.held_row_shows(st, row, idx, noted, wanted)?
                }
            };
            if found {
                return Ok(Some((true, searched)));
            }
            if visit != Visit::Blank && !st.borrow().parts.is_empty() {
                self.sync_parts(st)?;
            }
        }
        self.assume_miss(st, step, pos);
        if let Some(visit) = back {
            match visit {
                // The way back onto the blank line stays on it.
                Visit::Blank => self.land_on_new_line(st)?,
                Visit::Row(_) => self.run_visit(st, visit)?,
            }
        }
        Ok(Some((false, searched)))
    }

    /// The way back to `origin` of a search whose walk, one move per row, ended the view: one visit of that row, as on a view
    /// held from the start (`held_visits`). False: the client still does not hold the view.
    pub(super) fn held_way_back(&mut self, st: &St, how: PageMethod, origin: &[Value]) -> Result<bool, Signal> {
        let Some(pos) = self.held_position(st)? else {
            return Ok(false);
        };
        let Some(row) = Self::held_row_at(st, origin) else {
            return Ok(false);
        };
        let (step, back) = (Self::held_search(how), Visit::Row(row));
        if pos.at != Some(row) {
            self.assume_miss(st, step, HeldPosition { at: Some(row), ..pos });
            st.borrow_mut().window.by_last = false;
            self.run_visit(st, back)?;
        }
        Ok(true)
    }

    /// Flags a step onto the blank line of a page with OnNextRecord: the page is not asked before it, which only the probe
    /// measures (corpus PR 2632, the cells of GFindEdit and GCFindEdit).
    fn assume_blank_unasked(&self, st: &St) {
        if self.declares(st, "onnextrecord") {
            assume(Assumption::LastLongListCode);
        }
    }

    /// Flags a search that compares noted values (`noted`) where a read of the control does not give them (`row_expr_value`).
    fn assume_noted_column(&self, st: &St, noted: bool) {
        if noted && !st.borrow().row_exprs_live {
            assume(Assumption::LastLongListCode);
        }
    }

    /// Whether the client has a value of function column `idx` for every row the search compares: noted before, or by the visit.
    fn values_noted(&mut self, st: &St, idx: usize, from_here: bool, walk: &[Visit]) -> bool {
        let by_visit = self.columns_of_a_visit(st).contains(&idx);
        let noted = |row: usize| {
            let key = st.borrow().window[row].key.clone();
            Self::noted_row_value(st, &key, idx).is_some()
        };
        (!from_here || noted(0))
            && walk.iter().all(|visit| match *visit {
                Visit::Row(row) => by_visit || noted(row),
                Visit::Blank => true,
            })
    }

    /// Whether held row `row`, which the client stands on, shows `wanted`. A function column (`noted`) shows the value the client
    /// noted; the search does not run it.
    fn held_row_shows(&mut self, st: &St, row: usize, idx: usize, noted: bool, wanted: &Value) -> Result<bool, Signal> {
        if !noted {
            return Ok(Self::variant_matches(&self.control_value(st, idx)?, wanted));
        }
        let key = st.borrow().window[row].key.clone();
        let value = Self::noted_row_value(st, &key, idx);
        self.noted_matches(st, idx, value, wanted)
    }

    /// The walk of a search reaches the blank line and compares it like a row; whether it shows `wanted`. The cursor stays on it
    /// then, and also when the search came from it (`from_it`).
    fn search_blank_line(
        &mut self,
        st: &St,
        idx: usize,
        noted: bool,
        wanted: &Value,
        from_it: bool,
    ) -> Result<bool, Signal> {
        // A function column and a page variable show what OnAfterGetCurrRecord on the blank line left, a field its initial value.
        if noted || Self::control_var(page_of(&self.engine(), st), idx).is_some() {
            let visit = self.blank_line_visit(st);
            let shown = self.torn_down_on_error(st, visit)?;
            let found = if noted {
                let value = shown.into_iter().find(|(c, _)| *c == idx).map(|(_, v)| v);
                self.noted_matches(st, idx, value, wanted)?
            } else {
                let cursor = std::mem::replace(&mut st.borrow_mut().cursor, Cursor::NewLine);
                let here = self.control_value(st, idx);
                st.borrow_mut().cursor = cursor;
                Self::variant_matches(&here?, wanted)
            };
            if found || from_it {
                self.stand_on_new_line(st)?;
            }
            return Ok(found);
        }
        let rec = self.page_rec(st);
        let table = rec.borrow().table as usize;
        let held = rec.borrow().fields.clone();
        rec.borrow_mut().fields = self.initial_fields(table);
        let here = self.control_value(st, idx);
        rec.borrow_mut().fields = held;
        let found = Self::variant_matches(&here?, wanted);
        if found || from_it {
            self.land_on_new_line(st)?;
        } else {
            self.run_visit(st, Visit::Blank)?;
        }
        Ok(found)
    }

    /// What the client does when the walk of an editable list reaches the blank line: `blank_line_visit`, then the last row is
    /// read again (`...;R41;F0;C0;F0;R41;R41;F41;C41;F41`, corpus LastOnLongListStepsAfterLast.al). A page without
    /// OnAfterGetCurrRecord runs the columns once and reads nothing more (`R20;{R,F}21..<n>;F0`).
    pub(super) fn blank_line_read(&mut self, st: &St) -> Result<(), Signal> {
        self.blank_line_visit(st)?;
        if self.current_record_heard(st) {
            self.populate_current_pair_first(st)?;
        }
        Ok(())
    }

    /// The client passes the blank line of an editable list without staying on it: the function columns on the empty record,
    /// OnAfterGetCurrRecord on it, the columns again (`F0;C0;F0`); no OnAfterGetRecord. Rec is then the last row held, or, on a
    /// page without OnAfterGetCurrRecord, the record it was. Gives the values the client notes for the columns.
    fn blank_line_visit(&mut self, st: &St) -> Result<RowExprs, Signal> {
        let rec = self.page_rec(st);
        let table = rec.borrow().table as usize;
        let last = st.borrow().window.last().map(|w| w.stored.clone());
        let held = rec.borrow().fields.clone();
        rec.borrow_mut().fields = self.initial_fields(table);
        let columns = self.expression_columns(st, true);
        if !columns.is_empty() {
            assume(Assumption::LastLongListCode);
        }
        let shown = self.run_row_exprs(st, &columns);
        if !self.current_record_heard(st) {
            rec.borrow_mut().fields = held;
            return Ok(shown);
        }
        let ran = self
            .page_trigger(st, "onaftergetcurrrecord", vec![])
            .and_then(|_| self.page_event(st, "onaftergetcurrrecordevent", None, None));
        let columns = self.columns_to_walk(st);
        let shown = self.run_row_exprs(st, &columns);
        rec.borrow_mut().fields = last.map_or(held, Into::into);
        ran.map(|_| shown)
    }

    /// The function columns that run around OnAfterGetCurrRecord when the cursor goes onto the blank line of a list whose
    /// `Last` walked them (`F0;C0;F0`, corpus LastOnLongListStepsAfterLast.al `E_Next`); none on any other page.
    pub(in crate::pages) fn blank_line_columns(&mut self, st: &St) -> Vec<usize> {
        if !self.holds_view(st) {
            return Vec::new();
        }
        let columns = self.expression_columns(st, true);
        if !columns.is_empty() {
            assume(Assumption::LastLongListCode);
        }
        columns
    }

    /// The parts of a host read at every row a GoToKey or GoToRecord passes (`R1;R1;C1;P1;Q1;R2;...`); at the row it finds
    /// (`found`) the move itself makes them read.
    pub(super) fn sync_parts_on_scan_step(&mut self, st: &St, found: bool) -> Result<(), Signal> {
        if found || st.borrow().parts.is_empty() || !self.holds_view(st) {
            return Ok(());
        }
        assume(Assumption::LastLongListCode);
        self.sync_parts(st)
    }
}
