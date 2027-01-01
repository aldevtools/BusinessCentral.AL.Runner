//! What install code leaves that the runtime cannot know (ADR-046), per table: the facts `al-testrun` `install.rs`
//! works out once per program and `Engine::install_facts` holds. And the mark of a read of a stamp install code wrote
//! (assumption `install-logs-in-before-tests`): `Session::value_out`, which every reader of a record's field takes the value
//! from, and two forms for reads of many rows (a query or FlowField, and a record method's filters and key).

use crate::Session;
use crate::hostvalues::{InstallRun, SYSTEM_CREATED_AT, SYSTEM_MODIFIED_AT, datetime_of_unix_millis};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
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
    /// an install routine whose order against another one of its app and part is not measured. A read of one of them of a
    /// row install code wrote is refused.
    pub stamp_order: std::collections::HashMap<usize, String>,
    /// Table object -> the assumptions the order of those routines rests on, where it does. Only a read of one of the two
    /// stamps carries them (`Session::mark_install_stamp`).
    pub stamp_assumed: std::collections::HashMap<usize, std::collections::BTreeSet<Assumption>>,
    /// The tables an app with two or more install routines in one part writes, the dependency apps included: a stamp of
    /// their install rows also rests on the time of its statement (`Session::mark_install_stamp`). It refuses nothing.
    pub several_routines: std::collections::HashSet<usize>,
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
    /// The routines (object, routine) whose filter group 1 sets corpus:"LT G1S Install Session Tests" measured to end with
    /// their install session: the install codeunits' per-company triggers and the OnAfterLogin subscribers.
    pub pinned_group1_sets: std::collections::HashSet<(usize, usize)>,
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

/// The tables (object indexes) the Company Triggers subscribers of apps other than the installing one changed, per
/// installing app (index in `Program::apps`), in every install session of the run.
#[derive(Debug, Default, Clone)]
pub struct OpenedByOthers {
    pub changed: std::collections::BTreeMap<u32, std::collections::BTreeSet<u32>>,
    /// Installing apps where a subscriber of another app did not run to its end: its writes cannot be followed.
    pub unfollowed: std::collections::BTreeSet<u32>,
}

impl OpenedByOthers {
    /// What the other apps' subscribers changed in the install sessions of `app`; `None` when the run did not see one run
    /// there, or one of them did not run to its end.
    pub fn followed(&self, app: u32) -> Option<&std::collections::BTreeSet<u32>> {
        match self.unfollowed.contains(&app) {
            true => None,
            false => self.changed.get(&app),
        }
    }
}

impl InstallFacts {
    /// The assumptions the install rows of table `object` rely on (`assumed`). `install-company-triggers-all-apps` follows
    /// what the install run saw the subscribers write once it ended (`company_triggers_marks`).
    pub fn assumed_for(&self, object: u32) -> impl Iterator<Item = al_builtins::assumptions::Assumption> + '_ {
        use al_builtins::assumptions::Assumption::InstallCompanyTriggersAllApps as Triggers;
        let followed = self.company_triggers_marks.get();
        let all = self.assumed.get(&(object as usize)).into_iter().flatten().copied();
        let others = all.filter(move |&a| followed.is_none() || a != Triggers);
        let own = followed.is_some_and(|m| m.contains(&object)).then_some(Triggers);
        others.chain(own)
    }
}

/// The last answer of [`holds_install_stamp`] for a record method: whether the rows of table object `object`, as of
/// `version` (`MemStore::table_stamp`), hold a stamp of install code in one of `fields`.
#[derive(Debug)]
pub(crate) struct StampScan {
    object: u32,
    version: u64,
    fields: Vec<usize>,
    found: bool,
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
            equal_ends: None,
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
    /// write the table, or `DataTransfer.CopyRows` did, the value also rests on the stamp being the time of its statement,
    /// and on the assumption the order of those routines rests on.
    fn mark_install_stamp(&self, object: u32) {
        self.assume_of_install(Assumption::InstallLogsInBeforeTests);
        let Some(facts) = self.engine.install_facts.get() else {
            return;
        };
        let several = facts.several_routines.contains(&(object as usize));
        if several || facts.copied_into.lock().expect("one thread").contains(&object) {
            self.assume_of_install(Assumption::InstallStampsAtTheStatement);
        }
        for &order in facts.stamp_assumed.get(&(object as usize)).into_iter().flatten() {
            self.assume_of_install(order);
        }
    }

