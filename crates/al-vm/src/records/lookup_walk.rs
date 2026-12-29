//! `Next` under a sort key with a lookup FlowField (assumption `flowfield-lookup-key-order`, [`super::flowfield_key`]).
//! Business Central keeps the rows a variable has visited, with the lookup values as read, and the ends it has met; the
//! runner reads the rows anew at each step. Both give the same row while nothing moved the rows, and in a loop that only
//! goes forward from `FindSet` up to its first 0, whatever it writes. A field assigned without a `Modify` moves no row, and
//! `Next` goes on from the row as read (corpus PR 3024, "REC KPK Write Tests").
//!
//! So `Next` runs only from a stamp ([`al_builtins::key_walk::Stamp`]) that a measured read left on the variable. Reading
//! a row ends the stamp (`Session::load`), and so does every method that is not in [`stands`]: a route nobody thought of
//! loses the stamp, and `Next` keeps the answer it had before the assumption. `ReadIsolation` and `LockTable()` are in it
//! only directly after a measured read on a Record ([`Stamp::lock_kept`]).
//!
//! Entry points: `lookup_walk_before`, `lookup_walk_after`, `stamp_lookup_walk`.

use super::flowfield_key::Place;
use super::*;
use crate::bg_readisolation_lock::ISOLATION_READ_COMMITTED;
use crate::recmeta::{ISOLATION_READ_UNCOMMITTED, ISOLATION_UPDLOCK};
use al_builtins::key_walk::{FindOnly, KeyWalk, Stamp, Stand};

/// What the call under way starts from, for [`Session::lookup_walk_after`].
pub(super) enum WalkFrom {
    Nothing,
    /// `Find()` or `Find('=…')` on a variable with this stamp: an answer of false leaves the buffer as that read filled it.
    FindFromStamp(KeyWalk),
    /// `Next`: the walk of the variable, which the row it reads would end.
    Next(KeyWalk),
    Modify(ModifyFrom),
    /// A call on the row of a measured read after which only `Find` may go on: what is left of that walk.
    FindOnly(KeyWalk),
}

/// What a `Modify` starts from: the writes counted before it, whether the stamp was valid, and the values of the stored
/// row that decide its place (`None` without a row).
pub(super) struct ModifyFrom {
    writes: u64,
    valid: bool,
    stored: Option<Vec<Value>>,
}

/// How a method leaves the stamp.
#[derive(PartialEq)]
enum Stands {
    /// As it is.
    Kept,
    /// Without its forward loop: the view may be another one.
    Turned,
    /// No stamp.
    Dropped,
}

