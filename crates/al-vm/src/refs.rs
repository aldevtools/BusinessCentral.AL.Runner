//! `RecordRef`, `FieldRef` and `KeyRef` on the VM.
//!
//! An open `RecordRef` owns a [`RecordState`] exactly as a `Record` variable
//! does, so every data operation is the same code path as the record
//! methods in `records.rs` (triggers included). `FieldRef` and `KeyRef` point
//! into that buffer by field position and key index. Behaviour the corpus
//! does not pin raises `Signal::Unsupported` instead of guessing.
//!
//! Entry points: `record_ref_value`.

use crate::Session;
use crate::blob_transfer::{BlobMove, Holder};
use crate::key_enabled::KeyUse;
use crate::option_captions::CaptionRead;
use crate::recordid_key_values::KeyReader;
use crate::state::UnpinnedLock;
use crate::unopened_refs::record_not_open;
use crate::views::FiltersOf;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::catalog::Catalog;
use al_builtins::conv::option_field_variant;
use al_builtins::describe::Describe;
use al_builtins::fieldref_variant_cells::WrittenArg;
use al_builtins::filter::FilterExpr;
use al_builtins::native::{AlError, Signal, unsupported};
use al_builtins::ops;
use al_builtins::record_op::RecordOp;
use al_builtins::recordref_closed::{fieldref_unassigned, not_open};
use al_builtins::value::{CaptionedOption, LibraryValue, OptionSource, RecordState, RtType, Value, VersionVia};
use al_data::{Store, TableDef};
use std::cell::RefCell;
use std::rc::Rc;
use std::sync::OnceLock;

type Rec = Rc<RefCell<RecordState>>;
mod fieldref_arg;
mod key_index;
mod open_target;

type Lib = Rc<RefCell<LibraryValue>>;
/// Whether a field is an Enum (not an Option) and its members as (ordinal, name, caption).
type FieldMembers = (bool, Vec<(i32, String, String)>);

/// First number of the platform's system fields (`SystemId`, ...); they are
/// not counted by `FieldCount` (docs/probes-needed.md).
const SYSTEM_FIELD_BASE: u32 = 2_000_000_000;

/// The field number AL code sees for a field. SystemRowVersion is field 0 there: the corpus pins that
/// `KeyRef.FieldIndex(n).Number()` equals `FieldNo(SystemRowVersion)`
/// (corpus:"Test Key RowVersion Removed"/CountSingleFieldKeys, corpus:"Test Key RowVersion Removed"/AssertRowVersionKey) and that the rowversion "sits at field id 0"
/// (corpus:"CFSF Tests"/Record_Validate_TableRelationOntoSystemRowVersion); a real project reads
/// `KeyRef.FieldIndex(1).Number = 0` for a key that starts with it ("FieldRef 0 is rowversion").
/// No corpus test names the number itself: docs/probes-needed.md, batch 7. The other system fields
/// keep 2000000000 to 2000000004.
pub(crate) fn al_field_no(id: u32) -> i32 {
    if id == SYSTEM_ROW_VERSION_ID {
        0
    } else {
        // The user-name system FlowFields (BC 29) are 2000000005 to 2000000008 for AL code (al-ir `user_name_field_no`).
        al_ir::user_name_field_no(id).unwrap_or(id) as i32
    }
}

/// The internal id of SystemRowVersion, which AL code sees as field 0.
pub(crate) const SYSTEM_ROW_VERSION_ID: u32 = 2_000_000_005;

fn catalog() -> &'static Catalog {
    static C: OnceLock<Catalog> = OnceLock::new();
    C.get_or_init(Catalog::load)
}

fn handle(name: &str, v: LibraryValue) -> Value {
    Value::Library(name.into(), Rc::new(RefCell::new(v)))
}

/// A `RecordRef` handle on a copy of the record `rec` (what an event hands its subscriber).
pub(crate) fn record_ref_value(rec: &crate::records::Rec) -> Value {
    let mut copy = rec.borrow().clone();
    copy.crm_opened.into_new_record();
    handle("RecordRef", LibraryValue::RecordRef(Rc::new(RefCell::new(copy))))
}

/// A `RecordRef` handle on the record `rec` itself: a change the subscriber makes reaches the row being written and the caller's
/// variable (corpus:"LT V Platform Event Tests"/GlobalTriggers_SubscriberChangesTheRecordItIsHanded_RowI: `dbmut` and `dbmod`).
pub(crate) fn record_ref_shared(rec: &crate::records::Rec) -> Value {
    handle("RecordRef", LibraryValue::RecordRef(rec.clone()))
}

fn al_error(message: String) -> Signal {
    Signal::Error(Box::new(AlError {
        message,
        code: "Dialog".into(),
        call_stack: String::new(),
        ..Default::default()
    }))
}

fn int_arg(args: &[Value], i: usize) -> Result<i64, Signal> {
    match args.get(i) {
        Some(Value::Integer(n)) => Ok(i64::from(*n)),
        Some(Value::BigInteger(n)) => Ok(*n),
        other => unsupported(format!("integer argument {i}: {}", other.describe())),
    }
}

/// The fields of key `k` of a RecordRef: a declared key, or the implicit key on `SystemId` that
/// follows them (corpus:"Probe RecordRef Contracts"/KeyRefAndFieldRef_Active_AreTrue_KeyCount
/// pins two keys for a table that declares only its primary key; tableextension/
/// corpus:"TableExt Keys And InitValue" names it the implicit SystemId key).
fn key_fields(t: &TableDef, k: usize) -> Option<Vec<usize>> {
    if let Some(f) = t.keys.get(k) {
        return Some(f.clone());
    }
    if k == t.keys.len() {
        return t.fields.iter().position(|f| f.id == SYSTEM_FIELD_BASE).map(|p| vec![p]);
    }
    None
}

/// GetTable's argument is a Record, not a Variant: the shared-buffer cells hand GetTable such a Record
/// (`install_get_table_buffer`).
fn record_source(from_variant: bool, args: &[Value]) -> bool {
    !from_variant && matches!(args.first(), Some(Value::Record(_)))
}

/// A RecordRef copy of Rec in the OnOpenPage of a RunPageLink target answers as any RecordRef: it drops the RunPageLink marks.
fn forget_run_page_link_open(copy: &mut RecordState) {
    if matches!(
        copy.unpinned_buffer,
        Some(crate::records::RUN_PAGE_LINK_OPEN | crate::records::RUN_PAGE_LINK_OPEN_FILLED)
    ) {
        copy.unpinned_buffer = None;
        copy.run_page_link = None;
    }
}

/// The table as the program declares it: without the ad hoc key a record may have appended.
impl Session {
    /// A lock through a RecordRef: whether it starts the write transaction is pinned for Record only
    /// (corpus:"Test Codeunit Run Write Tx"/RN_LockTable_WriteTransactionState, corpus:"Test Codeunit Run Write Tx"/RN_LockTable_Temporary_WriteTransactionState, corpus:"Test Codeunit Run Write Tx"/RN_ReadIsolation_WriteTransactionState), so a lock it started is marked as not pinned.
    /// `RecordRef.SetTable(V)` with a RecordRef in the Variant V (corpus:"LT WC Set Table Variant").
    fn set_table_into_recordref(
        &mut self,
        rec: &Rc<RefCell<RecordState>>,
        lib: &Lib,
        other: &Lib,
    ) -> Result<Value, Signal> {
        // The receiver itself: nothing changes, the two stay one object (:72-100 WC_SetTable_VariantHoldsSameRecordRef).
        if Rc::ptr_eq(lib, other) {
            return Ok(Value::Null);
        }
        let dst = match &*other.borrow() {
            LibraryValue::RecordRef(r) => r.clone(),
            // A RecordRef that is not open (:163-185 WC_SetTable_VariantHoldsClosedRecordRef): it stays not open.
            l if not_open(l) => {
                return Err(crate::unopened_refs::not_open_into_record());
            }
            _ => return unsupported("RecordRef.SetTable into a RecordRef opened on a system table (not pinned)"),
        };
        if Rc::ptr_eq(rec, &dst) {
            return Ok(Value::Null);
        }
        // Another table (:142-160 WC_SetTable_VariantHoldsRecordRefOfOtherTable).
        if rec.borrow().table != dst.borrow().table {
            return Err(crate::transactions::al_error_code(
                "The table IDs do not match.",
                "TableIdMismatch",
            ));
        }
        // Another RecordRef of the same table: it takes a copy of the filters and the current row and is not shared
        // afterwards (:103-140 WC_SetTable_VariantHoldsOtherRecordRefOfSameTable). Pinned for two database RecordRefs of
        // the session's company only.
        {
            let (s, d) = (rec.borrow(), dst.borrow());
            if s.temporary || d.temporary || s.company != d.company {
                return unsupported(
                    "RecordRef.SetTable into another RecordRef that is temporary or in another company (not pinned)",
                );
            }
        }
        self.open_crm_record(rec)?;
        self.open_crm_record(&dst)?;
        let mut copy = rec.borrow().clone();
        // The target keeps its own connection (RecordRef_SetTable_ToVariantOfRefA of corpus PR 2598).
        copy.crm_opened = dst.borrow().crm_opened.clone();
        own_unloaded_blobs(&mut copy);
        // Written into the buffer itself: the RecordRef the Variant was assigned from holds that buffer too and shows the
        // new filters and row (:118-133 `target after`, :128-138 `variant after target reset`).
        *dst.borrow_mut() = copy;
        Ok(Value::Null)
    }

    /// `RecordRef.LockTable`.
    fn recordref_lock_table(
        &mut self,
        rec: &crate::records::Rec,
        t: &TableDef,
        args: &[Value],
    ) -> Result<Value, Signal> {
        let (temporary, read_isolation) = {
            let r = rec.borrow();
            (r.temporary, r.read_isolation.assigned())
        };
        let via = crate::lock_table_wait::LockVia::RecordRef { read_isolation };
        self.lock_table_wait_check(t, temporary, args, via)?;
        // What a RecordRef's LockTable does to its ReadIsolation is not pinned (only Record's is,
        // corpus:"LT CV Read Isolation Tests"/GetterAfterRecordOperations).
        if read_isolation != 0 {
            return unsupported("RecordRef.LockTable after a ReadIsolation was set (not pinned)");
        }
        let mut a: Vec<Value> = args.iter().take(1).cloned().collect();
        let locked = self.tx.open.locks.lock_tx;
        let outer = std::mem::replace(&mut self.through_recordref, true);
        let r = self.record_meta_op(RecordOp::LockTable, rec, t, &mut a);
        self.through_recordref = outer;
        // On an open database table it starts the write transaction, a read keeps it and a Commit ends it; on a
        // temporary table it starts none (corpus:"LT WC RecordRef Lock Table"/WC_RecordRef_LockTable_WriteTransaction, corpus:"LT WC RecordRef Lock Table"/WC_RecordRef_LockTable_False, corpus:"LT WC RecordRef Lock Table"/WC_RecordRef_LockTable_Temporary). What else follows from it
        // (the stale-buffer shapes and the rest that read `lock_tx`) is pinned for Record.LockTable only.
        let started = !locked && self.tx.open.locks.lock_tx;
        self.lock_through_recordref(locked, UnpinnedLock::RecordRefLockTable);
        self.note_recordref_lock(rec, t);
        if !temporary && r.is_ok() {
            let at = self.tx.open.locked_tables.len().saturating_sub(1);
            let lock = {
                let st = rec.borrow();
                crate::state::RecordRefLock {
                    table: st.table,
                    company: st.company.clone(),
                    plain: args.is_empty() && st.filters.is_empty(),
                    positioned: st.position.is_some(),
                    at,
                }
            };
            self.tx.open.locks.recordref_locks.push(lock);
        }
        if started {
            self.tx.open.locks.recref_lock_tx = true;
        }
        r
    }

    fn lock_through_recordref(&mut self, locked_before: bool, why: UnpinnedLock) {
        if !locked_before && self.tx.open.locks.lock_tx {
            self.tx.open.locks.lock_tx = false;
            self.tx.open.locks.note_unpinned(why);
        }
    }

    fn base_table(&self, t: &TableDef) -> std::sync::Arc<TableDef> {
        self.engine.tables[t.object as usize]
            .clone()
            .expect("a record's table has a schema")
    }
}

fn key_count(t: &TableDef) -> usize {
    t.keys.len() + usize::from(key_fields(t, t.keys.len()).is_some())
}

/// The fields of a table that a caller can enumerate (`FieldCount`, `FieldIndex`), system fields left out.
#[derive(Debug)]
pub(crate) struct FieldOrder {
    /// Field positions, in the order of `FieldIndex`.
    fields: Box<[usize]>,
    /// Per place in `fields`, whether the order by number that the pinned corpus has gives another field there:
    /// `Assumption::RecordRefFieldIndexOrder`. Empty: at no place.
    assumed: Box<[bool]>,
}

impl FieldOrder {
    /// The position of the field of `t` at `index` (1 is the first). Past the count the index reaches the system fields in number order:
    /// $systemId, SystemCreatedAt, SystemCreatedBy, SystemModifiedAt, SystemModifiedBy (corpus
    /// recordref-fieldref/recordref/TestRecordRefRuntimeContracts.al:RecordRef_FieldCount_ExcludesSystemFields_...); what follows them is
    /// not pinned.
    fn at(&self, t: &TableDef, index: i64) -> Option<usize> {
        let place = usize::try_from(index - 1).ok()?;
        if self.assumed.get(place) == Some(&true) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::RecordRefFieldIndexOrder);
        }
        if let Some(&position) = self.fields.get(place) {
            return Some(position);
        }
        let id = SYSTEM_FIELD_BASE + (place - self.fields.len()) as u32;
        let system = id <= SYSTEM_FIELD_BASE + 4;
        (t.fields.iter().position(|f| f.id == id)).filter(|_| system)
    }
}

/// [`FieldOrder`] of `t`. Worked out once per table: the order depends on the program alone, and working it out on every call cost a
/// `FieldIndex` loop on a table with FlowFields 20 to 40 times BC's time (al-runner issue 5911).
fn enumerable_fields<'a>(s: &'a Session, t: &TableDef) -> &'a FieldOrder {
    s.engine.enumerable_fields[t.object as usize].get_or_init(|| field_order(s, t))
}

/// The fields of the primary key come first, in the order of the key: Active Session is `2, 3, 1, 4, ...` and Time Zone `3, 1, 2`
/// (session-system/W6SessionTimeZone.al:ColumnNames_*, BC 27.5 and 29.0); for a table of an app corpus PR 2321 (merged, not yet pinned),
/// recordref-fieldref/recordref/FieldIndexKeyOrder.al:Order_KeyLast, Order_TwoKeys and Order_ClusteredSecond.
///
/// Then the normal fields, the FlowFilters and the FlowFields (corpus:"LT CRL Columns"/Columns_Schema and, in the same file,
/// PW_FieldIndex_FlowFilterAmongNormalFields: `1, 3, 5, 7, 20`, then `2, 6`, then `4, 8`; Order_FlowFields of corpus PR 2321).
///
/// In a table of an app each of these groups keeps the order its fields are declared in (Order_DeclaredOrder and Order_FlowDeclared of
/// corpus PR 2321), and the fields of its table extension follow those of the table (Order_ExtensionDeclared), also when the extension is
/// of another app or adds Flow fields (Order_ExtensionOfOtherApp and Order_ExtensionFlow). Several extensions of one app go by their file
/// and then by their place in it (Order_ThreeExtensions and Order_ThreeFiles; Order_Folders and Order_FileCase of corpus PR 2336):
/// `Program::table_extension_order`. Where no cell measures the shape of the extensions (several apps, a table of another app, a path
/// with another character) all stay by number, as on main.
fn field_order(s: &Session, t: &TableDef) -> FieldOrder {
    let mut fields: Vec<usize> = (0..t.fields.len())
        .filter(|&i| t.fields[i].id < SYSTEM_FIELD_BASE && s.field_enabled(t, i) && !s.field_removed(t, i))
        .collect();
    let class = |i: usize| match s.field_property(t, i, "FieldClass") {
        Some(c) if c.trim().eq_ignore_ascii_case("FlowField") => 2,
        Some(c) if c.trim().eq_ignore_ascii_case("FlowFilter") => 1,
        _ => 0,
    };
    let table = &s.engine.program.objects[t.object as usize];
    let key = t.keys.first();
    let in_key = |i: usize| key.and_then(|k| k.iter().position(|&f| f == i)).unwrap_or(usize::MAX);
    if table.id.is_some_and(|id| id >= SYSTEM_FIELD_BASE) {
        // The FlowFields of a platform table come last there too: Permission lists 1, 3, 4, 6-11, then its FlowFields 2, 5, 12;
        // Metadata Permission 1, 2, 4, 5, 7-12, 14, then 3, 6, 13, 15 (permissions/W6PermissionColumns.al:180-181).
        fields.sort_by_key(|&i| (in_key(i), class(i) == 2, t.fields[i].id));
        return FieldOrder {
            fields: fields.into(),
            assumed: Box::default(),
        };
    }
    let schema = table.table.as_ref();
    // The table extension that declares a field.
    let extension = |i: usize| {
        let owner = schema.and_then(|s| s.fields.get(i)).and_then(|f| f.declared_in);
        owner.filter(|&o| o != t.object)
    };
    fields.sort_by_key(|&i| (class(i), t.fields[i].id));
    let Some(by_file) = extension_places(s, t.object, fields.iter().filter_map(|&i| extension(i))) else {
        return FieldOrder {
            fields: fields.into(),
            assumed: Box::default(),
        };
    };
    let place = |i: usize| extension(i).map(|e| place_in(by_file, e));
    let by_number = fields.clone();
    fields.sort_by_key(|&i| (in_key(i), class(i), place(i), i));
    FieldOrder {
        assumed: fields.iter().zip(&by_number).map(|(f, n)| f != n).collect(),
        fields: fields.into(),
    }
}

