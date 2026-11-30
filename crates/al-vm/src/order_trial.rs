//! A trial run of a subscriber whose install order is not known (al-runner issues 6972 and 6644, ADR-046 amendment 8).
//!
//! While an app X installs, a subscriber S of an app P with no dependency path to X runs exactly when BC installed P
//! first (corpus install-upgrade/install-triggers/Y79InstallUnrelated.al:6-12), and that order is not known
//! (`dispatch.rs`, `order_unknown_apps`). Instead of refusing at once, the raise runs S once under watch and keeps the
//! result only when running S and not running it leave the same database:
//!
//! - **S wrote nothing that lasts:** no row of a table that is not temporary (`record_op_inner`), no isolated storage, no
//!   number sequence, no AutoIncrement counter, no commit of the caller's pending writes, no WorkDate or GlobalLanguage
//!   change, no page, report or .NET object.
//! - **S read only tables whose rows do not depend on the order:** none that the install code of the apps whose order is
//!   open may write (`Session::set_install_written_tables`; when that is not known, no table at all). What S reads is
//!   then the same in both orders, and S's SingleInstance state starts fresh in each install session (one session per
//!   app, ADR-046 A4), so S computes the same in the order where it runs.
//! - **S changed nothing its caller sees:** every `var` argument it gets (other than `Sender`) holds a plain value, and it
//!   holds the same value after S, every other argument is a plain value or a record (a copy) (al-runner issue 6972: a trigger setup subscriber that answers from its own app's empty
//!   setup table through a SingleInstance cache leaves the flags as they were), and S entered no codeunit of another app
//!   that holds state, beyond what the next point allows. A SingleInstance codeunit of another app counts only when S
//!   changed it (al-runner issue 9574; a subscriber runs in an install exactly when its app installed first,
//!   install-upgrade/install-triggers/Y79InstallUnrelated.al:119-123, and the SingleInstance state of an install session is
//!   new per company, record/BfInstallTests.al:97-98): one of its globals holds another value after S than before (or
//!   than a new instance holds, when S made it), or the manual bindings, the last error (with the count of caught errors)
//!   or the `Random` state changed. Each global compares as a plain value, or as the same codeunit instance whose globals
//!   compare the same way; any other kind of value, and an instance the trial cannot borrow, counts as changed. All of it
//!   left as it was, the code after S reads the same instance whether S ran or not, so entering it changes nothing (a
//!   memo the install code filled before the event, which S only reads, is such a case).
//! - **Or S only handed something to `Sender`** (al-runner issue 6644 a, `Sender.Register(MyLogger)` of System
//!   Application's "Telemetry Loggers"): S entered state of a codeunit of the publisher's app that is not SingleInstance,
//!   so the change lives in the publisher's instance and ends with it. What the publisher then calls on what S handed
//!   over is code of P: from then on, until the next app installs, a write of a non-temporary row while code of P is on
//!   the call stack is refused as before (`Session::trial_guard_write`). That the publisher's own code writes the same rows
//!   whether or not a subscriber registered something is the plan stated on issue 6644 (owner side, 2026-11-09); it is
//!   recorded as decided without owner review in ADR-046 amendment 8.
//!
//! What S changes in its own app's memory (its SingleInstance cache) only code of P reads, and code of P can only run in
//! X's install through P's subscribers, which each pass through this trial or are refused.
//!
//! Anything else (an error, a refusal inside S, a write, a read of a table install code may write) is the refusal it was
//! before: the install code stops, and the pair goes into the comparison of the orders (`take_order_unknown_hits`).
//!
//! A subscriber whose install order is not known runs once under watch instead of being refused
//! (ADR-046 amendment 8, al-runner issues 6972 and 6644): no lasting write, reads only tables no
//! open-order install code writes, `var` arguments unchanged, or only state handed to `Sender` (then
//! its app's code writes nothing until the next app installs). Picked in `dispatch.rs`
//! `event_targets`, run in `raise_to_subscribers`, writes and reads noted in `records/op_inner.rs`.
//! The text of every install-order refusal (event and Company Triggers subscribers, table extensions, GetModuleInfo,
//! guarded writes), with the subscriber and what its trial showed: `order_unknown_refusal`.
//! Entry points: `trial_start`, `trial_end`, `note_table_op`, `order_unknown_refusal`.

use crate::Session;
use crate::impact::Touches;
use al_builtins::value::Value;
use std::collections::BTreeSet;

type Inst = std::rc::Rc<std::cell::RefCell<al_builtins::value::Instance>>;
/// A bound instance, by address (`Session::bound_now`).
type InstPtr = *const std::cell::RefCell<al_builtins::value::Instance>;

