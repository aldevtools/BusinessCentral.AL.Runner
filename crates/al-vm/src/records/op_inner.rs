//! `record_op_inner`: the dispatch of every Record method (moved out of `records.rs`).
//!
//! `record_op_inner`, the dispatch of every Record method (moved out of `records.rs`), and
//! `clear_record` (`Clear` of a record).

use super::sql_range::ModifyCaller;
use super::*;
use crate::filter_order::BareFind;
use crate::shared_elements::held::ResetBy;
use crate::state::{UnpinnedLock, WriteOfAl};
use crate::views::FiltersOf;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// A method that reads the view of `rec`, or gives it to another record, uses the view an XmlPort export restored
    /// (`al_builtins::xport_view`). One that only writes the view does not.
    pub(crate) fn note_view_read(method: RecordOp, rec: &Rec, args: &[Value]) {
        if rec.borrow().filters.xport.restored.is_none()
            || by_value_view::reads_no_view(method)
            || method.writes_filters() && !matches!(method, RecordOp::FilterGroup | RecordOp::CopyFilter)
            || method.writes_order(args.len())
            || matches!(method, RecordOp::FilterGroup | RecordOp::MarkedOnly) && !args.is_empty()
            || matches!(method, RecordOp::Mark | RecordOp::ClearMarks)
        {
            return;
        }
        al_builtins::xport_view::view_used(&rec.borrow());
    }

    /// A method that writes filters moves the write counter of the record it writes (`FilterGeneration`): the receiver,
    /// and for `CopyFilter` its target argument. One that writes the receiver's key or direction moves its order counter.
    pub(super) fn note_filter_write(method: RecordOp, rec: &Rec, args: &[Value]) {
        if method.writes_filters() {
            rec.borrow_mut().filter_generation.bump();
        }
        if method.writes_order(args.len()) {
            rec.borrow_mut().filter_generation.bump_order();
        }
        Self::drop_key_read(method, rec);
        if let (RecordOp::CopyFilter, Some(Value::Record(target))) = (method, args.get(1)) {
            target.borrow_mut().filter_generation.bump();
        }
    }

    /// The record methods that read the database: a call of one on a database record starts the transaction when nothing has
    /// yet (`TxPhase::Read`).
    pub(crate) fn is_read_call(method: RecordOp) -> bool {
        matches!(
            method,
            RecordOp::Get
                | RecordOp::GetBySystemId
                | RecordOp::Find
                | RecordOp::FindFirst
                | RecordOp::FindLast
                | RecordOp::FindSet
                | RecordOp::Next
                | RecordOp::Count
                | RecordOp::IsEmpty
                | RecordOp::CalcFields
                | RecordOp::CalcSums
        )
    }

    /// The `IsEmpty` of G/L Entry the corpus pins in the corpus database's company (`demo_tables` is filled only without
    /// --test-data and --company-data): "G/L entries exist" is Yes at the start of a test, before any test code ran
    /// (corpus:"LT RL WorkDate Start Tests"/WorkDateAtCodeunitStart read, corpus:"LT RL WorkDate Start Tests"/WorkDateAtCodeunitStart expected, BC 27.5, 28.5, 29.0). `IsEmpty` depends only on the
    /// stored rows. It answers only while no code wrote G/L Entry into the store's data since the corpus database
    /// (`MemStore::was_written`, marked below and carried with the rows by every copy of the store: a baseline, its bytes,
    /// a snapshot, and undone with them by a rollback; so install code of the shared install step, an earlier codeunit or
    /// test method and a background session count) and the running test has not either (`demo_written`, which a rollback
    /// undoes too, al-runner issue 9277): a Delete, DeleteAll or Truncate may remove
    /// demo rows the runtime does not hold. The
    /// pinned shape only: database record, session's own company (no
    /// ChangeCompany), no filter in any filter group, not MarkedOnly, outside install code. Count, Find and every other
    /// shape keep the demo-row refusal. The demo-row check skips its refusal for it, and the `IsEmpty` arm answers it after
    /// every step a database read takes (transaction start, deferred inserts, row versions).
    fn demo_gl_entry_is_empty(&self, method: RecordOp, t: &TableDef, rec: &Rec) -> bool {
        if !(method == RecordOp::IsEmpty
            && self.engine.demo_tables.contains(&(t.object as usize))
            && !self.demo_written.contains(t.object)
            && !self.store.was_written(t.object)
            && self.table_id(t) == Some(17))
        {
            return false;
        }
        Self::unfiltered_in_own_company(&rec.borrow()) && !self.install_scope
    }

    /// A database record in the session's own company (no ChangeCompany), with no filter in any filter group and not
    /// MarkedOnly.
    pub(super) fn unfiltered_in_own_company(r: &RecordState) -> bool {
        !r.temporary && r.filters.is_empty() && Self::only_filters_in_own_company(r)
    }

    /// A record in the session's own company whose view differs from a declared variable's in its filters and its order only.
    pub(super) fn only_filters_in_own_company(r: &RecordState) -> bool {
        !r.marked_only && Self::only_filters_and_marks_in_own_company(r)
    }

    /// [`Self::only_filters_in_own_company`], or one with MarkedOnly.
    pub(super) fn only_filters_and_marks_in_own_company(r: &RecordState) -> bool {
        r.company.is_none()
            && !r.change_company_called
            && r.decimal_cut_filters.is_empty()
            && r.run_page_link.is_none()
            // `copy-filters-filter-group` says which group the record stands in, not that a filter may be missing.
            && r.view_assumptions.iter().all(|a| *a == Assumption::CopyFiltersFilterGroup)
    }

    /// The read-side checks of a record operation before it runs: the unseeded-read, coverage and company-table refusals.
    pub(super) fn read_checks(&mut self, method: RecordOp, rec: &Rec, t: &TableDef) -> Result<(), Signal> {
        if matches!(
            method,
            RecordOp::Find
                | RecordOp::FindFirst
                | RecordOp::FindLast
                | RecordOp::FindSet
                | RecordOp::Next
                | RecordOp::Count
                | RecordOp::IsEmpty
                | RecordOp::CalcSums
        ) {
            let temporary = rec.borrow().temporary;
            self.unseeded_read(t, temporary, method.name())?;
            self.group1_record_reads(rec)?;
            self.coverage_read(t, temporary)?;
            // `Count` stays answered (it counts only the companies the runtime knows): refusing it loses the baseline case
            // corpus:"PA Misc Contracts"/Company_Names (69815, `Count() >= 1`). Kept, not pinned.
            if !temporary && self.is_company_table(t) && method != RecordOp::Count {
                self.company_table_read(rec, method.name())?;
            }
        }
        if matches!(
            method,
            RecordOp::Get | RecordOp::GetBySystemId | RecordOp::CalcFields | RecordOp::LoadFields
        ) {
            let temporary = rec.borrow().temporary;
            self.coverage_read(t, temporary)?;
        }
        Ok(())
    }

    /// A Time or DateTime key value the SQL column rounds looks for the rounded row: Get('A', 10:00:00.001) and
    /// Get('A', 10:00:00) find the row stored from 10:00:00.001, Get('A', 10:00:00.002) does not, as it looks for
    /// 10:00:00.003 (corpus:"LT P130 Date Filters"/RH_TimeKey_Milliseconds_InsertGet, corpus:"LT P130 Date Filters"/RH_DateTimeKey_Milliseconds_InsertGet). Through a RecordId
    /// it is not pinned.
    fn get_rounded_key(rec: &Rec, mut pk: Vec<Value>, from_id: bool) -> Result<(Vec<Value>, bool), Signal> {
        let rounds = !rec.borrow().temporary && crate::sqltime::key_rounds(&pk);
        if rounds {
            if from_id {
                return unsupported(
                    "Get of a RecordId whose Time or DateTime key value the SQL column rounds (not pinned)",
                );
            }
            pk = crate::sqltime::rounded_key(&pk);
        }
        Ok((pk, rounds))
    }

    /// The table of `rec`, after marking a record op on it for al-vm `AppGraph::mark_reached` (a table of an app whose
    /// compile used an implied dependency, or one such an app extends; temporary records too).
    fn table_reached(&self, rec: &Rec) -> Result<std::sync::Arc<TableDef>, Signal> {
        let t = self.table(rec)?;
        self.engine.events.apps.mark_reached(t.object as usize);
        Ok(t)
    }

    pub(crate) fn record_op_inner(&mut self, method: RecordOp, rec: &Rec, args: &mut [Value]) -> Result<Value, Signal> {
        self.method_connection_check(rec, method)?;
        self.note_session_company_use(method, rec, args);
        if rec.borrow().unpinned_buffer.is_some() && !self.by_value_view_runs(method, rec)? {
            return self.unpinned_buffer_op(method, rec, args);
        }
        self.record_op_past_mark(method, rec, args)
    }

    /// [`Self::record_op_inner`] past the check of `RecordState::unpinned_buffer`: for a method that runs while the mark
    /// stays on, so that the calls its triggers make still meet it.
    pub(super) fn record_op_past_mark(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        self.view_and_source_marks(method, rec, args)?;
        let t = self.table_reached(rec)?;
        let _operation = self.begin_operation_of(method, rec, args);
        let temporary = rec.borrow().temporary;
        let start = self.tx_call_begins();
        let row_read = self.row_code_read_starts(method, rec, &t, args);
        let table = t.clone();
        let walk = self.lookup_walk_before(method, rec, &t, args)?;
        let held = self.held_read_begins(method, &table, rec)?;
        let server = match temporary {
            true => None,
            false => self.store.server_call_begins(table.object),
        };
        let done = self.as_database_write(method, &table, rec, args, |s, args| {
            s.record_op_checked(t, method, rec, args)
        });
        if let Some(watch) = held {
            self.store.watch_put_back(watch);
        }
        self.lookup_walk_after(method, rec, &table, args, (walk, &done));
        self.row_code_read_ends(row_read, rec, &table, &done);
        self.tx_call_ends(start, done.is_ok());
        if !temporary {
            self.note_company_open_read(method, &table, rec, args, server, &done);
        }
        done
    }

    /// The rest of [`Self::record_op_inner`], past the entry of the operation (`begin_operation_of`).
    fn record_op_checked(
        &mut self,
        t: std::sync::Arc<TableDef>,
        method: RecordOp,
        rec: &Rec,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        crate::blob_transfer::record_write_starts(method, &rec.borrow());
        Self::refuse_filter_in_unpinned_group(method, rec)?;
        if !rec.borrow().temporary {
            self.install_assumed(t.object);
        }
        // A table declared ObsoleteState = Moved is not in the runtime app: AllObj has no row for it and RecordRef.Open
        // fails (metadata/platform-tables/AwTests.al:413-442). What a record of it does is not pinned.
        if self.engine.object_facts.get(t.object as usize).is_some_and(|f| f.moved) {
            return unsupported(format!(
                "{} on table {}, which is declared ObsoleteState = Moved (what BC does is not pinned)",
                method.name(),
                t.name
            ));
        }
        self.table_op_checks(&t, rec, method, args)?;
        self.note_table(t.object, method.writes());
        if (method.writes() || Self::is_read_call(method)) && !rec.borrow().temporary {
            self.note_early_stored_access(t.object);
        }
        self.bg_note_record_method(method, rec, &t);
        if !rec.borrow().temporary {
            self.note_watch_site(t.object);
        }
        self.read_checks_noted(method, rec, &t)?;
        let cx = self.cx_for(rec, &t)?;
        // A Count or IsEmpty of a table whose demo rows the corpus database holds, before the session's own code wrote to it:
        // BC counts 1 Company Information row and 36 Accounting Period rows (session-system/company/
        // corpus:"LT Company Information Values"/QG_CompanyInformation_CorpusRow, corpus:"LT Company Information Values"/QG_AccountingPeriod_CorpusRows) and holds G/L entries
        // (corpus:"LT RL WorkDate Start Tests"/WorkDateAtCodeunitStart#'G/L entries exist' read, corpus:"LT RL WorkDate Start Tests"/WorkDateAtCodeunitStart#'G/L entries exist' `G/L entries exist` Yes); the runtime has
        // only what install code wrote (ADR-047 rejected). A test that writes its own rows is answered, and so is the
        // pinned `IsEmpty` of G/L Entry (`demo_gl_entry_is_empty`). Media Resources holds
        // 46 rows there (metadata/platform-tables/PtCloudTables.al:269 QX_MediaResources_FreshTenantCodes, read with FindSet),
        // so every read of it is refused before the session wrote to it.
        if !rec.borrow().temporary && self.engine.demo_tables.contains(&(t.object as usize)) {
            if method.writes() {
                if self.table_id(&t) == Some(17) {
                    self.store.note_written(t.object);
                }
                if !self.install_scope {
                    self.demo_written.note(t.object);
                }
            } else if (matches!(method, RecordOp::Count | RecordOp::IsEmpty)
                || (self.engine.program.objects[t.object as usize].id == Some(crate::platform::MEDIA_RESOURCES)
                    && matches!(
                        method,
                        RecordOp::Find
                            | RecordOp::FindFirst
                            | RecordOp::FindLast
                            | RecordOp::FindSet
                            | RecordOp::Get
                            | RecordOp::GetBySystemId
                            | RecordOp::Next
                            | RecordOp::CountApprox
                            | RecordOp::CalcSums
                    )))
                && !self.demo_written.contains(t.object)
                && !self.demo_gl_entry_is_empty(method, &t, rec)
            {
                return unsupported(format!(
                    "{} on {} before the test wrote to it: the corpus database holds demo rows there that the runtime does not have (ADR-047 rejected)",
                    method.name(),
                    t.name
                ));
            }
        }
        // A write of General Ledger Setup by the test's own code: the captions of areas 1 and 101 read it (`refuse_setup_caption`).
        if method.writes()
            && !self.gl_setup_written
            && !self.install_scope
            && !rec.borrow().temporary
            && self
                .engine
                .program
                .objects
                .get(t.object as usize)
                .is_some_and(|o| o.id == Some(98))
        {
            self.gl_setup_written = true;
        }
        // The next access of the table raises a deferred duplicate-key Insert, an Insert of another row not (the buffered inserts
        // stay buffered: corpus:"LT P146 TableExt Protected"/P146_Triggers_BaseThenExtension, where
        // `R2.Insert(true)` succeeds and the next Modify raises it). A Get of a page background task's worker in the measured
        // shapes raises nothing (`worker_get_past_deferred`); its other reads are refused before (`hide_queued_from_worker`).
        if insert_buffer::sends_queue(method) && !self.worker_get_past_deferred(method, t.object) {
            self.raise_deferred_insert_of(&t, rec)?;
        }
        if let Some(schema) = self.engine.program.objects[t.object as usize]
            .table
            .as_ref()
            .filter(|_| self.engine.table_facts[t.object as usize].unresolved_init)
        {
            if let Some(f) = schema.fields.iter().find(|f| f.init_text.is_some() && f.init.is_none()) {
                // An InitValue BC accepts at compile time and cannot evaluate when it builds the
                // buffer: Init() on a written record raises, on an untouched one does nothing
                // (corpus:"Test DateTime InitValue"). Nothing else is pinned.
                let messages: std::collections::BTreeSet<&String> = (0..schema.fields.len())
                    .filter_map(|pos| self.engine.unevaluable_init.get(&(t.object, pos)))
                    .collect();
                let only_unevaluable = schema
                    .fields
                    .iter()
                    .enumerate()
                    .filter(|(_, f)| f.init_text.is_some() && f.init.is_none())
                    .all(|(pos, _)| self.engine.unevaluable_init.contains_key(&(t.object, pos)));
                if method == RecordOp::Init && only_unevaluable && messages.len() == 1 {
                    if !rec.borrow().touched {
                        return Ok(Value::Null);
                    }
                    return Err(Signal::Error(Box::new(AlError {
                        message: (*messages.iter().next().expect("one message")).clone(),
                        code: String::new(),
                        call_stack: String::new(),
                        ..Default::default()
                    })));
                }
                return unsupported(format!(
                    "{}.{}: InitValue `{}` is not implemented yet",
                    t.name,
                    f.name,
                    f.init_text.as_deref().unwrap_or("")
                ));
            }
        }
        self.database_call_starts(&t, method, rec, args, &cx)?;
        self.failed_insert_id_written(method, &t, rec);
        match method {
            RecordOp::Init => {
                let fresh = self.init_fields(&t, rec);
                let mut r = rec.borrow_mut();
                crate::partial::note_init(&mut r);
                r.failed_insert_id = false;
                r.assigned = false;
                r.inserted = false;
                if matches!(r.is_dirty_base, al_builtins::value::DirtyBase::Synced) {
                    // The buffer is the snapshot Record.IsDirty compares with, and Init keeps it (isdirty.rs): the old
                    // buffer becomes the snapshot instead of being copied.
                    let mut fresh = fresh;
                    for &i in &t.keys[0] {
                        fresh[i] = r.fields[i].clone();
                    }
                    let old = std::mem::replace(&mut r.fields, fresh);
                    r.is_dirty_base = al_builtins::value::DirtyBase::Row {
                        base: old.into_vec(),
                        alt: None,
                        dirty_only: false,
                        stale_store: false,
                    };
                    return Ok(Value::Null);
                }
                for (i, v) in fresh.into_iter().enumerate() {
                    // Doc (Record.Init): primary key fields keep their values.
                    if !t.keys[0].contains(&i) {
                        crate::platform::assumed_value::al_write(&mut r.fields, i, v);
                    }
                }
                Ok(Value::Null)
            }
            RecordOp::Clear => self.clear_record(&t, rec),
            RecordOp::Insert => {
                let (of_al, statement) = (self.take_write_of_al(WriteOfAl::Insert), !self.ret_used);
                if !rec.borrow().temporary {
                    self.page_metadata_before_insert(&t, &rec.borrow().fields)?;
                }
                // A temporary record has no sequence: the key stays as it is (corpus
                // corpus:"Test Temp Table Contracts"/TempVar_AutoIncrement_NotAssigned_OnInsert).
                let auto = if rec.borrow().temporary {
                    None
                } else {
                    self.auto_increment_field(&t)?
                };
                let run = arg_bool(args, 0)?;
                // A duplicate key does not skip the Before event and the trigger: they run, then
                // the write fails and the After event does not (corpus:"Probe Table Events":
                // FailingWrites_RaiseTheBeforeEventAndTheTrigger_ThenTheError).
                // Before event, then the trigger, then the write, then the After event
                // (corpus:"Test Trigger Dispatch Order"/TriggerOrder_Insert_RecordPipeline_IsStable).
                // Rec carries its SystemId from the Before event on, the one that is stored (corpus:"Test xRec Stamp Fields"/XRecStamp_Insert_RecSystemStampsNotYetWrittenInOnInsert;
                // corpus:"PA Event Contracts"/SystemId_BeforeOnInsert_AndPresetBuffer, `sysid_null=No` in the Before event);
                // the stamps and the key come below it.
                let keep_id = args.get(1).map(ops::truthy).transpose()?.unwrap_or(false);
                // xRec in the insert triggers is the buffer as it was before the SystemId is given: the SystemId an
                // earlier insert left in the variable, else the null Guid (Insert_Events_TriggerFalseAndTrue).
                let before_ins = before_insert(&t, rec);
                let _held = super::changed_system_id::HeldBeforeInsert::of(&t, rec);
                let at_call = self.rec_at_ext_before_call(&t, run, "OnBeforeInsert", "OnInsert", false, rec);
                let call = self.insert_delete_call(&t, CallKind::Insert, of_al, rec, None, run);
                self.assign_system_id(&t, rec, keep_id);
                let id_slot = t.fields.iter().position(|f| f.id == 2_000_000_000);
                // The id the platform gave the row, before any event or trigger could change it.
                let assigned = id_slot.map(|i| rec.borrow().fields[i].clone());
                // A stored table marks Rec before the event, a temporary record when the row is in (`load-fields-written`).
                let mark_at_call = rec.borrow().load.write_mark;
                if !rec.borrow().temporary {
                    crate::partial::note_buffer_write(&mut rec.borrow_mut());
                }
                self.table_event(&t, "onbeforeinsertevent", rec, None, run, None)?;
                self.company_insert_after_before_event(&t, rec, run)?;
                // xRec in the insert triggers is the buffer without the SystemId it was just given
                // (corpus:"Test xRec Stamp Fields"/XRecStamp_Insert_XRecSystemFieldsAreDefaultInOnInsert).
                let insert_xrec = id_slot.map(|i| {
                    let mut copy = rec.borrow().transfer(al_builtins::marks::Transfer::XRecSnapshot);
                    copy.fields[i] = before_ins.0.clone().unwrap_or(Value::Guid([0; 16]));
                    copy.load.write_mark = mark_at_call;
                    Rc::new(RefCell::new(copy))
                });
                if run {
                    // The extension's triggers bracket the base table's own (tableextensiontrigger/
                    // TestTableExtensionTableTriggers_Tests.al); Insert(false) runs none of them.
                    self.run_insert_delete_ext_trigger(&t, "OnBeforeInsert", rec, call.0.as_ref())?;
                    let by = ByStatement::of(&call, of_al);
                    self.run_insert_delete_table_trigger(&t, "OnInsert", rec, by, at_call, insert_xrec)?;
                    self.document_service_insert(&t, rec)?;
                    self.run_insert_delete_ext_trigger(&t, "OnInsert", rec, call.0.as_ref())?;
                }
                // The SystemId the OnBeforeInsertEvent subscribers and the insert triggers left in the buffer.
                let mut set_by_code = id_slot.map(|i| rec.borrow().fields[i].clone());
                // A SystemId that Init() or Clear(SystemId) in the table's OnInsert, or Init() in an OnBeforeInsertEvent subscriber,
                // made the null Guid: the row is stored with a new id, neither the one the trigger saw nor a preset one, with or
                // without InsertWithSystemId, and the variable holds the stored id (record/system-fields/
                // corpus:"LT QR SystemId Events"/RU_OnInsert_Init_InsertTrue, corpus:"LT QR SystemId Events"/RU_OnInsert_Init_InsertTrueWithSystemId, corpus:"LT QR SystemId Events"/RU_OnInsert_ClearSystemId_InsertTrue, corpus:"LT QR SystemId Events"/RU_OnInsert_ClearSystemId_InsertTrueWithSystemId, corpus:"LT QR SystemId Events"/RU_OnBeforeInsertEvent_Init_InsertTrue, corpus:"LT QR SystemId Events"/RU_OnBeforeInsertEvent_Init_InsertFalse, corpus:"LT QR SystemId Events"/RU_OnAfterInsertEvent_Init_InsertTrue, AL Runner issue 5803). A table extension's insert triggers, the database trigger and the
                // User trigger running then are not pinned.
                if let (Some(i), Some(Value::Guid(g))) = (id_slot, &set_by_code)
                    && *g == [0; 16]
                    && !rec.borrow().temporary
                {
                    let ext = run
                        && (!self.ext_triggers(&t, "OnBeforeInsert").is_empty()
                            || !self.ext_triggers(&t, "OnInsert").is_empty());
                    if ext || self.global_enabled(&t, GlobalOp::Insert)? || self.is_user_row(&t, false) {
                        return unsupported(
                            "a SystemId an Insert event or trigger cleared, with table extension insert triggers, the database trigger or the User trigger: not pinned",
                        );
                    }
                    let id = Value::Guid(self.fresh_system_id());
                    rec.borrow_mut().fields[i] = id.clone();
                    set_by_code = Some(id);
                }
                // The database event follows the table's triggers and precedes the write
                // (corpus:"Test Trigger Dispatch Order"/TriggerOrder_Insert_RecordPipeline_IsStable).
                let insert_hook = self.insert_db_hook(&t, rec, of_al, [statement, run, keep_id])?;
                self.note_write_asked(rec, &t);
                // The platform's own User trigger runs below the events and triggers (usertable.rs).
                let user_row = self.is_user_row(&t, rec.borrow().temporary);
                if user_row {
                    self.user_before_insert(&t, rec)?;
                }
                self.refuse_system_relation_without_app(&t, rec)?;
                // A SystemId that an OnBeforeInsertEvent subscriber, the table's OnInsert or a table extension's OnBeforeInsert or
                // OnInsert sets is kept in the variable and the stored row, without InsertWithSystemId, also through
                // RecordRef.Insert and on a temporary record (record/system-fields/QrSystemIdTests.al:56-78, :150-196;
                // corpus:"LT AT SystemId OnInsert"/AT_SystemId_OnInsert_InsertTrue, corpus:"LT AT SystemId OnInsert"/AT_SystemId_OnInsert_Preset_InsertTrue; corpus:"LT AF SystemId BeforeInsert").
                if let (false, Some(i), Some(platform), Some(set)) = (keep_id, id_slot, assigned, set_by_code) {
                    let same = |a: &Value, b: &Value| matches!((a, b), (Value::Guid(x), Value::Guid(y)) if x == y);
                    // The database trigger and the platform's own User trigger changing it, and code clearing it, are not pinned.
                    if !same(&rec.borrow().fields[i], &set)
                        || (matches!(set, Value::Guid(g) if g == [0; 16]) && !same(&set, &platform))
                    {
                        return unsupported(
                            "a SystemId set by the database trigger, or cleared by an Insert event or trigger, without InsertWithSystemId: whether BC keeps it is not pinned",
                        );
                    }
                    if !same(&set, &platform) {
                        // An id another row holds: Insert with a return value answers false and the variable does not keep it
                        // (corpus:"LT QR SystemId Events"/InsertDuplicate, corpus:"LT QR SystemId Events"/QR_OnInsert_DuplicateOfExistingRow, corpus:"LT QR SystemId Events"/QR_Subscriber_OnBeforeInsert_DuplicateOfExistingRow, `caller has first id No`; which id it holds instead is not pinned, docs/probes-needed.md);
                        // the statement form raises DB:RecordExists (corpus:"LT QR SystemId Events"/QR_Subscriber_OnBeforeInsert_DuplicateOfExistingRow, corpus:"LT QR SystemId Events"/InsertDuplicateStatement, corpus:"LT QR SystemId Events"/QR_OnInsert_DuplicateOfExistingRow_Statement).
                        // The guarded answer does not depend on whether the primary key exists too, so it is given before the write.
                        if self.ret_used && !rec.borrow().temporary && self.system_id_taken(rec, &t)? {
                            rec.borrow_mut().fields[i] = platform;
                            return Ok(Value::Boolean(false));
                        }
                        self.check_system_id_unique(rec, &t)?;
                    }
                }
                if keep_id {
                    self.check_system_id_unique(rec, &t)?;
                }
                self.check_code_storage(&t, rec, false)?;
                self.sql_timestamp_before(&t, rec, None)?;
                let (old_version, mark) = self.marked(|s| s.bump_row_version(&t, rec));
                self.sql_timestamp_after(&t, rec);
                let stamped = self.stamp_insert(&t, rec);
                // The key is chosen below the trigger: OnInsert starts with it still 0 and a
                // refused Insert never takes a value (corpus:"Test AutoInc Explicit Key"/AutoInc_CallerKeyEqualToNext_NextZeroKeyDoesNotCollide,
                // corpus:"Test AutoInc Counter Edge"/ZeroB).
                let mut taken = false;
                if let Some(a) = auto {
                    let mut row = rec.borrow().fields.clone();
                    taken = self.take_auto_increment(&t, a, &mut row, &cx.company)?;
                    rec.borrow_mut().fields = row;
                }
                let row = rec.borrow().fields.clone();
                // A unique secondary key refuses the row after its AutoIncrement value was taken
                // (corpus:"Test AutoInc Explicit Key"/AutoInc_CallerKeyIntoAGapBelowCounter_DoesNotLowerIt, corpus:"Test AutoInc Explicit Key"/AutoInc_CallerLowKeyAfterDeleteAll_DoesNotLowerCounter).
                if let Some(unique_key) = self.unique_violation(rec, &t, &row, None)? {
                    // A table whose statement-form Insert the platform queues (al-runner issue 8287): whether the unique key's
                    // error comes at the Insert or with the queue is not pinned.
                    if !self.ret_used && self.insert_is_queued(rec) {
                        return unsupported(format!(
                            "an Insert in its statement form into {}, a table without a Blob or AutoIncrement field, that breaks a unique secondary key: whether it raises at the Insert or when the insert queue is sent is not pinned (docs/probes-needed.md)",
                            t.name
                        ));
                    }
                    Self::restore_row_version(rec, old_version);
                    Self::unstamp(rec, stamped);
                    if let Some(a) = auto {
                        if taken {
                            rec.borrow_mut().fields[a] = self.default_value(&t.fields[a].ty);
                        } else {
                            self.note_explicit_key(&t, a, &row, &cx.company);
                        }
                    }
                    return self.fail_unique_insert(rec, &t, unique_key, &row);
                }
                let mut view = self.stored_view(&t, &row);
                // A temporary row keeps the FlowFilter values the Insert wrote (`flow_filter_positions`).
                if rec.borrow().temporary {
                    for i in self.flow_filter_positions(&t) {
                        view[i] = row[i].clone();
                    }
                }
                let mut stored = Self::to_store(rec, view);
                self.webhook_application_id(&t, rec, &mut stored)?;
                if let Some(bad) =
                    self.sql_columns(rec, &t, &mut stored, crate::decimal_column::Write::Insert { run })?
                {
                    let shape = InsertShape {
                        auto: auto.is_some(),
                        run,
                        of_al,
                    };
                    return self.insert_sql_range(rec, &t, bad, shape, (old_version, stamped));
                }
                crate::variant_copy::note_insert(rec);
                let empty_blob = self.temp_insert_blobs(rec, &t, &stored);
                let never_loaded = self.blobs_to_insert(rec, &mut stored);
                let before = self.store.change_counter();
                // The SQL counters' buffer before their first read (sqlcount.rs, `SqlCounters::pre_insert`).
                let pre_ops = (!self.sql.active && !rec.borrow().temporary).then(al_data::memory::store_ops);
                // A whole key the counter gave is an append for the store's watch (al-data `append_watch.rs`).
                let appends = appended_key::counter_gave_the_key(&t, auto, taken);
                match self.store_insert(rec, &cx, &t, stored, mark, appends)? {
                    (InsertOutcome::Inserted, appended) => {
                        let plain = !run && auto.is_none() && rec.borrow().company.is_none();
                        self.sql.pre_insert(t.object, plain, pre_ops);
                        self.note_insert(rec, &t, before, run);
                        crate::partial::note_buffer_write(&mut rec.borrow_mut());
                        self.note_row_written(rec, &t);
                        self.queue_stored_row(rec, &t);
                        Self::blobs_after_insert(rec, &t, empty_blob, &never_loaded);
                        rec.borrow_mut().inserted = true;
                        self.note_inserted_row(&t, rec);
                        crate::partial::note_inserted(&t, &mut rec.borrow_mut());
                        if let (Some(a), false) = (auto, taken) {
                            self.note_explicit_key(&t, a, &row, &cx.company);
                        }
                        self.mark_appended_key(rec, auto, appended);
                        if user_row {
                            self.user_after_insert(&t, rec)?;
                        }
                        if run {
                            self.run_insert_delete_ext_trigger(&t, "OnAfterInsert", rec, call.0.as_ref())?;
                        }
                        self.table_event(&t, "onafterinsertevent", rec, None, run, None)?;
                        Ok(Value::Boolean(true))
                    }
                    (InsertOutcome::AlreadyExists, _) => {
                        // A duplicate key in Active Session: Insert with a return value answers false and leaves an error whose
                        // text is not pinned (corpus:"LT RV Active Session Writes"/RV_ActiveSession_InsertDuplicateKey_Error, corpus:"LT RV Active Session Writes"/RV_ActiveSession_ModifyAndDeleteInsertedRow, "Error code:
                        // 85132273" on Linux, a suspect). Its statement form is not pinned.
                        if self.store_for(rec)?.takes_inserts(&t) {
                            Self::restore_row_version(rec, old_version);
                            Self::unstamp(rec, stamped);
                            if self.ret_used {
                                self.replace_last_error(al_builtins::native::unpinned_error());
                                return Ok(Value::Boolean(false));
                            }
                            return unsupported(format!(
                                "a duplicate-key Insert into {} in its statement form: not pinned",
                                t.name
                            ));
                        }
                        // A key that only the column's rounding makes a duplicate: what Insert answers and the error it
                        // names are not pinned (corpus:"LT P130 Date Filters"/RH_TimeKey_Milliseconds_InsertGet pins only a key the column holds as it is).
                        if !rec.borrow().temporary && crate::sqltime::key_rounds(&t.primary_key(&row)) {
                            return unsupported(
                                "an Insert whose Time or DateTime key value the SQL column rounds onto an existing row (not pinned)",
                            );
                        }
                        Self::restore_row_version(rec, old_version);
                        Self::unstamp(rec, stamped);
                        // The value stays consumed; the key it took does not stay on the record.
                        if let (Some(a), true) = (auto, taken) {
                            rec.borrow_mut().fields[a] = self.default_value(&t.fields[a].ty);
                        }
                        // Without a Blob field the platform defers the failure of an unguarded
                        // Insert to the next access of the table or Commit; a guarded Insert
                        // answers false at once, and a Blob field makes it fail at once (corpus
                        // record/TestRecordRuntimeTextsAndViews.al:Record_Insert_DuplicateKey_*).
                        // A temporary table's behaviour is not pinned: it fails at once.
                        let has_blob = self.has_blob_field(&t);
                        // A table with an AutoIncrement field needs the platform's answer at once
                        // (record/TestAutoIncrementContracts.al:AutoIncrement_SecondInsert_...).
                        // A CRM table's duplicate fails at once, through its table connection
                        // (corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_ModifyDeleteRename, corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_ErrorsWithConnection, `insert duplicate`).
                        if !self.ret_used
                            && !has_blob
                            && auto.is_none()
                            && !self.insert_error_at_once()
                            && !rec.borrow().temporary
                            && !rec.borrow().crm
                        {
                            match self.fail(&t, &row, true) {
                                Err(Signal::Error(e)) => {
                                    self.defer_insert(rec, t.object, *e, insert_buffer::DeferredKind::DuplicateKey);
                                }
                                // A key whose format is not pinned stays a refusal.
                                Err(other) => return Err(other),
                                Ok(_) => {}
                            }
                            // The table-extension OnAfterInsert trigger and the OnAfterInsertEvent subscribers run with the
                            // duplicate's values, after the error is deferred: a read of the table inside them raises it and the
                            // Insert fails (corpus:"LT Y38 DK Tests" DK_AfterEvent_Statement_ThenCount,
                            // DK_AfterEvent_InsertFalse, DK_ExtAfterTrigger_Statement, DK_AfterEvent_ReadInsideSubscriber;
                            // corpus:"LT DbT Events"/Insert_DuplicateKey).
                            if run {
                                self.run_insert_delete_ext_trigger(&t, "OnAfterInsert", rec, call.0.as_ref())?;
                            }
                            self.table_event(&t, "onafterinsertevent", rec, None, run, None)?;
                            return Ok(Value::Boolean(true));
                        }
                        if self.ret_used {
                            self.null_system_id_after_failed_insert(rec, id_slot, &before_ins, [run, keep_id]);
                        }
                        let r = self.fail(&t, &row, true);
                        self.note_failed_insert(&t, rec, &r, insert_hook);
                        // A guarded Insert of the key whose statement-form Insert is pending drops that pending error: a Commit
                        // or a read after it raises nothing, and GetLastErrorText gives its text (corpus:"LT Y38 DK Tests"
                        // DK_AfterEvent_Statement_ThenGuardedInsert,
                        // DK_AfterEvent_Statement_GuardedInsert_ThenCount). Another key's guarded Insert is not pinned.
                        if self.ret_used
                            && matches!(r, Ok(Value::Boolean(false)))
                            && self
                                .tx
                                .open
                                .deferred_insert
                                .as_ref()
                                .is_some_and(|d| d.table == t.object as usize)
                        {
                            let same_key = format!(
                                "The record in table {} already exists. Identification fields and values: {}",
                                self.caption(&t),
                                self.identification(&t, &row)?
                            );
                            if self
                                .tx
                                .open
                                .deferred_insert
                                .as_ref()
                                .is_some_and(|d| d.error.message == same_key)
                            {
                                // GetLastErrorText then gives the duplicate's text (`guarded`).
                                let deferred = self.tx.open.deferred_insert.take().expect("checked");
                                self.replace_last_error(deferred.error);
                            }
                        }
                        // The flag hides the key of a duplicate Insert into a table with a Blob field (error-handling/
                        // corpus:"LT DUP Insert Flag"/InsertDuplicate_SingleKey_ExcludeFlag, corpus:"LT DUP Insert Flag"/InsertDuplicate_SingleKeyRunTrigger_ExcludeFlag, corpus:"LT DUP Insert Flag"/InsertDuplicate_CompositeKey_ExcludeFlag). Other tables are not pinned.
                        if has_blob && auto.is_none() && !rec.borrow().temporary {
                            r.map_err(|s| redact_error(s, format!(
                                "The record in table {} already exists. Identification fields and values: <redacted>",
                                self.caption(&t)
                            )))
                        } else {
                            r
                        }
                    }
                }
            }
            RecordOp::Modify => {
                let run = arg_bool(args, 0)?;
                let ret_used = self.ret_used;
                let caller = self.take_modify_caller();
                let read_rolled = Self::modify_read_the_rolled_row(rec, &t, caller);
                self.tenant_license_state_refuses(&t, "modify")?;
                self.document_service_trigger_refused(&t, rec, run, "Modify")?;
                // A key value the column rounds finds the rounded row (corpus:"LT P130 Date Filters"/RH_TimeKey_Milliseconds_ModifyRenameDelete, `modify var`).
                let pk = Self::sql_key(rec, &t, &rec.borrow().fields);
                let stored = self
                    .store_for(rec)?
                    .get(&cx, &t, &pk)
                    .map_err(|e| Signal::unsupported(format!("{e}")))?;
                self.feature_key_read_only_change(&t, rec, stored.as_deref())?;
                if let Some(e) = self.read_only_platform_table(&t, rec, RecordOp::Modify) {
                    return match stored {
                        Some(_) => Err(Signal::Error(Box::new(e))),
                        None => unsupported(format!("a Modify of a {} row that does not exist (not pinned)", t.name)),
                    };
                }
                // The SystemId error comes after the triggers and before the stale-row one (`changed_system_id.rs`).
                let other_id = caller.is_al_statement() && Self::holds_other_system_id(&t, rec);
                if !other_id
                    && let Some(answer) = self.modify_version_checks(&t, rec, &cx, &pk, run, stored.as_deref())?
                {
                    return Ok(answer);
                }
                // Modify never changes the stored SystemId, whatever the buffer carries
                // (corpus record/TestRecordSystemId.al:176-215, :285-330).
                let (audit, kept) = self.modify_audit(&t, rec, stored.as_deref(), run);
                // One xRec handle for the events, the triggers and the global trigger, so a change a
                // subscriber makes to it reaches the rest. When code drives the Modify, xRec equals
                // Rec (record/TestXRecContracts.al:69-87 OnModify_xRec_MirrorsRecValues_WhenCalledFromCode;
                // corpus:"Probe Table Events"/ModifyRenameDelete_EventsAndTrigger pins the
                // same for the events). A row a page saves carries the page's own previous row
                // (corpus:"Test xRec Page Contracts"/Record_Modify_FromPage_xRecHoldsPreviousValue).
                let stored_row = stored.clone();
                let entry_counter = self.store.change_counter();
                // The buffer's version before this Modify and its origin, for the own Modify after an own Insert or Get below.
                let version_before = t.fields.iter().position(|f| f.id == 2_000_000_005).map(|i| {
                    let r = rec.borrow();
                    (
                        i,
                        if let Value::BigInteger(n) = &r.fields[i] { *n } else { 0 },
                        r.row_origin,
                    )
                });
                let entry_version =
                    super::stale::entry_version(version_before.map(|(i, b, _)| (i, b)), stored_row.as_deref());
                if let Some(old) = &stored {
                    self.check_modify_auto_increment(&t, rec, old, run)?;
                    self.refuse_rolled_modify_with_code(&t, old, run)?;
                }
                // A Modify loads every field of a partially loaded record: the subscribers' Rec and xRec and the caller's record
                // report all fields loaded afterwards, for Modify(true) and Modify(false)
                // (corpus:"LT AF Modify LoadFields"/AF_Modify_True_After_SetLoadFields_A, corpus:"LT AF Modify LoadFields"/AF_Modify_False_After_SetLoadFields_A, corpus:"LT AF Modify LoadFields"/AF_Modify_True_After_SetLoadFields_A_B). A record nothing was fetched into is not pinned
                // and stays as it is.
                // What it writes: the loaded and the assigned fields; a field never loaded or assigned keeps the stored value
                // (corpus:"LT P81 LoadFields"/RN_StaleModify_UnloadedFieldChangedElsewhere, corpus:"LT P81 LoadFields"/RN_StaleModify_LoadedFieldChangedElsewhere, corpus:"LT P81 LoadFields"/RN_StaleModify_UnloadedFieldSetHere_LoadedChangedElsewhere, corpus:"LT P81 LoadFields"/RN_StaleModify_JitReadBeforeOtherChange, corpus:"LT P81 LoadFields"/RN_StaleModify_JitReadAfterOtherChange, corpus:"LT P81 LoadFields"/RN_StaleModify_BlobChangedElsewhere, al-runner issue 5764).
                // A row that is gone fails below as RecordNotFound, partial or not (P170JitLoadGone.al:550-600 PG_Modify_*).
                if !rec.borrow().temporary && stored.is_some() {
                    self.load_missing_fields(rec, None)?;
                }
                if let Some(b) = &mut rec.borrow_mut().load.buffer {
                    b.have = al_builtins::value::FieldSet::All;
                    b.unsure = al_builtins::value::FieldSet::Of(Vec::new());
                }
                let (xrec, _write_call) = self.modify_xrec(rec, run && caller == ModifyCaller::Statement);
                let xrec = Some(xrec);
                self.serve_modify_all_pk_xrec(caller, xrec.as_ref());
                self.table_event(&t, "onbeforemodifyevent", rec, xrec.as_ref(), run, None)?;
                if run {
                    self.run_ext_trigger(&t, "OnBeforeModify", rec, xrec.as_ref())?;
                    if let Some(tr) = self.table_trigger(&t, "OnModify") {
                        self.run_trigger(t.object as usize, tr, rec, xrec.as_ref())?;
                    }
                    self.run_ext_trigger(&t, "OnModify", rec, xrec.as_ref())?;
                }
                self.changed_system_id(&t, rec, caller.is_al_statement())?;
                // A trigger put the id back: the check left out above (corpus PR 2555 `SidRestored_*`; with the id assigned
                // BC raises DB:RecordChanged on a stale buffer, main's stale rule answers without an error).
                if other_id
                    && let Some(answer) = self.modify_version_checks(&t, rec, &cx, &pk, run, stored_row.as_deref())?
                {
                    return Ok(answer);
                }
                // Also when the row is missing; an error of a trigger comes before it (`load-fields-written`).
                crate::partial::note_buffer_write(&mut rec.borrow_mut());
                let failed_insert_source_version = self.finish_modify_database_checks(
                    &t,
                    rec,
                    xrec.as_ref(),
                    stored_row.as_deref(),
                    (run, ret_used),
                    (&pk, entry_version.as_ref(), entry_counter),
                )?;
                self.sql_timestamp_before(&t, rec, stored_row.as_deref())?;
                self.xrec_operation.modifies += 1;
                let (old_version, mark) = self.marked(|s| s.modify_row_version(&t, rec, stored_row.as_deref()));
                self.sql_timestamp_after(&t, rec);
                let keeps_assigned = stored_row.as_deref().is_some_and(|s| {
                    crate::assigned_audit::modify_keeps_assigned_modified(&t, s, &rec.borrow().fields, &audit)
                });
                let (stamped, row_only) = self.stamp_modify(&t, rec, stored_row.as_deref(), keeps_assigned);
                let mut row = rec.borrow().fields.clone();
                for (i, v) in kept.into_iter().chain(row_only) {
                    row[i] = v;
                }
                // A unique secondary key refuses the write after the trigger (corpus
                // record/TestCalcFieldsTruncateUniqueContracts.al:UniqueIndex_Violation_..., Modify).
                if let Some(unique_key) = self.unique_violation(rec, &t, &row, Some(&pk))? {
                    Self::restore_row_version(rec, old_version);
                    Self::unstamp(rec, stamped);
                    return self.fail_unique(&t, unique_key, &row);
                }
                let mut view = self.stored_view(&t, &row);
                // A temporary row keeps the FlowField values a Modify wrote: a Get, a Find and a later CalcFields-free read show them
                // (corpus:"LT DI FW Write Tests"/DI_TemporaryRecord, `after Modify`, `after Get`, `Get after CalcFields`).
                // An Insert does not (`insert then Get` = 0).
                if rec.borrow().temporary {
                    let engine = self.engine.clone();
                    let schema = engine.program.objects[t.object as usize].table.as_ref().expect("table");
                    for (i, f) in t.fields.iter().enumerate() {
                        if !f.stored && f.id < 2_000_000_000 && !schema.fields[i].flow_filter {
                            view[i] = row[i].clone();
                        }
                    }
                    // A FlowFilter value is not written by the Modify: the row keeps what the Insert stored
                    // (`flow_filter_positions`, corpus:"LT DI FW Write Tests"/SF_FlowFilter_TemporaryTableType_InsertThenRead `Get(1) after Modify`).
                    if let Some(old) = stored_row.as_deref() {
                        for i in self.flow_filter_positions(&t) {
                            view[i] = old[i].clone();
                        }
                    }
                }
                let mut stored = Self::to_store(rec, view);
                let mut row_found = true;
                if let (false, Some(old)) = (rec.borrow().temporary, stored_row.as_deref()) {
                    row_found = self.keep_stored_parts(rec, &t, old, &mut stored, read_rolled, old_version.as_ref())?;
                }
                if let Some(bad) =
                    self.sql_columns(rec, &t, &mut stored, crate::decimal_column::Write::Modify { run })?
                {
                    let shape = (caller, stored_row.is_some(), run);
                    return self.fail_modify_sql_range(rec, &t, bad, shape, (old_version, stamped));
                }
                self.blobs_to_modify(rec, &mut stored, stored_row.as_deref());
                let before = self.store.change_counter();
                let written = match row_found {
                    true => self.store_modify(rec, &cx, &t, stored, mark)?,
                    false => WriteOutcome::NotFound,
                };
                match written {
                    WriteOutcome::Done => {
                        self.note_modify(rec, &t, &pk, before, run, failed_insert_source_version);
                        self.note_row_written(rec, &t);
                        Self::clear_blob_written(rec);
                        Self::take_stored_system_id(rec, &t, stored_row.as_deref());
                        if !rec.borrow().temporary {
                            self.note_own_modify(&t, rec);
                            self.set_own_modify_origin(rec, version_before);
                            let company = rec.borrow().company.clone();
                            self.tx.open.rows_touched.push((t.object, company, pk.clone()));
                        }
                        if let (Some(old), false) = (stored_row.as_deref(), rec.borrow().temporary) {
                            self.release_replaced_media(&cx, &t, old, &row)?;
                        }
                        // A Blob a Modify of a temporary record persisted does not survive a later Rename
                        // (corpus:"Test Blob Rename Isolation"/TempBlob_CommittedWrite_Rename_SameInstanceReGet_LosesBlobValue);
                        // one written after the Insert and never modified does.
                        if rec.borrow().temp_id.is_some() {
                            for v in &rec.borrow().fields {
                                if let Value::Blob(b) = v {
                                    b.borrow_mut().persisted = true;
                                }
                            }
                        }
                        if run {
                            self.run_ext_trigger(&t, "OnAfterModify", rec, xrec.as_ref())?;
                        }
                        self.table_event(&t, "onaftermodifyevent", rec, xrec.as_ref(), run, None)?;
                        Ok(Value::Boolean(true))
                    }
                    WriteOutcome::NotFound => {
                        Self::restore_row_version(rec, old_version);
                        Self::unstamp(rec, stamped);
                        self.fail(&t, &row, false)
                    }
                }
            }
            RecordOp::Delete => {
                let run = arg_bool(args, 0)?;
                self.tenant_license_state_refuses(&t, "delete")?;
                self.document_service_trigger_refused(&t, rec, run, "Delete")?;
                if let Some(e) = self.read_only_platform_table(&t, rec, RecordOp::Delete) {
                    let row = rec.borrow().fields.clone();
                    let pk = Self::sql_key(rec, &t, &row);
                    let exists = self
                        .store_for(rec)?
                        .get(&cx, &t, &pk)
                        .map_err(|e| Signal::unsupported(format!("{e}")))?
                        .is_some();
                    return if exists {
                        Err(Signal::Error(Box::new(e)))
                    } else {
                        unsupported(format!("a Delete of a {} row that does not exist (not pinned)", t.name))
                    };
                }
                // A Delete loads the missing fields of a partially loaded record first: afterwards they read as loaded, with the
                // values of the row it deleted (corpus:"LT P170 LoadFields"/P170_JitLoad_After_Delete_Of_The_Same_Partial_Record_BQ,
                // P170_JitLoad_After_Delete_Of_The_Same_Partial_Record_BQ, Delete without triggers). Delete(true) does the same:
                // OnBeforeDeleteEvent, OnDelete, OnAfterDeleteEvent and the caller's buffer afterwards read the stored value
                // (corpus:"LT PG Jit Load Gone" WA_Delete_FindSetForUpdate_DeleteTrue, WA_Delete_Control_PlainTable,
                // WA_Delete_Control_TriggerTable; al-runner issue 6924).
                // A row an AL Insert stored is deleted as a stored row (corpus:"LT Y48 Tenant Media Rows"/Record_Insert_TenantMediaDescriptionOnly_ReadsBack).
                if self.is_tenant_media(&t) && !rec.borrow().temporary && !self.tenant_media_stored_key(&t, rec)? {
                    return self.delete_tenant_media(&t, rec, run);
                }
                if !rec.borrow().temporary {
                    self.load_missing_fields(rec, None)?;
                }
                self.delete_one(&cx, &t, rec, run)
            }
            RecordOp::DeleteAll => {
                let run = arg_bool(args, 0)?;
                let at = self.note_delete_all_write(rec, &t, run);
                let r = self.delete_all(&t, rec, &cx, run);
                self.note_bulk_end(at);
                r
            }
            RecordOp::Get => {
                let from_id = match self.get_record_id_key(&t, args) {
                    std::ops::ControlFlow::Break(answer) => return answer,
                    std::ops::ControlFlow::Continue(key) => key,
                };
                let args = from_id.as_deref().unwrap_or(args);
                // More values than the primary key has fields raise, with the result used and unused
                // (corpus:"LT Y36 SameArity"/Y36_SameArity_Get_IntegerArgs: two
                // Integers on a one-field key of a table without a Caption). A table with a Caption is not pinned (name or caption).
                if from_id.is_none() && args.len() > t.keys[0].len() {
                    let o = &self.engine.program.objects[t.object as usize];
                    if o.properties
                        .iter()
                        .any(|(k, _)| k.eq_ignore_ascii_case("Caption") || k == al_ir::EXT_CAPTION_OVER_OWN)
                    {
                        return unsupported(
                            "Get with more values than the primary key has fields, on a table with a Caption (not pinned)",
                        );
                    }
                    return Err(crate::transactions::al_error_code(
                        &format!(
                            "Too many key fields were specified, so \"{}\" could not be retrieved. The number of fields in the primary key is {}.",
                            t.name,
                            t.keys[0].len()
                        ),
                        "AL:ToManyKeyFields",
                    ));
                }
                let key = self.get_key(rec, &t, args, from_id.is_some())?;
                let (pk, get_rounds) = Self::get_rounded_key(rec, key.pk.clone(), from_id.is_some())?;
                match self.cached_get(rec, &cx, &t, &pk, args.len(), from_id.is_none() && !get_rounds)? {
                    Some(row) => {
                        self.get_load = true;
                        let loaded = self.load(rec, row);
                        self.get_load = false;
                        loaded?;
                        Ok(Value::Boolean(true))
                    }
                    // Not found, by a key value the column rounds: only the answer false is pinned (corpus:"LT P130 Date Filters"/RH_TimeKey_Milliseconds_InsertGet), not the error.
                    None if get_rounds && !self.ret_used => unsupported(
                        "the not-found error of a Get by a Time or DateTime key value the SQL column rounds (not pinned)",
                    ),
                    None => {
                        // A row that is there: corpus:"Test SetAutoCalcFields On Get"/SetAutoCalcFields_ThenGetByRecordId_Calculates; a row that is not: the
                        // error of Get(key) (corpus:"LT P98 GetRecordId": P98_Get_RecordId_Missing_*).
                        let held = rec.borrow().fields.to_vec();
                        let ident = self.get_not_found_ident(&t, args, &key, held)?;
                        // corpus:"LT LEO Tests"/GetLastErrorObject_AfterGetWithoutRow: the exception of a Get without a row.
                        self.fail(&t, &ident, false).map_err(|s| match s {
                            Signal::Error(mut e) if e.code == "DB:RecordNotFound" => {
                                e.exception = al_builtins::native::ExceptionKind::RecordNotFound;
                                Signal::Error(e)
                            }
                            other => other,
                        })
                    }
                }
            }
            RecordOp::FindFirst | RecordOp::FindSet | RecordOp::FindLast | RecordOp::Find => {
                let via = empty_find_origin::FindVia::of(self, rec);
                crate::recmeta::note_find_for_update(rec, method, args);
                let asc = {
                    let r = rec.borrow();
                    r.ascending
                };
                let which = match (method, args.first()) {
                    (RecordOp::FindLast, _) => "+".to_string(),
                    (RecordOp::Find, Some(v)) => al_builtins::native::text_of(v).unwrap_or_default().to_string(),
                    // Doc (Record.Find): Which defaults to '='.
                    (RecordOp::Find, None) => "=".to_string(),
                    _ => "-".to_string(),
                };
                // Only `-` or `+` alone, or one to three of `=`, `<` and `>` with none repeated, are directions; anything
                // else, the empty text included, raises (corpus:"PZ Find Directions"/Find_InvalidDirections and
                // Find_InvalidDirection_ErrorText, Record and RecordRef alike; the text carries the backslashes as BC
                // writes them).
                if !valid_find_direction(&which) {
                    return Err(Signal::Error(Box::new(AlError {
                        message: format!(
                            "There is an invalid character in the Find expression '{which}'.\\\\In Find expressions, you can use =, >, and < in combinations, where each sign can only appear once, or you can use - or +."
                        ),
                        code: "DB:BadSearchMethod".into(),
                        call_stack: String::new(),
                        ..Default::default()
                    })));
                }
                let bare = self.formula_less_find(rec, &t, method, &which)?;
                let mut found = match which.as_str() {
                    "-" => self.as_find_first(method, rec, |s| s.scan(rec, &t, asc, None))?,
                    "+" => self.scan(rec, &t, !asc, None)?,
                    // Every form honours the active filters
                    // (corpus:"Probe Filter Text Bool Find"/Find_AllForms_HonourTheActiveFilters, Find_AllForms_HonourTheActiveFilters).
                    // The one exception: a record that moved its own row out of its filter still
                    // finds the row by its key, while a second variable with the old filter does
                    // not (corpus:"FSK Tests"/OwnFilter_ModifiedOutOfIt_FindStillFindsTheRow
                    // against OwnFilter_SecondVarWithTheSameFilter_FindDoesNotFindTheRow). A record
                    // remembers the key of the row it last read as its position.
                    "=" => {
                        let fields = rec.borrow().fields.clone();
                        let pk = Self::exact_key(rec, &t, &fields, "Find('=')")?;
                        let row = self.one_row(rec, &cx, &t, &pk)?;
                        match row {
                            Some(row) if self.row_passes(rec, &t, &row)? || Self::on_own_row(rec, &pk)? => {
                                self.row_of_find_equal(rec, &t, row)?
                            }
                            _ => None,
                        }
                    }
                    // `>` and `<`: the first row past the buffer's position in the current key.
                    ">" | "<" => {
                        let key = rec.borrow().key;
                        let pos = position(&t, key, &rec.borrow().fields);
                        self.scan(rec, &t, (which == ">") == asc, Some(pos))?
                    }
                    // Two or three direction characters are tried in the order written, and the first that finds a row
                    // wins: `=` the row itself, `<` the row before it, `>` the row after it. So `<=` answers the
                    // previous row even when the key exists, and `=<>` takes the previous row before the next one
                    // (corpus:"PY LoadFields Probe"/Find_DirectionCharacters_Orders, all eleven orders on BC 27.5 and 29.0;
                    // the neighbour search of a row that is gone: corpus:"ALT Page Update Gone Test"/List_DeletedByAction_PassThroughFind_MiddleRow,
                    // events/TestProbeEventContracts.al:Find_NeighbourSearch_*).
                    w if w.len() >= 2 && w.chars().all(|c| matches!(c, '<' | '=' | '>')) => {
                        let key = rec.borrow().key;
                        let pos = position(&t, key, &rec.borrow().fields);
                        let mut found = None;
                        for c in w.chars() {
                            found = match c {
                                // Another current key looks for the neighbour by that key's fields
                                // (corpus:"PA Event Contracts"/Find_NeighbourSearch_WithFilterAndOtherKey, key Name).
                                // The row itself is the one with the record's primary key whose fields of that key still
                                // hold the record's values and that passes the filters (pages/triggers/
                                // corpus:"LT NewRow SecKey Rows"/P197_SecKey_PositionedAfterFindFirst, corpus:"LT NewRow SecKey Rows"/P197_SecKey_PositionedAfterFindLast,
                                // corpus:"LT NewRow Temp Rows"/P197_Temp_SecondaryKeyAfterFindFirst: a list over a secondary key opens on
                                // the positioned record). Base Application's Req. Wksh.-Make Order `Code` needs it as well.
                                '=' => {
                                    let fields = rec.borrow().fields.clone();
                                    let pk = Self::exact_key(rec, &t, &fields, "Find")?;
                                    let exact = self.one_row(rec, &cx, &t, &pk)?;
                                    match exact {
                                        Some(row) if self.row_passes(rec, &t, &row)? => {
                                            self.row_at_position(rec, &t, row, &pos)?
                                        }
                                        _ => None,
                                    }
                                }
                                '<' => self.scan(rec, &t, !asc, Some(pos.clone()))?,
                                _ => self.scan(rec, &t, asc, Some(pos.clone()))?,
                            };
                            if found.is_some() {
                                break;
                            }
                        }
                        found
                    }
                    other => return unsupported(format!("Find('{other}')")),
                };
                crate::platform::unmeasured_find(&self.engine, &t, &mut found, method, &which, args);
                found = self.cached_find(rec, &cx, &t, method, found)?;
                match found {
                    Some(row) => {
                        // Every form of Find gives the origin FindFirst gives (corpus:"LT Y89 Stale Find",
                        // Y89_Part1_find_*, against corpus:"LT Y76 Stale Buffers" Y76_Part1_*).
                        self.find_load =
                            Some(self.find_version_how(rec, method == RecordOp::FindSet && args.is_empty() && asc));
                        let loaded = self.as_find_first(method, rec, |s| s.load(rec, row));
                        self.find_load = None;
                        loaded?;
                        Ok(Value::Boolean(true))
                    }
                    None if self.ret_used => Ok(Value::Boolean(false)),
                    // The error BC raises for an empty set has no corpus test (no `asserterror` on a Find call):
                    // its text is not pinned (docs/probes-needed.md).
                    // corpus:"PA Event Contracts"/RecordErrors_GetMissing_TestField_Modify (FindFirst, FindLast, FindSet
                    // with a filter): the text lists the filters; without one it is not pinned.
                    None => {
                        let filters = self.get_filters(rec, &t, FiltersOf::find_error(method, &which, bare))?;
                        // Without a filter the table itself is empty, on every version: FindFirst and FindLast
                        // corpus:"LT P68 Empty Finds"/Empty_Asserterror_FindFirst_FindLast ( passes on the BC 27 oracle
                        // too), FindSet corpus:"LT ErT Trigger Errors"/ModifyAllWithTriggerError and corpus:"LT P68 Empty Finds"/Empty_Composite_Table_Unused_Result.
                        // Find('-') and Find('+') of an empty, unfiltered table too (corpus:"LT FE Find"/Find_EmptyTable `unused_first`,
                        // `unused_last`). A lone MarkedOnly lists nothing either, on any rows (`filter-list-class-order`).
                        if filters.is_empty()
                            && (matches!(method, RecordOp::FindFirst | RecordOp::FindLast | RecordOp::FindSet)
                                || (method == RecordOp::Find && matches!(which.as_str(), "-" | "+")))
                        {
                            let temporary = rec.borrow().temporary;
                            return Err(self.table_is_empty_error(
                                &t,
                                empty_find_origin::EmptyFind {
                                    via,
                                    method,
                                    which: &which,
                                    temporary,
                                },
                            ));
                        }
                        // The search strings the corpus pins on an empty table: none or `=` (the key alone), `>`, `<` and `=><`
                        // (corpus:"LT FE Find"/Find_EmptyTable `unused_default` .. `unused_all_directions`). On a table that has rows
                        // where no row meets the search, on an empty table with a key value other than the default, and `=>` and
                        // `=<`, the same texts with the record's key (writer TV, corpus branch al-runtime-rs-staging-tv 8ae7ac0b,
                        // corpus:"LT FE Find" TV_Find_TableWithRows_NoMatch, TV_Find_EmptyTable_KeyNotDefault). The other
                        // combinations are not pinned.
                        let empty_table = filters.is_empty()
                            && method == RecordOp::Find
                            && !self
                                .store_for(rec)?
                                .exists(&cx, &t, &[])
                                .map_err(|e| Signal::unsupported(format!("{e}")))?;
                        // A set filtered down to nothing says the same (corpus:"LT Y81 Empty Set Finds"/Y81_RecRef_Empty_Unused, corpus:"LT Y81 Empty Set Finds"/Y81_RecRef_Empty_Used, corpus:"LT Y81 Empty Set Finds"/Y81_RecRef_FilteredOut_Unused, corpus:"LT Y81 Empty Set Finds"/Y81_RecRef_FilteredOut_Used, corpus:"LT Y81 Empty Set Finds"/Y81_RecRef_Temporary_Empty, corpus:"LT Y81 Empty Set Finds"/Y81_Rec_Temporary_Empty, corpus:"LT Y81 Empty Set Finds"/Y81_Rec_Temporary_FilteredOut, corpus:"LT Y81 Empty Set Finds"/Y81_Next_PastLastRow, corpus:"LT Y81 Empty Set Finds"/Y81_Get_Missing, corpus:"LT Y81 Empty Set Finds"/TryGetRef, corpus:"LT Y81 Empty Set Finds"/GetUnusedRef
                        // Y81_RecRef_FilteredOut_Unused: `=`, `>` and `<` on a RecordRef and a temporary Record; needs corpus bump).
                        let filtered_miss = !filters.is_empty() && matches!(which.as_str(), "=" | ">" | "<");
                        // With a filter on a FlowField without a formula, `bare` names the forms that answer with the key.
                        let bare_key = matches!(bare, Some(BareFind::KeyText | BareFind::DirectionText));
                        if bare_key
                            || (filters.is_empty() || filtered_miss)
                                && method == RecordOp::Find
                                && matches!(which.as_str(), "=" | ">" | "<" | "=><" | "=>" | "=<")
                        {
                            if bare_key && !matches!(which.as_str(), "=" | ">" | "<") {
                                crate::filter_order::mark();
                            }
                            let fields = rec.borrow().fields.clone();
                            let pk = t.primary_key(&fields);
                            let default_key = pk.iter().all(|v| crate::recmeta::is_blank(v).unwrap_or(false));
                            if !empty_table || !default_key || matches!(which.as_str(), "=>" | "=<") {
                                // Pinned from codeunit code only: in a page's code (a trigger such as OnNewRecord of a page a
                                // TestPage opens) what BC does with the error is not pinned for these shapes.
                                let engine = self.engine.clone();
                                if self.frames.iter().any(|&o| {
                                    matches!(
                                        engine.program.objects[o].kind,
                                        al_ir::ObjKind::Page | al_ir::ObjKind::PageExtension
                                    )
                                }) {
                                    return unsupported(format!(
                                        "Find on table '{}' in page code, no row meeting the search, without using the result: not pinned",
                                        t.name
                                    ));
                                }
                                // Pinned by corpus:"LT FE Find" TV_Find_TableWithRows_NoMatch, TV_Find_EmptyTable_KeyNotDefault (was assumption `find-miss-key-text`).
                            }
                            let id = self.find_miss_identification(rec, &t, &fields, bare)?;
                            let message = if which == "=" || bare == Some(BareFind::KeyText) {
                                format!(
                                    "The {} does not exist. Identification fields and values: {id}",
                                    self.caption(&t)
                                )
                            } else {
                                format!(
                                    "The {} does not exist. {which}{BR}{BR}Identification fields and values:{BR}{BR}{id}",
                                    self.caption(&t)
                                )
                            };
                            let find = empty_find_origin::EmptyFind {
                                via,
                                method,
                                which: &which,
                                temporary: rec.borrow().temporary,
                            };
                            let origin = self.record_not_found_origin(&t, find, empty_table, default_key);
                            return Err(Signal::Error(Box::new(AlError {
                                message,
                                code: "DB:RecordNotFound".into(),
                                call_stack: String::new(),
                                origin,
                                ..Default::default()
                            })));
                        }
                        // Find('-') and Find('+') of a filtered set too (corpus:"LT Y81 Empty Set Finds" Y81_RecRef_FilteredOut_Unused).
                        if filters.is_empty()
                            || !(matches!(method, RecordOp::FindFirst | RecordOp::FindLast | RecordOp::FindSet)
                                || (method == RecordOp::Find && matches!(which.as_str(), "-" | "+")))
                        {
                            return unsupported(format!(
                                "{method} on an empty set of table '{}' without using the result and without a filter: BC's error text is not pinned (docs/probes-needed.md)",
                                t.name
                            ));
                        }
                        let find = empty_find_origin::EmptyFind {
                            via,
                            method,
                            which: &which,
                            temporary: rec.borrow().temporary,
                        };
                        let origin = self.nothing_inside_filter_origin(&t, find);
                        Err(Signal::Error(Box::new(AlError {
                            message: format!(
                                "There is no {} within the filter.{BR}{BR}Filters: {filters}",
                                self.caption(&t)
                            ),
                            code: "DB:NothingInsideFilter".into(),
                            call_stack: String::new(),
                            origin,
                            ..Default::default()
                        })))
                    }
                }
            }
            RecordOp::Next => {
                let steps = match args.first() {
                    Some(Value::Integer(n)) => *n,
                    // A whole-number Decimal steps like the Integer (`Calendar.Next(12 / CountFrequency)`); one with a fraction
                    // raises and leaves the row (corpus:"LT PnF Date Decimal"/TryNext, corpus:"LT PnF Date Decimal"/NextBy, corpus:"LT PnF Date Decimal"/Next_Decimal_Whole, corpus:"LT PnF Date Decimal"/Next_Decimal_Fraction,
                    // Next_Decimal_Whole: 1, 2, -1, -2, 12 / 4, 0, 20 past the end; Next_Decimal_Fraction: 1.5, -1.5, 0.4, ...).
                    Some(Value::Decimal(d)) if d.fract().is_zero() && i32::try_from(d.trunc()).is_ok() => {
                        i32::try_from(d.trunc()).unwrap_or(0)
                    }
                    Some(Value::Decimal(d)) if !d.fract().is_zero() => {
                        return Err(Signal::Error(Box::new(AlError {
                            message: format!(
                                "Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value {d} to System.Int32."
                            ),
                            code: "ConversionCast".into(),
                            call_stack: String::new(),
                            ..Default::default()
                        })));
                    }
                    None => 1,
                    other => return unsupported(format!("Next({})", other.describe())),
                };
                let (key, asc) = {
                    let r = rec.borrow();
                    (r.key, r.ascending)
                };
                let forward = (steps >= 0) == asc;
                let mut moved = 0;
                for _ in 0..steps.unsigned_abs().max(if steps == 0 { 0 } else { 1 }) {
                    let pos = position(&t, key, &rec.borrow().fields);
                    match self.scan(rec, &t, forward, Some(pos))? {
                        Some(row) => {
                            // A row Next loads gives the origin FindFirst gives (corpus:"LT Y89 Stale Find"/Y89_Part1_next, corpus:"LT Y89 Stale Find"/Y89_Part1_next_back_forth, corpus:"LT Y89 Stale Find"/Y89_Part1_findset_next, corpus:"LT Y89 Stale Find"/Y89_Part1_descending_next,
                            // Y89_Part1_next, Y89_Part1_findset_next, Y89_Part1_descending_next; corpus:"LT Y89 Stale Find"/Y89_Part1_transfer_find_plus transfer_next).
                            self.find_load = Some(self.next_version_how(rec, &t, forward && args.is_empty()));
                            let loaded = self.load(rec, row);
                            self.find_load = None;
                            loaded?;
                            moved += 1;
                        }
                        None => break,
                    }
                }
                Ok(Value::Integer(if steps < 0 { -moved } else { moved }))
            }
            RecordOp::IsEmpty if self.demo_gl_entry_is_empty(method, &t, rec) => Ok(Value::Boolean(false)),
            RecordOp::Count | RecordOp::IsEmpty => self.count_or_is_empty(&t, method, rec, &cx),
            RecordOp::SetRange => {
                let pos = arg_pos(args, 0)?;
                let ty = t.fields[pos].ty.clone();
                let or_flowfield = self.is_flowfield(&t, pos);
                self.blob_setrange_check(&ty, &args[1..])?;
                let mut r = rec.borrow_mut();
                r.position = None;
                let group = r.filter_group;
                r.filters.remove_key(pos, group);
                r.decimal_cut_filters.retain(|f| !(f.field == pos && f.group == group));
                // A FlowField filter in the OR group is dropped: GetFilters does not show it and no row is filtered by it
                // (corpus:"PW FilterGroup Or Probe"/OrGroup_FlowFieldFilter_BQ, `getFilters`, `flowFieldOnly`, `nameOrFlowField`).
                if group == al_builtins::filter::OR_GROUP && or_flowfield {
                    return Ok(Value::Null);
                }
                if let Some(range) = super::setrange_filter::setrange_filter(&ty, &args[1..])? {
                    let filter = FieldFilter::new(pos, range, group);
                    self.mark_decimal_cut_filter(rec, &mut r, &t, (RecordOp::SetRange, &filter), None, args);
                    r.filters.push(filter);
                }
                Ok(Value::Null)
            }
            RecordOp::SetFilter => {
                let (from_al, fieldref) = self.take_setfilter_callers(args.len());
                let pos = arg_pos(args, 0)?;
                rec.borrow_mut().position = None;
                let ty = t.fields[pos].ty.clone();
                let text = crate::filter_text_arg::filter_text(args.get(1));
                // An empty filter text removes the field's filter: a Query column does so
                // (corpus:"Probe Query Contracts"/Query_GetFilters_TextForSingleAndCombinedFilters, "an empty SetFilter clears the filter"), and the
                // documentation says the same of a Record, also in a filter group other than 0 (types/duration/
                // corpus:"LT P85 Blank Filter": Blank_AfterSetFilterGt_Group0, Blank_Group2_AfterSetFilterGt).
                // `==` on a Text field keeps no filter either; `=` raises (`setfilter_equals_text`).
                if text.trim().is_empty() || self.setfilter_equals_text(&t, pos, &text, args.len())? {
                    let mut r = rec.borrow_mut();
                    let group = r.filter_group;
                    r.filters.remove_key(pos, group);
                    return Ok(Value::Null);
                }
                self.check_set_filter_text(&t, pos, rec, &text, (from_al, fieldref), args)?;
                let enums = self.enum_members_fn();
                let date_ctx = self.date_filter_context_for(&text);
                let parse = |text: &str| {
                    al_builtins::filter::with_date_context(date_ctx, || {
                        // Record.SetFilter and FieldRef.SetFilter measure `<>@` alone on a Code field too (`filter_at_sign`).
                        al_builtins::filter::parse_filter_both_at_signs_measured(text, &args[2..], &ty, &enums)
                    })
                };
                // A RecordId text (`Format(RecordId)`, alone or after `<>`): see `record_id_filter_text`.
                let record_id = match ty {
                    RtType::Library(al_builtins::library_kind::LibraryKind::RecordId) if args.len() <= 2 => {
                        self.record_id_filter_text(text.trim())?
                    }
                    _ => None,
                };
                let shape = super::measured_setfilter::MeasuredSetFilter::of(
                    from_al,
                    &rec.borrow(),
                    &text,
                    args.get(2..).unwrap_or_default(),
                );
                let mut parsed = match record_id {
                    Some(p) => p,
                    None => match self.measured_language_filter(shape.as_ref(), &t, pos)? {
                        Some(expr) => Ok(expr),
                        None => self.set_member_or(shape.as_ref(), (from_al, fieldref), args, (&t, pos), &text, &parse),
                    },
                };
                // A Date text with a piece no filter reads asks `MakeDateFilter` subscribers first.
                if matches!(&parsed, Err(e) if e.starts_with(al_builtins::filter::INVALID_DATE))
                    && matches!(ty, RtType::Date)
                {
                    if let Some(fixed) = self.date_filter_before_error(&text, args.len() > 2, &|t| parse(t).is_ok())? {
                        parsed = parse(&fixed);
                    }
                }
                // An Integer or Time text of letters asks `MakeIntFilter` / `MakeTimeFilter` subscribers first (corpus:"LT W Pt Observe"/Bad_Int,
                // Bad_Time); what BC asks `MakeDateTimeFilter` is pinned only in part (the second call of Bad_DateTime m2 carries a
                // text made from the work date), so a DateTime text that raises it is refused; corpus:"LT Y62 Date Filter Short"/SetFilter_DateTime_TextForms pins the error for the shapes `english_datetime` rejects.
                // A number filter with a placeholder kept as written next to a wildcard has placeholders, so with subscribers it is refused below as well: whether BC raises the event for it is not pinned.
                if matches!(&parsed, Err(e) if e.starts_with(al_builtins::filter::NOT_EVALUATED)
                    || e.starts_with(al_builtins::filter::VARIABLE_NOT_UNDERSTOOD))
                {
                    let event = match ty {
                        RtType::Integer => Some(("makeintfilter", "IntFilterText")),
                        RtType::Time => Some(("maketimefilter", "TimeFilterText")),
                        RtType::DateTime if !dt_rejected(&text) => Some(("makedatetimefilter", "DateTimeFilterText")),
                        _ => None,
                    };
                    if let Some((event, param)) = event {
                        if self
                            .engine
                            .events
                            .is_subscribed(crate::events::FILTER_HELPER_TRIGGERS, event)
                        {
                            if matches!(ty, RtType::DateTime) {
                                return unsupported(format!(
                                    "SetFilter of `{}` on a DateTime field with MakeDateTimeFilter subscribers (not pinned)",
                                    text.trim()
                                ));
                            }
                            if self.global_language() == 1033 && args.len() <= 2 {
                                let failing = parsed
                                    .as_ref()
                                    .err()
                                    .and_then(|e| al_builtins::filter::not_evaluated_value(e))
                                    .unwrap_or_default()
                                    .to_string();
                                if let Some(fixed) =
                                    self.repair_word_filter_text(event, param, &text, &failing, &|t| {
                                        parse(t).map(|_| ())
                                    })?
                                {
                                    parsed = parse(&fixed);
                                }
                            } else {
                                // Another session language or placeholders: whether BC raises the event is not pinned.
                                return unsupported(format!(
                                    "SetFilter of `{}` with {event} subscribers in session language {} or with placeholders (not pinned)",
                                    text.trim(),
                                    self.global_language()
                                ));
                            }
                        }
                    }
                }
                self.at_member_check(fieldref, rec, &text, &t, pos)?;
                let expr = match parsed {
                    Ok(e) => e,
                    // corpus:"LT RcA SetFilter"/SetFilter_Integer_Invalid, corpus:"LT W Pt Observe"/Bad_Int,
                    // Bad_Decimal, Bad_Time, Bad_DateTime m0.
                    Err(e) if e.starts_with(al_builtins::filter::NOT_EVALUATED) && self.global_language() == 1033 => {
                        let (type_name, value) = e[al_builtins::filter::NOT_EVALUATED.len()..]
                            .split_once('\t')
                            .expect("type and value");
                        let reason = format!("The value \"{value}\" can't be evaluated into type {type_name}.");
                        return Err(self.filter_error(&t, pos, text.trim(), &reason));
                    }
                    // A number filter that starts with a placeholder kept as written next to a wildcard
                    // (corpus:"W4 Filter Tests"/SetFilterPercent1_WildcardsAroundThePlaceholder_BQ `num_star_after`).
                    Err(e)
                        if e.starts_with(al_builtins::filter::VARIABLE_NOT_UNDERSTOOD)
                            && self.global_language() == 1033 =>
                    {
                        let value = &e[al_builtins::filter::VARIABLE_NOT_UNDERSTOOD.len()..];
                        let reason = format!("The variable \"{value}\" was not understood.");
                        return Err(self.filter_error(&t, pos, text.trim(), &reason));
                    }
                    // The German error of a date no Date filter reads (corpus:"LT P143 DePlain", _DeRanges.al, _DeFormulas.al).
                    Err(e) if e.starts_with(al_builtins::filter::INVALID_DATE) && self.global_language() == 1033 => {
                        let reason = super::date_format_reason(&e[al_builtins::filter::INVALID_DATE.len()..]);
                        return Err(self.filter_error(&t, pos, text.trim(), &reason));
                    }
                    Err(e) if e.starts_with(al_builtins::filter::FILTER_SYNTAX) && self.global_language() == 1033 => {
                        let inner = &e[al_builtins::filter::FILTER_SYNTAX.len()..];
                        let (shown, inner) = match inner.strip_prefix(al_builtins::filter::AS_WRITTEN) {
                            Some(i) => (text.as_str(), i),
                            None => (text.trim(), inner),
                        };
                        return Err(self.filter_error(&t, pos, shown, inner));
                    }
                    Err(e) if e.starts_with(al_builtins::filter::INVALID_DATE) => {
                        let bad = &e[al_builtins::filter::INVALID_DATE.len()..];
                        return Err(self.german_date_filter_error(&t, pos, text.trim(), bad));
                    }
                    // corpus:"Probe Filter Text Bool Find"/SetFilter_BooleanField_UnknownWord_Throws (SetFilter_BooleanField_UnknownWord_Throws).
                    // A leading blank stays in the quoted filter (corpus:"LT SyT Evaluate"/BT_Evaluate_Boolean_LeadingBlank,
                    // BT_Evaluate_Boolean_LeadingBlank `filter [ Da]`); a trailing one is not pinned.
                    Err(e) if e.starts_with(al_builtins::filter::INVALID_BOOLEAN) => {
                        let word = &e[al_builtins::filter::INVALID_BOOLEAN.len()..];
                        return Err(self.boolean_filter_error(&t, pos, &text, word));
                    }
                    // corpus:"LT P143 GuidInvalid"/P143_GuidInvalid, corpus:"LT P143 FieldRef"/P143_FieldRefGuid.
                    Err(e) if e.starts_with(al_builtins::filter::INVALID_GUID) => {
                        let reason = al_builtins::native::INVALID_GUID_FORMAT;
                        return Err(self.filter_error(&t, pos, text.trim(), reason));
                    }
                    // An empty side of `|` in the measured shapes (`setfilter_empty_or_side`); every other text main refused.
                    Err(e) if e == al_builtins::filter::EMPTY_TERM => {
                        return Err(self
                            .setfilter_empty_or_side(from_al, &t, pos, rec, args)
                            .unwrap_or_else(|| Signal::unsupported(format!("SetFilter: {e}"))));
                    }
                    Err(e) if matches!(ty, RtType::Option(_) | RtType::Enum(_)) => {
                        let call = super::non_member_filter::NonMemberCall::of(shape.as_ref(), fieldref, rec, &text);
                        return Err(self.non_member_filter_error(&call, &t, pos, &e));
                    }
                    Err(e) => return Err(Signal::unsupported(format!("SetFilter: {e}"))),
                };
                let or_flowfield = self.is_flowfield(&t, pos);
                let mut r = rec.borrow_mut();
                let group = r.filter_group;
                r.filters.remove_key(pos, group);
                r.decimal_cut_filters.retain(|f| !(f.field == pos && f.group == group));
                // corpus:"PW FilterGroup Or Probe"/OrGroup_FlowFieldFilter_BQ (`nameOrFlowField`: SetFilter too).
                if group == al_builtins::filter::OR_GROUP && or_flowfield {
                    return Ok(Value::Null);
                }
                let mut filter = FieldFilter::new(pos, expr, group);
                filter.equal_ends = equal_range_ends(args.len(), &filter.expr);
                self.mark_decimal_cut_filter(rec, &mut r, &t, (RecordOp::SetFilter, &filter), Some(text.trim()), args);
                r.filters.push(filter);
                Ok(Value::Null)
            }
            RecordOp::Reset => {
                // Reset also sets the table's globals back to their initial values (ADR-021
                // decision 4; corpus probe TableGlobals_Reset_WhatHappensToTheGlobals).
                self.reset_record_instances(rec, ResetBy::Variable, &mut Vec::new())?;
                // SetAutoCalcFields survives Reset and Clear (corpus:"Probe CalcFields Truncate":
                // SetAutoCalcFields_SurvivesResetAndClear).
                let mut r = rec.borrow_mut();
                r.filters.clear();
                r.decimal_cut_filters.clear();
                // The filter group goes back to 0 (corpus:"LT PnE Record Misc"/RecordRef_FilterGroup `afterReset`).
                r.filter_group = 0;
                // Reset drops the marks too (corpus:"LT RcA CountMark"/ClearMarks_And_Reset `markAfterReset`).
                r.marks.clear();
                r.marked_only = false;
                r.key = 0;
                r.adhoc = None;
                r.ascending = true;
                r.field_descending = 0;
                // Reset sets ReadIsolation back to Default (corpus:"LT CV Read Isolation Tests"/GetterAfterRecordOperations).
                r.read_isolation = Default::default();
                // Reset drops the SetLoadFields request: the next fetch loads every field, the fields in hand stay loaded until
                // then (record/ResetClearsLoadFields.al:59-179, after AddLoadFields and with filters too; Init
                // keeps the request, :181, and Clear drops it, :196).
                r.load.list.replace(None);
                Ok(Value::Null)
            }
            RecordOp::SetCurrentKey => {
                // A RecordRef that sets a key itself (`SetView`) no longer has the key GetTable gave it.
                rec.borrow_mut().get_table_lookup_key = false;
                let mut wanted: Vec<usize> = (0..args.len()).map(|i| arg_pos(args, i)).collect::<Result<_, _>>()?;
                // Only the table's own keys: `t` may end with this record's earlier ad hoc key, and a
                // prefix of it is a new ad hoc key, not that one.
                let declared = self.engine.tables[t.object as usize]
                    .as_ref()
                    .map_or(t.keys.len(), |e| e.keys.len());
                // Fields followed by the whole primary key sort as the key of those fields alone, when the table
                // declares that key: the view and the SetAscending error name only them (record/keys-sorting/
                // corpus:"LT AD SetAscending Ties"/Ties_ExplicitPrimaryKeyInKey, SetCurrentKey(Grp, Id) with primary key Id and a key on Grp).
                {
                    let pk = &t.keys[0];
                    let n = wanted.len();
                    if n > pk.len()
                        && wanted[n - pk.len()..] == pk[..]
                        && wanted[..n - pk.len()].iter().all(|p| !pk.contains(p))
                    {
                        let head = &wanted[..n - pk.len()];
                        if t.keys[..declared].iter().any(|k| k[..] == *head) {
                            wanted.truncate(n - pk.len());
                        }
                    }
                }
                match self.first_key_starting_with(t.object, &t.keys[..declared], &wanted) {
                    Some(k) => {
                        let mut r = rec.borrow_mut();
                        // Another sorting starts ascending again; the same one keeps its directions
                        // (corpus:"LT P68 Ascending"/Reset_And_SetCurrentKey_Reset_Direction).
                        if r.key != k || r.adhoc.is_some() {
                            r.field_descending = 0;
                        }
                        r.key = k;
                        r.adhoc = None;
                        Ok(Value::Boolean(true))
                    }
                    // Fields no key starts with are allowed and order the rows by themselves, then
                    // by the primary key (corpus:"Test Record Nav Contracts"/SetCurrentKey_NonexistentKey_HandledGracefully,
                    // xmlports/TestXmlPortTriggersReplaceViewContracts.al:339-375).
                    None => {
                        let schema = self.engine.program.objects[t.object as usize]
                            .table
                            .as_ref()
                            .expect("table");
                        // A FlowFilter field and a Blob cannot order rows: `Sorting cannot be done based on the
                        // <field> field(s) in the <table> table.` (code DB:Ok; corpus:"W4 Key Tests"/SetCurrentKey_NotStoredFields
                        // and corpus:"Probe ClearAll Key Hyperlink"/SetCurrentKey_OnFlowFieldFlowFilterBlob_Outcome, corpus:"Probe ClearAll Key Hyperlink"/TryKeyFlow, corpus:"Probe ClearAll Key Hyperlink"/TryKeyFlowFilter, corpus:"Probe ClearAll Key Hyperlink"/TryKeyBlob, BC 27.5 and 29.0). A FlowField and a Media
                        // field are accepted and leave the current key the primary key (`CurrentKey()` answers `[Id]`).
                        let is_blob = |p: usize| {
                            matches!(
                                &t.fields[p].ty,
                                RtType::Library(al_builtins::library_kind::LibraryKind::Blob)
                            )
                        };
                        if let Some(&bad) = wanted.iter().find(|&&p| {
                            is_blob(p) || matches!(t.fields[p].ty, RtType::Variant) || schema.fields[p].flow_filter
                        }) {
                            return Err(crate::transactions::al_error_code(
                                &format!(
                                    "Sorting cannot be done based on the {} field(s) in the {} table.",
                                    t.fields[bad].name, t.name
                                ),
                                "DB:Ok",
                            ));
                        }
                        let unordered = |p: usize| {
                            schema.fields[p].calc.is_some()
                                || matches!(
                                    &t.fields[p].ty,
                                    RtType::Library(
                                        al_builtins::library_kind::LibraryKind::Media
                                            | al_builtins::library_kind::LibraryKind::MediaSet
                                    )
                                )
                        };
                        let row_dependent = |p: usize| {
                            schema.fields[p].calc.as_ref().is_some_and(|c| {
                                c.conds.iter().any(|k| {
                                    matches!(
                                        k.value,
                                        al_ir::CalcValue::Field(_)
                                            | al_ir::CalcValue::UpperLimit(_)
                                            | al_ir::CalcValue::FieldFilter(_)
                                            | al_ir::CalcValue::UpperLimitOfFilter(_)
                                    )
                                })
                            })
                        };
                        if let Some(&p) = wanted.iter().find(|&&p| schema.fields[p].calc_refusal.is_some()) {
                            return unsupported(format!(
                                "SetCurrentKey on the FlowField {}, whose formula is not lowered (probe wanted)",
                                t.fields[p].name
                            ));
                        }
                        // A FlowField whose value depends on the row (a `field()` condition) is reported as the key, alone and
                        // after a normal field (corpus:"LT Y8 SetCurrentKey Not Stored"/Y8_SetCurrentKey_NotStoredFields; corpus:"LT P166 Key Flow Order":
                        // 109-113 also pins the order of the rows, not built: [`FLOWFIELD_KEY`]), against the FlowField without
                        // conditions below (corpus:"W4 Key Tests"/SetCurrentKey_NotStoredFields). Together with a Media field or a FlowField without conditions:
                        // not pinned.
                        if wanted.iter().any(|&p| row_dependent(p)) {
                            let is_media = |p: usize| {
                                matches!(
                                    &t.fields[p].ty,
                                    RtType::Library(
                                        al_builtins::library_kind::LibraryKind::Media
                                            | al_builtins::library_kind::LibraryKind::MediaSet
                                    )
                                )
                            };
                            if let Some(&p) = wanted
                                .iter()
                                .find(|&&p| !row_dependent(p) && (unordered(p) || is_media(p) || !t.fields[p].stored))
                            {
                                return unsupported(format!(
                                    "SetCurrentKey on a FlowField whose value depends on the row together with {}: not pinned (probe wanted)",
                                    t.fields[p].name
                                ));
                            }
                            if let Some(answer) = self.temporary_lookup_key(rec, &t, &wanted)? {
                                return Ok(answer);
                            }
                            let index = self.engine.tables[t.object as usize]
                                .as_ref()
                                .map_or(0, |e| e.keys.len());
                            let mut r = rec.borrow_mut();
                            r.field_descending = 0;
                            r.key = index;
                            r.adhoc = Some((index, wanted));
                            if r.unpinned_buffer.is_none() {
                                r.unpinned_buffer = Some(FLOWFIELD_KEY);
                            }
                            return Ok(Value::Boolean(true));
                        }
                        let media = |p: usize| {
                            matches!(
                                &t.fields[p].ty,
                                RtType::Library(
                                    al_builtins::library_kind::LibraryKind::Media
                                        | al_builtins::library_kind::LibraryKind::MediaSet
                                )
                            )
                        };
                        // Media and MediaSet fields: the record answers them as its key (corpus:"LT AR Record Probes"/SetCurrentKey_Media, corpus:"LT AR Record Probes"/SetCurrentKey_MediaSet), a by-value
                        // copy the primary key (corpus:"W4 Key Tests"/SetCurrentKey_NotStoredFields); the rest is refused ([`MEDIA_KEY`]). Together with a
                        // FlowField: not pinned.
                        if wanted.iter().all(|&p| media(p)) {
                            let index = self.engine.tables[t.object as usize]
                                .as_ref()
                                .map_or(0, |e| e.keys.len());
                            let mut r = rec.borrow_mut();
                            r.field_descending = 0;
                            r.key = index;
                            r.adhoc = Some((index, wanted));
                            if r.unpinned_buffer.is_none() {
                                r.unpinned_buffer = Some(MEDIA_KEY);
                            }
                            return Ok(Value::Boolean(true));
                        }
                        if wanted.iter().any(|&p| media(p)) && wanted.iter().all(|&p| unordered(p)) {
                            return unsupported(
                                "SetCurrentKey on a Media field together with a FlowField: what the key is is not pinned",
                            );
                        }
                        if wanted.iter().all(|&p| unordered(p)) {
                            let mut r = rec.borrow_mut();
                            r.key = 0;
                            r.adhoc = None;
                            return Ok(Value::Boolean(true));
                        }
                        if let Some(&bad) = wanted.iter().find(|&&p| unordered(p) || !t.fields[p].stored) {
                            return unsupported(format!(
                                "SetCurrentKey on {} together with other fields: whether the key stays the primary key is not pinned",
                                t.fields[bad].name
                            ));
                        }
                        // `t` already holds this record's earlier ad hoc key, if any.
                        let index = self.engine.tables[t.object as usize]
                            .as_ref()
                            .map_or(0, |e| e.keys.len());
                        let mut r = rec.borrow_mut();
                        if r.adhoc.as_ref().map(|a| &a.1) != Some(&wanted) {
                            r.field_descending = 0;
                        }
                        r.key = index;
                        r.adhoc = Some((index, wanted));
                        Ok(Value::Boolean(true))
                    }
                }
            }
            RecordOp::Validate => {
                let entry = self.take_validate_site(rec);
                let pos = arg_pos(args, 0)?;
                // `Validate(Field)` checks the value the field holds (its relation, its properties).
                if args.get(1).is_none() {
                    al_builtins::placeholder_output::size_read(
                        &rec.borrow().fields[pos],
                        "Validate of a record field holding the value",
                    )?;
                }
                let engine = self.engine.clone();
                let schema = engine.program.objects[t.object as usize].table.as_ref().expect("table");
                let field = &schema.fields[pos];
                // A field with an OnValidate trigger is left to the trigger: PG_Validate_TriggerReadsUnloadedField names the field the
                // trigger reads, not the validated one (P170JitLoadGone.al:634-651).
                if !rec.borrow().temporary && field.on_validate.is_none() {
                    let (before, after) = self.ext_validate_order(&t, field)?;
                    if before.is_empty() && after.is_empty() {
                        self.validate_jit_gone(rec, pos)?;
                    }
                }
                // A FlowField (corpus:"LT DI FW Write Tests"): flowfields.rs `validate_flowfield` raises or refuses
                // what is not a Decimal Sum; for that one the value goes in, OnValidate runs, then `write_sum_difference`.
                let sum_flowfield = !field.stored && !field.flow_filter && field.id < 2_000_000_000;
                // The error of a FlowField that is no Decimal, raised after OnValidate ran (corpus:"FFM Ops Tests"/FlowFieldValidate_ValueAndTrigger_Group2).
                let mut flowfield_error = None;
                if sum_flowfield {
                    flowfield_error = self.validate_flowfield(rec, &t, pos)?;
                }
                // A Validate nested in an OnValidate of the same record gets the outer call's before-image as xRec
                // (corpus record/TestXRecContracts.al:133): the xRec handle of the operation around it (`nested_validate_xrec`).
                // `handle` is the address of `rec`, which this call borrows for as long as the entry exists, and the
                // entry is popped below on every way out (the result is held, not `?`-ed, until then), so no other
                // record can get the address while it is on the stack (tests/store/xrec.rs).
                let handle = entry.0;
                let outer = self.outer_validate_before(rec, entry.1);
                let before = self.validate_before_image(handle, outer.clone(), rec, args.get(1).is_some())?;
                let old_value = rec.borrow().fields[pos].clone();
                let snapshot = rec.borrow().fields.to_vec();
                let new_value = match args.get(1) {
                    // Validate of an Option field with a BigInteger beyond Integer raises Overflow, where an assignment raises
                    // ConversionCast (corpus:"LT P79 Big Option Arg Field"/Field_ValidateBigToOption). An Enum
                    // field takes a BigInteger only through FieldRef.Validate (a Variant parameter), and raises the same
                    // (corpus:"LT BigInt To Option"/QO_Variant_ToEnumFieldRef_Validate).
                    Some(Value::BigInteger(n))
                        if i32::try_from(*n).is_err() && matches!(field.ty, RtType::Option(_) | RtType::Enum(_)) =>
                    {
                        return al_builtins::native::raise(
                            "Arithmetic operation resulted in an overflow.",
                            "AL:Overflow",
                        );
                    }
                    // The range of a Decimal field is checked before the relation and OnValidate.
                    Some(v) => {
                        crate::recmeta::tdd_fits(field, v)?;
                        Some(self.range_checked(entry.1.as_ref(), rec, pos, ops::convert(v.clone(), &field.ty)?)?)
                    }
                    None => None,
                };
                // The relation is checked before the value goes in and before OnValidate runs; a
                // refused value is never stored (corpus record/TestCalcFormulaSystemFieldsTests.Codeunit.al:253).
                self.validate_relation(
                    rec,
                    &t,
                    pos,
                    new_value.clone().unwrap_or_else(|| old_value.clone()),
                    new_value.is_some(),
                    entry.1,
                )?;
                if let Some(v) = new_value {
                    self.write_validated(rec, pos, v);
                }
                let (xrec, nest) =
                    self.enter_validate_xrec(rec, entry.1, args.get(1).is_some(), field.on_validate, &before);
                let outermost = outer.is_none().then_some(before);
                // The value converted and went in; the xRec above was made before the mark (`load-fields-written`).
                crate::partial::note_buffer_write(&mut rec.borrow_mut());
                let validated = self.while_validating(entry, args.get(1).is_some(), rec, &xrec, outermost, |s| {
                    s.validate_hooks(&t, rec, &xrec, field, snapshot)
                });
                if nest {
                    self.leave_shared_xrec();
                }
                self.validate_xrec_back(rec, &xrec);
                validated?;
                if sum_flowfield {
                    self.finish_flowfield_validate(rec, &t, pos, flowfield_error, args.get(1).cloned(), old_value)?;
                }
                Ok(Value::Null)
            }
            RecordOp::Rename => {
                let from_al = std::mem::take(&mut self.tx.rename_from_al);
                // Whether the caller uses the answer, read here: the code of the triggers and events overwrites `ret_used`.
                let (result_used, rename_note) = (self.ret_used, self.rename_note(rec, &t));
                let old_key = Self::sql_key(rec, &t, &rec.borrow().fields);
                self.note_bulk_write(rec, &t, crate::state::TxWriteKind::Other, &old_key);
                if !rec.borrow().temporary {
                    self.rename_jit_gone(rec)?;
                }
                // Fields that relate to this table follow the rename; a temporary record has none.
                let refs = if rec.borrow().temporary {
                    crate::rename::References::default()
                } else {
                    self.rename_references(&t)?
                };
                let old = rec.borrow().fields.to_vec();
                let mut new = old.clone();
                // A temporary record's Blob reads empty through a stream right after a Rename, whether the write was
                // persisted or not (corpus:"PA Stream Contracts"/TempRename_UnpersistedBlobWrite,
                // TempRename_PersistedBlobWrite, TempRename_BlobInsertedWithValueThenRename), while the bytes stay in the
                // row: a Get and CalcFields read them back (corpus:"Test Blob Rename Isolation":
                // TempBlob_UncommittedWrite_Rename_SameInstanceReGet_KeepsWrite).
                if rec.borrow().temp_id.is_some() {
                    for (i, v) in new.iter_mut().enumerate() {
                        if let Value::Blob(b) = v {
                            let kept = Self::renamed_row_blob(b);
                            *b = match self.default_value(&t.fields[i].ty) {
                                Value::Blob(empty) if b.borrow().persisted => empty,
                                _ => kept,
                            };
                        }
                    }
                }
                // Every Blob field of a database record: the variable shows no value in any of them after a Rename, the
                // table's own field and other apps' extension fields alike, while the renamed row holds the variable's
                // content from before the Rename, also a write since the last Insert or Modify
                // (corpus:"LT BW Cross App Tests"/Rename_BlobOnlyExtensionOfAnotherApp_BlobAndOldKey, corpus:"LT BW Cross App Tests"/Rename_UnsavedBlobWrites_OwnFieldAndTwoExtensionFields, corpus:"LT BW Cross App Tests"/Rename_BlobsWrittenBeforeInsert_OwnFieldAndTwoExtensionFields, corpus:"LT BW Cross App Tests"/Rename_UnsavedOverwriteOfInsertedBlobs_OwnFieldAndTwoExtensionFields; a table of the caller's
                // own app: corpus:"LT BW Cross App Tests"/Rename_BlobOfTableOfThisApp_VariableAfterRename).
                let database_blobs = Self::renamed_database_blobs(rec, &old);
                // More values than the primary key has fields (corpus:"LT RfT Write"/Rename_Variants `rename_too_many`).
                if args.len() > t.keys[0].len() {
                    return Err(self.rename_argument_count_error());
                }
                for (n, &field) in t.keys[0].iter().enumerate() {
                    let ty = t.fields[field].ty.clone();
                    if let Some(v) = args.get(n) {
                        new[field] = self.rename_argument(v, &ty)?;
                    }
                }
                self.refuse_unread_references(&t, &refs, &old, &new)?;
                self.refuse_selected_company_rename(rec.borrow().temporary, &t, &old, &new)?;
                let auto_increment_refusal = self.check_rename_values(rec, &t, &old, &mut new)?;
                if self.is_profile_row(&t, rec.borrow().temporary) {
                    self.profile_before_rename(&t, &old, &new)?;
                }
                // After the All Profile key check: a tenant profile renamed from the empty App ID gets that error
                // (corpus:"Test All Profile Table"/AllProfile_RenameTenantProfileOntoAnInstalledAppId_IsRefused).
                // A stale record gets DB:RecordChanged before the blank-key error (stale_rename.rs).
                // Rec with another SystemId than its row's: after the triggers, behind that error (`changed_system_id.rs`).
                let mut stale = self.stale_rename(&cx, rec, &t, &refs, &old, &new, from_al, rename_note.0);
                if !from_al || !Self::holds_other_system_id(&t, rec) {
                    std::mem::replace(&mut stale, Ok(()))?;
                }
                let blank_key = self.blank_key_rename(&cx, rec, &t, &refs, &old, &new, from_al)?;
                // The row is found under the key the column holds (corpus:"LT P130 Date Filters"/RH_TimeKey_Milliseconds_ModifyRenameDelete: the record holds 10:00:00 after
                // Get('A', 10:00:00.001) and its Rename to 12:00:00.001 is found under 12:00:00).
                let old_pk = Self::sql_key(rec, &t, &old);
                // A Rename of a row that holds a Time past the day: whether the row keeps it is not probed.
                if !rec.borrow().temporary
                    && self
                        .store_for(rec)?
                        .get(&cx, &t, &old_pk)
                        .map_err(|e| Signal::unsupported(format!("{e}")))?
                        .is_some_and(|r| r.iter().any(crate::sqltime::is_rolled))
                {
                    return unsupported("a Rename of a row that holds a Time stored as 23:59:59.999 (not probed)");
                }
                // Read before the triggers, on the buffer the test left (`assigned_audit::rename_audit`).
                let audit = self.rename_audit(&cx, &t, rec, &old_pk)?;
                let new_rounds = !rec.borrow().temporary && crate::sqltime::key_rounds(&t.primary_key(&new));
                if new_rounds && !refs.is_empty() {
                    return unsupported(
                        "a Rename to a Time or DateTime key value the SQL column rounds, of a table other tables relate to (not pinned)",
                    );
                }
                // Rec carries the new key and xRec the old row in the events and the trigger
                // (corpus:"Test Table Event Dispatch"/TableEvent_OnAfterRename_Subscriber_FiresWithOldAndNewKeys).
                let old_fields = old.clone();
                crate::platform::assumed_value::renamed(&mut rec.borrow_mut().fields, new.clone());
                let (xrec, _write_call) = self.rename_xrec(from_al, rec, old.clone());
                // The new key is in Rec, not in xRec; a Rename that puts the old key back takes the mark back (`load-fields-written`).
                let mark_at_call = crate::partial::note_buffer_write(&mut rec.borrow_mut());
                // Rename always runs the trigger; RunTrigger is true (docs/probes-needed.md).
                let view = self.rename_view(rec);
                self.table_event(&t, "onbeforerenameevent", rec, Some(&xrec), true, None)?;
                self.run_ext_trigger(&t, "OnBeforeRename", rec, Some(&xrec))?;
                if let Some(tr) = self.table_trigger(&t, "OnRename") {
                    self.run_trigger(t.object as usize, tr, rec, Some(&xrec))?;
                }
                self.run_ext_trigger(&t, "OnRename", rec, Some(&xrec))?;
                // Names the new key (`changed_system_id.rs`).
                // Either error leaves Rec as it was before the Rename, a trigger's writes undone too (corpus PR 2555 `SidMatrix_*`,
                // the variable after the error).
                let system_id = self.changed_system_id(&t, rec, from_al);
                if let Err(e) = system_id.and(stale) {
                    rec.borrow_mut().fields = old.clone().into();
                    return Err(e);
                }
                self.before_row_write(&t, rec, None)?;
                self.raise_deferred_auto_increment(&cx, &t, rec, &xrec, (&old_pk, &old), auto_increment_refusal)?;
                self.blank_key_rename_raise(&t, rec, blank_key, &old)?;
                let (_, mark) = self.marked(|s| s.bump_row_version(&t, rec));
                let _ = self.stamp_rename(&t, rec);
                let row = audit.row(&rec.borrow().fields);
                if let Some(unique_key) = self.unique_violation(rec, &t, &row, Some(&old_pk))? {
                    self.rename_taken_back(rec, old.clone(), mark_at_call);
                    // A Rename raises whether or not its result is used, like onto an existing primary key below
                    // (corpus-pr2778:"LT DKS Temporary Writes", "LT DKS Key Shapes"/DependencyAppEnabledKey).
                    if result_used {
                        assume(Assumption::RenameDuplicateRaisesWhenUsed);
                    }
                    self.ret_used = false;
                    return self.fail_unique(&t, unique_key, &row);
                }
                // A temporary row whose Insert stored a FlowFilter value (`flow_filter_positions`): what a Rename keeps is not pinned.
                if rec.borrow().temporary {
                    let ff = self.flow_filter_positions(&t);
                    if !ff.is_empty() {
                        let stored_old = self
                            .store_for(rec)?
                            .get(&cx, &t, &old_pk)
                            .map_err(|e| Signal::unsupported(format!("{e}")))?;
                        if let Some(o) = stored_old
                            && ff.iter().any(|&i| {
                                ops::compare(&o[i], &self.default_value(&t.fields[i].ty)).ok()
                                    != Some(std::cmp::Ordering::Equal)
                            })
                        {
                            return unsupported(
                                "a Rename of a temporary row whose Insert stored a FlowFilter value (not pinned)",
                            );
                        }
                    }
                }
                let mut stored = Self::to_store(rec, self.stored_view(&t, &row));
                if let Some(bad) = self.sql_columns(rec, &t, &mut stored, crate::decimal_column::Write::Rename)? {
                    return self.fail_rename_sql_range(rec, &t, bad, (from_al, refs.is_empty()), &old);
                }
                Self::refuse_rename_writing_rolled(&stored)?;
                // A rename to the key the row has succeeds and writes the row again, which is what
                // stamps it (corpus:"Test Record SystemId"/Record_Rename_ToTheSameKey_MovesSystemModifiedAt, corpus:"Test Record SystemId"/Initialize).
                let same_key = ops::compare_keys(&old_pk, &Self::sql_key(rec, &t, &row))?;
                let before_store = self.store.change_counter();
                match self.store_rename(rec, &cx, &t, (&old_pk, same_key), stored, mark)? {
                    RenameOutcome::Renamed => {
                        self.note_row_written(rec, &t);
                        self.rename_handed_xrecs(rec, &old);
                        // A Rename of another key with nothing written before it (no trigger write) is noted as one write of the
                        // row (`table_writes_known`). Fields of other tables that relate to the table do not matter while no row
                        // follows the rename: the rows of ALT Universal, which fields of other tables relate to, are renamed this way
                        // (corpus:"LT SB Stale Own Modify" TE_*_RenameOtherRow_*). A row that follows is a store
                        // write nobody notes, which `writes_all_noted` sees.
                        if !same_key
                            && before_store == rename_note.1
                            && self.tx.open.writes.len() == rename_note.0 + 1
                            && let Some(w) = self.tx.open.writes.last_mut()
                            && w.kind == crate::state::TxWriteKind::Other
                        {
                            w.kind = crate::state::TxWriteKind::Rename;
                            w.pk = t.primary_key(&old_fields);
                            w.before = rename_note.1;
                            w.after = self.store.change_counter();
                            self.effect_log
                                .bulk_ended(t.object, crate::state::TxWriteKind::Other, w.after);
                            let company = rec.borrow().company.clone();
                            self.end_row_version_write(t.object, &company);
                        }
                        self.origin_after_rename(&t, rec, &old);
                        self.note_own_rename(&t, rec, rename_note);
                        // The record itself shows no Blob value after a Rename of a temporary record; the row keeps one only when a write came
                        // after the last Insert or Modify (record/PnABlobAssignRename.al:RenameTemporary_* `A..E-rec-content`).
                        // So does a database record for every Blob field, while the renamed row keeps the bytes
                        // (BwCrossAppTests.al:89-115: `blob in variable after rename = <none>`, `NEW blob = blob of OLD`;
                        // :234-309: `variable = <none>;<none>;<none>;`, own field and both extension fields).
                        // CalcFields on the variable then reads the renamed row (corpus:"LT BW Cross App Tests"/Rename_UnsavedBlobWrites_OwnFieldAndTwoExtensionFields, corpus:"LT BW Cross App Tests"/Rename_BlobsWrittenBeforeInsert_OwnFieldAndTwoExtensionFields, corpus:"LT BW Cross App Tests"/Rename_UnsavedOverwriteOfInsertedBlobs_OwnFieldAndTwoExtensionFields, corpus:"LT BW Cross App Tests"/Rename_BlobOfTableOfThisApp_VariableAfterRename, `variable
                        // after CalcFields`), as for a row read with Get.
                        for &i in &database_blobs {
                            let empty = self.default_value(&t.fields[i].ty);
                            if let Value::Blob(b) = &empty {
                                b.borrow_mut().fetched = false;
                            }
                            rec.borrow_mut().fields[i] = empty;
                        }
                        if rec.borrow().temp_id.is_some() {
                            let own: Vec<(usize, Value)> = rec
                                .borrow()
                                .fields
                                .iter()
                                .enumerate()
                                .filter(|(_, v)| matches!(v, Value::Blob(_)))
                                .map(|(i, _)| (i, self.renamed_blob(&old_fields, &t, i)))
                                .collect();
                            let mut r = rec.borrow_mut();
                            for (i, empty) in own {
                                r.fields[i] = empty;
                            }
                        }
                        // A company that is renamed takes its data with it
                        // (record/TestChangeCompanyRows... TestChangeCompanyFiltersCopyDeleteContracts.al:170-212).
                        if !same_key && self.is_company_table(&t) && !rec.borrow().temporary {
                            let (from, to) = (
                                al_builtins::native::text_of(&old_fields[0]).unwrap_or_default(),
                                al_builtins::native::text_of(&row[0]).unwrap_or_default(),
                            );
                            self.store.rename_company(&from, &to);
                            if self.full_copies.remove(from.as_str()) {
                                self.full_copies.insert(to.to_string());
                            }
                        }
                        if !same_key && self.is_profile_row(&t, rec.borrow().temporary) {
                            self.profile_after_rename(&t, &old_fields, &row)?;
                        }
                        let cascade = (!same_key)
                            .then(|| self.cascade_of(rec, &refs, (&old_fields, &row), from_al && !result_used));
                        let cascade = self.rename_related_rows_first(rec, &t, cascade)?;
                        if !same_key {
                            self.move_record_links(&t, rec, &old_fields)?;
                        }
                        self.rename_view_back(rec, &xrec, view);
                        self.mark_follows_rename(&t, rec, &old_pk)?;
                        self.ext_after_rename_then_related_rows(rec, &t, &xrec, cascade)?;
                        self.table_event(&t, "onafterrenameevent", rec, Some(&xrec), true, None)?;
                        self.renamed(rec, &xrec, t.object as usize, from_al)
                    }
                    RenameOutcome::NotFound | RenameOutcome::AlreadyExists
                        if new_rounds
                            || (!rec.borrow().temporary && crate::sqltime::key_rounds(&t.primary_key(&old))) =>
                    {
                        self.rename_taken_back(rec, old.clone(), mark_at_call);
                        unsupported(
                            "a failed Rename of a record whose Time or DateTime key value the SQL column rounds (its error is not pinned)",
                        )
                    }
                    RenameOutcome::NotFound => {
                        self.rename_taken_back(rec, old.clone(), mark_at_call);
                        self.fail(&t, &old, false)
                    }
                    // A rename that cannot be done raises whether or not the Boolean is used (corpus:"LT RfT Write"/Rename_Variants
                    // `rename_existing`: `B := RecRef.Rename('D2')`).
                    RenameOutcome::AlreadyExists => {
                        self.rename_taken_back(rec, old, mark_at_call);
                        self.ret_used = false;
                        self.fail(&t, &row, true)
                    }
                }
            }
            // No argument restarts the AutoIncrement counter as `true` does (corpus-pr3011:"LT Marks Trunc Counter"/Counter_Plain_Off).
            RecordOp::Truncate => {
                let reset = args.is_empty() || arg_bool(args, 0)?;
                self.truncate_all(&cx, &t, rec, reset, !args.is_empty())
            }
            // Only the AL call `Record.CalcFields` asks as `Asked::CalcFields` (permission_system_flowfield.rs).
            RecordOp::CalcFields | RecordOp::CalcSums | RecordOp::SetAutoCalcFields => self.flow_op(method, rec, args),
            RecordOp::LoadFields => self.load_fields_row(rec, &t, args),
            RecordOp::SetLoadFields
            | RecordOp::AddLoadFields
            | RecordOp::AreFieldsLoaded
            | RecordOp::SetBaseLoadFields => self.load_fields_op(method, rec, &t, args),
            other => self.record_meta_op(other, rec, &t, args),
        }
    }

    /// What a database call checks and notes before the operation itself. It is a function of its own so that its locals are
    /// off the stack while the operation runs: a write can nest in the triggers of another write up to `MAX_OPEN_CALLS` deep.
    #[inline(never)]
    fn database_call_starts(
        &mut self,
        t: &std::sync::Arc<TableDef>,
        method: RecordOp,
        rec: &Rec,
        args: &mut [Value],
        cx: &al_data::AccessContext,
    ) -> Result<(), Signal> {
        self.no_company_gate(t, method, rec, &cx.company, args)?;
        if matches!(
            method,
            RecordOp::Insert
                | RecordOp::Modify
                | RecordOp::Delete
                | RecordOp::DeleteAll
                | RecordOp::ModifyAll
                | RecordOp::Rename
                | RecordOp::Truncate
        ) && !rec.borrow().temporary
        {
            self.bg_refuse_write(t.object as usize, method.name())?;
            // At a type that does not write (Snapshot, Browse, Report) the write raises.
            self.gate_read_only_type(method, t, rec, args, cx)?;
            self.gate_write(method)?;
            self.api_web_service_unmeasured_write(cx, t, rec, method, args)?;
            // Modify and Delete ask further down, after they looked for the row.
            if !matches!(method, RecordOp::Modify | RecordOp::Delete)
                && let Some(e) = self.read_only_platform_table(t, rec, method)
            {
                return Err(Signal::Error(Box::new(e)));
            }
            if self.engine.program.objects[t.object as usize].id == Some(2_000_000_130) {
                return Err(self.device_write(t, method, args)?);
            }
            // Inside a TryFunction whose result is used only Insert is pinned (corpus:"LT CU Try Tests");
            // writes to a temporary record are allowed (corpus:"LT CU Try Tests"/TryInsertOnly_ExpressionForm, corpus:"LT CU Try Tests"/TryTemporaryWrites_ExpressionForm), and never reach here. A write to a CRM table goes to its
            // table connection, not to SQL: inside such a TryFunction Insert, Modify, Delete and Rename run and raise their own
            // errors (corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_FindSetOrderAndFilters, corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_ModifyDeleteRename, corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_ErrorsWithConnection, `rename` ok, `insert duplicate`
            // DB:RecordExists, `modify missing` DB:RecordNotFound).
            if rec.borrow().crm
                && matches!(
                    method,
                    RecordOp::Insert | RecordOp::Modify | RecordOp::Delete | RecordOp::Rename
                )
            {
            } else if matches!(method, RecordOp::Insert | RecordOp::Modify) {
                self.gate_used_try_row_write(t, method)?;
            } else {
                self.gate_used_try_other_write(t, method)?;
            }
            self.user_bulk_refusal(t, rec.borrow().temporary, method)?;
            // A write call is a step of the moment an Update report is measured at (`OpenTx::moment`).
            // It starts the transaction, also a DeleteAll that finds no row
            // (corpus:"Probe System Enum Members"/CurrentTransactionType_AfterDeleteAllOfNoRows, corpus:"Test Database Extended":
            // Database_CurrentTransactionType_SetAfterWriteOp_Throws over fixture DeleteAlls).
            if !(method == RecordOp::Truncate && self.truncate_answers_without_write(t, rec)?) {
                self.moment_db_call(method, true);
                self.note_tx_call(method, t, rec, args);
                self.tx.phase = crate::transactions::TxPhase::Write;
            }
        }
        if !rec.borrow().temporary && Self::is_read_call(method) {
            self.note_tx_call(method, t, rec, args);
            if self.tx.phase == crate::transactions::TxPhase::Fresh {
                // A read call starts it too (corpus:"Probe System Enum Members"/CurrentTransactionType_SetAfterReadOnlyAndAfterCommit).
                self.tx.phase = crate::transactions::TxPhase::Read;
            }
            // A read call is a step of the moment an Update report is measured at (`OpenTx::moment`).
            self.moment_db_call(method, false);
            // What LastUsedRowVersion reports after a read of a table the open transaction inserted into.
            let company = rec.borrow().company.clone();
            // GetBySystemId, Find('='), Find('-'), Find('+') and a CalcFields of a record whose own table holds inserted rows
            // send those rows too (metadata/platform-tables/PlTRowVersionValue.al:917-980
            // NP3_RowVersions_InsertThenGetBySystemId_OpenTransaction, _InsertThenFind_OpenTransaction, :1009-1040
            // _InsertThenCalcFields_OpenTransaction). corpus:"LT RV Tests" NP4_RowVersions_InsertA_FindSetNextOfB and
            // _InsertA_FindFormsOfB: Next() and Find('='/'>'/'<'/'-'/'+') of another table send nothing;
            // _InsertA_FindSetNextAndFindGreaterOfA: Find('>') of the inserted table sends its rows. A CalcFields whose own
            // table holds none, Next or Find('<') of the inserted table, Next(N) and other Find forms stay unpinned.
            let own_pending = self
                .tx
                .open
                .row_versions
                .pending_inserts
                .iter()
                .any(|(o, c, _, _)| *o == t.object && *c == company);
            let find_form = match args.first() {
                Some(Value::Text(w)) => Some(w.as_str()),
                _ => None,
            };
            let next_or_find_form = match method {
                RecordOp::Find => match find_form {
                    Some(">") => true,
                    Some("<") => !own_pending,
                    _ => false,
                },
                // Only Next() is pinned: Next(1) and other steps stay unpinned.
                RecordOp::Next => !own_pending && args.is_empty(),
                _ => false,
            };
            let more = next_or_find_form
                || match method {
                    RecordOp::GetBySystemId => true,
                    RecordOp::Find => matches!(find_form, Some("=" | "-" | "+")),
                    RecordOp::CalcFields => own_pending,
                    _ => false,
                };
            let sends = more || super::stale::is_row_version_send_read(method);
            self.note_read_for_row_versions(
                t.object,
                &company,
                sends,
                self.measured_send_read(method, find_form, &rec.borrow()),
            );
            self.restamped_find(cx, t, &rec.borrow(), method, find_form)?;
            use crate::recmeta::{ISOLATION_REPEATABLE_READ, ISOLATION_UPDLOCK};
            // The assignment of a locking isolation opened the write transaction (`RecordOp::ReadIsolation`), the read does
            // not: a Get, Find('='), IsEmpty, Count, Next or CalcFields under UpdLock or RepeatableRead set in an earlier
            // transaction leaves IsInWriteTransaction No and a guarded Codeunit.Run runs (corpus PR 896
            // corpus:"LT NP4 Misc Tests" Y9_UpdLock_SetBeforeCommit_FirstRead, Y9_RepeatableRead_SetBeforeCommit_FirstRead
            // `before=No|...|after=No`, `ran=Yes tx=No`). Another read there (FindFirst, FindSet, FindLast, another Find) is not
            // pinned. A ReadCommitted read opens none (corpus:"Test Codeunit Run Write Tx"/RN_ReadIsolation_WriteTransactionState); a ReadUncommitted
            // read opens none under an assumption.
            let pinned_read = match method {
                RecordOp::Get | RecordOp::IsEmpty | RecordOp::Count | RecordOp::Next | RecordOp::CalcFields => true,
                RecordOp::Find => matches!(args.first(), Some(Value::Text(w)) if w.as_str() == "="),
                _ => false,
            };
            self.tx.open.locks.db_reads += 1;
            let locks = &mut self.tx.open.locks;
            match rec.borrow().read_isolation.assigned() {
                ISOLATION_REPEATABLE_READ | ISOLATION_UPDLOCK
                    if locks.lock_tx && matches!(method, RecordOp::FindFirst | RecordOp::FindSet) =>
                {
                    locks.isolation_lock = true;
                    locks.note_isolation_lock(t.object, rec.borrow().company.clone(), rec);
                }
                ISOLATION_REPEATABLE_READ | ISOLATION_UPDLOCK => {
                    if !locks.lock_tx && !pinned_read {
                        locks.locking_read_tx_unpinned = true;
                    }
                    // Another cause already recorded is kept: `lock_unpinned` names this read only while such reads are its
                    // only cause (see `read_of_others_only` in the stale-buffer decision).
                    locks.note_unpinned(UnpinnedLock::LockingRead);
                    locks.note_isolation_lock(t.object, rec.borrow().company.clone(), rec);
                }
                _ => {}
            }
        }
        Ok(())
    }

    /// `Record.Count` and `Record.IsEmpty`.
    fn count_or_is_empty(
        &mut self,
        t: &std::sync::Arc<TableDef>,
        method: RecordOp,
        rec: &Rec,
        cx: &al_data::AccessContext,
    ) -> Result<Value, Signal> {
        let count_by_al = method == RecordOp::Count && self.is_al_record_call(RecordOp::Count, rec);
        let (filters, flow_field_filters) = self.split_filters_read(rec, count_by_al)?;
        let n = if flow_field_filters.is_empty() && !rec.borrow().marked_only {
            // IsEmpty needs one row: the store stops at it.
            let limit = if method == RecordOp::IsEmpty { 1 } else { usize::MAX };
            self.store_for(rec)?
                .count_up_to(cx, t, &filters, limit)
                .map_err(|e| Signal::unsupported(format!("{e}")))?
        } else {
            // Rows are tested one by one against the calculated FlowFields.
            let mut n = 0;
            let mut after = None;
            while let Some(row) = self.scan(rec, t, true, after)? {
                n += 1;
                if method == RecordOp::IsEmpty {
                    break;
                }
                after = Some(position(t, rec.borrow().key, &row));
            }
            n
        };
        let n = self.cached_count(rec, cx, t, method, flow_field_filters.is_empty(), n)?;
        Ok(if method == RecordOp::Count {
            Value::Integer(n as i32)
        } else {
            Value::Boolean(n == 0)
        })
    }

    /// A guarded Insert whose result is used failed on an existing key: the SystemId the variable holds becomes null where a
    /// pin or a probe measures it, given the id the variable held before the call and whether it shared its temporary table
    /// then (`before_insert`), and the Insert's arguments.
    /// - A database record's Insert() and Insert(true), with and without an id set before: pinned
    ///   (events/table-events/UfFailedInsertSystemId.al:52-60, :124-132; al-runner issue 6153).
    /// - On assumption `failed-insert-system-id-temp-and-with-id` (corpus PR 1313 record/crud/RecordPathsUnpinned.al:376-430):
    ///   a temporary record that got its table by `Copy(x, true)`, held by that pair only, by Insert(), with and without an id set before, and by
    ///   Insert(false, true) with an id set before; a database record by Insert(false, true) with an id set before. The
    ///   variable keeps the mark until a read of its SystemId marks the assumption (`failed_insert_id_read`).
    ///
    /// Every other shape keeps what the variable holds (main). The row the variable held ends with the Insert
    /// (`changed_system_id.rs` `HeldBeforeInsert`).
    fn null_system_id_after_failed_insert(
        &self,
        rec: &Rec,
        id_slot: Option<usize>,
        before: &(Option<Value>, bool),
        args: [bool; 2],
    ) {
        let Some(i) = id_slot else { return };
        let ([run, keep_id], (before, shared)) = (args, (before.0.as_ref(), before.1));
        let held = match before {
            Some(Value::Guid(g)) => *g != [0; 16],
            _ => false,
        };
        let mut r = rec.borrow_mut();
        let pinned = (r.temporary, keep_id) == (false, false);
        let assumed = match (self.through_recordref, run, r.temporary, keep_id) {
            (false, false, true, false) => shared,
            (false, false, true, true) => shared && held,
            (false, false, false, true) => held,
            _ => false,
        };
        if pinned || assumed {
            // Marked only where the null replaces an id: a variable that held the null Guid holds what main gives.
            if !matches!(r.fields[i], Value::Guid(g) if g == [0; 16]) {
                r.failed_insert_id = assumed;
            }
            r.fields[i] = Value::Guid([0; 16]);
        }
    }

    /// A read of field `pos` of `r`: the SystemId a failed Insert nulled on an assumption
    /// (`null_system_id_after_failed_insert`) marks it while it still holds that null id. Read by a Record field (`interp.rs`),
    /// by `FieldRef.Value` (`refs.rs`) and by a write of the variable to its table (`failed_insert_id_written`).
    pub(crate) fn failed_insert_id_read(&self, r: &al_builtins::value::RecordState, pos: usize) {
        if !r.failed_insert_id || !matches!(r.fields.get(pos), Some(Value::Guid(g)) if *g == [0; 16]) {
            return;
        }
        let t = self.engine.tables.get(r.table as usize).and_then(|t| t.as_deref());
        if t.and_then(|t| t.fields.get(pos)).map(|f| f.id) == Some(2_000_000_000) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::FailedInsertSystemIdTempAndWithId);
        }
    }

    /// An Insert, Modify or Rename takes the variable's SystemId into the table: a read of the id a failed Insert nulled
    /// (`failed_insert_id_read`).
    fn failed_insert_id_written(&self, method: RecordOp, t: &TableDef, rec: &Rec) {
        if matches!(method, RecordOp::Insert | RecordOp::Modify | RecordOp::Rename)
            && let Some(i) = t.fields.iter().position(|f| f.id == 2_000_000_000)
        {
            self.failed_insert_id_read(&rec.borrow(), i);
        }
    }

    /// The fields `Init` gives `rec`: the initial values, except that Init of a temporary record keeps the SQLTimestamp fields
    /// and SystemRowVersion (corpus:"LT QR Temp Timestamp"/QR_Temp_ModifyAllStamp, `shared copy insert`).
    fn init_fields(&mut self, t: &TableDef, rec: &Rec) -> al_builtins::record_fields::Fields {
        let mut fresh = self.initial_fields(t.object as usize);
        if self.temp_never_stamps(rec) {
            let r = rec.borrow();
            let facts = &self.engine.table_facts[t.object as usize].sql_timestamp;
            for (i, f) in t.fields.iter().enumerate() {
                if f.id == 2_000_000_005 || facts.contains(&i) {
                    fresh[i] = r.fields[i].clone();
                }
            }
        }
        fresh
    }

    /// `Clear` of a record variable.
    fn clear_record(&mut self, t: &TableDef, rec: &Rec) -> Result<Value, Signal> {
        // Clear resets the buffer, the filters and the keys but does not empty the table of a
        // temporary record: its rows stay and it stays temporary
        // (corpus:"Probe Type Forms"/Clear_TemporaryRecordWithRows_ThenCount, BC 27.5).
        let fresh = self.initial_fields(t.object as usize);
        let old_row_id = Some(crate::partial::row_id(t, &rec.borrow().fields));
        // Clear sets the table's globals back to their initial values (ADR-021 decision 4;
        // corpus probe TableGlobals_Clear_WhatHappensToTheGlobals).
        self.reset_record_instances(rec, ResetBy::Variable, &mut Vec::new())?;
        let mut r = rec.borrow_mut();
        r.fields = fresh;
        r.row_id = None;
        r.assigned = false;
        r.fields_from_other = false;
        r.copied_in = false;
        r.inserted = false;
        r.filters.clear();
        r.filter_group = 0;
        r.marks.clear();
        r.marked_only = false;
        r.key = 0;
        r.adhoc = None;
        r.ascending = true;
        r.field_descending = 0;
        r.position = None;
        // Clear sets ReadIsolation back to Default (corpus:"LT CV Read Isolation Tests"/GetterAfterRecordOperations).
        r.read_isolation = Default::default();
        // Clear sets SecurityFiltering back to the value the variable was declared with, also after a SecurityFiltering(x) call.
        r.security_filtering_clear();
        // A Clear leaves the record's record of what it fetched: the fields in hand stay loaded for a later
        // partial fetch (corpus:"PA Misc Contracts"/PartialRecords_AreFieldsLoaded: a full Get,
        // Clear, SetLoadFields(Cd) and Get still reports Txt loaded).
        let (mut buffer, partial) = (r.load.buffer.take(), r.load.partial);
        // The SystemId is the null Guid main gives too, and the row-cache answer was the fetch's, not the cleared buffer's.
        r.failed_insert_id = false;
        if let Some(b) = buffer.as_mut() {
            b.row_cache = Default::default();
            if b.row.is_none() {
                b.row = old_row_id.clone();
            }
            b.cleared = true;
        }
        r.load = Default::default();
        r.load.buffer = buffer;
        r.load.partial = partial;
        Ok(Value::Null)
    }

    /// The Modify that stores a Media field's new media removes the Tenant Media row of the one it held
    /// (corpus:"LT AR Record Probes"/Media_ImportStream_OnFilledField). Only a media replaced by another is pinned; a cleared field and a temporary
    /// record keep it.
    fn release_replaced_media(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        old: &[Value],
        row: &[Value],
    ) -> Result<(), Signal> {
        for (i, f) in t.fields.iter().enumerate() {
            if !matches!(f.ty, RtType::Library(al_builtins::library_kind::LibraryKind::Media)) {
                continue;
            }
            if let (Value::Guid(was), Value::Guid(now)) = (&old[i], &row[i])
                && was != now
                && *was != [0; 16]
                && *now != [0; 16]
            {
                self.release_media(cx, t, i, *was)?;
            }
        }
        Ok(())
    }
}

