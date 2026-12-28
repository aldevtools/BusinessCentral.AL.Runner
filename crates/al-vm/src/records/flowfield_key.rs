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
//! (issue 12277). `ReadIsolation` and `LockTable` run on a key with one lookup, and `Get` and `Find` under one Date
//! lookup (assumption `flowfield-lookup-key-isolation`).
//!
//! the rows of a record keyed on a row-dependent FlowField, sorted by its value. Entry
//! points: `runs`, `scan_flowfield_key`, `measured_lookup_key`, `write_on_lookup_key`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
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

    /// The type of the one lookup of a key measured by corpus PR 3013: a [`Session::measured_lookup_key`] with one
    /// Lookup FlowField, declared by the table itself, in the test's own session (not a page background task).
    fn single_lookup_type(&self, rec: &Rec, t: &TableDef) -> Option<RtType> {
        if self.pages.bg_worker.is_some() || !self.measured_lookup_key(rec, t) {
            return None;
        }
        let calc = self.calc_of(t);
        let mut lookups = t.keys[rec.borrow().key]
            .iter()
            .copied()
            .filter(|&p| calc(p).is_some());
        match (lookups.next(), lookups.next()) {
            (Some(p), None) if self.declaring_extension(t, p).is_none() => Some(t.fields[p].ty.clone()),
            _ => None,
        }
    }

    /// `ReadIsolation`, read or set, and `LockTable()` change no row, order or value read on a record sorted by a lookup
    /// FlowField; only what `ReadIsolation` reads back changes (assumption `flowfield-lookup-key-isolation`,
    /// corpus-pr3013:"RIF Call Order Tests"; each type in corpus-pr3013:"RIF Read Tests").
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
        let measured = matches!(
            self.single_lookup_type(rec, &t),
            Some(
                RtType::Date | RtType::Code(_) | RtType::Integer | RtType::Text(_) | RtType::Decimal | RtType::Boolean
            )
        );
        if measured {
            assume(Assumption::FlowfieldLookupKeyIsolation);
        }
        Ok(measured)
    }

    /// `Get`, and `Find` with `=`, `>` or `<`, under a key with one Date lookup (assumption
    /// `flowfield-lookup-key-isolation`, corpus-pr3013:"RIF Read Tests"/NoIsolation_NextFromRow and
    /// NoIsolation_IsEmptyCountGet).
    fn date_lookup_row_read(&self, method: RecordOp, rec: &Rec, t: &TableDef, args: &[Value]) -> bool {
        let measured_form = match method {
            RecordOp::Get => true,
            RecordOp::Find => matches!(args, [Value::Text(w)] if matches!(w.as_str(), "=" | ">" | "<")),
            _ => false,
        };
        measured_form && self.single_lookup_type(rec, t) == Some(RtType::Date)
    }

    /// A row that a read by itself loads under a lookup key carries the lookup's value, as the rows of the key's walk do,
    /// and `Next` goes on from it. `Get` and `Find` run under Code lookups
    /// (corpus-pr2988:"REC CKF Tests"/SetCurrentKey_CodeLookup_RecordMethods_RowReads) and, in the forms of
    /// [`Session::date_lookup_row_read`], under one Date lookup. `GetBySystemId` of a Record runs
    /// under Code lookups only; of a RecordRef it runs under every lookup key, and each type of
    /// [`Session::measured_lookup_key`] is measured (assumption `flowfield-lookup-key-order`).
    pub(crate) fn read_lookup_key_values(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        args: &[Value],
        answer: &Result<Value, Signal>,
    ) -> Result<(), Signal> {
        let read = matches!(method, RecordOp::Get | RecordOp::GetBySystemId | RecordOp::Find);
        if !read || rec.borrow().unpinned_buffer != Some(FLOWFIELD_KEY) || !matches!(answer, Ok(Value::Boolean(true))) {
            return Ok(());
        }
        let t = self.table(rec)?;
        let measured = match method {
            RecordOp::GetBySystemId => self.measured_lookup_key(rec, &t),
            _ => self.code_lookup_key(rec, &t),
        };
        if measured {
            assume(Assumption::FlowfieldLookupKeyOrder);
        } else if self.date_lookup_row_read(method, rec, &t, args) {
            assume(Assumption::FlowfieldLookupKeyIsolation);
        } else {
            return Ok(());
        }
        let calc = self.calc_of(&t);
        let key = rec.borrow().key;
        let lookups: Vec<usize> = t.keys[key].iter().copied().filter(|&p| calc(p).is_some()).collect();
        drop(calc);
        let table = rec.borrow().table as usize;
        for p in lookups {
            self.check_calc_field(table, p)?;
            let value = self.calc_value(rec, p)?;
            rec.borrow_mut().fields[p] = value;
        }
        Ok(())
    }

    /// The CalcFormula of the field at a position of `t`, `None` for a stored field.
    fn calc_of<'a>(&'a self, t: &TableDef) -> impl Fn(usize) -> Option<&'a al_ir::CalcFormula> + use<'a> {
        let schema = self.engine.program.objects[t.object as usize].table.as_ref();
        move |p| schema.and_then(|s| s.fields.get(p)).and_then(|f| f.calc.as_ref())
    }

    /// The field that `c` reads.
    fn source_field(&self, c: &al_ir::CalcFormula) -> Option<&al_data::FieldDef> {
        c.field
            .and_then(|at| self.engine.tables[c.table].as_ref().map(|s| &s.fields[at]))
    }

    /// Whether the key of `rec` holds Lookup FlowFields of a measured type, and otherwise stored fields only, on a record
    /// that is not temporary: the keys whose rows `order_lookup_key` measures. No lookup of a Code field stored as a
    /// number (`SQLDataType`) is measured (issue 12277).
    pub(crate) fn measured_lookup_key(&self, rec: &Rec, t: &TableDef) -> bool {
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
        let Some(&at) = calcs.first() else {
            return Ok(calcs);
        };
        if self.pinned_first_flowfield(rec, t, fields) {
            return Ok(calcs);
        }
        if self.measured_lookup_key(rec, t) {
            assume(Assumption::FlowfieldLookupKeyOrder);
            return Ok(calcs);
        }
        unsupported(format!(
            "the order of the rows by the FlowField {} of key {}: only a sum, count, exist, Decimal average, min or max first, then stored fields, or a lookup of a Text, Code, Decimal, Boolean, Integer, Date or DateTime field with stored fields, the looked up field stored as text (issue 12277), is pinned",
            t.fields[at].name,
            fields
                .iter()
                .map(|&p| t.fields[p].name.as_str())
                .collect::<Vec<_>>()
                .join(",")
        ))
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

    /// Whether `method` runs on a record marked with `why` besides [`runs`], because its key is a lookup key: the
    /// `Delete` that a trigger calls while its `Validate` or `Modify` runs, `SetAutoCalcFields`, under Code lookups
    /// the methods of [`Session::runs_on_code_lookup_key`] (assumption `flowfield-lookup-key-order`), and those of
    /// [`Session::isolation_on_lookup_key`] and [`Session::date_lookup_row_read`].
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
        let date_read = self.date_lookup_row_read(method, rec, &*self.table(rec)?, args);
        if date_read {
            assume(Assumption::FlowfieldLookupKeyIsolation);
        }
        Ok(date_read)
    }

    /// The methods that run on a record whose lookup key holds Code lookups and stored fields, each in the form measured
    /// with a filter on the lookup: they read the variable, or read or write rows, and the key stays
    /// (corpus-pr2988:"REC CKF Tests"/SetCurrentKey_CodeLookup_RecordMethods_Writes and its five siblings).
    fn runs_on_code_lookup_key(&mut self, method: RecordOp, rec: &Rec, args: &[Value]) -> Result<bool, Signal> {
        let measured = match method {
            RecordOp::FieldCaption
            | RecordOp::FieldName
            | RecordOp::TestField
            | RecordOp::GetRangeMin
            | RecordOp::GetRangeMax
            | RecordOp::GetPosition
            | RecordOp::SetPosition
            | RecordOp::RecordId
            | RecordOp::Get
            | RecordOp::GetBySystemId
            | RecordOp::CalcSums
            | RecordOp::Mark
            | RecordOp::MarkedOnly
            | RecordOp::Rename => true,
            RecordOp::FilterGroup => args.is_empty(),
            RecordOp::Find => match args {
                [] => true,
                [Value::Text(which)] => matches!(which.as_str(), "=" | "=>" | ">" | "<"),
                _ => false,
            },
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
        if matches!(
            method,
            RecordOp::CalcSums | RecordOp::ModifyAll | RecordOp::DeleteAll | RecordOp::Find
        ) {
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
        while let Some(mut row) = self.scan_plain(rec, t, true, cursor.take())? {
            cursor = Some(position(t, key, &row));
            let probe = {
                let mut p = rec.borrow().clone();
                p.fields = row.clone().into();
                p.temporary = false;
                p.auto_calc.clear();
                Rc::new(RefCell::new(p))
            };
            let table = rec.borrow().table as usize;
            for &ff in &ffs {
                self.check_calc_field(table, ff)?;
                row[ff] = self.calc_value(&probe, ff)?;
            }
            rows.push((position(t, key, &row), row));
        }
        let mask = rec.borrow().field_descending;
        // Under a measured lookup key every place, a lookup value too, takes the order of a stored key
        // (corpus:"LT Y82 Pk Tests", record/keys-sorting/KeyPunctuationOrder.al:194-251; lookup values: corpus PR 2964).
        // Where that differs from the plain order, only the corpus PR measures it, also for a key that is pinned
        // otherwise. Any other FlowField key keeps the plain order.
        let measured = self.measured_lookup_key(rec, t);
        let places = Session::position_fields(t, key);
        if measured {
            for (i, &field) in places.iter().enumerate() {
                if !key_order_is_plain(t, field, rows.iter().filter_map(|(p, _)| p.get(i)).collect()) {
                    assume(Assumption::FlowfieldLookupKeyOrder);
                }
            }
        }
        let order = |a: &[Value], b: &[Value]| -> Ordering {
            for (i, (x, y)) in a.iter().zip(b).enumerate() {
                let o = if measured {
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
        rows.sort_by(|a, b| order(&a.0, &b.0));
        let hit = if forward {
            rows.into_iter()
                .find(|(p, _)| after.as_deref().is_none_or(|a| order(p, a) == Ordering::Greater))
        } else {
            rows.into_iter()
                .rev()
                .find(|(p, _)| after.as_deref().is_none_or(|a| order(p, a) == Ordering::Less))
        };
        Ok(Some(hit.map(|(_, row)| row)))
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

/// Whether the order of a stored key of `field` and the plain order put `values` in the same order.
fn key_order_is_plain(t: &TableDef, field: usize, mut values: Vec<&Value>) -> bool {
    use std::cmp::Ordering;
    values.sort_by(|a, b| t.cmp_key_field(field, a, b));
    values
        .windows(2)
        .all(|w| ops::compare(w[0], w[1]).is_ok_and(|o| o != Ordering::Greater))
}
