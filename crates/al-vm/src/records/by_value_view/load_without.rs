//! What a by-value copy would have loaded without assumption `by-value-record-copy` (`LoadState::loaded_without`), and the
//! uses it would answer otherwise: each of them records the assumption. Such a copy fetched a whole row where the request it
//! left with its caller names some fields, or a later subscriber's copy holds the loaded fields of the caller's record now and
//! not the first copy's. Without the assumption the fields left out are read from the row when AL reads them, so the answer
//! is another one where the row changed or is gone since the fetch (al-test-cli suite `by_value_load_marks`, acts `Stale*`,
//! `Gone`, `RenameGone`, `RefDirtySame`).
//!
//! It also owns the field values such a later copy holds that are other ones than the first copy's (`Fields::otherwise`):
//! which positions they are, and which uses of them record the assumption.

use super::Rec;
use crate::Session;
use crate::partial::{blob_or_media, in_hand, note_full_fetch, partial_buffer, row_id};
use crate::partial_gone::FIRST_SYSTEM_FIELD;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{Buffer, FetchedRow, FieldSet, Held, LoadState, LoadedWithout, RecordState, Value};
use al_data::{Store, TableDef};
use std::cell::RefCell;
use std::rc::Rc;

/// The buffer of `load` with the loaded fields it would have without the assumption.
pub(crate) fn buffer_without(load: &LoadState) -> Option<Buffer> {
    let mut b = load.buffer.clone()?;
    if let Some(w) = &load.loaded_without {
        b.have = Held::new(w.have.clone());
    }
    Some(b)
}

/// `now`, a later subscriber's copy, has other loaded fields than the first copy had (`first`, without the assumption).
pub(super) fn keep_loaded_without(first: &LoadState, now: &mut RecordState) {
    let without = LoadedWithout {
        have: buffer_without(first).map_or(FieldSet::Of(Vec::new()), |b| b.have.noted().clone()),
        assigned: Vec::new(),
    };
    let count = now.fields.len();
    set_without(&mut now.load, Some(without), count, &now.fields);
}

/// Keeps `without` for `load`, the buffer of a record of `count` fields. Its loads then compare with the row the buffer was filled from, which is `row` where no
/// fetch noted one.
fn set_without(load: &mut LoadState, without: Option<LoadedWithout>, count: usize, row: &[Value]) {
    load.set_loaded_without(without, count);
    if load.loaded_without.is_some()
        && let Some(b) = &mut load.buffer
        && b.fetched.0.is_none()
    {
        b.fetched = FetchedRow(Some(Rc::new(row.to_vec())));
    }
}

/// IsDirty of `r` answers No (`changed` is `None`), or Yes because field `changed` differs. A field assigned while not
/// loaded makes the record dirty whatever it holds, and one neither loaded nor assigned is not compared.
pub(crate) fn note_dirty_without(r: &RecordState, changed: Option<usize>) {
    let Some(w) = &r.load.loaded_without else { return };
    let same = match changed {
        None => w.assigned.is_empty(),
        Some(p) => w.have.contains(p) || !w.assigned.is_empty(),
    };
    if !same {
        assume(Assumption::ByValueRecordCopy);
    }
}

/// `source`, a by-value copy that left its caller's SetLoadFields request behind, as it would be without the assumption:
/// with that request and the fields it would have loaded. What it hands on goes by that state, so a rule that drops such a
/// request drops this one too and gives the ids it gives there. `None` where its view rests on an assumption or is marked:
/// without the assumption the copy refused, and what it hands on keeps the left request.
pub(super) fn with_left_request(source: &Rec) -> Option<Rec> {
    let s = source.borrow();
    if s.load.list.left_request().is_none() || !s.view_assumptions.is_empty() || s.unpinned_buffer.is_some() {
        return None;
    }
    let mut st = s.clone();
    st.load.buffer = buffer_without(&st.load);
    let partial = (st.load.buffer.as_ref()).is_some_and(|b| !matches!(b.have.noted(), FieldSet::All));
    st.load.partial = Held::new(partial);
    st.load.loaded_without = None;
    st.load.list = st.load.list.with_left_request();
    Some(Rc::new(RefCell::new(st)))
}

