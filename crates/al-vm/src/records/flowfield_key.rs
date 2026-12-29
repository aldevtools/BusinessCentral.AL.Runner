//! The rows of a record whose key starts with a FlowField whose value depends on the row ([`super::FLOWFIELD_KEY`]): ordered
//! by the FlowField's value, then by the rest of the key and the primary key, ascending. `SetAscending(FlowField, false)`
//! reverses the FlowField only (ties stay in primary key order), `Ascending(false)`, FindLast and `Next(-1)` walk the exact
//! reverse, and the row read carries the FlowField's value without CalcFields. Pinned by record/keys-sorting/
//! corpus:"LT Y43 SA FlowField Tests" (a sum with two `field()` conditions: Count, FindFirst, FindSet, FindLast and `Next(-1)`,
//! SetAscending, Ascending, GetAscending; corpus PR 966) and corpus:"LT P166 Key Flow Order"/TryLoop, corpus:"LT P166 Key Flow Order"/SetCurrentKey_FlowField_FindSetOrder, corpus:"LT P166 Key Flow Order"/SetCurrentKey_FlowField_Descending, corpus:"LT P166 Key Flow Order"/SetCurrentKey_FlowFieldThenPrimaryKey_FindSetOrder, corpus:"LT P166 Key Flow Order"/SetCurrentKey_PrimaryKeyOrderForComparison (a count with one
//! condition, `Ascending(false)`, `SetCurrentKey(Cnt, Id)`). An exist is pinned by corpus:"LT PW FlowField Key Rule"/FlowFieldKey_Statement_PerShape; a Decimal average, min
//! and max and a lookup of a Text or Decimal field by corpus:"FFM Ops Tests"/FlowFieldSort_SetCurrentKeyFlowField_RowOrder, corpus:"FFM Ops Tests"/FlowFieldSort_FlowFieldFirstThenStoredField_RowOrder. Lookup FlowFields of a measured type are also
//! served in any place of the key, and more than one, beside stored fields (assumption `flowfield-lookup-key-order`).
//! Other FlowField kinds after another key field or beside a second FlowField are refused, and so is a range filter on a
//! Code lookup under a key served by that assumption (issue 12244). So is a lookup of a Code field stored as a number
//! (issue 12277). `ReadIsolation`, `LockTable`, `Get` and `Find` run under every such key (assumption
//! `flowfield-lookup-key-isolation`).
//!
//! the rows of a record keyed on a row-dependent FlowField, sorted by its value. Entry
//! points: `runs`, `scan_flowfield_key`, `measured_lookup_key`, `write_on_lookup_key`.

use super::*;
use crate::flowfields::{Asked, CalcFrame};
use crate::hostvalues::SYSTEM_ID;
use crate::permissions::{Access, Verdict};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::key_walk::FindOnly;
use al_data::CodeStorage;

/// The methods that run on a record marked with `why` ([`super::MEDIA_KEY`] or [`super::FLOWFIELD_KEY`]) besides the ones
/// that give it a key of its own again: those that do not depend on the key or the order of the rows, and on a FlowField
/// key the finds (`Find` with `-` or `+` only), the walk and the sort order (checked when the rows are read, [`Session::scan_flowfield_key`]).
pub(super) fn runs(method: RecordOp, why: &str, args: &[Value]) -> bool {
    let independent = matches!(
        method,
        RecordOp::CurrentKey
            | RecordOp::FieldNo
            | RecordOp::IsTemporary
            | RecordOp::TableName
            | RecordOp::TableCaption
            | RecordOp::Count
            | RecordOp::IsEmpty
            | RecordOp::SetRange
            | RecordOp::SetFilter
            | RecordOp::GetFilter
            | RecordOp::GetFilters
            | RecordOp::HasFilter
            | RecordOp::Init
    );
    independent
        || (why == FLOWFIELD_KEY
            && matches!(
                method,
                RecordOp::FindFirst
                    | RecordOp::FindLast
                    | RecordOp::FindSet
                    | RecordOp::Next
                    | RecordOp::Ascending
                    | RecordOp::SetAscending
                    | RecordOp::GetAscending
                    | RecordOp::GetView
                    | RecordOp::CalcFields
            )
            || why == FLOWFIELD_KEY
                && method == RecordOp::Find
                && matches!(args.first(), Some(Value::Text(w)) if w.as_str() == "-" || w.as_str() == "+"))
}

impl Session {
    /// `SetAutoCalcFields` on a record whose key holds a Lookup FlowField: the rows keep the order and the auto-calculated
    /// fields carry their values (corpus:"REC LkKey Tests"/SetCurrentKey_BooleanLookupFirst_FilterOnTheFlowField, a Boolean
    /// lookup first; other places and types, assumption `flowfield-lookup-key-order`). Under a key that starts with another
    /// FlowField kind (sum, count, ...) it is not pinned and refuses.
    fn auto_calc_on_lookup_key(&self, method: RecordOp, rec: &Rec) -> bool {
        if method != RecordOp::SetAutoCalcFields {
            return false;
        }
        let Ok(t) = self.table(rec) else {
            return false;
        };
        let calc = self.calc_of(&t);
        let first_lookup = rec
            .borrow()
            .adhoc
            .as_ref()
            .and_then(|(_, wanted)| wanted.first())
            .and_then(|&p| calc(p))
            .is_some_and(|c| c.method == al_ir::CalcMethod::Lookup);
        if first_lookup {
            return true;
        }
        let measured = self.measured_lookup_key(rec, &t);
        if measured {
            assume(Assumption::FlowfieldLookupKeyOrder);
        }
        measured
    }

    /// A [`Session::measured_lookup_key`] whose lookups are all Code.
    fn code_lookup_key(&self, rec: &Rec, t: &TableDef) -> bool {
        let calc = self.calc_of(t);
        self.measured_lookup_key(rec, t)
            && t.keys[rec.borrow().key]
                .iter()
                .all(|&p| calc(p).is_none() || matches!(t.fields[p].ty, RtType::Code(_)))
    }

