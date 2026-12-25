//! Partial records: `SetLoadFields`, `AddLoadFields`, `AreFieldsLoaded`.
//!
//! Reading a field that was left out of the load set returns its stored value, so the only thing
//! AL can observe is `AreFieldsLoaded` (corpus:"Test Record Partial Load"). The model, each rule
//! pinned by the corpus test named beside it:
//!
//! - `SetLoadFields(f...)` sets the request; with no arguments it resets to the default, a full
//!   load (corpus:"Test Record Partial Load"/PartialLoad_SetLoadFieldsNoArgs_ResetsToFullLoad, corpus:"Test Record Partial Load"/PartialLoad_AreFieldsLoaded_BeforeFetch_ReturnsFalse). `AddLoadFields` adds to a request that exists.
//! - A record that fetched nothing reports nothing loaded, the primary key included (corpus:"Test Record Partial Load"/PartialLoad_AreFieldsLoaded_BeforeFetch_ReturnsFalse, corpus:"Test Record Partial Load"/PartialLoad_ReadOmittedField_JitLoadsRealValue).
//! - A fetch loads the request, the fields of the current key and the fields of every active
//!   filter (:193-285).
//! - Reading an omitted field loads it (:144-190).
//! - The loaded set only grows until `Clear`: a narrower request after a full fetch keeps the
//!   fields in hand, even across a re-fetch of the row, and a wider one loads nothing until the
//!   next fetch (corpus:"Test Rec Partial Load Narrow"/PartialLoadNarrow_AfterFetch_NoRefetch_ReportsBufferInHand, corpus:"Test Rec Partial Load Narrow"/PartialLoadNarrow_AfterNarrowFetch_WidenNoRefetch_StaysUnloaded, corpus:"Test Rec Partial Load Narrow"/PartialLoadNarrow_AfterFetch_WithRefetch_KeepsTheFieldLoaded).
//!
//! What the corpus does not pin is refused when asked about: a primary key field under a secondary
//! current key, a field of a row other than the one the buffer held, a field assigned without
//! being loaded, a record written but never fetched, a field that is not stored.
//!
//! Partial records (SetLoadFields, LoadFields). Entry points: `note_partial_fetch`, `load_fields_op`,
//! `load_fields_row`.

use crate::Session;
use crate::records::Rec;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::describe::Describe;
use al_builtins::load_write_mark::WriteMark;
use al_builtins::native::{Signal, unsupported};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{Buffer, FieldSet, LoadState, RowCacheRequest, Value};
use al_data::{Store, TableDef};

fn positions(args: &[Value]) -> Result<Vec<usize>, Signal> {
    let mut out: Vec<usize> = Vec::new();
    for a in args {
        match a {
            Value::Integer(p) => {
                let p = *p as usize;
                if !out.contains(&p) {
                    out.push(p);
                }
            }
            other => return unsupported(format!("field argument {}", other.describe())),
        }
    }
    Ok(out)
}

/// `Init` on a record that holds a partial fetch: the fields it did not load now hold their initial values and are not
/// loaded from the row afterwards; they still read as not loaded, the key as loaded (record/load-fields/
/// corpus:"LT R7000 Init After LoadFields"/Init_AfterLoadFields_KeyKept_Reads, corpus branch al-runtime-rs-staging-r6961; the reads in
/// OnValidate and OnInsert and the inserted row: Init_AfterLoadFieldsReset_NewKey_Validate_InsertTrue,
/// Init_StillPartial_NewKey_Validate_InsertTrue, Init_AfterLoadFields_NewKey_PlainInsert).
pub(crate) fn note_init(r: &mut al_builtins::value::RecordState) {
    if let Some(b) = r
        .load
        .buffer
        .as_mut()
        .filter(|b| !b.cleared && !matches!(b.have, FieldSet::All))
    {
        b.init = true;
    }
}

/// A value went into `r`'s buffer, or a write of its row began: `AreFieldsLoaded` answers true from here
/// (`LoadState::write_mark`, assumption `load-fields-written`). Called at the moment the value goes in, so an operation
/// that fails before it leaves no mark, and an xRec made before it carries none. Returns the mark it found.
pub(crate) fn note_buffer_write(r: &mut al_builtins::value::RecordState) -> WriteMark {
    std::mem::replace(&mut r.load.write_mark, WriteMark::Written)
}

/// Whether `now` differs from the `fresh` value of a field only in the `persisted` and `refetch` flags of a Blob. Neither
/// is a write of the field: the Modify of a temporary row sets `persisted` on the Blobs of the buffer, which its xRec
/// shares, and a `:=` sets `refetch` on the Blobs of its source.
fn only_blob_flags(fresh: &Value, now: &Value) -> bool {
    matches!((fresh, now), (Value::Blob(a), Value::Blob(b)) if {
        let differs = a.borrow().differing_fields(&b.borrow());
        !differs.is_empty() && differs.iter().all(|f| matches!(*f, "persisted" | "refetch"))
    })
}