/// Whether `which` is a direction of Find: `-` or `+` alone, or one to three of `=`, `<` and `>` with none repeated.
fn valid_find_direction(which: &str) -> bool {
    match which {
        "-" | "+" => true,
        w => {
            !w.is_empty()
                && w.chars().all(|c| matches!(c, '=' | '<' | '>'))
                && w.char_indices().all(|(i, c)| !w[i + 1..].contains(c))
        }
    }
}

impl Session {
    /// After an Insert stored the row of `rec`: the open transaction notes the table (and company) it inserted into, and
    /// the record takes its row version as its own Insert's (`set_own_insert_origin`).
    fn note_inserted_row(&mut self, t: &TableDef, rec: &Rec) {
        if !rec.borrow().temporary {
            let company = rec.borrow().company.clone();
            if !self
                .tx
                .open
                .tables_inserted
                .iter()
                .any(|(o, c)| *o == t.object && *c == company)
            {
                self.tx.open.tables_inserted.push((t.object, company));
            }
        }
        let version = t
            .fields
            .iter()
            .position(|f| f.id == 2_000_000_005)
            .map(|i| rec.borrow().fields[i].clone());
        if let Some(Value::BigInteger(v)) = version {
            self.set_own_insert_origin(t, rec, v);
        }
    }