/// The table extensions of `table` by file and then by place in the file (`Program::table_extension_order`), or empty when at most one of
/// them declares a field (`declaring`: the extension of each such field). `None` keeps the order by number: no cell measures the shape of
/// two or more, or the program has no entry for them (a dependency's table that the compile did not reach). Of the other TableTypes that
/// are not refused before, Temporary and CRM, the cells read a table without an extension (Order_TableTypeTemporary and
/// Order_TableTypeCRM of corpus PR 2415) and with one that adds no field (Order_ProcedureExtensionTemporary_KeyFirst, Order_KeyExtensionTemporary_KeyFirst
/// and Order_ProcedureExtensionCRM_KeyFirst of corpus PR 2479), so a field of an extension of such a table, also a disabled or a removed one,
/// keeps the order by number.
fn extension_places(s: &Session, table: u32, declaring: impl Iterator<Item = u32>) -> Option<&[u32]> {
    use al_ir::TableType::{Crm, Normal, Temporary};
    let mut declaring: Vec<u32> = declaring.collect();
    declaring.sort_unstable();
    declaring.dedup();
    let field_added = || {
        let t = s.engine.program.objects[table as usize].table.as_ref();
        t.is_some_and(|t| t.fields.iter().any(|f| f.declared_in.is_some_and(|o| o != table)))
    };
    match &s.engine.object_facts[table as usize].table_type {
        None | Some(Normal) => {}
        Some(Temporary | Crm) if !field_added() => {}
        Some(_) => return None,
    }
    if declaring.len() < 2 {
        return Some(&[]);
    }
    let orders = &s.engine.program.table_extension_order;
    let at = orders.binary_search_by_key(&table, |(t, _)| *t).ok()?;
    let by_file = orders[at].1.as_deref()?;
    declaring.iter().all(|e| by_file.contains(e)).then_some(by_file)
}

/// The place of table extension `ext` in `by_file` ([`extension_places`]); 0 for the one extension of a table.
fn place_in(by_file: &[u32], ext: u32) -> usize {
    by_file.iter().position(|&x| x == ext).unwrap_or(0)
}

impl Session {
    /// A field without `Enabled = false` (corpus:"Probe RowVer FieldActive":
    /// a disabled field is not counted, not listed, not `FieldExist` and not `FieldActive`).
    /// A field with `ObsoleteState = Removed`: RecordRef does not count it, list it or find it
    /// (corpus:"PW Record Misc Probe"/RemovedField_FieldCountExistAndIndex, corpus:"PW Record Misc Probe"/RemovedField_FieldNError, corpus:"PW Record Misc Probe"/RemovedField_RecordFieldNoAndFieldActive, corpus:"PW Record Misc Probe"/GeneralLedgerSetup_Field110_RecordRef, BC 27.5).
    pub(crate) fn field_removed(&self, t: &TableDef, pos: usize) -> bool {
        self.field_obsolete_state_is(t, pos, "Removed")
    }

    /// Whether the field at `pos` declares `ObsoleteState = state` (a field declared Pending is live).
    pub(crate) fn field_obsolete_state_is(&self, t: &TableDef, pos: usize, state: &str) -> bool {
        self.field_property(t, pos, "ObsoleteState")
            .is_some_and(|v| v.trim().eq_ignore_ascii_case(state))
    }

    pub(crate) fn field_enabled(&self, t: &TableDef, pos: usize) -> bool {
        self.field_property(t, pos, "Enabled")
            .is_none_or(|v| !v.trim().eq_ignore_ascii_case("false"))
    }

    pub(crate) fn ref_op(&mut self, id: &str, recv: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
        let id = if id == "RecordRef.GetTableVariant#1" {
            self.variant_refs.get_table = true;
            "RecordRef.GetTable#1"
        } else {
            id
        };
        let (id, setrange) = crate::setrange_convert::catalog_id(id);
        let Some(sig) = catalog().by_id(id) else {
            return unsupported(format!("builtin {id}"));
        };
        let lib: Lib = match recv {
            Some(Value::Library(_, l)) => l.clone(),
            other => return unsupported(format!("{id} on {}", other.describe())),
        };
        match sig.receiver.as_str() {
            "RecordRef" => {
                let measured = self.recordref_not_open_measured(id, &sig.name, &lib.borrow(), args);
                match measured {
                    Some(e) => Err(e),
                    None => self.recordref_op(&sig.name, &lib, args),
                }
            }
            "FieldRef" => {
                if let Some(e) = self.fieldref_never_assigned_filter(&sig.name, &lib.borrow(), args, setrange) {
                    return Err(e);
                }
                self.fieldref_arg_values(&sig.name, &lib, args)?;
                if let (LibraryValue::FieldRef(rec, pos), true) = (&*lib.borrow(), reads_for_field(&sig.name)) {
                    self.held_options_into_field(rec, *pos, sig.name == "SetRange", args)?;
                }
                if matches!(sig.name.as_str(), "SetRange" | "SetFilter") {
                    self.fieldref_setrange_convert(&sig.name, &lib, args, setrange)?;
                }
                let written = self.fieldref_op(&sig.name, &lib, args);
                // A filter written through a FieldRef is a write of the record behind it (the page's filter reading counts writes).
                if let (true, LibraryValue::FieldRef(rec, _)) =
                    (matches!(sig.name.as_str(), "SetRange" | "SetFilter"), &*lib.borrow())
                {
                    rec.borrow_mut().filter_generation.bump();
                }
                written
            }
            "KeyRef" => self.keyref_op(&sig.name, &lib, args),
            "DataTransfer" => self.datatransfer_op(&sig.name, &lib, args),
            // GetRecord answers a new RecordRef on the RecordId's table with the primary key set and
            // nothing else loaded; the row need not exist; a null RecordId raises (recordref/
            // corpus:"Probe RecordId GetRecord").
            "RecordId" if sig.name == "GetRecord" => {
                let (table, key) = match &*lib.borrow() {
                    LibraryValue::RecordId { table, key, .. } => (*table, key.clone()),
                    LibraryValue::RecordIdNoTable(_) => {
                        return unsupported(
                            "RecordId.GetRecord of a RecordId of a table number no table has (not pinned)",
                        );
                    }
                    _ => return Err(record_not_open()),
                };
                let Value::Record(rec) = self.default_value(&RtType::Record(table, false)) else {
                    return unsupported("record buffer for RecordId.GetRecord");
                };
                let t = self.table(&rec)?;
                for (&p, v) in t.keys[0].iter().zip(key) {
                    rec.borrow_mut().fields[p] = v;
                }
                Ok(handle("RecordRef", LibraryValue::RecordRef(rec)))
            }
            "RecordId" => match (&*lib.borrow(), sig.name.as_str()) {
                (LibraryValue::RecordId { table_no, .. }, "TableNo") => Ok(Value::Integer(*table_no as i32)),
                // EvaluateRecordIdTableNumber.al:139, :158 (corpus PR 1863, `record_id_of_no_table`).
                (LibraryValue::RecordIdNoTable(table_no), "TableNo") => {
                    al_builtins::assumptions::assume(
                        al_builtins::assumptions::Assumption::EvaluateRecordIdUnknownTableNumber,
                    );
                    Ok(Value::Integer(*table_no as i32))
                }
                (LibraryValue::Empty, "TableNo") => Ok(Value::Integer(0)),
                (_, other) => unsupported(format!("RecordId.{other}")),
            },
            other => unsupported(format!("{other} methods")),
        }
    }

    /// The text of a `SetFilter` on a RecordId field, `<table name>: <key values>` as `Format(RecordId)` writes it, alone or after
    /// `<>` (corpus:"LT WC Record Id Filter", al-runner issue 6309): it filters on that RecordId, and `GetFilter` writes it back
    /// (corpus:"LT WC Record Id Filter"/WC_RecordIdFilter_FormatText, corpus:"LT WC Record Id Filter"/WC_RecordIdFilter_PlaceholderAndRange `not equal`). The table is named by
    /// its name, not its caption; a text that names no table raises the evaluate error (corpus:"LT WC Record Id Filter"/WC_RecordIdFilter_FormatText, corpus:"LT WC Record Id Filter"/WC_RecordIdFilter_EmptyAndWrongText);
    /// a two-field key with one value given is accepted and keeps no row (`missing key part`). `None`: another filter text
    /// (operators, wildcards, ranges), read as before.
    pub(crate) fn record_id_filter_text(&mut self, text: &str) -> Result<Option<Result<FilterExpr, String>>, Signal> {
        let (ne, body) = match text.strip_prefix("<>") {
            Some(b) => (true, b),
            None => (false, text),
        };
        if body.trim().is_empty()
            || body.contains(['|', '&', '*', '?', '@', '(', ')', '<', '>', '=', '%', '\''])
            || body.contains("..")
        {
            return Ok(None);
        }
        match self.evaluate_record_id_text(body, 0, false, false) {
            Ok(Some(id)) => {
                let v = handle("RecordId", id);
                Ok(Some(Ok(if ne { FilterExpr::Ne(v) } else { FilterExpr::Eq(v) })))
            }
            Ok(None) if !ne => Ok(Some(Err(format!(
                "{}RecordID\t{}",
                al_builtins::filter::NOT_EVALUATED,
                body.trim()
            )))),
            Ok(None) => {
                unsupported("SetFilter on a RecordId field of `<>` before a text that names no table (not pinned)")
            }
            Err(Signal::Error(_)) => {
                unsupported("SetFilter on a RecordId field of a text whose key value Evaluate rejects (not pinned)")
            }
            Err(e) => Err(e),
        }
    }