/// A whole row was read into `r` (no load list, or a temporary record): every field is loaded.
pub(crate) fn note_full_fetch(r: &mut al_builtins::value::RecordState) {
    r.load.buffer = Some(Buffer {
        have: FieldSet::All,
        unsure: FieldSet::Of(Vec::new()),
        row: None,
        cleared: false,
        assigned: Vec::new(),
        missing_loaded: false,
        fetched: Default::default(),
        init: false,
        row_cache: Default::default(),
    });
    r.load.partial = false;
    // A temporary record loads every field whatever its request is.
    r.load.loaded_otherwise = r.load.list.left_request().is_some() && !r.temporary;
}

/// An `Insert` stored the row of the partial record `r`: the row it holds is the inserted one, so a read of a field that
/// is not loaded loads it from that row, under its key, and no longer from the row fetched before (al-runner PR 11106
/// review round 2, cells `C_S29`, `C_S30`, `C_S49`, `C_S50`, corpus PR 2478: after `K := 'K9'; Insert` and a change of
/// the fetched row K1 through another variable the read gives the inserted value; before the insert it follows K1,
/// `C_S28`, `C_S48`).
pub(crate) fn note_inserted(t: &TableDef, r: &mut al_builtins::value::RecordState) {
    let row = row_id(t, &r.fields);
    let fields = r.fields.to_vec();
    if let Some(b) = &mut r.load.buffer
        && r.load.partial
        && !b.cleared
        && !b.init
        && b.fetched.0.is_some()
    {
        if b.row.as_ref() != Some(&row) {
            assume(Assumption::XRecInsertDeleteCall);
        }
        b.fetched = al_builtins::value::FetchedRow(Some(std::rc::Rc::new(fields)));
        b.row = Some(row);
    }
}

/// The rows a full `Get` read in the running test: (table, SystemRowVersion, commits, rollbacks) at that Get
/// (`Session::row_cache_get`). Cleared at each test method's start, by `SelectLatestVersion` and by `restore_baseline`.
pub(crate) type FullGetRows = std::collections::HashSet<(u32, i64, u64, u64)>;

/// A partial buffer becomes a fully loaded one that holds the default of its type in each stored field it had not loaded:
/// the by-value copy that moves into the session company (`Session::by_value_session_company`).
pub(crate) fn default_unloaded_fields(t: &TableDef, r: &mut al_builtins::value::RecordState) {
    for (p, f) in t.fields.iter().enumerate() {
        if f.stored && !holds_field(r, p) {
            r.fields[p] = Value::default_for(&f.ty);
        }
    }
    note_full_fetch(r);
}

/// The primary key of a row, as a comparable text.
pub(crate) fn row_id(t: &TableDef, row: &[Value]) -> String {
    format!("{:?}", t.primary_key(row))
}

/// Whether a partial fetch's buffer keeps its value `now` of field `p` when the missing fields are loaded: the field is
/// loaded, assigned, or changed by AL code since the fetch (Validate, TransferFields, Init, ...), as an assignment is.
/// `fetched` is the row as it was fetched, `None` when it is not known.
fn in_hand(have: &FieldSet, assigned: &[usize], fetched: Option<&Vec<Value>>, p: usize, now: &Value) -> bool {
    have.contains(p)
        || assigned.contains(&p)
        || fetched.is_some_and(|row| match (now, row.get(p)) {
            (Value::Blob(_), _) => false,
            (v, Some(f)) => !v.identical(f),
            (_, None) => true,
        })
}

/// Whether the record holds field `p`, so that a read of it loads nothing from the row (`load_missing_fields_of`).
pub(crate) fn holds_field(r: &al_builtins::value::RecordState, p: usize) -> bool {
    match &r.load.buffer {
        Some(b) if r.load.partial && !b.cleared && !b.init => {
            in_hand(&b.have, &b.assigned, b.fetched.0.as_deref(), p, &r.fields[p])
        }
        _ => true,
    }
}

/// Whether two buffers hold the same loaded fields: both none, both every field, or both the same ones of a partial row.
pub(crate) fn same_loaded_fields(a: &LoadState, b: &LoadState) -> bool {
    fn loaded(l: &LoadState) -> Option<Option<&FieldSet>> {
        l.buffer.as_ref().map(|b| l.partial.then_some(&b.have))
    }
    loaded(a) == loaded(b)
}

/// A Blob, Media or MediaSet field.
pub(crate) fn blob_or_media(t: &TableDef, p: usize) -> bool {
    matches!(&t.fields[p].ty, al_builtins::value::RtType::Library(n)
        if n.eq_ignore_ascii_case("Blob") || n.eq_ignore_ascii_case("Media") || n.eq_ignore_ascii_case("MediaSet"))
}

/// A field class whose row-cache answer is measured, in a SetLoadFields list and as the field AreFieldsLoaded reads, after a
/// full Get of the row through another variable (assumption `load-fields-full-get-row`, al-runner issue 10301: every
/// field reads loaded on a local BC of each supported major): a stored field the table object declares itself (the primary key field,
/// a Normal field, Blob, Media, MediaSet); a Normal field (not Blob, Media or MediaSet) of a table extension, of the
/// table's app or of another app; SystemId, SystemCreatedAt, SystemCreatedBy, SystemModifiedAt, SystemModifiedBy.
fn row_cache_field_measured(t: &TableDef, schema: Option<&al_ir::Table>, p: usize) -> bool {
    match declared_by(schema, p) {
        Some(Some(o)) if o == t.object => true,
        Some(Some(_)) => !blob_or_media(t, p),
        Some(None) => system_field(t, p),
        None => false,
    }
}

