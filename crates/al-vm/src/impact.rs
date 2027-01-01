//! The per-test record of what the code raised and touched, for the impact index of `al-runner impact-index build`
//! (ADR-043 section 2.2). Off unless asked for (`Session::enable_impact_trace`): then each note costs one branch.
//!
//! What is noted, and where:
//! - an event raised, at the raise and before the subscriber lookup, so a raise nobody listens to is noted too:
//!   a publisher routine (`dispatch::publish`), the table events (`records::table_event`), the page events
//!   (`pages::page_event`, the field and action events), and the platform events the runtime raises itself
//!   (`Global Triggers`, `OnResolveCaptionClass`, `CustomDocumentMergerEx`);
//! - a table, for every record operation on it (`records::record_op`, which typed records, `RecordRef` and the
//!   page client all go through), and whether the operation writes;
//! - a page whose instance is made (`pages::page_instance`: a `TestPage`, a `Page` variable, a part);
//! - a report whose layout and data items a use reads (`reports::report_schema`).
//!
//! The per-test record for the impact index (`Session::enable_impact_trace`, `take_impact_trace`,
//! `Touches`): events raised (also with no subscriber), tables used and written, pages and reports
//! used. Noted in `dispatch::publish`, `records::table_event`, `records::record_op`, the page events,
//! `pages::page_instance`, `reports::report_schema`.

use std::collections::HashSet;

/// What a run of code raised and touched. Objects are indexes into `Program::objects`, or the pseudo keys of
/// `events` (`CAPTION_CLASS`, `GLOBAL_TRIGGERS`, `REPORTING_TRIGGERS`) for an event of a platform codeunit that is
/// not in the program.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Touches {
    /// (publisher object, lower-case event name). An event raised for an element (a field, an action) is noted
    /// twice: as `event` and as `event/element` (element lower-case).
    pub events: HashSet<(usize, String)>,
    /// Tables a record operation used (read or write).
    pub tables: HashSet<u32>,
    /// Tables a record operation wrote (insert, modify, delete, rename and their bulk forms, validate excluded).
    pub writes: HashSet<u32>,
    /// Pages whose instance was made.
    pub pages: HashSet<u32>,
    /// Reports that were used.
    pub reports: HashSet<u32>,
    /// Enums whose values were read: names, ordinals or captions listed, a value formatted, evaluated from text or
    /// shown on a page, an interface dispatched on a value.
    pub enums: HashSet<u32>,
    /// For `--affected` (ADR-050 decision 4): the objects whose code ran (a routine entered, also one with no
    /// statement, or a `Codeunit.Run` of a codeunit with no `OnRun`). Not a raise or a touch: `is_empty` leaves it out.
    pub entered: HashSet<usize>,
    /// For `--affected` (decision 6): a DotNet operation ran (its state is not keyed).
    pub dotnet: bool,
    /// The routines that were called, as (object, routine). Not a raise or a touch: `is_empty` leaves it out.
    pub routines: HashSet<(usize, usize)>,
    /// Tables read without a record operation on them: a FlowField's source table, a query's data items, a TableRelation
    /// check, the caption of a list (`Session::note_indirect_read`). For the discovery pass of the `bccontainerhelper`
    /// driver (al-testrun `Scratch::read_tables`), and a table key of the impact index; `is_empty` leaves it out.
    pub indirect_reads: HashSet<u32>,
}

impl Touches {
    /// Adds what `other` noted: the trace of a stretch of code noted apart, as if it had been noted here.
    pub fn extend(&mut self, other: &Touches) {
        self.events.extend(other.events.iter().cloned());
        self.tables.extend(&other.tables);
        self.writes.extend(&other.writes);
        self.pages.extend(&other.pages);
        self.reports.extend(&other.reports);
        self.enums.extend(&other.enums);
        self.entered.extend(&other.entered);
        self.dotnet |= other.dotnet;
        self.routines.extend(&other.routines);
        self.indirect_reads.extend(&other.indirect_reads);
    }

    pub fn is_empty(&self) -> bool {
        self.events.is_empty()
            && self.tables.is_empty()
            && self.writes.is_empty()
            && self.pages.is_empty()
            && self.reports.is_empty()
            && self.enums.is_empty()
    }
}

impl crate::Session {
    /// Starts noting what the code raises and touches (`al-runner impact-index build`).
    pub fn enable_impact_trace(&mut self) {
        *self.coverage.impact.borrow_mut() = Some(Touches::default());
        self.coverage.impact_on = true;
    }

    /// Stops noting and forgets what was noted.
    pub fn disable_impact_trace(&mut self) {
        *self.coverage.impact.borrow_mut() = None;
        self.coverage.impact_on = false;
    }