    /// `Evaluate(RecordId, text)`: see `al_builtins::evaluate`. A one-field key is pinned; a composite key is an assumption.
    /// `prefix`: a prefix of a table name and the name in quotes name the table (`recordid_table_name`; Evaluate only, a filter
    /// text is not pinned). `into_variable`: Evaluate into a RecordId variable (`Place::Variable`), where a table number names
    /// the table when nothing else does (`table_by_number`) and the key reader takes the shapes measured there
    /// (`evaluate_record_key`).
    pub(crate) fn evaluate_record_id_text(
        &mut self,
        text: &str,
        number: i64,
        prefix: bool,
        into_variable: bool,
    ) -> Result<Option<LibraryValue>, Signal> {
        let (name, key_text) = match text.split_once(':') {
            Some((n, k)) => (n.trim(), Some(k)),
            None => (text.trim(), None),
        };
        let name = if prefix {
            crate::recordid_table_name::unquoted(name)
        } else {
            name
        };
        // `[<namespace>.<name>]` is what Format(RecordId, 0, 9) writes for a table in a namespace, and Evaluate reads it back
        // (`record_id_tables_bracketed`); the same text without the brackets names no table (language/namespaces/
        // corpus:"LT P69 Namespaced Dataitem"/BT_Namespaced_RecordId_Format; corpus:"R7326 RecordId Evaluate 9"/Evaluate9_HandWritten_NamespacePart).
        let qualified = name.strip_prefix('[').and_then(|n| n.strip_suffix(']'));
        let tables: Vec<usize> = match qualified {
            Some(q) => self.record_id_tables_bracketed(q, prefix)?,
            None => self
                .engine
                .program
                .objects
                .heads()
                .iter()
                .enumerate()
                .filter(|(_, o)| o.table.is_some() && o.name.eq_ignore_ascii_case(name))
                .map(|(i, _)| i)
                .collect(),
        };
        // `Table <number>` names the table by its id when no table has that name (corpus:"LT Y14 SM Tests"/Evaluate_RecordId_TextKey_Forms
        // `eval table id`: `Table 91690: a b` reads back `LT Y14 SM Key: a b`, corpus master).
        let tables = match (
            tables.is_empty(),
            qualified,
            name.strip_prefix("Table ").map(str::parse::<u32>),
        ) {
            (true, None, Some(Ok(id))) => self.tables_numbered(id),
            _ => tables,
        };
        let tables = if prefix && tables.is_empty() && qualified.is_none() {
            self.record_id_tables_by_prefix(name)?
        } else {
            tables
        };
        let from_number = into_variable && tables.is_empty() && qualified.is_none();
        let tables = if from_number {
            self.table_by_number(name)
        } else {
            tables
        };
        let object = match tables.as_slice() {
            [] if from_number => return Ok(self.record_id_of_no_table(text, number)),
            [] => return Ok(None),
            [one] => *one,
            _ => return unsupported("Evaluate into a RecordId of a table name that two tables share (not pinned)"),
        };
        if !from_number {
            let reader = match into_variable {
                true => KeyReader::VariableByName,
                false => KeyReader::Place,
            };
            return self.record_id_of_table(object, key_text, number, reader);
        }
        // A table the number names: only a RecordId made is the assumption's; every other answer is main's, which found no
        // table for the text: false, clean, with main's last error. That is `Ok(None)` (too many key values, :488), a
        // `Signal::Error` (a key value the table rejects, EvaluateRecordIdTableNumber.al:140 `97413: abc`,
        // EvaluateRecordIdTableNumberReaders.al:422-476) and a `Signal::Unsupported` (a quote not closed, :489, :518; a key
        // shape `evaluate_record_key` refuses; a table of an app not compiled). Every other signal is raised.
        // A key text `recordid_key_values` measures keeps the error of a value it rejects (format-evaluate/
        // EvaluateRecordIdKeyErrors.al:71-535, corpus PR 1877); an error whose text is not measured is main's false. Main
        // rejected it too (false, or raised as a statement), so only a reader of the error sees the new answer: the error
        // carries the mark for its readers (`AlError::read_hits`).
        let measured = self.measured_key_text_of(object, key_text, number);
        match self.record_id_of_table(object, key_text, number, KeyReader::VariableByNumber) {
            Ok(Some(id)) => {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::EvaluateRecordIdTableNumber);
                Ok(Some(id))
            }
            Err(Signal::Error(mut e)) if measured && !al_builtins::native::text_unpinned(&e) => {
                e.read_hits = e
                    .read_hits
                    .with(al_builtins::assumptions::Assumption::EvaluateRecordIdTableNumber);
                Err(Signal::Error(e))
            }
            Ok(None) | Err(Signal::Error(_) | Signal::Unsupported(..)) => Ok(None),
            Err(other) => Err(other),
        }
    }

    /// Whether `measured_key_values` reads the key text `key_text` of the table with object index `object` with format number
    /// `number` (the text after the colon, one blank after it dropped, as `record_id_of_table` reads it).
    fn measured_key_text_of(&self, object: usize, key_text: Option<&str>, number: i64) -> bool {
        let Some(k) = key_text
            .map(|k| k.strip_prefix(' ').unwrap_or(k))
            .filter(|k| !k.is_empty())
        else {
            return false;
        };
        let compiled = !self.engine.program.objects[object].uncompiled;
        compiled
            && (self.engine.tables.get(object))
                .is_some_and(|t| t.as_ref().is_some_and(|t| self.measured_key_text(t, k, number)))
    }

    /// The RecordId of the table with object index `object` and the key `key_text` reads, for `evaluate_record_id_text`;
    /// `None` when the key is rejected. `reader`: see `evaluate_record_key`.
    fn record_id_of_table(
        &mut self,
        object: usize,
        key_text: Option<&str>,
        number: i64,
        reader: KeyReader,
    ) -> Result<Option<LibraryValue>, Signal> {
        let o = &self.engine.program.objects[object];
        if o.uncompiled {
            return unsupported("Evaluate into a RecordId of a table of an app that is not compiled");
        }
        let table_no = crate::object_ids::declared_id(o.id)?;
        let table_name = o.name.clone();
        let key = match key_text {
            None => Vec::new(),
            Some(k) => {
                let k = k.strip_prefix(' ').unwrap_or(k);
                let Some(t) = self.engine.tables.get(object).cloned().flatten() else {
                    return unsupported("Evaluate into a RecordId of a table without a compiled schema");
                };
                // No values after the colon: a RecordId with no key (corpus:"LT EVR Tests":
                // Evaluate_WrongNumberOfValues `noValues`, a two-field key; corpus:"LT Y14 SM Tests"/Evaluate_RecordId_TextKey_Forms `eval empty key`,
                // a one-field Text key, corpus master).
                if k.is_empty() {
                    Vec::new()
                } else {
                    match self.evaluate_record_key(&t, k, number, reader)? {
                        Some(v) => v,
                        None => return Ok(None),
                    }
                }
            }
        };
        Ok(Some(LibraryValue::RecordId {
            table: object as u32,
            table_no,
            name: table_name,
            key,
        }))
    }

    /// The open record of a RecordRef method that is no early arm of `recordref_op_inner`, past the by-value view gate
    /// (`records/by_value_view.rs` `by_value_ref_runs`). The appended-key gate ran before, at the top of `recordref_op_inner`.
    fn open_ref_by_value(&self, lib: &Lib, method: &str) -> Result<Rec, Signal> {
        let rec = Self::open_ref(lib, &format!("RecordRef.{method}"))?;
        Self::by_value_ref_runs("RecordRef", method, &rec)?;
        self.ref_reads_view("RecordRef", method, &rec);
        Ok(rec)
    }

    /// The appended-key gate (`records/appended_key.rs`) for the buffer a RecordRef or a user-name FieldRef holds. It is the
    /// first line of `recordref_op` and of `user_name_fieldref_op` (`fieldref_op` returns into it first), before any early arm returns: a gate after an early return never sees
    /// that arm's method (recurring-findings item 43). The other refs reach it where their buffer is bound (`fieldref_op`).
    fn appended_key_ref_gate(&self, kind: &str, method: &str, lib: &Lib) -> Result<(), Signal> {
        let rec = match &*lib.borrow() {
            LibraryValue::RecordRef(r) | LibraryValue::UserNameFieldRef { rec: r, .. } => r.clone(),
            _ => return Ok(()),
        };
        self.appended_key_ref_op(kind, method, &rec)
    }

    fn open_ref(lib: &Lib, what: &str) -> Result<Rec, Signal> {
        match &*lib.borrow() {
            LibraryValue::RecordRef(r)
            | LibraryValue::FieldRef(r, _)
            | LibraryValue::KeyFieldRef(r, _)
            | LibraryValue::KeyRef(r, _) => Ok(r.clone()),
            LibraryValue::SystemTable(n) => unsupported(format!(
                "{what} on a RecordRef opened on system table {n} (the platform's system tables are not modelled)"
            )),
            // The methods below raise "The record is not open." on a RecordRef never opened or closed
            // (corpus:"LT RfT Open"/Closed_Errors, corpus:"LT P92 Position"/GetPosition_UnopenedAndNotFound,
            // corpus:"LT P92 Counts"/CountApprox_Unopened, corpus:"LT P92 ReadIsolation"/ReadIsolation_Unopened, P92Fields.al:FieldExist).
            l if not_open(l)
                && what.strip_prefix("RecordRef.").is_some_and(|m| {
                    matches!(
                        m,
                        "Name"
                            | "Caption"
                            | "Count"
                            | "IsEmpty"
                            | "IsTemporary"
                            | "Field"
                            | "Find"
                            | "Insert"
                            | "Modify"
                            | "Delete"
                            | "DeleteAll"
                            | "KeyCount"
                            | "CurrentKeyIndex"
                            | "Init"
                            | "GetView"
                            | "SetView"
                            | "Reset"
                            | "RecordId"
                            | "GetPosition"
                            | "SetPosition"
                            | "CountApprox"
                            | "ReadIsolation"
                            | "FieldExist"
                            // corpus:"LT P92 Counts"/Truncate_Unopened (Truncate_Unopened).
                            | "Truncate"
                            // corpus:"LT P92 SetTable"/SetTable_Unopened (never opened and closed), record/load-fields/
                            // corpus:"LT P81 RecordRef Tables"/SetTable_ClosedRecordRef_Error; corpus:"LT P92 Locking"/RecordLevelLocking_Unopened.
                            | "SetTable"
                            | "RecordLevelLocking"
                            // Never opened, Open(0) and closed (corpus:"LT WC RecordRef Lock Table"/WC_RecordRef_LockTable_NotOpen, corpus:"LT WC RecordRef Lock Table"/WC_RecordRef_LockTable_TableZeroAndClosed), with and without Wait.
                            | "LockTable"
                            // Cleared (corpus:"LT Y70 Probes"/RecordRefIsDirty_Shapes, RecordRefIsDirty_Shapes `after_clear`).
                            | "IsDirty"
                    )
                }) =>
            {
                Err(record_not_open())
            }
            // BC's answer is not pinned by the corpus: the error text, and whether `Get(RecordId)` opens the
            // table of the RecordId (Base Application's Data Type Management does `if not Get(RecID) then
            // Open(RecID.TableNo)`). See docs/probes-needed.md.
            _ => unsupported(format!(
                "{what} on a RecordRef that is not open: BC's error text, and whether Get(RecordId) opens the table of the RecordId, are not pinned (docs/probes-needed.md)"
            )),
        }
    }

    /// The table object with number `no`. A table declared `ObsoleteState = Moved` is not in the runtime app
    /// (metadata/platform-tables/AwTests.al:426-442), so it is never the answer.
    pub(crate) fn table_object(&self, no: i64) -> Option<usize> {
        let no = u32::try_from(no).ok()?;
        self.engine
            .program
            .objects
            .heads()
            .iter()
            .enumerate()
            .position(|(i, o)| o.table.is_some() && o.id == Some(no) && !self.engine.object_facts[i].moved)
    }

    /// The manifest `target` of the app whose code is running now.
    fn caller_target(&self) -> Option<&str> {
        let o = *self.frames.last()?;
        let app = self.engine.program.objects[o].app as usize;
        self.engine.program.apps.get(app)?.target.as_deref()
    }

    /// Whether the only tables with number `no` are declared `ObsoleteState = Moved`.
    fn only_moved_table(&self, no: i64) -> bool {
        u32::try_from(no).is_ok_and(|no| {
            self.engine
                .program
                .objects
                .heads()
                .iter()
                .enumerate()
                .any(|(i, o)| o.table.is_some() && o.id == Some(no) && self.engine.object_facts[i].moved)
        })
    }

    /// `RecordRef.Open(No, Temp, CompanyName)`.
    pub(crate) fn rr_open(&mut self, lib: &Lib, args: &[Value]) -> Result<Value, Signal> {
        // Open on a RecordRef that holds a table raises (corpus:"LT VaT Is Objects"/Is_Record_RecordRef_FieldRef `af137`,
        // after GetTable).
        if matches!(&*lib.borrow(), LibraryValue::RecordRef(_)) {
            return Err(Signal::Error(Box::new(al_builtins::native::AlError {
                message: "The record is already open.".into(),
                code: "RecordAlreadyOpened".into(),
                call_stack: String::new(),
                ..Default::default()
            })));
        }
        // A Text reaches Open(Integer) only in a Variant (the checker picks this overload for one): a text of digits opens
        // that table, a table name raises TypeConversion:Format (misc/lt-open-overloads-collections-isolated/
        // corpus:"LT P107 RecRef Names"/BM_OpenVariantArgument). Other texts (a sign, spaces, a digit first and letters after) are not pinned.
        let no = match args.first() {
            Some(v @ (Value::Text(_) | Value::Code(_))) => {
                let s = al_builtins::native::text_of(v).unwrap_or_default();
                let s = s.as_str();
                if !s.is_empty() && s.len() <= 9 && s.bytes().all(|b| b.is_ascii_digit()) {
                    s.parse::<i64>().unwrap_or_default()
                } else if s.bytes().next().is_some_and(|b| b.is_ascii_alphabetic()) {
                    return Err(crate::transactions::al_error_code(
                        "The expression Variant cannot be type-converted to a Integer value.",
                        "TypeConversion:Format",
                    ));
                } else {
                    return unsupported(format!(
                        "RecordRef.Open of a Variant that holds the text '{s}' (not pinned)"
                    ));
                }
            }
            _ => int_arg(args, 0)?,
        };
        let temp = match args.get(1) {
            Some(v) => ops::truthy(v)?,
            None => false,
        };
        let company = match args.get(2) {
            None => None,
            Some(c) => {
                let name = al_builtins::native::text_of(c).unwrap_or_default();
                match self.resolve_company(&name)? {
                    Some(company) => company,
                    None => return Err(Self::company_missing(&name)),
                }
            }
        };
        self.recordref_open_target_check(no)?;
        let Some(table) = self.table_object(no) else {
            // A moved table: the open fails with AL:MetadataNotFound (AwTests.al:440). Opened by the test method itself, the
            // text names the test runner (corpus:"LT AW Moved Tests"/MovedTable_OwnApp_ReadAndWrite).
            // Opened from a helper or inside a try function it is not pinned.
            if self.only_moved_table(no) {
                if self.in_test_method_itself() {
                    return Err(self.missing_object_from("Table", no, crate::missing_object::TEST_RUNNER_MGT));
                }
                return Err(Signal::Error(Box::new(al_builtins::native::unpinned_text_error(
                    "AL:MetadataNotFound",
                    "the text of RecordRef.Open on a table declared ObsoleteState = Moved (AwTests.al:434-439)",
                ))));
            }
            return match no {
                // :37-62: these system tables open for a Cloud-target app and report their number.
                2_000_000_026 | 2_000_000_187 | 2_000_000_188 => {
                    *lib.borrow_mut() = LibraryValue::SystemTable(no);
                    Ok(Value::Null)
                }
                // corpus:"LT RecordRef Open System"/RecordRef_Open_SystemTables_ByNumber: no
                // table has these numbers (t2000000999, t2000000000); other numbers in the system range are not pinned.
                2_000_000_999 | 2_000_000_000 => Err(self.missing_object("Table", no)),
                n if n >= i64::from(SYSTEM_FIELD_BASE) => unsupported(format!(
                    "RecordRef.Open on system table {n} (whether a Cloud target may open it is not pinned)"
                )),
                // A table of a dependency app that nothing reached is not compiled (ADR-013); BC has it.
                n if self
                    .engine
                    .program
                    .objects
                    .heads()
                    .iter()
                    .any(|o| o.is_shell_of(al_ir::ObjKind::Table) && i64::from(o.id.unwrap_or(0)) == n) =>
                {
                    unsupported(format!(
                        "RecordRef.Open on table {n}, which belongs to a dependency app and was not compiled (no code the workspace reaches uses it)"
                    ))
                }
                // corpus:"Test RecordRef Open Missing"/RecordRef_Open_MissingTable_BareAsserterror_IsCaught, corpus:"Test RecordRef Open Missing"/RecordRef_Open_MissingTable_RaisesObjectDoesNotExist pins both halves; the full
                // text and the code AL:MetadataNotFound: corpus:"Probe RecordRef Contracts"/RecordRef_Open_MissingTable_FullTextShapeAndCode.
                // Table 0 opens nothing and raises nothing (corpus:"LT RfT Open"/Open_InvalidTableNumbers `zero`).
                0 => Ok(Value::Null),
                n => Err(self.missing_object("Table", n)),
            };
        };
        // A table of TableType CRM can only be opened through a registered table connection; with none
        // registered the open fails (session-system/TestCrmTableNoConnectionContracts.al:111-118, BC 27.5).
        // With one registered, what the open does is not pinned. A temporary open needs none: its field walk and FieldExist
        // answer (metadata/platform-tables/FieldTimestampRowTableTypes.al:54-66, :221 on table 5341). Other table types are
        // not pinned.
        let table_type = self.engine.object_facts[table].table_type.as_ref();
        match table_type {
            None | Some(al_ir::TableType::Normal) | Some(al_ir::TableType::Temporary) => {}
            Some(al_ir::TableType::Crm) if temp => {}
            Some(al_ir::TableType::Crm) if !self.table_connections.iter().any(|(kind, _)| *kind == 0) => {
                return Err(crate::transactions::al_error_code(
                    "Table connection  for table type CRM must be registered using RegisterTableConnection or cmdlet New-NAVTableConnection before it can be used.",
                    "Argument",
                ));
            }
            Some(other) => {
                return unsupported(format!(
                    "RecordRef.Open of a table with TableType = {} (a table connection is not modelled)",
                    other.lower()
                ));
            }
        }
        let Value::Record(rec) = self.default_value(&RtType::Record(table as u32, temp)) else {
            return unsupported("record buffer for RecordRef.Open");
        };
        if company.is_some() {
            if temp {
                return unsupported("RecordRef.Open of a temporary record on another company (not pinned)");
            }
            rec.borrow_mut().company = company;
        }
        *lib.borrow_mut() = LibraryValue::RecordRef(rec);
        Ok(Value::Null)
    }

    /// `RecordRef.Get` of the RecordId of table number `n` that no table has (format-evaluate/
    /// EvaluateRecordIdTableNumberReaders.al:139-141, :385, corpus PR 1863; assumption
    /// `evaluate-record-id-unknown-table-number`), on a ref never opened or open on a table (format-evaluate/
    /// RecordRefGetNoTableLastError.al:119-301, corpus PR 1877; assumption `recordref-get-record-id-no-table-error`). The ref
    /// is unchanged. With the result used, in the test, in a procedure and in a try function alike: false, and the last
    /// error is BC's MetadataNotFound text of `n` with code `MetadataNotFound`, no call stack, and the same text for
    /// `GetLastErrorText(true)` (format-evaluate/RecordRefGetNoTableForms.al:92-215, :277-400, :462-585, :647-770);
    /// `GetLastErrorObject` is a NavMetadataNotFoundException whose Message is the text with a CR LF for each backslash
    /// (al-language-onprem-dotnet/dotnet/dotnet-interop/RecordRefGetNoTableErrorObject.al:77-78, :102-103 in a try function,
    /// :157-158, :182-183 from 2000000000). As a statement, under asserterror and in a codeunit `Codeunit.Run` runs alike: the
    /// missing-object error of table `n`, with no call stack and the same text for `GetLastErrorText(true)` (:216-276,
    /// :401-461, :586-646, :771-831), naming the caller [`Session::missing_table_of_record_ref_get`] names (corpus PR 1906,
    /// al-language-onprem-dotnet/dotnet/dotnet-interop/RecordRefGetCallerName.al); its `GetLastErrorObject` is a NavALException
    /// whose Message is the text, on every version (RecordRefGetCallerName.al:160-161, :2150-2151).
    fn rr_get_record_id_no_table(&mut self, lib: &Lib, n: u32) -> Result<Option<Value>, Signal> {
        use al_builtins::native::ExceptionKind;
        assume(Assumption::EvaluateRecordIdUnknownTableNumber);
        assume(Assumption::RecordRefGetRecordIdNoTableError);
        if self.ret_used {
            let message = al_builtins::metadata_not_found::metadata_not_found_text(i64::from(n));
            self.set_last_error_of_builtin(al_builtins::native::AlError {
                exception_message: Some(message.replace('\\', "\r\n")),
                message,
                code: "MetadataNotFound".into(),
                stackless: true,
                origin: al_builtins::native::ErrorOrigin::SameText,
                exception: ExceptionKind::MetadataNotFound,
                ..Default::default()
            });
            return Ok(Some(Value::Boolean(false)));
        }
        let open = !not_open(&lib.borrow());
        Err(self.missing_table_of_record_ref_get(i64::from(n), open))
    }

    /// `RecordRef.Get(RecordId)` where the RecordRef is not open or is open on another table than the RecordId's. Pinned:
    /// a found row opens the RecordRef on the RecordId's table, from a never opened or closed ref and from one open on another table
    /// (corpus:"LT P131 RR Get"/P131_Get_Unopened_ExistingRow, P131_Get_Closed_RecordRef, P131_Get_OpenOnAnotherTable
    /// `A existing`; corpus:"LT P135 RR Get"/P135_Get_RecordId_OtherTable_ThenOwn). A missing row leaves a ref that was
    /// not open closed, answering No (P131_Get_Unopened_MissingRow, P135 `get deleted`) or, with the result unused, raising "does not
    /// exist" (P131_Get_Unopened_ResultUnused `missing`). A blank RecordId answers No and changes nothing (P131_Get_EmptyRecordId).
    /// Returns `None` when the ref is open on the RecordId's table (the ordinary Get applies).
    fn rr_get_record_id(&mut self, lib: &Lib, args: &[Value]) -> Result<Option<Value>, Signal> {
        let id = match args.first() {
            Some(Value::Library(_, l)) => match &*l.borrow() {
                LibraryValue::RecordId { table, key, .. } => Some((*table, key.clone())),
                LibraryValue::Empty => None,
                LibraryValue::RecordIdNoTable(n) => return self.rr_get_record_id_no_table(lib, *n),
                other => return unsupported(format!("RecordRef.Get of {}", other.describe())),
            },
            other => return unsupported(format!("RecordRef.Get of {}", other.describe())),
        };
        let current = match &*lib.borrow() {
            LibraryValue::RecordRef(r) => Some(r.clone()),
            l if not_open(l) => None,
            _ => return Ok(None),
        };
        let Some((table, key)) = id else {
            if !self.ret_used {
                // corpus:"LT RG Get RecordId"/Get_BlankRecordId_AsStatement: the table with the ID 0 does not exist; it has no
                // call stack and the same text for GetLastErrorText(true), on a ref never opened and on one open on a table,
                // under asserterror and in a codeunit Codeunit.Run runs (format-evaluate/RecordRefGetNoTableLastError.al:343;
                // RecordRefGetNoTableForms.al:952-1010, corpus PR 1877).
                return Err(self.missing_table_of_record_ref_get(0, false));
            }
            // With the result used it sets no last error (RecordRefGetNoTableForms.al:832-951).
            return Ok(Some(Value::Boolean(false)));
        };
        if let Some(cur) = &current {
            if cur.borrow().table == table {
                return Ok(None);
            }
            let c = cur.borrow();
            // The filters of the ref are gone with the table it leaves (corpus:"LT RG Get RecordId"/Get_RecordIdOfAnotherTable);
            // marks and a temporary table are not pinned.
            if c.temporary || c.marked_only || !c.marks.is_empty() {
                return unsupported(
                    "RecordRef.Get of a RecordId of another table on a ref with marks or a temporary table (not pinned)",
                );
            }
        }
        let Value::Record(rec) = self.default_value(&RtType::Record(table, false)) else {
            return unsupported("record buffer for RecordRef.Get");
        };
        let t = self.table(&rec)?;
        self.tenant_media_recordref_get_check(&t, &rec)?;
        let mut a = key;
        let found = self.recordref_get(&rec, &mut a)?;
        match found {
            Value::Boolean(true) => {
                self.recordref_get_of_field_row(&t, &rec);
                *lib.borrow_mut() = LibraryValue::RecordRef(rec);
                Ok(Some(found))
            }
            Value::Boolean(false) if current.is_none() || self.ret_used => Ok(Some(found)),
            _ => unsupported("RecordRef.Get of a missing row of another table than the open one (not pinned)"),
        }
    }

    /// `RecordRef.Get(RecordId)` on a ref open on the RecordId's table: the Get of the row the RecordId names.
    fn rr_get_own_table(&mut self, t: &TableDef, rec: &Rec, args: &[Value]) -> Result<Value, Signal> {
        let key = match args.first() {
            Some(Value::Library(_, l)) => match &*l.borrow() {
                LibraryValue::RecordId { table, key, .. } if *table == t.object => key.clone(),
                LibraryValue::RecordId { .. } => {
                    return unsupported("RecordRef.Get of a RecordId of another table (error text not pinned yet)");
                }
                other => return unsupported(format!("RecordRef.Get of {}", other.describe())),
            },
            other => return unsupported(format!("RecordRef.Get of {}", other.describe())),
        };
        // The ref fetches the whole row whatever SetLoadFields asked for, and the Record form does not
        // (record/load-fields/Y87RecordRefLoadFields.al codeunit 94656 Ref_SetLoadFieldsNameThenGet and
        // Ref_SetLoadFieldsCntThenGet `YesYesYesYesYesYes` against Rec_SetLoadFieldsNameThenGet `YesYesNoYesYesYes`;
        // corpus:"W4 Platform Tests"/PartialRecords_RecordRefLoadFields `recref_loaded_txt` Yes). What a later fetch loads is not pinned: the
        // request is kept for it.
        // A RecordId with fewer values than the key: the omitted fields it may hold are checked where the Get key is
        // built (`get_key_value.rs`).
        self.record_id_omitted_fields(t, key.len())?;
        self.tenant_media_recordref_get_check(t, rec)?;
        let mut a = key;
        let aside = rec.borrow_mut().load.list.set_aside();
        // RecordRef.Get(RecordId) of an existing row is a denied read like Record.Get (corpus:"LT AE Dependency Reads"
        // `Customer_recref_get_recordid`).
        self.recordref_permission_call();
        let got = self.recordref_get(rec, &mut a);
        rec.borrow_mut().load.list.restore(aside);
        if matches!(got, Ok(Value::Boolean(true))) {
            self.recordref_get_of_field_row(t, rec);
        }
        got
    }

    /// A Field row RecordRef.Get(RecordId) found: Record.Get, Find('=') and RecordRef.Find('=') answer as a Get
    /// (metadata/platform-tables/PlatformMetadataColumnValues.al:753-772); this form is not measured.
    fn recordref_get_of_field_row(&self, t: &TableDef, rec: &Rec) {
        crate::platform::unmeasured_key_read(&self.engine, t, &mut rec.borrow_mut().fields, "RecordRef.Get(RecordId)");
    }

    /// Whether the buffer differs from what the ref last read or wrote (`dirty_base`); a buffer that came from elsewhere
    /// (GetTable, Init) is compared with the row stored under its primary key, or with a fresh buffer when there is none
    /// (corpus:"LT Y70 Probes"/RecordRefIsDirty_Shapes, RecordRefIsDirty_Shapes: after GetTable of a read row No, changed,
    /// Init'd or with only the key set Yes, a key with no stored row Yes, a blank buffer with no stored row No). Stored fields only (a FlowField is not part of the row). On a
    /// partial load a field that was written without being loaded is dirty whatever it holds, and one that was never
    /// loaded is not compared (RecordRefIsDirtyEdges.al:IsDirty_SetLoadFields_*). A value that cannot be compared (a Blob)
    /// is refused: nothing pins it.
    fn rr_is_dirty(&mut self, rec: &Rec, t: &TableDef) -> Result<Value, Signal> {
        let fields = rec.borrow().fields.clone();
        let base = match rec.borrow().dirty_base.clone() {
            Some(b) => b,
            None => {
                self.note_row_code_read();
                let cx = self.cx_for(rec, t)?;
                let pk = t.primary_key(&fields);
                let stored = self
                    .store_for(rec)?
                    .get(&cx, t, &pk)
                    .map_err(|e| Signal::unsupported(format!("{e}")))?;
                match stored {
                    // A row stored again since the record read it: BC compares with what the record read, not with the stored
                    // row (corpus:"LT AS GetTable IsDirty"/StoredRowChangedAfterRead `dirty_unchanged` No), and
                    // the runtime does not keep that; refused.
                    Some(row)
                        if t.fields
                            .iter()
                            .position(|f| f.id == SYSTEM_ROW_VERSION_ID)
                            .is_some_and(|i| {
                                matches!(fields[i], Value::BigInteger(n) if n != 0) && !fields[i].identical(&row[i])
                            }) =>
                    {
                        return unsupported(
                            "RecordRef.IsDirty after GetTable of a record whose row was stored again since it was read (not pinned)",
                        );
                    }
                    Some(mut row) => {
                        // Compared with what the record reads (`sqltime::read_back`).
                        crate::sqltime::read_back(&mut row);
                        row
                    }
                    None => self.initial_fields(t.object as usize).into_vec(),
                }
            }
        };
        let (partial, have, unsure) = {
            let r = rec.borrow();
            match (&r.load.buffer, r.load.partial) {
                (Some(b), true) => (true, b.have.clone(), b.unsure.clone()),
                _ => (
                    false,
                    al_builtins::value::FieldSet::All,
                    al_builtins::value::FieldSet::Of(Vec::new()),
                ),
            }
        };
        for (i, f) in t.fields.iter().enumerate() {
            if !f.stored {
                continue;
            }
            if partial {
                if unsure.contains(i) {
                    return Ok(Value::Boolean(true));
                }
                if !have.contains(i) {
                    continue;
                }
            }
            // A Blob field nothing wrote to on either side is not a change (corpus:"LT AS GetTable IsDirty": ReadUnchanged,
            // ReadChangedAndSetBack, StoredRowChangedAfterRead, NeverRead; corpus:"LT P92 Dirty Ref":
            // IsDirty_FieldChanges, with a Blob field the tests never touch). A Blob with content on either side is not pinned.
            if let (Value::Blob(a), Value::Blob(b)) = (&fields[i], &base[i]) {
                let blank = |x: &al_builtins::stream::BlobRef| {
                    let x = x.borrow();
                    x.bytes.is_empty() && !x.written
                };
                if blank(a) && blank(b) {
                    continue;
                }
            }
            match ops::compare(&fields[i], &base[i]) {
                Ok(std::cmp::Ordering::Equal) => {}
                Ok(_) => return Ok(Value::Boolean(true)),
                Err(_) => {
                    return unsupported(format!(
                        "RecordRef.IsDirty on field {} of a type that cannot be compared (not pinned)",
                        f.name
                    ));
                }
            }
        }
        Ok(Value::Boolean(false))
    }

    /// [`Self::field_not_found`] for `RecordRef.Field(no)`. Below the system fields and not 0 the flag leaves the text
    /// (corpus PR 2462, LTExRaiseSitesExcludeFlag.al `RecRefFieldNotFound_AssertError`: 999, -1 and 999 on a temporary
    /// record).
    fn field_number_not_found(&self, t: &TableDef, no: i64) -> Signal {
        let e = self.field_not_found(t, &no.to_string());
        if no < i64::from(SYSTEM_FIELD_BASE) && no != 0 {
            al_builtins::native::flag_same_text(e)
        } else {
            e
        }
    }

    /// `The supplied field number '<supplied>' cannot be found in the '<table caption>' table.`, code FieldNotFound
    /// (corpus:"LT RfT Meta"/Field_Invalid_Numbers names the table by its caption; corpus:"LT P107 RecRef Names"/P107_FieldByName by a name given as text).
    pub(crate) fn field_not_found(&self, t: &TableDef, supplied: &str) -> Signal {
        crate::transactions::al_error_code(
            &al_builtins::refs::field_not_found_text(supplied, &self.caption(t)),
            "FieldNotFound",
        )
    }

    /// The position of the field the name argument of RecordRef.Field/FieldExist names: matched case-insensitively,
    /// not trimmed, against the field names only (P107RecRefNames.al:25-44, 72-81). Not pinned, so refused: a name that
    /// reaches a removed or disabled field or a system field, and a missing name that could be a system field's.
    fn field_by_name(&self, t: &TableDef, args: &[Value], method: &str) -> Result<Option<usize>, Signal> {
        let Some(name) = args.first().and_then(al_builtins::native::text_of) else {
            return unsupported(format!(
                "RecordRef.{method} with {}",
                args.first().map_or("no argument".to_string(), |a| a.describe())
            ));
        };
        let name = name.as_str();
        match t.fields.iter().position(|f| f.name.eq_ignore_ascii_case(name)) {
            Some(pos) if t.fields[pos].id >= SYSTEM_FIELD_BASE => unsupported(format!(
                "RecordRef.{method}('{name}') of a system field by name (not pinned)"
            )),
            Some(pos) if self.field_removed(t, pos) || !self.field_enabled(t, pos) => unsupported(format!(
                "RecordRef.{method}('{name}') of a removed or disabled field (not pinned)"
            )),
            Some(pos) => Ok(Some(pos)),
            None if name.get(..6).is_some_and(|p| p.eq_ignore_ascii_case("system")) || name.starts_with('$') => {
                unsupported(format!(
                    "RecordRef.{method}('{name}'), a name a system field could have (not pinned)"
                ))
            }
            None => Ok(None),
        }
    }

    pub(crate) fn recordref_op(&mut self, method: &str, lib: &Lib, args: &mut [Value]) -> Result<Value, Signal> {
        // An operation a RecordRef method starts shares no view (`records/xrec_view_to_rec.rs`).
        self.shared_views.ref_op_starts();
        let r = self.recordref_op_gated(method, lib, args);
        self.shared_views.ref_op_ends();
        r
    }

    fn recordref_op_gated(&mut self, method: &str, lib: &Lib, args: &mut [Value]) -> Result<Value, Signal> {
        self.appended_key_ref_gate("RecordRef", method, lib)?;
        // `Close` and `GetTable` work on every RecordRef: they do not tell what this one is on.
        let left = !matches!(method, "Close" | "GetTable") && self.variant_refs.filter_page_left_read(lib);
        let left_argument = (args.iter()).any(
            |a| matches!(a, Value::Library(al_builtins::library_kind::LibraryKind::RecordRef, l) if self.variant_refs.filter_page_left_read(l)),
        );
        if let LibraryValue::RecordRef(rec) = &*lib.borrow() {
            self.mark_key_order(rec.borrow().table, method == "CurrentKeyIndex");
        }
        // A RecordRef on a table whose filter group 1 holds an entry (`group1_sessions.rs`).
        let mut group1 = None;
        if self.global_group1.has_tables()
            && let LibraryValue::RecordRef(rec) = &*lib.borrow()
        {
            let table = rec.borrow().table;
            let op = crate::group1_sessions::Group1Op::RecordRef(method);
            // Only a shared read holds the record for the call: GetTable counts the handles of a row (recordref_variant.rs).
            if let use_ @ crate::group1_sessions::Group1Use::Shared { .. } = self.group1_use(rec, table, op, args)? {
                group1 = Some((rec.clone(), use_));
            }
        }
        let unopened_tried = crate::unopened_refs::open_attempt_on_unopened_ref(method, &lib.borrow());
        let trace = self.relation_field_no_trace_step(method, &lib.borrow(), args);
        let r = match group1 {
            Some((rec, use_)) => self.with_group1(&rec, use_, |s| s.recordref_op_inner(method, lib, args)),
            None => self.recordref_op_inner(method, lib, args),
        };
        if let Ok(result) = &r {
            self.variant_refs
                .filter_page_left_after(method, lib, result, left, left_argument);
        }
        self.relation_field_no_after_recordref_op(trace, method, &lib.borrow(), &r);
        if unopened_tried {
            crate::unopened_refs::after_open_attempt(method, lib, args, &r);
        }
        // What the ref read or wrote is what IsDirty compares with. A read that found nothing leaves the buffer alone.
        let snapshot = match (&r, method) {
            (Ok(Value::Boolean(false)), _) | (Ok(Value::Integer(0)), "Next") => None,
            (
                Ok(_),
                "Open" | "Find" | "FindFirst" | "FindLast" | "FindSet" | "Next" | "Get" | "GetBySystemId" | "Insert"
                | "Modify" | "Rename",
            ) => Some(true),
            (Ok(_), "Init" | "Clear" | "Close" | "GetTable" | "Copy") => Some(false),
            _ => None,
        };
        if let Some(keep) = snapshot {
            if let LibraryValue::RecordRef(rec) = &*lib.borrow() {
                let mut s = rec.borrow_mut();
                s.dirty_base = keep.then(|| s.fields.to_vec());
            }
        }
        r
    }

    /// What `RecordRef.GetTable` refuses or raises for its source record before it looks at the ref.
    fn get_table_source_check(&self, src: &Rec) -> Result<(), Signal> {
        if crate::records::media_key_marked(src) {
            return Err(Signal::unsupported(format!(
                "RecordRef.GetTable of a record {}",
                crate::records::MEDIA_KEY
            )));
        }
        self.copied_crm_record_check(src)
    }

    fn recordref_op_inner(&mut self, method: &str, lib: &Lib, args: &mut [Value]) -> Result<Value, Signal> {
        match method {
            "Open" => return self.rr_open(lib, args),
            "Get" if matches!(args.first(), Some(Value::Library(n, _)) if n.eq_ignore_ascii_case("RecordId")) => {
                if let Some(v) = self.rr_get_record_id(lib, args)? {
                    return Ok(v);
                }
            }
            // Close and Clear leave the ref unusable; closing an unopened ref is harmless. A closed ref is kept apart from one
            // never opened (`unopened_refs.rs`).
            "Close" => {
                crate::unopened_refs::close(lib);
                return Ok(Value::Null);
            }
            // Doc (RecordRef.GetTable): the ref takes the record variable's table, buffer and
            // filters. The corpus pins the other half: the Record is left alone
            // (corpus:"Test RecordRef GetSetTable"/RecordRef_GetTable_FieldValuesAreDefault_NoCopyFromBuffer, corpus:"Test RecordRef GetSetTable"/RecordRef_GetTable_RecordGetByPk_LoadsData).
            // A ref that was never opened takes its table from the record (Assert.RecordIsEmpty does this).
            "GetTable" => {
                let from_variant = std::mem::take(&mut self.variant_refs.get_table);
                if let Some(Value::Record(src)) = args.first() {
                    self.get_table_source_check(src)?;
                }
                let src = match args.first() {
                    // Through a Variant the record keeps its filters and loses its ChangeCompany
                    // (corpus:"LT CW Variant ChangeCompany"/CW_Variant_KeepsOrDropsChangeCompany `variant to recordref`,
                    // corpus:"Probe Chg Company Arm"/ChangeCompany_TriggerCompany_VariantAndInsertIntoEmptyTable_BQ#'variantGetTableCompany' `variantGetTableCompany`).
                    Some(Value::Record(src)) if from_variant => return variant_record_into_ref(self, lib, src),
                    Some(Value::Record(src)) => src.clone(),
                    // A RecordRef as the source (only through a Variant: B.GetTable(A) does not compile, must-not-compile
                    // case 1140): a copy of its table, buffer, filters and current row, not shared afterwards
                    // (corpus:"LT AS RecRef GetTable Ref"). A ref that is not open is a Conversion error and
                    // leaves the target unopened (corpus:"LT AS RecRef GetTable Ref"/FromNotOpen).
                    Some(Value::Library(name, other)) => {
                        self.get_table_ref_source(&lib.borrow(), name, &other.borrow(), from_variant, args.first())?
                    }
                    other => {
                        if from_variant && let Some(e) = self.get_table_variant_not_record(&lib.borrow(), other) {
                            return Err(e);
                        }
                        return unsupported(format!("RecordRef.GetTable of {}", other.describe()));
                    }
                };
                let mut copy = self.gettable_copy(&src, matches!(args.first(), Some(Value::Record(_))))?;
                // A RecordRef copy of Rec in the OnOpenPage of a RunPageLink target holds Rec's view, the link included, and answers
                // as any RecordRef: GetView, SetView, SetFilter, FindFirst (corpus
                // corpus:"LT RSV RunPageLink SetView", RSV_LinkAndView_SameViewOfRecordRef, RSV_LinkAndView_ViewOfACopyWithItsOwnFilter).
                forget_run_page_link_open(&mut copy);
                self.variant_refs
                    .install_get_table_buffer(lib, copy, record_source(from_variant, args))?;
                return Ok(Value::Null);
            }

            // RecordRef.Copy(FromRecordRef [, ShareTable]): the opened target takes the source's buffer, filters, key,
            // direction and current row as Record.Copy does; a target that was never opened raises "The record is
            // not open." (RecordNotOpened); ShareTable is accepted only for two temporary records, which then share
            // the table (types/PWMisc.al:RecordRef_Copy_*, corpus:"W4 RecRef Sort Tests"/RecordRef_Ascending, BC 27.5 and
            // 29.0). A Record as the source: `recordref_copy::copy_source_record`.
            "Copy" => {
                let dst = match &*lib.borrow() {
                    LibraryValue::RecordRef(r) => r.clone(),
                    l if not_open(l) => return Err(record_not_open()),
                    _ => return unsupported("RecordRef.Copy on a RecordRef opened on a system table"),
                };
                let src = match args.first() {
                    Some(Value::Library(_, l)) => match &*l.borrow() {
                        LibraryValue::RecordRef(r) => r.clone(),
                        _ => return unsupported("RecordRef.Copy from a RecordRef that is not open (not pinned)"),
                    },
                    other => crate::recordref_copy::copy_source_record(other, &dst)?,
                };
                Self::by_value_ref_runs("RecordRef", "Copy", &src)?;
                if src.borrow().table != dst.borrow().table {
                    return unsupported("RecordRef.Copy between two tables (not pinned)");
                }
                let t = self.table(&dst)?;
                let mut forwarded = vec![Value::Record(src)];
                forwarded.extend(args.get(1).cloned());
                return self.record_ref_copy(&dst, &t, &forwarded);
            }

            "Number" => match &*lib.borrow() {
                LibraryValue::SystemTable(n) => return Ok(Value::Integer(*n as i32)),
                // A RecordRef never opened is table 0 (corpus branch al-runtime-rs-staging, ae3fe88,
                // corpus:"PX Enum Probe"/RecordRef_GetBySystemId_WithFilters_AndClosedRef).
                l if not_open(l) => return Ok(Value::Integer(0)),
                _ => {}
            },
            // A RecordRef that is not open (never opened, closed, cleared) answers the system field numbers without an error
            // (`unopened_system_field_no`).
            m if let Some(n) = unopened_system_field_no(lib, m) => return Ok(Value::Integer(n)),
            // A RecordRef never opened answers false (corpus:"PX Enum Probe"/RecordRef_GetBySystemId_WithFilters_AndClosedRef); with the result
            // unused nothing pins what it raises.
            "GetBySystemId" if not_open(&lib.borrow()) => {
                return if self.ret_used {
                    Ok(Value::Boolean(false))
                } else {
                    unsupported(
                        "RecordRef.GetBySystemId on a RecordRef that is not open with the result unused: what BC raises is not pinned (docs/probes-needed.md)",
                    )
                };
            }
            // `Get(RecordId)` on a RecordRef never opened opens the table of the RecordId and answers whether the row is
            // there; when it is not, the ref stays closed (Number answers 0) so that Data Type Management's
            // `if not RecRef.Get(RecID) then RecRef.Open(RecID.TableNo)` opens it (misc/lt-probes-needed-4 batch 4:
            // W4 RecRef Get Tests, Get_OnUnopenedRecordRef_ExistingRow and _MissingRow, GetOrOpen_Pattern_OfDataTypeManagement).
            // With the result unused the error of a missing row is not pinned (open_ref refuses).
            "Get" if not_open(&lib.borrow()) && self.ret_used => {
                let table_no = match args.first() {
                    Some(Value::Library(_, l)) => match &*l.borrow() {
                        LibraryValue::RecordId { table_no, .. } => *table_no,
                        _ => return Self::open_ref(lib, "RecordRef.Get").map(|_| Value::Null),
                    },
                    _ => return Self::open_ref(lib, "RecordRef.Get").map(|_| Value::Null),
                };
                return self.get_on_unopened_ref(lib, table_no, args);
            }
            _ => {}
        }
        // Field/FieldExist by name on a RecordRef that is not open: only the number overloads are pinned (corpus:"LT P92 Fields").
        // SetTable(Rec, ShareTable) likewise: only SetTable(Rec) is pinned there (corpus:"LT P92 SetTable"/SetTable_Unopened).
        if not_open(&lib.borrow())
            && (matches!(method, "Field" | "FieldExist")
                && !matches!(args.first(), Some(Value::Integer(_) | Value::BigInteger(_)))
                || method == "SetTable" && args.len() == 2)
        {
            return unsupported(format!(
                "RecordRef.{method} by this overload on a RecordRef that is not open (not pinned)"
            ));
        }
        let rec = self.open_ref_by_value(lib, method)?;
        let t = self.table(&rec)?;
        match method {
            "Number" => Ok(Value::Integer(crate::object_ids::declared_id(
                self.engine.program.objects[t.object as usize].id,
            )? as i32)),
            "Name" => Ok(Value::Text(t.name.clone().into())),
            "Caption" => self.recordref_caption(&t),
            // corpus:"Test RecordRef GetSet"/RecordRef_CurrentCompany_ReturnsNonEmpty, corpus:"Test RecordRef GetSet"/RecordRef_RecordId_InsertedRecord_NonEmpty pins only that it is not empty.
            "CurrentCompany" => Ok(Value::Text(self.current_company_of(&rec).into())),
            "ChangeCompany" => self.change_company(&rec, args),
            "IsTemporary" => Ok(Value::Boolean(rec.borrow().temporary)),
            "HasFilter" => Ok(Value::Boolean(Self::has_filter(&rec))),
            // Pinned: corpus:"LT P107 RecRef Names"/P107_IsDirty and
            // recordref-fieldref/recordref/P92DirtyRef.al:21-95 (a fresh ref, a found row, a written
            // field with the same and with another value, after Modify, after Find, after Init, after Validate).
            "IsDirty" => self.rr_is_dirty(&rec, &t),
            "FilterGroup" => {
                // The getter and the setter for any group are pinned (record/filters/W4Filters.al:RecordRef_FilterGroup_*,
                // corpus:"PW FilterGroup Or Probe"/OrGroup_RecordRef).
                Self::filter_group(&rec, args)
            }
            "GetFilters" => Ok(Value::Text(self.get_filters(&rec, &t, FiltersOf::RecordRef)?.into())),
            "GetView" => {
                let use_names = match args.first() {
                    Some(v) => ops::truthy(v)?,
                    None => true,
                };
                self.get_view(&rec, &t, use_names).map(|s| Value::Text(s.into()))
            }
            "SetView" => {
                let view = al_builtins::native::text_of(args.first().unwrap_or(&Value::Null)).unwrap_or_default();
                self.set_view(&rec, &t, &view)?;
                self.relation_field_no_filter_set(&rec, None);
                Ok(Value::Null)
            }
            "SetLoadFields" | "AddLoadFields" | "AreFieldsLoaded" | "LoadFields" => {
                self.recordref_load_fields(method, &rec, &t, args)
            }
            "SetAutoCalcFields" => self.recordref_set_auto_calc_fields(&rec, &t, args),
            // Doc (RecordRef.Duplicate): a new ref with the same table, buffer and filters, independent of the original.
            "RecordId" => self.record_id(&rec, &t),
            "LockTable" => self.recordref_lock_table(&rec, &t, args),
            "ReadIsolation" => {
                let locked = self.tx.open.locks.lock_tx;
                let r = self.record_meta_op(RecordOp::ReadIsolation, &rec, &t, args);
                self.lock_through_recordref(locked, UnpinnedLock::RecordRefReadIsolation);
                r
            }
            "CountApprox" => {
                self.relation_field_no_recordref_scan(&rec, RecordOp::CountApprox)?;
                self.record_meta_op(RecordOp::CountApprox, &rec, &t, args)
            }
            "ReadConsistency" | "RecordLevelLocking" | "ReadPermission" | "WritePermission" | "SecurityFiltering"
            | "GetPosition" | "SetPosition" | "Ascending" | "SetRecFilter" | "Mark" | "MarkedOnly" | "ClearMarks" => {
                self.record_meta_op(record_method(method), &rec, &t, args)
            }
            // Doc (RecordRef.Get): loads the row a RecordId names; the table must be the ref's own.
            "Get" => self.rr_get_own_table(&t, &rec, args),
            // As Record.GetBySystemId, and a miss with the result unused raises "The <table> does not
            // exist" naming the Guid (corpus:"PX Enum Probe"/RecordRef_GetBySystemId_FoundAndNotFound, corpus:"PX Enum Probe"/RecordRef_GetBySystemId_ResultUnused, corpus:"PX Enum Probe"/RecordRef_GetBySystemId_WithFilters_AndClosedRef).
            "GetBySystemId" => {
                // The same read as Record.GetBySystemId (corpus:"LT AE Dependency Reads" `Customer_getbysystemid_*`).
                self.recordref_get_by_system_id(&rec, &t, args)
            }
            "AddLink" | "DeleteLink" | "DeleteLinks" | "HasLinks" | "CopyLinks" => {
                self.record_links(record_method(method), &rec, &t, args)
            }
            "Duplicate" => self.rr_duplicate(&rec),
            "SystemIdNo" | "SystemCreatedAtNo" | "SystemCreatedByNo" | "SystemModifiedAtNo" | "SystemModifiedByNo" => {
                let field = method.trim_end_matches("No").replace("SystemIdNo", "SystemId");
                match t.fields.iter().find(|f| f.name == field) {
                    Some(f) => Ok(Value::Integer(f.id as i32)),
                    None => unsupported(format!("RecordRef.{method} on a table without {field}")),
                }
            }
            // A RecordRef write inside a TryFunction whose result is used is not pinned in the default mode (only
            // Record.Insert is, corpus:"LT CU Try Tests"). With DisableWriteInsideTryFunctions off it runs as a Record write
            // does, through `record_op` (trywrite-allowed/TryWriteAllowed.al:150-244, the RecRef* tests; al-runner issue 7347).
            "Insert" | "Modify" | "Delete" | "DeleteAll" | "Rename"
                if !self.tx.used_tries.is_empty() && !rec.borrow().temporary && !self.engine.write_in_try_allowed =>
            {
                unsupported(format!(
                    "RecordRef.{method} inside a TryFunction whose result is used (not pinned)"
                ))
            }
            "IsEmpty" | "Count" | "Init" | "Insert" | "Modify" | "Delete" | "DeleteAll" | "Find" | "FindFirst"
            | "FindLast" | "FindSet" | "Next" | "Reset" | "Rename" => {
                // ADR-062: a RecordRef write is checked like a record write (corpus:"LT Y19 Perm Writes" Y19_P6_RecordRef).
                self.recordref_permission_call();
                // A RecordRef.Insert of AL code is queued as a Record's (`insert_buffer.rs`).
                self.recordref_record_op(method, &rec, args)
            }
            // As Record.Truncate: every row the filters select goes, with or without the argument
            // (corpus:"LT P92 Counts"/Truncate_Unfiltered, corpus:"LT P92 Counts"/Truncate_WithFilter, corpus:"LT P92 Counts"/Truncate_WithoutTriggerArgument, Truncate_Unfiltered, Truncate_WithFilter,
            // Truncate_WithoutTriggerArgument).
            "Truncate" => {
                self.recordref_permission_call();
                self.recordref_record_op(method, &rec, args)
            }
            // Field(FieldName): the name is matched case-insensitively and as given, never trimmed, and a caption is not a
            // name; an unknown name raises FieldNotFound with the supplied text
            // (corpus:"LT P107 RecRef Names"/P107_FieldByName).
            "Field" if !matches!(args.first(), Some(Value::Integer(_) | Value::BigInteger(_))) => {
                let pos = self.field_by_name(&t, args, "Field")?;
                match pos {
                    Some(pos) => Ok(handle("FieldRef", LibraryValue::FieldRef(rec, pos))),
                    None => {
                        let name = al_builtins::native::text_of(&args[0]).unwrap_or_default();
                        Err(self.field_not_found(&t, name.as_str()))
                    }
                }
            }
            // FieldExist(FieldName): the same match; a caption, a padded name, a number as text and '' do not exist
            // (corpus:"LT P107 RecRef Names"/P107_FieldExistByName).
            "FieldExist" if !matches!(args.first(), Some(Value::Integer(_) | Value::BigInteger(_))) => {
                Ok(Value::Boolean(self.field_by_name(&t, args, "FieldExist")?.is_some()))
            }
            "Field" => {
                let no = int_arg(args, 0)?;
                if let Some(r) = self.user_name_fieldref_by_number(&t, &rec, no) {
                    return Ok(r);
                }
                match t.fields.iter().position(|f| i64::from(al_field_no(f.id)) == no) {
                    // A removed field raises the obsolete error with its reason (corpus:"PW Record Misc Probe"/RemovedField_FieldNError, corpus:"PW Record Misc Probe"/RemovedField_RecordFieldNoAndFieldActive, corpus:"PW Record Misc Probe"/GeneralLedgerSetup_Field110_RecordRef).
                    Some(pos) if self.field_removed(&t, pos) => {
                        let Some(reason) = self
                            .field_property(&t, pos, "ObsoleteReason")
                            .and_then(|r| crate::recmeta::string_literal(&r))
                        else {
                            return unsupported(format!(
                                "RecordRef.Field({no}) of a removed field without an ObsoleteReason (the text is not pinned)"
                            ));
                        };
                        let table_id =
                            crate::object_ids::declared_id(self.engine.program.objects[t.object as usize].id)?;
                        Err(crate::transactions::al_error_code(
                            &format!(
                                "Field {} ({no}) of table {} ({table_id}) is obsoleted, reason: {reason}",
                                t.fields[pos].name, t.name
                            ),
                            "MetadataObsolete",
                        ))
                    }
                    Some(pos) => Ok(handle("FieldRef", LibraryValue::FieldRef(rec, pos))),
                    // A number no field has: -1, a gap, 99999, the largest Integer and 10000 raise FieldNotFound
                    // (corpus:"LT RfT Meta"/Field_Invalid_Numbers). The rest of the system range is not pinned.
                    None if no < i64::from(SYSTEM_FIELD_BASE) || no == i64::from(i32::MAX) => {
                        Err(self.field_number_not_found(&t, no))
                    }
                    None => unsupported(format!(
                        "RecordRef.Field({no}) on a field {} does not have (error text not pinned yet)",
                        t.name
                    )),
                }
            }
            "FieldExist" => {
                let no = int_arg(args, 0)?;
                // 2000000005 (the rowversion) and the user-name fields 2000000006 to 2000000008 exist on BC 29 for every table
                // kind and not before (corpus:"LT Y80 UN Tests"/Y80_FieldExist_OwnTable, corpus:"LT Y80 UN Tests"/Y80_FieldExist_BaseApplicationTable, corpus:"LT Y80 UN Tests"/Y80_FieldExist_TemporaryAndGetTable, corpus:"LT Y80 UN Tests"/Y80_FieldExist_VirtualAndPlatformTables;
                // corpus:"LT P92 Fields"/FieldExist_ByNumber, `#if BC29PLUS`).
                if (i64::from(SYSTEM_ROW_VERSION_ID)..=i64::from(SYSTEM_ROW_VERSION_ID) + 3).contains(&no) {
                    return Ok(Value::Boolean(
                        self.has(al_version::Gate::PlatformMetadataColumnsFrom29),
                    ));
                }
                // Field 0 (SystemRowVersion) and a disabled field do not exist
                // (record/TestRowVersionFieldNumberFieldActiveContracts.al:73-75, 120-121).
                Ok(Value::Boolean(t.fields.iter().enumerate().any(|(i, f)| {
                    i64::from(f.id) == no
                        && f.id != SYSTEM_ROW_VERSION_ID
                        && self.field_enabled(&t, i)
                        && !self.field_removed(&t, i)
                })))
            }
            "FieldCount" => Ok(Value::Integer(enumerable_fields(self, &t).fields.len() as i32)),
            "FieldIndex" => {
                let i = int_arg(args, 0)?;
                // Index 0 is the timestamp field, number 0, on every major (misc/lt-probes-needed-4/
                // corpus:"LT PnD Removed Field Ref"/FieldByIndex `index0`).
                if i == 0 {
                    if let Some(pos) = t.fields.iter().position(|f| f.id == SYSTEM_ROW_VERSION_ID) {
                        return Ok(handle("FieldRef", LibraryValue::FieldRef(rec, pos)));
                    }
                }
                match enumerable_fields(self, &t).at(&t, i) {
                    Some(pos) => Ok(handle("FieldRef", LibraryValue::FieldRef(rec, pos))),
                    // corpus:"Probe RowVer FieldActive"/FieldActive_FalseForADisabledField_TrueForPendingObsolete.
                    None => {
                        let e = index_out_of_bounds();
                        // The flag: corpus PR 2462, LTExRaiseSitesExcludeFlag.al `RecRefFieldNotFound_AssertError`
                        // `fieldindex_999`; a negative index through assumption `last-error-flag-runtime-errors`.
                        Err(if i != 0 {
                            al_builtins::native::flag_same_text(e)
                        } else {
                            e
                        })
                    }
                }
            }
            "KeyCount" => Ok(Value::Integer(key_count(&self.base_table(&t)) as i32)),
            "CurrentKey" => self.record_meta_op(RecordOp::CurrentKey, &rec, &t, args),
            // corpus:"Probe RecordRef Key Index"/CurrentKeyIndex_NumbersTheKeysAndTheHiddenSystemIdKey, corpus:"Probe RecordRef Key Index"/CurrentKeyIndex_OutsideTheKeys_RaisesKeyNotFound, corpus:"Probe RecordRef Key Index"/CurrentKeyIndex_KeepsTheDirection_AndResetGoesBackToTheFirstKey, corpus:"Probe RecordRef Key Index"/CurrentKeyIndex_AfterGetTable_FollowsTheRecordsCurrentKey, corpus:"Probe RecordRef Key Index"/SeedComposite. Keys number from 1 in
            // declaration order and the hidden SystemId key is last; an index outside them raises
            // DB:KeyNotFound; a current key of fields no declared key starts with reports -1.
            "CurrentKeyIndex" => {
                let bt = self.base_table(&t);
                let base = bt.keys.len();
                if let Some(v) = args.first() {
                    let i = int_arg(std::slice::from_ref(v), 0)?;
                    let count = key_count(&bt) as i64;
                    if i < 1 || i > count || self.current_key_disabled(&bt, &rec, (i - 1) as usize) {
                        return Err(self.current_key_index_error(&bt, &t.name, i, count));
                    }
                    let mut r = rec.borrow_mut();
                    if (i as usize) <= base {
                        r.key = i as usize - 1;
                        r.adhoc = None;
                    } else {
                        let fields = key_fields(&bt, base).expect("a counted key");
                        r.key = base;
                        r.adhoc = Some((base, fields));
                    }
                    return Ok(Value::Integer(i as i32));
                }
                let r = rec.borrow();
                Ok(Value::Integer(match &r.adhoc {
                    _ if r.key < base => self.current_key_number(&bt, &rec, r.key),
                    Some((_, f)) if r.key == base && key_fields(&bt, base).as_ref() == Some(f) => {
                        self.current_system_key_number(&bt)
                    }
                    _ => -1,
                }))
            }
            "KeyIndex" => self.recordref_key_index(rec, &t, args),
            // Doc (RecordRef.SetTable): the record variable takes the ref's buffer and
            // filters. The corpus pins that the Record's old buffer does not flow into the
            // ref (corpus:"Test RecordRef GetSetTable"/RecordRef_SetTable_FieldRef_ReturnsDefault_WithoutFind, corpus:"Test RecordRef GetSetTable"/RecordRef_SetTable_SetRangeFindFirst_LoadsData).
            "SetTable" => self.rr_set_table_counted(&rec, lib, args),
            other => unsupported(format!("RecordRef.{other}")),
        }
    }

    /// `RecordRef.Duplicate`. A duplicate of a temporary RecordRef is temporary and sees the same rows (record/
    /// corpus:"PA RecordRef Contracts"/Duplicate_OfTemporaryRef: `istemporary=Yes count=1`).
    fn rr_duplicate(&self, rec: &Rec) -> Result<Value, Signal> {
        self.copied_crm_record_check(rec)?;
        let mut copy = rec.borrow().clone();
        copy.crm_opened.into_new_record();
        Ok(handle(
            "RecordRef",
            LibraryValue::RecordRef(Rc::new(RefCell::new(copy))),
        ))
    }

    /// `RecordRef.SetTable`: the record variable took the ref's filters and order, a write of both (the page's filter
    /// reading and the part's order reset count writes, `filter_generation`).
    fn rr_set_table_counted(&mut self, rec: &Rec, lib: &Lib, args: &[Value]) -> Result<Value, Signal> {
        let set = self.rr_set_table(rec, lib, args);
        if let Some(Value::Record(dst)) = args.first() {
            let mut d = dst.borrow_mut();
            d.filter_generation.bump();
            d.filter_generation.bump_order();
        }
        set
    }

    /// `RecordRef.SetTable(Rec [, ShareTable])` and `RecordRef.SetTable(Variant)`; after it, whatever it gave, the record of the
    /// RecordRef is a GetTable copy no longer (`blob_transfer::recordref_set_table_ran`).
    fn rr_set_table(&mut self, rec: &Rec, lib: &Lib, args: &[Value]) -> Result<Value, Signal> {
        // FieldRef.Value and FieldRef.Validate write the RecordRef's GetTable copy (`gettable_record_copy`), which no mark
        // names (`Consistent` is a Record method); their write reaches a record variable here.
        if let Some(Value::Record(dst)) = args.first() {
            self.note_write_after_consistent(dst, crate::consistent_marks::BufferWrite::Other);
        }
        let done = self.rr_set_table_into(rec, lib, args);
        crate::blob_transfer::recordref_set_table_ran(rec);
        // A key moved this way is no cell of TempBlobEmptyInsertShare.al (`temp_blob_share::measured_detach`).
        if let Some(Value::Record(dst)) = args.first()
            && let Some(id) = &dst.borrow().temp_id
        {
            id.forget_empty_blob_inserter();
        }
        done
    }

    /// RecordRef.SetTable(Rec) of database records hands the RecordRef's SetLoadFields list to the record, no list included
    /// (assumption `load-fields-set-table-list`: corpus PR 1951 SetTable_NoFullGet_* :548-710); an empty list it hands on is
    /// one a Get after a full Get of the row serves (SetTable_AfterFullGet_*_RecRefClear :430-447, :489-506). A temporary
    /// record and SetTable(Rec, true) keep the record's own list (not measured). Where the list changes it is marked
    /// handed on; every later read of it takes the mark (`al_builtins::load_list::LoadList::request`).
    fn set_table_load_list(s: &al_builtins::value::RecordState, d: &mut al_builtins::value::RecordState, share: bool) {
        if share || s.temporary || d.temporary {
            return;
        }
        d.load.list.hand_on(&s.load.list);
    }

    fn rr_set_table_into(&mut self, rec: &Rec, lib: &Lib, args: &[Value]) -> Result<Value, Signal> {
        // A Variant argument (corpus:"LT WC Set Table Variant"): an empty Variant and a RecordRef in it.
        if args.len() == 1 {
            match args.first() {
                Some(Value::Null) => {
                    // corpus:"LT WC Set Table Variant"/WC_SetTable_EmptyVariant.
                    return Err(crate::recordref_variant::variant_not_initialized());
                }
                Some(Value::Library(name, other)) if name.eq_ignore_ascii_case("RecordRef") => {
                    return self.set_table_into_recordref(rec, lib, other);
                }
                _ => {}
            }
        }
        let Some(Value::Record(dst)) = args.first() else {
            return unsupported(format!("RecordRef.SetTable of {}", args.first().describe()));
        };
        let same_table = rec.borrow().table == dst.borrow().table;
        // Into a record of another table: the error, and the record keeps its buffer
        // (corpus:"LT P81 RecordRef Tables"/SetTable_OtherTable_Error, corpus:"LT P81 RecordRef Tables"/GetTable_OtherTable_ReplacesRecordRef, corpus:"LT P81 RecordRef Tables"/SetTable_ClosedRecordRef_Error, corpus:"LT P81 RecordRef Tables"/SetTable_OpenedOtherTable_Error, SetTable_OtherTable_Error,
        // SetTable_OpenedOtherTable_Error, corpus:"LT P81 RecordRef Tables"/GetTable_Variant_OfOtherTable_ThenSetTable).
        if !same_table {
            return Err(crate::transactions::al_error_code(
                "The table IDs do not match.",
                "TableIdMismatch",
            ));
        }
        // SetTable(Rec, ShareTable) (corpus:"LT P107 RecRef Names"/P107_SetTableShare, corpus:"LT P107 RecRef Names"/P107_SetTableShareTemporary, corpus:"LT P107 RecRef Names"/P107_SetTableWrongTable): another
        // table raises TableIdMismatch whatever ShareTable is (corpus:"LT P107 RecRef Names"/P107_SetTableWrongTable); with ShareTable true two records that are
        // not temporary raise the Copy error and the record keeps its buffer (corpus:"LT P107 RecRef Names"/P107_SetTableShare); two temporary records share
        // the table (corpus:"LT P107 RecRef Names"/P107_SetTableShareTemporary); with false it is SetTable(Rec) (corpus:"LT P107 RecRef Names"/P107_SetTableShare, corpus:"LT P107 RecRef Names"/P107_SetTableShareTemporary). One temporary and one not is
        // not pinned.
        let share = match args.get(1) {
            Some(v) => {
                let (src_temp, dst_temp) = (rec.borrow().temporary, dst.borrow().temporary);
                if src_temp != dst_temp {
                    return unsupported(
                        "RecordRef.SetTable(Rec, ShareTable) between a temporary and a normal record (not pinned)",
                    );
                }
                let share = ops::truthy(v)?;
                if share && !src_temp {
                    return Err(crate::transactions::al_error_code(
                        "The COPY function can only be used with the shareTable argument set to true if both records are temporary.",
                        "Argument",
                    ));
                }
                share
            }
            None => false,
        };
        // The record variable keeps its own rows and its own kind: a temporary RecordRef set into a permanent record leaves it
        // permanent on the table's rows, a permanent one set into a temporary record leaves it temporary and empty of them; only the
        // current record and the filters pass (corpus:"LT SetTblTmp Rows":
        // SetTable_TempIntoPermanent_State, _Insert, _ModifyDelete, _FilteredSource, SetTable_PermanentIntoTemporary_State).
        // The record keeps its own SecurityFiltering, also one a SecurityFiltering(x) call set (al-language/reports/runtime/
        // SFSecurityFilteringFlow.al:236-250, :261-265); ReadIsolation passes, below.
        self.open_crm_record(dst)?;
        if !Rc::ptr_eq(rec, dst) {
            let s = rec.borrow();
            // SetTable does not move the target either (:123-127); GetTable takes the company.
            let mut d = dst.borrow_mut();
            d.field_descending = s.field_descending;
            // The ReadIsolation passes too (corpus:"LT P92 ReadIsolation"/ReadIsolation_FromRecordAndToRecord).
            d.read_isolation = s.read_isolation;
            let before =
                self.replace_record_fields(dst, &mut d, s.fields.clone(), crate::records::WholeWriter::SetTable);
            // The row version comes over with the fields, and the read that gave it or write that gave it (FB5, GB5 and FB5t of corpus PR
            // 2325, open, record/crud/FailedInsertEdgeShapes.al: Get and FindSet; W5 and R1 of corpus PR 2327, open: a RecordRef).
            let entry = s.version_entry.carried(VersionVia::SetTable);
            if entry.0.is_some() && !d.temporary {
                d.version_entry = entry;
            }
            // The Blobs move as `BlobMove::set_table` says.
            if let Some(how) = BlobMove::set_table(args.len(), share) {
                self.move_blobs(s.table as usize, &mut d.fields, Some(&before), how, self.holder(&s))?;
            }
            d.probed_source = crate::blob_transfer::set_table_target(&d, share, self.commits);
            d.filters = s.filters.clone();
            d.key = s.key;
            d.adhoc = s.adhoc.clone();
            d.ascending = s.ascending;
            d.position = s.position.clone();
            d.take_buffer_marks(&s);
            d.load.buffer = s.load.buffer.clone();
            d.load.partial = s.load.partial;
            d.load.write_mark = s.load.write_mark;
            Self::set_table_load_list(&s, &mut d, share);
            // Record.IsDirty of the record compares with what the RecordRef last read or wrote
            // (corpus:"LT Y8 Record Is Dirty Shapes"/Y8_IsDirty_Copies `settable_read_row` No, `settable_changed_row` Yes).
            d.is_dirty_base = match &s.dirty_base {
                Some(base) => al_builtins::value::DirtyBase::Row {
                    base: base.clone(),
                    alt: None,
                    dirty_only: false,
                    stale_store: false,
                },
                None => al_builtins::value::DirtyBase::Unknown(
                    "after RecordRef.SetTable from a RecordRef that did not read or write its buffer (not pinned)",
                ),
            };
            if share {
                d.temp_id = s.temp_id.clone();
            }
        }
        Ok(Value::Null)
    }

    fn keyref_op(&mut self, method: &str, lib: &Lib, args: &mut [Value]) -> Result<Value, Signal> {
        let (rec, k) = match &*lib.borrow() {
            LibraryValue::KeyRef(r, k) => (r.clone(), *k),
            other => {
                if let Some(e) = self.keyref_unassigned_measured(method, other, args) {
                    return Err(e);
                }
                return unsupported(format!("KeyRef.{method} on a KeyRef that was never assigned"));
            }
        };
        self.ref_reads_view("KeyRef", method, &rec);
        let t = self.table(&rec)?;
        match method {
            // A key with Enabled = false is not active (`key_enabled.rs`); every other key is.
            "Active" => Ok(Value::Boolean(self.key_enabled(
                &t,
                k,
                rec.borrow().temporary,
                &KeyUse::Active,
            ))),
            "FieldCount" => Ok(Value::Integer(key_fields(&t, k).map_or(0, |f| f.len()) as i32)),
            "Record" => Ok(handle("RecordRef", LibraryValue::RecordRef(rec))),
            "FieldIndex" => {
                let i = int_arg(args, 0)?;
                match usize::try_from(i - 1)
                    .ok()
                    .and_then(|i| key_fields(&t, k).and_then(|f| f.get(i).copied()))
                {
                    Some(pos) => Ok(handle("FieldRef", LibraryValue::KeyFieldRef(rec, pos))),
                    // corpus:"Test Type System Contracts"/Boolean_AND_FalseLeftOperand_RightOperandThatRaises_StillRaises pins the fragment "Index out of bounds"
                    // (corpus:"Test BC SumIndex Contracts"/KeyRef_FieldIndex_OutOfBounds_Throws pins that it throws).
                    None => Err(Signal::Error(Box::new(AlError {
                        message: "Index out of bounds".into(),
                        code: String::new(),
                        call_stack: String::new(),
                        ..Default::default()
                    }))),
                }
            }
            other => unsupported(format!("KeyRef.{other}")),
        }
    }

    /// FieldRef.SetRange or SetFilter (`method`) with `args` on field `pos` of the record `rec`: the record's method, with
    /// `setfilter_from_fieldref` set for a SetFilter during the call (`records/option_caption_filter.rs`) and cleared after it.
    fn fieldref_filter_op(&mut self, method: &str, rec: &Rec, pos: usize, args: &[Value]) -> Result<Value, Signal> {
        let mut a = vec![Value::Integer(pos as i32)];
        a.extend(args.iter().cloned());
        self.setfilter_from_fieldref = method == "SetFilter";
        let r = self.record_op_from_al(record_method(method), rec, &mut a);
        self.setfilter_from_fieldref = false;
        let r = r?;
        crate::filterpage::ref_wrote_filter(rec, pos);
        self.relation_field_no_filter_set(rec, Some(pos));
        Ok(r)
    }

    /// `FieldRef.Value` read of field `pos` of `rec` (the `None` arm of `fieldref_op`'s Value).
    fn fieldref_value_get(&mut self, rec: &Rec, t: &al_data::TableDef, pos: usize) -> Result<Value, Signal> {
        let field = &t.fields[pos];
        let v = rec.borrow().fields[pos].clone();
        // A column the platform row leaves unknown (its value nothing pins) is refused, naming the table and the field.
        if let Value::Unknown(why) = &v {
            return unsupported(why.to_string());
        }
        self.relation_field_no_fieldref_value(rec, pos)?;
        self.note_fieldref_read_of_queue(rec, t, pos);
        // A coverage Test ID read by number: no pinned shape (platform::coverage_test_id_refusal).
        if !rec.borrow().temporary && self.is_coverage_test_id(t, field.id) {
            return unsupported(al_builtins::platform::coverage_test_id_refusal(
                "FieldRef.Value of the Test ID",
            ));
        }
        let order = {
            let r = rec.borrow();
            self.failed_insert_id_read(&r, pos);
            self.install_row_order(r.table, r.temporary, pos, &r.fields)
                .or_else(|| self.restamped_read(&r, pos))
        };
        if let Some(why) = order {
            return unsupported(why);
        }
        // A Blob of a stored row read without CalcFields: a record's own field answers HasValue true and its stream reads
        // nothing (corpus:"Test InOutStream" InOutStream_WriteText_BlobHasValue, corpus:"Test Blob"
        // Blob_Get_WithoutCalcFields_InStreamReadsEmpty), and the value FieldRef.Value hands out is an empty Blob:
        // HasValue No, Length 0, an empty text (Format `*`), after Get + RecordRef.GetTable and after RecordRef.Open + FindFirst
        // (corpus:"LT RfT Values"/QP_Blob_GetTable_ValueWithoutCalcFields, QP_Blob_OpenFind_ValueWithoutCalcFields).
        // Microsoft's Temp Blob Impl.FromFieldRef relies on it (it asks HasValue, then CalcField).
        if let Value::Blob(b) = &v {
            let unloaded = {
                let buf = b.borrow();
                !buf.loaded && !buf.bytes.is_empty() && !buf.temp_row
            };
            if unloaded {
                return Ok(Value::Blob(al_builtins::stream::unread_content_blob()));
            }
        }
        // A read loads a field the partial buffer left out (corpus:"LT RecRef IsDirty Edges"/IsDirty_SetLoadFields_ReadUnloadedThenCompare).
        if rec.borrow().load.partial {
            rec.borrow_mut().load.touch(pos);
        }
        let v = match (v, self.members_of_field(t, pos)) {
            (Value::Option(o, _), Ok(Some((false, members)))) => Value::Option(o, member_captions(&members)),
            (v, _) => v,
        };
        Ok(self.fieldref_option_value(v, t, pos))
    }

    /// `v`, what `FieldRef.Value` reads from the field at `pos` of `t`: the value of an Option field without OptionCaptionML
    /// carries its field, so that a reader shows the caption in the language in force at the read
    /// (`al_builtins::conv::option_field_variant`).
    fn fieldref_option_value(&self, v: Value, t: &al_data::TableDef, pos: usize) -> Value {
        let table = self.engine.program.objects[t.object as usize].id;
        let numbers = table.and_then(|n| Some((i32::try_from(n).ok()?, i32::try_from(t.fields[pos].id).ok()?)));
        match (v, numbers) {
            (Value::Option(ordinal, members), Some((table, field)))
                if matches!(t.fields[pos].ty, RtType::Option(_))
                    && self.field_property(t, pos, "OptionCaptionML").is_none() =>
            {
                Value::CaptionedOption(Box::new(CaptionedOption {
                    ordinal,
                    members,
                    table,
                    field,
                    source: OptionSource::FieldRef {
                        language: al_builtins::format::FormatCtx::language(self),
                    },
                }))
            }
            (v, _) => v,
        }
    }

    fn fieldref_op(&mut self, method: &str, lib: &Lib, args: &mut [Value]) -> Result<Value, Signal> {
        // How this call's value was written. Taken here, before any trigger runs, so that a write a trigger makes does not
        // read it.
        let written = self.written_arg.take();
        if !matches!(
            &*lib.borrow(),
            LibraryValue::FieldRef(..) | LibraryValue::KeyFieldRef(..)
        ) {
            for a in args.iter_mut() {
                *a = option_field_variant::read(std::mem::replace(a, Value::Null), false);
            }
        }
        if matches!(&*lib.borrow(), LibraryValue::UserNameFieldRef { .. }) {
            return self.user_name_fieldref_op(method, lib, args);
        }
        let (rec, pos, written) = match &*lib.borrow() {
            LibraryValue::FieldRef(r, p) => (r.clone(), *p, written),
            // A FieldRef of `KeyRef.FieldIndex` given a typed Boolean is not measured: written as any other value.
            LibraryValue::KeyFieldRef(r, p) => (
                r.clone(),
                *p,
                written.filter(|w| !matches!(w, WrittenArg::FieldRefBoolean)),
            ),
            // Name, Number, Value(), Type, Length and Record raise on a FieldRef that was never assigned
            // (corpus:"PS FieldRef Probe" UnassignedFieldRef_Members).
            _ if matches!(method, "Name" | "Number" | "Type" | "Length" | "Record")
                || (method == "Value" && args.is_empty()) =>
            {
                let e = fieldref_not_initialized();
                // The flag: corpus PR 2462, LTExRaiseSitesExcludeFlag.al `FieldRefUninit_AssertError`.
                let measured = fieldref_unassigned(&lib.borrow()) && matches!(method, "Name" | "Value");
                return Err(if measured {
                    al_builtins::native::flag_same_text(e)
                } else {
                    e
                });
            }
            l if fieldref_unassigned(l) && unassigned_member_with_args_measured(method, args) => {
                return Err(fieldref_not_initialized());
            }
            _ => {
                return unsupported(format!(
                    "FieldRef.{method} on a FieldRef that was never assigned: what BC does (an error, or a no-op) is not pinned (docs/probes-needed.md)"
                ));
            }
        };
        let t = self.table(&rec)?;
        let field = &t.fields[pos];
        Self::by_value_fieldref_runs(
            method,
            matches!(field.ty, RtType::Library(al_builtins::library_kind::LibraryKind::Blob)),
            &rec,
        )?;
        self.ref_reads_view("FieldRef", method, &rec);
        self.appended_key_ref_op("FieldRef", method, &rec)?;
        match method {
            "Value" => match args.first() {
                // An Option field reads with its OptionCaption, which Format shows (corpus:"LT RfT Write"/Init_ClearsFields
                // `after_opt` = Erste, recordref/lt-refs/RfTValue*.al:Value_Get_Defaults).
                None => self.fieldref_value_get(&rec, &t, pos),
                Some(v) => {
                    // A Text or Code field takes the caption of a held Option, any other field its ordinal.
                    let v = &match &field.ty {
                        RtType::Text(_) | RtType::Code(_) => option_field_variant::read_text(self, v.clone()),
                        _ => option_field_variant::read(v.clone(), false),
                    };
                    // Assigning Value does not run OnValidate (that is `Validate`). An Enum value goes into a Text or Code field as its caption
                    // (Code in upper case): corpus:"LT Enum To Text FieldRef"/FieldRefValue_EnumToTextField_PerMember,
                    // FieldRefValue_EnumToCodeField. A number goes in as its Format text; one longer than the field raises and leaves
                    // the field as it was (corpus:"LT NumTxt Format"/FieldRefSetValue_NumberOnCodeAndText_Result, FieldRefSetValue_NumberOnCodeAndText_Result).
                    // A BigInteger beyond Integer into an Option or an Enum field raises Overflow, where an assignment to a
                    // variable raises TypeConversion (corpus:"LT BigInt To Option"/QO_Variant_ToOptionFieldRef_Value
                    // QO_Variant_ToOptionFieldRef_Value, corpus:"LT BigInt To Option"/QO_Variant_ToEnumFieldRef_Value).
                    if let Value::BigInteger(n) = v {
                        if i32::try_from(*n).is_err() && matches!(field.ty, RtType::Option(_) | RtType::Enum(_)) {
                            return al_builtins::native::raise(
                                "Arithmetic operation resulted in an overflow.",
                                "AL:Overflow",
                            );
                        }
                    }
                    // A text into a TableFilter field raises, whatever the text, and the field keeps its value: from BC 28 the Evaluate
                    // error with code Evaluate:Argument, before `The supplied value is not valid.` with code Argument
                    // (corpus:"W4 Platform Tests" TableFilterField_SetFromText: a WHERE text, `Id: 1` and the empty text;
                    // TableFilterEvaluate_StoredValue `roundtrip_fieldref`: the text Format gives back).
                    if let (Value::Text(s) | Value::Code(s), RtType::Library(k)) = (v, &field.ty) {
                        if k.as_str() == "TableFilter" {
                            return if self.has(al_version::Gate::TableFilterEvaluateError) {
                                al_builtins::native::raise(
                                    format!("The value \"{}\" can't be evaluated into type TableFilter.", s.as_str()),
                                    "Evaluate:Argument",
                                )
                            } else {
                                al_builtins::native::raise("The supplied value is not valid.", "Argument")
                            };
                        }
                    }
                    if let Some(f) = self.engine.program.objects[t.object as usize]
                        .table
                        .as_ref()
                        .and_then(|s| s.fields.get(pos))
                    {
                        crate::recmeta::tdd_fits(f, v)?;
                    }
                    let v = self.fieldref_value_into(&rec, &t, pos, &field.ty, v, written)?;
                    if let Value::Decimal(d) = &v {
                        self.decimal_field_range(&rec, pos, *d, ops::FieldWrite::FieldRefValue)?;
                    }
                    let mut r = rec.borrow_mut();
                    let kind = || self.blob_field_kind(t.object as usize, pos);
                    let v = crate::blob_transfer::moved(
                        Some(&r.fields[pos]),
                        v,
                        BlobMove::FieldRefValue,
                        Holder::Other,
                        kind,
                    )?;
                    crate::platform::assumed_value::al_write(&mut r.fields, pos, v);
                    crate::partial::note_buffer_write(&mut r);
                    if r.load.partial {
                        r.load.written(pos);
                    }
                    Ok(Value::Null)
                }
            },
            "Number" => Ok(Value::Integer(al_field_no(field.id))),
            // SystemId is `$systemId` and the rowversion `timestamp` to a FieldRef (record/
            // TestRowVersionFieldNumberFieldActiveContracts.al:70-72, 82-84).
            "Name" if field.id == SYSTEM_FIELD_BASE => Ok(Value::Text("$systemId".into())),
            "Name" if field.id == SYSTEM_ROW_VERSION_ID => Ok(Value::Text("timestamp".into())),
            "Name" => Ok(Value::Text(field.name.clone().into())),
            "Caption" => self
                .field_caption_checked(&t, pos, Some(&rec))
                .map(|s| Value::Text(s.into())),
            "Type" => self.field_type(&t, pos),
            "Class" => {
                let class = self
                    .field_property(&t, pos, "FieldClass")
                    .unwrap_or_default()
                    .trim()
                    .to_ascii_lowercase();
                let ord = match class.as_str() {
                    "flowfield" => 1,
                    "flowfilter" => 2,
                    "" | "normal" => 0,
                    other => return unsupported(format!("FieldClass `{other}`")),
                };
                let m = al_builtins::sysenum::option_members("FieldClass").expect("known");
                Ok(Value::Option(ord, m.into()))
            }
            "Relation" => self.field_relation(&rec, &t, pos).map(Value::Integer),
            "GetFilter" => self.field_filter_text(&rec, pos).map(|s| Value::Text(s.into())),
            // corpus:"LT RfT Field Filters"/GetRangeMinMax (GetRangeMinMax); the rules are the Record ones.
            "GetRangeMin" | "GetRangeMax" => {
                let op = if method == "GetRangeMin" {
                    RecordOp::GetRangeMin
                } else {
                    RecordOp::GetRangeMax
                };
                self.record_meta_op(op, &rec, &t, &mut [Value::Integer(pos as i32)])
            }
            "Record" => Ok(handle("RecordRef", LibraryValue::RecordRef(rec))),
            // corpus:"Test Relation Target NS Scope"/RelationScope_SameNamespace_FlowField_CountsTheLocalTable. Record.CalcFields raises a pinned
            // error for a field that is not a FlowField (corpus:"CalcFields Field Class Tests");
            // whether FieldRef.CalcField says the same is not pinned, so it is refused.
            "CalcField" => {
                // FieldRef.CalcField of a Blob of a row read without CalcFields loads the blob, as Record.CalcFields
                // does (corpus:"LT AS FieldRef CalcField"/Blob_ReadWithoutCalcFields_ThenCalcField).
                let blob = self.engine.program.objects[t.object as usize]
                    .table
                    .as_ref()
                    .is_some_and(|s| {
                        matches!(
                            s.fields[pos].ty,
                            RtType::Library(al_builtins::library_kind::LibraryKind::Blob)
                        )
                    });
                let stored = !blob
                    && self.engine.program.objects[t.object as usize]
                        .table
                        .as_ref()
                        .is_some_and(|s| s.fields[pos].stored || s.fields[pos].flow_filter);
                if stored {
                    if !self.field_ref_calc_field_of_normal_measured(t.object as usize, pos) {
                        return unsupported("FieldRef.CalcField of a field that is not a FlowField (not pinned)");
                    }
                    assume(Assumption::LastErrorFlagRuntimeErrors);
                }
                self.field_ref_calc_with_no_company(&rec, &t, pos)?;
                // A page background task's repeated FieldRef.CalcField answers from the query cache as Record.CalcFields does.
                let read = self.mark_al_record_read(RecordOp::CalcFields, true);
                let r = self.flow_op_asked(
                    RecordOp::CalcFields,
                    &rec,
                    &[Value::Integer(pos as i32)],
                    crate::flowfields::Asked::Other,
                );
                self.unmark_al_record_read(read);
                r
            }
            // FieldRef.CalcSum sums a stored Decimal or Integer field over the rows the RecordRef's filters pass, a field in
            // no SumIndexFields list as well, puts the sum into the field and answers Yes
            // (corpus:"LT FCS CalcSum"/P184_FieldRefCalcSum_Decimal_NoFilter_And_GroupFilter,
            // _Integer_And_TwiceAndEmpty, _DecimalNotInSumIndex). A Text or Code field and a FlowField raise
            // `Cannot calculate a sum of the values in the <field> field in the <table> table because one or more values are not
            // normal numeric fields.` (code DB:Ok; same file P184_FieldRefCalcSum_TextField_Errors, corpus:"LT RfT Field Filters":
            // CalcSum_Variants for a Sum and a Count FlowField). Other types are not pinned.
            "CalcSum" => {
                let (stored, flow_filter, ty) = {
                    let f = &self.engine.program.objects[t.object as usize]
                        .table
                        .as_ref()
                        .expect("table")
                        .fields[pos];
                    (f.stored, f.flow_filter, f.ty.clone())
                };
                let flow_field = !stored && !flow_filter;
                // Pinned for every type of corpus:"LT FCT CalcSum"/CalcSum_NumericTypes, CalcSum_NonNumericTypes: a FlowFilter,
                // Option, Boolean, Date, Time, DateTime, Text and Code field raise too; BigInteger and Duration sum.
                if flow_field
                    || flow_filter
                    || (stored
                        && matches!(
                            ty,
                            RtType::Text(_)
                                | RtType::Code(_)
                                | RtType::Option(..)
                                | RtType::Boolean
                                | RtType::Date
                                | RtType::Time
                                | RtType::DateTime
                        ))
                {
                    return Err(crate::transactions::al_error_code(
                        &format!(
                            "Cannot calculate a sum of the values in the {} field in the {} table because one or more values are not normal numeric fields.",
                            self.field_caption(&t, pos),
                            self.caption(&t)
                        ),
                        "DB:Ok",
                    ));
                }
                if !stored
                    || !matches!(
                        ty,
                        RtType::Decimal | RtType::Integer | RtType::BigInteger | RtType::Duration
                    )
                {
                    return unsupported("FieldRef.CalcSum on a field of another type (not pinned)");
                }
                self.permission_gate_fieldref_calc_sum(&rec)?;
                self.calc_sums(&rec, &[pos])?;
                crate::partial::note_buffer_write(&mut rec.borrow_mut());
                Ok(Value::Boolean(true))
            }
            "Validate" => self.fieldref_validate(&rec, &t, pos, args, written),
            "TestField" | "FieldError" => {
                let mut a = vec![Value::Integer(pos as i32)];
                a.extend(args.iter().cloned());
                self.record_meta_op(record_method(method), &rec, &t, &mut a)
            }
            "IsOptimizedForTextSearch" => Ok(Value::Boolean(
                self.field_property(&t, pos, "OptimizeForTextSearch")
                    .is_some_and(|v| v.trim().eq_ignore_ascii_case("true")),
            )),
            "IsEnum"
            | "EnumValueCount"
            | "GetEnumValueName"
            | "GetEnumValueCaption"
            | "GetEnumValueOrdinal"
            | "GetEnumValueNameFromOrdinalValue"
            | "GetEnumValueCaptionFromOrdinalValue"
            | "OptionCaption"
            | "OptionMembers"
            | "OptionString" => self.enum_metadata(method, &t, pos, args),
            // A field with `Enabled = false` is not active (corpus:"PA RecordRef Contracts"/KeyRef_And_FieldRef_Active).
            "Active" => Ok(Value::Boolean(self.field_enabled(&t, pos))),
            "Length" => crate::fieldref_length::length(&field.ty),
            "SetRange" | "SetFilter" => {
                self.media_fieldref_filter_argument(method, &field.ty, args)?;
                self.fieldref_filter_op(method, &rec, pos, args)
            }
            other => unsupported(format!("FieldRef.{other}")),
        }
    }
}

