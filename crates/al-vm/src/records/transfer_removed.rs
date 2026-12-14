//! The cells of TransferFields with a field declared ObsoleteState = Removed that a probe measured: the field keeps its
//! value and nothing raises. `recmeta.rs` `transfer_field` asks [`removed_pair_measured`] for the assumption entry of one
//! field move: `transferfields-removed-field` (corpus PR 1486), `transferfields-removed-source` (corpus PR 1743),
//! `transferfields-removed-source-other-app` (corpus PR 1796, al-runner issue 6924) or `transferfields-removed-source-types`
//! (corpus PR 2026) or `transferfields-removed-text-code` (corpus PR 2067). A cell is the removed side, the type pair, the two
//! arguments, the [`Layout`] of the apps of the tables and of the fields and, for the last, the [`MoveState`] of the records.
//! Entry points: [`removed_pair_measured`], [`enum_facts`].

use al_builtins::assumptions::Assumption;
use al_builtins::record_op::{MethodTrail, RecordOp};
use al_builtins::value::{ReadBy, RecordState, RowOrigin, RtType};

use crate::state::{TxState, TxWrite, TxWriteKind};
use al_data::memory::MemStore;

/// How the app of the target side stands to the app of the source side (tables or fields) in one field move.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum AppRel {
    Same,
    TargetDependsOnSource,
    SourceDependsOnTarget,
    Unrelated,
}

/// The apps of one field move of TransferFields, as one measured layout: how the two tables' apps stand to each other, how the
/// apps that declare the two fields stand to each other, and whether each field is declared by the app of its own table (a field
/// of a table extension of another app is not). A cell is served for the layouts a probe measured, each as a whole.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) struct Layout {
    pub(crate) tables: AppRel,
    pub(crate) fields: AppRel,
    /// The target field is declared by the app of the target table.
    pub(crate) target_own: bool,
    /// The source field is declared by the app of the source table.
    pub(crate) source_own: bool,
}

const fn layout(tables: AppRel, fields: AppRel, target_own: bool, source_own: bool) -> Layout {
    Layout {
        tables,
        fields,
        target_own,
        source_own,
    }
}

/// The layouts the probes measured, by the name of the cell that measured each (corpus PR 1796
/// TransferFieldsRemovedCrossApp.al, corpus PR 2026 TransferFieldsRemovedCrossApp2.al and ...3.al).
mod layouts {
    use super::{AppRel::*, Layout, layout};
    /// Tables and fields of one app (1796 C1-C3, 2026 OneApp_Removed_Boolean).
    pub(super) const ONE_APP: Layout = layout(Same, Same, true, true);
    /// The two tables and the two fields of one app, both fields of table extensions of another app (2026 RunTwo; 3 H1).
    pub(super) const ONE_APP_EXT_FIELDS: Layout = layout(Same, Same, false, false);
    /// The target's app depends on the source's, each field in the table of its own app (1796 P1, P9; 2026 RunT*).
    pub(super) const TARGET_DEPENDS: Layout = layout(TargetDependsOnSource, TargetDependsOnSource, true, true);
    /// As [`TARGET_DEPENDS`] with the removed source field of a table extension of a third app (1796 P7; 3 TB_*).
    pub(super) const SOURCE_FIELD_IN_OTHER_APP: Layout =
        layout(TargetDependsOnSource, TargetDependsOnSource, true, false);
    /// The target's app depends on the source's, the removed field of a table extension of the target's own app (2026 RunMainExt;
    /// 3 TM_*).
    pub(super) const SOURCE_FIELD_IN_TARGET_APP: Layout = layout(TargetDependsOnSource, Same, true, false);
    /// The target's app depends on the source's, both fields of table extensions of a third app (3 TT_*).
    pub(super) const BOTH_FIELDS_IN_THIRD_APP: Layout = layout(TargetDependsOnSource, Same, false, false);
    /// The source's app depends on the target's, each field in the table of its own app (2026 RunBtoA).
    pub(super) const SOURCE_DEPENDS: Layout = layout(SourceDependsOnTarget, SourceDependsOnTarget, true, true);
    /// The source's app depends on the target's, both fields of table extensions of a third app (3 SdtBool).
    pub(super) const SOURCE_DEPENDS_EXT_FIELDS: Layout = layout(SourceDependsOnTarget, Same, false, false);
    /// Neither app depends on the other, each field in the table of its own app (2026 RunDtoB, RunBtoD).
    pub(super) const UNRELATED: Layout = layout(Unrelated, Unrelated, true, true);
    /// Neither app depends on the other, both fields of table extensions of a third app (3 UnDtoB, UnBtoD).
    pub(super) const UNRELATED_EXT_FIELDS: Layout = layout(Unrelated, Same, false, false);
}

