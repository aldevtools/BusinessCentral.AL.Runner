//! Which spelling of an equal key a page's saves leave in the row, where Rec spells it another way.
//!
//! An explicit `Rec.Modify`, a key assigned in OnModifyRecord and `CurrPage.SaveRecord` keep the stored spelling, and the
//! page saves nothing more (corpus-pr3114:"Write Collation Routes"/CardSavesKeyOfOtherSpelling, ListSavesKeyOfOtherSpelling).
//! After an action with a `Rec.Modify` the page shows the stored spelling, after one with `CurrPage.SaveRecord` the one the
//! code assigned, and the stored key stays at every later change and save of that page (both measured for corpus PR
//! 3114). BC saves a key the page code changed before that as a Rename
//! (CardFieldEditKeyOfOtherSpelling), which is not built: the page's own Modify writes Rec's spelling where the two differ
//! only in trailing blanks, and every other such save is refused.
//! Entry points: `modify_page_row` and `page_respells_key` (by `save_row`), `holds_kept_row` (by `saved_by_action`),
//! `KeySpelling` (by `keep_stored_parts` in `records/store_write.rs` and by `save_record_now`).

use super::*;
use al_data::TableDef;
use std::rc::Weak;

/// What the Modify of a page does with a key that Rec spells another way than the stored row.
#[derive(Default)]
pub(crate) struct KeySpelling {
    /// `CurrPage.SaveRecord` is saving.
    pub(crate) by_save_record: bool,
    /// The Rec whose spelling the page's own Modify writes now.
    writes_new: Weak<RefCell<RecordState>>,
    /// Per living record whose Modify kept the stored spelling. Per record, so that code that modifies another record cannot
    /// replace what the page's Rec noted.
    kept: Vec<Kept>,
    /// The row versions a record that held them wrote into a temporary table (`Session::note_temporary_write`).
    through_temporary: std::collections::BTreeSet<i64>,
    /// The row versions of queued Inserts sent by a statement BC may not send at (`Session::send_queue_unsure`).
    unsure: std::collections::BTreeSet<i64>,
}

impl KeySpelling {
    pub(crate) fn note_unsure(&mut self, version: i64) {
        self.unsure.insert(version);
    }

    /// BC has sent the row since: it has the row version `version`.
    pub(crate) fn settle(&mut self, version: i64) {
        self.unsure.remove(&version);
    }

    /// Whether it is unknown that BC gave the Insert of the row version `version` that version.
    pub(crate) fn is_unsure(&self, version: i64) -> bool {
        self.unsure.contains(&version)
    }

    pub(crate) fn note_through_temporary(&mut self, version: i64) {
        self.through_temporary.insert(version);
    }

    pub(crate) fn went_through_temporary(&self, version: i64) -> bool {
        self.through_temporary.contains(&version)
    }

    /// The session hands out its row versions again from a baseline: the noted ones may become other rows'.
    pub(crate) fn forget_versions(&mut self) {
        self.through_temporary.clear();
        self.unsure.clear();
    }

    /// Whether no save runs and no record it noted still lives.
    pub(crate) fn holds_no_record(&self) -> bool {
        let lives = |w: &Weak<RefCell<RecordState>>| w.strong_count() > 0;
        !self.by_save_record && !lives(&self.writes_new) && !self.kept.iter().any(|k| lives(&k.rec))
    }

    /// Whether the Modify of `rec` that runs now is the page's own save of a key the page code changed.
    pub(crate) fn writes_new(&self, rec: &Rec) -> bool {
        std::ptr::eq(self.writes_new.as_ptr(), Rc::as_ptr(rec))
    }

    /// The Modify of `rec` kept the stored spelling; `key` holds the values `rec` has in the primary key.
    pub(crate) fn note_kept(&mut self, rec: &Rec, key: Vec<Value>) {
        self.take_kept(rec);
        self.kept.retain(|k| k.rec.strong_count() > 0);
        self.kept.push(Kept {
            rec: Rc::downgrade(rec),
            key,
            shown: false,
        });
    }

    /// Whether `CurrPage.SaveRecord` saved the key values `key` of `rec` under another spelling, so that the page shows
    /// them.
    fn shows(&self, rec: &Rec, key: &[Value]) -> bool {
        (self.kept.iter()).any(|k| k.is_of(rec) && k.shown && Session::same_values(&k.key, key))
    }