/// The captions of `members`, in their order, as an Option value holds them.
pub(crate) fn member_captions(members: &[(i32, String, String)]) -> std::sync::Arc<[String]> {
    members.iter().map(|m| m.2.clone()).collect::<Vec<_>>().into()
}

/// Whether `FieldRef.<method>` turns its value into one of the field's type.
fn reads_for_field(method: &str) -> bool {
    matches!(method, "SetRange" | "SetFilter" | "Validate")
}

fn index_out_of_bounds() -> Signal {
    crate::transactions::al_error_code("Index out of bounds.", "IndexOutOfBounds")
}

/// The error of a member called on a FieldRef that holds no field (corpus:"PS FieldRef Probe" UnassignedFieldRef_Members).
pub(crate) fn fieldref_not_initialized() -> Signal {
    Signal::Error(Box::new(AlError {
        message: "Microsoft.Dynamics.Nav.Runtime.NavFieldRef variable not initialized.".into(),
        code: "NotInitialized".into(),
        call_stack: String::new(),
        ..Default::default()
    }))
}

/// The members with arguments measured on a FieldRef that holds no field, both never assigned and after `Clear`. The error names
/// the FieldRef handle the call goes through, so the value of an argument is not part of the shape; the argument types are.
/// - The filter members (corpus:"LT FrU Unassigned Filters"/Unassigned_SetRange_Forms,
///   corpus:"LT FrU Unassigned Filters"/Unassigned_SetFilter_GetFilter_Range, corpus:"LT FrU Unassigned Filters"/Cleared_Filter_Members): SetRange with no argument or one Text, SetFilter with
///   one Text and no placeholder value, GetFilter and GetRangeMin. SetRange with an Integer or two values, SetFilter(''),
///   SetFilter with an Integer value and GetRangeMax were measured only never assigned: `unopened_refs.rs`
///   `fieldref_never_assigned_filter`.
/// - The setter Value(x) and `Value := x`: see [`unassigned_setter_measured`].
fn unassigned_member_with_args_measured(method: &str, args: &[Value]) -> bool {
    match (method, args) {
        ("SetRange" | "GetFilter" | "GetRangeMin", []) => true,
        ("SetRange", [Value::Text(t)]) | ("SetFilter", [Value::Text(t)]) => !t.is_empty(),
        ("Value", [v]) => unassigned_setter_measured(v),
        _ => false,
    }
}