    /// The marks `record_op_inner` checks before a method runs, and the page view mark a method ends
    /// (`consistent_marks/page_view.rs`): the view of a by-value copy (`records/by_value_view.rs`
    /// `by_value_view_marks`); and Copy, CopyFilters, TransferFields and the like from a record `copy_refused_mark` names, which
    /// would carry its unpinned view or buffer over.
    fn view_and_source_marks(&self, method: RecordOp, rec: &Rec, args: &[Value]) -> Result<(), Signal> {
        self.by_value_view_marks(method, rec, args)?;
        let ended = {
            let r = rec.borrow();
            r.page_view.0.is_some() && crate::consistent_marks::page_view_ended(method, r.filter_group)
        };
        if ended {
            rec.borrow_mut().page_view = Default::default();
        }
        if let Some(Value::Record(src)) = args.first() {
            if let Some(why) = copy_refused_mark(src).filter(|why| !self.shared_views.copy_served(why, method)) {
                return unsupported(format!("Record.{}() from a record: {why}", method.name()));
            }
        }
        Ok(())
    }
}

impl Session {
    /// After a Modify: a variable whose SystemId is null (a guarded Insert failed on the existing key) holds the stored row's
    /// SystemId; the row keeps its own (corpus:"LT UF Failed Insert SystemId"/FailedInsert_ThenModify_SystemIdOfVariable, corpus:"LT UF Failed Insert SystemId"/IfNotInsert_ThenModify_Idiom `entry sysid = stored` Yes, corpus:"LT UF Failed Insert SystemId"/IfNotInsert_ThenModify_Idiom
    /// the `if not Insert then Modify` idiom; al-runner issue 6153; was assumption `failed-insert-null-system-id`). Another id
    /// in the buffer stays as it was (corpus:"Test Record SystemId"/Record_SystemId_FieldCaption_IsSystemID, corpus:"Test Record SystemId"/Record_Modify_KeepsOriginalSystemId, corpus:"Test Record SystemId"/Record_Modify_AfterGet_KeepsOriginalSystemId pins only the stored row). `stored` is the row
    /// before the Modify.
    pub(super) fn take_stored_system_id(rec: &Rec, t: &TableDef, stored: Option<&[Value]>) {
        let temporary = rec.borrow().temporary;
        let id_slot = t.fields.iter().position(|f| f.id == 2_000_000_000);
        let null_id = id_slot.is_some_and(|i| matches!(rec.borrow().fields[i], Value::Guid(g) if g == [0; 16]));
        if let (Some(old), false, true, Some(i)) = (stored, temporary, null_id, id_slot) {
            rec.borrow_mut().fields[i] = old[i].clone();
        }
    }
}