/// The keep list. A name in brackets is the cell of a `Next` after the method. `lock_kept`: [`Stamp::lock_kept`].
fn stands(method: RecordOp, args: &[Value], lock_kept: bool) -> Stands {
    match method {
        // `ReadIsolation`, read or set to one of these levels, and `LockTable()` change nothing in the next step:
        // corpus-pr3013:"RIF Lock After Read Tests"/LockAfterRead_CodeKey (and one test per key type).
        RecordOp::ReadIsolation
            if lock_kept
                && matches!(
                    args,
                    [] | [Value::Option(
                        ISOLATION_READ_UNCOMMITTED | ISOLATION_READ_COMMITTED | ISOLATION_UPDLOCK,
                        _
                    )]
                ) =>
        {
            Stands::Kept
        }
        RecordOp::LockTable if lock_kept && args.is_empty() => Stands::Kept,
        // No cell sets the filter group between a read and `Next`.
        RecordOp::FilterGroup if !args.is_empty() => Stands::Dropped,
        // `Next` and `Modify` have their own rules ([`Session::lookup_walk_after`]).
        RecordOp::Next | RecordOp::Modify => Stands::Kept,
        // corpus-pr3024:"REC KPK Tests"/Count_Next,
        // corpus-pr2957:"REC CKF Tests"/SetCurrentKey_CodeLookup_LoopWithWrite_FindSet_ReadsEveryRowOnce (Validate),
        // corpus-pr2988:"REC CKF Tests"/SetCurrentKey_CodeLookup_RecordMethods_Writes (Delete in the loop).
        RecordOp::Count | RecordOp::Validate | RecordOp::Delete => Stands::Kept,
        // corpus-pr2988:"REC CKF Tests"/SetCurrentKey_CodeLookup_RecordMethods_Names_LoopGoesOn.
        RecordOp::TableName
        | RecordOp::TableCaption
        | RecordOp::FieldNo
        | RecordOp::FieldName
        | RecordOp::FieldCaption => Stands::Kept,
        // corpus-pr2988:"REC CKF Tests"/SetCurrentKey_CodeLookup_RecordMethods_TestField_ReadsTheRowInTheVariable,
        // corpus-pr2988:"REC CKF Tests"/SetCurrentKey_CodeLookup_RecordMethods_ViewAndPosition_AnswerFilterAndPrimaryKey.
        RecordOp::TestField
        | RecordOp::GetRangeMin
        | RecordOp::GetRangeMax
        | RecordOp::GetPosition
        | RecordOp::RecordId
        | RecordOp::FilterGroup => Stands::Kept,
        // corpus-pr3024:"REC KPK Tests"/Filter_Added, corpus-pr3024:"REC KPK Tests"/Filter_Removed,
        // corpus-pr3024:"REC KPK Tests"/Copy_AutoCalc, corpus-pr3024:"REC KPK Tests"/CalcSums_Next.
        RecordOp::SetRange | RecordOp::SetFilter | RecordOp::SetAutoCalcFields | RecordOp::CalcSums => Stands::Turned,
        _ => Stands::Dropped,
    }
}

impl Session {
    /// The writes so far, in any company, of the table of `rec` and of each table the FlowFields of its walk read.
    fn walk_writes(&self, rec: &Rec, t: &TableDef) -> Vec<(u32, u64)> {
        let mut tables = self.walk_formula_tables(rec, t);
        tables.push(t.object);
        tables.sort_unstable();
        tables.dedup();
        let writes = &self.tx.write_counts;
        tables.into_iter().map(|o| (o, writes.of_tables(&[o]))).collect()
    }

    /// The values of the stored row of `rec` that decide its place in the walk: the fields of the position, the filtered
    /// ones, and those the FlowFields among them read in their conditions.
    fn stored_place(&mut self, rec: &Rec, t: &TableDef) -> Option<Vec<Value>> {
        let mut fields = Session::position_fields(t, rec.borrow().key);
        fields.extend(rec.borrow().filters.iter().map(|f| f.field));
        fields.extend(self.walk_condition_fields(rec, t));
        let cx = self.cx_for(rec, t).ok()?;
        let pk = Self::sql_key(rec, t, &rec.borrow().fields);
        let row = al_data::Store::get(self.store_of(rec).0, &cx, t, &pk).ok()??;
        Some(fields.iter().map(|&f| row[f].clone()).collect())
    }

    /// The one place that makes a stamp: `rec` has just read its row through a measured fill of
    /// [`super::flowfield_key`]. `forward`: by `FindSet`.
    pub(super) fn stamp_lookup_walk(&self, rec: &Rec, t: &TableDef, forward: bool) {
        let writes = self.walk_writes(rec, t);
        let mut r = rec.borrow_mut();
        let walk = KeyWalk {
            forward: forward.then(|| r.filters.to_vec()),
            stand: Stand {
                read: Default::default(),
                stamp: Some(Box::new(Stamp {
                    key: r.key,
                    adhoc: r.adhoc.clone(),
                    ascending: r.ascending,
                    field_descending: r.field_descending,
                    writes,
                    rollbacks: self.rollbacks,
                    point: true,
                    lock_kept: false,
                })),
                own_moved: false,
                source_written: false,
                table_written: false,
            },
            ..Default::default()
        };
        r.settle_key_walk(walk);
    }

    /// Whether nothing that can move a row of `rec` was written since the stamp. A table that decides the rows now and is
    /// not in the stamp was not counted: no.
    pub(super) fn stamp_unwritten(&self, rec: &Rec, t: &TableDef, stamp: &Stamp) -> bool {
        stamp.rollbacks == self.rollbacks
            && stamp
                .writes
                .iter()
                .all(|&(o, n)| self.tx.write_counts.of_tables(&[o]) == n)
            && self
                .walk_formula_tables(rec, t)
                .iter()
                .all(|o| stamp.writes.iter().any(|(s, _)| s == o))
    }