impl Session {
    /// RecordRef.Caption: the measured own-app extension readers.
    fn recordref_caption(&self, t: &TableDef) -> Result<Value, Signal> {
        self.caption_checked(t, crate::translations::CaptionReader::RecordRefCaption)
            .map(|c| Value::Text(c.into()))
    }
}

/// Whether the setter `Value(v)` / `Value := v` on a FieldRef that holds no field raises NotInitialized for the value `v`.
/// - Pinned, a clean pass: an Integer (recordref-fieldref/fieldref/PnD05_UnassignedFieldRef.al:31 Unassigned_ValueSetter `Value(5)`,
///   `Value := 7`; :158 Unassigned_AfterRecordRefFindFoundNothing `Value(5)`; recordref/W4UnassignedFieldRefSetters.al:68 value_assign
///   `Value := 5`; recordref/RfTValues.al:261 Value_Unassigned_FieldRef `Value := 1`) and a non-empty Text (PnD05 :31 `Value('x')`,
///   :158 `Value('abc')`).
/// - Measured by the open probe, a flagged pass (assumption `unassigned-setters`, corpus PR 2015,
///   recordref-fieldref/recordref/P10419UnassignedSetters.al codeunit 58413: Never_Assign and Never_Call for a never assigned
///   FieldRef, Cleared_Assign and Cleared_Call for one assigned and cleared), the same on BC 27.5, 28.5 and 29.0: an empty Text, a
///   Code, a Decimal, a Boolean, a Date, a DateTime, a Guid, an Option and an Enum. A Variant holding an Integer or a Text and a Label
///   reach the call as that Integer or Text. Every other value (a Time, BigInteger, Duration, Byte, Char, a Variant-held Label or
///   option with captions, a list) is not measured and goes on to the refusal.
fn unassigned_setter_measured(v: &Value) -> bool {
    match v {
        Value::Integer(_) => true,
        Value::Text(t) if !t.is_empty() => true,
        Value::Text(_)
        | Value::Code(_)
        | Value::Decimal(_)
        | Value::Boolean(_)
        | Value::Date(..)
        | Value::DateTime(_)
        | Value::Guid(_)
        | Value::Option(..)
        | Value::Enum(..) => al_builtins::assumptions::hit(al_builtins::assumptions::Assumption::UnassignedSetters),
        _ => false,
    }
}

