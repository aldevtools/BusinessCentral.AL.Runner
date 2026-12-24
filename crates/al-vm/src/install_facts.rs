//! What install code leaves that the runtime cannot know (ADR-046), per table: the facts `al-testrun` `install.rs`
//! works out once per program and `Engine::install_facts` holds. And the mark of a read of a stamp install code wrote
//! (assumption `install-logs-in-before-tests`: `Session::note_install_stamp`, and two forms for reads of many rows).

use crate::hostvalues::{InstallRun, SYSTEM_CREATED_AT, SYSTEM_MODIFIED_AT, datetime_of_unix_millis};
use crate::{OpenedByOthers, Session};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use al_data::memory::MemStore;
use al_data::{AccessContext, Scan, Store, TableDef};
use std::sync::Arc;

/// The tables whose install rows a test may not read (ADR-046), found from the static closures of the install routines.
#[derive(Debug, Default, Clone)]
pub struct InstallFacts {
    /// Table object -> why its rows are not known: a table whose rows depend on the order of the install routines of one
    /// app and part (amendment 1, A2 items a to c). (Decision 4c, a shared table that per-company install code writes, is
    /// gone: the default mode models a database with one company, amendment 4.) A read whose answer depends on the rows
    /// is refused outside install code, as for `Engine::unseeded`.
    pub unknown: std::collections::HashMap<usize, String>,
    /// The tables of the apps under test (ADR-046 decision 5): under the opt-in, the only per-company tables answered in
    /// a declared company other than the session company.
    pub under_test_tables: std::collections::HashSet<usize>,
    /// Table object -> why the row versions of its install rows are not known: tables an app with two or more install
    /// routines in one part writes (A2 item d). A read of `SystemRowVersion` of a row install code wrote is refused.
    pub row_order: std::collections::HashMap<usize, String>,
    /// Table object -> why `SystemCreatedAt` and `SystemModifiedAt` of its install rows are not known: tables written by
    /// an install routine whose order against another one of its app and part is not pinned. A read of one of them of a
    /// row install code wrote is refused.
    pub stamp_order: std::collections::HashMap<usize, String>,
    /// The tables the install run copied rows into with `DataTransfer.CopyRows`; the baseline's file keeps them.
    pub copied_into: Arc<std::sync::Mutex<std::collections::BTreeSet<u32>>>,
    /// Table object -> the assumptions its install rows rely on: the install session of an app under test raises Company
    /// Triggers OnCompanyOpen(Completed) to the subscribers of every installed app (ADR-046 amendment 1, A4 item 4, owner
    /// decision 2026-10-19), an assumption until probe Q3; the install order of ids above the probed range; an install
    /// subscriber written with the bare id (al-testrun `install::assume_by_id_install_tables`). A test that touches the
    /// table outside install code is a flagged pass, through each of them.
    pub assumed: std::collections::HashMap<usize, std::collections::BTreeSet<al_builtins::assumptions::Assumption>>,
    /// Tables of the apps under test refused in a declared company other than the session company (decision 5): see
    /// al-testrun `install::refuse_company_open_elsewhere`.
    pub company_open_elsewhere: std::collections::HashSet<usize>,
    /// App (index in `Program::apps`) -> the assumptions every test of its test codeunits carries: the apps whose
    /// install rests on an assumption (al-testrun `install::assume_implied_install_order`).
    pub assumed_apps: std::collections::HashMap<u32, std::collections::BTreeSet<al_builtins::assumptions::Assumption>>,
    /// What the Company Triggers subscribers of other apps changed in each app's install session, as the install run saw
    /// it (al-testrun `company_open_marks::OtherOpens`); the run's end turns it into `company_triggers_marks`.
    pub opened_by_others: Arc<std::sync::Mutex<OpenedByOthers>>,
    /// The tables the install run followed `install-company-triggers-all-apps` to: set by the end of the install run.
    /// Until then, and where the run could not follow, `assumed` marks it (`InstallFacts::assumed_for`).
    pub company_triggers_marks: std::sync::OnceLock<std::collections::BTreeSet<u32>>,
}

impl InstallFacts {
    /// The tables of [`InstallFacts::copied_into`].
    pub fn copied_tables(&self) -> std::collections::BTreeSet<u32> {
        self.copied_into.lock().expect("one thread").clone()
    }

    pub fn add_copied_tables(&self, objects: impl IntoIterator<Item = u32>) {
        self.copied_into.lock().expect("one thread").extend(objects);
    }
}

/// Whether field `pos` of `t` is SystemCreatedAt or SystemModifiedAt.
fn is_stamp(t: &TableDef, pos: usize) -> bool {
    (t.fields.get(pos)).is_some_and(|f| [SYSTEM_CREATED_AT, SYSTEM_MODIFIED_AT].contains(&f.id))
}

