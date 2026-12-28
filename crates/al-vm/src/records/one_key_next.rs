//! `Next` after a find whose filter leaves one primary key, under a lookup FlowField key, while the filter is still set. The
//! find leaves the lookups of the key blank. `Next` then reads the row once more, lookups filled, after FindFirst, and
//! answers 0 after FindSet, FindLast, `Find('-')` and `Find('+')`: assumption `flowfield-lookup-key-order`
//! (corpus-pr3024:"REC KLC Tests"/Single_Code, corpus-pr3024:"REC KLC Tests"/Ref_FindFirst_FilterKept,
//! corpus-pr3024:"REC KLC Tests"/Ref_View_Code). Measured for one step forward or backward, in ascending order, directly
//! after the find; a method that only reads the variable in between ([`only_reads_the_variable`]) changes nothing. Anywhere
//! else the record does not know ([`FoundBy::Unknown`]): a key of Code lookups refuses, so does any key after a write
//! since the find, and otherwise a key answers from the looked up values the find left out. Entry points: `record_op_after_one_key` (which find it was),
//! `position_after_one_key` and `next_after_one_key` (called by `scan_flowfield_key`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::one_key_find::{FoundBy, OneKeyFind};

/// Whether `method` reads the record variable or the table's metadata, reaches no database and changes nothing, so the
/// find the variable stands on stays as it is.
fn only_reads_the_variable(method: RecordOp, args: &[Value]) -> bool {
    use RecordOp::{Ascending, GetAscending, SetView, TestField};
    asks_about_record_only(method)
        || (reads_own_view(method) && method != SetView)
        || matches!(method, GetAscending | TestField)
        || (method == Ascending && args.is_empty())
}

impl Session {
    /// [`Session::record_op_tracked`], and what the record knows afterwards about its find of one key.
    pub(super) fn record_op_after_one_key(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        use RecordOp::{
            Clear, Find, FindFirst, FindLast, FindSet, Get, GetBySystemId, Init, Next, SetFilter, SetRange,
        };
        if only_reads_the_variable(method, args) {
            return self.record_op_tracked(method, rec, args);
        }
        let one_step = matches!(args.first(), None | Some(Value::Integer(1 | -1)));
        if !matches!(method, SetFilter | SetRange) && !(method == Next && one_step) {
            rec.borrow_mut().one_key_find.forget();
        }
        let r = self.record_op_tracked(method, rec, args);
        let mut state = rec.borrow_mut();
        let Some(left) = state.one_key_find.get_mut() else {
            return r;
        };
        let read_a_row = !matches!(r, Ok(Value::Boolean(false) | Value::Integer(0)) | Err(_));
        match method {
            SetFilter | SetRange => left.filter_written = true,
            // The scan has just noted this find; an older one is unknown by now.
            FindFirst if left.by == FoundBy::Another => left.by = FoundBy::FindFirst,
            Find | FindLast | FindSet if left.by == FoundBy::Another => {}
            Find | FindFirst | FindLast | FindSet | Get | GetBySystemId if read_a_row => {
                state.one_key_find = OneKeyFind::default();
            }
            Init | Clear => state.one_key_find = OneKeyFind::default(),
            // The row Next read has its lookups: under a filter written since the find the walk goes on as any other; a
            // second Next under the filter of the find is not measured.
            Next if read_a_row && left.filter_written => state.one_key_find = OneKeyFind::default(),
            Next if read_a_row => state.one_key_find = OneKeyFind::new(FoundBy::Unknown, Vec::new()),
            // A write (Modify, Validate) runs here that did not run under the key before the key was followed, so there
            // is no earlier answer for the `Next` after it, and no cell.
            _ => {
                left.by = FoundBy::Unknown;
                left.past_refusal |=
                    method != RecordOp::SetCurrentKey && !flowfield_key::runs(method, FLOWFIELD_KEY, args);
            }
        }
        drop(state);
        r
    }

    /// Notes that a find of one key reads `stored` without the lookups of the key, which `filled` holds.
    pub(super) fn note_one_key_find(&self, rec: &Rec, t: &TableDef, stored: &[Value], filled: &[Value]) {
        let mut state = rec.borrow_mut();
        let looked_up = t.keys[state.key]
            .iter()
            .filter(|&&p| !Self::same_key_values_at(t, p, stored, filled))
            .map(|&p| (p, filled[p].clone()))
            .collect();
        state.one_key_find = OneKeyFind::new(FoundBy::Another, looked_up);
    }