impl Session {
    /// `FieldRef.Type`. An Enum field is an Option field at run time (corpus fieldref/
    /// corpus:"Test FieldRef Enum Kwd Case"/EnumKeywordCase_FieldTypeIsOption_ForEveryCapitalization).
    /// A FieldRef to a user-name system FlowField (SystemCreatedByUserName 2000000005, SystemCreatedByFullName 2000000006,
    /// SystemModifiedByUserName 2000000007, SystemModifiedByFullName 2000000008). Pinned by
    /// corpus:"W6 System Field Stamps"/UserNameSystemFields_NormalAndTemporaryRecord (UserNameSystemFields_NormalAndTemporaryRecord, BC 29): Number, Class
    /// FlowField, Type Text, Length 50 (user name) or 80 (full name), and the value after `CalcField`. On a normal record
    /// the user name fields equal `UserId()` and the full name fields the session user's User."Full Name" (not blank,
    /// not the user name); on a temporary record all four are blank. Everything else is refused: the value before
    /// `CalcField`, a normal record stamped by another user or by no one, and the other FieldRef methods.
    fn user_name_fieldref_op(&mut self, method: &str, lib: &Lib, args: &mut [Value]) -> Result<Value, Signal> {
        self.appended_key_ref_gate("FieldRef", method, lib)?;
        let (rec, no, value) = match &*lib.borrow() {
            LibraryValue::UserNameFieldRef { rec, no, value } => (rec.clone(), *no, value.clone()),
            _ => unreachable!("checked by fieldref_op"),
        };
        let (name, len) = crate::platform::user_name_system_field(no).expect("2000000005 to 2000000008");
        match method {
            "Number" => Ok(Value::Integer(no as i32)),
            "Class" => {
                let m = al_builtins::sysenum::option_members("FieldClass").expect("known");
                Ok(Value::Option(1, m.into()))
            }
            "Type" => {
                let members = al_builtins::sysenum::option_members("FieldType").expect("known");
                let ord = members.iter().position(|m| m == "Text").expect("listed") as i32;
                Ok(Value::Option(ord, members.into()))
            }
            "Length" => Ok(Value::Integer(len)),
            // corpus:"LT Y66 FieldRef Length Types"/Y66_FieldRefLength_SystemFields (BC 29): SystemCreatedByUserName; all four in
            // corpus:"LT Y64 UN Filter Tests"/Y64_UserNameFields_FieldRefGetFilter_NoFilter.
            "Name" if args.is_empty() => Ok(Value::Text(name.into())),
            "CalcField" if args.is_empty() => {
                let v = self.user_name_field_value(&rec, no, name)?;
                if let LibraryValue::UserNameFieldRef { value, .. } = &mut *lib.borrow_mut() {
                    *value = Some(v);
                }
                Ok(Value::Boolean(true))
            }
            // No filter on these fields can be set (SetFilter and SetRange on the FieldRef are refused below, a view that names one
            // is refused in `view_where_field`), so GetFilter is the empty text, as BC gives it with no filter (al-runner issue
            // 6645; corpus branch al-runtime-rs-staging-y64 85d86e7b, corpus:"LT Y64 UN Filter Tests":
            // 85-108).
            "GetFilter" if args.is_empty() => Ok(Value::Text("".into())),
            "Value" if args.is_empty() => match value {
                Some(v) => Ok(Value::Text(v.into())),
                None => unsupported(format!(
                    "FieldRef.Value of {name} before CalcField: what the field holds then is not pinned (docs/probes-needed.md)"
                )),
            },
            other => unsupported(format!(
                "FieldRef.{other} of the user-name system FlowField {name}: only Number, Class, Type, Length, Name, GetFilter, CalcField and Value are pinned (docs/probes-needed.md)"
            )),
        }
    }