    /// `CurrPage.SaveRecord` saved `rec`: where that kept the stored spelling, the page goes on to show the one `rec` holds.
    fn note_shown(&mut self, rec: &Rec) {
        for k in self.kept.iter_mut().filter(|k| k.is_of(rec)) {
            k.shown = true;
        }
    }

    /// Takes the note of `rec`, if it has one.
    fn take_kept(&mut self, rec: &Rec) -> Option<Kept> {
        let at = self.kept.iter().position(|k| k.is_of(rec))?;
        Some(self.kept.swap_remove(at))
    }
}

/// A record whose last Modify kept the stored spelling.
struct Kept {
    rec: Weak<RefCell<RecordState>>,
    /// The key values the record held then.
    key: Vec<Value>,
    /// `CurrPage.SaveRecord` ran that Modify.
    shown: bool,
}

impl Kept {
    fn is_of(&self, rec: &Rec) -> bool {
        std::ptr::eq(self.rec.as_ptr(), Rc::as_ptr(rec))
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
        if !key.iter().any(text) || self.shows_saved_key(rec, &table) {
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

    fn shows_saved_key(&self, rec: &Rec, table: &TableDef) -> bool {
        let key = table.primary_key(&rec.borrow().fields);
        self.pages.spelling.shows(rec, &key)
    }

    /// The page's own Modify of `rec`. `respells`: `page_respells_key` before OnModifyRecord.
    pub(super) fn modify_page_row(&mut self, st: &St, rec: &Rec, respells: bool) -> Result<Value, Signal> {
        if respells {
            self.pages.spelling.writes_new = Rc::downgrade(rec);
        }
        // A later save of the key the page shows leaves the stored one, and the page goes on to show its own.
        let table = self.table(rec)?;
        let shown = self.shows_saved_key(rec, &table);
        let modified = self.modify_saved_row(st, rec);
        self.pages.spelling.writes_new = Weak::new();
        if modified.is_ok() && (shown || self.pages.spelling.by_save_record) {
            self.pages.spelling.note_shown(rec);
        }
        modified
    }

    /// Whether `rec`, after an action, holds the stored row `stored` but for the spelling its last Modify kept, so nothing is
    /// left to save. The client reads the row again after a `Rec.Modify`: `rec` takes the stored spelling. After
    /// `CurrPage.SaveRecord` it goes on to show the spelling the code assigned.
    pub(super) fn holds_kept_row(&mut self, rec: &Rec, stored: Option<&[Value]>) -> Result<bool, Signal> {
        let (Some(note), Some(stored)) = (self.pages.spelling.take_kept(rec), stored) else {
            return Ok(false);
        };
        let table = self.table(rec)?;
        let mut read = rec.borrow().fields.to_vec();
        let unchanged = table.keys[0]
            .iter()
            .zip(&note.key)
            .all(|(&i, k)| !respelled(&read[i], k));
        for &i in &table.keys[0] {
            read[i] = stored[i].clone();
        }
        let holds = unchanged && Self::same_values(&read, stored);
        if holds && note.shown {
            self.pages.spelling.kept.push(note);
        } else if holds {
            let mut r = rec.borrow_mut();
            for &i in &table.keys[0] {
                r.fields[i] = stored[i].clone();
            }
        }
        Ok(holds)
    }

    /// The page's refresh reads the row of `rec` again. A key that `CurrPage.SaveRecord` saved under another spelling, and that
    /// `rec` still holds that way, goes on to show it.
    pub(super) fn read_row_again(&mut self, rec: &Rec) -> Result<(), Signal> {
        let table = self.table(rec)?;
        let mut key = table.primary_key(&rec.borrow().fields);
        let shown = self.shows_saved_key(rec, &table).then(|| key.clone());
        self.ret_used = true;
        let found = self.record_op(al_builtins::record_op::RecordOp::Get, rec, &mut key)?;
        if let (Some(shown), Value::Boolean(true)) = (shown, found) {
            let mut r = rec.borrow_mut();
            for (&i, v) in table.keys[0].iter().zip(shown) {
                r.fields[i] = v;
            }
        }
        Ok(())
    }
}
