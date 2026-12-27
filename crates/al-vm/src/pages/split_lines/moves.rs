//! The moves of a page that walks the rows it lists (`SplitLines`) and not the rows of its view: `First`, `Last`, `Next`,
//! `Previous`, the steps of the three `Find...Field` searches, and a `GoToKey` behind a blank line. Measured on BC 28.5, a List
//! and a part alike (corpus branch probe-autosplitkey-numbering, "ASN Listed Moves"): a line typed with the key 35 below 10 leaves
//! the list 10, 35, 20, 30, every move steps along it and none reads the rows again.
//!
//! The list is walked where it is not the view (`SplitLines::is_not_the_view`), on a page whose reads no trigger sees. Every
//! other page keeps the moves of `rows.rs`. A step that lands where those land is no assumption. Any other one is: at once, or,
//! where only the test's calls can read the page (`split_read_by_test_only`), when its row is read (`split_move_read`).
//!
//! Entry points: `walks_split_list`, `split_list_move` (by `page_move`), `split_line_now`, `split_land_on` (by
//! `page_find_field`), `split_find_field`, `split_go_to_key` (by `page_go_to_key`), `split_moves_from_action_row` (by
//! `page_op_answering`, on every page: the start row of a move after an action).

use super::*;
use al_builtins::page_op::PageOp;

/// What a search of the listed rows found.
pub(in crate::pages) enum Found {
    Yes,
    /// `searched`: there was a row to look at.
    No {
        searched: bool,
    },
}

impl SplitLines {
    /// The list shows a blank line between two rows, a saved line at another place than its key has in the view or one that no
    /// row has, or a page with OnInsertRecord kept the blank line of its empty list above the first line it saved.
    fn is_not_the_view(&self) -> bool {
        let mut below_first_row = self.rows.iter().skip_while(|r| r.is_none()).skip_while(|r| r.is_some());
        self.out_of_order || self.blank_first || !self.unstored.is_empty() || below_first_row.any(Option::is_some)
    }

    /// The list differs from the view only by what the page's OnInsertRecord left: New(), First(), Next(), Previous() and Last()
    /// are measured there, GoToKey is not.
    fn only_walked(&self) -> bool {
        self.waiting.is_empty() && (self.blank_first || !self.unstored.is_empty())
    }

    /// The current line stands between the keys of the rows listed right above and below it.
    pub(super) fn in_key_order(&self) -> bool {
        let (above, below) = self.rows.split_at(self.cur.min(self.rows.len()));
        let Some(Some(key)) = below.first() else { return true };
        let less = |a: &RowKey, b: &RowKey| {
            let order = a.iter().zip(b).map(|(a, b)| ops::compare(a, b).ok());
            order.flatten().find(|o| o.is_ne()).is_none_or(|o| o.is_lt())
        };
        above.iter().rev().flatten().next().is_none_or(|a| less(a, key))
            && below.iter().skip(1).flatten().next().is_none_or(|b| less(key, b))
    }

    /// The list tells where `how` goes from line `from`: it has a stored row, and a list of a full load is known only inside.
    /// `saved`: changes came with the save of the line the page leaves. On an empty list those of its OnInsertRecord lead a move
    /// to other lines than the list has, by a rule the cells do not show.
    fn knows_move(&self, how: PageMethod, from: usize, saved: bool) -> bool {
        let Some(last_row) = self.rows.iter().rposition(Option::is_some) else {
            return false;
        };
        if saved && self.blank_first && self.rows.iter().flatten().count() == 1 {
            return false;
        }
        self.rows.len() < load_size()
            || match how {
                PageMethod::First | PageMethod::Last => false,
                PageMethod::Previous => from > 1 && from <= last_row,
                _ if self.rows.get(from).is_none_or(Option::is_none) => from > 0,
                _ => from + 1 < last_row,
            }
    }
}

impl Session {
    /// The moves of page `st` walk its list (see the module comment).
    pub(in crate::pages) fn walks_split_list(&self, st: &St) -> bool {
        let (waits, own) = {
            let split = &st.borrow().split;
            (!split.waiting.is_empty(), !split.read_again && split.is_not_the_view())
        };
        waits || own && (self.split_reads_unseen(st) || self.split_page_registered(st))
    }

