//! Whether a table key declared with `Enabled = false` counts as disabled, for the two readers that measure it. The one owner of
//! the answer; entry point: `Session::key_enabled`. Every key and every shape the readers' pins do not measure answers
//! `true` (enabled), as before.
//! - `KeyRef.Active()` (al-runner issue 10789, corpus PR 2224): a disabled key is not active, on stored and temporary records.
//! - `RecordRef.CurrentKeyIndex` (al-runner issue 10800, corpus PR 2224): a disabled key cannot be selected and reads -1.
//! - The unique check of a write (al-runner issue 10796, corpus PR 2226): a disabled unique key refuses nothing on stored rows
//!   and still refuses on temporary rows.

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{AlError, Signal};
use al_builtins::value::{RtType, Value};
use al_data::TableDef;

use crate::Session;
use crate::refs::{int_arg, key_fields};

type Rec = std::rc::Rc<std::cell::RefCell<al_builtins::value::RecordState>>;

/// Who asks whether a key is enabled.
pub(crate) enum KeyUse<'a> {
    /// `KeyRef.Active()` (`refs.rs`, `keyref_op`).
    Active,
    /// `RecordRef.CurrentKeyIndex(i)` and `RecordRef.CurrentKeyIndex()` (`recordref_current_key_index`).
    CurrentKeyIndex,
    /// The unique check of a write that stores `row`. `direct`: the write is the Insert or Modify statement of AL code on a
    /// Record variable, without the trigger (`Insert()`, `Modify()`, its result used or not): the form corpus PR 2226 writes.
    /// Every other write (Rename, RecordRef, a run trigger, ModifyAll, a page save) is not `direct`.
    UniqueCheck { direct: bool, row: &'a [Value] },
}

/// Whether a key's properties say `Enabled = false`, next to no property but the ones the probes measure with it
/// (SumIndexFields, Unique, MaintainSQLIndex, MaintainSIFTIndex, Clustered, ObsoleteState = Pending and its ObsoleteReason and
/// ObsoleteTag).
fn declared_disabled(props: &[(String, String)]) -> bool {
    let value = |p: &(String, String), name: &str, v: &str| {
        p.0.eq_ignore_ascii_case(name) && p.1.trim().eq_ignore_ascii_case(v)
    };
    let known = |p: &(String, String)| {
        [
            "SumIndexFields",
            "MaintainSQLIndex",
            "MaintainSIFTIndex",
            "Clustered",
            "ObsoleteReason",
            "ObsoleteTag",
        ]
        .iter()
        .any(|n| p.0.eq_ignore_ascii_case(n))
            || value(p, "Enabled", "false")
            || value(p, "Unique", "true")
            || value(p, "ObsoleteState", "Pending")
    };
    props.iter().any(|p| value(p, "Enabled", "false")) && props.iter().all(known)
}

impl Session {
    /// Whether key `k` of the table `t` is enabled for `who`, on a record that is `temporary` or stored. False only for a
    /// secondary key declared with `Enabled = false` (`declared_disabled`; BC does not compile a disabled primary key, AL0263) and:
    /// - `Active` and `CurrentKeyIndex`: every such key, whoever declares it (the table, an extension of any app, a table of a
    ///   dependency app or of Microsoft) and whatever holds the record (Open, temporary Open, GetTable of a stored or temporary
    ///   Record): corpus-pr2224:"LT KRA Disabled Key Tests", "LT KRA Disabled Key More"/PropertyKeys_Open,
    ///   CurrentKeyIndex_DisabledKey and SetCurrentKey_DisabledKey; the other shapes were measured with a standalone app on a local
    ///   BC (assumption entries keyref-active-disabled-key and disabled-key-current-key-index).
    /// - `UniqueCheck`: the shape of corpus-pr2226:"LT DKU Disabled Unique Key" (tests `DisabledKey_Insert_Stored`,
    ///   `DisabledKey_Modify_Stored`; the temporary tests there measure the enforced key): a secondary key of one Code field with
    ///   the two properties `Enabled = false` and `Unique = true`, declared by a table of an app under test, a non-blank value,
    ///   on a stored record of a table with a Blob field and no AutoIncrement field, written by a direct Insert or Modify.
    pub(crate) fn key_enabled(&self, t: &TableDef, k: usize, temporary: bool, who: &KeyUse) -> bool {
        let object = &self.engine.program.objects[t.object as usize];
        let Some(schema) = object.table.as_ref() else {
            return true;
        };
        let Some(props) = schema.key_props.get(k).filter(|p| k > 0 && declared_disabled(p)) else {
            return true;
        };
        if let KeyUse::UniqueCheck { direct, row } = who {
            let apps = &self.engine.program.apps;
            let measured = props.len() == 2
                && schema.unique_keys.get(k) == Some(&true)
                && *direct
                && !temporary
                && schema.key_declared_in.get(k).copied().flatten() == Some(t.object)
                && apps.get(object.app as usize).map(|a| a.dependency) == Some(false)
                && matches!(t.keys[k].as_slice(), [f] if matches!(t.fields[*f].ty, RtType::Code(_))
                    && matches!(&row[*f], Value::Code(s) if !s.as_str().is_empty()))
                && self.has_blob_field(t)
                && schema.fields.iter().all(|f| !f.auto_increment);
            if !measured {
                return true;
            }
        }
        assume(match who {
            KeyUse::Active => Assumption::KeyrefActiveDisabledKey,
            KeyUse::CurrentKeyIndex => Assumption::DisabledKeyCurrentKeyIndex,
            KeyUse::UniqueCheck { .. } => Assumption::DisabledUniqueKeyWrite,
        });
        false
    }