/// The trial state of one session (`EventState::trial`).
#[derive(Debug, Default)]
pub(crate) struct TrialState {
    /// Set by `raise_to_subscribers` while it picks its targets: a subscriber that would be refused for the install order
    /// may be picked for a trial instead.
    pub allowed: bool,
    /// The subscribers (object, routine) picked for a trial in the last pick.
    pub picked: Vec<(usize, usize)>,
    /// Above 0 while a trial runs (no trial inside a trial).
    pub depth: u32,
    /// The first table of a write that lasts during the trial.
    pub wrote: Option<u32>,
    /// The tables (not temporary) read during the trial.
    pub read: BTreeSet<u32>,
    /// Apps whose subscriber handed something to its publisher: their code writes no row until the next app installs.
    pub guarded: BTreeSet<u32>,
    /// Per SingleInstance codeunit (object index) of an app other than the subscriber's, the state of its globals
    /// ([`globals_state`]) when the trial started, or when the trial made the instance ([`Session::trial_made`]): what
    /// `trial_end` compares them with.
    pub singles: Singles,
}

/// Per SingleInstance codeunit, the state of its globals ([`globals_state`]).
pub(crate) type Singles = std::collections::HashMap<usize, Option<Vec<Option<Vec<u8>>>>>;

/// What a trial showed.
pub(crate) enum Verdict {
    /// Running S and not running it leave the same database.
    NoEffect,
    /// S handed something to `Sender`; its app's code must write nothing afterwards.
    HandedToSender,
}

/// What the trial watches besides the rows: the state that lasts beyond S and is not a table.
pub(crate) struct Watch {
    isolated: std::collections::HashMap<(String, String), (String, bool, bool)>,
    sequences: std::collections::HashMap<(String, String), crate::sessionops::Sequence>,
    autoinc: std::collections::HashMap<(String, u32), i64>,
    work_date: Option<i32>,
    language: i32,
    uncommitted: bool,
    outer_trace: Option<Touches>,
    outer_on: bool,
    /// The bound instances when the trial started, oldest binding first.
    bound: Vec<InstPtr>,
    /// The last error and the count of caught errors (caught_errors.rs) when the trial started.
    last_error: (al_builtins::native::AlError, u64),
    /// The `Random` state when the trial started ([`Session::random_state`]).
    random: crate::state_stamp::RandomState,
}

/// Whether `v` is a plain value whose equality before and after says whether S changed it.
fn plain(v: &Value) -> bool {
    matches!(
        v,
        Value::Null
            | Value::Boolean(_)
            | Value::Integer(_)
            | Value::BigInteger(_)
            | Value::Decimal(_)
            | Value::Byte(_)
            | Value::Char(_)
            | Value::Text(_)
            | Value::Code(_)
            | Value::Date(..)
            | Value::Time(_)
            | Value::DateTime(_)
            | Value::Duration(_)
            | Value::Guid(_)
            | Value::DateFormula(_)
            | Value::Option(..)
            | Value::Enum(..)
    )
}

/// The state of each global of `inst` ([`state_key`]); `None` when the instance cannot be borrowed: a state the trial
/// cannot compare, which counts as changed (`Session::single_changed`).
fn globals_state(inst: &Inst) -> Option<Vec<Option<Vec<u8>>>> {
    let i = inst.try_borrow().ok()?;
    let state = (i.globals.iter()).map(|v| {
        let mut out = Vec::new();
        state_key(v, 0, &mut out).then_some(out)
    });
    Some(state.collect())
}

/// Appends a key of `v` that two states share only when they are the same: a plain value by its encoding, a codeunit by
/// its instance and, inside it, the keys of its globals (code reached through the instance reads them). False for every
/// other kind of value, and past a depth of 4: such a global counts as changed (`Session::single_changed`).
fn state_key(v: &Value, depth: u8, out: &mut Vec<u8>) -> bool {
    if depth > 4 {
        return false;
    }
    match v {
        Value::Codeunit(c) => {
            let Ok(i) = c.try_borrow() else { return false };
            out.push(1);
            out.extend_from_slice(&(std::rc::Rc::as_ptr(c) as usize as u64).to_le_bytes());
            out.extend_from_slice(&(i.globals.len() as u64).to_le_bytes());
            i.globals.iter().all(|g| state_key(g, depth + 1, out))
        }
        v if plain(v) => {
            out.push(0);
            al_builtins::value_codec::encode(v, out)
        }
        _ => false,
    }
}