    /// `ReadIsolation`, read or set, and `LockTable()` change no row, order or value read on a record sorted by a
    /// [`Session::measured_lookup_key`]; only what `ReadIsolation` reads back changes (assumption
    /// `flowfield-lookup-key-isolation`, corpus-pr3013:"RIF Call Order Tests"; each type in
    /// corpus-pr3013:"RIF Read Tests"). Not measured in a page background task; after a read see
    /// [`Session::lock_call_measured`].
    fn isolation_on_lookup_key(&self, method: RecordOp, rec: &Rec, args: &[Value]) -> Result<bool, Signal> {
        let measured_form = match method {
            RecordOp::ReadIsolation => true,
            RecordOp::LockTable => args.is_empty(),
            _ => false,
        };
        if !measured_form {
            return Ok(false);
        }
        let t = self.table(rec)?;
        let measured = self.pages.bg_worker.is_none()
            && self.measured_lookup_key(rec, &t)
            && self.lock_call_measured(method, rec, &t, args);
        if measured {
            assume(Assumption::FlowfieldLookupKeyIsolation);
        }
        Ok(measured)
    }

    /// The assumption under which `Get`, and `Find` without an argument or with `=`, `=>`, `=<`, `>` or `<`, run on a
    /// [`Session::measured_lookup_key`]: the looked up values decide the place of a row and nothing else does, neither
    /// their type nor their number (corpus-pr3013:"RIF Read Tests"/NoIsolation_NextFromRow), and `Find` starts at the
    /// values in the buffer (corpus-pr3013:"RIF Matrix Tests"). Under Code lookups all but
    /// `=<` are measured by corpus-pr2988:"REC CKF Tests"/SetCurrentKey_CodeLookup_RecordMethods_RowReads, in a page
    /// background task too. `None` for any other method, form or key.
    fn row_read_on_lookup_key(&self, method: RecordOp, rec: &Rec, t: &TableDef, args: &[Value]) -> Option<Assumption> {
        let up_to = matches!(args, [Value::Text(w)] if w.as_str() == "=<");
        let measured_form = match (method, args) {
            (RecordOp::Get, _) | (RecordOp::Find, []) => true,
            (RecordOp::Find, [Value::Text(w)]) => up_to || matches!(w.as_str(), "=" | "=>" | ">" | "<"),
            _ => false,
        };
        if !measured_form || !self.measured_lookup_key(rec, t) {
            return None;
        }
        let code_form = self.code_lookup_key(rec, t) && !(method == RecordOp::Find && up_to);
        // `Find` starts from the buffer; only a Code lookup key has cells for a start after `SetPosition`.
        let placed = method == RecordOp::Get
            // What [`FindOnly`] leaves, and a start on a moved or positioned row, were measured only for the Code form.
            || (code_form
                || rec.borrow().key_walk.find_only.is_none()
                    && matches!(self.place_in_buffer(rec, t), Place::Read | Place::NeverRead))
                && self.find_from_measured_place(rec, t, args);
        match code_form {
            true => placed.then_some(Assumption::FlowfieldLookupKeyOrder),
            false => (placed && self.pages.bg_worker.is_none()).then_some(Assumption::FlowfieldLookupKeyIsolation),
        }
    }

    /// [`Asked::KeyWalk`] when `field` is a lookup of the measured lookup key of `rec` and an AL call walks the rows
    /// ([`Session::al_walks`]): BC orders, filters and fills such rows also when the lookup source may not be read
    /// (assumption `flowfield-lookup-key-order`).
    pub(crate) fn lookup_walk_asked(&self, rec: &Rec, t: &TableDef, field: usize) -> Option<Asked> {
        let measured = self.al_walks(rec.borrow().table as usize)
            && self.measured_lookup_key(rec, t)
            && t.keys[rec.borrow().key].contains(&field)
            && self.calc_of(t)(field).is_some();
        measured.then_some(Asked::KeyWalk)
    }

    /// As [`Session::lookup_walk_asked`] for a filter on the lookup `field`, of the key or not: BC checks it on every row
    /// of a find or `Next` under a measured lookup key without the read permission of the source (`Count` and `IsEmpty`
    /// too, not built).
    pub(crate) fn lookup_filter_asked(&self, rec: &Rec, field: usize) -> Result<Option<Asked>, Signal> {
        if rec.borrow().adhoc.is_none() || !self.al_walks(rec.borrow().table as usize) {
            return Ok(None);
        }
        let t = self.table(rec)?;
        let lookup = self.calc_of(&t)(field).is_some_and(|c| c.method == al_ir::CalcMethod::Lookup);
        Ok((lookup && self.measured_lookup_key(rec, &t)).then_some(Asked::KeyWalk))
    }

    /// `row` with every FlowField of the current key calculated, for `asked`, or as the walk asks when it is `None`: the
    /// one place that fills them.
    fn fill_key(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        mut row: Vec<Value>,
        asked: Option<Asked>,
    ) -> Result<Vec<Value>, Signal> {
        let calc = self.calc_of(t);
        let fields: Vec<usize> = t.keys[rec.borrow().key]
            .iter()
            .copied()
            .filter(|&p| calc(p).is_some())
            .collect();
        drop(calc);
        let table = rec.borrow().table as usize;
        let probe = {
            let mut p = rec.borrow().clone();
            p.fields = row.clone().into();
            p.temporary = false;
            p.auto_calc.clear();
            Rc::new(RefCell::new(p))
        };
        for p in fields {
            self.check_calc_field(table, p)?;
            let asked = match asked {
                Some(asked) => asked,
                None => self.lookup_walk_asked(rec, t, p).unwrap_or(Asked::Other),
            };
            row[p] = self.calc_value_in(&probe, p, &mut Vec::new(), asked)?;
        }
        Ok(row)
    }

    /// `row`, the row with the primary key of the buffer, when it still stands at `pos`, the position of the buffer in the
    /// current key: the `=` of `Find('=>')` and its siblings. Under a measured lookup key the looked up values of now are
    /// compared, and the row carries them; a lookup source that may not be read raises with the row loaded, as
    /// `GetBySystemId` does (assumption `flowfield-lookup-key-order`). Any other key compares the row as stored.
    pub(super) fn row_at_position(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        row: Vec<Value>,
        pos: &[Value],
    ) -> Result<Option<Vec<Value>>, Signal> {
        let key = rec.borrow().key;
        if key == 0 {
            return Ok(Some(row));
        }
        let as_stored = Self::same_key_values(t, key, &row, pos);
        if !self.measured_lookup_key(rec, t) {
            return Ok(as_stored.then_some(row));
        }
        let filled = self.fill_key(rec, t, row.clone(), None)?;
        let same = Self::same_key_values(t, key, &filled, pos);
        if same != as_stored {
            assume(Assumption::FlowfieldLookupKeyOrder);
        }
        if !same {
            return Ok(None);
        }
        if let Err(denied) = self.fill_key(rec, t, row.clone(), Some(Asked::Other)) {
            self.load(rec, row)?;
            self.stamp_lookup_walk(rec, t, false);
            return Err(denied);
        }
        self.lookup_served = Some(Rc::as_ptr(rec));
        Ok(Some(filled))
    }