/// The apps of the two tables and of the two fields of one field move of TransferFields.
#[derive(Clone, Copy)]
pub(crate) struct TransferApps<'a> {
    /// The two tables are of one app and the two fields are of one app, which may be another (the cells of PR 1486 and PR 1743).
    pub(crate) one: bool,
    /// The app of the target table and of the source table.
    pub(crate) table_apps: (u32, u32),
    /// The layout of the move. Asked only by a cell that reads it: an answer that rests on an implied dependency flags the test.
    pub(crate) layout: &'a dyn Fn() -> Layout,
}

/// What the two records and the target field of one field move were in the cells of corpus PR 2067.
#[derive(Clone, Copy)]
pub(crate) struct MoveState {
    pub(crate) rows: Rows,
    /// The target field is declared ObsoleteState = Pending.
    pub(crate) target_pending: bool,
}

/// The records of one field move, the target built in memory (no row origin, no record method ever called on it) in each but
/// `Other`: the source built in memory, a temporary source (never inserted, or after its Insert alone, an Insert and Modify,
/// or an Insert, Clear and Get), a source stored in the database and read back by Get or by FindFirst, or any other state.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Rows {
    InMemory,
    TemporarySource,
    /// Stored in the database: inserted, cleared and read back by Get (`Insert, Clear, Get`), the methods of its trail.
    StoredByGet,
    /// Stored in the database: inserted, cleared and read back by SetRange and FindFirst (`Insert, Clear, SetRange, FindFirst`).
    StoredByFindFirst,
    /// A row another variable inserted in the open transaction, read back by Get alone (the trail `Get`).
    OtherVarGet,
    /// A row another variable inserted in the open transaction, read back by SetRange and FindFirst alone.
    OtherVarFindFirst,
    /// A row another variable inserted and a Commit made permanent, read back by Get alone.
    OtherVarCommitGet,
    Other,
}

impl Rows {
    /// The state of the source and the target buffer of one TransferFields. A state is the origin flags of the buffer and the
    /// exact methods the variable ran (its [`MethodTrail`]): no origin says nothing of a record that read or wrote a row and
    /// lost the origin (GetBySystemId, Insert and Commit then Modify, Rename, a TransferFields from a record that only
    /// inserted), so a record built in memory is the one that ran no method at all.
    pub(crate) fn of(src: &RecordState, target: &RecordState, tx: &TxState, store: &MemStore) -> Rows {
        // `:=`, `RecordRef.SetTable` and `Page.GetRecord` put another record's fields into a variable with no method of its own
        // (`Session::replace_record_fields` sets `fields_from_other`): such a buffer is not one built in memory.
        if target.temporary
            || target.row_origin.is_some()
            || !target.methods.others_are(&[])
            || target.fields_from_other
            || src.fields_from_other
        {
            return Rows::Other;
        }
        match Self::source(src.temporary, src.row_origin.as_ref(), &src.methods) {
            Rows::StoredByGet | Rows::StoredByFindFirst | Rows::OtherVarGet | Rows::OtherVarFindFirst
                if !row_inserted_last(tx, store, src, false) =>
            {
                Rows::Other
            }
            Rows::OtherVarCommitGet if !row_inserted_last(tx, store, src, true) => Rows::Other,
            rows => rows,
        }
    }