/// Whether two plain values are the same (their encodings agree).
fn same(a: &Value, b: &Value) -> bool {
    let (mut x, mut y) = (Vec::new(), Vec::new());
    al_builtins::value_codec::encode_row(std::slice::from_ref(a), &mut x)
        && al_builtins::value_codec::encode_row(std::slice::from_ref(b), &mut y)
        && x == y
}

impl Session {
    /// Starts a trial of a subscriber of object `subscriber`: notes what lasts, and watches the routines S enters.
    pub(crate) fn trial_start(&mut self, subscriber: usize) -> Watch {
        let objects = &self.engine.program.objects;
        let app = objects[subscriber].app;
        let t = &mut self.events.trial;
        t.depth += 1;
        t.wrote = None;
        t.read.clear();
        // Only codeunits of another app: `trial_end` skips those of the subscriber's own app.
        let other = (self.singletons.iter()).filter(|(o, _)| objects[**o].app != app);
        t.singles = other.map(|(o, i)| (*o, globals_state(i))).collect();
        let outer_trace = self.coverage.impact.borrow_mut().replace(Touches::default());
        let outer_on = std::mem::replace(&mut self.coverage.impact_on, true);
        Watch {
            isolated: self.isolated_storage.clone(),
            sequences: self.sequences.clone(),
            autoinc: self.autoinc.clone(),
            work_date: self.work_date,
            language: self.global_language(),
            uncommitted: self.store.has_uncommitted(),
            outer_trace,
            outer_on,
            bound: self.bound_now(),
            last_error: (self.last_error.clone(), self.caught_errors()),
            random: self.random_state(),
        }
    }

    /// The bound instances now, oldest binding first.
    fn bound_now(&self) -> Vec<InstPtr> {
        (self.events.bindings.iter())
            .filter_map(|b| b.instance.upgrade())
            .map(|i| std::rc::Rc::as_ptr(&i))
            .collect()
    }

    /// A SingleInstance codeunit's instance was just made (`interp.rs` `shared_instance`): during a trial its globals as
    /// new are what `trial_end` compares them with.
    pub(crate) fn trial_made(&mut self, object: usize, inst: &Inst) {
        if self.events.trial.depth > 0 {
            let state = globals_state(inst);
            self.events.trial.singles.entry(object).or_insert(state);
        }
    }

    /// Why entering SingleInstance codeunit `object` during the trial may change what the code after it reads, or `None`
    /// when its globals, the bindings, the last error and the `Random` state are as they were (module comment; `singles`
    /// and `w` from the trial's start).
    fn single_changed(&self, object: usize, singles: &Singles, w: &Watch) -> Option<String> {
        let obj = &self.engine.program.objects[object];
        let holds = format!("it enters {}, which holds state", obj.name);
        let (Some(Some(before)), Some(now)) = (singles.get(&object), self.singletons.get(&object)) else {
            return Some(holds);
        };
        if self.bound_now() != w.bound {
            return Some(holds);
        }
        let kept_error = self.last_error == w.last_error.0 && self.caught_errors() == w.last_error.1;
        if !kept_error {
            return Some(format!("{holds}, and changes the last error"));
        }
        let kept_random = self.random_state() == w.random;
        if !kept_random {
            return Some(format!("{holds}, and changes the Random sequence"));
        }
        let Some(now) = globals_state(now) else {
            return Some(holds);
        };
        if now.len() != before.len() {
            return Some(holds);
        }
        let kept = |b: &Option<Vec<u8>>, a: &Option<Vec<u8>>| b.is_some() && b == a;
        let changed = (before.iter().zip(&now)).position(|(b, a)| !kept(b, a))?;
        let global = obj.globals.get(changed).map_or("?", |g| g.name.as_str());
        Some(match (&before[changed], &now[changed]) {
            (Some(_), Some(_)) => format!("{holds}, and changes its global {global}"),
            _ => format!("{holds}, and its global {global} holds a value the trial does not compare"),
        })
    }

