//! SystemRowVersion of temporary rows: the value AL code reads is the one the buffer held before the write, and this module
//! is the one owner of every read that shows it.
//!
//! BC: a temporary record never stamps a row. SystemRowVersion is what the buffer held before the write: 0 for a fresh row,
//! the database row's version for a copy of one, through every write, copy and reader (corpus PR 1719,
//! record/temporary/TempRowVersionCopies.al, assumption `temp-row-version-held`). Pinned: the variable whose own no-argument
//! Insert() or Modify() wrote a fresh row reads 0, also after its Get (record/crud/RecordPathsUnpinned.al:505-512), and a
//! temporary RecordRef reads field 0 as 0 after its Insert() and FindFirst() (recordref-fieldref/fieldref-value-convert/
//! FvcTimestampField.al:280-286). A table with an SQLTimestamp field never stamps in the store (`stale.rs`
//! `temp_never_stamps`); for every other table the store still gives a temporary row a row version, because the page client
//! reads it as the row's write identity (`Session::same_values`, `Session::write_mark`).
//!
//! So each row version a temporary write hands out is noted with the value AL code reads for it ([`HeldVersions`],
//! `note_held_version`): Insert, Modify and Rename of a temporary record, ModifyAll's Modify of each row and the RecordRef
//! writes all come through `record_op_inner`. The reads (TempRowVersionCopies.al at corpus PR 1719 commit 551800faa):
//! - the Record field read (`interp.rs`), `FieldRef.Value` (`refs.rs`) and a var or value parameter bound to the field (a
//!   field read) ask [`Session::shown_row_version`]; the write-back of a var parameter that kept the value it read keeps
//!   the noted version ([`Session::row_version_written_back`], VarParameter_ThenRead :1891);
//! - a page control (`pages/format.rs`) asks [`Session::shown_row_version_unpinned_reader`], and TestField, FieldError and
//!   Format of a FieldRef, through a Record or a FieldRef (`recmeta.rs`), read the field through
//!   [`Session::with_shown_row_version`]; every TestField and FieldError text names the field `timestamp`
//!   ([`Session::shown_row_version_caption`]);
//! - Init keeps the held value ([`Session::init_keeps_row_version`]);
//! - a find, Next, Count, IsEmpty, DeleteAll or ModifyAll whose filters or key name the field runs on the shown values,
//!   equal values in primary key order ([`Session::show_held_versions`], `records.rs` `record_op`); CalcSums and
//!   FieldRef.CalcSum of the field raise (`held_version_sum`).
//!
//! The noted versions are session state. Temporary rows that outlive them (a SingleInstance codeunit's table moved to the
//! next test codeunit's session, a restore of the session's data that leaves temporary rows) hold versions no note
//! explains, and a later write may hand out the same number again: every reader above refuses a written row version of such
//! a table ([`HeldVersions::outlived`]). The next test of the same codeunit keeps the notes, under the assumption
//! (TempRowVersionSingleInstance.al :106).
//!
//! Every other reader keeps main's value (the store's): an XMLport export and a DataCaptionFields caption.

use super::*;
use crate::records::RecordOp;
use al_builtins::assumptions::{Assumption, assume};
use al_data::{AccessContext, Store, memory::MemStore};

use crate::refs::SYSTEM_ROW_VERSION_ID as ROW_VERSION;

impl Session {
    /// The position of SystemRowVersion in table `t` (`TableFacts::row_version`).
    pub(super) fn row_version_pos(&self, t: &TableDef) -> Option<usize> {
        let pos = self.engine.table_facts[t.object as usize].row_version;
        debug_assert_eq!(pos, t.fields.iter().position(|f| f.id == ROW_VERSION));
        pos
    }
}

/// What AL code reads for a row version a temporary write handed out.
#[derive(Clone, Debug)]
struct Held {
    /// The value the buffer held before the write (itself read through this map).
    shown: i64,
    /// The write is the pinned one: no argument, a fresh row (`note_held_version`).
    pinned: bool,
    /// The buffer that wrote it (`writer_of`): only that variable's reads are pinned.
    writer: (usize, Option<u64>),
}