    /// The state of a source of the facts `of` reads: temporary, its origin and its method trail. Each state of corpus
    /// PR 2067 (at 2f22132d17): built in memory (no origin, no method: corpus-pr2067:"TFX TransferFields Text Code"/TransferFields_RemovedTextCodeIntoCode5_Default); a temporary source
    /// never inserted (corpus-pr2067:"TFX TransferFields Buffers"/TransferFields_RemovedTextCodeIntoCode5_TempNeverInserted, no method), after its Insert (corpus-pr2067:"TFX TransferFields Text Code"/TransferFields_RemovedTextCodeIntoCode5_TemporarySource), Insert and Modify (corpus-pr2067:"TFX TransferFields Buffers"/TransferFields_RemovedTextCodeIntoCode5_TempInsertModify, a Modify of a temporary record
    /// leaves no mark on the origin) or Insert, Clear and Get (corpus-pr2067:"TFX TransferFields Buffers"/TransferFields_RemovedTextCodeIntoCode5_TempInsertGet, the origin of a Get in the open transaction); a stored
    /// source Insert, Clear and Get (corpus-pr2067:"TFX TransferFields Db Source"/TransferFields_RemovedCode10IntoDbCode20_Default, corpus-pr2067:"TFX TransferFields Db Source"/TransferFields_RemovedExtensionCodeIntoContact_Get_Default) or Insert, Clear, SetRange and FindFirst (corpus-pr2067:"TFX TransferFields Db Source"/TransferFields_RemovedExtensionCodeIntoContact_FindFirst_Default), the origin of a read in the
    /// open transaction; a source whose row another variable inserted, `Get` (corpus-pr2067:"TFX TransferFields Other Var"/TransferFields_RemovedCode10IntoDbCode20_OtherVarGet to corpus-pr2067:"TFX TransferFields Other Var"/TransferFields_RemovedExtensionCodeIntoContact_OtherVarGet) or `SetRange, FindFirst` (corpus-pr2067:"TFX TransferFields Other Var"/TransferFields_RemovedCode10IntoDbCode20_OtherVarFindFirst to corpus-pr2067:"TFX TransferFields Other Var"/TransferFields_RemovedExtensionCodeIntoContact_OtherVarFindFirst)
    /// in the open transaction, or `Get` after a Commit (corpus-pr2067:"TFX TransferFields Other Var"/TransferFields_RemovedCode10IntoDbCode5_OtherVarCommitGet, corpus-pr2067:"TFX TransferFields Other Var"/TransferFields_RemovedExtensionCodeIntoContact_OtherVarCommitGet), each the origin flags the read gave it. A source a TransferFields filled (`lock_only`), read by another method or after which a method ran
    /// is `Other`, as is every trail the cells did not run.
    fn source(temporary: bool, origin: Option<&RowOrigin>, trail: &MethodTrail) -> Rows {
        use RecordOp::{Clear, FindFirst, Get, Insert, Modify, SetRange};
        let flags = |o: &RowOrigin| {
            (
                o.own_write,
                o.read_in_write_tx,
                o.lock_only,
                o.own_modified,
                o.from_find,
                o.read_by,
            )
        };
        match (origin, temporary) {
            (None, false) if trail.others_are(&[]) => Rows::InMemory,
            (None, true) if trail.others_are(&[]) => Rows::TemporarySource,
            (Some(o), true) => {
                let inserted = flags(o) == (true, false, false, false, false, ReadBy::NoRead)
                    && (trail.others_are(&[Insert]) || trail.others_are(&[Insert, Modify]));
                let got = flags(o) == (true, true, false, false, false, ReadBy::Get)
                    && trail.others_are(&[Insert, Clear, Get]);
                if inserted || got {
                    Rows::TemporarySource
                } else {
                    Rows::Other
                }
            }
            (Some(o), false) => match flags(o) {
                (true, true, false, false, false, ReadBy::Get) if trail.others_are(&[Insert, Clear, Get]) => {
                    Rows::StoredByGet
                }
                (true, true, false, false, false, ReadBy::Get) if trail.others_are(&[Get]) => Rows::OtherVarGet,
                (true, true, false, false, false, ReadBy::AlFindFirst)
                    if trail.others_are(&[Insert, Clear, SetRange, FindFirst]) =>
                {
                    Rows::StoredByFindFirst
                }
                (true, true, false, false, false, ReadBy::AlFindFirst) if trail.others_are(&[SetRange, FindFirst]) => {
                    Rows::OtherVarFindFirst
                }
                (false, false, false, false, false, ReadBy::Get) if trail.others_are(&[Get]) => Rows::OtherVarCommitGet,
                _ => Rows::Other,
            },
            _ => Rows::Other,
        }
    }
}

/// Whether the row the buffer `src` read was inserted, and nothing wrote its table since, and no transaction ended since the
/// read (the cells ran no Commit or rollback after the read). `committed`: the Insert is in the last Commit, which an AL
/// `Commit()` statement made (not a guarded run, a test boundary or a transaction world; `LastCommit::statement`), and the
/// open transaction holds no write of the table; else the Insert is the last write of the table in the open transaction.
/// The log holds the writes of Record calls only: a Rename of a related record rewrites the referencing rows
/// (`rename.rs` `propagate_rename`) and logs none, so the store is asked too whether the table changed after the Insert
/// (`MemStore::tables_changed_since`). The write log is not changed to hold those writes: 84 other places read it.
fn row_inserted_last(tx: &TxState, store: &MemStore, src: &RecordState, committed: bool) -> bool {
    let (Some(mark), Some(pos)) = (src.row_origin.and_then(|o| o.read_at), src.position.as_deref()) else {
        return false;
    };
    if tx.writes_since(mark).is_none() {
        return false;
    }
    let of_table = |w: &&TxWrite| w.table == src.table && w.company == src.company;
    let insert_of_row =
        |w: &TxWrite| w.kind == TxWriteKind::Insert && al_builtins::ops::compare_keys(&w.pk, pos).unwrap_or(false);
    let insert = if committed {
        tx.open.writes.iter().all(|w| !of_table(&w)).then_some(()).and(
            tx.last_commit
                .as_ref()
                .filter(|c| c.statement && c.ended == tx.ended)
                .and_then(|c| c.writes.iter().rev().find(of_table)),
        )
    } else {
        tx.open.writes.iter().rev().find(of_table)
    };
    insert.is_some_and(|w| insert_of_row(w) && !store.tables_changed_since(w.after).contains(&src.table))
}