    /// BC 29 has the user-name FlowFields at 2000000005-8 (platform/fields.rs `USER_NAME_SYSTEM_FIELDS`). A table whose schema
    /// holds them (`al_sema` `USER_NAME_FIELDS`) answers `RecordRef.Field` like any field; otherwise the FieldRef names the field
    /// by number (see `user_name_fieldref_op`).
    fn user_name_fieldref_by_number(&self, t: &TableDef, rec: &Rec, no: i64) -> Option<Value> {
        if !(2_000_000_005..=2_000_000_008).contains(&no)
            || t.fields.iter().any(|f| i64::from(al_field_no(f.id)) == no)
            || !self.has(al_version::Gate::PlatformMetadataColumnsFrom29)
        {
            return None;
        }
        Some(handle(
            "FieldRef",
            LibraryValue::UserNameFieldRef {
                rec: rec.clone(),
                no: no as u32,
                value: None,
            },
        ))
    }

    /// What `CalcField` puts into a user-name system FlowField of `rec` (see `user_name_fieldref_op`).
    pub(crate) fn user_name_field_value(&mut self, rec: &Rec, no: u32, name: &str) -> Result<String, Signal> {
        // Temporary record: blank (corpus:"W6 System Field Stamps"/UserNameSystemFields_NormalAndTemporaryRecord).
        if rec.borrow().temporary {
            return Ok(String::new());
        }
        let t = self.table(rec)?;
        // 2000000005 and 2000000006 follow SystemCreatedBy (2000000002), 2000000007 and 2000000008 SystemModifiedBy (2000000004).
        let by = if no <= 2_000_000_006 {
            2_000_000_002
        } else {
            2_000_000_004
        };
        let stamped = t
            .fields
            .iter()
            .position(|f| f.id == by)
            .map(|p| rec.borrow().fields[p].clone());
        let sid = self.host.identity.user_security_id();
        if !matches!(stamped, Some(Value::Guid(g)) if g == sid) {
            return unsupported(format!(
                "FieldRef.CalcField of {name} on a row the session user did not stamp: only the session user's own rows are pinned (docs/probes-needed.md)"
            ));
        }
        // The User row of the session user: User Name (field 2) for the user name fields, Full Name (field 3) for the full
        // name fields (corpus:"W6 System Field Stamps"/UserNameSystemFields_NormalAndTemporaryRecord compares them with UserId() and User."Full Name").
        let column = if no % 2 == 1 { 2 } else { 3 };
        match self.table_def(crate::usertable::USER) {
            // The User table is not compiled, so no AL code reached it: the row is the platform seed (platform/seed.rs).
            None => Ok(if column == 2 {
                self.host.identity.user_id()
            } else {
                crate::platform::SESSION_USER_FULL_NAME.to_string()
            }),
            Some(user) => {
                let row = self.store.get(&self.cx, &user, &[Value::Guid(sid)]).ok().flatten();
                let Some(p) = user.fields.iter().position(|f| f.id == column) else {
                    return unsupported(format!(
                        "FieldRef.CalcField of {name}: the User table has no field {column}"
                    ));
                };
                match row.as_ref().map(|r| &r[p]) {
                    Some(Value::Text(s) | Value::Code(s)) => Ok(s.to_string()),
                    _ => unsupported(format!(
                        "FieldRef.CalcField of {name} when the session user's User row is gone: not pinned (docs/probes-needed.md)"
                    )),
                }
            }
        }
    }

