//! `TaskScheduler.CreateTask`, `TaskExists`, `CancelTask` and `SetTaskReady`. A test never sees a task run (it starts in a
//! session of its own after the creating transaction commits: corpus:"W6 TaskScheduler Probe"/CreateTask_TwoCalls_DifferentIds, corpus:"W6 TaskScheduler Probe"/CreateTask_DoesTheTaskRun_AfterAPause
//! CreateTask_DoesTheTaskRun_AfterAPause), so a task is only an id the session knows until the transaction ends.
//! Pinned by corpus:"W6 TaskScheduler Probe" and corpus:"LT PlT TaskScheduler":
//! - a created task exists, also when created not ready, with a failure codeunit, a company, a start time or a record id;
//! - CancelTask of it answers true and the task no longer exists; a second CancelTask answers false;
//! - TaskExists and CancelTask of an unknown or the null id answer false; SetTaskReady of an unknown id returns, of a
//!   created task leaves it existing;
//! - a rollback removes the tasks of the transaction (corpus:"LT PlT TaskScheduler"/CreateTask_RolledBackWithTransaction);
//! - an unknown codeunit or failure codeunit raises the missing-object error (PlTTaskScheduler.al:150-160, 172-182);
//!   codeunit 0 and an unknown company do not (PlTTaskScheduler.al:162-170, 184-193).
//!
//! After the creating transaction commits the task stays as created and never runs, also after a pause and in the next
//! test of the codeunit (metadata/session-system/Y43TaskAfterCommit.al:121-300, BC 27.5, 28.5, 29.0 and SaaS):
//! its row reads the same, TaskExists answers true, SetTaskReady answers true and makes it ready, CancelTask removes it.
//! Not Before is blank for a task created without one and the given value otherwise (:139-148, :302-317); after
//! SetTaskReady it is only pinned as not blank (:288), so it is refused when read.
//!
//! A task of the open transaction has its row in the Scheduled Task table: Get answers Yes, a filter on ID counts it, and
//! CancelTask removes it (corpus:"LT WD Scheduled Task Get", corpus branch al-runtime-rs-staging-1030c, al-runner issue
//! 6315). Its User ID, User Name, Company, Run Codeunit and Is Ready (No for a task created not ready) are pinned by
//! corpus:"LT CN Task User"/CreateTask_ScheduledTaskUser; Company with a company argument is an assumption (`task_company`); every other
//! column is refused when read (`platform::unknown`).
//!
//! `TaskScheduler.CreateTask`, `TaskExists`, `CancelTask`, `SetTaskReady`: the tasks of the running
//! transaction (a rollback takes creations and cancellations back; a committed task never runs). Entry
//! points: `Session::task_scheduler_op`, `Tasks`.

use crate::Session;
use al_builtins::builtin_id::ids;
use al_builtins::describe::Describe;
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::Value;

/// The tasks this session created and did not cancel. A rollback takes a creation and a cancellation back alike: a task whose
/// cancellation is rolled back exists again and can be cancelled again (cells K05 and K05c of BgSessionMatrix.al,
/// corpus-pr2471:"SES BgMx Tests": K05c starts by cancelling the task K05 left).
pub(crate) type TaskIds = std::collections::BTreeSet<[u8; 16]>;

#[derive(Default, Clone)]
pub(crate) struct Tasks {
    /// As the running transaction sees them.
    now: std::collections::BTreeSet<[u8; 16]>,
    /// As they were at the last Commit.
    committed: std::collections::BTreeSet<[u8; 16]>,
    /// The tasks whose cancellation a rollback took back (assumption `task-cancel-rolled-back`).
    restored: std::collections::BTreeSet<[u8; 16]>,
}

impl Tasks {
    /// Holds what a new session holds (`install_left.rs`). Every field is named: a new one does not compile here until
    /// it is decided.
    pub(crate) fn as_new(&self) -> bool {
        let Tasks {
            now,
            committed,
            restored,
        } = self;
        now.is_empty() && committed.is_empty() && restored.is_empty()
    }

    /// The tasks by value, for stopped Company Triggers (`stop_left.rs`): those [`Tasks::as_new`] names.
    pub(crate) fn stop_form(&self) -> String {
        let Tasks {
            now,
            committed,
            restored,
        } = self;
        crate::state_render::content(&(now, committed, restored))
    }

    /// How many tasks the running transaction sees.
    pub(crate) fn count(&self) -> usize {
        self.now.len()
    }

    pub(crate) fn commit(&mut self) {
        self.committed.clone_from(&self.now);
    }

    pub(crate) fn rollback(&mut self) {
        self.put_back(self.committed.clone());
    }