    /// Whether `RecordRef.CurrentKeyIndex` treats key `k` of the base table `bt` of `rec` as disabled: it cannot be selected and
    /// reads -1 (`KeyUse::CurrentKeyIndex`). False for a position that is no declared key.
    pub(crate) fn current_key_disabled(&self, bt: &TableDef, rec: &Rec, k: usize) -> bool {
        k < bt.keys.len() && !self.key_enabled(bt, k, rec.borrow().temporary, &KeyUse::CurrentKeyIndex)
    }

    /// What `RecordRef.CurrentKeyIndex()` reads for the declared key `k` that is current: -1 when it is disabled, else its
    /// position among the keys `KeyIndex` counts (from 1) when the key declared right after it is not Removed, and its Key
    /// table `No.` when a Removed key follows it or when it is the last key of a table without a SystemId key
    /// (corpus-pr2486:"LT KRN Removed Key Index"/DeclaredKeyIsSelectedAndReadByItsKeyIndex,
    /// corpus-pr2551:"LT RKN Key Numbers"/Stored_Mid; assumption removed-key-current-key-index for every read that is not
    /// the position). Without a Removed key before it the two
    /// numbers are the same.
    pub(crate) fn current_key_number(&self, bt: &TableDef, rec: &Rec, k: usize) -> i32 {
        if self.current_key_disabled(bt, rec, k) {
            return -1;
        }
        let position = k as i32 + 1;
        let number = self.key_table_number(bt, k) as i32;
        let removed_next = self.removed_keys(bt).iter().any(|r| r.before as usize == k + 1);
        let last_of_all = k + 1 == bt.keys.len() && self.system_key(bt).is_none();
        if number == position || !(removed_next || last_of_all) {
            return position;
        }
        if !removed_next {
            self.mark_no_system_key(bt, k as i64 + 2);
        }
        assume(Assumption::RemovedKeyCurrentKeyIndex);
        number
    }

    /// The fields of the hidden SystemId key that follows the declared keys of `bt`. A table with `TableType = Temporary`
    /// has none (runner issue 11191, assumption temporary-table-no-systemid-key): `KeyCount` and `KeyIndex` end at the
    /// declared keys, `CurrentKeyIndex` cannot select it and reads -1 after `SetCurrentKey(SystemId)`, and the Key virtual
    /// table has no `$systemId` row (corpus-pr2486:"LT RKR Removed Key Rows"/RemovedKeyOfATemporaryTable_HasARow). A
    /// caller whose answer differs for that reason marks it (`mark_no_system_key`).
    pub(crate) fn system_key(&self, bt: &TableDef) -> Option<Vec<usize>> {
        let temporary = self.engine.object_facts[bt.object as usize].temporary();
        key_fields(bt, bt.keys.len()).filter(|_| !temporary)
    }

    /// Marks temporary-table-no-systemid-key when an answer reaches key number `i` of `bt` (from 1) and that number would be
    /// the SystemId key on a table of another `TableType`. Every other number reads the same with and without the rule.
    pub(crate) fn mark_no_system_key(&self, bt: &TableDef, i: i64) {
        let past_declared = i == bt.keys.len() as i64 + 1;
        if past_declared && self.engine.object_facts[bt.object as usize].temporary() {
            assume(Assumption::TemporaryTableNoSystemidKey);
        }
    }

    /// The keys `KeyCount` counts: the declared ones and the SystemId key (`system_key`).
    pub(crate) fn key_count(&self, bt: &TableDef) -> usize {
        bt.keys.len() + usize::from(self.system_key(bt).is_some())
    }

    /// The number of the key at position `k` in the Key virtual table (`No.`), which counts the Removed keys declared before
    /// it; `bt.keys.len()` is the hidden SystemId key, after all of them. `CurrentKeyIndex` shows this number in two places:
    /// what it reads for the SystemId key, and the error of a disabled key. A declared key is selected by, and reads here
    /// as, its position among the keys `KeyIndex` counts.
    fn key_table_number(&self, bt: &TableDef, k: usize) -> i64 {
        let before = self.removed_keys(bt).iter().filter(|r| r.before as usize <= k).count();
        (k + 1 + before) as i64
    }

