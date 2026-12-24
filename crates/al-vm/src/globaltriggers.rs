//! The events of the platform codeunit `Global Triggers` (2000000002, in the platform
//! `System.app`). Its procedures are body-less business events; BC's server raises them around
//! record writes, so this runtime does too.
//!
//! What the corpus pins (corpus:"Test Trigger Dispatch Order", with the fixture
//! `corpus:"ALT Global Trigger Sub"`):
//!
//! - The database events come between the table's own trigger (with its extension's) and the After
//!   event: `OnInsert, TableExtOnInsert, OnDatabaseInsert, TableExtOnAfterInsert, After event`
//!   (corpus:"ALT Global Trigger Sub"/OnGlobalRename, corpus:"ALT Global Trigger Sub"/EnableDatabaseTableTriggers, corpus:"ALT Global Trigger Sub"/OnDatabaseInsert, corpus:"ALT Global Trigger Sub"/OnDatabaseModify, corpus:"ALT Global Trigger Sub"/OnDatabaseDelete, corpus:"ALT Global Trigger Sub"/OnDatabaseRename, corpus:"ALT Global Trigger Sub"/LogInsert). The same for Modify and Delete.
//! - Rename raises `OnGlobalRename` and then `OnDatabaseRename`, between the extension's `OnRename`
//!   and its `OnAfterRename` (corpus:"ALT Global Trigger Sub"/LogInsert, corpus:"ALT Global Trigger Sub"/LogModify).
//! - A database event is raised only when `GetDatabaseTableTriggerSetup` enabled it for the table
//!   ("when database triggers are enabled", :125-165).
//! - `OnGlobalInsert`, `OnGlobalModify` and `OnGlobalDelete` are not published in BC 27.5 and 28.1,
//!   even when `GetGlobalTableTriggerMask` answers 15; `OnGlobalRename` is (:125-165).
//! - With the mask 4 alone and OnDatabaseDelete the one database event on, neither `DeleteAll` nor `Delete` raises
//!   `OnGlobalDelete` (corpus:"DRO Probe"/AllRowCode_PrimaryKey_Order, corpus:"DRO Probe"/AllRowCode_SingleDelete_Control).
//!   Only the writes that probe makes run there ([`GlobalSetup::delete_mask`]).
//!
//! What it does not pin, and so is an assumption (docs/probes-needed.md): that a mask bit of 8
//! is the one for Rename (the corpus answers 15, every bit; the bits 16 to 128 alone raise nothing); that the setup is asked once per table
//! and session (AL Runner reads that in BC's `GetTriggersOnTable`); that `Insert(false)` and the
//! other `RunTrigger = false` writes raise the database events too.
//!
//! Entry points: `global_setup`, `global_enabled`, `global_trigger`, `end_install_session_setups`,
//! `write_raises_no_global_event`.

use crate::Session;
use crate::dispatch::EventCall;
use crate::records::Rec;
use al_builtins::describe::Describe;
use al_builtins::native::{Signal, unsupported};
use al_builtins::record_op::RecordOp;
use al_builtins::value::Value;
use al_data::TableDef;

/// What the subscribers of `Global Triggers` answered for one table.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub(crate) struct GlobalSetup {
    /// `GetGlobalTableTriggerMask` has the Rename bit.
    pub global_rename: bool,
    /// `GetGlobalTableTriggerMask` answered 4 and OnDatabaseDelete is the one database event on, for a normal table of an
    /// app. The corpus writes such a table by DeleteAll, by `Record.Delete` and by `RecordRef.Insert(false)`, which raises
    /// no OnGlobalInsert under any measured mask (:125-165 above), all in the session's company (corpus:"DRO Probe"/Seed,
    /// corpus:"DRO Probe"/AllRowCode_SingleDelete_Control); every other write refuses
    /// (`Session::refuse_under_delete_mask`).
    pub delete_mask: bool,
    pub insert: bool,
    pub modify: bool,
    pub delete: bool,
    pub rename: bool,
    /// The codeunits whose marked single instance (`single_unmeasured.rs`) had a global read or written while the
    /// subscribers were asked, in either raise or in code they ran (`Session::marked_uses_in`).
    pub uses: crate::MarkedUses,
    /// What else of the held login the ask read: a code that takes the answer again reads it again
    /// ([`Session::reads_again`]).
    pub held: crate::held_login::AskReads,
}