/// The assumption entry under which TransferFields leaves the target field as it was, with a field declared ObsoleteState =
/// Removed (`(source removed, target removed)`), or `None` for a cell no probe measured. Each cell is the type pair (with
/// its Code lengths, Option members or Enum) and its SkipFieldsNotMatchingType and InitPrimaryKeyFields, as measured,
/// identical on BC 27.5, 28.5 and 29.0: nothing raises and the field keeps its value.
pub(crate) fn removed_pair_measured(
    removed: (bool, bool),
    (from, to): (&RtType, &RtType),
    args: (bool, bool),
    apps: TransferApps<'_>,
    state: MoveState,
    enums: impl Fn(u32, u32) -> EnumFacts,
) -> Option<Assumption> {
    if apps.one && removed_pair_pr1486(removed, from, to, args) {
        Some(Assumption::TransferFieldsRemovedField)
    } else if apps.one
        && removed == (true, false)
        && removed_source_pr1743(from, to, args, |e| enums(e, apps.table_apps.0).closed_own)
    {
        Some(Assumption::TransferFieldsRemovedSource)
    } else if removed == (true, false) && removed_source_pr1796(from, to, args, apps) {
        Some(Assumption::TransferFieldsRemovedSourceOtherApp)
    } else if removed == (true, false) && removed_source_types(from, to, apps, |e| enums(e, apps.table_apps.1)) {
        Some(Assumption::TransferFieldsRemovedSourceTypes)
    } else if removed == (true, false) && removed_text_code(from, to, args, state, apps) {
        Some(Assumption::TransferFieldsRemovedTextCode)
    } else {
        None
    }
}

/// The cells corpus PR 1796 measured with a removed Boolean source field and a live target field
/// (record/transferfields-cross-app/TransferFieldsRemovedCrossApp.al on corpus master, assumption
/// transferfields-removed-source-other-app). `(Skip, InitPk)` as measured: default (false, true), InitPk false (false, false),
/// both true (true, true). The cells main skips without the removed field deciding (another kind of field across apps,
/// SkipFieldsNotMatchingType true) and the cells of PR 1486 and PR 1743 (Boolean into Integer in one app) are not listed.
fn removed_source_pr1796(from: &RtType, to: &RtType, args: (bool, bool), apps: TransferApps<'_>) -> bool {
    use RtType as T;
    use layouts::{ONE_APP, SOURCE_FIELD_IN_OTHER_APP, TARGET_DEPENDS};
    match (from, to) {
        // Into a Boolean. One app: :604-616. The target's app depends on the source's: a table :562-574, a temporary
        // record :716-728, a removed field of a table extension of another app :688-700.
        (T::Boolean, T::Boolean) => {
            matches!(args, (false, true) | (false, false) | (true, true))
                && [ONE_APP, TARGET_DEPENDS, SOURCE_FIELD_IN_OTHER_APP].contains(&(apps.layout)())
        }
        // One app, into a Code[5] (:632-644); with SkipFieldsNotMatchingType true main skips the field.
        (T::Boolean, T::Code(Some(5))) => matches!(args, (false, true) | (false, false)) && (apps.layout)() == ONE_APP,
        _ => false,
    }
}