    /// The page kinds the cells have (corpus pull request 2824): a List or a Worksheet the test opened, and a ListPart on a Card or
    /// on a Document. The part of the Document is not measured over a temporary table.
    pub(super) fn split_kind_measured(&self, st: &St) -> bool {
        match self.page_type(st) {
            Some(al_ir::PageType::List | al_ir::PageType::Worksheet) => st.borrow().host.is_none(),
            Some(al_ir::PageType::Other(kind)) if kind == "listpart" => match self.split_host_type(st) {
                Some(al_ir::PageType::Card) => true,
                Some(al_ir::PageType::Document) => !self.page_rec(st).borrow().temporary,
                _ => false,
            },
            _ => false,
        }
    }

    /// The page type of the host of part `st`.
    pub(super) fn split_host_type(&self, st: &St) -> Option<&al_ir::PageType> {
        let host = st.borrow().host.as_ref().and_then(|(host, _)| host.upgrade())?;
        self.page_type(&host)
    }

    /// The untouched blank line is one that an action which left Rec on a stored row is measured on: a line `New()` started, and
    /// the line the page shows by itself or a move reached: on a List or a part over a stored table, and on a Worksheet whose
    /// list has no row (codeunits "ASN Numbering Rec Untouched" and "ASN Numbering Temporary" there).
    pub(super) fn split_action_row_measured(&self, st: &St) -> bool {
        let (by_new, no_row) = {
            let s = st.borrow();
            (!s.placeholder_line, s.split.rows.iter().all(Option::is_none))
        };
        let shown_line_measured = match self.is_worksheet(st) {
            true => no_row,
            false => !self.page_rec(st).borrow().temporary,
        };
        self.split_kind_measured(st) && (by_new || shown_line_measured)
    }

    /// An action ran on a page kind or a blank line that is not measured: the line stays below the row it was started on, above
    /// the row that is stored after that one now.
    pub(super) fn split_line_stays(&mut self, st: &St) -> Result<(), Signal> {
        let (above, end) = {
            let split = &st.borrow().split;
            let (place, blanks) = split.place();
            let above = split.rows[..split.cur.min(split.rows.len())]
                .iter()
                .rev()
                .flatten()
                .next();
            (above.cloned(), split.cur + (blanks - place) as usize + 1)
        };
        let Some(above) = above else { return Ok(()) };
        let rec = self.page_rec(st);
        let key = self.table(&rec)?.keys[0].to_vec();
        let at = Rc::new(RefCell::new(rec.borrow().clone()));
        for (&field, value) in key.iter().zip(above) {
            at.borrow_mut().fields[field] = value;
        }
        let below = self.split_walk(&at, 1)?;
        let rows = &mut st.borrow_mut().split.rows;
        rows.truncate(end);
        rows.extend(below);
        Ok(())
    }

    /// The test's call `how` on page `st`, run by `go`: every move after an action that left Rec on a stored row starts from that
    /// row (`split_stands_on_action_row`; 760 cells on a List, a Worksheet and two kinds of part, all with a line `New()`
    /// started, so a move from another blank line starts there). First, Last, GoToKey, GoToRecord and FindFirstField start
    /// nowhere: only their miss leaves the page where it stood. A search that ends as it does from the blank line is no
    /// assumption.
    pub(in crate::pages) fn split_moves_from_action_row(
        &mut self,
        st: &St,
        how: PageMethod,
        args: &mut [Value],
        go: impl FnOnce(&mut Self, &mut [Value]) -> Result<Value, Signal>,
    ) -> Result<Value, Signal> {
        if !st.borrow().split.action_row || st.borrow().placeholder_line {
            return go(self, args);
        }
        match how {
            PageMethod::Next | PageMethod::Previous => {
                self.split_stands_on_action_row(st)?;
                go(self, args)
            }
            PageMethod::FindNextField | PageMethod::FindPreviousField => {
                let result_used = self.pages.result_used;
                let stands = self.split_leaves_line_for_action_row(st)?;
                let up = how == PageMethod::FindPreviousField;
                let passed = stands && up && self.split_search_passes(st, args, result_used)?;
                let found = go(self, args);
                // From the blank line FindNextField has no row to look at and answers No.
                if passed || stands && !up && !matches!(found, Ok(Value::Boolean(false))) {
                    assume(Assumption::AutoSplitKeyListedLines);
                }
                found
            }
            PageMethod::First
            | PageMethod::Last
            | PageMethod::GoToKey
            | PageMethod::GoToRecord
            | PageMethod::FindFirstField => {
                let r = go(self, args);
                if Self::on_line_without_value(st) {
                    st.borrow_mut().split.action_row = true;
                }
                r
            }
            _ => go(self, args),
        }
    }