    /// Whether a lookup source in another table than the record's was written since the read that `stand` is about. BC keeps
    /// looked up values from a read, and only some calls after such a write are measured.
    pub(super) fn source_written_since_read(&self, t: &TableDef, stand: &Stand) -> bool {
        stand.source_written || (stand.stamp.as_deref()).is_some_and(|s| self.written_after(s, |o| o != t.object))
    }

    /// The same for the record's own table, written by any variable: an own `Modify` that the stamp counts as seen
    /// for `Next` ([`Session::own_modify_in_walk`]) is a write too.
    pub(super) fn table_written_since_read(&self, t: &TableDef, stand: &Stand) -> bool {
        stand.table_written || (stand.stamp.as_deref()).is_some_and(|s| self.written_after(s, |o| o == t.object))
    }

    /// Whether a table of `s` that `which` picks was written after `s` was made.
    pub(super) fn written_after(&self, s: &Stamp, which: impl Fn(u32) -> bool) -> bool {
        (s.writes.iter()).any(|&(o, n)| which(o) && self.tx.write_counts.of_tables(&[o]) != n)
    }

    /// Whether `Next` of `rec` runs under its measured lookup key (module header). A key that ran before the assumption
    /// needs no stamp, unless the variable's own `Modify`, which did not run under it, moved the row.
    fn next_is_measured(&self, rec: &Rec, t: &TableDef, args: &[Value]) -> bool {
        let r = rec.borrow();
        let own_moved = r.key_walk.stand.own_moved;
        if !own_moved && self.key_ran_before_assumption(rec, t) {
            return true;
        }
        let forward = one_step(args) && goes_forward(&r.key_walk, &r);
        forward
            || !own_moved
                && (r.key_walk.stand.stamp.as_deref())
                    .is_some_and(|s| s.sorts_as(&r) && self.stamp_unwritten(rec, t, s))
    }

    /// What `method` on a Record that stands on the row of a measured read leaves for `Find` ([`Place`] has the cells): its
    /// stamp, which [`stands`] ends for `Next`.
    fn find_only_after(
        &self,
        method: RecordOp,
        rec: &Rec,
        t: &TableDef,
        args: &[Value],
    ) -> Option<(Box<Stamp>, FindOnly)> {
        let since = match (method, args) {
            (RecordOp::SetPosition, _) => FindOnly::SetPosition,
            (RecordOp::Find, [Value::Text(w)]) if matches!(w.as_str(), ">" | "<") => FindOnly::FoundNothing,
            _ => return None,
        };
        let by_record = empty_find_origin::FindVia::of(self, rec) == empty_find_origin::FindVia::Record;
        // No cell has either call after a write since the read, so neither keeps a state then.
        if !by_record || !matches!(self.place_in_buffer(rec, t), Place::Read) {
            return None;
        }
        let walk = &rec.borrow().key_walk;
        if self.table_written_since_read(t, &walk.stand) {
            return None;
        }
        let stamp = (walk.stand.stamp.clone()).or_else(|| walk.find_only.as_ref().map(|(s, _)| s.clone()));
        Some((stamp?, since))
    }

    /// What a call of `method` leaves of the stamp ([`stands`]). Under a key of the table no stamp stands.
    fn method_on_walk(method: RecordOp, rec: &Rec, args: &[Value]) {
        let mut r = rec.borrow_mut();
        r.key_walk.find_only = None;
        if r.adhoc.is_none() {
            r.key_walk.forward = None;
            r.key_walk.stand.stamp = None;
            return;
        }
        let lock_kept = (r.key_walk.stand.stamp.as_deref()).is_some_and(|s| s.lock_kept);
        match stands(method, args, lock_kept) {
            Stands::Kept => {}
            Stands::Turned => r.key_walk.forward = None,
            Stands::Dropped => {
                r.key_walk.forward = None;
                r.key_walk.stand.stamp = None;
                if matches!(
                    method,
                    RecordOp::SetCurrentKey | RecordOp::Reset | RecordOp::Clear | RecordOp::SetView
                ) {
                    r.key_walk.stand.own_moved = false;
                }
            }
        }
    }

