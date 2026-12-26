//! When the request page's OnInit of a report rests on assumption `report-page-on-init-place`: only where the place it runs at
//! (`Session::request_page_on_init`) can show in the result. Pinned is the place for a procedure as the first use and for a run
//! (corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_ProcedureThenRunWithoutPage,
//! corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_NoProcedureRunWithoutPage).

use std::cell::RefCell;
use std::collections::{BTreeSet, HashSet};
use std::rc::{Rc, Weak};

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::builtin_id::BuiltinId;
use al_ir::{Expr, Place};

use super::{Inst, Session};
use crate::named_places::stmts_name;
use crate::{CarriedState, Engine};

/// What used the report instance first.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum FirstUse {
    /// A procedure of the report, or a method of a report with a SaveValues page: the pinned place.
    Procedure,
    /// A run of the report.
    Run,
    /// A method that does not run the report: SetTableView, UseRequestPage, ObjectId.
    Method,
}

/// What the code of an OnInit can do that leaves no trace when it runs, with the procedures and the subscribers it reaches.
#[derive(Clone, Default, Debug, PartialEq, Eq)]
pub(crate) struct OnInitBody {
    /// It calls something [`Traces`] does not count and that can outlast it.
    untraced: bool,
    /// The SingleInstance codeunits whose variables it names: other code sees them only when code of one runs before the report.
    singles: BTreeSet<usize>,
    /// It names CurrReport or the record of a data item.
    report: bool,
    /// The report's own variables it names.
    own: BTreeSet<usize>,
}

/// The session's counts a run of an OnInit raises: a reading before it and one after it tell what it did.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) struct Traces {
    /// Writes (`MemStore::mutations`).
    mutations: u64,
    commits: u64,
    /// Messages, dialogs and pages a handler took. Without one the test gets an error.
    handlers: u64,
    /// Subscribers an event ran.
    subscribers: u64,
    /// Calls of a .NET member that can keep something (`DotNetState::keeping_calls`).
    dotnet: u64,
    /// The session's language and WorkDate.
    session: CarriedState,
    /// Reads and writes of a table (`MemStore::accesses`). A read alone lasts no longer than the OnInit.
    accesses: u64,
}

/// What a run of an OnInit did.
#[derive(Clone, Copy, Default, PartialEq, Eq, Debug)]
struct Did {
    /// A write, a commit, a dialog, an event with a subscriber, a .NET call that keeps something, a change of the language or
    /// WorkDate, or an error.
    lasting: bool,
    /// It read a table.
    read: bool,
}

impl Did {
    fn between(before: Traces, after: Traces, failed: bool) -> Did {
        Did {
            lasting: failed
                || before
                    != Traces {
                        accesses: before.accesses,
                        ..after
                    },
            read: before.accesses != after.accesses,
        }
    }
}

/// An OnInit that ran at a method, until the report runs.
#[derive(Debug)]
pub(crate) struct EarlyOnInit {
    pub(crate) inst: Weak<RefCell<al_builtins::value::Instance>>,
    body: OnInitBody,
    read: bool,
    after: Traces,
}

/// Whether an OnInit rests on the assumption where it ran. `quit`: OnInitReport quit the report before it.
fn rests(first: FirstUse, quit: bool, body: &OnInitBody, did: Did) -> bool {
    quit || match first {
        FirstUse::Procedure => false,
        FirstUse::Run => body.report,
        FirstUse::Method => body.report || body.untraced || did.lasting,
    }
}

/// The classes whose methods work on the value or the variable of the call, or change rows, which is counted.
const OWN_VALUE: &[&str] = &[
    "BigInteger",
    "BigText",
    "Boolean",
    "Byte",
    "Date",
    "DateTime",
    "Decimal",
    "Dictionary",
    "Duration",
    "Enum",
    "FieldRef",
    "Guid",
    "Integer",
    "JsonArray",
    "JsonObject",
    "JsonToken",
    "JsonValue",
    "KeyRef",
    "List",
    "ModuleInfo",
    "Record",
    "RecordId",
    "RecordRef",
    "Report",
    "TextBuilder",
    "Time",
    "Variant",
    "Version",
];

