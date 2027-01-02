//! Whether a table key declared with `Enabled = false` counts as disabled, for the two readers that measure it. The one owner of
//! the answer; entry point: `Session::key_enabled`. Every key and every shape the readers' pins do not measure answers
//! `true` (enabled), as before.
//! - `KeyRef.Active()` (al-runner issue 10789, corpus PR 2224): a disabled key is not active, on stored and temporary records.
//! - `RecordRef.CurrentKeyIndex` (al-runner issue 10800, corpus PR 2224): a disabled key cannot be selected and reads -1.
//! - The unique check of a write (al-runner issues 10796 and 11353, corpus PRs 2226 and 2778): a disabled unique key
//!   refuses nothing on stored rows and still refuses on temporary rows.

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{AlError, Signal};
use al_data::TableDef;

use crate::Session;

type Rec = std::rc::Rc<std::cell::RefCell<al_builtins::value::RecordState>>;

/// Who asks whether a key is enabled.
pub(crate) enum KeyUse {
    /// `KeyRef.Active()` (`refs.rs`, `keyref_op`).
    Active,
    /// `RecordRef.CurrentKeyIndex(i)` and `RecordRef.CurrentKeyIndex()` (`refs.rs`, `recordref_op`).
    CurrentKeyIndex,
    /// The unique check of a write, whatever makes it (a Record or RecordRef method, a trigger form, ModifyAll, a page).
    UniqueCheck,
}

/// Whether a key's properties say `Enabled = false`. For `KeyRef.Active` and `CurrentKeyIndex` the other properties of the
/// key do not change it: a key with `Clustered`, `SQLIndex`, `Unique`, `IncludedFields`, `SumIndexFields`,
/// `MaintainSIFTIndex` or `MaintainSQLIndex` next to it is inactive all the same (corpus PR 2781, assumption
/// `keyref-active-disabled-key`).
fn declared_disabled(props: &[(String, String)]) -> bool {
    props
        .iter()
        .any(|(k, v)| k.eq_ignore_ascii_case("Enabled") && v.trim().eq_ignore_ascii_case("false"))
}

/// Whether the unique check of a write has a measurement for a disabled key with these properties: `Enabled`, `Unique = true`,
/// SumIndexFields, SQLIndex, MaintainSQLIndex, MaintainSIFTIndex, Clustered, IncludedFields, ObsoleteState = Pending and its
/// ObsoleteReason and ObsoleteTag (corpus-pr2778:"LT DKS Disabled Unique Shapes"; SQLIndex: corpus PR 2781; assumption entry
/// disabled-unique-key-write). Next to any other property the write is checked as for an enabled key.
fn unique_write_measured(props: &[(String, String)]) -> bool {
    let value = |p: &(String, String), name: &str, v: &str| {
        p.0.eq_ignore_ascii_case(name) && p.1.trim().eq_ignore_ascii_case(v)
    };
    props.iter().all(|p| {
        [
            "SumIndexFields",
            "SQLIndex",
            "MaintainSQLIndex",
            "MaintainSIFTIndex",
            "Clustered",
            "IncludedFields",
            "ObsoleteReason",
            "ObsoleteTag",
        ]
        .iter()
        .any(|n| p.0.eq_ignore_ascii_case(n))
            || value(p, "Enabled", "false")
            || value(p, "Unique", "true")
            || value(p, "ObsoleteState", "Pending")
    })
}

impl Session {
    /// Whether key `k` of the table `t` is enabled for `who`, on a record that is `temporary` or stored. False only for a
    /// secondary key declared with `Enabled = false` (`declared_disabled`; BC does not compile a disabled primary key, AL0263) and:
    /// - `Active` and `CurrentKeyIndex`: every such key, whoever declares it (the table, an extension of any app, a table of a
    ///   dependency app or of Microsoft) and whatever holds the record (Open, temporary Open, GetTable of a stored or temporary
    ///   Record): corpus-pr2224:"LT KRA Disabled Key Tests", "LT KRA Disabled Key More"/PropertyKeys_Open,
    ///   CurrentKeyIndex_DisabledKey and SetCurrentKey_DisabledKey; the other shapes were measured with a standalone app on a local
    ///   BC (assumption entries keyref-active-disabled-key and disabled-key-current-key-index).
    /// - `UniqueCheck`: every such key of a stored record that has no property outside `unique_write_measured`, whatever its
    ///   fields, the table's other fields, the value and the writing method (corpus-pr2778:"LT DKS Disabled Unique Shapes";
    ///   assumption entry disabled-unique-key-write). A temporary record still refuses
    ///   (corpus-pr2226:"LT DKU Disabled Unique Key", `DisabledKey_Insert_Temporary`).
    pub(crate) fn key_enabled(&self, t: &TableDef, k: usize, temporary: bool, who: &KeyUse) -> bool {
        let object = &self.engine.program.objects[t.object as usize];
        let Some(schema) = object.table.as_ref() else {
            return true;
        };
        let Some(props) = schema.key_props.get(k).filter(|p| k != 0 && declared_disabled(p)) else {
            return true;
        };
        if matches!(who, KeyUse::UniqueCheck) && (temporary || !unique_write_measured(props)) {
            return true;
        }
        assume(match who {
            KeyUse::Active => Assumption::KeyrefActiveDisabledKey,
            KeyUse::CurrentKeyIndex => Assumption::DisabledKeyCurrentKeyIndex,
            KeyUse::UniqueCheck => Assumption::DisabledUniqueKeyWrite,
        });
        false
    }