    /// The tasks as the running transaction sees them, for a save that [`Tasks::put_back`] returns to.
    pub(crate) fn save(&self) -> TaskIds {
        self.now.clone()
    }

    /// A rollback to the save `then`: the last Commit, or the one an isolated subscriber's error returns to.
    pub(crate) fn put_back(&mut self, then: TaskIds) {
        self.restored.extend(then.difference(&self.now));
        self.now = then;
    }
}

/// Table "Scheduled Task" (al-builtins platform.rs); the reach walk of al-testrun names it too.
pub const SCHEDULED_TASK: u32 = 2_000_000_175;

impl Session {
    /// A TaskScheduler builtin, or `None` for any other id.
    pub(crate) fn task_scheduler_op(&mut self, id: al_ir::BuiltinId, args: &[Value]) -> Option<Result<Value, Signal>> {
        let answer = match id {
            ids::TASKSCHEDULER_CREATETASK_1 | ids::TASKSCHEDULER_CREATETASK_2 => self.create_task(args),
            ids::TASKSCHEDULER_TASKEXISTS_1 => self
                .task_id(args, "TaskExists")
                .map(|t| Value::Boolean(self.task_exists(t))),
            ids::TASKSCHEDULER_CANCELTASK_1 => self.task_id(args, "CancelTask").and_then(|t| {
                let removed = self.task_exists(t);
                if removed {
                    self.started_open.unmeasured_changes += 1;
                    self.tasks.now.remove(&t);
                    self.remove_task_row(t)?;
                }
                Ok(Value::Boolean(removed))
            }),
            ids::TASKSCHEDULER_SETTASKREADY_1 => self.set_task_ready(args),
            _ => return None,
        };
        Some(answer)
    }

    /// The task id argument.
    fn task_id(&self, args: &[Value], what: &str) -> Result<[u8; 16], Signal> {
        let Some(Value::Guid(g)) = args.first() else {
            return unsupported(format!("TaskScheduler.{what} with id {}", args.first().describe()));
        };
        Ok(*g)
    }