    /// `row`, the row that `Find()` or `Find('=')` read by the primary key of the buffer: under a measured lookup key it has
    /// to stand at the position of the buffer too ([`Session::row_at_position`]). Any other key finds the row by its primary
    /// key. [`Session::unmeasured_equal_answer`] refuses what is not measured of it.
    pub(super) fn row_of_find_equal(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        row: Vec<Value>,
    ) -> Result<Option<Vec<Value>>, Signal> {
        if !self.measured_lookup_key(rec, t) {
            return Ok(Some(row));
        }
        let pos = position(t, rec.borrow().key, &rec.borrow().fields);
        self.row_at_position(rec, t, row, &pos)
    }

    /// The answer of `method`, a `Find()` or `Find('=')`, that is refused because no cell has it.
    ///
    /// True from a buffer whose lookups of the key are all blank and were not filled by a measured read under that key:
    /// BC finds nothing there, after a find of one primary key through a RecordRef
    /// (corpus-pr3024:"REC KLC Tests"/Equal_Ref_View_Blank) and from a Record or a RecordRef whose primary key was
    /// assigned in code, though the row's looked up value is blank too (corpus-pr3013:"RIF Matrix Tests"/Blank_CodeKey and
    /// its Integer, Text and Boolean siblings; assumption `flowfield-lookup-key-order`). After a measured read BC finds
    /// the row, through a RecordRef too (corpus-pr3013:"RIF Matrix Tests"). False after a `SetPosition`
    /// ([`Place::Positioned`]).
    pub(super) fn unmeasured_equal_answer(
        &self,
        method: RecordOp,
        rec: &Rec,
        args: &[Value],
    ) -> Result<Option<bool>, Signal> {
        let equal = matches!(args, []) || matches!(args, [Value::Text(w)] if w.as_str() == "=");
        if method != RecordOp::Find || !equal {
            return Ok(None);
        }
        let t = self.table(rec)?;
        if !self.measured_lookup_key(rec, &t) {
            return Ok(None);
        }
        let by_ref = empty_find_origin::FindVia::of(self, rec) == empty_find_origin::FindVia::RecordRef;
        Ok(match self.place_in_buffer(rec, &t) {
            Place::Read => None,
            Place::ReadThenChanged if !by_ref => None,
            Place::Positioned => Some(false),
            _ => self.lookups_blank(rec, &t).then_some(true),
        })
    }

    /// Whether every lookup of the key of `rec` is blank in its buffer.
    fn lookups_blank(&self, rec: &Rec, t: &TableDef) -> bool {
        let r = rec.borrow();
        let calc = self.calc_of(t);
        let mut lookups = t.keys[r.key].iter().filter(|&&p| calc(p).is_some());
        lookups.all(|&p| crate::recmeta::is_blank(&r.fields[p]).unwrap_or(true))
    }

    /// Where the values of the lookup key in the buffer of `rec`, which `Find` starts from, came from: the one place that
    /// says which states are measured.
    pub(super) fn place_in_buffer(&self, rec: &Rec, t: &TableDef) -> Place {
        let r = rec.borrow();
        let walk = &r.key_walk;
        // The position, and what the lookups read it with.
        let mut deciding = Session::position_fields(t, r.key);
        deciding.extend(self.walk_condition_fields(rec, t));
        // A lookup of the record's own table: a write of the table is a write of the lookup source.
        let reads_itself = self.walk_formula_tables(rec, t).contains(&t.object);
        let stands = |s: Option<&al_builtins::key_walk::Stamp>| {
            walk.stand.read == r.fields.read_id()
                && s.is_some_and(|s| {
                    let own_written = || self.written_after(s, |o| o == t.object);
                    s.sorts_as(&r) && s.rollbacks == self.rollbacks && !(reads_itself && own_written())
                })
                && (deciding.iter()).all(|&p| walk.row.get(p).is_some_and(|v| v.identical(&r.fields[p])))
        };
        if stands(walk.stand.stamp.as_deref()) {
            return match walk.stand.own_moved || self.source_written_since_read(t, &walk.stand) {
                true => Place::ReadThenChanged,
                false => Place::Read,
            };
        }
        let blank = self.lookups_blank(rec, t);
        if let Some((stamp, since)) = &walk.find_only
            && stands(Some(stamp))
            && self.stamp_unwritten(rec, t, stamp)
        {
            match since {
                FindOnly::FoundNothing => return Place::Read,
                FindOnly::SetPosition if !blank => return Place::Positioned,
                FindOnly::SetPosition => {}
            }
        }
        // `position` alone does not say it: `SetRange` empties it. `row_id` stays until a `Clear`.
        let row_read = r.position.is_some() || r.row_origin.is_some() || r.row_id.is_some();
        match blank && !row_read && !r.fields_from_other {
            true => Place::NeverRead,
            false => Place::Unmeasured,
        }
    }

    /// Whether a `Find` with `args` under a lookup key starts from a measured place.
    fn find_from_measured_place(&self, rec: &Rec, t: &TableDef, args: &[Value]) -> bool {
        match self.place_in_buffer(rec, t) {
            // `>`, `<` and `=<` after a write of the table do not run, the variable's own included: corpus PR 3024,
            // "REC KPK Find Tests", has `>` and `<` after no write, and `=<` only after a `Modify` of a key field,
            // which the write counts do not tell from an insert or a delete.
            Place::Read => {
                !matches!(args, [Value::Text(w)] if matches!(w.as_str(), ">" | "<" | "=<"))
                    || !self.table_written_since_read(t, &rec.borrow().key_walk.stand)
            }
            Place::NeverRead => true,
            Place::ReadThenChanged => {
                args.is_empty() || matches!(args, [Value::Text(w)] if matches!(w.as_str(), "=" | "=>"))
            }
            Place::Positioned => {
                matches!(args, [Value::Text(w)] if w.as_str() == "=")
                    && empty_find_origin::FindVia::of(self, rec) == empty_find_origin::FindVia::Record
            }
            Place::Unmeasured => false,
        }
    }

