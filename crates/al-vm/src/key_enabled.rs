//! Whether a table key declared with `Enabled = false` counts as disabled, for the two readers that measure it. The one owner of
//! the answer; entry point: `Session::key_enabled`. Every key and every shape the readers' pins do not measure answers
//! `true` (enabled), as before.
//! - `KeyRef.Active()` (al-runner issue 10789, corpus PR 2224): a disabled key is not active, on stored and temporary records.
//! - `RecordRef.CurrentKeyIndex` (al-runner issue 10800, corpus PR 2224): a disabled key cannot be selected and reads -1.
//! - The unique check of a write (al-runner issue 10796, corpus PR 2226): a disabled unique key refuses nothing on stored rows
//!   and still refuses on temporary rows.

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::{RtType, Value};
use al_data::TableDef;

use crate::Session;

type Rec = std::rc::Rc<std::cell::RefCell<al_builtins::value::RecordState>>;

/// Who asks whether a key is enabled.
pub(crate) enum KeyUse<'a> {
    /// `KeyRef.Active()` (`refs.rs`, `keyref_op`).
    Active,
    /// `RecordRef.CurrentKeyIndex(i)` and `RecordRef.CurrentKeyIndex()` (`refs.rs`, `recordref_op`).
    CurrentKeyIndex,
    /// The unique check of a write that stores `row`. `direct`: the write is the Insert or Modify statement of AL code on a
    /// Record variable, without the trigger (`Insert()`, `Modify()`, its result used or not): the form corpus PR 2226 writes.
    /// Every other write (Rename, RecordRef, a run trigger, ModifyAll, a page save) is not `direct`.
    UniqueCheck { direct: bool, row: &'a [Value] },
}

/// The properties a key declared with `Enabled = false` has, where a pin measures them.
#[derive(PartialEq)]
enum Disabled {
    /// `Enabled = false` is the only property (corpus-pr2224:"LT KRA Disabled Key Tests").
    Alone,
    /// `Enabled = false` and `SumIndexFields` (corpus-pr2224:"LT KRA Disabled Key More"/PropertyKeys_Open, key 2).
    SumIndexFields,
    /// `Enabled = false` and `Unique = true`, in either order (corpus-pr2224:"LT KRA Disabled Key More"/PropertyKeys_Open, key 3;
    /// corpus-pr2226:"LT DKU Disabled Unique Key").
    Unique,
    /// `Enabled = false` and `ObsoleteState = Pending` with `ObsoleteReason` and `ObsoleteTag` (PropertyKeys_Open, key 4).
    ObsoletePending,
}

impl Disabled {
    /// The kind of a declared key's properties; `None` for an enabled key and for every property set no pin measures.
    fn of(props: &[(String, String)]) -> Option<Disabled> {
        let is = |p: &(String, String), name: &str, value: &str| {
            p.0.eq_ignore_ascii_case(name) && p.1.trim().eq_ignore_ascii_case(value)
        };
        let named = |name: &str| props.iter().any(|(n, _)| n.eq_ignore_ascii_case(name));
        if props.iter().filter(|p| is(p, "Enabled", "false")).count() != 1 {
            return None;
        }
        match props.len() {
            1 => Some(Disabled::Alone),
            2 if named("SumIndexFields") => Some(Disabled::SumIndexFields),
            2 if props.iter().any(|p| is(p, "Unique", "true")) => Some(Disabled::Unique),
            4 if props.iter().any(|p| is(p, "ObsoleteState", "Pending"))
                && named("ObsoleteReason")
                && named("ObsoleteTag") =>
            {
                Some(Disabled::ObsoletePending)
            }
            _ => None,
        }
    }
}