impl Held {
    fn same(&self, o: &Held) -> bool {
        self.shown == o.shown && self.pinned == o.pinned && self.writer == o.writer
    }
}

/// The row versions temporary writes handed out, as runs of consecutive versions with the same [`Held`], in ascending
/// order: the session hands out row versions in ascending order, so a new one goes at the end.
#[derive(Clone, Default)]
pub(crate) struct HeldVersions {
    runs: Vec<(i64, i64, Held)>,
    /// The temporary tables (`TempTableId::id`) whose rows outlived the notes of their versions: moved in from an earlier
    /// session (`Session::adopt_single_instances`) or left by a restore of the session's data (`Session::restore_baseline`).
    outlived: std::collections::BTreeSet<u64>,
}

/// The session's state lines (`login_image/fields.rs`) compare sessions by this form: the writer's address is left out, it
/// differs from session to session and AL code never sees it.
impl std::fmt::Debug for HeldVersions {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_list()
            .entries(
                self.runs
                    .iter()
                    .map(|(start, end, h)| (start, end, h.shown, h.pinned, h.writer.1)),
            )
            .entry(&self.outlived)
            .finish()
    }
}

impl HeldVersions {
    fn note(&mut self, v: i64, h: Held) {
        debug_assert!(
            self.runs.last().is_none_or(|&(_, end, _)| end < v),
            "row version {v} noted out of order"
        );
        match self.runs.last_mut() {
            Some((_, end, last)) if *end + 1 == v && last.same(&h) => *end = v,
            _ => self.runs.push((v, v, h)),
        }
    }

    fn get(&self, v: i64) -> Option<&Held> {
        let at = self.runs.partition_point(|&(_, end, _)| end < v);
        self.runs
            .get(at)
            .filter(|&&(start, _, _)| start <= v)
            .map(|(_, _, h)| h)
    }

    /// What AL code reads for the row version `v`.
    fn shown(&self, v: i64) -> i64 {
        self.get(v).map_or(v, |h| h.shown)
    }

    /// Forgets the versions above `v`: the session's row versions start again after `v` (`Session::restore_baseline`).
    fn forget_above(&mut self, v: i64) {
        self.runs.retain(|&(start, _, _)| start <= v);
        if let Some((_, end, _)) = self.runs.last_mut() {
            *end = (*end).min(v);
        }
    }

    /// A test method starts (`Session::start_test_method`): the pin covers reads in the test whose write noted the version
    /// (RecordPathsUnpinned.al:505-512); a read in a later test, of a SingleInstance codeunit's table, is measured only by
    /// TempRowVersionSingleInstance.al :106.
    pub(crate) fn test_started(&mut self) {
        for (_, _, h) in &mut self.runs {
            h.pinned = false;
        }
    }
}

/// The write that gave a temporary row its row version (`Session::note_held_version`).
#[derive(Clone, Copy, PartialEq)]
pub(crate) enum StampWrite {
    Insert,
    Modify,
    Rename,
}

/// A read running on the shown values of a temporary table ([`Session::show_held_versions`]).
pub(crate) struct HeldView {
    original: MemStore,
    pos: usize,
    /// The buffer's own row version before the read.
    buffer: i64,
}

impl Session {
    /// Notes the row version `bump_row_version` just gave the temporary buffer `rec`. `args`: the write's arguments; `old`:
    /// what `bump_row_version` returned (the position and the buffer's version before the write). The pinned write
    /// (RecordPathsUnpinned.al:506 `TempRow.Insert();`, :509 `TempRow.Modify();`, FvcTimestampField.al:280
    /// `TempRef.Insert();`): no argument, the statement form, a buffer that held 0 (Insert) or the version its own pinned
    /// write handed out (Modify of a Record; ModifyAll writes each row as `Modify(RunTrigger)`).
    pub(super) fn note_held_version(
        &mut self,
        rec: &Rec,
        write: StampWrite,
        args: &[Value],
        old: &Option<(usize, Value)>,
    ) {
        let Some((i, Value::BigInteger(before))) = old else {
            return;
        };
        let r = rec.borrow();
        let (true, Value::BigInteger(v)) = (r.temporary, &r.fields[*i]) else {
            return;
        };
        let v = *v;
        drop(r);
        let writer = writer_of(&rec.borrow());
        let held = self.held_versions.get(*before);
        let shown = held.map_or(*before, |h| h.shown);
        let measured_before = match write {
            StampWrite::Insert => *before == 0,
            StampWrite::Modify => {
                !self.through_recordref && !self.bulk_modify && held.is_some_and(|h| h.pinned && h.writer == writer)
            }
            StampWrite::Rename => false,
        };
        let pinned = matches!((args.is_empty(), self.ret_used, measured_before), (true, false, true));
        self.held_versions.note(v, Held { shown, pinned, writer });
    }