    /// What the filters of `rec` leave of its primary keys: [`OneKey::One`] for one value (`3`, `3|3` and `3&3`, not
    /// `3..3`) of every primary key field, or of the SystemId.
    fn one_primary_key(rec: &Rec, t: &TableDef) -> OneKey {
        let r = rec.borrow();
        let system_id = t.fields.iter().rposition(|f| f.id == SYSTEM_ID);
        let or_group = |f: &FieldFilter| f.group == -1 && (t.keys[0].contains(&f.field) || Some(f.field) == system_id);
        if r.filters.iter().any(or_group) {
            return OneKey::Unmeasured;
        }
        let one = |p: usize| r.filters.iter().any(|f| f.field == p && one_value(&f.expr).is_some());
        match t.keys[0].iter().all(|&p| one(p)) || system_id.is_some_and(one) {
            true => OneKey::One,
            false => OneKey::Open,
        }
    }

    /// Whether the denied read of source table `source` (object id; `table` its index) for the FlowFields on `stack` goes
    /// on: one lookup asked as [`Asked::KeyWalk`], an app table, and the license caps do not stop the read.
    pub(crate) fn lookup_walk_reads(&mut self, access: Access, table: usize, stack: &[CalcFrame]) -> bool {
        access.id < 2_000_000_000
            && matches!(stack, [f] if f.asked == Asked::KeyWalk)
            && (!self.engine.license_caps()
                || matches!(self.license_verdict(access, Some(table), true), Verdict::Allow))
    }

    /// A row that a read by itself loads under a lookup key carries the lookup's value, as the rows of the key's walk do,
    /// and `Next` goes on from it. `Get` runs by [`Session::row_read_on_lookup_key`]. `GetBySystemId` of a Record or a
    /// RecordRef runs under every [`Session::measured_lookup_key`] (assumption `flowfield-lookup-key-order`). With a
    /// lookup source that may not be read, the row stays loaded and the lookup's read error is raised, as measured.
    pub(crate) fn read_lookup_key_values(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        args: &[Value],
        answer: &Result<Value, Signal>,
    ) -> Result<(), Signal> {
        // `Count` and `IsEmpty` with a filter on a FlowField, where the lookup source may not be read. BC counts under a
        // Code lookup key (corpus-pr3024:"REC KLC Tests"/Denied_OtherFilter), not built. Under every key but one
        // [`Session::pinned_first_flowfield`] takes the runner refused these, and no cell measures the other keys.
        if matches!(method, RecordOp::Count | RecordOp::IsEmpty)
            && matches!(answer, Err(Signal::Error(e)) if e.code == "DB:ClientReadDenied")
            && rec.borrow().unpinned_buffer == Some(FLOWFIELD_KEY)
        {
            let t = self.table(rec)?;
            let calc = self.calc_of(&t);
            let key = rec.borrow().key;
            let ran_before = t.keys.get(key).is_some_and(|f| self.pinned_first_flowfield(rec, &t, f));
            if !ran_before && rec.borrow().filters.iter().any(|f| calc(f.field).is_some()) {
                return unsupported(format!("Record.{}(): {FLOWFIELD_KEY}", method.name()));
            }
        }
        // `Find` walks (`Session::scan_flowfield_key`) or fills the row itself (`row_at_position`).
        let read = matches!(method, RecordOp::Get | RecordOp::GetBySystemId);
        if !read || rec.borrow().unpinned_buffer != Some(FLOWFIELD_KEY) || !matches!(answer, Ok(Value::Boolean(true))) {
            return Ok(());
        }
        let t = self.table(rec)?;
        let measured = match method {
            RecordOp::GetBySystemId => self
                .measured_lookup_key(rec, &t)
                .then_some(Assumption::FlowfieldLookupKeyOrder),
            _ => self.row_read_on_lookup_key(method, rec, &t, args),
        };
        let Some(assumption) = measured else {
            return Ok(());
        };
        assume(assumption);
        let row = rec.borrow().fields.to_vec();
        // A denied source leaves the row loaded, and `Next` goes on from it
        // (corpus-pr3024:"REC GBM Walk Tests"/SourceNotReadable_GetAndFindEquals_RaiseAndNextGoesOn).
        let row = self
            .fill_key(rec, &t, row, Some(Asked::Other))
            .inspect_err(|_| self.stamp_lookup_walk(rec, &t, false))?;
        let key = rec.borrow().key;
        let mut r = rec.borrow_mut();
        for &p in &t.keys[key] {
            r.fields[p] = row[p].clone();
        }
        drop(r);
        self.stamp_row_read(method, rec, &t);
        Ok(())
    }