/// The object that declares field `p` (`Some(None)`: a platform field), `None` without a schema entry.
fn declared_by(schema: Option<&al_ir::Table>, p: usize) -> Option<Option<u32>> {
    schema.and_then(|s| s.fields.get(p)).map(|f| f.declared_in)
}

/// SystemId or one of the four audit fields.
fn system_field(t: &TableDef, p: usize) -> bool {
    (2_000_000_000..=2_000_000_004).contains(&t.fields[p].id)
}

impl Session {
    /// A `Get` (`by_get`) of a database row into `rec`, whose buffer was `fresh` (nothing fetched before): a full one notes
    /// the row, and one under SetLoadFields of a row a full `Get` through another variable read answers whether the row
    /// comes back fully loaded, with what the SetLoadFields list asked for. The session company, the primary key current,
    /// no write of the row (each write stamps a new SystemRowVersion), no Commit and no rollback between the two Gets, both
    /// in one test. Pinned for these lists of system fields (record/load-fields/P81LoadFields.al:451-481
    /// LoadFields_SystemId_Only, :485-519 LoadFields_SystemTimestamps_Only, :521-555 LoadFields_SystemCreatedBy_Only: every
    /// field loaded, Blob, Media, FlowField and FlowFilter too). Any other list whose every field is
    /// [`row_cache_field_measured`], and a list of FlowFields and FlowFilters only, is assumption `load-fields-full-get-row`,
    /// taken where `AreFieldsLoaded` answers. A list with another field, RecordRef.SetLoadFields(0) and a list that
    /// AddLoadFields changed keep the partial buffer's answer.
    pub(crate) fn row_cache_get(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        row: &[Value],
        by_get: bool,
        fresh: bool,
    ) -> Option<RowCacheRequest> {
        let r = rec.borrow();
        let session_company = r.company.is_none() && !r.change_company_called;
        let Some(&Value::BigInteger(version @ 1..)) =
            t.fields.iter().position(|f| f.id == 2_000_000_005).map(|i| &row[i])
        else {
            return None;
        };
        if !(by_get && !r.temporary && session_company) {
            return None;
        }
        let key = (t.object, version, self.commits, self.rollbacks);
        let Some(request) = r.load.list.request() else {
            drop(r);
            self.full_get_rows.insert(key);
            return None;
        };
        if !(fresh && r.key == 0 && self.full_get_rows.contains(&key)) {
            return None;
        }
        let mut ids: Vec<u32> = request.iter().map(|&p| t.fields[p].id).collect();
        ids.sort_unstable();
        ids.dedup();
        let schema = self.engine.program.objects[t.object as usize].table.as_ref();
        match ids.as_slice() {
            // SetLoadFields(SystemId), (SystemCreatedAt, SystemModifiedAt), (SystemCreatedBy, SystemModifiedBy).
            [2_000_000_000] | [2_000_000_001, 2_000_000_003] | [2_000_000_002, 2_000_000_004] => {
                Some(RowCacheRequest::SystemFields)
            }
            [_, ..] if request.iter().all(|&p| row_cache_field_measured(t, schema, p)) => {
                Some(RowCacheRequest::Assumed)
            }
            // SetLoadFields of FlowFields or FlowFilters only (corpus PR 1951 List_FlowFieldOnly :197-210,
            // List_FlowFilterOnly :213-226), or an empty list RecordRef.SetTable handed on (SetTable_AfterFullGet_ItemNet_RecRefClear
            // :430-447, _ItemAmount_RecRefClear :489-506); not the RecordRef's own SetLoadFields(0).
            [] if r.load.list.empty_served() => Some(RowCacheRequest::Assumed),
            _ => None,
        }
    }