    /// The noted version field `pos` of the buffer `r` holds, when the field is SystemRowVersion.
    fn held_of(&self, r: &RecordState, pos: usize) -> Option<&Held> {
        let Some(&Value::BigInteger(v)) = r.fields.get(pos) else {
            return None;
        };
        let held = self.held_versions.get(v)?;
        self.is_row_version(r, pos).then_some(held)
    }

    /// Whether field `pos` of the buffer `r` is SystemRowVersion.
    fn is_row_version(&self, r: &RecordState, pos: usize) -> bool {
        self.engine
            .tables
            .get(r.table as usize)
            .and_then(|t| t.as_deref())
            .is_some_and(|t| self.row_version_pos(t) == Some(pos))
    }

    /// Whether the temporary table of the buffer `r` is one whose rows outlived their notes ([`HeldVersions::outlived`]).
    fn outlived_table(&self, r: &RecordState) -> bool {
        r.temporary
            && r.temp_id
                .as_ref()
                .is_some_and(|id| self.held_versions.outlived.contains(&id.id()))
    }

    /// Refuses a read of field `pos` of the buffer `r` when it is SystemRowVersion holding a written row version of a table
    /// whose rows outlived their notes ([`HeldVersions::outlived`]): no note says what AL code reads for it. 0 (a buffer no
    /// write reached) reads as it is.
    fn refuse_outlived(&self, r: &RecordState, pos: usize) -> Result<(), Signal> {
        let written = matches!(r.fields.get(pos), Some(Value::BigInteger(v)) if *v > 0);
        match (written, self.is_row_version(r, pos), self.outlived_table(r)) {
            (true, true, true) => unsupported(OUTLIVED),
            _ => Ok(()),
        }
    }

    /// The temporary tables `ids` hold rows whose row versions no note of this session explains (see
    /// [`HeldVersions::outlived`]).
    pub(crate) fn temp_rows_outlive_notes(&mut self, ids: impl IntoIterator<Item = u64>) {
        let temps = &self.temps;
        let held = ids
            .into_iter()
            .filter(|id| temps.get(id).is_some_and(MemStore::holds_rows_unobserved));
        self.held_versions.outlived.extend(held);
    }

    /// The session's row versions start again after `v` (`Session::restore_baseline`): the notes above it are forgotten,
    /// and the temporary tables that still hold rows outlive them.
    pub(crate) fn forget_held_versions_above(&mut self, v: i64) {
        self.held_versions.forget_above(v);
        let ids: Vec<u64> = self.temps.keys().copied().collect();
        self.temp_rows_outlive_notes(ids);
    }

    /// The value AL code reads for field `pos` of the buffer `r`, when it is not the buffer's own: SystemRowVersion holding a
    /// version a temporary write handed out reads the held value. Clean for the pinned shape (the temporary buffer whose own
    /// pinned write handed it out, in the same test: 0); every other buffer (a copy by `:=`, Copy, TransferFields,
    /// RecordRef.SetTable, another variable's Get, a database record) and write runs through `temp-row-version-held`.
    /// The pinned readers are the Record field read (RecordPathsUnpinned.al:505-512) and `FieldRef.Value`
    /// (FvcTimestampField.al:280-286).
    pub(crate) fn shown_row_version(&self, r: &RecordState, pos: usize) -> Result<Option<Value>, Signal> {
        self.refuse_outlived(r, pos)?;
        let Some(held) = self.held_of(r, pos) else {
            return Ok(None);
        };
        let own = held.writer == writer_of(r);
        if !matches!((held.pinned, r.temporary, own), (true, true, true)) {
            assume(Assumption::TempRowVersionHeld);
        }
        Ok(Some(Value::BigInteger(held.shown)))
    }