/// Whether a row of `t` holds a stamp of the install code `run` in one of `fields`.
fn holds_install_stamp(store: &MemStore, cx: &AccessContext, t: &TableDef, fields: &[usize], run: InstallRun) -> bool {
    fields.iter().any(|&field| {
        let of_install = FieldFilter {
            lang: al_builtins::filter::filter_language(),
            field,
            expr: FilterExpr::Range(
                Some(datetime_of_unix_millis(run.from)),
                Some(datetime_of_unix_millis(run.end)),
            ),
            group: 0,
            typed_equal_ends: false,
        };
        let scan = Scan {
            key: 0,
            filters: &[of_install],
            ascending: true,
            after: None,
        };
        !matches!(store.next(cx, t, &scan), Ok(None))
    })
}

impl Session {
    /// Marks `assumption` of what install code left, outside install code. In the code the test session runs when it opens
    /// the company the marks are kept apart (`company_open_assumed`): what that step wrote carries them to the tests that
    /// see it, not every test (al-testrun `install::company_open_marks`).
    pub(crate) fn assume_of_install(&self, assumption: Assumption) {
        if self.opening_company {
            let marks = self.company_open_assumed.get().with(assumption);
            self.company_open_assumed.set(marks);
        } else {
            assume(assumption);
        }
    }

    /// `DataTransfer.CopyRows` wrote rows of table object `object` in install code.
    pub(crate) fn note_copied_rows(&self, object: u32) {
        if let Some(facts) = self.engine.install_facts.get() {
            facts.add_copied_tables([object]);
        }
    }

    /// Marks a read of an install stamp of a row of table object `object`. Where install routines of one app and part
    /// write the table, or `DataTransfer.CopyRows` did, the value also rests on the stamp being the time of its statement.
    fn mark_install_stamp(&self, object: u32) {
        self.assume_of_install(Assumption::InstallLogsInBeforeTests);
        let Some(facts) = self.engine.install_facts.get() else {
            return;
        };
        let several = facts.row_order.contains_key(&(object as usize));
        if several || facts.copied_into.lock().expect("one thread").contains(&object) {
            self.assume_of_install(Assumption::InstallStampsAtTheStatement);
        }
    }

    /// The install code whose stamps a read of this session marks: none in install code itself.
    fn install_run_before(&self) -> Option<InstallRun> {
        (self.events.event_stats.login.get().install_run).filter(|_| !self.install_scope)
    }

    /// Marks a read of field `pos` of a record of table `table` (`fields`, its values) that hands out a stamp of install
    /// code. The value decides, not the row: a row the test modified and a temporary copy keep the stamp.
    pub(crate) fn note_install_stamp(&self, table: u32, pos: usize, fields: &[Value]) {
        let (Some(run), Some(at @ Value::DateTime(_))) = (self.install_run_before(), fields.get(pos)) else {
            return;
        };
        let t = self.engine.tables.get(table as usize).and_then(|t| t.as_ref());
        let (Value::DateTime(at), Value::DateTime(from), Value::DateTime(end)) =
            (at, datetime_of_unix_millis(run.from), datetime_of_unix_millis(run.end))
        else {
            return;
        };
        if (from..=end).contains(at) && t.is_some_and(|t| is_stamp(t, pos)) {
            self.mark_install_stamp(table);
        }
    }

    /// The same for a read of `fields` of the rows of `t` that passes no record: a query, a FlowField.
    pub(crate) fn note_install_stamps_read(
        &self,
        cx: &AccessContext,
        t: &TableDef,
        fields: impl Iterator<Item = usize>,
    ) {
        let Some(run) = self.install_run_before() else {
            return;
        };
        let stamps: Vec<usize> = fields.filter(|&pos| is_stamp(t, pos)).collect();
        if holds_install_stamp(&self.store, cx, t, &stamps, run) {
            self.mark_install_stamp(t.object);
        }
    }

    /// What a record method on `rec` marks of what install code left: the assumptions of the table's install rows, and
    /// the stamps its filters and its key read.
    pub(crate) fn note_install_left(
        &mut self,
        method: RecordOp,
        t: &TableDef,
        rec: &std::rc::Rc<std::cell::RefCell<RecordState>>,
    ) {
        if !rec.borrow().temporary {
            self.install_assumed(t.object);
        }
        if method != RecordOp::Next {
            self.note_install_stamps_scanned(t, rec);
        }
    }

    /// The same for a record method over the rows of `rec`: its filters and its key decide which rows it finds, and in
    /// which order.
    fn note_install_stamps_scanned(&mut self, t: &TableDef, rec: &std::rc::Rc<std::cell::RefCell<RecordState>>) {
        let Some(run) = self.install_run_before() else {
            return;
        };
        let stamps: Vec<usize> = {
            let r = rec.borrow();
            let key = t.keys.get(r.key).into_iter().flatten().copied();
            let read = r.filters.iter().map(|f| f.field).chain(key);
            read.filter(|&pos| is_stamp(t, pos)).collect()
        };
        if stamps.is_empty() {
            return;
        }
        if let Ok(cx) = self.cx_for(rec, t)
            && holds_install_stamp(self.store_of(rec).0, &cx, t, &stamps, run)
        {
            self.mark_install_stamp(t.object);
        }
    }
}