/// Besides `effects::plain_builtin`: functions of their arguments, answers of the session that stay the same while a test runs, telemetry
/// (no AL code sees it), and WorkDate, whose value [`Traces`] holds.
const ANSWERS: &[&str] = &[
    "Database.CompanyName",
    "Database.SerialNumber",
    "Database.ServiceInstanceId",
    "Database.SessionId",
    "Database.TenantId",
    "Database.UserId",
    "NavApp.GetCurrentModuleInfo",
    "NavApp.GetModuleInfo",
    "Session.ApplicationIdentifier",
    "Session.CurrentClientType",
    "Session.CurrentExecutionMode",
    "Session.DefaultClientType",
    "Session.GetCurrentModuleExecutionContext",
    "Session.GetExecutionContext",
    "Session.GetModuleExecutionContext",
    "Session.LogMessage",
    "System.DMY2Date",
    "System.DT2Date",
    "System.DT2Time",
    "System.DWY2Date",
    "System.Date2DMY",
    "System.Date2DWY",
    "System.WorkDate",
];

/// Whether a call of `id` can outlast the OnInit without a trace in [`Traces`].
fn untraced(id: BuiltinId) -> bool {
    let id = id.written_base();
    let name = id.name().split('#').next().unwrap_or(id.name());
    match name.split_once('.').map_or("", |(class, _)| class) {
        // An ErrorInfo can be collected instead of raised.
        "Dialog" => name.starts_with("Dialog.Error") && !crate::effects::dialog_checked_at_run_time(id),
        class => {
            name != "Database.Commit"
                && !OWN_VALUE.contains(&class)
                && !ANSWERS.contains(&name)
                && !crate::effects::plain_builtin(id)
        }
    }
}

impl Engine {
    /// What the code `routine` of `object` reaches names (an OnInit, or code that starts after one), worked out once.
    fn on_init_body(&self, object: usize, routine: usize) -> OnInitBody {
        let at = (object, routine);
        let known = self
            .on_init_bodies
            .lock()
            .expect("OnInit bodies lock")
            .get(&at)
            .cloned();
        known.unwrap_or_else(|| {
            let body = self.names_of(object, routine);
            let mut bodies = self.on_init_bodies.lock().expect("OnInit bodies lock");
            bodies.insert(at, body.clone());
            body
        })
    }

    /// What the code `routine` of `object` reaches names. A variable of the extended report counts as the report's own.
    fn names_of(&self, object: usize, routine: usize) -> OnInitBody {
        let found = RefCell::new(OnInitBody::default());
        let items = self.program.objects[object].report.iter().flat_map(|r| &r.items);
        let items: HashSet<usize> = items.filter_map(|i| i.slot).collect();
        let mut seen = HashSet::from([(object, routine)]);
        let mut todo = vec![(object, routine)];
        while let Some((o, r)) = todo.pop() {
            let Some(code) = self.program.objects.get(o).and_then(|x| x.routines.get(r)) else {
                continue;
            };
            let single = self.object_facts[o].single_instance;
            stmts_name(code.body.stmts(), &|p| {
                let mut found = found.borrow_mut();
                match p {
                    Place::Global(n) if o == object => {
                        found.own.insert(*n);
                        found.report |= items.contains(n);
                    }
                    Place::Global(_) if single => {
                        found.singles.insert(o);
                    }
                    Place::BaseGlobal(n) => {
                        found.own.insert(*n);
                    }
                    _ => {}
                }
                false
            });
            let mut next = Vec::new();
            al_ir::types::for_each_expr_post(code.body.stmts(), &mut |e| match e {
                Expr::Call { object, routine, .. } => next.push((*object, *routine)),
                Expr::InterfaceCall { targets, .. } => next.extend(targets),
                Expr::Builtin { id, receiver, .. } => {
                    let mut found = found.borrow_mut();
                    found.report |= id.name().starts_with("Report.") && receiver.is_none();
                    found.untraced |= untraced(*id);
                }
                _ => {}
            });
            let publisher = self.events.publishers.get(&(o, r));
            let subscribers = publisher.and_then(|p| self.events.subscribers_at(p.object, &p.event));
            next.extend(subscribers.into_iter().flatten().map(|s| (s.object, s.routine)));
            todo.extend(next.into_iter().filter(|n| seen.insert(*n)));
        }
        found.into_inner()
    }
}

