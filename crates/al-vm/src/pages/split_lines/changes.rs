//! The rows code stores, deletes or renames, noted for the AutoSplitKey pages that list them (`waiting.rs` says what the client
//! makes of them).
//!
//! A page registers when it opens (`split_page_opened`) if the cells measured one like it: its primary key ends in an Integer
//! or a BigInteger, and it declares no trigger or property but theirs (`split_page_learns`). The store writes ask twice:
//! `split_rows_will_change` before the write, so that a page without a list lists its rows as they were, and
//! `split_rows_changed` or `split_row_inserted` after one that succeeded. A write no page listens to costs one look at an empty
//! list.
//!
//! Not noted, as no cell measured them: what the page's own save writes (`split_own_save`), with the triggers it runs, the rows
//! of another company, and a `Truncate`. A rollback takes the noted changes back with the rows (`split_changes_forgotten`).
//!
//! No page reads the noted list yet (`SplitLines::noted`): its moves still follow `SplitLines::rows`.

use super::*;

/// The triggers and properties of the pages the cells measured (corpus pull request 2824); `onaftergetcurrrecord` is for
/// `SplitLines::walk_reading_rows`.
const MEASURED_TRIGGERS: &[&str] = &["onaftergetrecord", "onnewrecord", "onopenpage", "onaftergetcurrrecord"];
const MEASURED_PROPERTIES: &[&str] = &["autosplitkey", "delayedinsert"];

/// A page that shows rows of `table` for new AutoSplitKey lines.
#[derive(Debug)]
struct SplitPage {
    table: usize,
    page: std::rc::Weak<RefCell<PageState>>,
    /// It listed rows, so `Session::split_row_deleted` looks at it.
    lists: bool,
    /// The changes code makes are noted for it.
    learns: bool,
}

/// The AutoSplitKey pages of the session.
#[derive(Debug, Default)]
pub(crate) struct SplitPages {
    pages: Vec<SplitPage>,
    /// A page saves its own line (`Session::split_own_save`).
    own_save: bool,
}

impl SplitPages {
    /// No page that is still there registered.
    pub(crate) fn is_idle(&self) -> bool {
        !self.own_save && self.pages.iter().all(|p| p.page.strong_count() == 0)
    }

    /// The pages on the stored table of `rec` that `wanted` picks.
    fn on_table_of(&self, rec: &Rec, wanted: impl Fn(&SplitPage) -> bool) -> Vec<St> {
        if self.pages.is_empty() || rec.borrow().temporary {
            return Vec::new();
        }
        let table = rec.borrow().table as usize;
        (self.pages.iter())
            .filter(|p| p.table == table && wanted(p))
            .filter_map(|p| p.page.upgrade())
            .collect()
    }

    /// The pages that listed rows of the table of `rec`.
    pub(super) fn that_list(&self, rec: &Rec) -> Vec<St> {
        self.on_table_of(rec, |p| p.lists)
    }

    /// The pages a change of the row `rec` is noted for.
    fn that_learn(&self, rec: &Rec) -> Vec<St> {
        if self.pages.is_empty() || self.own_save || rec.borrow().company.is_some() {
            return Vec::new();
        }
        self.on_table_of(rec, |p| p.learns)
    }
}

impl Session {
    /// Page `st` opens.
    pub(in crate::pages) fn split_page_opened(&mut self, st: &St) {
        if self.split_page_learns(st) {
            self.split_page_registered(st, false);
        }
    }

    fn split_page_learns(&mut self, st: &St) -> bool {
        self.has_auto_split_key(st)
            && self.has_source(st)
            && self.page_declares_within(st, MEASURED_TRIGGERS, MEASURED_PROPERTIES)
            && matches!(
                self.split_key_type(&self.page_rec(st)),
                Ok(RtType::Integer | RtType::BigInteger)
            )
    }

    /// `lists`: the page listed rows just now.
    pub(super) fn split_page_registered(&mut self, st: &St, lists: bool) {
        let page = Rc::downgrade(st);
        let known = (self.pages.split_pages.pages.iter_mut()).find(|p| p.page.ptr_eq(&page));
        if let Some(known) = known {
            known.lists |= lists;
            return;
        }
        let learns = self.split_page_learns(st);
        let table = self.page_rec(st).borrow().table as usize;
        let pages = &mut self.pages.split_pages.pages;
        pages.retain(|p| p.page.strong_count() > 0);
        pages.push(SplitPage {
            table,
            page,
            lists,
            learns,
        });
    }

