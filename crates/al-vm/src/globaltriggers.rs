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
//! Entry points: `global_setup`, `global_enabled`, `global_answered_off`, `global_trigger`, `end_install_session_setups`,
//! `write_raises_no_global_event`.

use crate::Session;
use crate::dispatch::EventCall;
use crate::records::Rec;
use crate::records::delete_all_order::RowPlace;
use al_builtins::describe::Describe;
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::Value;
use al_data::TableDef;

/// What the subscribers of `Global Triggers` answered for one table.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub(crate) struct GlobalSetup {
    /// The subscribers were asked and returned. `false` while they are being asked, and for a table noted as asked without
    /// an ask (`setup_ask_cells.rs`).
    pub answered: bool,
    /// `GetGlobalTableTriggerMask` has the Rename bit.
    pub global_rename: bool,
    /// `GetGlobalTableTriggerMask` answered 4 and OnDatabaseDelete is the one database event on, for a normal table of an
    /// app. Only the writes delete_mask.rs names run on such a table.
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

/// The answers and the failed asks the session holds, per table (`EventState::global_setups`, `EventState::failed_asks`).
pub(crate) type Asked = (
    std::collections::HashMap<usize, GlobalSetup>,
    std::collections::HashMap<usize, (crate::MarkedUses, crate::setup_ask_cells::AskFrame)>,
);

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

impl crate::Engine {
    /// Whether the table object at `object` is one an app declares, of the normal TableType.
    pub(crate) fn is_normal_table_of_an_app(&self, object: usize) -> bool {
        let of_an_app = self.program.objects[object].id.is_some_and(|id| id < 2_000_000_000);
        let table_type = &self.object_facts[object].table_type;
        of_an_app && matches!(table_type, None | Some(al_ir::TableType::Normal))
    }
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

    /// The trigger setups the session asked for so far ([`Session::put_back_trigger_setups`]).
    pub(crate) fn trigger_setups_asked(&self) -> Asked {
        (self.events.global_setups.clone(), self.events.failed_asks.clone())
    }