/// The SystemId `rec` holds before an Insert (none on a table without one), and whether it shares its temporary table as
/// the target of one `Copy(x, true)` with nothing else holding it (`TempId::held_by_one_copy_pair`): read before the
/// Insert clones the record state for xRec, which the share count would include. A RecordRef, a page or another copy
/// that holds the table keeps main's answer: corpus PR 1313 measures only the Copy pair.
fn before_insert(t: &TableDef, rec: &Rec) -> (Option<Value>, bool) {
    let r = rec.borrow();
    let id = t
        .fields
        .iter()
        .position(|f| f.id == 2_000_000_000)
        .map(|i| r.fields[i].clone());
    (id, r.temp_id.as_ref().is_some_and(|t| t.held_by_one_copy_pair(rec)))
}

/// A range of a `SetFilter` (`arg_count` arguments with the field and the text) with two equal ends keeps that it was one: a
/// page over an empty view does not stamp a text one, where it stamps `SetRange(F, X, X)` (corpus PR 1873
/// EmptyLookupValidate.al:1789 RunModal0_Empty_PkSetFilterEqualRange, :1770 _PkSetRangeEqualEnds), and an Option field shows
/// one with placeholders as `X..X` (`views.rs`).
fn equal_range_ends(
    arg_count: usize,
    expr: &al_builtins::filter::FilterExpr,
) -> Option<al_builtins::filter::EqualEnds> {
    use al_builtins::filter::{EqualEnds, FilterExpr};
    let equal = matches!(expr, FilterExpr::Range(Some(a), Some(b))
        if al_builtins::ops::compare(a, b).is_ok_and(|o| o.is_eq()));
    equal.then_some(match arg_count {
        2 => EqualEnds::Text,
        _ => EqualEnds::Placeholders,
    })
}