/// The positions where `later`, a later subscriber's copy, holds another value than the first copy (`first`), which it is
/// without the assumption. Where one value differs, a field either copy did not load counts too: a read of it loads the row
/// of other values.
pub(super) fn values_otherwise(first: &RecordState, later: &RecordState) -> Option<Rc<Vec<usize>>> {
    let differs = |p: usize| !Session::same_stored_images(&first.fields[p..=p], &later.fields[p..=p]);
    if !(0..later.fields.len()).any(differs) {
        return None;
    }
    let left_out = |r: &RecordState, p| r.load.buffer.as_ref().is_some_and(|b| !b.have.noted().contains(p));
    let all = (0..later.fields.len()).filter(|&p| differs(p) || left_out(first, p) || left_out(later, p));
    Some(Rc::new(all.collect()))
}

/// The value at `at` is read from a buffer whose values at `otherwise` are other ones than without the assumption
/// (`Fields::otherwise`). Called by the one read accessor, `platform/assumed_value.rs` `assumed_value_read`.
#[cold]
pub(crate) fn note_value_read(otherwise: &[usize], at: usize) {
    if otherwise.contains(&at) {
        assume(Assumption::ByValueRecordCopy);
    }
}

/// The values at `at` of `r`, or every value (`None`), leave the buffer for code that reads them as a whole row.
pub(crate) fn note_values_taken(r: &RecordState, at: Option<&[usize]>) {
    let Some(o) = r.fields.otherwise() else { return };
    if at.is_none_or(|at| at.iter().any(|p| o.contains(p))) {
        assume(Assumption::ByValueRecordCopy);
    }
}

/// The values a record method takes out of the buffer as part of a row: the row itself, or the place of a find.
enum Taken {
    Nothing,
    /// The primary key and the fields of the current key: the place the next row is looked for from.
    Place,
    /// Every field: the row it stores, compares or gives to triggers as xRec.
    Row,
}

/// What `method` with `args` takes. A find that asks for the first or last row, a filter and a key take nothing. A method
/// that takes single fields (TestField, TransferFields, a condition of CalcFields or Relation) reads them through the read
/// accessor, and one that takes the primary key (RecordId, GetPosition, Mark, SetRecFilter, FieldError, LoadFields, a Blob
/// of CalcFields; the link methods by their RecordId) notes it where it takes it: a RecordRef gets there without this list.
fn taken(method: RecordOp, args: &[Value]) -> Taken {
    use RecordOp::*;
    match method {
        Insert | Modify | Delete | Rename | Validate | IsDirty => Taken::Row,
        Next => Taken::Place,
        Find => match args.first() {
            Some(Value::Text(w)) if matches!(w.trim(), "-" | "+") => Taken::Nothing,
            _ => Taken::Place,
        },
        AddLink | AddLoadFields | AreFieldsLoaded | Ascending | CalcFields | CalcSums | ChangeCompany | Clear
        | ClearMarks | Consistent | Copy | CopyFilter | CopyFilters | CopyLinks | Count | CountApprox
        | CurrentCompany | CurrentKey | DeleteAll | DeleteLink | DeleteLinks | FieldActive | FieldCaption
        | FieldError | FieldName | FieldNo | FilterGroup | FindFirst | FindLast | FindSet | Get | GetAscending
        | GetBySystemId | GetFilter | GetFilters | GetPosition | GetRangeMax | GetRangeMin | GetView | HasFilter
        | HasLinks | Init | IsEmpty | IsTemporary | LoadFields | LockTable | Mark | MarkedOnly | ModifyAll
        | ReadConsistency | ReadIsolation | ReadPermission | RecordId | RecordLevelLocking | Relation | Reset
        | SecurityFiltering | SetAscending | SetAutoCalcFields | SetBaseLoadFields | SetCurrentKey | SetFilter
        | SetLoadFields | SetPosition | SetRange | SetRecFilter | SetView | TableCaption | TableName | TestField
        | TransferFields | Truncate | WritePermission => Taken::Nothing,
    }
}