    /// [`Self::shown_row_version`] for a reader no pin measures (a page control, TestField, FieldError, Format of a FieldRef):
    /// always under `temp-row-version-held` (TempRowVersionCopies.al Page_Control, TestField_*, FieldError_*, FieldRef_*,
    /// DbRecord_TestField_FromTemp, FormatFieldRef).
    pub(crate) fn shown_row_version_unpinned_reader(
        &self,
        r: &RecordState,
        pos: usize,
    ) -> Result<Option<Value>, Signal> {
        let shown = self.shown_row_version(r, pos)?;
        if shown.is_some() {
            assume(Assumption::TempRowVersionHeld);
        }
        Ok(shown)
    }

    /// The final value `v` of a var parameter goes back into field `pos` of the buffer `r` (`interp.rs` `write_back`): when
    /// the field holds a noted version and `v` is the value its read showed, the buffer keeps the noted version, so later
    /// reads still show it under the assumption (TempRowVersionCopies.al VarParameter_ThenRead :1891, the value stays
    /// through Modify, Get and a filter). Another value is written as given (VarParameter_WriteBack :1936).
    pub(crate) fn row_version_written_back(&self, r: &RecordState, pos: usize, v: &Value) -> bool {
        matches!((self.held_of(r, pos), v), (Some(h), Value::BigInteger(v)) if h.shown == *v)
    }

    /// Runs `f`, a reader that shows field `pos` of `rec` (TestField, FieldError, Format of a FieldRef), with the value
    /// [`Self::shown_row_version`] gives in the field.
    pub(crate) fn with_shown_row_version<T>(
        &mut self,
        rec: &Rec,
        pos: usize,
        f: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        let Some(shown) = self.shown_row_version_unpinned_reader(&rec.borrow(), pos)? else {
            return f(self);
        };
        let own = std::mem::replace(&mut rec.borrow_mut().fields[pos], shown.clone());
        let caption = self.showing_row_version.replace(pos);
        let r = f(self);
        self.showing_row_version = caption;
        let mut b = rec.borrow_mut();
        if Self::same_values(std::slice::from_ref(&b.fields[pos]), std::slice::from_ref(&shown)) {
            b.fields[pos] = own;
        }
        r
    }

    /// The name the TestField and FieldError texts give field `pos` (`recmeta.rs`): `timestamp` while
    /// [`Self::with_shown_row_version`] shows a held SystemRowVersion, of a temporary record or of a database record that got
    /// one by `:=`, in every form: no value or text, a value, a text, an ErrorInfo (TempRowVersionCopies.al TestField_Fresh,
    /// TestField_WithValue :1483, TestField_ErrorInfo :1504, FieldError_Both, FieldError_DbCopy :1533, FieldError_ErrorInfo
    /// :1556, FieldRef_TestField :1577, FieldRef_FieldError :1608, DbRecord_TestField_FromTemp :1632); else the field's
    /// caption.
    pub(crate) fn shown_row_version_caption(&self, t: &TableDef, pos: usize) -> String {
        match self.showing_row_version {
            Some(p) if p == pos => "timestamp".into(),
            _ => self.field_caption(t, pos),
        }
    }

