//! FindFirstField, FindNextField and FindPreviousField on a TestPage: the search over the rows, the move back after a miss, and
//! where a page stands after a miss of these calls, of GoToKey and of GoToRecord when the row it stood on is gone.

use super::*;
use crate::hostvalues::SYSTEM_ID;
use crate::pages::blank_record::NoRow;
use crate::pages::split_lines::Found;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// What a call of the test that moves the page started from, read before the page saves or moves.
pub(super) struct MissFrom {
    fields: Vec<Value>,
    /// On a row the page read, not on a new record or a new line.
    on_row: bool,
    /// Opened to view or to edit, on a row with nothing typed, not a temporary source.
    pub settled: bool,
    /// A new record with nothing typed.
    pub untouched_new: bool,
}

/// Where a page stands after a miss once the row it stood on is gone: the table no longer has it under its key, deleted or
/// renamed (assumption row-gone-miss).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum GoneRowEnd {
    /// A card: the last row of its view, a blank record when the view is empty.
    LastRow,
    /// A list with a new line: that line. FindPreviousField keeps the row.
    NewLine,
    /// A list with no new line (opened to view, not editable, or taking no insert): the row it stood on.
    SameRow,
    /// No cell measured the page with its row gone, or the row is stored outside the filter of the page. The page goes back to the
    /// row it stood on, and GoToKey or GoToRecord as a statement on a page that is neither a list nor a part is refused.
    NotMeasured,
}

impl Session {
    pub(super) fn miss_from(&self, st: &St) -> MissFrom {
        let rec = self.page_rec(st);
        let s = st.borrow();
        let mode = matches!(s.mode, PageMode::View | PageMode::Edit);
        let on_row = s.cursor == Cursor::Row && !s.draft;
        let rec = rec.borrow();
        MissFrom {
            fields: rec.fields.to_vec(),
            on_row,
            settled: mode && on_row && !s.dirty && !rec.temporary,
            untouched_new: s.draft && !s.dirty,
        }
    }

    /// The one gate of assumption row-gone-miss: a settled page ([`MissFrom`]) of the shape [`Session::miss_page`] names, whose
    /// row the table no longer has. `None`: the row is there, or a card stood on no row. [`GoneRowEnd::NotMeasured`]: a card with a
    /// part that declares a trigger or opened with OpenNew, whose row is gone; and, without a look at the row because the answer is
    /// the same, a page `miss_page` leaves out and a list with row triggers (it shows other rows, al-runner issue 11846), with such a
    /// part, or not settled.
    pub(super) fn gone_row_end(&mut self, st: &St, from: &MissFrom) -> Result<Option<GoneRowEnd>, Signal> {
        let Some(page) = self.miss_page(st) else {
            return Ok(Some(GoneRowEnd::NotMeasured));
        };
        let engine = self.engine();
        let silent = |(_, part): &(usize, St)| {
            let part = page_of(&engine, part);
            part.triggers.is_empty() && part.ext_triggers.is_empty()
        };
        let measured = from.settled && !(page.list && page.row_triggers()) && st.borrow().parts.iter().all(silent);
        if page.list && !measured {
            return Ok(Some(GoneRowEnd::NotMeasured));
        }
        if !from.on_row {
            return Ok(None);
        }
        let row = Rc::new(RefCell::new(self.page_rec(st).borrow().clone()));
        row.borrow_mut().fields = from.fields.clone().into();
        if let Some(stored) = self.stored_row(&row)? {
            let table = self.table(&row)?;
            let in_view = self.row_passes(&row, &table, &stored)?;
            return Ok((!in_view).then_some(GoneRowEnd::NotMeasured));
        }
        if !measured {
            return Ok(Some(GoneRowEnd::NotMeasured));
        }
        Ok(Some(
            match (page.list, page.locked || st.borrow().mode == PageMode::View) {
                (false, _) => GoneRowEnd::LastRow,
                (true, true) => GoneRowEnd::SameRow,
                (true, false) => GoneRowEnd::NewLine,
            },
        ))
    }