    /// A row is about to be read into a record whose request is partial.
    pub(crate) fn note_partial_fetch(&mut self, rec: &Rec, row: &[Value], via_get: bool) -> Result<(), Signal> {
        let t = self.table(rec)?;
        let r = rec.borrow();
        let mut have = r.load.list.request().cloned().unwrap_or_default();
        // The current key and the filters are needed to find the row (:193-285).
        let key = &t.keys[r.key.min(t.keys.len() - 1)];
        have.extend(key.iter().copied());
        have.extend(r.filters.iter().map(|f| f.field));
        // SystemId and the four audit fields are always loaded (record/load-fields/P81LoadFields.al:172-190
        // LoadFields_Name_Get_LoadedFlags `a_loaded_SystemId` to `a_loaded_SystemModifiedBy`; :1047-1120 `key_before_loaded_System*`).
        have.extend((0..t.fields.len()).filter(|&p| system_field(&t, p)));
        have.sort_unstable();
        have.dedup();
        // A secondary key ends in the primary key; whether that is loaded is not pinned.
        let mut unsure = Vec::new();
        if r.key != 0 {
            unsure.extend(t.keys[0].iter().copied().filter(|p| !have.contains(p)));
        }
        let new_row = row_id(&t, row);
        // The fields held before count for a Get of the same row and for another row, not for a Find of the same row and not
        // for another row after a Clear (the cases below).
        let loaded_otherwise = r.load.loaded_otherwise && {
            let old = r.load.buffer.as_ref();
            let old_row = old.and_then(|b| b.row.clone()).unwrap_or_else(|| row_id(&t, &r.fields));
            if old_row == new_row {
                via_get
            } else {
                !old.is_some_and(|b| b.cleared)
            }
        };
        let buffer = match &r.load.buffer {
            None => Buffer {
                have: FieldSet::Of(have),
                unsure: FieldSet::Of(unsure),
                row: Some(new_row),
                cleared: false,
                assigned: Vec::new(),
                missing_loaded: false,
                fetched: Default::default(),
                init: false,
                row_cache: Default::default(),
            },
            // After a Clear only a whole fetched row stays in hand for a Get of the same row (session/
            // corpus:"PA Misc Contracts"/PartialRecords_AreFieldsLoaded). A partial buffer does not: after FindSet and
            // Next under SetLoadFields(Qty), Clear, SetLoadFields(Name) and Get of the row Next fetched, Qty is not loaded
            // (corpus:"LT AFL Are Fields Loaded"/AreFieldsLoaded_SetLoadFieldsThenFetch, corpus:"LT AFL Are Fields Loaded"/AreFieldsLoaded_CopyOfPartialRecord, get_qty).
            Some(old)
                if old.cleared
                    && (old.row.as_deref() != Some(new_row.as_str()) || !matches!(old.have, FieldSet::All)) =>
            {
                Buffer {
                    have: FieldSet::Of(have),
                    unsure: FieldSet::Of(unsure),
                    row: Some(new_row),
                    cleared: false,
                    assigned: Vec::new(),
                    missing_loaded: false,
                    fetched: Default::default(),
                    init: false,
                    row_cache: Default::default(),
                }
            }
            Some(old) => {
                let old_row = old.row.clone().unwrap_or_else(|| row_id(&t, &r.fields));
                let mut next = old.clone();
                next.row = Some(new_row.clone());
                next.cleared = false;
                next.assigned.clear();
                next.missing_loaded = false;
                next.init = false;
                if old_row == new_row && !via_get {
                    // A Find on the row the buffer holds reads it again and keeps only what the request names: after a full
                    // FindFirst, `SetLoadFields(Amt)` and another FindFirst, the Name is no longer loaded (recordref/
                    // corpus:"LT P92 LoadFields"/Record_LoadFields_ThenAreFieldsLoaded, `name_after_set` No). A `Get`
                    // of that row keeps it (the case below).
                    next.have = FieldSet::Of(have);
                    next.unsure = FieldSet::Of(unsure);
                } else if old_row == new_row {
                    // The same row again by Get: nothing is evicted (corpus:"Test Rec Partial Load Narrow"/PartialLoadNarrow_AfterFetch_WithRefetch_KeepsTheFieldLoaded).
                    if let FieldSet::Of(h) = &mut next.have {
                        for p in have {
                            if !h.contains(&p) {
                                h.push(p);
                            }
                        }
                    }
                    for p in unsure {
                        if !next.have.contains(p) {
                            next.unsure.add(p);
                        }
                    }
                } else {
                    // Another row: what the old buffer held is not known to carry over, except after a load of every missing
                    // field, which carries nothing (corpus:"LT P81 LoadFields"/RN_JitRead_UnloadedField_LoadsWhich `key_after_next_loaded_*`).
                    // A Get of another row after a whole fetched row carries nothing either (record/
                    // corpus:"LT RY Reset Load Fields"/ResetThenGet_AfterEarlierFullGet `control without Reset`: `notes=No`).
                    let carried = match &old.have {
                        _ if old.missing_loaded => FieldSet::Of(Vec::new()),
                        FieldSet::All if via_get => FieldSet::Of(Vec::new()),
                        FieldSet::All => FieldSet::All,
                        FieldSet::Of(h) => FieldSet::Of(h.iter().copied().filter(|p| !have.contains(p)).collect()),
                    };
                    next.have = FieldSet::Of(have);
                    next.unsure = match carried {
                        FieldSet::All => FieldSet::All,
                        FieldSet::Of(mut v) => {
                            if let FieldSet::Of(u) = &old.unsure {
                                v.extend(u.iter().copied());
                            }
                            v.extend(unsure);
                            FieldSet::Of(v)
                        }
                    };
                }
                next
            }
        };
        drop(r);
        let mut buffer = buffer;
        buffer.fetched = al_builtins::value::FetchedRow(Some(std::rc::Rc::new(row.to_vec())));
        let mut r = rec.borrow_mut();
        r.load.partial = !matches!(buffer.have, FieldSet::All);
        r.load.buffer = Some(buffer);
        r.load.loaded_otherwise = loaded_otherwise;
        Ok(())
    }

