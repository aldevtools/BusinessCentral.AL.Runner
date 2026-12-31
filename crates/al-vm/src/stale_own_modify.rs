//! A Modify(true) through a stale buffer the stale-buffer rule refuses (`records/stale_rule.rs`): the table's OnModify trigger
//! runs on the buffer, with xRec the buffer itself, then the write raises DB:RecordChanged and the row stays. Measured for the
//! buffers of the variable's own write and for a committed-read buffer, at 1, 2 and 4 Commits, beside Inserts, Modifies,
//! Deletes, DeleteAll and LockTable of another table, after a Get, a FindSet, a rollback and a guarded run (record/crud/
//! corpus:"REC StaleMx Probe": `buf=` one more than before in all 47 refused Modify(true) cells; corpus:"LT Y27 Stale Other Var"/Y27_2C_Nothing, corpus:"LT Y27 Stale Other Var"/Y27_3C_Nothing,
//! al-runner issue 6522; Y27StaleOwnInsertMore.al:650). A table extension's modify triggers, modify event subscribers and the
//! OnDatabaseModify global trigger are not pinned there: with any of them the error comes before the trigger, as before.

use crate::Session;
use crate::globaltriggers::GlobalOp;
use crate::version_entry::FailedInsertModify;
use al_builtins::failed_insert::FailedInsert;
use al_builtins::filter::FilterExpr;
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{DatabaseHookEffect, RecordState, RtType, Value, VersionHow, VersionVia};
use al_data::TableDef;
use std::cell::RefCell;
use std::rc::Rc;

type Rec = Rc<RefCell<RecordState>>;

/// A statement Get through an ordinary Record by a single Integer primary key.
pub(crate) enum HookGet {
    None,
    Integer { table: u32, id: i32, accesses: u64 },
    FilteredStock { step: u8, accesses: u64 },
    Unmeasured,
}

impl HookGet {
    /// Corpus PR 2037, FailedInsertDatabaseHookEffects.al. A held TestPage row and
    /// a buffered Query row can be read without another store access. Admit only
    /// the calls used to inspect the callback key, set its range or issue Get.
    /// The buffer and read checks still validate the effect of those calls.
    pub(crate) fn note_call(&mut self, id: al_builtins::builtin_id::BuiltinId, base_caller: Option<&str>) {
        use al_builtins::builtin_id::ids;
        // Filtered copies only. The two setup Gets advance the step to 2.
        // The Record dispatch still checks the exact IsEmpty call and its result.
        if let Self::FilteredStock { step, .. } = self
            && matches!(
                (*step, base_caller, id.written_base()),
                (0, Some("GlobalTriggerManagement"), ids::SESSION_GETEXECUTIONCONTEXT_1)
                    | (0, Some("Change Log Management"), ids::RECORDREF_ISTEMPORARY_1)
                    | (
                        2,
                        Some("API Webhook Notification Mgt."),
                        ids::RECORDREF_ISTEMPORARY_1 | ids::RECORD_ISEMPTY_1
                    )
            )
        {
            return;
        }
        if !matches!(
            id.written_base(),
            ids::RECORDREF_NUMBER_1
                | ids::RECORDREF_FIELD_2
                | ids::FIELDREF_VALUE_1
                | ids::FIELDREF_SETRANGE_1
                | ids::FIELDREF_GETFILTER_1
                | ids::RECORD_GET_1
        ) {
            *self = Self::Unmeasured;
        }
    }
}

struct DatabaseHookBuffer {
    before: RecordState,
    db_reads: u32,
    filtered: bool,
    accesses: u64,
}