    fn same_key_values_at(t: &TableDef, p: usize, a: &[Value], b: &[Value]) -> bool {
        t.cmp_key_field(p, &a[p], &b[p]) == std::cmp::Ordering::Equal
    }

    /// Whether the buffer stands on the one row a filter of `rec` leaves, or left it by a field write, after a find of one
    /// key that `Next` no longer knows.
    fn one_key_unknown(rec: &Rec) -> bool {
        let r = rec.borrow();
        r.one_key_find.get().is_some_and(|left| {
            left.by == FoundBy::Unknown || left.filter_written || !r.ascending || r.field_descending != 0
        })
    }

    /// The position a walk starts from. After a find of one key that is unknown by now, a key that is not of Code lookups
    /// gets the looked up values back into the buffer, and the walk starts from them.
    pub(super) fn position_after_one_key(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        after: &Option<Vec<Value>>,
    ) -> Option<Vec<Value>> {
        let given = after.clone()?;
        if !Self::filters_one_key(rec, t) || !Self::one_key_unknown(rec) || self.code_lookup_key(rec, t) {
            return Some(given);
        }
        let moved = rec
            .borrow()
            .one_key_find
            .get()
            .is_some_and(|l| l.by != FoundBy::Unknown);
        if moved && !Self::on_filtered_key(rec, t) {
            return Some(given);
        }
        Some(Self::put_lookups_back(rec, t))
    }

    fn put_lookups_back(rec: &Rec, t: &TableDef) -> Vec<Value> {
        let mut r = rec.borrow_mut();
        let looked_up = r
            .one_key_find
            .get()
            .map(|left| left.looked_up.clone())
            .unwrap_or_default();
        for (p, v) in looked_up {
            r.fields[p] = v;
        }
        position(t, r.key, &r.fields)
    }

    /// What a walk under a lookup key answers after a find of one key, when the filter leaves the row of the buffer: `row` is
    /// the row next to the position. Any other walk answers `row`.
    pub(super) fn next_after_one_key(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        forward: bool,
        row: Option<Vec<Value>>,
    ) -> Result<Option<Vec<Value>>, Signal> {
        if !Self::filters_one_key(rec, t) || !Self::on_filtered_key(rec, t) {
            return Ok(row);
        }
        let code = self.code_lookup_key(rec, t);
        let by = match rec.borrow().one_key_find.get().map(|left| left.by) {
            Some(by) => by,
            // Blank lookups that no find left (a field write before the first read) are not measured either.
            None if code && row.is_some() => FoundBy::Unknown,
            None => return Ok(row),
        };
        match by {
            _ if Self::one_key_unknown(rec) => {}
            FoundBy::Another => {
                if row.is_some() {
                    assume(Assumption::FlowfieldLookupKeyOrder);
                }
                return Ok(None);
            }
            FoundBy::FindFirst if forward == row.is_some() => {
                assume(Assumption::FlowfieldLookupKeyOrder);
                return Ok(row);
            }
            FoundBy::FindFirst if !code => {
                Self::put_lookups_back(rec, t);
                return Ok(None);
            }
            FoundBy::FindFirst | FoundBy::Unknown => {}
        }
        if code || rec.borrow().one_key_find.get().is_some_and(|l| l.past_refusal) {
            return unsupported(format!(
                "Next after a find of one primary key, not directly after it: {FLOWFIELD_KEY}"
            ));
        }
        Ok(row)
    }

    /// Whether the buffer holds the primary key that a filter of `rec` leaves.
    fn on_filtered_key(rec: &Rec, t: &TableDef) -> bool {
        let r = rec.borrow();
        r.filters
            .iter()
            .filter(|f| t.keys[0][..] == [f.field])
            .filter_map(|f| Some((f.field, flowfield_key::one_value(&f.expr)?)))
            .any(|(pk, v)| ops::compare(v, &r.fields[pk]).is_ok_and(|o| o == std::cmp::Ordering::Equal))
    }
}