    /// The same for a method called on a RecordRef: many do not reach [`Session::lookup_walk_before`]. A method that a
    /// Record does not have changes no more than the key or the row, which the stamp compares itself. `Find` does reach it,
    /// and there needs the stamp ([`WalkFrom::FindFromStamp`]).
    pub(crate) fn ref_method_on_walk(method: &str, rec: &Rec, args: &[Value]) {
        if rec.borrow().key_walk.stand.stamp.is_none() || method == "Find" {
            return;
        }
        if let Some(op) = RecordOp::from_name(method) {
            // No cell has `ReadIsolation` or `LockTable` on a RecordRef after a read.
            Self::set_lock_kept(rec, false);
            // A set of the level meets [`Session::lock_call_measured`], which needs the stamp to refuse it.
            if !(op == RecordOp::ReadIsolation && !args.is_empty()) {
                Self::method_on_walk(op, rec, args);
            }
        }
    }

    /// Before `method`: refuses a `Next` that is not measured, ends the stamp unless [`stands`] keeps it, and notes what
    /// [`Session::lookup_walk_after`] needs.
    pub(super) fn lookup_walk_before(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        t: &TableDef,
        args: &[Value],
    ) -> Result<WalkFrom, Signal> {
        self.lookup_served = None;
        // Only `SetCurrentKey` gives a key with a FlowField, which is no key of the table.
        if rec.borrow().adhoc.is_none() {
            if rec.borrow().key_walk.stand.stamp.is_some() {
                Self::method_on_walk(method, rec, args);
            }
            return Ok(WalkFrom::Nothing);
        }
        rec.borrow_mut().end_key_walk_of_other_buffer();
        // `Find()` and the forms that begin at the row in the variable: an answer of false leaves it on its row, and `Next`
        // goes on from there (assumption `flowfield-lookup-key-order`; `=` is corpus PR 3024, "REC KLC Tests"/Equal_Rec).
        let equal = method == RecordOp::Find
            && match args {
                [] => true,
                [Value::Text(which)] => ["=", "=>", "=<", "=><"].contains(&which.as_str()),
                _ => false,
            };
        let before = equal.then(|| rec.borrow().key_walk.turned());
        let find_only = self.find_only_after(method, rec, t, args);
        // No cell has a write between the read and `ReadIsolation` or `LockTable()`.
        if matches!(method, RecordOp::ReadIsolation | RecordOp::LockTable) {
            let unwritten =
                (rec.borrow().key_walk.stand.stamp.as_deref()).is_some_and(|s| self.stamp_unwritten(rec, t, s));
            if !unwritten {
                Self::set_lock_kept(rec, false);
            }
        }
        Self::method_on_walk(method, rec, args);
        if find_only.is_some() {
            return Ok(WalkFrom::FindOnly(KeyWalk {
                find_only,
                ..rec.borrow().key_walk.stand.clone().into()
            }));
        }
        if let Some(before) = before.filter(|b| b.stand.stamp.is_some()) {
            // After a set read BC compares the looked up values it kept, not those of now: after a write of a lookup source
            // every one of these forms stays on the row, and the answer and the next row are others (assumption
            // `flowfield-lookup-key-order`, measured on a local BC for corpus PR 3024).
            let set_read = (before.stand.stamp.as_deref()).is_some_and(|s| !s.point);
            if set_read && self.source_written_since_read(t, &before.stand) && self.measured_lookup_key(rec, t) {
                return Err(self.refused_key_order(rec, t));
            }
            return Ok(WalkFrom::FindFromStamp(before));
        }
        if !matches!(method, RecordOp::Next | RecordOp::Modify) || !self.measured_lookup_key(rec, t) {
            return Ok(WalkFrom::Nothing);
        }
        if method == RecordOp::Modify {
            return Ok(WalkFrom::Modify(ModifyFrom {
                writes: total(&self.walk_writes(rec, t)),
                valid: (rec.borrow().key_walk.stand.stamp.as_deref()).is_some_and(|s| self.stamp_unwritten(rec, t, s)),
                stored: self.stored_place(rec, t),
            }));
        }
        if !self.next_is_measured(rec, t, args) {
            return Err(self.refused_key_order(rec, t));
        }
        Ok(WalkFrom::Next(std::mem::take(&mut rec.borrow_mut().key_walk)))
    }