impl Session {
    /// Whether key `k` of the table `t` is enabled for `who`, on a record that is `temporary` or stored. False only for:
    /// - `Active`: the shapes of corpus-pr2224:"LT KRA Disabled Key Tests" (every test, readings `key<i>_active`) and
    ///   corpus-pr2220:"LT FKP Secondary Key Tests"/KeyList: a secondary key (never the primary key) whose only property is
    ///   `Enabled = false`, of one or more fields (`OffKey (Off, Id)`), declared by the table itself or by a table extension of
    ///   the table's own app (`ExtOffKey`, `BaseOffKey`), on any RecordRef (Open, temporary Open, GetTable of a Record or of
    ///   a temporary Record); and the keys of corpus-pr2224:"LT KRA Disabled Key More"/PropertyKeys_Open, declared by the table
    ///   itself, whose properties are `Enabled = false` and one of `SumIndexFields`, `Unique = true`, `ObsoleteState = Pending`
    ///   (with `ObsoleteReason` and `ObsoleteTag`).
    /// - `CurrentKeyIndex`: the key of corpus-pr2224:"LT KRA Disabled Key More"/CurrentKeyIndex_DisabledKey and
    ///   SetCurrentKey_DisabledKey: a secondary key whose only property is `Enabled = false`, declared by the table itself, on a
    ///   stored RecordRef (Open, or GetTable of a stored Record).
    /// - `UniqueCheck`: the shape of corpus-pr2226:"LT DKU Disabled Unique Key" (tests `DisabledKey_Insert_Stored`,
    ///   `DisabledKey_Modify_Stored`; the temporary tests there measure the enforced key): a secondary key of one Code field with
    ///   the two properties `Enabled = false` and `Unique = true`, declared by the table itself, a non-blank value, on a stored
    ///   record of a table with a Blob field and no AutoIncrement field, written by a direct Insert or Modify.
    ///
    /// A disabled key with other properties, a key of a table of a dependency app or of an extension of another app, and every
    /// other key and write keep `true`.
    pub(crate) fn key_enabled(&self, t: &TableDef, k: usize, temporary: bool, who: &KeyUse) -> bool {
        let objects = &self.engine.program.objects;
        let Some(schema) = objects[t.object as usize].table.as_ref() else {
            return true;
        };
        let Some(disabled) = schema.key_props.get(k).and_then(|p| Disabled::of(p)) else {
            return true;
        };
        let declared_in = schema.key_declared_in.get(k).copied().flatten();
        let declared_by_table = declared_in == Some(t.object);
        // The probes' tables are the app under test's own (a dependency's table, a Microsoft table, is not measured).
        let app_under_test = self
            .engine
            .program
            .apps
            .get(objects[t.object as usize].app as usize)
            .map(|a| a.dependency)
            == Some(false);
        let measured = k > 0
            && app_under_test
            && match who {
                KeyUse::Active => {
                    declared_by_table
                        || (disabled == Disabled::Alone
                            && declared_in
                                .and_then(|o| objects.get(o as usize))
                                .is_some_and(|o| o.app == objects[t.object as usize].app))
                }
                KeyUse::CurrentKeyIndex => disabled == Disabled::Alone && declared_by_table && !temporary,
                KeyUse::UniqueCheck { direct, row } => {
                    disabled == Disabled::Unique
                        && *direct
                        && !temporary
                        && declared_by_table
                        && matches!(t.keys[k].as_slice(), [f] if matches!(t.fields[*f].ty, RtType::Code(_))
                            && matches!(&row[*f], Value::Code(s) if !s.as_str().is_empty()))
                        && self.has_blob_field(t)
                        && schema.fields.iter().all(|f| !f.auto_increment)
                }
            };
        if measured {
            assume(match who {
                KeyUse::Active => Assumption::KeyrefActiveDisabledKey,
                KeyUse::CurrentKeyIndex => Assumption::DisabledKeyCurrentKeyIndex,
                KeyUse::UniqueCheck { .. } => Assumption::DisabledUniqueKeyWrite,
            });
        }
        !measured
    }

    /// Whether `RecordRef.CurrentKeyIndex` treats key `k` of the base table `bt` of `rec` as disabled: it cannot be selected and
    /// reads -1 (`KeyUse::CurrentKeyIndex`). False for a position that is no declared key.
    pub(crate) fn current_key_disabled(&self, bt: &TableDef, rec: &Rec, k: usize) -> bool {
        k < bt.keys.len() && !self.key_enabled(bt, k, rec.borrow().temporary, &KeyUse::CurrentKeyIndex)
    }

    /// What `RecordRef.CurrentKeyIndex()` reads for the declared key `k` that is current: its number, or -1 when it is disabled.
    pub(crate) fn current_key_number(&self, bt: &TableDef, rec: &Rec, k: usize) -> i32 {
        if self.current_key_disabled(bt, rec, k) {
            -1
        } else {
            k as i32 + 1
        }
    }
}