    /// The CalcFormula of the field at a position of `t`, `None` for a stored field.
    pub(super) fn calc_of<'a>(&'a self, t: &TableDef) -> impl Fn(usize) -> Option<&'a al_ir::CalcFormula> + use<'a> {
        let schema = self.engine.program.objects[t.object as usize].table.as_ref();
        move |p| schema.and_then(|s| s.fields.get(p)).and_then(|f| f.calc.as_ref())
    }

    /// The field that `c` reads.
    fn source_field(&self, c: &al_ir::CalcFormula) -> Option<&al_data::FieldDef> {
        c.field
            .and_then(|at| self.engine.tables[c.table].as_ref().map(|s| &s.fields[at]))
    }

    /// Whether `rec` is served under assumption `flowfield-lookup-key-order`: its key is a
    /// [`Session::lookup_key_of_measured_types`], it is not the `Rec` of a page, and the filters are known to leave more
    /// than one primary key. Everything else runs or refuses as it did before that assumption.
    ///
    /// A page reads its rows through its `Rec`, and the order it shows them in under such a key is not pinned (the same
    /// reason a page is not opened on such a record, `pages/open/record_refusals.rs`).
    pub(super) fn measured_lookup_key(&self, rec: &Rec, t: &TableDef) -> bool {
        self.lookup_key_of_measured_types(rec, t)
            && self.every_page_holding_rec(rec, |_| false)
            && matches!(Self::one_primary_key(rec, t), OneKey::Open)
    }

    /// Whether the key of `rec` holds Lookup FlowFields of a measured type, and otherwise stored fields only, on a record
    /// that is not temporary: the keys whose rows `order_lookup_key` measures. No lookup of a Code field stored as a
    /// number (`SQLDataType`) is measured (issue 12277).
    fn lookup_key_of_measured_types(&self, rec: &Rec, t: &TableDef) -> bool {
        let r = rec.borrow();
        if r.temporary {
            return false;
        }
        let Some(fields) = t.keys.get(r.key) else {
            return false;
        };
        let calc = self.calc_of(t);
        fields.iter().any(|&p| calc(p).is_some())
            && fields.iter().all(|&p| match calc(p) {
                None => t.fields[p].stored,
                Some(c) => {
                    c.method == al_ir::CalcMethod::Lookup
                        && self
                            .source_field(c)
                            .is_some_and(|f| f.stored && f.code_storage == CodeStorage::Text)
                        && t.fields[p].code_storage == CodeStorage::Text
                        && matches!(
                            t.fields[p].ty,
                            RtType::Decimal
                                | RtType::Text(_)
                                | RtType::Code(_)
                                | RtType::Boolean
                                | RtType::Integer
                                | RtType::Date
                                | RtType::DateTime
                        )
                }
            })
    }

    /// The order main served before `flowfield-lookup-key-order`: one FlowField, first in the key, then stored fields; a
    /// sum, count or exist, a Decimal average, min or max, or a lookup of a Decimal, Text, Boolean, Integer or Date field.
    fn pinned_first_flowfield(&self, rec: &Rec, t: &TableDef, fields: &[usize]) -> bool {
        let calc = self.calc_of(t);
        let first = fields[0];
        // An average, a min and a max of a Decimal field, and a lookup of a Text or a Decimal field (negated or not),
        // order by their value like a sum: corpus:"FFM Ops Tests"/FlowFieldSort_SetCurrentKeyFlowField_RowOrder, corpus:"FFM Ops Tests"/FlowFieldSort_FlowFieldFirstThenStoredField_RowOrder (SetCurrentKey(FlowField)) and
        // corpus:"FFM Ops Tests"/FlowFieldSort_FlowFieldFirstThenStoredField_RowOrder (FlowField, then a stored field, with a filter on it, ascending and descending); al-runner issue
        // 7427. A lookup of a Boolean, an Integer or a Date field orders the same way, alone, before stored fields and
        // before the primary key field, with a filter on the stored fields and on the FlowField, a setup row missing
        // (the type's blank value) and after the looked-up rows changed (corpus:"REC LkKey Tests":
        // 205-213, corpus:"REC LkKey Tests"/SetCurrentKey_IntegerLookupFirst_RowOrder, corpus:"REC LkKey Tests"/SetCurrentKey_TextLookupFirst_RowOrder, corpus:"REC LkKey Tests"/SetCurrentKey_DateLookupFirst_RowOrder, corpus:"REC LkKey Tests"/KeyPrefixes_BooleanAndIntegerLookup_RowOrder, corpus:"REC LkKey Tests"/SetCurrentKey_BooleanLookupFirst_LoopRecordValues, corpus:"REC LkKey Tests"/SetCurrentKey_BooleanLookupFirst_FilterOnTheFlowField, corpus:"REC LkKey Tests"/SetCurrentKey_BooleanLookupFirst_AfterSetupChange).
        // Not these: a lookup of a FlowField is no key at all (SetCurrentKey answers false, record/keys-sorting/
        // corpus:"LT P166 Key Flow Order"/SetCurrentKey_ReturnValue_On_Unsortable_Fields_BQ, corpus:"LT P166 Key Flow Order"/BqTryTempStep `nestedFlowField`), and on a temporary record SetCurrentKey with a
        // lookup FlowField first does not take the key (`temporary_lookup_key`); both stay refused here.
        let plain_source =
            |c: &al_ir::CalcFormula| !rec.borrow().temporary && self.source_field(c).is_some_and(|f| f.stored);
        calc(first).is_some_and(|c| {
            use al_ir::CalcMethod as M;
            match c.method {
                M::Sum | M::Count | M::Exist => true,
                M::Average | M::Min | M::Max => plain_source(c) && t.fields[first].ty == RtType::Decimal,
                M::Lookup => {
                    plain_source(c)
                        && matches!(
                            t.fields[first].ty,
                            RtType::Decimal | RtType::Text(_) | RtType::Boolean | RtType::Integer | RtType::Date
                        )
                }
            }
        }) && fields[1..].iter().all(|&p| calc(p).is_none() && t.fields[p].stored)
    }

    /// The FlowFields a scan of `rec` calculates and orders by, empty when its key has none. Refused for a shape no test
    /// pins. A measured lookup key that the pinned corpus does not cover runs under `flowfield-lookup-key-order`.
    fn order_lookup_key(&self, rec: &Rec, t: &TableDef) -> Result<Vec<usize>, Signal> {
        let key = rec.borrow().key;
        let Some(fields) = t.keys.get(key) else {
            return Ok(Vec::new());
        };
        let calc = self.calc_of(t);
        let calcs: Vec<usize> = fields.iter().copied().filter(|&p| calc(p).is_some()).collect();
        if calcs.is_empty() || self.pinned_first_flowfield(rec, t, fields) {
            return Ok(calcs);
        }
        if self.measured_lookup_key(rec, t) {
            assume(Assumption::FlowfieldLookupKeyOrder);
            return Ok(calcs);
        }
        Err(self.refused_key_order(rec, t))
    }

    /// The refusal of a key of `rec` that holds a FlowField. The `Rec` of a page, where the assumption does not serve,
    /// keeps the text from before it.
    pub(super) fn refused_key_order(&self, rec: &Rec, t: &TableDef) -> Signal {
        let calc = self.calc_of(t);
        let fields = &t.keys[rec.borrow().key];
        let name = |p: &usize| t.fields[*p].name.as_str();
        let pinned = if self.every_page_holding_rec(rec, |_| false) {
            "only a sum, count, exist, Decimal average, min or max first, then stored fields, or a lookup of a Text, Code, Decimal, Boolean, Integer, Date or DateTime field with stored fields, the looked up field stored as text (issue 12277), is pinned"
        } else {
            "only a sum, count, exist, Decimal average, min or max, or a lookup of a Text, Decimal, Boolean, Integer or Date field first, then stored fields, is pinned"
        };
        Signal::Unsupported(
            format!(
                "the order of the rows by the FlowField {} of key {}: {pinned}",
                fields.iter().find(|&&p| calc(p).is_some()).map_or("", name),
                fields.iter().map(name).collect::<Vec<_>>().join(",")
            )
            .into(),
        )
    }

    /// Whether the key of `rec` ran before assumption `flowfield-lookup-key-order`.
    pub(super) fn key_ran_before_assumption(&self, rec: &Rec, t: &TableDef) -> bool {
        (t.keys.get(rec.borrow().key)).is_some_and(|fields| self.pinned_first_flowfield(rec, t, fields))
    }

    /// The formulas of the FlowFields in the key of `rec` and under a filter: they decide its rows and their order.
    fn walk_formulas<'a>(&'a self, rec: &Rec, t: &TableDef) -> Vec<&'a al_ir::CalcFormula> {
        let calc = self.calc_of(t);
        let r = rec.borrow();
        let key = t.keys.get(r.key).into_iter().flatten().copied();
        key.chain(r.filters.iter().map(|f| f.field)).filter_map(calc).collect()
    }

    /// The tables that the FlowFields of [`Session::walk_formulas`] read.
    pub(super) fn walk_formula_tables(&self, rec: &Rec, t: &TableDef) -> Vec<u32> {
        self.walk_formulas(rec, t).iter().map(|c| c.table as u32).collect()
    }

    /// The fields of `rec` that the conditions of the FlowFields of [`Session::walk_formulas`] read.
    pub(super) fn walk_condition_fields(&self, rec: &Rec, t: &TableDef) -> Vec<usize> {
        use al_ir::CalcValue as V;
        let formulas = self.walk_formulas(rec, t);
        let conds = formulas.iter().flat_map(|c| &c.conds);
        conds
            .filter_map(|c| match c.value {
                V::Field(p) | V::UpperLimit(p) | V::FieldFilter(p) => Some(p),
                V::Const(_) | V::Filter(_) => None,
            })
            .collect()
    }

    /// The mark a `Copy` or a `RecordRef.GetTable` of `src` carries over when its key is a measured lookup key
    /// (assumption `flowfield-lookup-key-order`), `None` for any other record.
    pub(crate) fn lookup_key_copy_mark(&self, src: &Rec) -> Result<Option<&'static str>, Signal> {
        if src.borrow().unpinned_buffer != Some(FLOWFIELD_KEY) {
            return Ok(None);
        }
        let t = self.table(src)?;
        if !self.measured_lookup_key(src, &t) {
            return Ok(None);
        }
        assume(Assumption::FlowfieldLookupKeyOrder);
        Ok(Some(FLOWFIELD_KEY))
    }

    /// `RecordRef.SetTable` replaced the key of `d` with the one of `s`, the state of `src`: the mark of the old key goes
    /// with it. A lookup key that GetTable brought into the ref brings its mark into a record that is not temporary (corpus
    /// PR 2964, "REC KLW Transfer Tests"); one that the ref set itself brings none.
    pub(crate) fn set_table_key_mark(
        &self,
        src: &Rec,
        s: &al_builtins::value::RecordState,
        d: &mut al_builtins::value::RecordState,
    ) -> Result<(), Signal> {
        if d.unpinned_buffer == Some(FLOWFIELD_KEY) {
            d.unpinned_buffer = None;
        }
        d.key_walk = s.key_walk.turned();
        // Whatever the filters are: without the mark, every method would run on the key.
        if s.get_table_lookup_key
            && !d.temporary
            && s.unpinned_buffer == Some(FLOWFIELD_KEY)
            && self.lookup_key_of_measured_types(src, &*self.table(src)?)
        {
            assume(Assumption::FlowfieldLookupKeyOrder);
            d.unpinned_buffer = d.unpinned_buffer.or(Some(FLOWFIELD_KEY));
        }
        Ok(())
    }

    /// Whether `method` runs on a record marked with `why` besides [`runs`], because its key is a lookup key: the
    /// `Delete` that a trigger calls while its `Validate` or `Modify` runs, `SetAutoCalcFields`, under Code lookups
    /// the methods of [`Session::runs_on_code_lookup_key`] (assumption `flowfield-lookup-key-order`), and those of
    /// [`Session::isolation_on_lookup_key`] and [`Session::row_read_on_lookup_key`].
    pub(super) fn runs_on_lookup_key(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        why: &str,
        args: &[Value],
    ) -> Result<bool, Signal> {
        if why != FLOWFIELD_KEY {
            return Ok(false);
        }
        let in_write = method == RecordOp::Delete && self.lookup_write.as_ref().is_some_and(|w| Rc::ptr_eq(w, rec));
        if in_write
            || self.auto_calc_on_lookup_key(method, rec)
            || self.runs_on_code_lookup_key(method, rec, args)?
            || self.isolation_on_lookup_key(method, rec, args)?
        {
            return Ok(true);
        }
        let t = self.table(rec)?;
        let Some(assumption) = self.row_read_on_lookup_key(method, rec, &t, args) else {
            return Ok(false);
        };
        // `Find` selects rows by the filters, where the key's own walk refuses the same range.
        if method == RecordOp::Find {
            self.refuse_range_beyond_ascii(rec, &t)?;
        }
        assume(assumption);
        Ok(true)
    }

    /// The methods that run on a record whose lookup key holds Code lookups and stored fields, each in the form measured
    /// with a filter on the lookup: they read the variable, or read or write rows, and the key stays
    /// (corpus-pr2988:"REC CKF Tests"/SetCurrentKey_CodeLookup_RecordMethods_Writes and its five siblings).
    fn runs_on_code_lookup_key(&mut self, method: RecordOp, rec: &Rec, args: &[Value]) -> Result<bool, Signal> {
        // A read by the SystemId is measured under every lookup key (`read_lookup_key_values`), not only a Code one.
        if method == RecordOp::GetBySystemId {
            let t = self.table(rec)?;
            let measured = self.measured_lookup_key(rec, &t);
            if measured {
                assume(Assumption::FlowfieldLookupKeyOrder);
            }
            return Ok(measured);
        }
        let measured = match method {
            RecordOp::FieldCaption
            | RecordOp::FieldName
            | RecordOp::TestField
            | RecordOp::GetRangeMin
            | RecordOp::GetRangeMax
            | RecordOp::GetPosition
            | RecordOp::SetPosition
            | RecordOp::RecordId
            | RecordOp::CalcSums
            | RecordOp::Mark
            | RecordOp::MarkedOnly
            | RecordOp::Rename => true,
            RecordOp::FilterGroup => args.is_empty(),
            // Without the trigger and without new primary key fields.
            RecordOp::Delete | RecordOp::DeleteAll => matches!(args, [] | [Value::Boolean(false)]),
            RecordOp::ModifyAll => matches!(args, [_, _] | [_, _, Value::Boolean(false)]),
            RecordOp::TransferFields => matches!(args, [_, Value::Boolean(false)]),
            _ => false,
        };
        if !measured {
            return Ok(false);
        }
        let t = self.table(rec)?;
        if !self.code_lookup_key(rec, &t) {
            return Ok(false);
        }
        // These select rows by the filters, where the key's own walk refuses the same range.
        if matches!(method, RecordOp::CalcSums | RecordOp::ModifyAll | RecordOp::DeleteAll) {
            self.refuse_range_beyond_ascii(rec, &t)?;
        }
        assume(Assumption::FlowfieldLookupKeyOrder);
        Ok(true)
    }

    /// `Validate` and `Modify` on a record with a measured lookup key, and `Copy` from such a record onto a record with a
    /// FlowField key, `None` for any other record or method. The mark stays on: the calls that triggers make on the
    /// record meet it, and `Reset` or `SetCurrentKey` there give the record its new key for good. After a `Modify`, of
    /// a field that a lookup reads too, the lookup value stays in the buffer as read and `Next` goes from it.
    pub(super) fn write_on_lookup_key(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        why: &str,
        args: &mut [Value],
    ) -> Result<Option<Value>, Signal> {
        if why != FLOWFIELD_KEY || !matches!(method, RecordOp::Validate | RecordOp::Modify | RecordOp::Copy) {
            return Ok(None);
        }
        let t = self.table(rec)?;
        if method == RecordOp::Copy {
            // A Copy onto a record that has such a key already: the source decides.
            let Some(Value::Record(src)) = args.first() else {
                return Ok(None);
            };
            if self.lookup_key_copy_mark(src)?.is_none() {
                return Ok(None);
            }
        } else if !self.measured_lookup_key(rec, &t) {
            return Ok(None);
        }
        assume(Assumption::FlowfieldLookupKeyOrder);
        let outer = self.lookup_write.replace(rec.clone());
        let r = self.record_op_past_mark(method, rec, args);
        self.lookup_write = outer;
        r.map(Some)
    }

    /// `SetCurrentKey` on a temporary record with a Lookup FlowField first: BC cannot sort by it. With the answer used it answers
    /// false and the key stays (corpus:"REC LkKey Tests"/SetCurrentKey_BooleanLookupFirst_TemporaryCopy, `SetCurrentKey` false, `CurrentKey` Id, the
    /// rows in primary key order); as a statement it raises "Sorting cannot be done" for the FlowField (corpus:"LT P166 Key Flow Order":
    /// 319, a lookup and the primary key field). `None` on any other record or key (a second FlowField in the key, another
    /// FlowField kind first): the scan decides those.
    pub(super) fn temporary_lookup_key(
        &self,
        rec: &Rec,
        t: &TableDef,
        wanted: &[usize],
    ) -> Result<Option<Value>, Signal> {
        if !rec.borrow().temporary {
            return Ok(None);
        }
        let calc = self.calc_of(t);
        let lookup_first = wanted
            .first()
            .and_then(|&p| calc(p))
            .is_some_and(|c| c.method == al_ir::CalcMethod::Lookup);
        if !lookup_first || wanted[1..].iter().any(|&p| calc(p).is_some()) {
            return Ok(None);
        }
        // Only these type, sign and use pairs are pinned: a Boolean lookup with the answer used (corpus:"REC LkKey Tests"/SetCurrentKey_BooleanLookupFirst_TemporaryCopy)
        // and a Text lookup as a statement (corpus:"LT P166 Key Flow Order"/SetCurrentKey_LookupFlowField_TemporaryRecord_BQ), neither negated.
        let negated = calc(wanted[0]).is_some_and(|c| c.negate);
        let pinned = !negated
            && match t.fields[wanted[0]].ty {
                RtType::Boolean => self.ret_used,
                RtType::Text(_) => !self.ret_used,
                _ => false,
            };
        if !pinned {
            return unsupported(format!(
                "SetCurrentKey on a temporary record with the Lookup FlowField {} first: only a Boolean lookup with the answer used and a Text lookup as a statement are pinned",
                t.fields[wanted[0]].name
            ));
        }
        if self.ret_used {
            return Ok(Some(Value::Boolean(false)));
        }
        Err(crate::transactions::al_error_code(
            &format!(
                "Sorting cannot be done based on the {} field(s) in the {} table.",
                t.fields[wanted[0]].name, t.name
            ),
            "DB:Ok",
        ))
    }

    /// Refuses a range filter on a Code lookup when a looked up value holds a character beyond ASCII: BC includes
    /// `Ä1` in `A.1..AB`, the runner's bounds do not (corpus PR 2964, the stored key cells; issue 12244).
    fn refuse_range_beyond_ascii(&mut self, rec: &Rec, t: &TableDef) -> Result<(), Signal> {
        let calc = self.calc_of(t);
        let ranged: Vec<usize> = rec
            .borrow()
            .filters
            .iter()
            .filter(|f| {
                matches!(t.fields[f.field].ty, RtType::Code(_))
                    && calc(f.field).is_some_and(|c| c.method == al_ir::CalcMethod::Lookup)
                    && selects_by_order(&f.expr)
            })
            .map(|f| f.field)
            .collect();
        drop(calc);
        if ranged.is_empty() {
            return Ok(());
        }
        // Every row, those the range leaves out too.
        let mut all = rec.borrow().clone();
        all.filters.retain(|f| !ranged.contains(&f.field));
        let all = Rc::new(RefCell::new(all));
        let key = rec.borrow().key;
        let table = rec.borrow().table as usize;
        let mut cursor = None;
        while let Some(row) = self.scan_plain(&all, t, true, cursor.take())? {
            cursor = Some(position(t, key, &row));
            let mut probe = all.borrow().clone();
            probe.fields = row.into();
            let probe = Rc::new(RefCell::new(probe));
            for &ff in &ranged {
                self.check_calc_field(table, ff)?;
                if let Value::Code(v) = self.calc_value(&probe, ff)?
                    && !v.is_ascii()
                {
                    return unsupported(format!(
                        "a range filter on the Code lookup FlowField {} under a key with a lookup FlowField, with a value beyond ASCII: the rows its bounds select are not those of BC",
                        t.fields[ff].name
                    ));
                }
            }
        }
        Ok(())
    }

    /// [`Session::scan`] of a record whose key starts with a FlowField, `None` for any other key: every row of the filters,
    /// its FlowField calculated, sorted, then the first after `after` in the direction `forward`.
    pub(super) fn scan_flowfield_key(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        forward: bool,
        after: &Option<Vec<Value>>,
    ) -> Result<Option<Option<Vec<Value>>>, Signal> {
        use std::cmp::Ordering;
        let ffs = self.order_lookup_key(rec, t)?;
        if ffs.is_empty() {
            return Ok(None);
        }
        let key = rec.borrow().key;
        if t.keys.get(key).is_some_and(|f| !self.pinned_first_flowfield(rec, t, f)) {
            self.refuse_range_beyond_ascii(rec, t)?;
        }
        let mut rows: Vec<(Vec<Value>, Vec<Value>)> = Vec::new();
        let mut cursor = None;
        // Under a measured lookup key every place, a lookup value too, takes the order of a stored key
        // (corpus:"LT Y82 Pk Tests", record/keys-sorting/KeyPunctuationOrder.al:194-251; lookup values: corpus PR 2964).
        // Any other FlowField key keeps the plain order.
        let measured = self.measured_lookup_key(rec, t);
        if measured {
            self.lookup_served = Some(Rc::as_ptr(rec));
        }
        while let Some(stored) = self.scan_plain(rec, t, true, cursor.take())? {
            cursor = Some(position(t, key, &stored));
            let row = self.fill_key(rec, t, stored, None)?;
            rows.push((position(t, key, &row), row));
        }
        let mask = rec.borrow().field_descending;
        let places = Session::position_fields(t, key);
        let order = |as_stored: bool, a: &[Value], b: &[Value]| -> Ordering {
            for (i, (x, y)) in a.iter().zip(b).enumerate() {
                let o = if as_stored {
                    t.cmp_key_field(places[i], x, y)
                } else {
                    ops::compare(x, y).unwrap_or(Ordering::Equal)
                };
                let o = if i < 32 && mask & (1 << i) != 0 { o.reverse() } else { o };
                if o != Ordering::Equal {
                    return o;
                }
            }
            Ordering::Equal
        };
        // The row next to the cursor, or the end of the set, in one of the two orders.
        let nearest = |as_stored: bool| {
            let walk = |a: &[Value], b: &[Value]| match forward {
                true => order(as_stored, a, b),
                false => order(as_stored, b, a),
            };
            (0..rows.len())
                .filter(|&i| {
                    after
                        .as_deref()
                        .is_none_or(|a| walk(&rows[i].0, a) == Ordering::Greater)
                })
                .min_by(|&a, &b| walk(&rows[a].0, &rows[b].0))
        };
        let hit = nearest(measured);
        // Only the corpus PRs measure the stored order of a lookup, also for a key that is pinned otherwise: the answer
        // rests on it when the plain order gives another row.
        if measured && hit != nearest(false) {
            assume(Assumption::FlowfieldLookupKeyOrder);
        }
        Ok(Some(hit.map(|hit| rows.swap_remove(hit).1)))
    }
}