impl GlobalSetup {
    /// What the subscribers answered: the trigger bits, without what the ask read (`uses`, `held`).
    pub(crate) fn answer(&self) -> [bool; 6] {
        [
            self.global_rename,
            self.delete_mask,
            self.insert,
            self.modify,
            self.delete,
            self.rename,
        ]
    }

    /// Whether a write `op` of the table raises an event.
    fn raises(&self, op: GlobalOp) -> bool {
        match op {
            GlobalOp::Insert => self.insert,
            GlobalOp::Modify => self.modify,
            GlobalOp::Delete => self.delete,
            GlobalOp::Rename => self.rename || self.global_rename,
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum GlobalOp {
    Insert,
    Modify,
    Delete,
    Rename,
}

/// The Rename bit of the table trigger mask. Of the masks with it the corpus answers only all four bits (15).
const MASK_RENAME: i32 = 8;
/// The one mask of a single low bit the corpus answers ([`GlobalSetup::delete_mask`]).
const MASK_DELETE: i32 = 4;
const MASK_ALL: i32 = 15;
/// The trigger setup ask of "Global Triggers", by its lowercase event name.
pub(crate) const SETUP_ASK: &str = "getdatabasetabletriggersetup";

fn names(list: &[&str]) -> Vec<String> {
    list.iter().map(|n| n.to_string()).collect()
}

impl Session {
    /// Raises a `Global Triggers` event. While the SQL counters log record methods, its AL code is not logged: it is part
    /// of the record method that raised it (sqlcount.rs, `SqlCounters::mute_begin`). Its start and end are boundaries of
    /// the raise watch, when one runs (raise_watch.rs).
    fn raise_global(&mut self, call: &EventCall, args: &mut [Value]) -> Result<(), Signal> {
        self.raise_watch_boundary(Some(call.event));
        let m = self.sql.mute_begin(
            self.calls_made,
            call.event == SETUP_ASK,
            self.test_permissions_disabled(),
        );
        let r = self.raise(call, args);
        self.sql.mute_end(m, self.calls_made);
        self.raise_watch_boundary(None);
        r
    }

    /// The install sessions ended and the test session follows: what the subscribers answered there is gone, and the test
    /// session's first write of a table asks again (corpus:"LT Y69 Install Trigger Setup"/Y69_InstallTriggerSetup_SubscribersInATestSession, corpus:"LT Y69 Install Trigger Setup"/Y69_InstallTriggerSetup_SubscribersInATestSession#'d_setup_61180' `d_setup_61180`: asked once per
    /// table in the test session for a table the install code wrote).
    pub fn end_install_session_setups(&mut self) {
        self.events.global_setups.clear();
        self.events.failed_asks.clear();
    }

    /// The setup of table `t`, asking the subscribers the first time (BC caches it per session), with the codeunits whose
    /// marked state the ask read or wrote.
    pub(crate) fn global_setup(&mut self, t: &TableDef) -> Result<GlobalSetup, Signal> {
        let table = t.object as usize;
        if let Some(s) = self.events.global_setups.get(&table).cloned() {
            self.reads_again(&s.uses, &s.held);
            return Ok(s);
        }
        // A subscriber that writes the table it is asked about sees the table as not enabled.
        self.events.global_setups.insert(table, GlobalSetup::default());
        let ((asked, uses), held) = self.held_reads_in(|s| s.marked_uses_in(|s| s.ask_global_setup(t)));
        match asked {
            Ok(setup) => {
                self.carry_ask_marks(&held);
                let setup = GlobalSetup { uses, held, ..setup };
                self.events.global_setups.insert(table, setup.clone());
                Ok(setup)
            }
            Err(e) => {
                self.events.global_setups.remove(&table);
                Err(e)
            }
        }
    }

    /// What the ask read of the held login is the answer's: a take of it carries it ([`Session::reads_again`]). The runner's
    /// own steps (a test codeunit's OnRun asks first) use the answer to run triggers no test reads (LgnDisabledLoginWrites.al,
    /// the OnRun of TestArithmeticContracts.al: ALTFixtureCleanup deletes); where the asker is a test's own code, it takes the
    /// answer and carries them.
    pub(crate) fn carry_ask_marks(&self, held: &crate::held_login::AskReads) {
        if self.runner_steps == 0 {
            al_builtins::assumptions::add_hit_bits(held.marks());
        }
    }

    /// Asks the subscribers of `Global Triggers` for the setup of table `t` ([`Session::global_setup`]).
    fn ask_global_setup(&mut self, t: &TableDef) -> Result<GlobalSetup, Signal> {
        let table = t.object as usize;
        let key = self.engine.events.global_key;
        let id = crate::object_ids::declared_id(self.engine.program.objects[table].id)? as i32;
        let mut setup = GlobalSetup::default();
        // With no company open (the per-database part of an install) BC asks for neither the trigger mask nor the database
        // trigger setup, and raises no database event (corpus:"LT Y79 Install Unrelated"/Y79_PerDatabase_NoTriggerSubscriberAsked
        // Y79_PerDatabase_NoTriggerSubscriberAsked; corpus:"LT UG Install Tests"/TriggerSetup_AskedPerCompanyInInstall_NeverInPerDatabasePart).
        let no_company = self.cx.company.is_empty();
        if !no_company && self.engine.events.is_subscribed(key, "getglobaltabletriggermask") {
            let mut args = [Value::Integer(id), Value::Integer(0)];
            let n = names(&["TableID", "TableTriggerMask"]);
            let call = EventCall {
                object: key,
                event: "getglobaltabletriggermask",
                element: None,
                isolated: false,
                names: &n,
                sender: None,
            };
            self.raise_global(&call, &mut args)?;
            let mask = match &args[1] {
                Value::Integer(m) => *m,
                other => return unsupported(format!("Global Triggers: mask {}", other.describe())),
            };
            // The bits 16, 32, 64 and 128 raise nothing (corpus:"LT Y79 Install Unrelated"/Clean,
            // corpus:"LT Y79 Install Unrelated"/Verdicts: tables whose subscriber adds one of them); of the low four only 0, 15 and, for deletes, 4
            // are pinned.
            let low = mask & MASK_ALL;
            let high = mask & !MASK_ALL;
            setup.delete_mask = mask == MASK_DELETE;
            if !setup.delete_mask && ((low != 0 && low != MASK_ALL) || !matches!(high, 0 | 16 | 32 | 64 | 128)) {
                return unsupported(format!(
                    "Global Triggers: table trigger mask {mask} for {} (the bits 16 to 128 alone and the low four together, 0 or 15, are pinned; which of the low bits is Rename is not)",
                    t.name
                ));
            }
            setup.global_rename = low & MASK_RENAME != 0;
        }
        if !no_company && self.engine.events.is_subscribed(key, SETUP_ASK) {
            let mut args = [
                Value::Integer(id),
                Value::Boolean(false),
                Value::Boolean(false),
                Value::Boolean(false),
                Value::Boolean(false),
            ];
            let n = names(&[
                "TableId",
                "OnDatabaseInsert",
                "OnDatabaseModify",
                "OnDatabaseDelete",
                "OnDatabaseRename",
            ]);
            let call = EventCall {
                object: key,
                event: SETUP_ASK,
                element: None,
                isolated: false,
                names: &n,
                sender: None,
            };
            let outer = self.events.db_setup_ask.replace(self.frames.len());
            let raised = self.raise_global(&call, &mut args);
            self.events.db_setup_ask = outer;
            raised?;
            let on = |v: &Value| matches!(v, Value::Boolean(true));
            setup.insert = on(&args[1]);
            setup.modify = on(&args[2]);
            setup.delete = on(&args[3]);
            setup.rename = on(&args[4]);
        }
        let delete_only = [setup.insert, setup.modify, setup.delete, setup.rename] == [false, false, true, false];
        if setup.delete_mask && !(delete_only && self.normal_table_of_an_app(t)) {
            return Err(Self::unmeasured_delete_mask(t));
        }
        Ok(setup)
    }

    /// Whether `t` is a table an app declares, of the normal TableType: the tables whose row code corpus:"DRO Probe" measures.
    pub(crate) fn normal_table_of_an_app(&self, t: &TableDef) -> bool {
        let of_an_app = (self.engine.program.objects[t.object as usize].id).is_some_and(|id| id < 2_000_000_000);
        let table_type = &self.engine.object_facts[t.object as usize].table_type;
        of_an_app && matches!(table_type, None | Some(al_ir::TableType::Normal))
    }

    fn unmeasured_delete_mask(t: &TableDef) -> Signal {
        Signal::unsupported(format!(
            "Global Triggers: table trigger mask 4 for {} (pinned only for a normal table of an app with OnDatabaseDelete as the one database event on, for DeleteAll, Record.Delete and RecordRef.Insert(false) in the session's company)",
            t.name
        ))
    }

    /// Whether the corpus writes a table under the mask 4 like this ([`GlobalSetup::delete_mask`]): `method` on `rec`, for an
    /// Insert with `options` its RunTrigger and InsertWithSystemId. Every write there is on a record of the session's company
    /// that did not call ChangeCompany.
    fn delete_mask_write_measured(&self, method: RecordOp, rec: &Rec, options: [bool; 2]) -> bool {
        let own_company = {
            let r = rec.borrow();
            r.company.is_none() && !r.change_company_called
        };
        own_company
            && match method {
                RecordOp::DeleteAll => true,
                RecordOp::Delete => self.is_al_record_call(method, rec),
                RecordOp::Insert => {
                    self.through_recordref && options == [false; 2] && !self.is_al_record_call(method, rec)
                }
                _ => false,
            }
    }

    /// Refuses the write `method` of `rec` on `t` when the table answered the mask 4 and the corpus makes no such write
    /// ([`Self::delete_mask_write_measured`]). It asks nothing: it is called when the write begins, so that no trigger or
    /// subscriber of a refused write runs (an error of theirs would hide the refusal from an `asserterror`), and where the
    /// first write of the table has asked the setup, before the event is raised.
    pub(crate) fn refuse_under_delete_mask(
        &self,
        method: RecordOp,
        t: &TableDef,
        rec: &Rec,
        options: [bool; 2],
    ) -> Result<(), Signal> {
        let setup = self.events.global_setups.get(&(t.object as usize));
        if setup.is_some_and(|s| s.delete_mask)
            && !rec.borrow().temporary
            && !self.delete_mask_write_measured(method, rec, options)
        {
            return Err(Self::unmeasured_delete_mask(t));
        }
        Ok(())
    }

    /// [`Self::refuse_under_delete_mask`] when the record method `method` begins.
    pub(crate) fn refuse_write_under_delete_mask(
        &self,
        method: RecordOp,
        t: &TableDef,
        rec: &Rec,
        args: &[Value],
    ) -> Result<(), Signal> {
        if !method.writes() {
            return Ok(());
        }
        let on = |i: usize| {
            args.get(i)
                .is_some_and(|v| !matches!(al_builtins::ops::truthy(v), Ok(false)))
        };
        self.refuse_under_delete_mask(method, t, rec, [on(0), on(1)])
    }

    /// The database event of a Delete of the row `rec` by `method`: `Delete`, or `DeleteAll` for one of its rows.
    pub(crate) fn global_delete_trigger(&mut self, method: RecordOp, t: &TableDef, rec: &Rec) -> Result<(), Signal> {
        if !rec.borrow().temporary {
            self.global_setup_asked(t)?;
            self.refuse_under_delete_mask(method, t, rec, [false; 2])?;
        }
        self.global_trigger(t, GlobalOp::Delete, rec, None)
    }

    /// The first write to `t` asks the subscribers for its setup even when no event follows.
    pub(crate) fn global_setup_asked(&mut self, t: &TableDef) -> Result<(), Signal> {
        if self.engine.events.has_global_triggers {
            self.global_setup(t)?;
        }
        Ok(())
    }

    /// Whether the global trigger of `op` is known to be off for table `t`, without asking the setup: no app subscribes to the
    /// global triggers, or the setup was asked already (a write before this one) and leaves `op` off.
    pub(crate) fn global_known_off(&self, t: &TableDef, op: GlobalOp) -> bool {
        if !self.engine.events.has_global_triggers {
            return true;
        }
        self.events
            .global_setups
            .get(&(t.object as usize))
            .is_some_and(|s| !s.delete_mask && !s.raises(op))
    }

    /// Whether database events are on for `op` on table `t`.
    pub(crate) fn global_enabled(&mut self, t: &TableDef, op: GlobalOp) -> Result<bool, Signal> {
        if !self.engine.events.has_global_triggers {
            return Ok(false);
        }
        let s = self.global_setup(t)?;
        let unmeasured = match op {
            GlobalOp::Modify | GlobalOp::Rename => true,
            GlobalOp::Insert => !self.through_recordref,
            GlobalOp::Delete => false,
        };
        if s.delete_mask && unmeasured {
            return Err(Self::unmeasured_delete_mask(t));
        }
        Ok(s.raises(op))
    }

    /// [`Self::global_enabled`] for a write that the permissions deny: no corpus test denies a write of a table under the
    /// mask 4.
    pub(crate) fn global_enabled_for_denied(&mut self, t: &TableDef, op: GlobalOp) -> Result<bool, Signal> {
        let on = self.global_enabled(t, op)?;
        let setup = self.events.global_setups.get(&(t.object as usize));
        if setup.is_some_and(|s| s.delete_mask) {
            return Err(Self::unmeasured_delete_mask(t));
        }
        Ok(on)
    }

    /// Whether a write of table object `object` raises no `Global Triggers` event in this session: no app subscribes, or
    /// the setup ([`Session::global_setup`], asked the first time) has every database event and the Rename bit off, and
    /// the ask read and wrote no global of a marked single instance and wrote none of an object that is not
    /// SingleInstance ([`GlobalSetup::uses`]). `false` for an object
    /// without a schema and for a failed ask. Only for a scratch session that is dropped after the ask: the runner's
    /// count of what a codeunit that was not run as a whole can leave (al-testrun `not_run_link.rs`).
    pub fn write_raises_no_global_event(&mut self, object: u32) -> bool {
        if !self.engine.events.has_global_triggers {
            return true;
        }
        let Some(t) = self.engine.tables.get(object as usize).and_then(Option::clone) else {
            return false;
        };
        // The answer is the pinned one: a database event is raised when the setup enabled it
        // (corpus:"Test Trigger Dispatch Order"/TriggerOrder_GlobalTriggerDispatch_MatchesObservedRuntime, corpus:"Test Trigger Dispatch Order"/Initialize) and not when it did not (corpus:"W4 GT Tests"/SetupSubscriberWritesTheAskedTable: the
        // nested Insert(true) while the table is not enabled logs no dI). A global the ask writes of an unmarked
        // SingleInstance codeunit is accepted: Base App's SingleInstance caches ("Change Log Management", "Server
        // Setting Impl.") fill there in a session that is dropped, and the first real write fills them from the same
        // tables, so no value of them reaches an output. A global of any other instance (`MarkedUses::wrote_not_single`)
        // is not.
        self.global_setup(&t).is_ok_and(|s| {
            s.answer() == [false; 6] && s.uses.read.is_empty() && s.uses.wrote.is_empty() && !s.uses.wrote_not_single
        })
    }

    /// Raises the `Global Triggers` events of `op` on the record `rec` (`xrec`: the old row of a
    /// rename or modify). Called after the table's own trigger and before the write.
    pub(crate) fn global_trigger(
        &mut self,
        t: &TableDef,
        op: GlobalOp,
        rec: &Rec,
        xrec: Option<&Rec>,
    ) -> Result<(), Signal> {
        self.global_trigger_of(t, op, rec, xrec, false)
    }

    /// [`Session::global_trigger`]; `plain_insert`: the write is a Record statement `Insert()` of AL code with RunTrigger
    /// false (the form setup_ask_cells.rs measured, which also reads that it does not run through a RecordRef).
    pub(crate) fn global_trigger_of(
        &mut self,
        t: &TableDef,
        op: GlobalOp,
        rec: &Rec,
        xrec: Option<&Rec>,
        plain_insert: bool,
    ) -> Result<(), Signal> {
        if !self.engine.events.has_global_triggers {
            return Ok(());
        }
        // A temporary record asks for no setup and raises nothing
        // (corpus:"Probe Environment Contracts"/GlobalTriggers_TemporaryRecord_RaisesNoDatabaseEventAndAsksNoSetup).
        if rec.borrow().temporary {
            return Ok(());
        }
        // The Insert's ask has two measured cells of its own (setup_ask_cells.rs).
        let setup = match op {
            GlobalOp::Insert => self.insert_setup(t, plain_insert)?,
            _ => self.global_setup(t)?,
        };
        if setup.delete_mask && matches!(op, GlobalOp::Modify | GlobalOp::Rename) {
            return Err(Self::unmeasured_delete_mask(t));
        }
        if !setup.raises(op) {
            return Ok(());
        }
        let key = self.engine.events.global_key;
        let handle = |r: &Rec| crate::refs::record_ref_value(r);
        // (event, parameter names, arguments), in the order BC raises them.
        let mut calls: Vec<(&str, Vec<String>, Vec<Value>)> = Vec::new();
        match op {
            GlobalOp::Insert => calls.push((
                "ondatabaseinsert",
                names(&["RecRef"]),
                vec![crate::refs::record_ref_shared(rec)],
            )),
            GlobalOp::Modify => calls.push((
                "ondatabasemodify",
                names(&["RecRef"]),
                vec![crate::refs::record_ref_shared(rec)],
            )),
            GlobalOp::Delete => calls.push(("ondatabasedelete", names(&["RecRef"]), vec![handle(rec)])),
            GlobalOp::Rename => {
                let Some(x) = xrec else {
                    return unsupported("Global Triggers: a rename without its old row");
                };
                if setup.global_rename {
                    calls.push((
                        "onglobalrename",
                        names(&["RecRef", "xRecRef"]),
                        vec![handle(rec), handle(x)],
                    ));
                }
                if setup.rename {
                    calls.push((
                        "ondatabaserename",
                        names(&["RecRef", "xRecRef"]),
                        vec![handle(rec), handle(x)],
                    ));
                }
            }
        }
        for (event, n, mut args) in calls {
            let call = EventCall {
                object: key,
                event,
                element: None,
                isolated: false,
                names: &n,
                sender: None,
            };
            // A table without a declared id is refused before its events are raised (`object_ids::declared_id`).
            crate::object_ids::declared_id(self.engine.program.objects[t.object as usize].id)?;
            match op {
                GlobalOp::Delete => self.in_row_database_delete(|s| s.raise_global(&call, &mut args))?,
                _ => self.raise_global(&call, &mut args)?,
            }
        }
        Ok(())
    }
}