impl DatabaseHookBuffer {
    /// The equality-range cell changes only its filter. Everything else that selects or orders rows must stay put.
    fn kept_view_except_filters(&self, rec: &RecordState) -> bool {
        let before = &self.before;
        before.table == rec.table
            && before.temporary == rec.temporary
            && before.company == rec.company
            && before.change_company_called == rec.change_company_called
            && before.filter_group == rec.filter_group
            && crate::records::same_filters(&before.decimal_cut_filters, &rec.decimal_cut_filters)
            && before.key == rec.key
            && before.adhoc == rec.adhoc
            && before.ascending == rec.ascending
            && before.field_descending == rec.field_descending
            && before.marked_only == rec.marked_only
            && before.marks.len() == rec.marks.len()
            && before
                .marks
                .iter()
                .zip(&rec.marks)
                .all(|(a, b)| crate::records::same_key(a, b))
            && before.security_filtering == rec.security_filtering
            && before.security_filtering_unpinned == rec.security_filtering_unpinned
            && before.security_filtering_array == rec.security_filtering_array
            && before.read_isolation.assigned() == rec.read_isolation.assigned()
            && before.auto_calc == rec.auto_calc
            && before.load.list == rec.load.list
            && before.load.partial == rec.load.partial
    }

    fn effect(
        &self,
        session: &Session,
        table: &TableDef,
        rec: &RecordState,
        get: Option<HookGet>,
    ) -> DatabaseHookEffect {
        use DatabaseHookEffect::{OneReadOrFilter, Unchanged, Unmeasured};
        if !self.kept_view_except_filters(rec) || !Session::same_values(&self.before.fields, &rec.fields) {
            return Unmeasured;
        }
        // The store counts accesses even when a Query, RecordRef or FieldRef bypasses Record dispatch.
        // Match the entire callback against just the permitted AL call. The logical count also catches
        // cached reads. A reset of either observation cannot prove a read-free callback.
        let allowed = match &get {
            Some(HookGet::None) => 0,
            Some(HookGet::Integer { accesses, .. } | HookGet::FilteredStock { accesses, .. }) => *accesses,
            Some(HookGet::Unmeasured) | None => return Unmeasured,
        };
        if session.store.accesses().checked_sub(self.accesses) != Some(allowed) {
            return Unmeasured;
        }
        let reads = session.tx.open.locks.db_reads.checked_sub(self.db_reads);
        if crate::records::same_filters(&self.before.filters, &rec.filters) {
            if reads == Some(0) {
                return Unchanged;
            }
            if reads == Some(3) && matches!(get, Some(HookGet::FilteredStock { step: 3, .. })) {
                return DatabaseHookEffect::FilteredStockReads;
            }
            if reads == Some(1)
                && let Some(HookGet::Integer {
                    table: get_table, id, ..
                }) = get
            {
                let read = [Value::Integer(id)];
                let same_table_row = rec.version_entry.0.as_ref().is_some_and(|held| {
                    crate::records::same_key(&held.source.key, &read)
                        || crate::records::same_key(&table.primary_key(&self.before.fields), &read)
                });
                let objects = &session.engine.program.objects;
                if if get_table == table.object {
                    same_table_row
                } else {
                    objects[get_table as usize].app == objects[table.object as usize].app
                } {
                    return OneReadOrFilter;
                }
            }
        } else if reads == Some(0)
            && self.before.filters.is_empty()
            && let [filter] = rec.filters.as_slice()
            && let [key] = table.keys[0].as_slice()
            && filter.group == 0
            && filter.field == *key
            && matches!(&filter.expr, FilterExpr::Range(Some(Value::Integer(lo)), Some(Value::Integer(hi))) if lo == hi)
        {
            return OneReadOrFilter;
        }
        Unmeasured
    }
}