    /// FindPreviousField from the row the page stands on ends elsewhere than from the blank line below the last row: that row or
    /// one below it shows the value too, or no row is above it and the miss raises nothing.
    fn split_search_passes(&mut self, st: &St, args: &[Value], result_used: bool) -> Result<bool, Signal> {
        let [Value::TestControl(c), wanted, ..] = args else {
            return Ok(true);
        };
        let field = match control_of(c).target {
            ControlTarget::Control(idx) => match page_of(&self.engine(), st).controls[idx].binding {
                ir::Binding::Field(f) => Some(f),
                _ => None,
            },
            _ => None,
        };
        let Some(field) = field else { return Ok(true) };
        let rec = self.page_rec(st);
        if !result_used && self.split_walk(&rec, -1)?.is_empty() {
            return Ok(true);
        }
        let mut rows = self.split_walk(&rec, 1)?;
        rows.push(Some(self.row_key(&rec)?));
        for key in rows.iter().flatten() {
            if let Some(row) = self.split_stored_row(&rec, key)?
                && Self::variant_matches(&row[field], wanted)
            {
                return Ok(true);
            }
        }
        Ok(false)
    }

    /// The place of the page's current line in the list; `None`: it is not listed.
    pub(in crate::pages) fn split_line_now(&mut self, st: &St) -> Result<Option<usize>, Signal> {
        if st.borrow().split.rows.is_empty() {
            return Ok(None);
        }
        if !Self::on_listed_row(st) {
            return Ok(Some(st.borrow().split.cur));
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let listed = st.borrow().split.position(&key);
        // A row that left the list with the changes that arrived: the page still stands at its place.
        if listed.is_none() && self.split_page_registered(st) && self.split_stored_row(&rec, &key)?.is_none() {
            return Ok(Some(st.borrow().split.cur));
        }
        Ok(listed)
    }

    /// The test calls `method` on a TestPage or on a control of one: the marks that wait for the row to be read are set now.
    /// Taking `Filter` and its `SetFilter` and `SetCurrentKey` read no row: they read the rows again (`rows_read_again`).
    pub(in crate::pages) fn split_value_used(&self, recv: Option<&Value>, method: PageOp, args: usize) {
        let st = match recv {
            Some(Value::TestPage(st)) => st_of(st).clone(),
            Some(Value::TestControl(c)) => control_of(c).page.clone(),
            _ => return,
        };
        if std::mem::take(&mut st.borrow_mut().split.no_room_at_new) {
            assume(Assumption::AutoSplitKeyListedLines);
        }
        let rereads = matches!(
            method,
            PageOp::TestPageFilter
                | PageOp::TestPartFilter
                | PageOp::TestFilterSetFilter
                | PageOp::TestFilterSetCurrentKey
        );
        if !rereads {
            Self::split_move_read(&st);
        }
        // Code a control of a host runs can read its parts (`split_read_by_test_only`); a call that only reads the control runs none.
        let runs_code = match method {
            PageOp::TestActionInvoke
            | PageOp::TestFieldSetValue
            | PageOp::TestFieldLookup
            | PageOp::TestFieldDrillDown
            | PageOp::TestFieldAssistEdit => true,
            // `Value := ...`
            PageOp::TestFieldValue => args > 0,
            _ => false,
        };
        if runs_code && matches!(recv, Some(Value::TestControl(_))) {
            for (_, part) in &st.borrow().parts {
                Self::split_move_read(part);
            }
        }
    }

    /// The row the last move landed on is read (`moved_unpinned`).
    pub(in crate::pages) fn split_move_read(st: &St) {
        if std::mem::take(&mut st.borrow_mut().split.moved_unpinned) {
            assume(Assumption::AutoSplitKeyListedLines);
        }
    }

    /// Only the test's calls can read page `st`: the test opened it with OpenEdit, and the host of a part declares no code but
    /// its actions' OnAction, which runs only on a call of the test (the page itself declares none, `walks_split_list`).
    fn split_read_by_test_only(&self, st: &St) -> bool {
        let (host, part) = Self::tree_root(st);
        let quiet_host = || {
            let engine = self.engine();
            self.page_declares_within(&host, &[], &[])
                && page_of(&engine, &host).controls.iter().all(|c| {
                    use ir::ControlKind::{Action, ActionGroup, Field, Group, Part};
                    match c.kind {
                        Group | Field | Part | ActionGroup => c.triggers.is_empty(),
                        // Runs only when the test calls it (`split_value_used`).
                        Action => c.triggers.iter().all(|(name, _)| name == "onaction"),
                        _ => false,
                    }
                })
        };
        Self::part_host_opened(st) == Some((true, PageMode::Edit, false, false)) && (part.is_none() || quiet_host())
    }

    /// The move `how` along the list, after the line the page left was saved; `anchor` is the row that line was started below.
    /// `None`: the page does not walk its list, and the move reads the rows again.
    pub(in crate::pages) fn split_list_move(
        &mut self,
        st: &St,
        how: PageMethod,
        anchor: Option<&[Value]>,
    ) -> Result<Option<bool>, Signal> {
        let from = match self.walks_split_list(st) {
            true => self.split_line_now(st)?,
            false => None,
        };
        let saved = std::mem::take(&mut st.borrow_mut().split.saved);
        let Some(from) = from.filter(|&from| st.borrow().split.knows_move(how, from, saved)) else {
            SplitLines::rows_read_again(st);
            return Ok(None);
        };
        st.borrow_mut().split.cur = from;
        let view = self.split_view_target(st, how, anchor)?;
        let mut moved = if self.declares(st, "onaftergetcurrrecord") {
            if saved {
                self.split_changes_arrive(st, Call::Page)?;
            }
            let rec = self.page_rec(st);
            let mut lines = std::mem::take(&mut st.borrow_mut().split);
            let moved = lines.walk_reading_rows(how, |key| !matches!(self.split_stored_row(&rec, key), Ok(None)));
            st.borrow_mut().split = lines;
            moved
        } else {
            self.split_call(st, |lines, stored| lines.walk(how, saved, stored))?
        };
        if !st.borrow().new_line || self.part_control_read_only(st) {
            // The page offers no line below its last row.
            let split = &mut st.borrow_mut().split;
            if moved && split.rows.last().is_some_and(Option::is_none) && split.cur + 1 == split.rows.len() {
                split.rows.pop();
                (split.cur, moved) = (from, false);
            }
        }
        let to = st.borrow().split.cur;
        let key = st.borrow().split.rows.get(to).cloned().flatten().filter(|_| moved);
        // `First()` to the blank line of an empty list answers No.
        let lands = moved || how == PageMethod::First && st.borrow().split.blank_first;
        let as_main = match (&view, &key) {
            (Some(Some(view)), Some(key)) => Self::same_key(view, key) && !self.split_shows_old_values(st, key)?,
            (Some(None), None) => true,
            _ => false,
        };
        if lands && !self.split_land_on(st, to)? {
            return Ok(None);
        }
        if !as_main {
            // Both move to a row and answer Yes: nothing differs until that row is read.
            if matches!(view, Some(Some(_))) && key.is_some() && self.split_read_by_test_only(st) {
                st.borrow_mut().split.moved_unpinned = true;
            } else {
                assume(Assumption::AutoSplitKeyListedLines);
            }
        } else if moved && to + 1 == st.borrow().split.rows.len() {
            // The blank line below the last row, reached as in "Test Page New Row Line Tests".
            let split = &mut st.borrow_mut().split;
            if split.place().0 == 1 {
                split.pin_here();
            }
        }
        Ok(Some(moved))
    }

    /// The client shows other values of the row it lists under `key` than the stored ones.
    fn split_shows_old_values(&mut self, st: &St, key: &[Value]) -> Result<bool, Signal> {
        let Some(shown) = st.borrow().split.shown_row(key) else {
            return Ok(false);
        };
        let stored = self.split_stored_row(&self.page_rec(st), key)?;
        Ok(stored.is_none_or(|stored| !Self::same_values(&stored, &shown)))
    }

    /// The page goes to line `to` of its list, and keeps the list. `false`: the row is not stored any more, and the page
    /// reads its rows again.
    pub(in crate::pages) fn split_land_on(&mut self, st: &St, to: usize) -> Result<bool, Signal> {
        let line = st.borrow().split.rows.get(to).cloned();
        match line {
            Some(Some(key)) => {
                let rec = self.page_rec(st);
                let shown = st.borrow().split.shown_row(&key);
                let row = match shown {
                    Some(row) => Some(row),
                    None => self.split_stored_row(&rec, &key)?,
                };
                if let Some(row) = row {
                    rec.borrow_mut().fields = row.into();
                    {
                        let mut s = st.borrow_mut();
                        (s.cursor, s.split.cur) = (Cursor::Row, to);
                    }
                    let arrived = self.arrive(st);
                    self.torn_down_on_error(st, arrived)?;
                    return Ok(true);
                }
            }
            Some(None) => {
                {
                    let mut s = st.borrow_mut();
                    // The line an OnInsertRecord did not store is left too.
                    (s.draft, s.dirty, s.split.cur) = (false, false, to);
                }
                self.split_line_started_on(st, false)?;
                let lines = std::mem::take(&mut st.borrow_mut().split);
                let landed = self.land_on_new_line(st);
                st.borrow_mut().split = SplitLines {
                    pinned: None,
                    // A blank line that is walked to has no value yet.
                    first_value: false,
                    number: None,
                    ..lines
                };
                landed?;
                return Ok(true);
            }
            None => {}
        }
        SplitLines::rows_read_again(st);
        Ok(false)
    }

    /// The stored row the line the page leaves was started below: `anchor`, the row the page stood on at `New()`, or the last
    /// one when a `DeleteAll` made `New()` read the rows again (`NewLine::Last`).
    pub(in crate::pages) fn split_started_below(&mut self, st: &St, anchor: Vec<Value>) -> Result<Vec<Value>, Signal> {
        let above = match &st.borrow().split {
            SplitLines {
                out_of_order: false,
                rows,
                cur,
                ..
            } if cur + 1 == rows.len() => match &rows[..] {
                [.., Some(above), _] => above.clone(),
                _ => return Ok(anchor),
            },
            _ => return Ok(anchor),
        };
        let rec = self.page_rec(st);
        if Self::same_key(&above, &self.table(&rec)?.primary_key(&anchor)) {
            return Ok(anchor);
        }
        Ok(self.split_stored_row(&rec, &above)?.unwrap_or(anchor))
    }

    /// The key of the row `rows.rs` goes to with `how`, in the order of the view (`Some(None)`: no row, so the blank line or the
    /// line it stands on). `None`: it refuses the move.
    fn split_view_target(
        &mut self,
        st: &St,
        how: PageMethod,
        anchor: Option<&[Value]>,
    ) -> Result<Option<Option<RowKey>>, Signal> {
        let on_row = Self::on_listed_row(st);
        if let (PageMethod::First | PageMethod::Previous, Some(anchor), true) = (how, anchor, on_row)
            && self.saved_row_out_of_key_order(st, anchor.to_vec())?
        {
            return Ok(None);
        }
        let at = Rc::new(RefCell::new(self.page_rec(st).borrow().clone()));
        if let (PageMethod::Next, Some(anchor), true) = (how, anchor, on_row)
            && st.borrow().split.out_of_order
        {
            at.borrow_mut().fields = anchor.to_vec().into();
        }
        let (op, mut by) = match (how, on_row) {
            (PageMethod::First, _) => (RecordOp::FindFirst, vec![]),
            (PageMethod::Last, _) | (PageMethod::Previous, false) => (RecordOp::FindLast, vec![]),
            (PageMethod::Previous, true) => (RecordOp::Next, vec![Value::Integer(-1)]),
            (_, true) => (RecordOp::Next, vec![Value::Integer(1)]),
            (_, false) => return Ok(Some(None)),
        };
        self.ret_used = true;
        let found = match self.record_op(op, &at, &mut by)? {
            Value::Integer(n) => n != 0,
            found => matches!(found, Value::Boolean(true)),
        };
        Ok(Some(if found { Some(self.row_key(&at)?) } else { None }))
    }

    /// `GoToKey` looks for the key from the first line down and stops at a blank line: a row below one is not found. While
    /// changes wait it finds each listed row, also one that is gone. `None`: the search of `rows.rs` answers.
    pub(in crate::pages) fn split_go_to_key(&mut self, st: &St, want: &[Value]) -> Result<Option<bool>, Signal> {
        self.split_saved_line(st)?;
        if !self.walks_split_list(st) || st.borrow().split.only_walked() {
            return Ok(None);
        }
        let (blank, listed, waits) = {
            let split = &st.borrow().split;
            let blank = split.rows.iter().position(Option::is_none);
            (blank, split.position(want), !split.waiting.is_empty())
        };
        if blank.is_some() && listed > blank {
            assume(Assumption::AutoSplitKeyListedLines);
            return Ok(Some(false));
        }
        let Some(to) = listed.filter(|_| waits) else {
            return Ok(None);
        };
        if self.split_shows_old_values(st, want)? {
            assume(Assumption::AutoSplitKeyListedLines);
        }
        Ok(self.split_land_on(st, to)?.then_some(true))
    }

    /// `Find...Field` while changes wait: the client looks through the rows it lists and asks the server nothing. `None`: no
    /// change waits, the search moves the page.
    pub(in crate::pages) fn split_find_field(
        &mut self,
        st: &St,
        how: PageMethod,
        control: usize,
        wanted: &Value,
    ) -> Result<Option<Found>, Signal> {
        if st.borrow().split.waiting.is_empty() {
            return Ok(None);
        }
        self.save_row(st)?;
        st.borrow_mut().take_after_new();
        self.split_saved_line(st)?;
        let Some(from) = self
            .split_line_now(st)?
            .filter(|_| !st.borrow().split.waiting.is_empty())
        else {
            return Ok(None);
        };
        assume(Assumption::AutoSplitKeyListedLines);
        let rows: Vec<bool> = st.borrow().split.rows.iter().map(Option::is_some).collect();
        let lines: Vec<usize> = match how {
            PageMethod::FindFirstField => (0..rows.len()).collect(),
            PageMethod::FindNextField => (from + 1..rows.len()).collect(),
            _ => (0..from).rev().collect(),
        };
        let mut searched = false;
        for to in lines.into_iter().filter(|&to| rows[to]) {
            searched = true;
            if self.split_land_on(st, to)? && Self::variant_matches(&self.control_value(st, control)?, wanted) {
                return Ok(Some(Found::Yes));
            }
        }
        self.split_land_on(st, from)?;
        Ok(Some(Found::No { searched }))
    }

    /// Whether the row the page stands on was saved by New() below `anchor` and is not the row after `anchor` in key order. The
    /// client keeps such a row where it was started (corpus:"LT P81 Page Temp Source"/RunModal_TempRecord_NewRow
    /// RunModal_TempRecord_NewRow: N1 started below T1 shows as row 2), so key order and the client's order differ. A page that
    /// serves its rows from OnFindRecord or OnNextRecord is not asked.
    pub(in crate::pages) fn saved_row_out_of_key_order(&mut self, st: &St, anchor: Vec<Value>) -> Result<bool, Signal> {
        if self.declares(st, "onnextrecord") || self.declares(st, "onfindrecord") {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if self.stored_row(&rec)?.is_none() {
            return Ok(false);
        }
        let saved = rec.borrow().fields.clone();
        let table = self.table(&rec)?;
        let saved_key = table.primary_key(&saved);
        rec.borrow_mut().fields = anchor.into();
        self.ret_used = true;
        let mut pk = table.primary_key(&rec.borrow().fields);
        let found = matches!(self.record_op(RecordOp::Get, &rec, &mut pk)?, Value::Boolean(true));
        let next_is_saved = found && {
            self.ret_used = true;
            matches!(self.record_op(RecordOp::Next, &rec, &mut [Value::Integer(1)])?, Value::Integer(n) if n != 0)
                && Self::same_key(&table.primary_key(&rec.borrow().fields), &saved_key)
        };
        rec.borrow_mut().fields = saved;
        Ok(found && !next_is_saved)
    }
}
