//! The reads of a move onto a row the client holds (`read_client_row`), and which held row or blank line a move goes to on a
//! page that serves its rows from OnFindRecord (`held_step`, the one table; entry points `held_move_before_save` and
//! `held_move_after_save`, asked by `page_move`; `held_view_page` is its allowlist, also of the landing of a test filter).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

use crate::pages::pinned_shape::TestCall;
use crate::pages::sourceless_host_filter::ProbeCalls;

/// The refusal of a move that meets a held row the table no longer has, where what BC does is not served.
fn gone_held_row<T>() -> Result<T, Signal> {
    unsupported("a move onto a row the client holds that the table no longer has (not pinned)")
}

/// The row trigger sets the held-row moves are measured on: OnFindRecord, OnNextRecord, OnAfterGetRecord, OnAfterGetCurrRecord.
const HELD_TRIGGER_SETS: [[bool; 4]; 5] = [
    [true, false, false, false],
    [true, true, false, false],
    [true, false, true, true],
    [true, true, true, true],
    [false, false, true, true],
];

/// Where the cursor stands in the rows a page holds.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum HeldAt {
    Row(usize),
    /// The untouched blank line below the rows, or the untouched line `New()` started below the first row.
    BlankLine {
        below_first_row: bool,
    },
    /// The first row, reached from the line `New()` started below it, which is still there (`RowBlock::new_line_below_first`).
    FirstRowAboveNewLine,
    /// The view holds no row.
    NoRow,
}

/// What a move does on the rows a page holds: it runs the blank line `blank_lines` times, then reads the held row `read`, and
/// answers `answer`. A move that does neither runs nothing and saves nothing.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
struct HeldStep {
    blank_lines: u8,
    read: Option<usize>,
    answer: bool,
}

/// The step of `how` from `at` on a page that holds the `rows` rows of its whole view, with a blank line below them or not. The
/// page is never asked for a row (assumption `page-moves-in-held-rows`). `None`: not measured.
fn held_step(how: PageMethod, at: HeldAt, rows: usize, blank_line: bool) -> Option<HeldStep> {
    let step = |blank_lines, read, answer| {
        Some(HeldStep {
            blank_lines,
            read,
            answer,
        })
    };
    let line = u8::from(blank_line);
    match (how, at) {
        (PageMethod::First, HeldAt::Row(0)) => step(0, None, true),
        (PageMethod::First, HeldAt::Row(_) | HeldAt::BlankLine { .. }) => step(0, Some(0), true),
        (PageMethod::Last, HeldAt::Row(i)) if i + 1 == rows && !blank_line => step(0, None, true),
        (PageMethod::Last, HeldAt::Row(i)) if i + 1 == rows => step(2, Some(i), true),
        (PageMethod::Last, HeldAt::Row(_)) => step(line, Some(rows - 1), true),
        (PageMethod::Last, HeldAt::BlankLine { .. }) => step(1, Some(rows - 1), true),
        (PageMethod::Last, HeldAt::NoRow) => step(2 * line, None, false),
        (PageMethod::Next, HeldAt::FirstRowAboveNewLine) => step(1, None, true),
        (PageMethod::Next, HeldAt::Row(i)) if i + 1 < rows => step(0, Some(i + 1), true),
        (PageMethod::Next, HeldAt::Row(_)) => step(line, None, blank_line),
        (PageMethod::Previous, HeldAt::Row(i)) if i > 0 => step(0, Some(i - 1), true),
        (PageMethod::Previous, HeldAt::BlankLine { below_first_row: true }) => step(0, Some(0), true),
        (PageMethod::First | PageMethod::Next, HeldAt::NoRow) => step(0, None, false),
        _ => None,
    }
}

impl Session {
    /// Whether the test call that runs now, on the page or on another page of its tree, is one the walks have (assumption
    /// `page-moves-in-held-rows`), or the open itself, which forgets the call (`PageState::forget_pinned_scenario`). Every other
    /// call (GoToKey, GoToRecord, a field search, an action, ...) is not measured.
    pub(super) fn walked_call(st: &St) -> bool {
        use PageMethod as M;
        let (root, _) = Self::tree_root(st);
        let root = root.borrow();
        match root.probe_call {
            None => root.probe_calls == ProbeCalls::Start,
            Some((_, call)) => matches!(
                call,
                TestCall::Page(M::First | M::Last | M::Next | M::Previous | M::New)
                    | TestCall::Read
                    | TestCall::Write(_)
                    | TestCall::Other(M::SetFilter)
            ),
        }
    }