/// A use that loads missing fields with or without the assumption, but not with both or not the same fields.
struct OtherLoad {
    t: std::sync::Arc<TableDef>,
    with: bool,
    without: bool,
    state: LoadedWithout,
    held: Buffer,
    fetched: Rc<Vec<Value>>,
    fields: Vec<Value>,
    /// The row now, `None` where it is gone.
    stored: Option<Vec<Value>>,
}

impl Session {
    /// Record method `method` with `args` runs on `rec`: the values it takes out of the buffer ([`Taken`]).
    pub(crate) fn note_row_use(&self, method: RecordOp, rec: &Rec, args: &[Value]) -> Result<(), Signal> {
        if rec.borrow().fields.otherwise().is_none() {
            return Ok(());
        }
        match taken(method, args) {
            Taken::Nothing => {}
            Taken::Place => self.note_key_taken(rec, true)?,
            Taken::Row => note_values_taken(&rec.borrow(), None),
        }
        Ok(())
    }

    /// The primary key of `rec` leaves the buffer, with `place` also the fields of its current key.
    pub(crate) fn note_key_taken(&self, rec: &Rec, place: bool) -> Result<(), Signal> {
        if rec.borrow().fields.otherwise().is_none() {
            return Ok(());
        }
        let t = self.table(rec)?;
        let r = rec.borrow();
        let mut at = t.keys[0].clone();
        if place {
            at.extend(r.adhoc.iter().flat_map(|(_, f)| f.iter().copied()));
            at.extend(t.keys.get(r.key).into_iter().flatten().copied());
        }
        note_values_taken(&r, Some(&at));
        Ok(())
    }

    /// A whole row was read into `rec`: every field is loaded. One that left its caller's request behind would have loaded
    /// the fields of that request; a temporary record loads every field whatever its request is.
    pub(crate) fn note_full_fetch_of(&mut self, rec: &Rec, t: &TableDef, row: &[Value], via_get: bool) {
        let mut r = rec.borrow_mut();
        let without = (r.load.list.left_request()).filter(|_| !r.temporary).map(|request| {
            let old = buffer_without(&r.load);
            let have = partial_buffer(t, &r, request, old.as_ref(), &row_id(t, row), via_get)
                .have
                .noted()
                .clone();
            LoadedWithout {
                have,
                assigned: Vec::new(),
            }
        });
        note_full_fetch(&mut r);
        set_without(&mut r.load, without, t.fields.len(), row);
    }

    /// The load of a read of field `read`, or of every missing field, where `rec` has other loaded fields without the
    /// assumption; `None` where nothing is loaded either way. It reads the row and marks no reader of it: BC reads none.
    fn other_load(&mut self, rec: &Rec, read: Option<usize>) -> Result<Option<OtherLoad>, Signal> {
        let (state, held, fetched, fields) = {
            let r = rec.borrow();
            match (&r.load.loaded_without, &r.load.buffer) {
                (Some(w), Some(b)) if !b.cleared && !b.init && !r.temporary => {
                    let Some(fetched) = b.fetched.0.clone() else {
                        return Ok(None);
                    };
                    ((**w).clone(), b.clone(), fetched, r.fields.to_vec())
                }
                _ => return Ok(None),
            }
        };
        let t = self.table(rec)?;
        let loads = |have: &FieldSet| match read {
            Some(p) => normal(&t, p) && !have.contains(p),
            None => (0..t.fields.len()).any(|p| normal(&t, p) && !have.contains(p)),
        };
        let (with, without) = (loads(held.have.noted()), loads(&state.have));
        if !with && !without {
            return Ok(None);
        }
        let pk = Self::sql_key(rec, &t, &fetched);
        let cx = self.cx.clone();
        let mut stored = (self.store_for(rec)?.get(&cx, &t, &pk)).map_err(|e| Signal::unsupported(format!("{e}")))?;
        if let Some(row) = &mut stored {
            crate::sqltime::read_back(row);
        }
        Ok(Some(OtherLoad {
            t,
            with,
            without,
            state,
            held,
            fetched,
            fields,
            stored,
        }))
    }