    /// After `method`: a find that a measured fill served stamps the variable, and `Next` goes on from the stamp it had.
    pub(super) fn lookup_walk_after(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        t: &TableDef,
        args: &[Value],
        (from, done): (WalkFrom, &Result<Value, Signal>),
    ) {
        match from {
            WalkFrom::Next(mut walk) => {
                // No cell has `ReadIsolation` or `LockTable()` after a `Next`.
                if let Some(stamp) = walk.stand.stamp.as_deref_mut() {
                    stamp.lock_kept = false;
                }
                let stepped = one_step(args) && matches!(done, Ok(Value::Integer(1)));
                let mut r = rec.borrow_mut();
                if !stepped || !goes_forward(&walk, &r) {
                    walk.forward = None;
                }
                // A `Next` that answered 0 read no row: the buffer is still the one of the read before.
                if matches!(done, Ok(Value::Integer(n)) if *n != 0) {
                    walk.row.clear();
                }
                r.settle_key_walk(walk);
                r.set_read_of_key_walk();
            }
            WalkFrom::Modify(from) => self.own_modify_in_walk(rec, t, from),
            WalkFrom::FindOnly(walk) if matches!(done, Ok(Value::Null | Value::Boolean(false))) => {
                rec.borrow_mut().settle_key_walk(walk)
            }
            // The buffer is as the read before filled it, and `Next` reads the rows of now from there, whatever another
            // variable wrote in between (corpus-pr3024:"REC KLC Tests"/Equal_Rec). No cell has a rollback there.
            WalkFrom::FindFromStamp(before) if matches!(done, Ok(Value::Boolean(false))) => {
                let same = (before.stand.stamp.as_deref()).is_some_and(|s| s.rollbacks == self.rollbacks);
                if same && !before.stand.own_moved {
                    let source_written = self.source_written_since_read(t, &before.stand);
                    let table_written = self.table_written_since_read(t, &before.stand);
                    self.stamp_lookup_walk(rec, t, false);
                    let mut r = rec.borrow_mut();
                    r.key_walk.stand.source_written = source_written;
                    r.key_walk.stand.table_written = table_written;
                    r.key_walk.row = before.row;
                    r.set_read_of_key_walk();
                }
            }
            WalkFrom::Nothing | WalkFrom::FindFromStamp(_) | WalkFrom::FindOnly(_) => {
                let finds = matches!(
                    method,
                    RecordOp::FindSet | RecordOp::FindFirst | RecordOp::FindLast | RecordOp::Find
                );
                let served = finds && self.lookup_served.take() == Some(Rc::as_ptr(rec));
                if served && !matches!(done, Err(_) | Ok(Value::Boolean(false))) {
                    self.stamp_lookup_walk(rec, t, method == RecordOp::FindSet);
                    rec.borrow_mut().set_read_of_key_walk();
                }
            }
        }
        // `Get` has no answer to look at here: it stamps in its own fill ([`Session::stamp_row_read`]).
        let read = matches!(method, RecordOp::FindFirst | RecordOp::FindSet | RecordOp::FindLast);
        if read && !matches!(done, Err(_) | Ok(Value::Boolean(false))) {
            self.lock_kept_after_read(rec);
        }
    }

    /// The stamp of a row that `method` filled into `rec`, with no walk set up.
    pub(super) fn stamp_row_read(&mut self, method: RecordOp, rec: &Rec, t: &TableDef) {
        self.stamp_lookup_walk(rec, t, false);
        if method == RecordOp::Get {
            self.lock_kept_after_read(rec);
        }
    }

