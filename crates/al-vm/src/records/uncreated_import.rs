//! A record after `Media.ImportStream` or `MediaSet.ImportStream` from an InStream that was never created: the import itself, and
//! what the variable then runs (corpus:"LT UH Streams After Import"). The cells are listed by
//! `al_builtins::stream_cleared::UncreatedImport`; this module checks the facts of the record and the call.
//!
//! The import marks the record with `UNCREATED_IMPORT_BUFFER`, under which every use of its buffer refuses. The note
//! `RecordState::uncreated_import` lets the measured uses through: a read of the imported field by `HasValue`, `MediaId` or
//! `Count` ([`Session::read_media_receiver`]), and the `Insert()` or `Modify()` that follows
//! ([`Session::uncreated_import_write`]). As in the steps, one procedure call declares the variable (no parameter, global or
//! array element), imports into it and uses it, with no Commit, rollback or write to the table's store in between. The note
//! ends at any record method on the variable (the measured write too), any write of one of its fields, any whole record
//! written into it and any builtin given the variable, and a copy never holds it; the mark stays.

use super::*;
use crate::Frame;
use crate::exec::BuiltinSite;
use crate::globaltriggers::GlobalOp;
use crate::hostvalues::SYSTEM_ID;
use crate::state::WriteOfAl;
use al_builtins::builtin_id::{BuiltinId, ids};
use al_builtins::library_kind::LibraryKind;
use al_builtins::stream_cleared::{CallMoment, ImportedInto, UNCREATED_IMPORT_BUFFER, UncreatedImport};
use al_builtins::value::DirtyBase;
use al_ir as ir;

/// Whether builtin `id` reads its Media or MediaSet receiver through [`Session::read_media_receiver`].
pub(crate) fn reads_imported_media(id: BuiltinId) -> bool {
    matches!(
        id,
        ids::MEDIA_HASVALUE_1 | ids::MEDIA_MEDIAID_1 | ids::MEDIASET_COUNT_1 | ids::MEDIASET_MEDIAID_1
    )
}

/// A builtin given record variables as operands (Page.GetRecord, RecordRef.SetTable, ...) may write their buffers: it ends
/// their note, and an import after it starts none.
#[inline]
pub(crate) fn uncreated_import_end_for_operands(operands: &[Value]) {
    for v in operands {
        if let Value::Record(r) = v
            && !r.borrow().uncreated_import.ended
        {
            r.borrow_mut().uncreated_import.end();
        }
    }
}

impl Session {
    /// `Media.ImportStream` and `MediaSet.ImportStream` from an InStream never created, on a field of a record: hands the
    /// record that holds the field to the owner of the measured cells (`al_builtins::stream_cleared::import_from_uncreated`).
    /// `None` to go on.
    pub(crate) fn media_import_from_uncreated(
        &mut self,
        site: &BuiltinSite,
        recv: Option<&Value>,
        values: &[Value],
        f: &mut Frame,
    ) -> Result<Option<Value>, Signal> {
        let set = match site.id {
            ids::MEDIA_IMPORTSTREAM_1 | ids::MEDIA_IMPORTSTREAM_2 => false,
            ids::MEDIASET_IMPORTSTREAM_1 => true,
            _ => return Ok(None),
        };
        let uncreated = matches!(values.first(), Some(Value::Library(_, h))
            if matches!(&*h.borrow(), al_builtins::value::LibraryValue::Empty));
        let Some(ir::Arg::Ref(ir::Place::Field(rec, field))) = &site.receiver_arg else {
            return Ok(None);
        };
        if !uncreated {
            return Ok(None);
        }
        let Value::Record(r) = self.read(rec, f)? else {
            return Ok(None);
        };
        let blank = matches!(recv, Some(Value::Guid(g)) if *g == [0; 16]);
        let into = if self.declared_by_call(rec, f) && self.tx.try_depth == 0 {
            self.imported_into(&r)?
        } else {
            None
        };
        let note = into.map(|into| UncreatedImport {
            field: *field,
            set,
            into,
            commits: self.commits,
            store_changes: self.store_changes(&r),
            at: self.call_moment(),
        });
        Ok(al_builtins::stream_cleared::import_from_uncreated(
            site.ret_used,
            set,
            blank,
            &mut r.borrow_mut(),
            values,
            note,
        ))
    }

    /// The call that runs now, and the rollbacks up to now.
    pub(crate) fn call_moment(&self) -> CallMoment {
        CallMoment {
            depth: self.call_stack.len(),
            rollbacks: self.rollbacks,
        }
    }

    /// Whether `place` is a variable the routine of `f` declares, as the steps' records are. A parameter is not: it may be the
    /// caller's global variable or array element, or a copy. A named return value is not: no step returns its record.
    fn declared_by_call(&self, place: &ir::Place, f: &Frame) -> bool {
        let routine = &self.engine.program.objects[f.object].routines[f.routine];
        matches!(place, ir::Place::Local(slot) if *slot >= routine.params && routine.ret_local != Some(*slot))
    }