    /// Loads what a partial buffer misses from the stored row, as BC does on a read of a field that is not loaded and on a
    /// Modify (corpus:"LT P81 LoadFields"/RN_JitRead_UnloadedField_LoadsWhich, corpus:"LT P81 LoadFields"/RN_StaleModify_UnloadedFieldChangedElsewhere, corpus:"LT P81 LoadFields"/RN_StaleModify_LoadedFieldChangedElsewhere, corpus:"LT P81 LoadFields"/RN_StaleModify_UnloadedFieldSetHere_LoadedChangedElsewhere, corpus:"LT P81 LoadFields"/RN_StaleModify_JitReadBeforeOtherChange, corpus:"LT P81 LoadFields"/RN_StaleModify_JitReadAfterOtherChange, corpus:"LT P81 LoadFields"/RN_StaleModify_BlobChangedElsewhere, al-runner issue 5764): every stored field
    /// that is neither loaded nor assigned takes the row's current value (`RN_StaleModify_JitReadAfterOtherChange` reads 99,
    /// `RN_StaleModify_UnloadedFieldChangedElsewhere` keeps the other variable's 99); a loaded field keeps the buffer's value, also
    /// when it is stale (`RN_StaleModify_UnloadedFieldSetHere_LoadedChangedElsewhere`), and so does an assigned one. Afterwards
    /// every field is loaded (`name_after_qty_loaded_*` Yes), and the field `read` joins the load set of the next fetch
    /// (`key_after_next_loaded_Name` Yes, `_Qty` No). A row that is gone, a key changed since the fetch, and a field whose
    /// state is unsure and whose value differs from the row's are not pinned.
    pub(crate) fn load_missing_fields(&mut self, rec: &Rec, read: Option<usize>) -> Result<(), Signal> {
        self.load_missing_fields_of(rec, read, None)
    }

    /// A read of field `p`, which is not loaded, of a partial record whose row another variable deleted: the JustInTimeFieldLoad
    /// error, naming the field, the table's caption and the key (corpus:"LT PG Jit Load Gone" header and PG_CodeKey_ReadName
    /// onward; corpus:"LT P170 LoadFields"/P170_JitLoad_NormalField_RowDeletedByAnotherVariable_BQ, corpus:"LT P170 LoadFields"/P170_JitLoad_ExtensionField_RowDeletedByAnotherVariable_BQ for the table extension field). The key lists every primary key part in
    /// key order with its caption and its Format text, whatever was loaded (PG_Composite_*, PG_TypedKey_*).
    pub(crate) fn jit_row_gone(&self, t: &TableDef, fields: &[Value], names: &[usize]) -> Result<Signal, Signal> {
        let key = self.identification(t, fields)?;
        let list = names
            .iter()
            .map(|&p| t.fields[p].name.as_str())
            .collect::<Vec<_>>()
            .join(", ");
        Ok(crate::transactions::al_error_code(
            &format!(
                "JIT loading of field(s): '{list}' failed for table: '{}' identification values: '{key}'",
                self.caption(t)
            ),
            "JustInTimeFieldLoad",
        ))
    }

    /// `load_missing_fields`, for the fields at `only` alone when it is given: they join the loaded fields and the others stay
    /// as they are (`Record.LoadFields` on a partial record).
    fn load_missing_fields_of(&mut self, rec: &Rec, read: Option<usize>, only: Option<&[usize]>) -> Result<(), Signal> {
        let (have, unsure, assigned, held, fetched) = {
            let r = rec.borrow();
            match &r.load.buffer {
                Some(b) if r.load.partial && !b.cleared && !b.init && !matches!(b.have, FieldSet::All) => (
                    b.have.clone(),
                    b.unsure.clone(),
                    b.assigned.clone(),
                    b.row.clone(),
                    b.fetched.0.clone(),
                ),
                _ => return Ok(()),
            }
        };
        let Some(fetched) = fetched else {
            return unsupported("a load of the missing fields of a partial record whose fetched row is not known");
        };
        if read.is_some_and(|p| have.contains(p)) {
            return Ok(());
        }
        self.refuse_load_of_replayed(&fetched)?;
        let t = self.table(rec)?;
        let fields = rec.borrow().fields.clone();
        // A key assigned after the fetch does not move the load: BC reads the missing fields from the row that was fetched
        // (corpus:"XL XRec Unloaded Tests" PartialGet_KeyAssignedAfterGet_ReadInTableMethod, `rec status` NEW,
        // al-runner issue 7375). A row that is gone under a changed key is not pinned.
        let key_changed = held.as_deref() != Some(row_id(&t, &fields).as_str());
        let pk = if key_changed {
            Self::sql_key(rec, &t, &fetched)
        } else {
            Self::sql_key(rec, &t, &fields)
        };
        let cx = self.cx.clone();
        self.note_row_code_read();
        self.note_field_load(rec);
        let stored = self
            .store_for(rec)?
            .get(&cx, &t, &pk)
            .map_err(|e| Signal::unsupported(format!("{e}")))?;
        let Some(stored) = stored else {
            if key_changed {
                return unsupported(
                    "a load of the missing fields of a partial record whose key changed since the fetch and whose fetched row is gone (not pinned)",
                );
            }
            if let Some(p) = read {
                return Err(self.jit_row_gone(&t, &fields, &[p]).unwrap_or_else(|e| e));
            }
            // LoadFields on a row that is gone raises nothing and loads nothing (P170JitLoadGone.al:689-711
            // PG_LoadFieldsStatement_AfterGone, :713 _TwoFields_).
            if only.is_some() {
                return Ok(());
            }
            return unsupported("a load of the missing fields of a partial record whose row is gone (not pinned)");
        };
        // A Time a database column holds past the day loads as 00:00:00 (`sqltime::read_back`).
        let mut stored = stored;
        crate::sqltime::read_back(&mut stored);
        if let Some(p) = read
            && let Some(e) = self.jit_inconsistent_read(&t, (&fields, &fetched, &have), &stored, p)?
        {
            return Err(e);
        }
        let mut merged = fields;
        for p in 0..t.fields.len() {
            if !t.fields[p].stored
                || only.is_some_and(|o| !o.contains(&p))
                || in_hand(&have, &assigned, Some(&fetched), p, &merged[p])
            {
                continue;
            }
            // A Blob is the same when the buffer's unwritten copy holds the row's bytes.
            let same = match (&merged[p], &stored[p]) {
                (Value::Blob(a), Value::Blob(b)) => {
                    let (a, b) = (a.borrow(), b.borrow());
                    !a.written && a.bytes == b.bytes
                }
                (a, b) => a.identical(b),
            };
            if unsure.contains(p) && !same {
                return unsupported(format!(
                    "a load of the missing fields of a partial record over field position {p}, whose state the corpus does not pin"
                ));
            }
            merged[p] = match (&merged[p], &stored[p]) {
                // A Blob the record calculated or wrote keeps its content (corpus:"LT P81 LoadFields"/CalcFields_OnNotLoadedFlowAndBlob
                // CalcFields_OnNotLoadedFlowAndBlob); an unread one takes the row's (corpus:"LT P81 LoadFields"/RN_StaleModify_JitReadAfterOtherChange, corpus:"LT P81 LoadFields"/RN_StaleModify_BlobChangedElsewhere).
                (Value::Blob(a), _) if a.borrow().loaded || a.borrow().written => continue,
                (_, Value::Blob(b)) => Value::Blob(self.copy_blob_db_row(&t, p, b)),
                (_, v) => v.clone(),
            };
        }
        let mut r = rec.borrow_mut();
        r.fields = merged;
        if let Some(b) = &mut r.load.buffer {
            match only {
                Some(o) => {
                    // The fields a `LoadFields` statement loads were fetched now: a later read of a missing field
                    // compares them as loaded now (`partial_gone.rs` `jit_inconsistent_read`), so it raises nothing
                    // for a change made before this load, as on main (not measured).
                    let mut fetched_now = b.fetched.0.take().map(|f| f.to_vec());
                    for &p in o {
                        b.have.add(p);
                        b.unsure.remove(p);
                        if let Some(f) = fetched_now.as_mut().filter(|_| !matches!(stored[p], Value::Blob(_))) {
                            f[p] = stored[p].clone();
                        }
                    }
                    b.fetched.0 = fetched_now.map(std::rc::Rc::new);
                }
                None => {
                    b.have = FieldSet::Of((0..t.fields.len()).collect());
                    b.unsure = FieldSet::Of(Vec::new());
                    b.missing_loaded = true;
                }
            }
        }
        if let Some(p) = read {
            r.load.list.add([p]);
        }
        Ok(())
    }