/// Whether `e` selects rows by comparing a value with a bound, not only by equality.
fn selects_by_order(e: &FilterExpr) -> bool {
    match e {
        FilterExpr::Range(a, b) => !matches!((a, b), (Some(a), Some(b))
            if ops::compare(a, b).is_ok_and(|o| o == std::cmp::Ordering::Equal)),
        FilterExpr::Lt(_) | FilterExpr::Le(_) | FilterExpr::Gt(_) | FilterExpr::Ge(_) => true,
        FilterExpr::Or(all) | FilterExpr::And(all) => all.iter().any(selects_by_order),
        FilterExpr::UnpinnedText(inner) | FilterExpr::UnpinnedMatch(inner, _) => selects_by_order(inner),
        _ => false,
    }
}

/// What `Find` starts from under a lookup key ([`Session::place_in_buffer`]).
#[derive(PartialEq)]
pub(super) enum Place {
    /// The row of a measured read under this key, its key fields not assigned since. A Record's `Find('>')` or `Find('<')`
    /// that finds nothing leaves it (corpus-pr3024:"REC KPK Tests"/Find_Compare_OneRow).
    Read,
    /// That row, then the variable's own `Modify` moved it, or a lookup source in another table was written. Only `Find()`,
    /// `=` and `=>` are measured there (corpus-pr3024:"REC KLC Tests"/Equal_Rec_AfterModify,
    /// corpus-pr3024:"REC KPK Find Tests"/FindsAfterGetSearchFromTheRowAsRead). `>` and `<` keep the refusal of the key: BC
    /// keeps looked up values from the read, and no open probe has these two there.
    ReadThenChanged,
    /// That row, then `SetPosition` as the last call: only `Find('=')` of a Record that finds the row is measured
    /// (corpus-pr2988:"REC CKF Tests"/SetCurrentKey_CodeLookup_RecordMethods_RowReads).
    Positioned,
    /// No row was read into the variable, no other variable's fields went into it and its lookups are blank; the primary
    /// key may be assigned (corpus-pr3013:"RIF Matrix Tests"/Blank_CodeKey).
    NeverRead,
    /// Anything else: a find of one primary key, a read under another key, an assignment after the read, a rollback.
    Unmeasured,
}

