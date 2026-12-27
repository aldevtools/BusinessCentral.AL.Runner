//! The rows code stores, deletes or renames, noted for the AutoSplitKey pages that list them (`waiting.rs` says what the client
//! makes of them).
//!
//! A page registers when it opens (`split_page_opened`) if the cells measured one like it: it is of their page kinds, its
//! primary key ends in an Integer or a BigInteger, and it declares no trigger or property but theirs (`split_page_learns`). The store writes ask twice:
//! `split_rows_will_change` before the write, so that a page without a waiting change lists its rows as they were, and
//! `split_rows_changed` after one that succeeded. A write no page listens to costs one look at an empty list, and one of a row
//! outside the view of a page (`split_may_list`) one look at its filters.
//!
//! Of the page's own save only what its OnInsertRecord writes is noted, and only for that page (`split_insert_trigger`): the
//! client keeps its list over the save, with the line at its place under the key the trigger left.
//!
//! Not noted, as no cell measured them: what else the page's own save writes (`split_own_save`), the rows of another company, and
//! a `Truncate`. A rollback takes the noted changes back with the rows (`split_changes_forgotten`).
//!
//! Also here: the xRec and BelowxRec of the OnInsertRecord that saves a line (`split_line_started_on`, `split_insert_xrec`).

use super::waiting::Call;
use super::*;

/// The triggers and properties of the pages the cells measured (corpus pull request 2824); `onaftergetcurrrecord` is for
/// `SplitLines::walk_reading_rows`. `oninsertrecord` runs in the page's own save, which is not noted: measured on a part whose
/// field OnValidate deletes the row the line was started below (BC 28.5, standalone app of `split_part_second_control_xrec.rs`).
const MEASURED_TRIGGERS: &[&str] = &[
    "onaftergetrecord",
    "onnewrecord",
    "onopenpage",
    "onaftergetcurrrecord",
    "oninsertrecord",
];
const MEASURED_PROPERTIES: &[&str] = &["autosplitkey", "delayedinsert"];

/// Whether the changes code makes are noted in the list of a page.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub(super) enum Notes {
    /// The page has no list of its rows yet, or an old one.
    #[default]
    Off,
    On,
    /// The list is none the cells measured, and stays so until the page reads its rows again. This also bounds the cost: code
    /// that writes many rows lists them once and notes less than a load of them.
    Never,
}