    /// `rec` is about to load its missing fields (`load_missing_fields`), for a read of field `read` or all of them.
    pub(crate) fn note_load_without(&mut self, rec: &Rec, read: Option<usize>) -> Result<(), Signal> {
        let Some(l) = self.other_load(rec, read)? else {
            return Ok(());
        };
        let one_loads = l.with != l.without;
        let differs = match &l.stored {
            None => one_loads,
            Some(row) => {
                // A field only one of the two loads: the row's value now against the one the record holds.
                let loaded = (0..l.t.fields.len()).any(|p| {
                    let (a, b) = (l.held.have.noted().contains(p), l.state.have.contains(p));
                    let assigned = if a { &l.state.assigned } else { &l.held.assigned };
                    normal(&l.t, p)
                        && a != b
                        && !(one_loads && l.with != b)
                        && !in_hand(&FieldSet::Of(Vec::new()), assigned, Some(&l.fetched), p, &l.fields[p])
                        && !row[p].identical(&l.fields[p])
                });
                let have = if l.with { l.held.have.noted() } else { &l.state.have };
                loaded
                    || match read {
                        Some(p) if one_loads => (self)
                            .jit_inconsistent_read(&l.t, (&l.fields, &l.fetched, have), row, p)?
                            .is_some(),
                        _ => false,
                    }
            }
        };
        if differs {
            assume(Assumption::ByValueRecordCopy);
        }
        if l.without {
            let mut r = rec.borrow_mut();
            let all = LoadedWithout {
                have: FieldSet::All,
                assigned: Vec::new(),
            };
            r.load.set_loaded_without(Some(all), l.t.fields.len());
            if let Some(p) = read.filter(|_| r.load.list.left_request().is_some()) {
                r.load.list.add([p]);
            }
        }
        Ok(())
    }

    /// `rec` is about to load the fields `wanted` by a `LoadFields` call. A field the held buffer lacks takes the row's value
    /// now, which the assumption changes where the two differ. One that only the other buffer lacks counts as loaded there
    /// too when the row still holds the value; otherwise a later read of it records the assumption (`note_load_without`).
    pub(crate) fn note_load_fields(&mut self, rec: &Rec, wanted: &[usize]) -> Result<(), Signal> {
        let Some(l) = self.other_load(rec, None)? else {
            return Ok(());
        };
        let Some(row) = &l.stored else { return Ok(()) };
        let same = |p: usize| row[p].identical(&l.fields[p]);
        let mut state = l.state.clone();
        for &p in wanted {
            match (l.held.have.noted().contains(p), l.state.have.contains(p)) {
                (false, true) if !same(p) => assume(Assumption::ByValueRecordCopy),
                (true, false) if same(p) => state.have.add(p),
                _ => {}
            }
        }
        (rec.borrow_mut().load).set_loaded_without(Some(state), l.t.fields.len());
        Ok(())
    }

    /// A Validate of field `read`, or a Rename, of `rec`: it raises where the row of a record with missing fields is gone
    /// (`validate_jit_gone`, `rename_jit_gone`).
    pub(crate) fn note_gone_without(&mut self, rec: &Rec, read: Option<usize>) -> Result<(), Signal> {
        if let Some(l) = self.other_load(rec, read)?
            && l.stored.is_none()
            && l.with != l.without
            && row_id(&l.t, &l.fields) == row_id(&l.t, &l.fetched)
        {
            assume(Assumption::ByValueRecordCopy);
        }
        Ok(())
    }
}

/// A stored field AL code declares, no Blob or Media: a read of it loads the missing fields.
fn normal(t: &TableDef, p: usize) -> bool {
    let f = &t.fields[p];
    f.stored && f.id < FIRST_SYSTEM_FIELD && !blob_or_media(t, p)
}
