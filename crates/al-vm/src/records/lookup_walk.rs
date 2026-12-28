//! `Next` after a write under a sort key with a lookup FlowField (assumption `flowfield-lookup-key-order`,
//! [`super::flowfield_key`]). Business Central keeps the rows a variable has visited, with the lookup values as read, and
//! the ends it has met; the runner reads the rows anew at each step. Both give the same row while nothing moved the rows,
//! and in a loop that only goes forward from `FindSet` up to its first 0, whatever it writes. Every other `Next` after a
//! write that can move a row refuses. A field assigned without a `Modify` moves no row, and `Next` goes on from the row as
//! read (corpus PR 3024, "REC KPK Write Tests").
//!
//! Entry points: `lookup_walk_before`, `lookup_walk_after`, `start_lookup_walk`.

use super::*;
use al_builtins::key_walk::KeyWalk;

/// What a `Modify` starts from: the writes counted before it, and the values of the stored row that decide its place
/// (`None` without a row).
pub(super) struct ModifyFrom {
    writes: u64,
    stored: Option<Vec<Value>>,
}

impl Session {
    /// How many writes so far can move a row of `rec` under its lookup key: those of its table and of the tables the
    /// FlowFields of its walk read, in any company, and the rollbacks, which take rows back.
    fn key_writes(&self, rec: &Rec, t: &TableDef) -> u64 {
        let mut tables = self.walk_formula_tables(rec, t);
        tables.push(t.object);
        self.tx.write_counts.of_tables(&tables) + self.rollbacks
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

    /// The first scan under a measured lookup key, of a find or of a `Next` without one, starts the walk.
    pub(super) fn start_lookup_walk(&self, rec: &Rec, t: &TableDef) {
        if matches!(rec.borrow().key_walk, KeyWalk::None) {
            let now = self.key_writes(rec, t);
            rec.borrow_mut().key_walk = KeyWalk::Turned(Some(now));
        }
    }

    /// Before `method` on a record in such a walk: refuses the `Next` of the module header, and notes what a `Modify` starts
    /// from. A key that ran before the assumption keeps its answer, unless the variable's own `Modify`, which did not run
    /// under it, moved the row.
    pub(super) fn lookup_walk_before(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        t: &TableDef,
        args: &[Value],
    ) -> Result<Option<ModifyFrom>, Signal> {
        let Some(at) = rec.borrow().key_walk.writes() else {
            return Ok(None);
        };
        if !matches!(method, RecordOp::Next | RecordOp::Modify) || !self.measured_lookup_key(rec, t) {
            return Ok(None);
        }
        let writes = self.key_writes(rec, t);
        if method == RecordOp::Modify {
            let stored = self.stored_place(rec, t);
            return Ok(Some(ModifyFrom { writes, stored }));
        }
        if at.is_none() || at != Some(writes) && !self.key_ran_before_assumption(rec, t) {
            let forward = matches!(rec.borrow().key_walk, KeyWalk::Forward(_)) && one_step(args);
            if !forward {
                return Err(self.refused_key_order(rec, t));
            }
            rec.borrow_mut().key_walk = KeyWalk::Forward(None);
        }
        Ok(None)
    }

    /// After `method` on a record in such a walk: where the variable stands now. A method that is not named here and is no
    /// plain read or write turns the walk.
    pub(super) fn lookup_walk_after(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        t: &TableDef,
        args: &[Value],
        (from, done): (Option<ModifyFrom>, &Result<Value, Signal>),
    ) {
        if matches!(rec.borrow().key_walk, KeyWalk::None) {
            return;
        }
        let found = !matches!(done, Err(_) | Ok(Value::Boolean(false)));
        let walk = match method {
            RecordOp::SetCurrentKey | RecordOp::Reset | RecordOp::Clear | RecordOp::SetView => KeyWalk::None,
            RecordOp::FindSet if found => KeyWalk::Forward(Some(self.key_writes(rec, t))),
            RecordOp::FindSet
            | RecordOp::FindFirst
            | RecordOp::FindLast
            | RecordOp::Find
            | RecordOp::Get
            | RecordOp::GetBySystemId => KeyWalk::Turned(Some(self.key_writes(rec, t))),
            RecordOp::Next if one_step(args) && matches!(done, Ok(Value::Integer(1))) => return,
            RecordOp::Modify => return self.own_modify_in_walk(rec, t, from),
            RecordOp::Count
            | RecordOp::IsEmpty
            | RecordOp::IsTemporary
            | RecordOp::TableName
            | RecordOp::TableCaption
            | RecordOp::FieldNo
            | RecordOp::FieldName
            | RecordOp::FieldCaption
            | RecordOp::CurrentKey
            | RecordOp::GetAscending
            | RecordOp::GetFilter
            | RecordOp::GetFilters
            | RecordOp::GetRangeMin
            | RecordOp::GetRangeMax
            | RecordOp::HasFilter
            | RecordOp::GetView
            | RecordOp::GetPosition
            | RecordOp::RecordId
            | RecordOp::TestField
            | RecordOp::CalcFields
            | RecordOp::Validate
            | RecordOp::Insert
            | RecordOp::Rename
            | RecordOp::Delete => return,
            _ => rec.borrow().key_walk.turned(),
        };
        rec.borrow_mut().key_walk = walk;
    }

    /// The variable's own `Modify` moves no row when it is the only write and leaves the place of the stored row as it was
    /// (corpus PR 3024, "REC KPK Write Tests", write `Same`): the walk counts it as seen. Not when a FlowField of the walk
    /// reads the table itself.
    fn own_modify_in_walk(&mut self, rec: &Rec, t: &TableDef, from: Option<ModifyFrom>) {
        let Some(from) = from else {
            return;
        };
        let now = self.key_writes(rec, t);
        if now == from.writes {
            return;
        }
        let by_itself = now == from.writes + 1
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
        let mut r = rec.borrow_mut();
        r.key_walk = match r.key_walk.writes() {
            Some(at) if kept && at != Some(from.writes) => r.key_walk.with_writes(at),
            _ if kept => r.key_walk.with_writes(Some(now)),
            _ => r.key_walk.with_writes(None),
        };
    }
}

/// `Next()` or `Next(1)`.
fn one_step(args: &[Value]) -> bool {
    matches!(args, [] | [Value::Integer(1)])
}