    /// The install code whose stamps a read of this session marks: none in install code itself.
    fn install_run_before(&self) -> Option<InstallRun> {
        (self.events.event_stats.login.get().install_run).filter(|_| !self.install_scope)
    }

    /// The value of field `pos` of a record of table `table` (`fields`, its values) as it leaves the record. Every reader
    /// that hands a stored value on takes it here (an AL expression, a FieldRef, a page control, an export, a link, a
    /// formula condition), so a stamp of install code carries its mark on every route.
    pub(crate) fn value_out(&self, table: u32, fields: &[Value], pos: usize) -> Value {
        let value = fields[pos].clone();
        if matches!(value, Value::DateTime(_)) {
            self.note_install_stamp(table, pos, &value);
        }
        value
    }

    /// [`Self::value_out`] of field `pos` of `rec`.
    pub(crate) fn record_value_out(&self, rec: &std::rc::Rc<std::cell::RefCell<RecordState>>, pos: usize) -> Value {
        let r = rec.borrow();
        self.value_out(r.table, &r.fields, pos)
    }

    /// Marks `at`, the value of field `pos` of table `table`, when it is a stamp of install code. The value decides, not
    /// the row: a row the test modified and a temporary copy keep the stamp.
    fn note_install_stamp(&self, table: u32, pos: usize, at: &Value) {
        let Some(run) = self.install_run_before() else {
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

    /// The same for query `def`: of each dataitem its columns, its table filter and the links on both sides.
    pub(crate) fn note_install_stamps_of_query(&self, def: &al_ir::Query) {
        if self.install_run_before().is_none() {
            return;
        }
        for (i, item) in def.items.iter().enumerate() {
            let columns = def.columns.iter().filter(|c| c.item == i).filter_map(|c| c.field);
            let filtered = item.table_filter.iter().map(|c| c.field);
            let own_links = item.link.iter().map(|l| l.0);
            let links_to_it = def.items.iter().flat_map(|below| {
                let of_pair = |k: usize| below.link_items.get(k).copied().or(below.parent);
                let pairs = below.link.iter().enumerate();
                pairs.filter(move |(k, _)| of_pair(*k) == Some(i)).map(|(_, l)| l.1)
            });
            let t = self.engine.tables[item.table].as_ref().expect("table");
            let read = columns.chain(filtered).chain(own_links).chain(links_to_it);
            self.note_install_stamps_read(&self.cx, t, read);
        }
    }

    /// What a record method on `rec` marks of what install code left: the assumptions of the table's install rows, and
    /// the stamps its filters and its key read.
    pub(crate) fn note_install_left(&mut self, t: &TableDef, rec: &std::rc::Rc<std::cell::RefCell<RecordState>>) {
        if !rec.borrow().temporary {
            self.install_assumed(t.object);
        }
        self.note_install_stamps_scanned(t, rec);
    }

    /// The same for a record method over the rows of `rec`: its filters and its key decide which rows it finds, and in
    /// which order. `Next` too: AL may set them after the last positioning call. The answer is kept per version of the
    /// table's rows ([`StampScan`]), so a loop over a stamp filter looks for the stamps once.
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
        let Ok(cx) = self.cx_for(rec, t) else {
            return;
        };
        let version = self.store_of(rec).0.table_stamp(&cx, t);
        let known = (self.stamp_scan.as_ref())
            .filter(|s| (s.object, s.version, &s.fields) == (t.object, version, &stamps))
            .map(|s| s.found);
        let found = known.unwrap_or_else(|| holds_install_stamp(self.store_of(rec).0, &cx, t, &stamps, run));
        if found {
            self.mark_install_stamp(t.object);
        }
        self.stamp_scan = Some(StampScan {
            object: t.object,
            version,
            fields: stamps,
            found,
        });
    }
}