impl Session {
    /// The error of a refused stale Modify, after the OnModify trigger (see the module comment). `pk` is the row's key, `theirs`
    /// the stored row's version.
    pub(crate) fn stale_own_insert_modify_refused(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        run: bool,
        pk: &[Value],
        theirs: i64,
    ) -> Result<Signal, Signal> {
        let i = t
            .fields
            .iter()
            .position(|f| f.id == 2_000_000_005)
            .expect("a table with SystemRowVersion");
        let (origin, company) = {
            let r = rec.borrow();
            let mine = if let Value::BigInteger(n) = &r.fields[i] { *n } else { 0 };
            (r.row_origin.filter(|o| o.version == mine), r.company.clone())
        };
        let trigger = self.table_trigger(t, "OnModify");
        let hooks = self.modify_hooks(t)?;
        let runs_first = match origin {
            // The rule refused it, so the open transaction has a measured shape.
            Some(o) if o.own_write && !o.lock_only => true,
            // A committed-read buffer is refused whatever the open transaction did; the trigger order is measured where the
            // rule knows the shape (corpus:"REC StaleMx Probe" CommittedRead_*).
            Some(o) if !o.own_write && run && trigger.is_some() && !hooks => {
                // With a locking ReadIsolation read in the open transaction the order is measured for own-write buffers only
                // (corpus:"CRT Stale Other Row Tests").
                let write = crate::records::StaleWrite::Modify { run_trigger: run };
                let contact = match self.open_tx_contact(t, &company, pk, o, theirs, write) {
                    Ok(_) if self.locking_read_in_tx() => Err("after a ReadIsolation read that locks"),
                    c => c.map_err(crate::records::NoCell::text),
                };
                if let Err(why) = contact {
                    return Err(Signal::unsupported(format!(
                        "Modify(true) through a stale {} buffer read from a committed row, {why}: whether OnModify runs first is not pinned",
                        t.name
                    )));
                }
                true
            }
            // A TransferFields buffer or one of no origin: not pinned, the error first, as before.
            _ => false,
        };
        self.modify_refused_after_trigger(t, rec, run && runs_first && !hooks)
    }

    /// Whether code but the table's own OnModify runs before a Modify of `t` writes: a table extension's trigger, an
    /// OnBeforeModify subscriber or the database trigger. An OnAfterModify subscriber does not matter: the refused write never
    /// reaches it (Y27StaleOwnInsertMore.al:754 Y27B_2C_SubscriberLogInTx2_NothingAfter_Refused, `log` 1 from the helper's own
    /// Modify only).
    fn modify_hooks(&mut self, t: &TableDef) -> Result<bool, Signal> {
        let ext = (["OnBeforeModify", "OnModify", "OnAfterModify"].iter()).any(|n| !self.ext_triggers(t, n).is_empty());
        Ok(ext || self.listened(t, "onbeforemodifyevent", None)? || self.global_enabled(t, GlobalOp::Modify)?)
    }

    /// DB:RecordChanged for a Modify, after the table's OnModify trigger when `trigger_first`.
    fn modify_refused_after_trigger(&mut self, t: &TableDef, rec: &Rec, trigger_first: bool) -> Result<Signal, Signal> {
        if trigger_first && let Some(tr) = self.table_trigger(t, "OnModify") {
            let x = Self::xrec_handle(rec, rec.borrow().fields.to_vec());
            self.run_trigger(t.object as usize, tr, rec, Some(&x))?;
        }
        self.record_changed(t, rec)
    }

    /// Notes that a guarded Insert of `rec` answered false (the key existed): the buffer keeps the version it had, and a Modify
    /// through it is refused when the row is newer (corpus:"LT Y71 Failed Insert Modify"). The version's entry counts
    /// it. Every failed Insert of a temporary record parts it from its row (`temp_blob_share.rs`).
    pub(crate) fn note_failed_insert(
        &self,
        t: &TableDef,
        rec: &Rec,
        outcome: &Result<Value, Signal>,
        insert_hook: DatabaseHookEffect,
    ) {
        self.cut_temp_blobs(&mut rec.borrow_mut());
        if !(self.ret_used && matches!(outcome, Ok(Value::Boolean(false))) && !rec.borrow().temporary) {
            return;
        }
        if let Some(i) = t.fields.iter().position(|f| f.id == 2_000_000_005) {
            let mut b = rec.borrow_mut();
            let v = if let Value::BigInteger(n) = &b.fields[i] { *n } else { 0 };
            b.failed_insert = Some(Rc::new(FailedInsert {
                version: v,
                writes: self.tx.write_counts.all,
                commits: self.commits,
            }));
            if let Some(e) = b.version_entry.0.as_mut().filter(|e| e.source.version == v) {
                e.failed_inserts += 1;
                e.failed_insert_hook = insert_hook;
            }
        }
    }