    /// Reads the rows of a card from the first one until the row with key `to`, or to the end of its view, as the client does after a
    /// miss (corpus:"W1 Nav Tests"/GoToKey_Card_WhichRowsAreRead `goto_99_miss`). False: the view is empty.
    pub(super) fn walk_card_rows(&mut self, st: &St, to: Option<&[Value]>) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let any = self.nav_find(st, "-")?;
        let mut at = any;
        while at {
            st.borrow_mut().cursor = Cursor::Row;
            let r = self.arrive(st);
            self.torn_down_on_error(st, r)?;
            if let Some(to) = to {
                if Self::same_key(&self.row_key(&rec)?, to) {
                    break;
                }
            }
            at = self.nav_next(st, 1)?;
        }
        Ok(any)
    }

    /// Moves a page whose row is gone to where BC shows it after a miss.
    pub(super) fn end_on_gone_row(&mut self, st: &St, from: &MissFrom, end: GoneRowEnd) -> Result<(), Signal> {
        assume(Assumption::RowGoneMiss);
        let shows = match end {
            GoneRowEnd::LastRow => self.walk_card_rows(st, None)?,
            GoneRowEnd::NewLine => self.with_page_result_used(true, |s| {
                let any = matches!(s.page_move(st, PageMethod::Last)?, Value::Boolean(true));
                if any {
                    s.page_move(st, PageMethod::Next)?;
                }
                Ok::<_, Signal>(any)
            })?,
            GoneRowEnd::SameRow => {
                self.page_rec(st).borrow_mut().fields = from.fields.clone().into();
                st.borrow_mut().cursor = Cursor::Row;
                self.populate_current(st)?;
                true
            }
            GoneRowEnd::NotMeasured => return Ok(()),
        };
        if !shows {
            let rec = self.page_rec(st);
            let table = rec.borrow().table as usize;
            let blank = self.initial_fields(table);
            self.set_xrec_fields(st, blank.to_vec());
            rec.borrow_mut().fields = blank;
            st.borrow_mut().set_no_row(NoRow::Blank);
            // The search and the move back each arrive on the blank record (corpus-pr2779:"LT FFD Row Gone CG").
            for _ in 0..2 {
                self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
            }
        }
        Ok(())
    }

    /// `FindFirstField` / `FindNextField` / `FindPreviousField`: walks the rows of the view from the
    /// first row, the row after the current one, or the row before it, and stops on the first row
    /// whose control shows `value`. The Variant is type-sensitive: a Text never matches an Integer
    /// field (corpus:"Test Page Advanced"/Page_FindPreviousField_StringValue_DoesNotMatchIntegerField Page_FindPreviousField_StringValue_*). After a
    /// miss the runner moves back to the row the search started from.
    pub(super) fn page_find_field(&mut self, st: &St, how: PageMethod, args: &mut [Value]) -> Result<Value, Signal> {
        if !self.has_source(st) {
            return unsupported(format!("{how} on a page without a source table"));
        }
        let Some(Value::TestControl(c)) = args.first() else {
            return unsupported(format!("{how} without a control"));
        };
        let ControlTarget::Control(idx) = control_of(c).target else {
            return unsupported(format!("{how} on a built-in control"));
        };
        let wanted = args.get(1).cloned().unwrap_or(Value::Null);
        let result_used = self.pages.result_used;
        match self.split_find_field(st, how, idx, &wanted)? {
            Some(Found::Yes) => return Ok(Value::Boolean(true)),
            Some(Found::No { searched }) => {
                return match !result_used && searched {
                    true => Err(row_not_found()),
                    false => Ok(Value::Boolean(false)),
                };
            }
            None => {}
        }
        let origin = self.row_key(&self.page_rec(st))?;
        let listed_at = self.split_line_now(st)?;
        let from = self.miss_from(st);
        let gone = self.gone_row_end(st, &from)?;
        let on_list = matches!(gone, Some(GoneRowEnd::NewLine | GoneRowEnd::SameRow));
        // A list still holds the gone row: a search that no other row answers finds it. A renamed row is held under its old key.
        let own = on_list
            && how == PageMethod::FindFirstField
            && Self::variant_matches(&self.control_value(st, idx)?, &wanted);
        let (first_step, step) = match how {
            PageMethod::FindFirstField => (PageMethod::First, PageMethod::Next),
            PageMethod::FindNextField => (PageMethod::Next, PageMethod::Next),
            _ => (PageMethod::Previous, PageMethod::Previous),
        };
        // The search reads each row it moves to (`split_move_read`).
        let mut at = self.page_move(st, first_step)?;
        Self::split_move_read(st);
        // A search that had no row to look at (FindPreviousField on the first row) raises nothing (misc/lt-probes-needed-3/
        // corpus:"LT PnC TestPage Validation"/FindField_MissWithUnusedResult `previous`).
        let searched = matches!(at, Value::Boolean(true));
        let mut looked = false;
        while matches!(at, Value::Boolean(true)) {
            let here = self.control_value(st, idx)?;
            if Self::variant_matches(&here, &wanted) {
                if own && self.is_row_of(st, &from)? {
                    break;
                }
                return Ok(Value::Boolean(true));
            }
            // A list that holds the gone row does not hold it a second time under its new key.
            looked |= gone != Some(GoneRowEnd::SameRow) || !self.is_row_of(st, &from)?;
            at = self.page_move(st, step)?;
            Self::split_move_read(st);
        }
        // A card whose row is gone ends elsewhere, and a list that looked at no row has not moved.
        let moves_back = match gone {
            None | Some(GoneRowEnd::NotMeasured) => true,
            Some(GoneRowEnd::NewLine | GoneRowEnd::SameRow) => searched,
            Some(GoneRowEnd::LastRow) => false,
        };
        if moves_back {
            match listed_at.filter(|_| self.walks_split_list(st)) {
                Some(line) => drop(self.split_land_on(st, line)?),
                None => {
                    let mut key = origin;
                    // The runner's own move, not a statement of the test: a miss answers false.
                    self.with_page_result_used(true, |s| s.page_go_to_key(st, &mut key))?;
                }
            }
        }
        if own {
            // With no other row and the result not used nothing moved, and nothing shows the answer.
            if searched || result_used {
                self.end_on_gone_row(st, &from, GoneRowEnd::SameRow)?;
            }
            return Ok(Value::Boolean(true));
        }
        if let Some(end) = gone {
            self.find_miss_row_gone(st, how, &from, end, searched)?;
        }
        // A Find...Field whose result is not used raises when no row carries the value
        // (corpus:"Test Page Platform Src Tests"/MissingValueRaisesRowDoesNotExist, the whole message; pages/controls/W2FindFieldAssign.al:
        // FindNextField_MissWithResultUnused and FindPreviousField_MissWithResultUnused, BC 27.5 and 29.0).
        let measured = on_list || gone == Some(GoneRowEnd::LastRow);
        let raises = looked || measured && how == PageMethod::FindFirstField;
        if !result_used && raises {
            return Err(row_not_found());
        }
        Ok(Value::Boolean(false))
    }

    /// Whether the row the page stands on is the row of `from`, by SystemId: a renamed row keeps it.
    fn is_row_of(&mut self, st: &St, from: &MissFrom) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let at = self.table(&rec)?.fields.iter().position(|f| f.id == SYSTEM_ID);
        let same = at.is_some_and(|n| Self::same_key(&rec.borrow().fields[n..=n], &from.fields[n..=n]));
        Ok(same)
    }

    /// Moves the page after a Find...Field miss whose row is gone; `searched`: the search moved to a row. An answer main gives too
    /// carries no mark: a list opened to edit already ends a forward search on its new line, and a card without row triggers ends it
    /// on the last row.
    fn find_miss_row_gone(
        &mut self,
        st: &St,
        how: PageMethod,
        from: &MissFrom,
        end: GoneRowEnd,
        searched: bool,
    ) -> Result<(), Signal> {
        let first = how == PageMethod::FindFirstField;
        let back = how == PageMethod::FindPreviousField;
        let triggers = self.miss_page(st).is_some_and(|p| p.row_triggers());
        let end = match end {
            GoneRowEnd::LastRow if searched && (back || triggers) || first && !searched => end,
            // No row to look at: the card keeps its row and runs no trigger, where main walks the rows the view has.
            GoneRowEnd::LastRow if !searched && triggers => {
                if self.view_row_count(st)? > 0 {
                    assume(Assumption::RowGoneMiss);
                }
                return Ok(());
            }
            GoneRowEnd::NewLine if back && searched => GoneRowEnd::SameRow,
            GoneRowEnd::NewLine if first && !searched => end,
            GoneRowEnd::SameRow if searched || first && !self.pages.result_used => end,
            _ => return Ok(()),
        };
        self.end_on_gone_row(st, from, end)
    }

    /// Whether `key` is the primary key of the row `from` holds.
    pub(super) fn is_key_of(&mut self, st: &St, from: &MissFrom, key: &[Value]) -> Result<bool, Signal> {
        let table = self.table(&self.page_rec(st))?;
        Ok(Self::same_key(&table.primary_key(&from.fields), key))
    }
}