    pub(crate) fn load_fields_op(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        t: &TableDef,
        args: &[Value],
    ) -> Result<Value, Signal> {
        let wanted = positions(args)?;
        let engine = self.engine.clone();
        let schema = engine.program.objects[t.object as usize].table.as_ref();
        let stored = |p: usize| schema.is_some_and(|s| s.fields.get(p).is_some_and(|f| f.stored));
        match method {
            // The request and the answers: `load_fields_request` (corpus:"LT Y67 LF Tests").
            RecordOp::SetLoadFields | RecordOp::AddLoadFields => self.set_or_add_load_fields(method, rec, t, wanted),
            RecordOp::SetBaseLoadFields => {
                // Only the full-load case is pinned as callable (record/TestRecordExtended.al:71-80);
                // what the base set holds is not.
                // After SetLoadFields(Cd), SetBaseLoadFields loads the whole row again (session/
                // TestProbeSessionMiscContracts.al:PartialRecords_AreFieldsLoaded, `baseloadfields_txt` Yes).
                // The statement form reads no list: its answer is discarded.
                if self.ret_used && rec.borrow().load.list.request().is_some() {
                    return unsupported(
                        "the result of SetBaseLoadFields on a partial record (only the statement form is pinned)",
                    );
                }
                if self.ret_used && rec.borrow().load.list.left_request().is_some() {
                    assume(Assumption::ByValueRecordCopy);
                }
                rec.borrow_mut().load.list.replace(None);
                Ok(if self.ret_used {
                    Value::Boolean(false)
                } else {
                    Value::Null
                })
            }
            RecordOp::AreFieldsLoaded => {
                if wanted.is_empty() {
                    return unsupported("AreFieldsLoaded without fields");
                }
                let wanted: Vec<usize> = wanted.into_iter().filter(|&p| stored(p)).collect();
                if rec.borrow().load.loaded_otherwise {
                    assume(Assumption::ByValueRecordCopy);
                }
                // A FlowField reads as loaded on a record that fetched a partial request, whether or not it was requested
                // (corpus:"LT Priority Assumptions"/SetLoadFields_FlowFieldAndNormal flow_only_cnt_loaded, mixed_cnt_loaded; corpus:"LT Priority Assumptions"/AddLoadFields_FlowFieldAndNormal cnt_loaded). A
                // FlowFilter reads the same: Yes after a partial
                // fetch, after a read of an unloaded field and after Next (record/load-fields/
                // corpus:"LT P81 LoadFields"/RN_JitRead_UnloadedField_LoadsWhich, `_loaded_KindFilter`). After a fetch of the whole
                // row both read as loaded too (corpus:"LT Y67 LF Tests"/Record_NoRequest_SetStatement
                // `1 none` loaded=YesYesYesYesYesYes). On a record that fetched nothing they follow the stored fields: No after
                // Clear, Init or SetLoadFields, Yes once a field was assigned (record/load-fields/Y87RecordRefLoadFields.al,
                // codeunit 94656 Rec_Cleared, Rec_Init, Rec_KeyAssigned, Ref_*).
                let r = rec.borrow();
                let Some(b) = &r.load.buffer else {
                    // Nothing was fetched (corpus:"Test Record Partial Load"/PartialLoad_AreFieldsLoaded_BeforeFetch_ReturnsFalse, corpus:"Test Record Partial Load"/PartialLoad_ReadOmittedField_JitLoadsRealValue). A buffer that
                    // was filled by hand is not pinned.
                    // A record filled by assignment, Validate or Insert and never fetched reports every field
                    // loaded, whichever field was assigned; after Init on a record without an earlier write it reports none
                    // (corpus:"LT AFL Are Fields Loaded"/Seed, corpus:"LT AFL Are Fields Loaded"/AreFieldsLoaded_AssignedNeverFetched, corpus:"LT AFL Are Fields Loaded"/AreFieldsLoaded_InitNeverFetched assigned,
                    // corpus:"LT AFL Are Fields Loaded"/AreFieldsLoaded_InitNeverFetched, corpus:"LT AFL Are Fields Loaded"/AreFieldsLoaded_AfterInsert Init and Validate, corpus:"LT AFL Are Fields Loaded"/AreFieldsLoaded_AfterInsert, corpus:"LT AFL Are Fields Loaded"/AreFieldsLoaded_SetLoadFieldsThenFetch Insert and Modify, corpus:"LT AFL Are Fields Loaded"/AreFieldsLoaded_CopyOfPartialRecord, corpus:"LT AFL Are Fields Loaded"/AreFieldsLoaded_Temporary temporary).
                    // Any assignment counts, a field assigned its own default value too
                    // (record/load-fields/AreFieldsLoadedDefault.al:57-88, :122-137). Insert, Modify and
                    // Validate are read from the buffer differing from a fresh one.
                    // A write that left a fresh buffer (`FieldRef.Value` of the default value, `CalcFields` of nothing) is
                    // assumption `load-fields-written`.
                    if !self.untouched_since_fresh(t, &r) {
                        return Ok(Value::Boolean(true));
                    }
                    if r.load.write_mark != WriteMark::None {
                        assume(Assumption::LoadFieldsWritten);
                    }
                    return Ok(Value::Boolean(r.load.write_mark.written()));
                };
                // A Blob reads as loaded on a record that holds a partial fetch, requested or not (record/
                // corpus:"LT P81 LoadFields"/LoadFields_Name_Get_LoadedFlags `a_loaded_Notes`,
                // corpus:"LT P81 LoadFields"/LoadFields_BlobNotLoaded_CalcFields `loaded_notes_before`; a Media field is not: `_loaded_Pic` No).
                let blob = |p: usize| {
                    schema.is_some_and(|s| {
                        s.fields
                            .get(p)
                            .is_some_and(|f| f.stored && f.ty == al_builtins::value::RtType::Library("Blob".into()))
                    })
                };
                let partial = !matches!(b.have, FieldSet::All);
                // After Clear a partial buffer holds no field (corpus:"LT PnB Partial Load"/SetLoadFields_ThenRead_AndClear
                // SetLoadFields_ThenRead_AndClear `afterClear.name` No), and so does a whole fetched row (record/load-fields/
                // Y87RecordRefLoadFields.al codeunit 94656 Rec_AfterClearOfFetched `NoNoNoNoNoNo`). After a write or a
                // calculation every field reads loaded, system fields too (assumption `load-fields-written`).
                if b.cleared {
                    if r.load.write_mark.written() {
                        assume(Assumption::LoadFieldsWritten);
                        return Ok(Value::Boolean(true));
                    }
                    if self.untouched_since_fresh(t, &r) {
                        if r.load.write_mark == WriteMark::HandedBack {
                            assume(Assumption::LoadFieldsWritten);
                        }
                        return Ok(Value::Boolean(false));
                    }
                    return unsupported(
                        "AreFieldsLoaded after Clear of a fetched record and a write to it (not pinned)",
                    );
                }
                let in_hand = |p: usize| b.have.contains(p) || (partial && blob(p));
                // Fields in hand read loaded without the row cache (and without its assumption id).
                if wanted.iter().all(|&p| in_hand(p)) {
                    return Ok(Value::Boolean(true));
                }
                // The row came fully loaded (`Session::row_cache_get`, which serves only the primary key as the current
                // key: no field is unsure), and nothing changed the buffer since that Get.
                let cached = b
                    .row_cache
                    .held_by(rec)
                    .filter(|_| !b.init && b.assigned.is_empty() && !b.missing_loaded);
                // P81's pinned lists read fields the table object declares and system fields (always in hand); a field of a
                // table extension is a measured class of the assumption.
                let own = |p: usize| matches!(declared_by(schema, p), Some(by) if by.is_none() || by == Some(t.object));
                if cached == Some(RowCacheRequest::SystemFields) && wanted.iter().all(|&p| own(p)) {
                    return Ok(Value::Boolean(true));
                }
                if cached.is_some() && wanted.iter().all(|&p| row_cache_field_measured(t, schema, p)) {
                    assume(Assumption::LoadFieldsFullGetRow);
                    return Ok(Value::Boolean(true));
                }
                if let Some(p) = wanted.iter().copied().find(|&p| !in_hand(p) && b.unsure.contains(p)) {
                    return unsupported(format!(
                        "AreFieldsLoaded of a field whose state the corpus does not pin (position {p})"
                    ));
                }
                Ok(Value::Boolean(false))
            }
            _ => unreachable!(),
        }
    }