    /// What was noted since the last call; noting starts again. Empty when the trace is off.
    pub fn take_impact_trace(&mut self) -> Touches {
        match self.coverage.impact.borrow_mut().as_mut() {
            Some(t) => std::mem::take(t),
            None => Touches::default(),
        }
    }

    #[inline]
    pub(crate) fn note_event(&self, object: usize, event: &str, element: Option<&str>) {
        if !self.coverage.impact_on {
            return;
        }
        if let Some(t) = self.coverage.impact.borrow_mut().as_mut() {
            t.events.insert((object, event.to_ascii_lowercase()));
            if let Some(e) = element {
                t.events
                    .insert((object, format!("{}/{}", event.to_ascii_lowercase(), e.to_lowercase())));
            }
        }
    }

    /// A table read without a record operation on it ([`Touches::indirect_reads`]).
    #[inline]
    pub(crate) fn note_indirect_read(&self, table: u32) {
        self.note_row_code_read_of(table);
        self.note_login_object(table as usize);
        if !self.coverage.impact_on {
            return;
        }
        if let Some(t) = self.coverage.impact.borrow_mut().as_mut() {
            t.indirect_reads.insert(table);
        }
    }

    #[inline]
    pub(crate) fn note_table(&self, table: u32, write: bool) {
        self.note_login_object(table as usize);
        if !self.coverage.impact_on {
            return;
        }
        if let Some(t) = self.coverage.impact.borrow_mut().as_mut() {
            t.tables.insert(table);
            if write {
                t.writes.insert(table);
            }
        }
    }

    #[inline]
    pub(crate) fn note_routine(&self, object: usize, routine: usize) {
        self.note_login_routine(object, routine);
        if !self.coverage.impact_on {
            return;
        }
        if let Some(t) = self.coverage.impact.borrow_mut().as_mut() {
            t.entered.insert(object);
            t.routines.insert((object, routine));
        }
    }

    #[inline]
    pub(crate) fn note_entered(&self, object: usize) {
        self.note_login_object(object);
        if !self.coverage.impact_on {
            return;
        }
        if let Some(t) = self.coverage.impact.borrow_mut().as_mut() {
            t.entered.insert(object);
        }
    }

    /// Which .NET calls mark the trace (ADR-050 decision 4).
    ///
    /// The company open of the test session marks nothing: it runs in every session, so one call there would mark every
    /// codeunit (a workspace login subscriber that reaches Microsoft's telemetry code does). The workspace objects it
    /// ran are in `entered`, and the open's trace is part of the record of its codeunit (al-testrun `record_trace`
    /// takes it with the first test's; with the trace on no session takes a login another one ran, `coverage_at_rest`),
    /// so a change that reaches such an object selects the codeunit. The company open of a session a test starts runs for that
    /// test only: a call there is the test's.
    ///
    /// A call with only dependency-app routines on its part of the stack, in code that no test's own code started, is
    /// no test's state either: the install baseline with `Company-Initialize`, a step of the test runner around a test
    /// method (`in_runner_step`: the `Permissions Mock` start makes a `PermissionTestHelper` before every method), and
    /// the `GetDatabaseTableTriggerSetup` ask of a table's first write. The ask's part of the stack starts at the ask,
    /// also inside one of the others: a workspace routine below it made the write, not the call.
    #[inline]
    pub(crate) fn note_dotnet(&self) {
        if !self.coverage.impact_on || self.opening_company && !self.background_session {
            return;
        }
        let program = &self.engine.program;
        let platform_started = self.in_install_scope() || self.runner_steps > 0;
        let started = self.events.db_setup_ask.or(platform_started.then_some(0));
        if let Some(from) = started
            && self.frames[from..]
                .iter()
                .all(|&o| program.apps[program.objects[o].app as usize].dependency)
        {
            return;
        }
        if let Some(t) = self.coverage.impact.borrow_mut().as_mut() {
            t.dotnet = true;
        }
    }

    #[inline]
    pub(crate) fn note_page(&self, page: usize) {
        if !self.coverage.impact_on {
            return;
        }
        if let Some(t) = self.coverage.impact.borrow_mut().as_mut() {
            t.pages.insert(page as u32);
        }
    }

    #[inline]
    pub(crate) fn note_enum(&self, id: u32) {
        if !self.coverage.impact_on {
            return;
        }
        if let Some(t) = self.coverage.impact.borrow_mut().as_mut() {
            t.enums.insert(id);
        }
    }

    #[inline]
    pub(crate) fn note_report(&self, report: usize) {
        if !self.coverage.impact_on {
            return;
        }
        if let Some(t) = self.coverage.impact.borrow_mut().as_mut() {
            t.reports.insert(report as u32);
        }
    }
}