/// What code is about to do to the stored rows.
#[derive(Debug, Clone, Copy)]
pub(crate) enum RowWrite<'a> {
    Insert(&'a [Value]),
    /// The key of the row.
    Delete(&'a [Value]),
    /// The key of the row, and the row as it is stored then.
    Rename(&'a [Value], &'a [Value]),
    DeleteAll,
}

/// A page that shows rows of `table` for new AutoSplitKey lines.
#[derive(Debug)]
struct SplitPage {
    table: usize,
    page: std::rc::Weak<RefCell<PageState>>,
}

/// The AutoSplitKey pages of the session.
#[derive(Debug, Default)]
pub(crate) struct SplitPages {
    pages: Vec<SplitPage>,
    own_save: OwnSave,
    /// The page leaves the line it saves (`Session::split_leaving_line`).
    leaves_line: bool,
}

/// Whether a page saves its own line now.
#[derive(Debug, Clone, Default)]
enum OwnSave {
    #[default]
    No,
    /// `Session::split_own_save`: no page learns of a write.
    Writes,
    /// Its OnInsertRecord runs: this page alone learns of the writes (`Session::split_insert_trigger`).
    Trigger(std::rc::Weak<RefCell<PageState>>),
}

impl SplitPages {
    /// No page that is still there registered.
    pub(crate) fn is_idle(&self) -> bool {
        matches!(self.own_save, OwnSave::No) && self.pages.iter().all(|p| p.page.strong_count() == 0)
    }

    /// The pages a change of the row `rec` is noted for.
    fn that_learn(&self, rec: &Rec) -> Vec<St> {
        if self.pages.is_empty() || matches!(self.own_save, OwnSave::Writes) {
            return Vec::new();
        }
        let saves = match &self.own_save {
            OwnSave::Trigger(page) => Some(page),
            _ => None,
        };
        let (table, elsewhere) = {
            let r = rec.borrow();
            (r.table as usize, r.temporary || r.company.is_some())
        };
        (self.pages.iter())
            .filter(|p| p.table == table && !elsewhere)
            .filter(|p| saves.is_none_or(|page| page.ptr_eq(&p.page)))
            .filter_map(|p| p.page.upgrade())
            .collect()
    }
}

impl SplitLines {
    /// The client lists the row that is stored as `key` now, or learns of it with the waiting changes.
    fn client_knows(&self, key: &[Value]) -> bool {
        self.position(key).is_some()
            || self
                .waiting
                .iter()
                .any(|c| matches!(c, RowChange::Inserted(k) | RowChange::Renamed(_, k) if Session::same_key(k, key)))
    }

    fn note(&mut self, change: RowChange) {
        if matches!(change, RowChange::Many) {
            // The client reads the rows again, whatever changed before.
            self.waiting.clear();
        }
        self.waiting.push(change);
        if self.rows.len() + self.waiting.len() >= load_size() {
            self.forget_changes();
        }
    }

    /// The changes come to a list no cell measured: the page reads its rows again, as without the notes.
    fn forget_changes(&mut self) {
        self.drop_list();
        self.notes = Notes::Never;
    }
}

impl Session {
    /// Page `st` opens.
    pub(in crate::pages) fn split_page_opened(&mut self, st: &St) {
        if !self.split_page_learns(st) {
            return;
        }
        let table = self.page_rec(st).borrow().table as usize;
        let page = Rc::downgrade(st);
        let pages = &mut self.pages.split_pages.pages;
        pages.retain(|p| p.page.strong_count() > 0 && !p.page.ptr_eq(&page));
        pages.push(SplitPage { table, page });
    }

    /// Changes are noted for page `st`.
    pub(super) fn split_page_registered(&self, st: &St) -> bool {
        let page = Rc::downgrade(st);
        self.pages.split_pages.pages.iter().any(|p| p.page.ptr_eq(&page))
    }

    fn split_page_learns(&mut self, st: &St) -> bool {
        self.has_auto_split_key(st)
            && self.has_source(st)
            && self.split_kind_measured(st)
            && self.page_declares_within(st, MEASURED_TRIGGERS, MEASURED_PROPERTIES)
            && matches!(
                self.split_key_type(&self.page_rec(st)),
                Ok(RtType::Integer | RtType::BigInteger)
            )
    }

    /// Runs `save`, the write of the line page `st` leaves: the client knows its own line, and the changes that wait come back
    /// with the answer (`split_saved_line`).
    pub(in crate::pages) fn split_own_save<T>(
        &mut self,
        st: &St,
        save: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        let outer = std::mem::replace(&mut self.pages.split_pages.own_save, OwnSave::Writes);
        st.borrow_mut().split.own_rows = false;
        let saved = save(self);
        self.pages.split_pages.own_save = outer;
        let split = &mut st.borrow_mut().split;
        split.saved = saved.is_ok() && !split.waiting.is_empty();
        saved
    }

    /// Runs `save`, the save of a line because the page leaves it.
    pub(in crate::pages) fn split_leaving_line<T>(&mut self, save: impl FnOnce(&mut Self) -> T) -> T {
        let outer = std::mem::replace(&mut self.pages.split_pages.leaves_line, true);
        let saved = save(self);
        self.pages.split_pages.leaves_line = outer;
        saved
    }

    /// The save of page `st` that runs is one the cells measured: New() or a move leaves the line, and the page runs its
    /// OnInsertRecord over a stored table. A save by a value or by page code is none, and neither is one of a Document's part
    /// whose line `New()` started on a listed row.
    fn split_insert_measured(&self, st: &St) -> bool {
        let line_measured =
            !st.borrow().split.new_on_row || self.split_host_type(st) != Some(&al_ir::PageType::Document);
        self.pages.split_pages.leaves_line
            && st.borrow().rec_before_control.is_none()
            && self.split_page_registered(st)
            && self.declares(st, "oninsertrecord")
            && !self.page_rec(st).borrow().temporary
            && line_measured
    }

    /// The current line of page `st` starts, by `New()` (`by_new`, Rec is still what it was) or because a move goes to it: the
    /// row the line starts on is held for the xRec of OnInsertRecord (`split_insert_xrec`).
    pub(in crate::pages) fn split_line_started_on(&mut self, st: &St, by_new: bool) -> Result<(), Signal> {
        let new_on_row = by_new && Self::on_listed_row(st);
        let on = match self.split_page_registered(st) && self.declares(st, "oninsertrecord") {
            true if new_on_row => Some((self.page_rec(st).borrow().fields.to_vec(), true)),
            true => self.split_row_beside(st)?,
            false => None,
        };
        let split = &mut st.borrow_mut().split;
        (split.started_on, split.new_on_row) = (on, new_on_row);
        Ok(())
    }

    /// The listed row above the current line, or below a line that has none above it, as the client holds it, and whether the
    /// line is below it. `None`: the list has no row.
    fn split_row_beside(&mut self, st: &St) -> Result<Option<(Vec<Value>, bool)>, Signal> {
        let (key, below, shown) = {
            let split = &st.borrow().split;
            let (above, rest) = split.rows.split_at(split.cur.min(split.rows.len()));
            let above = above.iter().rev().flatten().next();
            let Some(key) = above.or(rest.iter().flatten().next()).cloned() else {
                return Ok(None);
            };
            let shown = split.shown_row(&key);
            (key, above.is_some(), shown)
        };
        let row = match shown {
            Some(row) => Some(row),
            None => self.split_stored_row(&self.page_rec(st), &key)?,
        };
        Ok(row.map(|row| (row, below)))
    }

    /// The xRec of the OnInsertRecord that saves the current line of page `st`: the row `New()` was run on, or the row beside a
    /// line a move went to, with its values as the client held them then; whatever saves the line and whatever code did to the
    /// row since. The answer is BelowxRec: No on the blank line above the first row, where xRec is the row below. The line of an
    /// empty list keeps the xRec of `insert_draft_row`. Measured: 136 cells for `New()`, 240 for a move, and the 579 trigger
    /// entries of corpus pull request 2824.
    ///
    /// Not here: a value typed on the last row, then `Next()` and a value on the blank line. The focus of the row left stays
    /// (`PageState::focus_in_row`), so `activate` stores the line at that value, and `split_insert_measured` leaves such a save
    /// out.
    pub(in crate::pages) fn split_insert_xrec(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.split_insert_measured(st) {
            return Ok(true);
        }
        let started_on = st.borrow().split.started_on.clone();
        let Some((row, below)) = (match started_on {
            Some(on) => Some(on),
            None => self.split_row_beside(st)?,
        }) else {
            return Ok(true);
        };
        let assumed = Self::differing_fields(&row, &self.page_xrec_fields(st));
        if !assumed.is_empty() {
            self.row_into_xrec(st, row, assumed, Assumption::AutoSplitKeyListedLines);
        }
        if !below {
            assume(Assumption::AutoSplitKeyListedLines);
        }
        Ok(below)
    }

    /// Runs `trigger`, the OnInsertRecord of page `st`, in its own save. The rows it stores wait like those of any code, and the
    /// saved line stays at its place with the key the trigger left, also when the answer was false and no row has that key: the
    /// client shows it all the same (corpus pull request 2824).
    pub(in crate::pages) fn split_insert_trigger<T>(
        &mut self,
        st: &St,
        trigger: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        if !self.split_insert_measured(st) {
            return trigger(self);
        }
        let own = OwnSave::Trigger(Rc::downgrade(st));
        let waited = st.borrow().split.waiting.len();
        let outer = std::mem::replace(&mut self.pages.split_pages.own_save, own);
        let answer = trigger(self);
        self.pages.split_pages.own_save = outer;
        let answer = answer?;
        let rec = self.page_rec(st);
        let (key, in_view) = (self.row_key(&rec)?, Self::reads_in_view_order(&rec));
        let reads_rows = self.declares(st, "onaftergetcurrrecord");
        let split = &mut st.borrow_mut().split;
        // The row the trigger stored under the key of the line is the line.
        (split.waiting).retain(|c| !matches!(c, RowChange::Inserted(k) if Self::same_key(k, &key)));
        split.own_rows = split.waiting.len() > waited;
        let cur = split.cur;
        if let Some(line) = split.rows.get_mut(cur) {
            *line = Some(key);
            split.out_of_order |= !in_view && !split.in_key_order();
            split.blank_first = split.rows[0].is_none() && !reads_rows;
        }
        Ok(answer)
    }

    /// The OnInsertRecord of page `st` answered false and stored no row for the line: the client goes on showing it.
    pub(in crate::pages) fn split_line_not_stored(&mut self, st: &St) {
        if !self.split_insert_measured(st) {
            return;
        }
        let row = self.page_rec(st).borrow().fields.to_vec();
        let split = &mut st.borrow_mut().split;
        if let Some(Some(key)) = split.rows.get(split.cur).cloned() {
            split.unstored.retain(|(k, _)| !Self::same_key(k, &key));
            split.unstored.push((key, row));
        }
    }

    /// Code is about to make `write` in the table `t` of `rec`: every page without a waiting change that may list the row lists
    /// its rows as they are now. `false`: no page wants to know what was written.
    pub(crate) fn split_rows_will_change(
        &mut self,
        rec: &Rec,
        cx: &al_data::AccessContext,
        t: &al_data::TableDef,
        write: RowWrite,
    ) -> bool {
        let mut noted = false;
        for st in self.pages.split_pages.that_learn(rec) {
            let (notes, waits) = {
                let split = &st.borrow().split;
                (split.notes, !split.waiting.is_empty())
            };
            if notes == Notes::Never || !st.borrow().open {
                continue;
            }
            if !waits {
                if !self.split_may_list(&st, cx, t, write).unwrap_or(true) {
                    continue;
                }
                // A list that cannot be read is no reason to fail the write: the page goes on without one.
                let lines = self.gate_read(|s| s.split_list_before_change(&st)).ok().flatten();
                let split = &mut st.borrow_mut().split;
                match lines {
                    Some(lines) => {
                        *split = SplitLines {
                            notes: Notes::On,
                            ..lines
                        }
                    }
                    None => split.notes = Notes::Never,
                }
            }
            noted |= st.borrow().split.notes == Notes::On;
        }
        noted
    }

    /// `write` may change a row the client lists on page `st`: it lists the row already, or the filters of the page on stored
    /// fields pass it before the write or after it.
    fn split_may_list(
        &mut self,
        st: &St,
        cx: &al_data::AccessContext,
        t: &al_data::TableDef,
        write: RowWrite,
    ) -> Result<bool, Signal> {
        let (key, new) = match write {
            RowWrite::Insert(row) => (None, Some(row)),
            RowWrite::Delete(key) => (Some(key), None),
            RowWrite::Rename(key, row) => (Some(key), Some(row)),
            RowWrite::DeleteAll => return Ok(true),
        };
        if key.is_some_and(|key| st.borrow().split.client_knows(key)) {
            return Ok(true);
        }
        let rec = self.page_rec(st);
        let old = match key {
            Some(key) => self.store_for(&rec)?.read_silently(|s| s.get(cx, t, key)),
            None => Ok(None),
        };
        let Ok(old) = old else {
            return Ok(true);
        };
        let (filters, _) = self.split_filters(&rec)?;
        for row in old.as_deref().into_iter().chain(new) {
            if self.row_passes_stored(&rec, t, &filters, row)? {
                return Ok(true);
            }
        }
        Ok(false)
    }

    /// The list the client has of page `st`, with the values of its rows. `None`: a list no cell measured, without a stored row
    /// or of a full load, or none.
    fn split_list_before_change(&mut self, st: &St) -> Result<Option<SplitLines>, Signal> {
        let page_rec = self.page_rec(st);
        if Self::reads_in_view_order(&page_rec) {
            return Ok(None);
        }
        let mut lines = st.borrow().split.clone();
        if Self::on_listed_row(st) {
            let key = self.row_key(&page_rec)?;
            match lines.place_of_row(&key) {
                Some(place) => lines.cur = place,
                None => {
                    lines = SplitLines {
                        no_room_at_new: lines.no_room_at_new,
                        moved_unpinned: lines.moved_unpinned,
                        ..self.split_list(st, true)?
                    }
                }
            }
            // Code that gave the page's own Rec another key left it on no row of the client's.
            if self.split_stored_row(&page_rec, &key)?.is_none() {
                return Ok(None);
            }
        } else if lines.read_again {
            return Ok(None);
        }
        if lines.rows.iter().all(Option::is_none) || lines.rows.len() >= load_size() {
            return Ok(None);
        }
        for key in lines.rows.iter().flatten() {
            if let Some(row) = self.split_stored_row(&page_rec, key)? {
                lines.shown.push((key.clone(), row));
            }
        }
        Ok(Some(lines))
    }

    /// Code made `change` to the stored rows of the table of `rec`. `row`: the row an Insert or a Rename stored.
    pub(crate) fn split_rows_changed(
        &mut self,
        rec: &Rec,
        change: RowChange,
        row: Option<(&al_data::TableDef, &[Value])>,
    ) {
        for st in self.pages.split_pages.that_learn(rec) {
            if st.borrow().split.notes != Notes::On {
                continue;
            }
            let page_rec = self.page_rec(&st);
            // A page never shows a row its filters do not pass.
            let shows = match row {
                Some((t, row)) => self.row_passes(&page_rec, t, row).ok(),
                None => Some(true),
            };
            let split = &mut st.borrow_mut().split;
            let known = match &change {
                RowChange::Renamed(key, _) | RowChange::Removed(key) => split.client_knows(key),
                RowChange::Inserted(_) => false,
                RowChange::Many => true,
            };
            match (&change, shows) {
                (RowChange::Removed(_), _) if !known => {}
                (RowChange::Inserted(_), Some(false)) => {}
                (RowChange::Renamed(..), Some(false)) if !known => {}
                (RowChange::Many | RowChange::Removed(_) | RowChange::Inserted(_), Some(true)) => {
                    split.note(change.clone())
                }
                (RowChange::Renamed(..), Some(true)) if known => split.note(change.clone()),
                // No cell measured a row that a Rename takes into the view or out of it.
                _ => split.forget_changes(),
            }
        }
    }

    /// The transaction rolled back: the noted changes are gone with the rows they stored.
    pub(crate) fn split_changes_forgotten(&mut self) {
        for st in self.pages.split_pages.pages.iter().filter_map(|p| p.page.upgrade()) {
            if !st.borrow().split.waiting.is_empty() {
                SplitLines::rows_read_again(&st);
            }
        }
    }

    /// Runs `call` on the list of page `st`: a call to the server that may bring the waiting changes.
    pub(super) fn split_call<T>(
        &mut self,
        st: &St,
        call: impl FnOnce(&mut SplitLines, &[RowKey]) -> T,
    ) -> Result<T, Signal> {
        let all = st.borrow().split.waits_for_all_rows();
        let mut stored = Vec::new();
        if all {
            let rec = self.page_rec(st);
            let t = self.table(&rec)?;
            let rows = self.view_rows(&rec, load_size())?;
            stored = rows.iter().map(|row| t.primary_key(row)).collect();
        }
        let split = &mut st.borrow_mut().split;
        let result = call(split, &stored);
        if split.waiting.is_empty() {
            split.shown.clear();
        }
        Ok(result)
    }

    /// The page saved the line it leaves (`true`): the waiting changes come back with the answer.
    pub(super) fn split_saved_line(&mut self, st: &St) -> Result<bool, Signal> {
        let saved = std::mem::take(&mut st.borrow_mut().split.saved);
        if saved {
            self.split_changes_arrive(st, Call::Page)?;
        }
        Ok(saved)
    }

    pub(super) fn split_changes_arrive(&mut self, st: &St, at: Call) -> Result<(), Signal> {
        self.split_call(st, |lines, stored| lines.arrive(at, stored)).map(drop)
    }

    /// The OnValidate of a field of page `host` ran: its parts learn of the changes, and one whose row is gone goes to the row
    /// in its place.
    pub(in crate::pages) fn split_parts_after_host_validate(&mut self, host: &St) -> Result<(), Signal> {
        let parts = host.borrow().parts.clone();
        for (_, part) in parts {
            if part.borrow().split.waiting.is_empty() {
                continue;
            }
            let Some(line) = self.split_line_now(&part)? else {
                continue;
            };
            part.borrow_mut().split.cur = line;
            self.split_changes_arrive(&part, Call::Page)?;
            let (to, on_row) = (part.borrow().split.cur, Self::on_listed_row(&part));
            if on_row && self.split_line_now(&part)? != Some(to) {
                assume(Assumption::AutoSplitKeyListedLines);
                self.split_land_on(&part, to)?;
            }
        }
        Ok(())
    }

    /// The value typed into control `idx` of page `st` was a call to the server that may bring the waiting changes; `first`: it
    /// is the first one of a blank line. `true`: it was one.
    pub(super) fn split_value_brings_changes(&mut self, st: &St, idx: usize, first: bool) -> Result<bool, Signal> {
        if st.borrow().split.waiting.is_empty() || !self.split_value_runs_code(st, idx) {
            return Ok(false);
        }
        if first {
            self.split_changes_arrive(st, Call::FirstValue)?;
        } else if let Some(line) = self.split_line_now(st)?.filter(|_| Self::on_listed_row(st)) {
            st.borrow_mut().split.cur = line;
            self.split_changes_arrive(st, Call::RowValue)?;
        }
        Ok(true)
    }

    /// The field of control `idx` or the control itself has an OnValidate, a subscriber to it or a TableRelation: the client
    /// sends its value to the server at once.
    fn split_value_runs_code(&mut self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let control = &page_of(&engine, st).controls[idx];
        let ir::Binding::Field(f) = control.binding else {
            return control.trigger("onvalidate").is_some();
        };
        let Ok(t) = self.table(&self.page_rec(st)) else {
            return true;
        };
        let subscribed = ["onbeforevalidateevent", "onaftervalidateevent"].iter().any(|event| {
            let subscribers = engine.events.subscribers.get(&(t.object as usize, event.to_string()));
            subscribers.is_some_and(|all| {
                all.iter()
                    .any(|s| s.element.is_empty() || s.element.eq_ignore_ascii_case(&t.fields[f].name))
            })
        });
        control.trigger("onvalidate").is_some()
            || subscribed
            || super::super::code_inserted_coded::field_validates(&engine.program, &t, f)
            || Self::coded_field_has_relation(&engine, control, &t)
    }
}

#[cfg(test)]
mod tests;