    /// Whether the order of `bt`'s keys rests on assumption `table-extension-key-order` (`ir::Table::key_order_assumed`).
    pub(crate) fn key_order_assumed(&self, bt: &TableDef) -> bool {
        let object = &self.engine.program.objects[bt.object as usize];
        object.table.as_ref().is_some_and(|t| t.key_order_assumed)
    }

    fn removed_keys(&self, bt: &TableDef) -> &[al_ir::RemovedKey] {
        let object = &self.engine.program.objects[bt.object as usize];
        object.table.as_ref().map_or(&[], |t| &t.removed_keys)
    }

    /// `RecordRef.CurrentKeyIndex([i])`: corpus:"Probe RecordRef Key Index"/CurrentKeyIndex_NumbersTheKeysAndTheHiddenSystemIdKey, corpus:"Probe RecordRef Key Index"/CurrentKeyIndex_OutsideTheKeys_RaisesKeyNotFound, corpus:"Probe RecordRef Key Index"/CurrentKeyIndex_KeepsTheDirection_AndResetGoesBackToTheFirstKey, corpus:"Probe RecordRef Key Index"/CurrentKeyIndex_AfterGetTable_FollowsTheRecordsCurrentKey, corpus:"Probe RecordRef Key Index"/SeedComposite. Keys number from 1 in
    /// declaration order and the hidden SystemId key is last; an index outside them raises
    /// DB:KeyNotFound; a current key of fields no declared key starts with reports -1.
    pub(crate) fn recordref_current_key_index(&self, rec: &Rec, t: &TableDef, args: &[Value]) -> Result<Value, Signal> {
        let bt = self.base_table(t);
        let base = bt.keys.len();
        if let Some(v) = args.first() {
            let i = int_arg(std::slice::from_ref(v), 0)?;
            self.mark_no_system_key(&bt, i);
            let count = self.key_count(&bt) as i64;
            if i < 1 || i > count || self.current_key_disabled(&bt, rec, (i - 1) as usize) {
                return Err(self.current_key_index_error(&bt, &t.name, i, count));
            }
            let mut r = rec.borrow_mut();
            if (i as usize) <= base {
                r.key = i as usize - 1;
                r.adhoc = None;
            } else {
                let fields = self.system_key(&bt).expect("a counted key");
                r.key = base;
                r.adhoc = Some((base, fields));
            }
            return Ok(Value::Integer(i as i32));
        }
        let r = rec.borrow();
        Ok(Value::Integer(match &r.adhoc {
            _ if r.key < base => self.current_key_number(&bt, rec, r.key),
            Some((_, f)) if r.key == base && key_fields(&bt, base).as_ref() == Some(f) => {
                self.current_system_key_number(&bt)
            }
            _ => -1,
        }))
    }

    /// What `RecordRef.CurrentKeyIndex()` reads while the SystemId fields are the current key: the SystemId key's Key table
    /// `No.` (assumption removed-key-current-key-index), -1 on a table that has no such key (`system_key`).
    fn current_system_key_number(&self, bt: &TableDef) -> i32 {
        if self.system_key(bt).is_none() {
            self.mark_no_system_key(bt, bt.keys.len() as i64 + 1);
            return -1;
        }
        let number = self.key_table_number(bt, bt.keys.len());
        if number != bt.keys.len() as i64 + 1 {
            assume(Assumption::RemovedKeyCurrentKeyIndex);
        }
        number as i32
    }

    /// The error of `RecordRef.CurrentKeyIndex(i)` for an `i` that selects no key: outside 1..=`count`, or a disabled key.
    /// On a table with a Removed key BC raises the array bounds error for an `i` outside, and the overflow error for the
    /// smallest Integer (assumption removed-key-current-key-index). Else KeyNotFound
    /// (corpus:"Probe RecordRef Key Index"/CurrentKeyIndex_OutsideTheKeys_RaisesKeyNotFound), which names a disabled key by
    /// its Key table `No.` (assumption disabled-key-current-key-index).
    pub(crate) fn current_key_index_error(&self, bt: &TableDef, table: &str, i: i64, count: i64) -> Signal {
        let inside = i >= 1 && i <= count;
        let (message, code) = if !inside && !self.removed_keys(bt).is_empty() {
            assume(Assumption::RemovedKeyCurrentKeyIndex);
            // The smallest Integer overflows where BC subtracts 1 from it.
            let (text, code) = if i == i64::from(i32::MIN) {
                ("Arithmetic operation resulted in an overflow.", "AL:Overflow")
            } else {
                ("Index was outside the bounds of the array.", "AL:IndexOutOfRange")
            };
            (text.to_string(), code)
        } else {
            let no = if inside {
                self.key_table_number(bt, i as usize - 1)
            } else {
                i
            };
            (
                format!("The {table} table does not have an active key at index {no}."),
                "DB:KeyNotFound",
            )
        };
        Signal::Error(Box::new(AlError {
            message,
            code: code.into(),
            call_stack: String::new(),
            ..Default::default()
        }))
    }
}