    /// Ends a trial of subscriber `(object, routine)` that got `before` and gave back `after` (`by_var`, `sender`: per
    /// parameter, whether it is `var`, and whether it is the publisher's `Sender`; `publisher`: the publisher object).
    /// `Err` with why S may make the install order visible (module comment).
    #[allow(clippy::too_many_arguments)]
    pub(crate) fn trial_end(
        &mut self,
        mut w: Watch,
        object: usize,
        before: &[Value],
        after: Option<&[Value]>,
        by_var: &[bool],
        sender: &[bool],
        publisher: usize,
    ) -> Result<Verdict, String> {
        let singles = std::mem::take(&mut self.events.trial.singles);
        let touched =
            std::mem::replace(&mut *self.coverage.impact.borrow_mut(), w.outer_trace.take()).unwrap_or_default();
        self.coverage.impact_on = w.outer_on;
        if let Some(outer) = self.coverage.impact.borrow_mut().as_mut() {
            outer.extend(&touched);
        }
        self.events.trial.depth -= 1;
        let objects = &self.engine.program.objects;
        let name = |t: u32| objects.get(t as usize).map_or("?", |o| o.name.as_str()).to_string();
        let Some(after) = after else {
            return Err("it stopped with an error or a refusal".into());
        };
        if let Some(t) = self.events.trial.wrote {
            return Err(format!("it writes {}", name(t)));
        }
        let read = std::mem::take(&mut self.events.trial.read);
        match &self.events.install_written {
            Some(Ok(written)) => {
                if let Some(t) = read.iter().find(|t| written.contains(t)) {
                    return Err(format!("it reads {}, which install code may write", name(*t)));
                }
            }
            _ if read.is_empty() => {}
            unknown => {
                let by = match unknown {
                    Some(Err((o, r))) => format!(
                        " ({} holds a RecordRef or a DataTransfer)",
                        routine_label(&self.engine.program, *o, *r)
                    ),
                    _ => String::new(),
                };
                return Err(format!(
                    "it reads a table and the tables install code writes are not known{by}"
                ));
            }
        }
        if self.isolated_storage != w.isolated
            || self.sequences != w.sequences
            || self.autoinc != w.autoinc
            || self.work_date != w.work_date
            || self.global_language() != w.language
            || (w.uncommitted && !self.store.has_uncommitted())
        {
            return Err(
                "it changes isolated storage, a number sequence, a counter, WorkDate, the language or commits".into(),
            );
        }
        if touched.dotnet || !touched.pages.is_empty() || !touched.reports.is_empty() {
            return Err("it uses a page, a report or .NET".into());
        }
        for (i, b) in before.iter().enumerate() {
            if sender.get(i).copied().unwrap_or(false) {
                continue;
            }
            if !by_var.get(i).copied().unwrap_or(false) {
                // A value argument the caller shares (a RecordRef, a List, a codeunit) may have been changed through it; a
                // record argument is a copy (ADR-010).
                if !plain(b) && !matches!(b, Value::Record(_)) {
                    return Err("it gets an argument the caller shares".into());
                }
                continue;
            }
            let a = after.get(i).unwrap_or(&Value::Null);
            if !plain(b) || !plain(a) || !same(a, b) {
                return Err("it changes a var argument".into());
            }
        }
        let app = objects[object].app;
        let publisher_app = objects.get(publisher).map(|o| o.app);
        let mut handed = false;
        // In object index order: the codeunit the reason names is the same in every run.
        let mut entered: Vec<usize> = touched.entered.iter().copied().collect();
        entered.sort_unstable();
        for o in entered {
            let obj = &objects[o];
            if obj.app == app || obj.globals.is_empty() || obj.is_kind(al_ir::ObjKind::Table) {
                continue;
            }
            let single = self.engine.object_facts[o].single_instance;
            if obj.is_kind(al_ir::ObjKind::Codeunit)
                && !single
                && sender.contains(&true)
                && Some(obj.app) == publisher_app
            {
                handed = true;
                continue;
            }
            if single {
                match self.single_changed(o, &singles, &w) {
                    None => continue,
                    Some(why) => return Err(why),
                }
            }
            return Err(format!("it enters {}, which holds state", obj.name));
        }
        Ok(if handed {
            Verdict::HandedToSender
        } else {
            Verdict::NoEffect
        })
    }

    /// The tables (object indexes) the install code of the apps under test may write. A subscriber whose install order is
    /// not known and that stops unless it finds a row of an empty table of its own app outside this set does nothing in
    /// either order (empty_reads.rs); its trial run must read nothing in this set (`trial_end`). `None`, or `Err` with
    /// the routine that holds a RecordRef or a DataTransfer: not known.
    pub fn set_install_written_tables(&mut self, tables: Option<InstallWritten>) {
        self.events.install_written = tables;
    }

    /// The `what` of [`Session::order_unknown_refusal`] for subscriber `(object, routine)` to `event` (`dispatch.rs`
    /// `event_targets`).
    pub(crate) fn order_unknown_subscriber(&self, event: &str, object: usize, routine: usize) -> String {
        format!(
            "event {event}: subscriber {} in app",
            routine_label(&self.engine.program, object, routine)
        )
    }