    /// Whether nothing was written to `r` since it was fresh: no field assignment and every field identical to a fresh
    /// record's. A Validate, TransferFields, Insert or Modify that changed a field shows as a buffer that differs from a
    /// fresh one; one that wrote only fresh values does not. On a record without the write mark the flags of
    /// `only_blob_flags` do not count, so the xRec of a temporary Modify, and both sides of a `:=` from a record that was
    /// never fetched, read as not loaded (assumption `load-fields-written`). With the mark they count: the record then
    /// reads as loaded without that assumption, as a temporary record does after an Insert of default values.
    fn untouched_since_fresh(&mut self, t: &TableDef, r: &al_builtins::value::RecordState) -> bool {
        let fresh = self.initial_fields(t.object as usize);
        let mut flags_only = false;
        let untouched = !r.assigned
            && fresh.len() == r.fields.len()
            && fresh.iter().zip(r.fields.iter()).all(|(a, b)| {
                if a.identical(b) {
                    return true;
                }
                flags_only = !r.load.write_mark.written() && only_blob_flags(a, b);
                flags_only
            });
        if untouched && flags_only {
            assume(Assumption::LoadFieldsWritten);
        }
        untouched
    }

    /// `Record.LoadFields(Fields)`: on a record that was never fetched it does not read the row (the buffer keeps
    /// what was assigned, the key stays as it is) and the function form answers false, with an existing and with a
    /// missing key; on a record that holds a whole fetched row it changes nothing (corpus:"PY LoadFields Probe", BC 27.5 and
    /// 29.0), and the function form answers true, after Get, FindFirst and Find('-'), over values assigned since and when the row
    /// was deleted meanwhile (corpus:"LT P170 LoadFields"). On a record that holds a partial
    /// buffer it reads the fields asked for from the row and answers true (corpus:"LT P170 LoadFields"/P170_LoadFields_Function_AfterGetUnderSetLoadFields);
    /// when one of them was assigned or changed since the fetch, what BC keeps is not pinned: refused.
    pub(crate) fn load_fields_row(&mut self, rec: &Rec, t: &TableDef, args: &[Value]) -> Result<Value, Signal> {
        let wanted = positions(args)?;
        let engine = self.engine.clone();
        let schema = engine.program.objects[t.object as usize].table.as_ref();
        // A FlowField or a FlowFilter field in the list (corpus:"LT R6795 LoadFields Flow", BC 28.5, every state
        // and list of Statement_* and Function_*): on a record that holds no fetched row the call is the same as with stored fields (the
        // statement raises nothing, the function form answers No, the FlowField is not calculated); on a fetched row the function
        // form answers No and changes nothing, the statement raises DB:Ok for the first such field of the list.
        if let Some(p) = wanted
            .iter()
            .copied()
            .find(|&p| !schema.is_some_and(|s| s.fields.get(p).is_some_and(|f| f.stored)))
        {
            if rec.borrow().position.is_none() || self.ret_used {
                return Ok(Value::Boolean(false));
            }
            let name = schema.and_then(|s| s.fields.get(p)).map_or("", |f| f.name.as_str());
            return al_builtins::native::raise(
                format!(
                    "The field '{name}' in the '{}' table is not valid for auto loading and cannot be passed to calls to AddLoadFields, SetLoadFields, or LoadFields.",
                    t.name
                ),
                "DB:Ok",
            );
        }
        // A buffer that survives a Clear is for a later fetch of the same row, not a row the record holds.
        let partial = {
            let r = rec.borrow();
            match &r.load.buffer {
                Some(b) if !b.cleared && !matches!(b.have, FieldSet::All) => {
                    let changed = |p: usize| {
                        b.assigned.contains(&p)
                            || match b.fetched.0.as_deref().and_then(|f| f.get(p)) {
                                Some(f) => !matches!(f, Value::Blob(_)) && !f.identical(&r.fields[p]),
                                None => true,
                            }
                    };
                    Some(r.load.partial && wanted.iter().all(|&p| b.have.contains(p) || !changed(p)))
                }
                _ => None,
            }
        };
        match partial {
            Some(true) => {
                self.load_missing_fields_of(rec, None, Some(&wanted))?;
                return Ok(Value::Boolean(true));
            }
            Some(false) => {
                return unsupported(
                    "LoadFields on a record that holds a partly fetched row: whether BC reads the missing fields, over values assigned since, is not pinned (docs/probes-needed.md)",
                );
            }
            None => {}
        }
        Ok(Value::Boolean(rec.borrow().position.is_some()))
    }
}