/// The cells of corpus PR 2026 (record/transferfields-cross-app/TransferFieldsRemovedCrossApp2.al and ...3.al, assumption
/// transferfields-removed-source-types, the shapes PR 1796 lists as not measured) with a removed source field and a live target
/// field of the same type. Every cell ran all four argument forms (default, `(Src, false)`, `(Src, true, true)`,
/// `(Src, false, true)`) with the same result, so the arguments are not read. Each cell is one [`Layout`].
fn removed_source_types(from: &RtType, to: &RtType, apps: TransferApps<'_>, enums: impl Fn(u32) -> EnumFacts) -> bool {
    use RtType as T;
    use layouts::*;
    let layout = (apps.layout)();
    match (from, to) {
        (T::Boolean, T::Boolean) => [
            ONE_APP,
            ONE_APP_EXT_FIELDS,
            TARGET_DEPENDS,
            SOURCE_FIELD_IN_OTHER_APP,
            SOURCE_FIELD_IN_TARGET_APP,
            BOTH_FIELDS_IN_THIRD_APP,
            SOURCE_DEPENDS,
            SOURCE_DEPENDS_EXT_FIELDS,
            UNRELATED,
            UNRELATED_EXT_FIELDS,
        ]
        .contains(&layout),
        // 3 H1: the tables and the fields of one app, the two fields of table extensions of another app.
        (T::Boolean, T::Code(Some(5))) => layout == ONE_APP_EXT_FIELDS,
        (T::Integer, T::Integer)
        | (T::Decimal, T::Decimal)
        | (T::Date, T::Date)
        | (T::DateTime, T::DateTime)
        | (T::Code(Some(10)), T::Code(Some(10)))
        | (T::Text(Some(30)), T::Text(Some(30))) => typed_layout(layout),
        (T::Option(a), T::Option(b)) if a[..] == b[..] => typed_layout(layout),
        (T::Enum(a), T::Enum(b)) if a == b => {
            let facts = enums(*a);
            (facts.closed_own && typed_layout(layout)) || (layout == ONE_APP && facts.own_unextended)
        }
        // TransferFieldsRemovedOptionEnum.al, OE and EO: the tables, the fields and the enum of one app, the Option's members the
        // enum's values.
        (T::Option(m), T::Enum(e)) | (T::Enum(e), T::Option(m)) => {
            layout == ONE_APP && {
                let facts = enums(*e);
                facts.own_unextended
                    && facts
                        .names
                        .is_some_and(|n| n.iter().map(String::as_str).eq(m.iter().map(String::as_str)))
            }
        }
        _ => false,
    }
}