    /// The reason of a refusal because the install order of app `app` and the app that installs is not known: `what` names
    /// what would run and ends with "app" (`event e: subscriber codeunit "X".R in app`), and, after a trial run, what that
    /// run showed (`trial`: the `Err` of [`Session::trial_end`], with the refusal or error it stopped on). Notes the hit
    /// (`Session::note_order_unknown_hit`): every such refusal counts once.
    pub fn order_unknown_refusal(&self, what: &str, app: u32, trial: Option<&str>) -> String {
        self.note_order_unknown_hit(app);
        let name = (self.engine.program.apps.get(app as usize)).map_or("?", |a| a.name.as_str());
        let shown = trial
            .map(|why| format!("; running it once showed: {why}"))
            .unwrap_or_default();
        format!(
            "{what} {name}, which has no dependency path to the app that installs; the install order of the two is not \
             known{shown}"
        )
    }

    /// A write of a non-temporary row of `table`: noted during a trial; refused while code of an app whose subscriber
    /// handed something to its publisher is on the call stack (module comment).
    pub(crate) fn trial_guard_write(&mut self, table: u32) -> Result<(), al_builtins::native::Signal> {
        if self.events.trial.depth > 0 && self.events.trial.wrote.is_none() {
            self.events.trial.wrote = Some(table);
        }
        if self.events.trial.guarded.is_empty() {
            return Ok(());
        }
        let objects = &self.engine.program.objects;
        let Some(app) = self
            .frames
            .iter()
            .map(|&o| objects[o].app)
            .find(|a| self.events.trial.guarded.contains(a))
        else {
            return Ok(());
        };
        let what = format!(
            "a write to {} by code of app",
            objects.get(table as usize).map_or("?", |o| o.name.as_str())
        );
        Err(al_builtins::native::Signal::unsupported(
            self.order_unknown_refusal(&what, app, None),
        ))
    }

    /// A record operation on `table` (`record_op_inner`): noted for the impact trace (`Session::note_table`), and when the
    /// record is not temporary, a write passes [`Session::trial_guard_write`] and a read is noted during a trial.
    pub(crate) fn note_table_op(
        &mut self,
        table: u32,
        write: bool,
        temporary: bool,
    ) -> Result<(), al_builtins::native::Signal> {
        self.note_table(table, write);
        if temporary {
            return Ok(());
        }
        if write {
            return self.trial_guard_write(table);
        }
        if self.events.trial.depth > 0 {
            self.events.trial.read.insert(table);
        }
        Ok(())
    }
}

/// The tables install code may write, or the routine (object, routine) that holds a RecordRef or a DataTransfer and so may
/// write any table (`Session::set_install_written_tables`; al-testrun `install.rs`, `tables_install_code_of_may_write`).
pub type InstallWritten = Result<std::collections::BTreeSet<u32>, (usize, usize)>;

/// `codeunit "Name".Routine`: how install refusals and notes name a routine.
pub fn routine_label(program: &al_ir::Program, object: usize, routine: usize) -> String {
    let o = &program.objects[object];
    let r = o.routines.get(routine).map_or("?", |r| r.name.as_str());
    format!("{} \"{}\".{r}", o.kind, o.name)
}

#[cfg(test)]
mod tests {
    use crate::{Engine, Session};

    /// What a trial noted joins the trace that was on before it, the tables read without a record operation included
    /// (`Touches::extend`, the review of PR 8865, finding L5).
    #[test]
    fn a_trial_hands_its_indirect_reads_to_the_outer_trace() {
        let l = al_testkit::compile("codeunit 50100 Probe { }");
        let mut s = Session::new(Engine::new(l.program.clone(), al_testkit::blocked(&l)));
        s.enable_impact_trace();
        let w = s.trial_start(0);
        s.note_indirect_read(7);
        let _ = s.trial_end(w, 0, &[], None, &[], &[], 0);
        assert!(s.take_impact_trace().indirect_reads.contains(&7));
    }

    /// A SingleInstance codeunit whose globals the trial cannot borrow, at its start and at its end, counts as changed: a
    /// state the trial cannot compare is never the same (module comment; review of PR 9758, round 1, finding M1).
    #[test]
    fn a_single_instance_the_trial_cannot_borrow_counts_as_changed() {
        let l = al_testkit::compile("codeunit 50100 S { SingleInstance = true; var N: Integer; }");
        let mut s = Session::new(Engine::new(l.program.clone(), al_testkit::blocked(&l)));
        let inst = s.instance(0);
        s.singletons.insert(0, inst.clone());
        let held = inst.borrow_mut();
        let w = s.trial_start(0);
        let singles = [(0, super::globals_state(&inst))].into();
        assert!(s.single_changed(0, &singles, &w).is_some());
        drop(held);
    }
}