    /// Whether the held-row moves and the landing of a test filter are measured on `st` for the call that runs now.
    pub(super) fn held_view_page(&self, st: &St) -> bool {
        Self::walked_call(st) && self.held_page_shape(st)
    }

    /// The pages the held-row moves and the landing of a test filter are measured on: a Worksheet or List of its own, or the only
    /// part of a Card or Document, a ListPart linked by fields without a Provider; opened by the test with OpenEdit or OpenView;
    /// one of the row trigger sets of `HELD_TRIGGER_SETS` and no OnNewRecord, OnInsertRecord or OnDeleteRecord; no page
    /// extension, no subscriber, no SourceTableView, no tree; the primary key, ascending. A stored source without OnOpenPage;
    /// an OnFindRecord that answers what a find with its Which gives.
    pub(super) fn held_page_shape(&self, st: &St) -> bool {
        if !matches!(
            Self::part_host_opened(st),
            Some((true, PageMode::Edit | PageMode::View, false, false))
        ) || !self.is_list(st)
            || !self.has_source(st)
        {
            return false;
        }
        let triggers = [
            "onfindrecord",
            "onnextrecord",
            "onaftergetrecord",
            "onaftergetcurrrecord",
        ]
        .map(|t| self.declares(st, t));
        let (in_order, temporary) = {
            let rec = self.page_rec(st);
            let r = rec.borrow();
            (r.key == 0 && r.ascending, r.temporary)
        };
        let facts = |p: &St| &self.engine.object_facts[p.borrow().object as usize];
        let kind = |p: &St| facts(p).page_type.clone();
        let host = st.borrow().host.clone();
        let place = match host {
            None => {
                matches!(kind(st), Some(ir::PageType::Worksheet | ir::PageType::List)) && st.borrow().parts.is_empty()
            }
            Some((host, control)) => host.upgrade().is_some_and(|host| {
                let engine = self.engine();
                let linked = page_of(&engine, &host).controls[control]
                    .part_link
                    .as_ref()
                    .is_some_and(|l| {
                        l.provider.is_none()
                            && l.view.is_none()
                            && !l.entries.is_empty()
                            && l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..)))
                    });
                linked
                    && host.borrow().host.is_none()
                    && host.borrow().parts.len() == 1
                    && matches!(kind(&host), Some(ir::PageType::Card | ir::PageType::Document))
                    && kind(st) == Some(ir::PageType::Other("listpart".into()))
                    && self.unextended_unsubscribed(&host)
            }),
        };
        place
            && in_order
            && HELD_TRIGGER_SETS.contains(&triggers)
            && !["onnewrecord", "oninsertrecord", "ondeleterecord"]
                .iter()
                .any(|t| self.declares(st, t))
            && (temporary || !self.declares(st, "onopenpage"))
            && !facts(st).has_source_table_view
            && self.unextended_unsubscribed(st)
            && self.tree_indentation(st).is_none()
            && (!triggers[0] || self.onfindrecord_is_a_plain_find(st, "-"))
    }

    /// The blank line as the walks have it on an open page of `held_view_page`: there with OpenEdit, not there with OpenView but
    /// on a temporary Worksheet. A page opened for edit that allows no insert is not measured.
    pub(super) fn held_line_measured(&self, st: &St) -> bool {
        let s = st.borrow();
        match (s.mode, s.new_line) {
            (PageMode::Edit, true) | (PageMode::View, false) => true,
            (PageMode::View, true) => {
                let kind = &self.engine.object_facts[s.object as usize].page_type;
                *kind == Some(ir::PageType::Worksheet) && self.page_rec(st).borrow().temporary
            }
            _ => false,
        }
    }

    /// A move of the test client. On a page of `held_view_page` it notes whether `Last` put the cursor where it stands.
    pub(super) fn test_move(&mut self, st: &St, how: PageMethod) -> Result<Value, Signal> {
        let answer = self.page_move(st, how)?;
        if self.held_view_page(st) {
            let by_last = how == PageMethod::Last && matches!(answer, Value::Boolean(true));
            st.borrow_mut().window.by_last = by_last;
        }
        Ok(answer)
    }

    /// Where the cursor stands when the rows the page holds are the rows of its view now, all inside one load; `None` when they
    /// are not (code stored or deleted a row since the landing: not measured), or on a line the test typed in.
    fn held_at(&mut self, st: &St) -> Result<Option<HeldAt>, Signal> {
        let (cursor, draft, dirty, stale, short) = {
            let s = st.borrow();
            let short = s.window.is_empty() || s.window.short_from_start();
            (s.cursor, s.draft, s.dirty, s.stale, short)
        };
        if stale || !short || !self.held_line_measured(st) {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let view = self.view_rows(&rec, load_size())?;
        {
            let s = st.borrow();
            let held = s.window.iter().map(|w| &w.key);
            if view.len() != s.window.len()
                || !view
                    .iter()
                    .zip(held)
                    .all(|(r, k)| Self::same_key(&table.primary_key(r), k))
            {
                return Ok(None);
            }
        }
        if view.is_empty() {
            return Ok((cursor != Cursor::Row && !dirty).then_some(HeldAt::NoRow));
        }
        match cursor {
            Cursor::NewLine => {
                let s = st.borrow();
                let below_first_row = s.after_new.as_ref().is_some_and(|anchor| {
                    let key = table.primary_key(anchor);
                    s.window.first().is_some_and(|w| Self::same_key(&w.key, &key))
                });
                Ok((!dirty).then_some(HeldAt::BlankLine { below_first_row }))
            }
            Cursor::Row if !draft => {
                let key = self.row_key(&rec)?;
                let s = st.borrow();
                let at = s.window.iter().position(|w| Self::same_key(&w.key, &key));
                Ok(at.map(|i| match i {
                    0 if s.window.new_line_below_first && !dirty => HeldAt::FirstRowAboveNewLine,
                    i => HeldAt::Row(i),
                }))
            }
            _ => Ok(None),
        }
    }

    /// `how` where it saves nothing: First on the first row (also a changed one), Last on an unchanged last row, and every move
    /// off the blank line or without a row. `None`: the move goes on.
    pub(super) fn held_move_before_save(&mut self, st: &St, how: PageMethod) -> Result<Option<bool>, Signal> {
        if !self.held_view_page(st) {
            return Ok(None);
        }
        let Some(at) = self.held_at(st)? else {
            return Ok(None);
        };
        let (rows, dirty, by_last) = {
            let s = st.borrow();
            (s.window.len(), s.dirty, s.window.by_last)
        };
        let asks_page = self.declares(st, "onfindrecord");
        let ends_here = match (how, at) {
            // An unchanged first row has nothing to save: `held_move_after_save`, behind the pinned rules that read nothing.
            (PageMethod::First, HeldAt::Row(0)) => dirty,
            // Measured right after another Last only. The first Last on a view of one row runs the blank line once
            // (QjPartPropagation.al:1552 QL_Both_NewPartRow_PartModifiesHost `log-new`).
            (PageMethod::Last, HeldAt::Row(i)) => {
                i + 1 == rows && !dirty && by_last && (asks_page || st.borrow().new_line)
            }
            (_, HeldAt::FirstRowAboveNewLine) => true,
            // Off the blank line the pinned lists keep their own rule (`off_new_line_pinned`).
            (PageMethod::First, HeldAt::BlankLine { .. }) => {
                asks_page || self.off_new_line_pinned(st, how)? != Some(true)
            }
            (_, HeldAt::BlankLine { .. }) => asks_page || self.off_new_line_pinned(st, how)? == Some(false),
            (_, HeldAt::NoRow) => asks_page,
            _ => false,
        };
        if !ends_here {
            return Ok(None);
        }
        self.run_held_step(st, how, at)
    }

    /// `how` from a held row to another held row or the blank line, after the row it leaves was saved. `None` where the page
    /// reads what `move_in_client_rows` reads anyway, or the step is not measured.
    pub(super) fn held_move_after_save(&mut self, st: &St, how: PageMethod) -> Result<Option<bool>, Signal> {
        if !self.declares(st, "onfindrecord") || !self.held_view_page(st) {
            return Ok(None);
        }
        let Some(at @ HeldAt::Row(i)) = self.held_at(st)? else {
            return Ok(None);
        };
        let (rows, blank_line, settled, read_to_end) = {
            let s = st.borrow();
            (s.window.len(), s.new_line, s.settled_first_row, s.window.read_to_end)
        };
        let row_triggers = self.declares(st, "onaftergetrecord");
        let asks_next = self.declares(st, "onnextrecord");
        let differs = match how {
            PageMethod::First => (i == 0 && !settled) || (i > 0 && !row_triggers),
            PageMethod::Last => i + 1 < rows && (!row_triggers || blank_line),
            PageMethod::Next => asks_next && (!row_triggers || (i + 1 == rows && (blank_line || !read_to_end))),
            PageMethod::Previous => asks_next && !row_triggers,
            _ => false,
        };
        if !differs {
            return Ok(None);
        }
        self.run_held_step(st, how, at)
    }

    fn run_held_step(&mut self, st: &St, how: PageMethod, at: HeldAt) -> Result<Option<bool>, Signal> {
        let (rows, blank_line) = {
            let s = st.borrow();
            (s.window.len(), s.new_line)
        };
        let Some(step) = held_step(how, at, rows, blank_line) else {
            return Ok(None);
        };
        assume(Assumption::PageMovesInHeldRows);
        let anchor = match at {
            HeldAt::BlankLine { .. } => st.borrow_mut().take_after_new(),
            // Back on the line below the first row, as `New()` left it.
            HeldAt::FirstRowAboveNewLine => Some(self.page_rec(st).borrow().fields.to_vec()),
            _ => None,
        };
        for _ in 0..step.blank_lines {
            self.land_on_new_line(st)?;
        }
        if let Some(row) = step.read {
            {
                let mut s = st.borrow_mut();
                s.draft = false;
                s.cursor = Cursor::Row;
            }
            self.read_client_row(st, row)?;
        }
        if at == HeldAt::FirstRowAboveNewLine {
            st.borrow_mut().after_new = anchor;
        } else if matches!(how, PageMethod::First | PageMethod::Previous)
            && at == (HeldAt::BlankLine { below_first_row: true })
        {
            st.borrow_mut().window.new_line_below_first = true;
        }
        Ok(Some(step.answer))
    }

    /// Whether `st` is a page of `held_view_page` with OnFindRecord, with its blank line as the walks have it.
    pub(super) fn held_find_page(&self, st: &St) -> bool {
        self.declares(st, "onfindrecord") && self.held_line_measured(st) && self.held_view_page(st)
    }

    /// A part of `held_find_page` while the test moves its host with one of the moves the `_H` walks have.
    fn held_find_part(&self, st: &St) -> bool {
        use PageMethod as M;
        let (root, on_part) = Self::tree_root(st);
        let host_moves = matches!(
            root.borrow().probe_call,
            Some((false, TestCall::Page(M::First | M::Next | M::Previous)))
        );
        on_part.is_some() && host_moves && self.held_find_page(st)
    }

    /// The host moves off a row whose part shows no row and no blank line: Rec is the blank record with the link value of the
    /// host's old row on it, and OnFindRecord(`=><`) starts there. So the way from a host row without lines back to one before it
    /// lands on the last line (assumption `page-moves-in-held-rows`, step `14 HFirst` of the `_View_H` walks). `sync_part` asks
    /// it before the new link filters are set. The assumption is marked where that shows, in `held_part_reads_up`.
    pub(super) fn held_part_leaves_empty_view(&mut self, st: &St) -> Result<(), Signal> {
        let no_row = {
            let s = st.borrow();
            s.cursor == Cursor::None && s.window.is_empty()
        };
        if no_row && self.held_find_part(st) {
            self.stamp_from_filters(st, false)?;
        }
        Ok(())
    }

    /// The read of a part that lands on the last row of its view (`landed`, the only row read down), as after a host move: it reads
    /// every row above, then the row it landed on again, and holds the whole view (assumption `page-moves-in-held-rows`, step
    /// `14 HFirst` of the `_H` walks). `false`: another part, a view of one row, or one that fills a window (not measured).
    pub(super) fn held_part_reads_up(&mut self, st: &St, landed: &[WindowRow]) -> Result<bool, Signal> {
        let [last] = landed else {
            return Ok(false);
        };
        if !self.held_find_part(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let rows = self.view_rows(&rec, load_size())?.len();
        if rows < 2 || fills_a_load(rows) {
            return Ok(false);
        }
        assume(Assumption::PageMovesInHeldRows);
        let mut held = Vec::new();
        while self.nav_next(st, -1)? {
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            held.push(WindowRow {
                key,
                stored,
                shown: rec.borrow().fields.to_vec(),
            });
        }
        held.reverse();
        held.push(last.clone());
        rec.borrow_mut().fields = last.stored.clone().into();
        let row_triggers = self.declares(st, "onaftergetrecord");
        if row_triggers {
            self.populate_current(st)?;
            self.nav_find(st, "=")?;
        }
        rec.borrow_mut().fields = last.shown.clone().into();
        self.set_xrec_fields(st, last.stored.clone());
        {
            let mut s = st.borrow_mut();
            s.window.set_rows(held);
            s.window.read_to_end = true;
        }
        if row_triggers {
            self.page_trigger(st, "onaftergetrecord", vec![])?;
        }
        Ok(true)
    }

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
        // So do the pages with OnFindRecord and no row trigger of `held_view_page` (assumption `page-moves-in-held-rows`).
        if !self.declares(st, "onaftergetcurrrecord")
            && (self.declares(st, "onaftergetrecord")
                || self.filtered_find_list_without_row_triggers(st)
                || self.held_view_page(st))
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

#[cfg(test)]
mod tests {
    use super::*;

    fn step(blank_lines: u8, read: Option<usize>, answer: bool) -> Option<HeldStep> {
        Some(HeldStep {
            blank_lines,
            read,
            answer,
        })
    }

    /// The corpus pins these once pull request 2821 lands (assumption `page-moves-in-held-rows`); until then this holds
    /// the table of moves apart from the pages that reach it.
    #[test]
    fn a_held_move_reads_a_held_row_and_runs_the_blank_line_as_the_walks_count_it() {
        use HeldAt::{FirstRowAboveNewLine, NoRow, Row};
        let line = HeldAt::BlankLine { below_first_row: false };
        let new_line = HeldAt::BlankLine { below_first_row: true };
        use PageMethod::{First, Last, Next, Previous};
        for (how, at, blank_line, want) in [
            (First, Row(0), true, step(0, None, true)),
            (First, Row(2), true, step(0, Some(0), true)),
            (First, line, true, step(0, Some(0), true)),
            (First, NoRow, true, step(0, None, false)),
            (Last, Row(0), true, step(1, Some(2), true)),
            (Last, Row(0), false, step(0, Some(2), true)),
            (Last, Row(2), true, step(2, Some(2), true)),
            (Last, Row(2), false, step(0, None, true)),
            (Last, line, true, step(1, Some(2), true)),
            (Last, NoRow, true, step(2, None, false)),
            (Last, NoRow, false, step(0, None, false)),
            (Next, Row(0), true, step(0, Some(1), true)),
            (Next, Row(2), true, step(1, None, true)),
            (Next, Row(2), false, step(0, None, false)),
            (Next, FirstRowAboveNewLine, true, step(1, None, true)),
            (Next, NoRow, true, step(0, None, false)),
            (Previous, Row(2), true, step(0, Some(1), true)),
            (Previous, Row(0), true, None),
            (Previous, line, true, None),
            (Previous, new_line, true, step(0, Some(0), true)),
            (Previous, NoRow, true, None),
            (Next, line, true, None),
            (Last, FirstRowAboveNewLine, true, None),
            (First, FirstRowAboveNewLine, true, None),
        ] {
            assert_eq!(
                held_step(how, at, 3, blank_line),
                want,
                "{how:?} from {at:?}, blank line {blank_line}"
            );
        }
    }
}