    /// Whether `RecordRef.CurrentKeyIndex` treats key `k` of the base table `bt` of `rec` as disabled: it cannot be selected and
    /// reads -1 (`KeyUse::CurrentKeyIndex`). False for a position that is no declared key.
    pub(crate) fn current_key_disabled(&self, bt: &TableDef, rec: &Rec, k: usize) -> bool {
        k < bt.keys.len() && !self.key_enabled(bt, k, rec.borrow().temporary, &KeyUse::CurrentKeyIndex)
    }

    /// What `RecordRef.CurrentKeyIndex()` reads for the declared key `k` that is current: -1 when it is disabled, else its
    /// position among the keys `KeyIndex` counts (from 1), or its Key table `No.` (`TableKeys::read_apart`).
    pub(crate) fn current_key_number(&self, bt: &TableDef, rec: &Rec, k: usize) -> i32 {
        if self.current_key_disabled(bt, rec, k) {
            return -1;
        }
        let keys = self.table_keys(bt);
        // Which declared key a Removed one follows, and how many stand before it, can rest on the extensions' order.
        let schema = self.engine.program.objects[bt.object as usize].table.as_ref();
        if schema.is_some_and(|t| t.removed_row_order_assumed && keys.read_rests_on_order(k, t)) {
            assume(Assumption::TableExtensionKeyOrder);
        }
        let Some(number) = keys.read_apart(k) else {
            return k as i32 + 1;
        };
        // Without a Removed key right after it, the number rests on the table having no SystemId key.
        if !keys.removed_next(k) {
            assume(Assumption::KeyTableDeclaredKeyProperties);
        }
        assume(Assumption::RemovedKeyCurrentKeyIndex);
        number
    }

    /// Marks `table-extension-key-order` for a use of the table `object` that rests on it, beside the rows of the Key table
    /// (`platform/fields.rs`): where the order of the extensions' keys is assumed (`ir::Table::key_order_assumed`), a use that
    /// picks or numbers a key (`picks_key`), and every use when the compiler added the primary key: that key decides `Get`, the
    /// duplicate of an `Insert` and the default order.
    pub(crate) fn mark_key_order(&self, object: u32, picks_key: bool) {
        let table = self
            .engine
            .program
            .objects
            .get(object as usize)
            .and_then(|o| o.table.as_ref());
        if table.is_some_and(|t| t.key_order_assumed && (picks_key || t.key_declared_in.first() == Some(&None))) {
            assume(Assumption::TableExtensionKeyOrder);
        }
    }

    /// The first of `keys`, the keys of table `object`, that starts with the fields `wanted`: how a sorting picks its key
    /// (`SetCurrentKey`, `SetView`, `TestFilter.SetCurrentKey`, a request page's view). The order of the keys decides among
    /// several.
    pub(crate) fn first_key_starting_with(&self, object: u32, keys: &[Vec<usize>], wanted: &[usize]) -> Option<usize> {
        self.mark_key_order(object, true);
        keys.iter().position(|k| k.starts_with(wanted))
    }

    /// What `RecordRef.CurrentKeyIndex()` reads while the hidden SystemId key is current: its Key table `No.`
    /// (assumption removed-key-current-key-index). A table without that key reads -1 and does not come here
    /// (`TableKeys::is_system_key`).
    pub(crate) fn current_system_key_number(&self, bt: &TableDef) -> i32 {
        let number = self.table_keys(bt).number(bt.keys.len());
        if number != bt.keys.len() as i32 + 1 {
            assume(Assumption::RemovedKeyCurrentKeyIndex);
        }
        number
    }

    /// The error of `RecordRef.CurrentKeyIndex(i)` for an `i` that selects no key: outside the keys, or a disabled key.
    /// On a table with a Removed key BC raises the array bounds error for an `i` outside, and the overflow error for the
    /// smallest Integer (assumption removed-key-current-key-index). Else KeyNotFound
    /// (corpus:"Probe RecordRef Key Index"/CurrentKeyIndex_OutsideTheKeys_RaisesKeyNotFound), which names a disabled key by
    /// its Key table `No.` (assumption disabled-key-current-key-index).
    pub(crate) fn current_key_index_error(&self, bt: &TableDef, table: &str, i: i64) -> Signal {
        let keys = self.table_keys(bt);
        let inside = usize::try_from(i - 1).ok().filter(|k| keys.fields(*k).is_some());
        let (message, code) = if inside.is_none() && keys.has_removed() {
            assume(Assumption::RemovedKeyCurrentKeyIndex);
            // The smallest Integer overflows where BC subtracts 1 from it.
            let (text, code) = if i == i64::from(i32::MIN) {
                ("Arithmetic operation resulted in an overflow.", "AL:Overflow")
            } else {
                ("Index was outside the bounds of the array.", "AL:IndexOutOfRange")
            };
            (text.to_string(), code)
        } else {
            let no = if let Some(k) = inside {
                let number = i64::from(keys.number(k));
                // The Removed keys counted before it stand there by the extensions' order.
                let schema = self.engine.program.objects[bt.object as usize].table.as_ref();
                if number != i && schema.is_some_and(|t| t.removed_row_order_assumed) {
                    assume(Assumption::TableExtensionKeyOrder);
                }
                number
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