/// What the filters of a record leave of its primary keys ([`Session::one_primary_key`]).
enum OneKey {
    /// One: BC sorts nothing and the lookups of the key stay blank in the row a find reads
    /// (corpus-pr3024:"REC KLC Tests"/Single_Code), which is not built.
    One,
    /// More than one. One value of only some of the primary key fields, as document lines filtered by document number, is
    /// the normal walk, also where one row is left.
    Open,
    /// A filter on a primary key field or on the SystemId in filter group -1, which joins its fields with OR: no cell.
    Unmeasured,
}

/// The one value `e` leaves: `3`, `3|3` or `3&3`. The text `3..3` counts as a range in BC.
fn one_value(e: &FilterExpr) -> Option<&Value> {
    let equal = |a: &Value, b: &Value| ops::compare(a, b).is_ok_and(|o| o == std::cmp::Ordering::Equal);
    match e {
        FilterExpr::Eq(v) => Some(v),
        FilterExpr::Range(Some(a), Some(b)) => equal(a, b).then_some(a),
        FilterExpr::Or(all) | FilterExpr::And(all) => {
            let first = one_value(all.first()?)?;
            all.iter()
                .all(|e| one_value(e).is_some_and(|v| equal(v, first)))
                .then_some(first)
        }
        _ => None,
    }
}