    /// Which record of corpus:"LT UH Streams After Import"/Step `rec` is: `None` for any other state.
    fn imported_into(&mut self, rec: &Rec) -> Result<Option<ImportedInto>, Signal> {
        let t = self.table(rec)?;
        let store_changes = self.store_changes(rec);
        let initial = self.initial_fields(t.object as usize);
        // Asked only after the variable's own Insert, which asked the global triggers of the table itself.
        // The answer is that of the import: a manual subscriber unbound since the Insert is not seen. A field or a store it
        // wrote is, below.
        let own_row = !rec.borrow().temporary && rec.borrow().own_read.0.is_some();
        let insert_ran_code = own_row && self.write_runs_code(&t, RecordOp::Insert)?;
        let now = self.call_moment();
        let r = rec.borrow();
        if !crate::assigned_audit::default_variable(&r)
            || r.security_filtering != 0
            || r.position.is_some()
            || r.unpinned_buffer.is_some()
            || r.uncreated_import.ended
        {
            return Ok(None);
        }
        // The record methods the variable ran: `ops`, or `DeleteAll()` and then `ops`. The steps of a database record start with a
        // DeleteAll on it (corpus:"LT UH Streams After Import"/Step), which writes no buffer
        // ([`Session::uncreated_import_before_delete_all`]); the temporary record ran none.
        let ran = |ops: &[RecordOp]| {
            let m = &r.methods;
            let after_delete_all: Vec<_> = std::iter::once(RecordOp::DeleteAll)
                .chain(ops.iter().copied())
                .collect();
            (m.calls as usize == ops.len() && m.others_are(ops))
                || (!r.temporary && m.calls as usize == ops.len() + 1 && m.others_are(&after_delete_all))
        };
        // Only the key is assigned: every other field holds its initial value. An Insert, also one under way, writes the system
        // fields.
        let key = &t.keys[0];
        let key_assigned = key.iter().all(|&i| !r.fields[i].identical(&initial[i]));
        let initial_but =
            |skip: &dyn Fn(usize) -> bool| (0..r.fields.len()).all(|i| skip(i) || r.fields[i].identical(&initial[i]));
        let never_stored = ran(&[]) && !r.inserted && r.row_origin.is_none() && initial_but(&|i| key.contains(&i));
        // Nothing but the variable's own `Insert()`, a statement of this call that ran no AL code: no other record method, field
        // write, Commit, rollback or write to the store after it.
        let own_insert = ran(&[RecordOp::Insert])
            && r.inserted
            && !insert_ran_code
            && matches!(r.is_dirty_base, DirtyBase::Synced)
            && initial_but(&|i| key.contains(&i) || t.fields[i].id >= SYSTEM_ID)
            && r.own_read.0.as_ref().is_some_and(|m| {
                !m.got
                    && !m.cleared
                    && m.statement == Some(now)
                    && m.commits == self.commits
                    && m.store_changes == store_changes
            });
        if !key_assigned {
            return Ok(None);
        }
        Ok(match (r.temporary, never_stored, own_insert) {
            (false, true, false) => Some(ImportedInto::New),
            (false, false, true) => Some(ImportedInto::Inserted),
            (true, true, false) => Some(ImportedInto::Temporary),
            _ => None,
        })
    }

    /// Whether the call that ran `import` runs now, with no Commit, no rollback and no write to the store of `rec`'s table since.
    fn nothing_since_import(&mut self, rec: &Rec, import: &UncreatedImport) -> bool {
        import.at == self.call_moment()
            && import.commits == self.commits
            && import.store_changes == self.store_changes(rec)
    }

    /// A DeleteAll starts on `rec`. The steps call `DeleteAll()` on the untouched variable of a database table without
    /// subscribers (corpus:"LT UH Streams After Import"/Step); after any other one an import into the variable starts no note.
    /// It asks no global trigger setup, which AL code sees: [`Session::uncreated_import_after_delete_all`].
    pub(super) fn uncreated_import_before_delete_all(&mut self, rec: &Rec, args: &[Value]) -> Result<(), Signal> {
        if !self.may_start_note(rec)? {
            return Ok(());
        }
        let t = self.table(rec)?;
        let initial = self.initial_fields(t.object as usize);
        let untouched = rec
            .borrow()
            .fields
            .iter()
            .zip(initial.iter())
            .all(|(v, i)| v.identical(i));
        let mut listened = |event| self.listened(&t, event, None);
        // An answer that is not known refuses later, at the use of the record after an import, not here.
        let runs_code =
            listened("onbeforedeleteevent").unwrap_or(true) || listened("onafterdeleteevent").unwrap_or(true);
        if !args.is_empty() || !untouched || runs_code {
            rec.borrow_mut().uncreated_import.end();
        }
        Ok(())
    }