    /// Init of the temporary record `rec` of table `t` without an SQLTimestamp field keeps the held SystemRowVersion in
    /// `fresh`, the fields Init gives (TempRowVersionCopies.al Init_AfterDbCopy, Init_AfterDbCopy_Readers :1967: the version
    /// stays, also through the Insert and Get after it, and the readers compare it). A noted version is kept as it is. A
    /// database row's version (a buffer filled by `:=`, TransferFields or SetTable from a database record) gets a row version
    /// of its own, noted with the database row's version as its shown value: a read of it is flagged where it happens
    /// ([`Self::shown_row_version`]), not at the Init (corpus SetTableTemporaryToPermanent.al
    /// SetTable_PermanentIntoTemporary_State does SetTable, Init and Insert and never reads the field). A table whose rows
    /// outlived their notes gives main's 0 (its reads refuse). A table with an SQLTimestamp field: `stale.rs`
    /// `temp_never_stamps`.
    pub(crate) fn init_keeps_row_version(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        fresh: &mut al_builtins::record_fields::Fields,
    ) {
        if !rec.borrow().temporary {
            return;
        }
        let Some(pos) = self.row_version_pos(t) else {
            return;
        };
        let Value::BigInteger(v) = rec.borrow().fields[pos] else {
            return;
        };
        let outlived = self.outlived_table(&rec.borrow());
        match (self.held_versions.get(v).is_some(), v > 0, outlived) {
            (true, _, false) => fresh[pos] = Value::BigInteger(v),
            (false, true, false) => {
                let Some((_, Value::BigInteger(shown))) = self.bump_row_version(t, rec) else {
                    return;
                };
                let r = rec.borrow();
                fresh[pos] = r.fields[pos].clone();
                let Value::BigInteger(own) = r.fields[pos] else {
                    return;
                };
                let writer = writer_of(&r);
                drop(r);
                self.held_versions.note(
                    own,
                    Held {
                        shown,
                        pinned: false,
                        writer,
                    },
                );
            }
            _ => {}
        }
    }

    /// A find, Next, Count, IsEmpty, DeleteAll or ModifyAll of the temporary record `rec` whose filters or key name
    /// SystemRowVersion, while a row of its table holds a noted version: the table's store is swapped for a copy that holds
    /// the shown values, and the buffer gets its shown value (Next starts from it), under `temp-row-version-held`
    /// (TempRowVersionCopies.al Filter_Find, Filter_FindSetNext :1656, Filter_FindLast :1708, DeleteAll_Filtered,
    /// DeleteAll_Filtered_RunTrigger :1739, ModifyAll_Filtered, ModifyAll_Filtered_RunTrigger :1782, Page_Filter; a key
    /// on SystemRowVersion, equal values in primary key order: SetCurrentKey_Order, Key_RowVersion :2002). A table whose rows
    /// outlived their notes refuses. [`Self::hide_held_versions`] undoes it after the method.
    pub(crate) fn show_held_versions(&mut self, method: RecordOp, rec: &Rec) -> Result<Option<HeldView>, Signal> {
        use RecordOp::*;
        let read = matches!(
            method,
            Find | FindFirst | FindLast | FindSet | Next | Count | IsEmpty | DeleteAll | ModifyAll
        );
        if !read || !rec.borrow().temporary {
            return Ok(None);
        }
        let t = self.table(rec)?;
        let Some(pos) = self.row_version_pos(&t) else {
            return Ok(None);
        };
        let named = {
            let r = rec.borrow();
            r.filters.iter().any(|f| f.field == pos) || t.keys.get(r.key).is_some_and(|k| k.contains(&pos))
        };
        if !named {
            return Ok(None);
        }
        if self.outlived_table(&rec.borrow()) {
            return unsupported(OUTLIVED);
        }
        if self.held_versions.runs.is_empty() {
            return Ok(None);
        }
        let cx = self.cx_for(rec, &t)?;
        let Ok(store) = self.store_for(rec) else {
            return Ok(None);
        };
        let mut view = store.clone();
        let mut shown_any = false;
        for mut row in view.stored_rows(&cx, &t) {
            let Some(&Value::BigInteger(v)) = row.get(pos) else {
                continue;
            };
            let Some(h) = self.held_versions.get(v) else {
                continue;
            };
            row[pos] = Value::BigInteger(h.shown);
            Store::modify(&mut view, &cx, &t, row).map_err(store_refused)?;
            shown_any = true;
        }
        if !shown_any {
            return Ok(None);
        }
        assume(Assumption::TempRowVersionHeld);
        let original = std::mem::replace(self.store_for(rec).map_err(|_| store_gone())?, view);
        let buffer = match rec.borrow().fields[pos] {
            Value::BigInteger(v) => v,
            _ => 0,
        };
        rec.borrow_mut().fields[pos] = Value::BigInteger(self.held_versions.shown(buffer));
        Ok(Some(HeldView { original, pos, buffer }))
    }