    fn field_type(&self, t: &TableDef, pos: usize) -> Result<Value, Signal> {
        let name = match &t.fields[pos].ty {
            RtType::Integer => "Integer",
            RtType::BigInteger => "BigInteger",
            RtType::Decimal => "Decimal",
            RtType::Boolean => "Boolean",
            RtType::Text(_) => "Text",
            RtType::Code(_) => "Code",
            RtType::Date => "Date",
            RtType::Time => "Time",
            RtType::DateTime => "DateTime",
            RtType::Duration => "Duration",
            RtType::Guid => "GUID",
            RtType::DateFormula => "DateFormula",
            RtType::Option(_) | RtType::Enum(_) => "Option",
            // The names are those of corpus:"Probe Platform Options"/FieldRef_Type_TextForEachFieldTypeOfALTUniversal (13 is
            // BLOB) and corpus:"Probe Platform Options"/FieldType_Names_PrintAsTheTypeNames (RecordID, TableFilter, MediaSet name themselves).
            RtType::Library(n) => match n.to_ascii_lowercase().as_str() {
                "blob" => "BLOB",
                "recordid" => "RecordID",
                "tablefilter" => "TableFilter",
                "media" => "Media",
                "mediaset" => "MediaSet",
                _ => return unsupported(format!("FieldRef.Type of a {} field", t.fields[pos].ty.describe())),
            },
            other => return unsupported(format!("FieldRef.Type of a {} field", other.describe())),
        };
        let members = al_builtins::sysenum::option_members("FieldType").expect("known");
        let ord = members.iter().position(|m| m == name).expect("listed") as i32;
        Ok(Value::Option(ord, members.into()))
    }

    /// A field property as written (`OptionCaption`, ...), if declared.
    pub(crate) fn field_property(&self, t: &TableDef, pos: usize, name: &str) -> Option<String> {
        self.engine.program.objects[t.object as usize]
            .table
            .as_ref()?
            .fields
            .get(pos)?
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case(name))
            .map(|(_, v)| v.clone())
    }

    /// Whether the field at `pos` declares neither OptionCaption nor OptionCaptionML, so an Option field shows its member names.
    pub(crate) fn option_without_captions(&self, t: &TableDef, pos: usize) -> bool {
        self.field_property(t, pos, "OptionCaption").is_none()
            && self.field_property(t, pos, "OptionCaptionML").is_none()
    }

    /// The members of an Option or Enum field as (ordinal, name, caption), in declared order.
    pub(crate) fn members_of_field(&self, t: &TableDef, pos: usize) -> Result<Option<FieldMembers>, Signal> {
        self.members_of_field_in(t, pos, None)
    }

    /// [`Self::members_of_field`]; with `session_language`, a field with OptionCaptionML takes the captions of the session
    /// language (corpus:"LT X Table Props Tests"/OptionCaptionML_Field_CaptionPerLanguage, `FieldRef.OptionCaption`), else it is refused: what the
    /// other readers (reports, XMLports, filters, TestField) show for it is not pinned.
    pub(crate) fn members_of_field_in(
        &self,
        t: &TableDef,
        pos: usize,
        read: Option<CaptionRead>,
    ) -> Result<Option<FieldMembers>, Signal> {
        let session_language = read.is_some();
        match &t.fields[pos].ty {
            RtType::Enum(id) => {
                self.note_enum(*id);
                if let Some(why) = self.enum_caption_refusal(*id, None) {
                    return unsupported(why);
                }
                if let Some(why) = self.enum_ml_unpinned(*id, None, "the members of an enum field") {
                    return unsupported(why);
                }
                let o = &self.engine.program.objects[*id as usize];
                let members = o
                    .enum_values
                    .iter()
                    .map(|(ord, name)| {
                        let caption = o
                            .enum_captions
                            .iter()
                            .find(|(c, _)| c == ord)
                            .map_or_else(|| name.clone(), |(_, c)| c.clone());
                        (*ord, name.clone(), caption)
                    })
                    .collect();
                Ok(Some((true, members)))
            }
            RtType::Option(names) => {
                // `FieldRef.OptionCaption` of a plain OptionCaption is the captions in force (assumption
                // `translated-option-fieldref-value-text`, corpus PR 2594 TranslatedOptionCaptionValuesDa.al).
                if let Some(read) = read
                    && let Some(members) = self.captions_in_force_members(t, pos, names, read)
                {
                    return Ok(Some((false, members)));
                }
                // A table field's OptionCaptionML gives the captions of the session language (record/table-properties/
                // corpus:"LT X Table Props Tests"/OptionCaptionML_Field_CaptionPerLanguage).
                let ml = self.field_property(t, pos, "OptionCaptionML");
                // An OptionCaption a translation file of its app could change in the language in force (ADR-053 step 1); FieldRef.
                // OptionCaption reads the file's unit (step 2, `option_caption_translation`).
                let mut translated = None;
                if ml.is_some() || self.field_property(t, pos, "OptionCaption").is_some() {
                    if let Some(why) = self.option_caption_refusal(t, pos) {
                        if !session_language {
                            return unsupported(why);
                        }
                        translated = self
                            .option_caption_translation(t, pos, why)
                            .map_err(Signal::unsupported)?;
                    }
                }
                let captions: Vec<String> = match (ml, self.field_property(t, pos, "OptionCaption")) {
                    (None, Some(_)) if translated.is_some() => {
                        translated.unwrap_or_default().split(',').map(str::to_string).collect()
                    }
                    (Some(ml), _) if session_language => {
                        let language = al_builtins::format::FormatCtx::language(self);
                        al_builtins::format::ml_text_in_language(&ml, language)
                            .map_err(|e| Signal::unsupported(format!("OptionCaptionML {e}")))?
                            .split(',')
                            .map(str::to_string)
                            .collect()
                    }
                    (Some(_), _) => {
                        return unsupported(format!(
                            "OptionCaptionML of option field {} read here (not pinned for this reader)",
                            t.fields[pos].name
                        ));
                    }
                    (None, Some(v)) => match crate::recmeta::string_literal(&v) {
                        Some(list) => list.split(',').map(str::to_string).collect(),
                        None => return unsupported(format!("OptionCaption `{v}`")),
                    },
                    (None, None) => names.to_vec(),
                };
                if captions.len() != names.len() {
                    return unsupported(
                        "an OptionCaption list as long as the OptionMembers list is not what this field has",
                    );
                }
                let members = names
                    .iter()
                    .zip(captions)
                    .enumerate()
                    .map(|(i, (n, c))| (i as i32, n.clone(), c))
                    .collect();
                Ok(Some((false, members)))
            }
            _ => Ok(None),
        }
    }

    /// `IsEnum`, `EnumValueCount`, `GetEnumValue*`, `OptionCaption/Members/String` of a FieldRef.
    /// Corpus: corpus:"FieldRef Enum Ordinal By Index" (index is a 1-based position, out of range
    /// answers -1 / ''), corpus:"Test FieldRef Enum", corpus:"Precompiled Field Opt Caption"/FieldRef_OptionCaption_AnswersTheTableFieldCaption, corpus:"Precompiled Field Opt Caption"/Format_OptionValue_AnswersItsCaption.
    fn enum_metadata(&self, method: &str, t: &TableDef, pos: usize, args: &[Value]) -> Result<Value, Signal> {
        // OptionCaption and OptionMembers of a field with OptionCaptionML are pinned (corpus:"LT X Table Props Tests"/OptionCaptionML_Field_CaptionPerLanguage); the other methods
        // are not.
        let session_language = match method {
            "OptionCaption" => Some(CaptionRead::All),
            "OptionMembers" => Some(CaptionRead::Names),
            _ => None,
        };
        // The translated captions of an Enum field under a da-DK or de-DE file (`enum_field_captions_translated`, its three
        // readers).
        let translated = matches!(
            method,
            "OptionCaption" | "GetEnumValueCaption" | "GetEnumValueCaptionFromOrdinalValue"
        )
        .then(|| self.enum_field_captions_translated(t, pos))
        .flatten();
        let found = match translated {
            Some(members) => Some((true, members)),
            None => self.members_of_field_in(t, pos, session_language)?,
        };
        let Some((is_enum, mut members)) = found else {
            return match method {
                "IsEnum" => Ok(Value::Boolean(false)),
                "EnumValueCount" => Ok(Value::Integer(0)),
                // An empty text, not an error (corpus:"Probe RecordRef Contracts":
                // FieldRef_EnumMetadata_OnEnumOptionAndOtherFields).
                "OptionCaption" | "OptionMembers" | "OptionString" => Ok(Value::Text(String::new().into())),
                other => unsupported(format!("FieldRef.{other} on a field that is neither Option nor Enum")),
            };
        };
        // An Enum or Option value passed for the Integer argument is its ordinal (al-runner issue 7450: recordref-fieldref/
        // corpus:"RRF EnVar Tests"/EnumFieldRefValue_FieldRefEnumMethods_EveryMember and corpus:"RRF EnVar Tests"/EnumVariableInVariant_FieldRefEnumMethods an Enum on the
        // Enum field, corpus:"RRF EnVar Tests"/OptionValueInVariant_OnTheEnumField_Contrast an Option on the Enum field, corpus:"RRF EnVar Tests"/EnumFieldRefValue_OnTheOptionField_Contrast an Enum on the Option field). An Option value by index on an
        // Option field is not pinned and stays refused.
        let ordinal_arg = |args: &[Value], by_index: bool| -> Result<i64, Signal> {
            match args.first() {
                Some(Value::Enum(_, o)) => Ok(i64::from(*o)),
                Some(Value::Option(o, _)) if is_enum || !by_index => Ok(i64::from(*o)),
                _ => int_arg(args, 0),
            }
        };
        // The methods that show the list of an enum, or count in it, see it in BC's order (`enum_list_order.rs`).
        let place = match method {
            "GetEnumValueOrdinal" | "GetEnumValueName" | "GetEnumValueCaption" => {
                Some(usize::try_from(ordinal_arg(args, true)? - 1).unwrap_or(usize::MAX))
            }
            _ => None,
        };
        if let RtType::Enum(id) = &t.fields[pos].ty
            && (place.is_some() || matches!(method, "OptionMembers" | "OptionString" | "OptionCaption"))
        {
            self.enum_list_order(*id, &mut members, |m| m.0, place);
        }
        let at = || place.and_then(|i| members.get(i));
        // GetEnumValue{Caption,Name}FromOrdinalValue of an Option field: an Option value (FieldRef.Value of the field) is the ordinal
        // it holds, and an ordinal the field has no member for answers the number as its caption and an empty name (al-runner issue
        // 5987: corpus:"FieldRef Enum Ordinal By Index" SO_OptionField_ValueAsOrdinalArgument_ReproShape,
        // SO_OptionField_IntegerOrdinalArguments `-1`, `2`, `5`, SO_OptionField_IntegerAssigned `fieldref value 5 caption`).
        // An Enum field answers an Integer ordinal it has no member for the same way (corpus:"RRF EnVar Tests"/IntegerInVariant_OnTheEnumField_Contrast
        // IntegerInVariant_OnTheEnumField_Contrast `integer 7 (no member)`). An Enum or Option value whose ordinal an Enum field
        // lacks, and an Enum value whose ordinal an Option field lacks, are not pinned and stay refused.
        type Member = (i32, String, String);
        let by_ordinal = |args: &[Value]| -> Result<(i64, Option<&Member>), Signal> {
            let o = ordinal_arg(args, false)?;
            let pinned_missing = match args.first() {
                Some(Value::Integer(_)) => true,
                Some(Value::BigInteger(_) | Value::Option(..)) => !is_enum,
                _ => false,
            };
            match members.iter().find(|m| i64::from(m.0) == o) {
                Some(m) => Ok((o, Some(m))),
                None if pinned_missing => Ok((o, None)),
                None => unsupported(format!("{method}({o}) for an ordinal the field does not have")),
            }
        };
        match method {
            "IsEnum" => Ok(Value::Boolean(is_enum)),
            "EnumValueCount" => Ok(Value::Integer(members.len() as i32)),
            "GetEnumValueOrdinal" => Ok(Value::Integer(at().map_or(-1, |m| m.0))),
            "GetEnumValueName" => Ok(Value::Text(at().map(|m| m.1.clone()).unwrap_or_default().into())),
            "GetEnumValueCaption" => Ok(Value::Text(at().map(|m| m.2.clone()).unwrap_or_default().into())),
            "GetEnumValueNameFromOrdinalValue" => Ok(Value::Text(
                by_ordinal(args)?.1.map(|m| m.1.clone()).unwrap_or_default().into(),
            )),
            "GetEnumValueCaptionFromOrdinalValue" => {
                let (o, m) = by_ordinal(args)?;
                Ok(Value::Text(m.map_or_else(|| o.to_string(), |m| m.2.clone()).into()))
            }
            // An Enum field answers the names and the captions of its members like an Option (record/
            // corpus:"PA RecordRef Contracts"/FieldRef_EnumAndOptionInfo).
            "OptionMembers" | "OptionString" => Ok(Value::Text(
                members
                    .iter()
                    .map(|m| m.1.as_str())
                    .collect::<Vec<_>>()
                    .join(",")
                    .into(),
            )),
            "OptionCaption" => Ok(Value::Text(
                members
                    .iter()
                    .map(|m| m.2.as_str())
                    .collect::<Vec<_>>()
                    .join(",")
                    .into(),
            )),
            other => unsupported(format!("FieldRef.{other}")),
        }
    }
}

/// The record method a RecordRef method forwards to; the RecordRef arms that forward are listed by name.
fn record_method(method: &str) -> RecordOp {
    RecordOp::from_name(method).expect("a RecordRef method that forwards to the record")
}

/// `RecordRef.GetTable` of a Variant that holds a record: the RecordRef takes a copy of the record with its filters and without its
/// ChangeCompany (corpus:"LT CW Variant ChangeCompany"/CW_Variant_KeepsOrDropsChangeCompany `variant to recordref`,
/// corpus:"Probe Chg Company Arm"/ChangeCompany_TriggerCompany_VariantAndInsertIntoEmptyTable_BQ#'variantGetTableCompany' `variantGetTableCompany`). Rec of a page an action opened through
/// RunPageLink, handed to a Variant parameter: the RecordRef carries the link filter and answers as any RecordRef: GetFilters, Count,
/// Get of the current row and of a row outside the link (corpus:page:"TP R7138 Order List"/FromVariant, corpus:"TP R7138 Probe"/TP7138_RunPageLinkList_WalkFirstNext_CopyGet `rr[Project Code: P2]
/// n=2;rr.get own O3;rr.get O1 O1`). A by-value copy of that Rec put into a Variant some other way is not pinned.
fn variant_record_into_ref(s: &Session, lib: &Lib, src: &Rc<RefCell<RecordState>>) -> Result<Value, Signal> {
    // A served extension trigger's xRec that corpus PR 1864 reads this way (`records/xrec_operation.rs`).
    if let Some(copy) = s.gettable_xrec_copy(src) {
        *lib.borrow_mut() = LibraryValue::RecordRef(Rc::new(RefCell::new(copy)));
        return Ok(Value::Null);
    }
    let mut copy = gettable_record_copy(s, src)?;
    // Through a Variant the row version's entry is not measured (`check_failed_insert_stale`).
    copy.version_entry.now_via(VersionVia::Cloned);
    match copy.unpinned_buffer {
        Some(crate::records::RUN_PAGE_LINK_VARIANT) => copy.unpinned_buffer = None,
        Some(w @ (crate::records::RUN_PAGE_LINK_COPY | crate::records::RUN_PAGE_LINK_OPEN_COPY)) => {
            return unsupported(format!("RecordRef.GetTable of a Variant that holds {w}"));
        }
        _ => {}
    }
    copy.company = None;
    *lib.borrow_mut() = LibraryValue::RecordRef(Rc::new(RefCell::new(copy)));
    Ok(Value::Null)
}

/// The record a RecordRef takes in `RecordRef.GetTable`, from a Record, a Variant that holds one or a RecordRef: every GetTable
/// copy is made here. Refused while the source carries a mark whose buffer or view must not be copied
/// (`records.rs` `copy_refused_mark`, the same rule as an assignment and `Copy`); the mark of a by-value copy whose view is not
/// pinned goes with the copy (`records/by_value_view.rs` `by_value_view_into_ref`).
pub(crate) fn gettable_record_copy(s: &Session, src: &Rc<RefCell<RecordState>>) -> Result<RecordState, Signal> {
    if let Some(why) = crate::records::copy_refused_mark(src) {
        return unsupported(format!("RecordRef.GetTable of a record: {why}"));
    }
    s.by_value_view_into_ref(src);
    let mut copy = al_builtins::record_into_recordref::recordref_copy(&src.borrow());
    // The ref takes the version as the record had it, carried by the clone (corpus PR 1523,
    // record/crud/TestRecordFailedInsertMovedKey.al:907 R10).
    copy.version_entry.now_via(VersionVia::GetTable);
    s.ref_source_step(&src.borrow(), &mut copy, crate::records::RefStep::GetTable);
    Ok(copy)
}

/// The copy `RecordRef.GetTable` takes holds its own buffer of each Blob the record read from the database without
/// `CalcFields`: a `CalcField` through the ref loads that copy and leaves the record's Blob unloaded
/// (corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_TempBlobToRecord_Modify, `Temp Blob`.FromRecord, 'row after from record').
fn own_unloaded_blobs(copy: &mut al_builtins::value::RecordState) {
    al_builtins::record_into_recordref::own_unloaded_blobs(copy);
}

/// The field numbers a RecordRef that is not open (never opened, closed, cleared) answers without an error: SystemIdNo is
/// 2000000000 (recordref-fieldref/recordref/W4RecordRefGetUnopened.al:178-194, Y30_SystemIdNo_NotOpen), the audit fields 2000000001-2000000004,
/// as when it is open (corpus master ac3499d6, recordref-fieldref/recordref/W4RecordRefGetUnopened.al:317, Y40_SystemAuditFieldNos_NotOpen;
/// BC 27.5/28.5/29.0).
fn unopened_system_field_no(lib: &Lib, method: &str) -> Option<i32> {
    if !not_open(&lib.borrow()) {
        return None;
    }
    match method {
        "SystemIdNo" => Some(2_000_000_000),
        "SystemCreatedAtNo" => Some(2_000_000_001),
        "SystemCreatedByNo" => Some(2_000_000_002),
        "SystemModifiedAtNo" => Some(2_000_000_003),
        "SystemModifiedByNo" => Some(2_000_000_004),
        _ => None,
    }
}