    /// Runs `save`, the write of the line page `st` leaves: the client knows its own line.
    pub(in crate::pages) fn split_own_save<T>(&mut self, save: impl FnOnce(&mut Self) -> T) -> T {
        let outer = std::mem::replace(&mut self.pages.split_pages.own_save, true);
        let saved = save(self);
        self.pages.split_pages.own_save = outer;
        saved
    }

    /// Code is about to write a row of the table of `rec`: every page without a waiting change lists its rows as they are now.
    /// `false`: no page wants to know what was written.
    pub(crate) fn split_rows_will_change(&mut self, rec: &Rec) -> bool {
        let mut noted = false;
        for st in self.pages.split_pages.that_learn(rec) {
            let waits = |lines: &SplitLines| !lines.waiting.is_empty();
            if !st.borrow().split.noted.as_deref().is_some_and(waits) {
                st.borrow_mut().split.noted = None;
                // A list that cannot be read is no reason to fail the write: the page goes on without one.
                let lines = self.gate_read(|s| s.split_list_before_change(&st)).ok().flatten();
                st.borrow_mut().split.noted = lines.map(Box::new);
            }
            noted |= st.borrow().split.noted.is_some();
        }
        noted
    }

    /// The list the client has of page `st`, with the values of its rows. `None`: it has none.
    fn split_list_before_change(&mut self, st: &St) -> Result<Option<SplitLines>, Signal> {
        let page_rec = self.page_rec(st);
        if !st.borrow().open || Self::reads_in_view_order(&page_rec) {
            return Ok(None);
        }
        let mut lines = st.borrow().split.clone();
        if Self::on_listed_row(st) {
            let key = self.row_key(&page_rec)?;
            match lines.place_of_row(&key) {
                Some(place) => lines.cur = place,
                None => lines = self.split_list(st, true)?,
            }
            // Code that gave the page's own Rec another key left it on no row of the client's.
            if self.split_stored_row(&page_rec, &key)?.is_none() {
                return Ok(None);
            }
        } else if lines.rows.is_empty() {
            return Ok(None);
        }
        for key in lines.rows.iter().flatten() {
            if let Some(row) = self.split_stored_row(&page_rec, key)? {
                lines.shown.push((key.clone(), row));
            }
        }
        Ok(Some(lines))
    }

    /// Code made `change` to the stored rows of the table of `rec`.
    pub(crate) fn split_rows_changed(&mut self, rec: &Rec, change: RowChange) {
        for st in self.pages.split_pages.that_learn(rec) {
            if let Some(lines) = &mut st.borrow_mut().split.noted {
                if matches!(change, RowChange::Many) {
                    // The client reads the rows again, whatever changed before.
                    lines.waiting.clear();
                }
                lines.waiting.push(change.clone());
            }
        }
    }

    /// Code stored the new `row` in the table `t` of `rec`. A page whose filters do not pass it never shows it.
    pub(crate) fn split_row_inserted(&mut self, rec: &Rec, t: &al_data::TableDef, row: &[Value]) {
        for st in self.pages.split_pages.that_learn(rec) {
            let page_rec = self.page_rec(&st);
            match self.row_passes(&page_rec, t, row) {
                Ok(false) => {}
                Ok(true) => {
                    if let Some(lines) = &mut st.borrow_mut().split.noted {
                        lines.waiting.push(RowChange::Inserted(t.primary_key(row)));
                    }
                }
                Err(_) => st.borrow_mut().split.noted = None,
            }
        }
    }

    /// The transaction rolled back: the noted changes are gone with the rows they stored.
    pub(crate) fn split_changes_forgotten(&mut self) {
        for st in self.pages.split_pages.pages.iter().filter_map(|p| p.page.upgrade()) {
            st.borrow_mut().split.noted = None;
        }
    }
}

#[cfg(test)]
mod tests;