    /// Run the Insert database hook and remember whether it preserved a candidate duplicate buffer.
    pub(crate) fn insert_db_hook(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        of_al: bool,
        [statement, run, keep_id]: [bool; 3],
    ) -> Result<DatabaseHookEffect, Signal> {
        let before = (!statement
            && !run
            && !keep_id
            && self.tx.try_depth == 0
            && !self.through_recordref
            && !rec.borrow().temporary
            && self.global_enabled(t, GlobalOp::Insert)?)
        .then(|| self.failed_insert_hook_buffer(rec, 0))
        .flatten();
        self.observe_failed_insert_hook(t, rec, before, |session| {
            session.global_trigger_of(t, GlobalOp::Insert, rec, None, of_al && statement && !run && !keep_id)
        })
    }

    fn note_failed_insert_hook_get(&mut self, rec: &Rec, args: &[Value], start: u64) {
        let table = self.table(rec);
        let rec = rec.borrow();
        let next = if let [Value::Integer(id)] = args
            && matches!(self.tx.open.locks.failed_insert_hook_get, Some(HookGet::None))
            && !self.through_recordref
            && !self.ret_used
            && !rec.temporary
            && rec.company.is_none()
            && rec.filters.is_empty()
            && rec.load.list == Default::default()
            && rec.auto_calc.is_empty()
            && let Ok(t) = table
            && t.per_company
            // Corpus PR 2037, FailedInsertDatabaseHookEffects.al: Get(123) can also
            // resolve a Code key. Only the declared Integer key belongs to this allowance.
            && let [key] = t.keys[0].as_slice()
            && matches!(t.fields[*key].ty, RtType::Integer)
            && let Some(accesses) = self.store.accesses().checked_sub(start)
        {
            HookGet::Integer {
                table: t.object,
                id: *id,
                accesses,
            }
        } else {
            HookGet::Unmeasured
        };
        self.tx.open.locks.failed_insert_hook_get = Some(next);
    }

    /// The filtered-copy probe with Base Application has two CRM setup reads and an empty subscription
    /// check. Only the matching methods in the Microsoft Base Application callback can consume these slots.
    pub(crate) fn note_failed_insert_hook_read(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        args: &[Value],
        result: &Result<Value, Signal>,
        start: u64,
    ) {
        let Some(HookGet::FilteredStock { step, accesses }) = self.tx.open.locks.failed_insert_hook_get else {
            if method == RecordOp::Get {
                self.note_failed_insert_hook_get(rec, args, start);
            }
            return;
        };
        let next = if self.filtered_stock_read_matches(step, method, &rec.borrow(), args, result)
            && let Some(delta) = self.store.accesses().checked_sub(start)
            && let Some(accesses) = accesses.checked_add(delta)
        {
            HookGet::FilteredStock {
                step: step + 1,
                accesses,
            }
        } else {
            HookGet::Unmeasured
        };
        self.tx.open.locks.failed_insert_hook_get = Some(next);
    }