/// The cells of corpus PR 2067 (corpus-pr2067:"TFX TransferFields Text Code" at 2f22132d17, assumption
/// transferfields-removed-text-code): a removed Code or Text source field and a live target field of the same number. The
/// arguments are not read except where the cell says so. `Rows` and Pending are read as each cell had them.
fn removed_text_code(from: &RtType, to: &RtType, args: (bool, bool), state: MoveState, apps: TransferApps<'_>) -> bool {
    use RtType as T;
    use layouts::{ONE_APP, ONE_APP_EXT_FIELDS};
    let default = args == (false, true);
    let (rows, pending) = (state.rows, state.target_pending);
    match (from, to) {
        // Tables and fields of one app, six source fields into each of four target types, built in memory in every form (per
        // target table five tests, the first corpus-pr2067:"TFX TransferFields Text Code"/TransferFields_RemovedTextCodeIntoCode5_Default, corpus-pr2067:"TFX TransferFields Text Code"/TransferFields_RemovedTextCodeIntoCode250_Default, corpus-pr2067:"TFX TransferFields Text Code"/TransferFields_RemovedTextCodeIntoText5_Default and corpus-pr2067:"TFX TransferFields Text Code"/TransferFields_RemovedTextCodeIntoText2048_Default) or a temporary source after Insert, default form
        // (the _TemporarySource tests of the same four targets, corpus-pr2067:"TFX TransferFields Text Code"/TransferFields_RemovedTextCodeIntoCode5_TemporarySource to corpus-pr2067:"TFX TransferFields Text Code"/TransferFields_RemovedTextCodeIntoText2048_TemporarySource), a temporary source never inserted (corpus-pr2067:"TFX TransferFields Buffers"/TransferFields_RemovedTextCodeIntoCode5_TempNeverInserted to corpus-pr2067:"TFX TransferFields Buffers"/TransferFields_RemovedTextCodeIntoText2048_TempNeverInserted), after Insert and Modify (corpus-pr2067:"TFX TransferFields Buffers"/TransferFields_RemovedTextCodeIntoCode5_TempInsertModify to corpus-pr2067:"TFX TransferFields Buffers"/TransferFields_RemovedTextCodeIntoText2048_TempInsertModify) or after Insert and Get (corpus-pr2067:"TFX TransferFields Buffers"/TransferFields_RemovedTextCodeIntoCode5_TempInsertGet to corpus-pr2067:"TFX TransferFields Buffers"/TransferFields_RemovedTextCodeIntoText2048_TempInsertGet), default form. A source a TransferFields
        // filled (corpus-pr2067:"TFX TransferFields Buffers"/TransferFields_RemovedTextCodeIntoCode5_StoredFromTransfer to corpus-pr2067:"TFX TransferFields Buffers"/TransferFields_RemovedTextCodeIntoText2048_StoredFromTransfer) is not served: the origin does not say how the second record was read. The Text[2048] target fields of the removed Code[10] and Text[30] sources are declared
        // Pending (in the table objects of the file), the others live.
        (
            T::Code(Some(10 | 20 | 100)) | T::Text(Some(30 | 140 | 2048)),
            T::Code(Some(5 | 250)) | T::Text(Some(5 | 2048)),
        ) if (rows == Rows::InMemory || (rows == Rows::TemporarySource && default))
            && pending
                == (matches!(to, T::Text(Some(2048))) && matches!(from, T::Code(Some(10)) | T::Text(Some(30)))) =>
        {
            (apps.layout)() == ONE_APP
        }
        // Code[20] table extension fields of one app on Sales Invoice Header and Sales Header, in memory (corpus-pr2067:"TFX TransferFields Text Code"/TransferFields_RemovedExtensionCodeIntoSalesHeader_Default to corpus-pr2067:"TFX TransferFields Text Code"/TransferFields_RemovedExtensionCodeIntoSalesHeader_InitPkFalseSkipMismatch).
        (T::Code(Some(20)), T::Code(Some(20))) => {
            rows == Rows::InMemory && !pending && (apps.layout)() == ONE_APP_EXT_FIELDS
        }
        // A removed Code[10] field of an own table, read by Get from the database, into a live Code[20], Code[10], Code[5] or
        // Text[30] field, every form (corpus-pr2067:"TFX TransferFields Db Source"/TransferFields_RemovedCode10IntoDbCode20_Default to corpus-pr2067:"TFX TransferFields Db Source"/TransferFields_RemovedCode10IntoDbText30_InitPkFalseSkipMismatch); a row another variable inserted, read by Get (corpus-pr2067:"TFX TransferFields Other Var"/TransferFields_RemovedCode10IntoDbCode20_OtherVarGet to corpus-pr2067:"TFX TransferFields Other Var"/TransferFields_RemovedCode10IntoDbText30_OtherVarGet) or
        // SetRange and FindFirst (corpus-pr2067:"TFX TransferFields Other Var"/TransferFields_RemovedCode10IntoDbCode20_OtherVarFindFirst to corpus-pr2067:"TFX TransferFields Other Var"/TransferFields_RemovedCode10IntoDbText30_OtherVarFindFirst), default form; read by Get after a Commit into a Code[5] only (corpus-pr2067:"TFX TransferFields Other Var"/TransferFields_RemovedCode10IntoDbCode5_OtherVarCommitGet).
        (T::Code(Some(10)), T::Code(Some(5 | 10 | 20)) | T::Text(Some(30)))
            if (rows == Rows::StoredByGet
                || (default && matches!(rows, Rows::OtherVarGet | Rows::OtherVarFindFirst))
                || (default && rows == Rows::OtherVarCommitGet && matches!(to, T::Code(Some(5)))))
                && !pending
                && (apps.layout)() == ONE_APP =>
        {
            true
        }
        // A removed Code[10] table extension field on Customer into the live Code[20] one on Contact (extension fields of one
        // app on two tables of another): the Customer read by Get (corpus-pr2067:"TFX TransferFields Db Source"/TransferFields_RemovedExtensionCodeIntoContact_Get_Default to corpus-pr2067:"TFX TransferFields Db Source"/TransferFields_RemovedExtensionCodeIntoContact_Get_InitPkFalseSkipMismatch) or FindFirst (corpus-pr2067:"TFX TransferFields Db Source"/TransferFields_RemovedExtensionCodeIntoContact_FindFirst_Default to corpus-pr2067:"TFX TransferFields Db Source"/TransferFields_RemovedExtensionCodeIntoContact_FindFirst_InitPkFalseSkipMismatch), every form, or
        // built in memory, default form (corpus-pr2067:"TFX TransferFields Db Source"/TransferFields_RemovedExtensionCodeIntoContact_InMemory_Default).
        (T::Code(Some(10)), T::Code(Some(20))) => {
            (matches!(rows, Rows::StoredByGet | Rows::StoredByFindFirst)
                || (default
                    && matches!(
                        rows,
                        Rows::InMemory | Rows::OtherVarGet | Rows::OtherVarFindFirst | Rows::OtherVarCommitGet
                    )))
                && !pending
                && (apps.layout)() == ONE_APP_EXT_FIELDS
        }
        _ => false,
    }
}

/// The layouts measured for a removed field of each type other than Boolean.
fn typed_layout(layout: Layout) -> bool {
    use layouts::*;
    [
        TARGET_DEPENDS,
        SOURCE_FIELD_IN_OTHER_APP,
        SOURCE_FIELD_IN_TARGET_APP,
        BOTH_FIELDS_IN_THIRD_APP,
    ]
    .contains(&layout)
}