    /// The asks made since [`Session::trigger_setups_asked`] gave `asked` are undone: the next write of such a table asks again.
    pub(crate) fn put_back_trigger_setups(&mut self, asked: Asked) {
        (self.events.global_setups, self.events.failed_asks) = asked;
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
        let ((asked, mut uses), held) = self.held_reads_in(|s| s.marked_uses_in(|s| s.ask_global_setup(t)));
        match asked {
            Ok(setup) => {
                self.carry_ask_marks(&held);
                // The instances of a started session end with it, and `held` has their marks: a later take reads none of them.
                if self.background_session {
                    uses.read.clear();
                }
                let setup = GlobalSetup {
                    answered: true,
                    uses,
                    held,
                    ..setup
                };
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
            let mask = self.raise_mask_ask(id)?;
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
            if setup.delete_mask {
                self.delete_mask_answered(t, &setup)?;
            }
        }
        if !no_company && self.engine.events.is_subscribed(key, SETUP_ASK) {
            [setup.insert, setup.modify, setup.delete, setup.rename] = match self.raise_setup_ask(id) {
                // The subscribers of corpus:"DRO Probe" raise no error: what the write does with one is not measured.
                Err(Signal::Error(_)) if setup.delete_mask => return Err(Self::unmeasured_delete_mask(t)),
                other => other?,
            };
        }
        let delete_only = [setup.insert, setup.modify, setup.delete, setup.rename] == [false, false, true, false];
        if setup.delete_mask && !delete_only {
            return Err(Self::unmeasured_delete_mask(t));
        }
        Ok(setup)
    }

    /// The table trigger mask the subscribers of `GetGlobalTableTriggerMask` answer for table id `id`.
    fn raise_mask_ask(&mut self, id: i32) -> Result<i32, Signal> {
        let mut args = [Value::Integer(id), Value::Integer(0)];
        let n = names(&["TableID", "TableTriggerMask"]);
        let call = EventCall {
            object: self.engine.events.global_key,
            event: "getglobaltabletriggermask",
            element: None,
            isolated: false,
            names: &n,
            sender: None,
        };
        self.raise_global(&call, &mut args)?;
        match &args[1] {
            Value::Integer(m) => Ok(*m),
            other => unsupported(format!("Global Triggers: mask {}", other.describe())),
        }
    }

    /// The database events (insert, modify, delete, rename) the subscribers of [`SETUP_ASK`] turn on for table id `id`.
    fn raise_setup_ask(&mut self, id: i32) -> Result<[bool; 4], Signal> {
        let off = || Value::Boolean(false);
        let mut args = [Value::Integer(id), off(), off(), off(), off()];
        let n = names(&[
            "TableId",
            "OnDatabaseInsert",
            "OnDatabaseModify",
            "OnDatabaseDelete",
            "OnDatabaseRename",
        ]);
        let call = EventCall {
            object: self.engine.events.global_key,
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
        Ok([1, 2, 3, 4].map(|i| matches!(args[i], Value::Boolean(true))))
    }

    /// A record method that writes ran on `rec`, whatever became of it: a write to the database in an ask of BC's login ends
    /// that login ([`Session::ask_setup_of`]).
    pub(crate) fn note_login_ask_write(&mut self, rec: &Rec) {
        if let Some(wrote) = &mut self.events.login_ask_wrote {
            *wrote |= !rec.borrow().temporary;
        }
    }

    /// What no subscriber may change in an ask of BC's login: the rows, the open transaction and the GlobalLanguage.
    fn login_ask_state(&self) -> (u64, u64, i32) {
        (self.store.change_counter(), self.tx.ended, self.global_language())
    }

    /// The ask of BC's login for table id `id` that comes before the OnCompanyOpen subscribers. BC sets the work date after
    /// it, so a WorkDate its subscribers set is lost (assumption `partner-login-through-microsoft`).
    pub fn ask_setup_before_company_open(&mut self, id: i32) -> Result<(), Signal> {
        let work_date = self.work_date;
        let asked = self.ask_setup_of(id);
        self.work_date = work_date;
        asked
    }

    /// Asks the subscribers for the setup of table id `id`, as BC's login does: a later write to it does not ask again. A
    /// table the program does not hold is asked about too (al-testrun `second_login.rs`). What BC does after a subscriber
    /// wrote to the database, ended the transaction or set the language there is not measured: refused, so the second run
    /// does not open.
    pub fn ask_setup_of(&mut self, id: i32) -> Result<(), Signal> {
        let before = self.login_ask_state();
        self.events.login_ask_wrote = Some(false);
        let asked = self.ask_setup_of_table(id);
        let wrote = self.events.login_ask_wrote.take() == Some(true);
        asked?;
        if wrote || self.login_ask_state() != before {
            return unsupported("Global Triggers: a write, a Commit or a GlobalLanguage in a setup ask of the login");
        }
        Ok(())
    }

    fn ask_setup_of_table(&mut self, id: i32) -> Result<(), Signal> {
        if let Some(t) = u32::try_from(id).ok().and_then(|id| self.table_def(id)) {
            return self.global_setup_asked(&t);
        }
        let subscribed = |s: &Self, event| s.engine.events.is_subscribed(s.engine.events.global_key, event);
        if subscribed(self, "getglobaltabletriggermask") {
            self.raise_mask_ask(id)?;
        }
        if subscribed(self, SETUP_ASK) {
            self.raise_setup_ask(id)?;
        }
        Ok(())
    }

    /// Whether `t` is a table an app declares, of the normal TableType: the tables whose row code corpus:"DRO Probe" measures.
    pub(crate) fn normal_table_of_an_app(&self, t: &TableDef) -> bool {
        self.engine.is_normal_table_of_an_app(t.object as usize)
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

    /// Whether the setup was asked for table `t` and does not leave `op` off (its opposite, with the setup not asked yet
    /// on neither side, is [`Self::global_known_off`]).
    pub(crate) fn global_asked_on(&self, t: &TableDef, op: GlobalOp) -> bool {
        self.events.global_setups.contains_key(&(t.object as usize)) && !self.global_known_off(t, op)
    }

    /// Whether the setup was asked for table `t` and turned `op` on.
    pub(crate) fn global_known_on(&self, t: &TableDef, op: GlobalOp) -> bool {
        (self.events.global_setups.get(&(t.object as usize))).is_some_and(|s| s.raises(op))
    }

    /// Whether the subscribers of `Global Triggers` answered for table `t` earlier in this session and left every event
    /// off. It never asks. The answer is taken as [`Session::global_setup`] takes it, with what the ask read.
    pub(crate) fn global_answered_off(&mut self, t: &TableDef) -> Result<bool, Signal> {
        let off = (self.events.global_setups.get(&(t.object as usize)))
            .is_some_and(|s| s.answered && !s.answer().contains(&true));
        if off {
            self.global_setup(t)?;
        }
        Ok(off)
    }

    /// Whether database events are on for `op` on table `t`.
    pub(crate) fn global_enabled(&mut self, t: &TableDef, op: GlobalOp) -> Result<bool, Signal> {
        if !self.engine.events.has_global_triggers {
            return Ok(false);
        }
        let s = self.global_setup(t)?;
        if s.delete_mask && !self.in_measured_delete_mask_write(t) {
            return Err(Self::unmeasured_delete_mask(t));
        }
        Ok(s.raises(op))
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
                GlobalOp::Delete => {
                    self.in_row_place(RowPlace::DatabaseDelete, |s| s.raise_global(&call, &mut args))?
                }
                _ => self.raise_global(&call, &mut args)?,
            }
        }
        Ok(())
    }
}