    /// The DeleteAll on `rec` ended, `ok` without an error. It asked the table's global trigger setup itself: one that failed or
    /// whose global trigger is not known to be off lets no later import start a note.
    pub(super) fn uncreated_import_after_delete_all(&mut self, rec: &Rec, ok: bool) -> Result<(), Signal> {
        if self.may_start_note(rec)? && !(ok && self.global_known_off(&*self.table(rec)?, GlobalOp::Delete)) {
            rec.borrow_mut().uncreated_import.end();
        }
        Ok(())
    }

    /// Whether an import into `rec` after a DeleteAll may start a note: a database record with a Media or MediaSet field
    /// whose state has not ended.
    fn may_start_note(&self, rec: &Rec) -> Result<bool, Signal> {
        let r = rec.borrow();
        if r.temporary || r.uncreated_import.ended {
            return Ok(false);
        }
        let media = |f: &al_data::FieldDef| matches!(f.ty, RtType::Library(LibraryKind::Media | LibraryKind::MediaSet));
        Ok(self.table(rec)?.fields.iter().any(media))
    }

    /// Whether an `Insert()` or `Modify()` (no RunTrigger) of a row of `t` runs AL code: a subscriber of its table events or a
    /// global trigger. Any other method: true.
    fn write_runs_code(&mut self, t: &TableDef, method: RecordOp) -> Result<bool, Signal> {
        let (global, before, after) = match method {
            RecordOp::Insert => (GlobalOp::Insert, "onbeforeinsertevent", "onafterinsertevent"),
            RecordOp::Modify => (GlobalOp::Modify, "onbeforemodifyevent", "onaftermodifyevent"),
            _ => return Ok(true),
        };
        Ok(self.listened(t, before, None)? || self.listened(t, after, None)? || self.global_enabled(t, global)?)
    }

    /// The Media or MediaSet value at `place`, the receiver of builtin `id` ([`reads_imported_media`]): the field an import
    /// from an InStream never created left empty where the corpus measured `id` on it, else the plain read.
    pub(crate) fn read_media_receiver(
        &mut self,
        place: &ir::Place,
        id: BuiltinId,
        f: &mut Frame,
    ) -> Result<Value, Signal> {
        let ir::Place::Field(base, field) = place else {
            return self.read(place, f);
        };
        let record = self.read(base, f)?;
        let noted = match &record {
            Value::Record(r) if r.borrow().unpinned_buffer == Some(UNCREATED_IMPORT_BUFFER) => {
                r.borrow().uncreated_import.note.map(|i| (r.clone(), i))
            }
            _ => None,
        };
        let Some((r, _)) = noted.filter(|(r, i)| {
            i.field == *field
                && i.measures_read(id)
                && self.declared_by_call(base, f)
                && self.nothing_since_import(r, i)
        }) else {
            let value = self.read_record_field(record.clone(), *field)?;
            return Ok(match (&record, &value) {
                // `Count` of a blank set is 0 (`records/media_company.rs`).
                (Value::Record(r), Value::Guid(set))
                    if id == ids::MEDIASET_COUNT_1 && self.set_of_other_company(r, *set) =>
                {
                    Value::Guid([0; 16])
                }
                _ => value,
            });
        };
        r.borrow_mut().unpinned_buffer = None;
        let v = self.read_record_field(record, *field);
        r.borrow_mut().unpinned_buffer = Some(UNCREATED_IMPORT_BUFFER);
        v
    }

    /// Record method `method` on a record marked `UNCREATED_IMPORT_BUFFER`: ends the note, and runs the measured write, the
    /// statement `Insert()` or `Modify()` that runs no AL code and writes its row ([`Self::nothing_since_import`]). `None`: any other call, for the rules of the mark. A write that fails or finds its key taken is not
    /// measured and refuses.
    pub(super) fn uncreated_import_write(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        args: &mut [Value],
    ) -> Result<Option<Value>, Signal> {
        let note = rec.borrow().uncreated_import.note;
        rec.borrow_mut().uncreated_import.end();
        let Some(import) = note else {
            return Ok(None);
        };
        let of_al = match method {
            RecordOp::Insert => WriteOfAl::Insert,
            RecordOp::Modify => WriteOfAl::Modify,
            _ => return Ok(None),
        };
        let statement = args.is_empty()
            && !self.ret_used
            && !self.through_recordref
            && self.tx.write_of_al == Some(of_al)
            && self.tx.try_depth == 0;
        if !import.measures_write(method) || !statement || !self.nothing_since_import(rec, &import) {
            return Ok(None);
        }
        let t = self.table(rec)?;
        if self.write_runs_code(&t, method)? {
            return Ok(None);
        }
        let mark = rec.borrow_mut().unpinned_buffer.take();
        let r = self.record_op_inner(method, rec, args);
        rec.borrow_mut().unpinned_buffer = mark;
        match r {
            Ok(v) if rec.borrow().inserted => Ok(Some(v)),
            Err(Signal::Error(_)) | Ok(_) => unsupported(UNCREATED_IMPORT_BUFFER),
            Err(other) => Err(other),
        }
    }
}