    /// Puts back the store [`Self::show_held_versions`] swapped out, with the rows the method inserted, changed or deleted
    /// in the copy, and the buffer's own row version when it still holds the shown one.
    pub(crate) fn hide_held_versions(&mut self, rec: &Rec, view: Option<HeldView>) -> Result<(), Signal> {
        let Some(HeldView { original, pos, buffer }) = view else {
            return Ok(());
        };
        let t = self.table(rec)?;
        let cx = self.cx_for(rec, &t)?;
        let copy = std::mem::replace(self.store_for(rec).map_err(|_| store_gone())?, original);
        let held = self.held_versions.clone();
        let store = self.store_for(rec).map_err(|_| store_gone())?;
        let shown_of = |row: &[Value]| {
            let mut row = row.to_vec();
            if let Value::BigInteger(v) = row[pos] {
                row[pos] = Value::BigInteger(held.shown(v));
            }
            row
        };
        for row in copy.stored_rows(&cx, &t) {
            match store.get(&cx, &t, &t.primary_key(&row)).map_err(store_refused)? {
                None => drop(Store::insert(store, &cx, &t, row).map_err(store_refused)?),
                Some(own) if Self::same_values(&shown_of(&own), &row) => {}
                Some(_) => drop(Store::modify(store, &cx, &t, row).map_err(store_refused)?),
            }
        }
        for own in store.stored_rows(&cx, &t) {
            let pk = t.primary_key(&own);
            if copy.get(&cx, &t, &pk).map_err(store_refused)?.is_none() {
                Store::delete(store, &cx, &t, &pk).map_err(store_refused)?;
            }
        }
        let fields = rec.borrow().fields.to_vec();
        let Value::BigInteger(now) = fields[pos] else {
            return Ok(());
        };
        let stored = store.get(&cx, &t, &t.primary_key(&fields)).map_err(store_refused)?;
        let own = match stored.as_ref().map(|s| &s[pos]) {
            Some(&Value::BigInteger(v)) if held.shown(v) == now => v,
            _ if held.shown(buffer) == now => buffer,
            _ => return Ok(()),
        };
        rec.borrow_mut().fields[pos] = Value::BigInteger(own);
        Ok(())
    }

    /// CalcSums of SystemRowVersion (one of `sums`) of the temporary record `rec` of table `t`, read through `cx`, while a row
    /// of the table holds a noted version: BC raises the not-numeric error (TempRowVersionCopies.al CalcSums_RowVersion, all
    /// rows and a filter on one fresh row; FieldRef.CalcSum, FieldRef_CalcSum :1826), under `temp-row-version-held`. A table
    /// whose rows outlived their notes refuses.
    pub(crate) fn held_version_sum(
        &mut self,
        cx: &AccessContext,
        t: &TableDef,
        rec: &Rec,
        sums: &[usize],
    ) -> Result<(), Signal> {
        let Some(pos) = self.row_version_pos(t) else {
            return Ok(());
        };
        if !rec.borrow().temporary || !sums.contains(&pos) {
            return Ok(());
        }
        if self.outlived_table(&rec.borrow()) {
            return unsupported(OUTLIVED);
        }
        if self.held_versions.runs.is_empty() {
            return Ok(());
        }
        let mut held = false;
        let versions = self.held_versions.clone();
        self.each_row_of(Some(rec), cx, t, &[], |row| {
            held |= matches!(row.get(pos), Some(Value::BigInteger(v)) if versions.get(*v).is_some());
            Ok(())
        })?;
        if !held {
            return Ok(());
        }
        assume(Assumption::TempRowVersionHeld);
        Err(self.not_numeric_sum(t, "timestamp"))
    }
}

/// The refusal of a read of SystemRowVersion of a temporary table whose rows outlived the notes of their versions.
const OUTLIVED: &str = "SystemRowVersion of a temporary row that outlived its session's notes (a SingleInstance codeunit's table read in a later test codeunit, or a restore of the session's data)";

/// The identity of the buffer `r`: its address and its temporary table. The address alone could be a later buffer's after this
/// one is gone; with the table, such a buffer still reads the same held value, only unflagged.
fn writer_of(r: &RecordState) -> (usize, Option<u64>) {
    (std::ptr::from_ref(r) as usize, r.temp_id.as_ref().map(|t| t.id()))
}