/// The cells corpus PR 1486 measured (record/TransferFieldsRemovedField.al on corpus master d66ff75b).
fn removed_pair_pr1486(
    (source_removed, target_removed): (bool, bool),
    from: &RtType,
    to: &RtType,
    (skip, init_pk): (bool, bool),
) -> bool {
    use RtType as T;
    match (source_removed, target_removed) {
        // A removed target field: Boolean into Code[5], any Skip, InitPk true (:428, :468) and false (:448, :488), two table
        // extension fields :870-891; Integer into Integer, Skip false, InitPk true (:508) and false (:528); Text into Integer,
        // InitPk true, Skip false and true (:548, :568); Code[20] into Code[5], InitPk true, a value that fits and one too
        // long (:588, :608, :629).
        (false, true) => matches!(
            (from, to, skip, init_pk),
            (T::Boolean, T::Code(Some(5)), _, _)
                | (T::Integer, T::Integer, false, _)
                | (T::Text(_), T::Integer, _, true)
                | (T::Code(Some(20)), T::Code(Some(5)), _, true)
        ),
        // Both removed: Boolean into Code[5], InitPk true (:650, :670, :690).
        (true, true) => matches!((from, to, init_pk), (T::Boolean, T::Code(Some(5)), true)),
        // A removed source field: Boolean into a live Integer, InitPk true, or false with Skip true (:710, :733, :756);
        // Integer into a live Integer, InitPk true (:779, :802).
        (true, false) => matches!(
            (from, to, skip, init_pk),
            (T::Boolean, T::Integer, _, true)
                | (T::Boolean, T::Integer, true, false)
                | (T::Integer, T::Integer, _, true)
        ),
        (false, false) => false,
    }
}

/// The cells corpus PR 1743 measured with a removed source field and a live target field
/// (record/TransferFieldsRemovedOption.al, assumption transferfields-removed-source). `(Skip, InitPk)` as measured:
/// default (false, true), InitPk false (false, false), Skip (true, true), both (true, false).
fn removed_source_pr1743(
    from: &RtType,
    to: &RtType,
    (skip, init_pk): (bool, bool),
    measured_enum: impl Fn(u32) -> bool,
) -> bool {
    use RtType as T;
    let args = (skip, init_pk);
    match (from, to) {
        // The same members: every form (:347, :374, :401, :428, :455, :482).
        (T::Option(a), T::Option(b)) if a[..] == b[..] => true,
        // The source's members and one more: default, InitPk false, both (:509, :533, :557).
        (T::Option(a), T::Option(b)) if b.len() == a.len() + 1 && b[..a.len()] == a[..] => {
            matches!(args, (false, true) | (false, false) | (true, false))
        }
        // As many members, the first the same and every other of a name the source lacks (`None,Alpha,Beta` into
        // `None,Red,Blue`): default, InitPk false (:820, :844).
        (T::Option(a), T::Option(b)) if b.len() == a.len() && a.first() == b.first() && new_names(a, &b[1..]) => {
            matches!(args, (false, true) | (false, false))
        }
        // Into a Code[10]: default, InitPk false, both (:868, :892, :916).
        (T::Option(_), T::Code(Some(10))) => matches!(args, (false, true) | (false, false) | (true, false)),
        // The same Enum, as the probe's (`closed_own_enum`): every form (next to the Option, :347, :374, :401, :428;
        // alone, :766, :793).
        (T::Enum(a), T::Enum(b)) => a == b && measured_enum(*a),
        // Integer into Integer (:581) and Boolean into Integer (:605), InitPk false.
        (T::Integer | T::Boolean, T::Integer) => args == (false, false),
        _ => false,
    }
}

/// Whether each of `names` matches no member of `members` (names compare without case).
fn new_names(members: &[String], names: &[String]) -> bool {
    names
        .iter()
        .all(|n| members.iter().filter(|m| m.eq_ignore_ascii_case(n)).count() == 0)
}

/// The facts of an enum that the cells read: PR 1743's "TFO Kind" (TransferFieldsRemovedOption.al:16-18) is declared
/// `Extensible = false`, of the tables' app and extended by no enumextension of the run (`closed_own`); the enum of the
/// Option/Enum cells (TransferFieldsRemovedOptionEnum.al, default Extensible) is of the tables' app and extended by none
/// (`own_unextended`).
pub(crate) struct EnumFacts {
    pub(crate) closed_own: bool,
    pub(crate) own_unextended: bool,
    /// The value names in declaration order, when the ordinals are 0, 1, 2, ... (an Option's members are ordinals by position).
    pub(crate) names: Option<Vec<String>>,
}