impl Session {
    pub(super) fn traces(&self) -> Traces {
        Traces {
            mutations: self.store.mutations(),
            commits: self.commits,
            handlers: self.ui_handler_runs(),
            dotnet: self.dotnet.keeping_calls(),
            session: self.carried_state(),
            subscribers: self.events.event_stats.calls.borrow().values().map(|n| *n as u64).sum(),
            accesses: self.store.accesses(),
        }
    }

    /// The gate after the OnInit `routine` of `inst` ran. `before`: the session's counts before it; `failed`: it raised an error.
    pub(super) fn page_on_init_ran(
        &mut self,
        inst: &Inst,
        routine: usize,
        (first, quit): (FirstUse, bool),
        (before, failed): (Traces, bool),
    ) {
        let object = inst.borrow().object as usize;
        let body = self.engine.on_init_body(object, routine);
        let after = self.traces();
        let did = Did::between(before, after, failed);
        if rests(first, quit, &body, did) {
            assume(Assumption::ReportPageOnInitPlace);
        } else if first == FirstUse::Method {
            self.report.early_on_init.push(EarlyOnInit {
                inst: Rc::downgrade(inst),
                body,
                read: did.read,
                after,
            });
        }
    }

    /// Code `routine` of `object` starts on `inst` before the report ran: the report, an extension of it, or a SingleInstance codeunit
    /// its OnInit names.
    pub(crate) fn early_on_init_named(&mut self, inst: &Inst, object: usize, routine: usize) {
        let of = inst.borrow().base.as_ref().map_or(Rc::as_ptr(inst), Weak::as_ptr);
        let early = &mut self.report.early_on_init;
        let before = early.len();
        early.retain(|e| !e.body.singles.contains(&object));
        if early.len() < before {
            assume(Assumption::ReportPageOnInitPlace);
        }
        let Some(at) = early.iter().position(|e| e.inst.as_ptr() == of) else {
            return;
        };
        if !early[at]
            .body
            .own
            .is_disjoint(&self.engine.on_init_body(object, routine).own)
        {
            early.swap_remove(at);
            assume(Assumption::ReportPageOnInitPlace);
        }
    }

    /// The report `inst` runs, or a handler takes the run: here its OnInit ran before.
    pub(crate) fn early_on_init_ends(&mut self, inst: &Inst) {
        self.renewed_instance_used(inst);
        let of = Rc::as_ptr(inst);
        let early = &mut self.report.early_on_init;
        if let Some(at) = early.iter().position(|e| e.inst.as_ptr() == of) {
            let e = early.swap_remove(at);
            let now = self.traces();
            // Any table, not only one the OnInit read: the count is of the whole store. The language and WorkDate: whether it read them or not.
            if e.after.session != now.session || e.read && e.after.mutations != now.mutations {
                assume(Assumption::ReportPageOnInitPlace);
            }
        }
    }

    /// The variable of `inst` got it as a new instance after an error: its first use rests on the assumption.
    pub(crate) fn renewed_by_error(&mut self, inst: &Inst) {
        self.report.renewed_by_error.retain(|w| w.strong_count() > 0);
        self.report.renewed_by_error.push(Rc::downgrade(inst));
    }

    /// `inst` is used. Where it is the new instance an error left, what it holds and what its run shows rest on the assumption, at
    /// every use, in a later test too: the mark stays until the variable is cleared.
    pub(crate) fn renewed_instance_used(&mut self, inst: &Inst) {
        let of = Rc::as_ptr(inst);
        if self.report.renewed_by_error.iter().any(|w| w.as_ptr() == of) {
            assume(Assumption::ReportPageOnInitPlace);
        }
    }

    /// First use of `inst`: what the earlier uses left of its OnInit ends here.
    pub(super) fn on_init_marks_end(&mut self, inst: &Inst) {
        let of = Rc::as_ptr(inst);
        self.report
            .early_on_init
            .retain(|e| e.inst.strong_count() > 0 && e.inst.as_ptr() != of);
        self.renewed_instance_used(inst);
    }
}