fn store_refused(e: al_data::StoreError) -> Signal {
    Signal::unsupported(format!("the shown SystemRowVersion of a temporary table: {e}"))
}

fn store_gone() -> Signal {
    Signal::unsupported("the shown SystemRowVersion of a temporary table whose rows are not measured")
}

#[cfg(test)]
mod tests {
    use super::{Held, HeldVersions, OUTLIVED};
    use crate::{Engine, Session};

    const SRC: &str = r#"
table 50100 Row { fields { field(1; Id; Code[20]) { } } keys { key(PK; Id) { } } }
codeunit 50100 Keeper
{
    SingleInstance = true;
    var
        TempRow: Record Row temporary;
    procedure Fill()
    begin
        TempRow.Init();
        TempRow.Id := 'S';
        TempRow.Insert();
    end;
    procedure Version(): BigInteger
    begin
        TempRow.Get('S');
        exit(TempRow.SystemRowVersion);
    end;
}
"#;

    /// Runs procedure `name` of the SingleInstance codeunit Keeper in `s`.
    fn call(s: &mut Session, name: &str) -> Result<al_builtins::value::Value, al_builtins::native::Signal> {
        let keeper = (s.engine.program.objects.iter())
            .position(|o| o.name == "Keeper")
            .expect("Keeper");
        let ri = (s.engine.program.objects[keeper].routines.iter())
            .position(|r| r.name == name)
            .expect(name);
        let inst = s.codeunit_instance(keeper);
        s.call(keeper, ri, inst, vec![]).map(|(v, _)| v)
    }

    fn session() -> Session {
        let l = al_testkit::compile(SRC);
        Session::new(Engine::new(l.program.clone(), al_testkit::blocked(&l)))
    }

    fn refused(r: Result<al_builtins::value::Value, al_builtins::native::Signal>) -> bool {
        matches!(r, Err(e) if format!("{e:?}").contains(OUTLIVED))
    }

    /// The fresh row reads 0 in its own session; after the SingleInstance codeunit moved to the next session, its row
    /// holds a row version no note of that session explains, and the read refuses.
    #[test]
    fn a_temporary_row_moved_to_the_next_session_refuses_its_row_version() {
        let mut first = session();
        call(&mut first, "Fill").expect("Fill");
        assert!(matches!(
            call(&mut first, "Version"),
            Ok(al_builtins::value::Value::BigInteger(0))
        ));
        let moved = first.take_single_instances();
        let mut second = Session::new(first.engine.clone());
        second.continue_temp_ids(&moved);
        second.adopt_single_instances(moved);
        assert!(refused(call(&mut second, "Version")));
    }

    /// A restore of the session's data forgets the notes above the restored row version; the temporary row it leaves
    /// refuses its row version.
    #[test]
    fn a_temporary_row_a_restore_leaves_refuses_its_row_version() {
        let mut s = session();
        let before = s.capture_baseline();
        call(&mut s, "Fill").expect("Fill");
        s.restore_baseline(&before);
        assert!(refused(call(&mut s, "Version")));
    }

    #[test]
    fn noted_versions_keep_their_shown_value_and_are_forgotten_above_a_version() {
        let mut z = HeldVersions::default();
        let held = |shown| Held {
            shown,
            pinned: false,
            writer: (0, None),
        };
        for v in [3, 4, 5, 9, 12, 13] {
            z.note(v, held(0));
        }
        z.note(14, held(7));
        assert_eq!(
            z.runs.iter().map(|&(s, e, _)| (s, e)).collect::<Vec<_>>(),
            vec![(3, 5), (9, 9), (12, 13), (14, 14)]
        );
        assert!([3, 4, 5, 9, 12, 13].iter().all(|&v| z.shown(v) == 0));
        assert_eq!(z.shown(14), 7);
        assert!(
            [1, 2, 6, 8, 10, 11, 15]
                .iter()
                .all(|&v| z.get(v).is_none() && z.shown(v) == v)
        );
        z.forget_above(12);
        assert_eq!(
            z.runs.iter().map(|&(s, e, _)| (s, e)).collect::<Vec<_>>(),
            vec![(3, 5), (9, 9), (12, 12)]
        );
        z.forget_above(7);
        assert_eq!(z.runs.len(), 1);
    }
}