    /// After `FindFirst`, `FindSet`, `FindLast` or `Get`, the reads with a cell for a `ReadIsolation` or `LockTable()`
    /// after them, none in a page background task (corpus-pr3013:"RIF Lock After Read Tests"/LockAfterRead_DateKey).
    fn lock_kept_after_read(&self, rec: &Rec) {
        if self.pages.bg_worker.is_none() {
            Self::set_lock_kept(rec, true);
        }
    }

    /// Whether `ReadIsolation` or `LockTable()` may run on what `rec` holds. A read of the level changes nothing. A set or a
    /// lock on the state of a served read runs only where [`stands`] keeps the walk and nothing was written since
    /// (corpus-pr3013:"RIF Lock After Read Tests"/LockAfterRead_CodeKey). No cell has another one, so it keeps its refusal.
    pub(super) fn lock_call_measured(&self, method: RecordOp, rec: &Rec, t: &TableDef, args: &[Value]) -> bool {
        if method == RecordOp::ReadIsolation && args.is_empty() {
            return true;
        }
        (rec.borrow().key_walk.stand.stamp.as_deref())
            .is_none_or(|s| self.stamp_unwritten(rec, t, s) && stands(method, args, s.lock_kept) == Stands::Kept)
    }

    /// [`Stamp::lock_kept`] of the stamp of `rec`, when it has one.
    fn set_lock_kept(rec: &Rec, kept: bool) {
        if let Some(stamp) = rec.borrow_mut().key_walk.stand.stamp.as_deref_mut() {
            stamp.lock_kept = kept;
        }
    }

    /// The variable's own `Modify` moves no row when it is the only write and leaves the place of the stored row as it was
    /// (corpus-pr3024:"REC KPK Write Tests"/ModifyThatMovesNoRow_Code): a stamp that was valid counts it as seen. Not when
    /// a FlowField of the walk reads the table itself.
    fn own_modify_in_walk(&mut self, rec: &Rec, t: &TableDef, from: ModifyFrom) {
        let now = self.walk_writes(rec, t);
        if total(&now) == from.writes {
            return;
        }
        let by_itself = total(&now) == from.writes + 1
            && self
                .tx
                .open
                .writes
                .last()
                .is_some_and(|w| w.by.is_some_and(|by| by.writer == Rc::as_ptr(rec) as usize));
        let kept = by_itself
            && !self.walk_formula_tables(rec, t).contains(&t.object)
            && from.stored.is_some_and(|before| {
                self.stored_place(rec, t)
                    .is_some_and(|after| before.iter().zip(&after).all(|(x, y)| x.identical(y)))
            });
        // Its one write stored a link field assigned since the read (corpus PR 3024, "REC KLC Tests"/Equal_Rec_AfterModify).
        let mut links = self.walk_condition_fields(rec, t);
        links.retain(|p| by_itself && !Session::position_fields(t, rec.borrow().key).contains(p));
        let mut r = rec.borrow_mut();
        let mut walk = std::mem::take(&mut r.key_walk);
        for p in links {
            if let Some(v) = walk.row.get_mut(p) {
                *v = r.fields[p].clone();
            }
        }
        if !kept {
            walk.stand.own_moved = true;
        } else if let Some(s) = walk.stand.stamp.as_deref_mut().filter(|_| from.valid) {
            for (table, n) in &mut s.writes {
                *n = self.tx.write_counts.of_tables(&[*table]);
            }
            walk.stand.table_written = true;
        }
        r.settle_key_walk(walk);
    }
}

/// `Next()` or `Next(1)`.
fn one_step(args: &[Value]) -> bool {
    matches!(args, [] | [Value::Integer(1)])
}

fn total(writes: &[(u32, u64)]) -> u64 {
    writes.iter().map(|(_, n)| n).sum()
}

/// Whether `walk` is a loop that only went forward from `FindSet`, and `r` still has the view of that read.
fn goes_forward(walk: &KeyWalk, r: &RecordState) -> bool {
    let (Some(stamp), Some(filters)) = (&walk.stand.stamp, &walk.forward) else {
        return false;
    };
    stamp.sorts_as(r) && same_filters(filters, &r.filters)
}