    /// Whether the session created the task and it was not cancelled. Where the program has the Scheduled Task table its
    /// row decides, so a task whose row a rollback of the test runner took back is gone with it.
    fn task_exists(&self, t: [u8; 16]) -> bool {
        if !self.tasks.now.contains(&t) {
            return false;
        }
        if self.tasks.restored.contains(&t) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TaskCancelRolledBack);
        }
        let Some(def) = self.table_def(SCHEDULED_TASK) else {
            return true;
        };
        matches!(
            al_data::Store::get(&self.store, &self.cx, &def, &[Value::Guid(t)]),
            Ok(Some(_))
        )
    }

    /// SetTaskReady(Id): a task of the session answers true and becomes ready (corpus:"LT Y43 TS After Commit"/Y43_G414_TaskScheduler_AfterCommit); an unknown
    /// id returns (corpus:"W6 TaskScheduler Probe"/SetTaskReady_UnknownGuid, corpus:"LT PnC Hyperlink Task"/TaskScheduler_UnknownTask); its answer is not pinned, so with the result used it is
    /// refused. A NotBefore argument is not pinned.
    fn set_task_ready(&mut self, args: &[Value]) -> Result<Value, Signal> {
        let t = self.task_id(args, "SetTaskReady")?;
        if args.len() > 1 {
            return unsupported("TaskScheduler.SetTaskReady with a NotBefore argument");
        }
        if !self.task_exists(t) {
            if self.ret_used {
                return unsupported(
                    "TaskScheduler.SetTaskReady of a task id the session does not know, with its result used (not pinned)",
                );
            }
            return Ok(Value::Null);
        }
        self.started_open.unmeasured_changes += 1;
        if let Some(def) = self.table_def(SCHEDULED_TASK) {
            let cx = self.cx.clone();
            let found = al_data::Store::get(&self.store, &cx, &def, &[Value::Guid(t)])?;
            if let Some(mut row) = found {
                for (i, f) in def.fields.iter().enumerate() {
                    if f.name.eq_ignore_ascii_case("Is Ready") {
                        row[i] = Value::Boolean(true);
                    } else if f.name.eq_ignore_ascii_case("Not Before") {
                        row[i] = crate::platform::unknown(&def, f.id, "a task after SetTaskReady");
                    }
                }
                al_data::Store::modify(&mut self.store, &cx, &def, row)?;
            }
        }
        Ok(Value::Boolean(true))
    }

    /// The row of a task created in the open transaction (the module comment lists the pinned columns). The store's
    /// rollback takes it back with the transaction.
    fn write_task_row(&mut self, id: [u8; 16], args: &[Value]) -> Result<(), Signal> {
        let Some(t) = self.table_def(SCHEDULED_TASK) else {
            // Nothing in the program reads the table.
            return Ok(());
        };
        self.bg_task_row_write();
        let whose = "a task created by TaskScheduler.CreateTask";
        let mut row: al_data::Row = t
            .fields
            .iter()
            .map(|f| crate::platform::unknown(&t, f.id, whose))
            .collect();
        let mut set = |name: &str, v: Value| {
            if let Some(p) = t.fields.iter().position(|f| f.name.eq_ignore_ascii_case(name)) {
                // A text goes in as the field's own kind of text (Code or Text).
                row[p] = match (Value::default_for(&t.fields[p].ty), v) {
                    (Value::Code(_), Value::Text(x)) => Value::Code(x.as_str().to_uppercase().into()),
                    (_, v) => v,
                };
            }
        };
        set("ID", Value::Guid(id));
        set("User ID", Value::Guid(self.host.identity.user_security_id()));
        set("User Name", Value::Text(self.host.identity.user_id().into()));
        if let Some(cu) = args.first() {
            set("Run Codeunit", cu.clone());
        }
        // Is Ready: No for a task created not ready, Yes for one created ready or without the argument (corpus:"LT Y43 TS After Commit":
        // 139-148, 176-178). Company: `task_company`.
        if let None | Some(Value::Boolean(_)) = args.get(2) {
            set(
                "Is Ready",
                Value::Boolean(!matches!(args.get(2), Some(Value::Boolean(false)))),
            );
        }
        let company_len = t
            .fields
            .iter()
            .find(|f| f.name.eq_ignore_ascii_case("Company"))
            .and_then(|f| match f.ty {
                al_builtins::value::RtType::Text(n) | al_builtins::value::RtType::Code(n) => n,
                _ => None,
            });
        if let Some(company) = self.task_company(args.get(3), company_len) {
            set("Company", company);
        }
        // corpus:"LT Y43 TS After Commit"/Y43_G414_Get_AfterCommit_Ready (blank without one), corpus:"LT Y43 TS After Commit"/Y43_G414_NotBefore_Future_AfterCommit (the value given).
        match args.get(4) {
            None => set("Not Before", Value::DateTime(0)),
            Some(v @ Value::DateTime(_)) => set("Not Before", v.clone()),
            Some(_) => {}
        }
        let cx = self.cx.clone();
        al_data::Store::insert(&mut self.store, &cx, &t, row)?;
        self.bg_write_done();
        Ok(())
    }

    /// The Company of a task's row, or `None` while it is not known. Without a company argument: the current company
    /// (corpus:"LT CN Task User"/CreateTask_ScheduledTaskUser). With one: the argument as written, its letter case kept and whether such a
    /// company exists not checked; a blank argument stores the current company (corpus:"LT STC Company Arg":
    /// 77-123 STC_Company_OwnCompanyForms `upper`, `lower`, `blank`; :125-152 STC_Company_OtherAndUnknownCompany `another
    /// company`, `unknown company`). An argument longer than the field (`max`) is not measured.
    fn task_company(&self, arg: Option<&Value>, max: Option<u32>) -> Option<Value> {
        let current = &self.cx.company;
        let Some(arg) = arg else {
            return Some(Value::Text(current.clone().into()));
        };
        let given = al_builtins::native::text_of(arg)?;
        let value = match given.as_str() {
            "" => &current[..],
            g if max.is_some_and(|m| g.chars().count() <= m as usize) => g,
            _ => return None,
        };
        Some(Value::Text(value.into()))
    }

    fn remove_task_row(&mut self, id: [u8; 16]) -> Result<(), Signal> {
        let Some(t) = self.table_def(SCHEDULED_TASK) else {
            return Ok(());
        };
        self.bg_task_row_write();
        let cx = self.cx.clone();
        al_data::Store::delete(&mut self.store, &cx, &t, &[Value::Guid(id)])?;
        self.bg_write_done();
        Ok(())
    }

    fn create_task(&mut self, args: &[Value]) -> Result<Value, Signal> {
        for arg in args.iter().take(2) {
            let Value::Integer(n) = arg else {
                return unsupported(format!("TaskScheduler.CreateTask with codeunit {}", arg.describe()));
            };
            if *n != 0 && self.engine.codeunit_object(u32::try_from(*n).ok()).is_none() {
                return Err(self.missing_object("CodeUnit", i64::from(*n)));
            }
        }
        let id = self.fresh_guid();
        self.tasks.now.insert(id);
        self.write_task_row(id, args)?;
        Ok(Value::Guid(id))
    }
}