    fn filtered_stock_read_matches(
        &self,
        step: u8,
        method: RecordOp,
        rec: &RecordState,
        args: &[Value],
        result: &Result<Value, Signal>,
    ) -> bool {
        if self.through_recordref || rec.company.is_some() || !args.is_empty() {
            return false;
        }
        let (Some(&object), Some(frame)) = (self.frames.last(), self.call_stack.last()) else {
            return false;
        };
        let program = &self.engine.program;
        let caller = &program.objects[object];
        let table = &program.objects[rec.table as usize];
        if program.apps[caller.app as usize].id != al_ir::BASE_APPLICATION_APP_ID || !rec.filters.is_empty() {
            return false;
        }
        let Some(routine) = caller.routines.get(frame.routine) else {
            return false;
        };
        let site = (caller.name.as_str(), routine.name.as_str(), table.name.as_str());
        match (step, method, site) {
            (0, RecordOp::Get, ("CRM Integration Management", "ReactivateJobForTable", "CDS Connection Setup"))
            | (1, RecordOp::Get, ("CRM Connection Setup", "IsEnabled", "CRM Connection Setup")) => {
                caller.app == table.app && matches!(result, Ok(Value::Boolean(false)))
            }
            (
                2,
                RecordOp::IsEmpty,
                ("API Webhook Notification Mgt.", "GetSubscriptions", "API Webhook Subscription"),
            ) => {
                program.apps[table.app as usize].id == crate::platform::objects::al_sema_platform_app_id()
                    && matches!(result, Ok(Value::Boolean(true)))
            }
            _ => false,
        }
    }

    fn observe_failed_insert_hook(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        before: Option<DatabaseHookBuffer>,
        run: impl FnOnce(&mut Self) -> Result<(), Signal>,
    ) -> Result<DatabaseHookEffect, Signal> {
        let Some(before) = before else {
            run(self)?;
            return Ok(DatabaseHookEffect::Unmeasured);
        };
        let initial = if before.filtered {
            HookGet::FilteredStock { step: 0, accesses: 0 }
        } else {
            HookGet::None
        };
        let outer = self.tx.open.locks.failed_insert_hook_get.replace(initial);
        let result = run(self);
        let get = std::mem::replace(&mut self.tx.open.locks.failed_insert_hook_get, outer);
        result?;
        Ok(before.effect(self, t, &rec.borrow(), get))
    }

    /// Only assigned FindSet/Next candidates need a snapshot around a database hook.
    fn failed_insert_hook_buffer(&self, rec: &Rec, failed_inserts: u32) -> Option<DatabaseHookBuffer> {
        let buffer = rec.borrow();
        buffer
            .version_entry
            .0
            .as_ref()
            .filter(|held| {
                held.failed_inserts == failed_inserts
                    && matches!(
                        held.source.how,
                        VersionHow::FindSet
                            | VersionHow::FindSetNext
                            | VersionHow::FindSetNextAfterModify
                            | VersionHow::FilteredBatchFindSet
                    )
                    && held.via == VersionVia::Assigned
            })
            .map(|held| DatabaseHookBuffer {
                before: buffer.working_copy(),
                db_reads: self.tx.open.locks.db_reads,
                accesses: self.store.accesses(),
                filtered: held.source.how == VersionHow::FilteredBatchFindSet,
            })
    }

    /// A buffer whose Insert failed on the existing key and whose row another writer changed since it was read cannot be saved,
    /// with no Commit in between (Y71FailedInsertModify.al:FailedInsert_ThenModify_*). A buffer never read (version 0) writes.
    /// So does one whose version came from its own Modify of another row, or reached it after the open transaction had
    /// written or locked the table, unless its target was sent in one insert batch with a later row (`version_entry.rs`
    /// `version_after_table_write`).
    pub(crate) fn finish_modify_database_checks(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        xrec: Option<&Rec>,
        stored: Option<&[Value]>,
        (run, ret_used): (bool, bool),
        entry: (&[Value], Option<&Value>, u64),
    ) -> Result<Option<i64>, Signal> {
        let before_callback =
            (!run && !ret_used && !rec.borrow().temporary && self.global_enabled(t, GlobalOp::Modify)?)
                .then(|| self.failed_insert_hook_buffer(rec, 1))
                .flatten();
        let modify_hook = self.observe_failed_insert_hook(t, rec, before_callback, |session| {
            session.global_trigger(t, GlobalOp::Modify, rec, xrec)
        })?;
        self.before_row_write(t, rec, Some(entry))?;
        if self.is_user_row(t, rec.borrow().temporary) {
            self.user_before_modify(t, rec)?;
        }
        self.check_code_storage(t, rec, true)?;
        self.check_failed_insert_stale(t, rec, stored, ret_used, modify_hook)
    }