/// The [`EnumFacts`] of enum `e` for tables of app `app`.
pub(crate) fn enum_facts(objects: &al_ir::Objects, e: u32, app: u32) -> EnumFacts {
    let head = &objects.heads()[e as usize];
    let own_unextended = head.app == app && !objects.enum_extended(e as usize);
    let closed = head
        .properties
        .iter()
        .find(|(n, _)| n.eq_ignore_ascii_case("Extensible"))
        .is_some_and(|(_, v)| v.trim().eq_ignore_ascii_case("false"));
    EnumFacts {
        closed_own: closed && own_unextended,
        own_unextended,
        names: head
            .enum_values
            .iter()
            .enumerate()
            .all(|(i, (o, _))| usize::try_from(*o) == Ok(i))
            .then(|| head.enum_values.iter().map(|(_, n)| n.clone()).collect()),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn origin(f: impl Fn(&mut RowOrigin)) -> RowOrigin {
        let mut o = RowOrigin::new(true, 7, 0);
        f(&mut o);
        o
    }

    fn trail(ops: &[RecordOp]) -> MethodTrail {
        let mut t = MethodTrail::default();
        ops.iter().for_each(|op| t.note(*op));
        t
    }

    /// The states the cells measured, and the neighbors that stay `Other`: a record that ran any other method (a Modify or
    /// Rename after a Commit, GetBySystemId, a Delete or Clear after the read), another read, a TransferFields fill.
    #[test]
    fn rows_are_the_states_the_cells_measured() {
        use RecordOp::{
            Clear, Delete, FindFirst, FindLast, Get, GetBySystemId, Insert, Modify, SetRange, TransferFields,
        };
        let src = |temporary: bool, o: Option<&RowOrigin>, ops: &[RecordOp]| Rows::source(temporary, o, &trail(ops));
        let ins = origin(|_| {});
        assert_eq!(src(true, Some(&ins), &[Insert]), Rows::TemporarySource);
        assert_eq!(src(true, Some(&ins), &[Insert, Modify]), Rows::TemporarySource);
        assert_eq!(src(true, None, &[]), Rows::TemporarySource);
        let got = origin(|o| (o.read_in_write_tx, o.read_by) = (true, ReadBy::Get));
        assert_eq!(src(true, Some(&got), &[Insert, Clear, Get]), Rows::TemporarySource);
        assert_eq!(src(true, Some(&got), &[Insert, Clear, Get, Modify]), Rows::Other);
        assert_eq!(src(true, Some(&ins), &[Insert, Modify, Modify]), Rows::Other);
        assert_eq!(src(true, Some(&origin(|o| o.from_find = true)), &[Insert]), Rows::Other);
        assert_eq!(src(true, None, &[Insert]), Rows::Other);
        // Built in memory: no method at all. A record that lost its origin is not.
        assert_eq!(src(false, None, &[]), Rows::InMemory);
        for ops in [
            &[GetBySystemId][..],
            &[Insert, Modify],
            &[Get, Modify],
            &[TransferFields],
        ] {
            assert_eq!(src(false, None, ops), Rows::Other);
        }
        // Stored: the trail and the read of the cells.
        assert_eq!(src(false, Some(&got), &[Insert, Clear, Get]), Rows::StoredByGet);
        let first = origin(|o| (o.read_in_write_tx, o.read_by) = (true, ReadBy::AlFindFirst));
        assert_eq!(
            src(false, Some(&first), &[Insert, Clear, SetRange, FindFirst]),
            Rows::StoredByFindFirst
        );
        assert_eq!(src(false, Some(&first), &[Insert, Clear, Get]), Rows::Other);
        // A row another variable inserted: the variable only read it.
        assert_eq!(src(false, Some(&got), &[Get]), Rows::OtherVarGet);
        assert_eq!(
            src(false, Some(&first), &[SetRange, FindFirst]),
            Rows::OtherVarFindFirst
        );
        let committed = origin(|o| (o.own_write, o.read_in_write_tx, o.read_by) = (false, false, ReadBy::Get));
        assert_eq!(src(false, Some(&committed), &[Get]), Rows::OtherVarCommitGet);
        let found = origin(|o| {
            (o.own_write, o.read_in_write_tx, o.from_find, o.read_by) = (false, false, true, ReadBy::AlFindFirst)
        });
        assert_eq!(src(false, Some(&found), &[SetRange, FindFirst]), Rows::Other);
        assert_eq!(src(false, Some(&committed), &[Get, Modify]), Rows::Other);
        assert_eq!(src(false, Some(&first), &[FindFirst]), Rows::Other);
        assert_eq!(
            src(false, Some(&got), &[Insert, Clear, SetRange, FindFirst]),
            Rows::Other
        );
        for ops in [
            &[Insert, Clear, Get, Delete][..],
            &[Insert, Clear, Get, Clear],
            &[Get, Get],
            &[Insert, Clear, FindLast],
        ] {
            assert_eq!(src(false, Some(&got), ops), Rows::Other);
        }
        let lock = origin(|o| (o.lock_only, o.read_in_write_tx) = (true, false));
        assert_eq!(src(false, Some(&lock), &[TransferFields]), Rows::Other);
        let modified = origin(|o| (o.own_modified, o.read_in_write_tx, o.read_by) = (true, true, ReadBy::Get));
        assert_eq!(src(false, Some(&modified), &[Insert, Clear, Get]), Rows::Other);
    }
}
