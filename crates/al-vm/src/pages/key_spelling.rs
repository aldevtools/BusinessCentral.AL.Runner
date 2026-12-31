//! Which spelling of an equal key a page's saves leave in the row, where Rec spells it another way.
//!
//! An explicit `Rec.Modify`, a key assigned in OnModifyRecord and `CurrPage.SaveRecord` keep the stored spelling, and after
//! `CurrPage.SaveRecord` or an action Rec holds it again, so the page saves nothing more
//! (corpus-pr3114:"Write Collation Routes"/CardSavesKeyOfOtherSpelling, ListSavesKeyOfOtherSpelling). BC saves a key the page
//! code changed before that as a Rename (CardFieldEditKeyOfOtherSpelling), which is not built: the page's own Modify writes
//! Rec's spelling where the two differ only in trailing blanks, and every other such save is refused.
//! Entry points: `modify_page_row` and `page_respells_key` (by `save_row`), `read_back_kept_spelling` (by `saved_by_action`),
//! `KeySpelling` (by `keep_stored_parts` in `records/store_write.rs` and by `save_record_now`).

use super::*;
use std::rc::Weak;

/// What the Modify of a page does with a key that Rec spells another way than the stored row.
#[derive(Default)]
pub(crate) struct KeySpelling {
    /// `CurrPage.SaveRecord` is saving.
    pub(crate) by_save_record: bool,
    /// The Rec whose spelling the page's own Modify writes now.
    writes_new: Weak<RefCell<RecordState>>,
    /// Per living record whose Modify kept the stored spelling: the key values it held then. Per record, so that code that
    /// modifies another record cannot replace what the page's Rec noted.
    kept: Vec<(Weak<RefCell<RecordState>>, Vec<Value>)>,
    /// The row versions a record that held them wrote into a temporary table (`Session::note_temporary_write`).
    through_temporary: std::collections::BTreeSet<i64>,
}

impl KeySpelling {
    pub(crate) fn note_through_temporary(&mut self, version: i64) {
        self.through_temporary.insert(version);
    }

    pub(crate) fn went_through_temporary(&self, version: i64) -> bool {
        self.through_temporary.contains(&version)
    }

    /// The session hands out its row versions again from a baseline: the noted ones may become other rows'.
    pub(crate) fn forget_versions(&mut self) {
        self.through_temporary.clear();
    }

    /// Whether no save runs and no record it noted still lives.
    pub(crate) fn holds_no_record(&self) -> bool {
        let lives = |w: &Weak<RefCell<RecordState>>| w.strong_count() > 0;
        !self.by_save_record && !lives(&self.writes_new) && !self.kept.iter().any(|(w, _)| lives(w))
    }

    /// Whether the Modify of `rec` that runs now is the page's own save of a key the page code changed.
    pub(crate) fn writes_new(&self, rec: &Rec) -> bool {
        std::ptr::eq(self.writes_new.as_ptr(), Rc::as_ptr(rec))
    }

    /// The Modify of `rec` kept the stored spelling; `key` holds the values `rec` has in the primary key.
    pub(crate) fn note_kept(&mut self, rec: &Rec, key: Vec<Value>) {
        self.take_kept(rec);
        self.kept.retain(|(w, _)| w.strong_count() > 0);
        self.kept.push((Rc::downgrade(rec), key));
    }

    /// Takes the note of `rec`, if it has one.
    fn take_kept(&mut self, rec: &Rec) -> Option<Vec<Value>> {
        let at = (self.kept.iter()).position(|(w, _)| std::ptr::eq(w.as_ptr(), Rc::as_ptr(rec)))?;
        Some(self.kept.swap_remove(at).1)
    }
}

/// Whether the two values are one Code or Text spelled two ways.
pub(crate) fn respelled(a: &Value, b: &Value) -> bool {
    matches!((a, b), (Value::Text(a), Value::Text(b)) | (Value::Code(a), Value::Code(b)) if a != b)
}

impl Session {
    /// Whether the page saves, on its own, a key of its stored row that Rec spells another way before OnModifyRecord runs.
    /// BC renames the row then. Where the two differ only in trailing blanks the runner writes Rec's spelling with the
    /// Modify, as it always did; any other difference is refused.
    pub(super) fn page_respells_key(&mut self, rec: &Rec) -> Result<bool, Signal> {
        if self.pages.spelling.by_save_record || rec.borrow().temporary {
            return Ok(false);
        }
        let table = self.table(rec)?;
        let key = &table.keys[0];
        let text = |i: &usize| matches!(rec.borrow().fields[*i], Value::Text(_) | Value::Code(_));
        if !key.iter().any(text) {
            return Ok(false);
        }
        let Some(stored) = self.stored_row(rec)? else {
            return Ok(false);
        };
        let now = rec.borrow();
        let differing = || key.iter().filter(|&&i| respelled(&stored[i], &now.fields[i]));
        if differing().next().is_none() {
            return Ok(false);
        }
        let blanks_only = differing().all(|&i| match (&stored[i], &now.fields[i]) {
            (Value::Text(a), Value::Text(b)) | (Value::Code(a), Value::Code(b)) => {
                a.trim_end_matches(' ') == b.trim_end_matches(' ')
            }
            _ => false,
        });
        if !blanks_only {
            return unsupported(
                "a page saves a row whose key its code spelled another way (BC renames the row, which is not built)",
            );
        }
        Ok(true)
    }

    /// The page's own Modify of `rec`. `respells`: `page_respells_key` before OnModifyRecord.
    pub(super) fn modify_page_row(&mut self, st: &St, rec: &Rec, respells: bool) -> Result<Value, Signal> {
        if respells {
            self.pages.spelling.writes_new = Rc::downgrade(rec);
        }
        let modified = self.modify_saved_row(st, rec);
        self.pages.spelling.writes_new = Weak::new();
        if modified.is_ok() && self.pages.spelling.by_save_record {
            let stored = self.stored_row(rec)?;
            self.read_back_kept_spelling(rec, stored.as_deref());
        }
        modified
    }

    /// The client reads the row again after `CurrPage.SaveRecord` and after an action: where the last Modify of `rec` kept
    /// the stored spelling and `rec` holds the stored row `stored` but for it, `rec` takes the stored spelling.
    pub(super) fn read_back_kept_spelling(&mut self, rec: &Rec, stored: Option<&[Value]>) {
        let (Some(key), Some(stored)) = (self.pages.spelling.take_kept(rec), stored) else {
            return;
        };
        let Ok(table) = self.table(rec) else {
            return;
        };
        let mut read = rec.borrow().fields.to_vec();
        let unchanged = table.keys[0].iter().zip(&key).all(|(&i, k)| !respelled(&read[i], k));
        for &i in &table.keys[0] {
            read[i] = stored[i].clone();
        }
        if unchanged && Self::same_values(&read, stored) {
            let mut r = rec.borrow_mut();
            for &i in &table.keys[0] {
                r.fields[i] = stored[i].clone();
            }
        }
    }
}