    fn check_failed_insert_stale(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        stored: Option<&[Value]>,
        ret_used: bool,
        modify_hook: DatabaseHookEffect,
    ) -> Result<Option<i64>, Signal> {
        let (Some(row), Some(i)) = (stored, t.fields.iter().position(|f| f.id == 2_000_000_005)) else {
            return Ok(None);
        };
        let failed = rec.borrow_mut().failed_insert.take();
        let version = |v: &Value| if let Value::BigInteger(n) = v { *n } else { 0 };
        let mine = version(&rec.borrow().fields[i]);
        // Only while the buffer still holds the version it had at the failed Insert (a Get since gives it a new one).
        let theirs = version(&row[i]);
        if let Some(failed) = failed.filter(|f| f.version != 0 && f.version == mine && mine < theirs) {
            return match self.version_after_table_write(t, rec, &failed, row, ret_used, modify_hook)? {
                FailedInsertModify::WithDatabaseHooks => Ok(Some(mine)),
                FailedInsertModify::Allowed => Ok(None),
                FailedInsertModify::RecordChanged => Err(self.record_changed(t, rec)?),
            };
        }
        Ok(None)
    }

    /// Refuses a Modify through a stale buffer before its events run (`stale_verdict` Refused). After a failed Insert the events
    /// and triggers run first and the write raises (`check_failed_insert_stale`; corpus:"LT Y71 Failed Insert Modify":
    /// FailedInsert_ThenModify_CommitBetween `BeforeModify:No,BeforeModify:No`). `versions`: the buffer's, the stored row's.
    pub(crate) fn refuse_stale_modify(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        cx: &al_data::AccessContext,
        pk: &[Value],
        run: bool,
        versions: (i64, i64),
    ) -> Result<(), Signal> {
        let failed = (rec.borrow().failed_insert.clone()).filter(|f| f.version != 0 && f.version == versions.0);
        // A committed-read buffer refused with OnModify first is measured for a Get buffer only (corpus:"REC StaleMx Probe" CommittedRead_*
        // `get_committed`); Y89StaleFind.al writes Find buffers with Modify(false) and Delete only (docs/probes-needed.md).
        let find_buffer = rec
            .borrow()
            .row_origin
            .is_some_and(|o| o.version == versions.0 && !o.own_write && o.from_find);
        let write = crate::records::StaleWrite::Modify { run_trigger: run };
        let verdict = self.stale_verdict(t, rec, cx, pk, versions.1, write)?;
        if verdict == crate::records::StaleVerdict::ChangedSinceFreeRead {
            let hooks = self.modify_hooks(t)?;
            return Err(self.modify_refused_after_trigger(t, rec, run && !hooks)?);
        }
        if verdict == crate::records::StaleVerdict::ChangedUnderCard {
            // corpus-pr3180:"LT SW Loop Tests"/CommittedRow_Page_Raises
            let mut raised = self.record_changed(t, rec)?;
            if let Signal::Error(e) = &mut raised {
                e.code = "TestWrapped".into();
            }
            return Err(raised);
        }
        let refused = verdict == crate::records::StaleVerdict::Refused;
        if refused && run && find_buffer {
            let served = match &failed {
                Some(failed) => self.serves_committed_find(t, rec, failed, versions.1)?,
                None => false,
            };
            if !served {
                return al_builtins::native::unsupported(format!(
                    "Modify(true) of a stale committed-read {} buffer from a Find (not pinned)",
                    t.name
                ));
            }
        }
        if refused && failed.is_none() {
            return Err(self.stale_own_insert_modify_refused(t, rec, run, pk, versions.1)?);
        }
        Ok(())
    }
}
