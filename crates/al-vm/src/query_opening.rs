//! What `Query.Open` and the saves of a query do before the rows: the trigger OnBeforeOpen, and BC's error over a virtual
//! table.
//!
//! Which tables are virtual is a fact of the platform table registry (`al_builtins::platform::computed_by_bc`). The error
//! comes after the trigger OnBeforeOpen ran. `Query.Open` of the Field table with one data item and no trigger is pinned by
//! corpus:"RFR Relation Readers Tests"/Query_OverFieldTable_OpenAndRead; the other tables and shapes run under the
//! assumption `query-over-virtual-table`. In setup code only the triggers of an install codeunit were measured, with what
//! they call or raise: code of an install that starts elsewhere (a subscriber with no install trigger below it),
//! company-open code and test runner code keep their rows, and only a query over Field raises there.
//!
//! Every save (`SaveAsXml`, `SaveAsCsv`, `SaveAsJson` on a variable, and the static forms) runs the trigger too, and the
//! trigger's filters apply to the file and its error ends the save (assumption `query-save-runs-before-open`). A save over a
//! virtual table writes the file of a query without rows, then ends with the error: No when the result is used, else the
//! error. The Read permission is checked after the trigger and that error; a denied SaveAsCsv ends the same way. A save
//! of a query with the trigger and without Execute on it runs no trigger and ends as the runner always did: BC's answer
//! there depends on earlier use of the query (issue #11841).
//! A save that succeeds on an open query leaves it without rows (assumption `query-save-ends-open-rows`).
//!
//! Entry points: `refuse_open_over_virtual_table`, `query_save_read`, `query_save_answer`,
//! `static_save_variable`.

use crate::Session;
use crate::platform::relation_field_no_readers::FIELD_TABLE;
use crate::queries::{Qs, QueryReader};
use crate::query_join::{QueryRows, RowSettings, assume_outer_join_rule};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, unsupported};
use al_builtins::query_run::QueryRow;
use al_builtins::value::{QueryState, Value};
use al_ir as ir;
use std::cell::RefCell;
use std::rc::Rc;

/// What a save writes: the rows, the row cap, and the error the save ends with when BC raises on it.
pub(crate) struct SaveRead {
    pub(crate) rows: Vec<QueryRow>,
    pub(crate) top: i32,
    pub(crate) failed: Option<Signal>,
}

impl Session {
    /// Whether an app's install runs now.
    pub(crate) fn runs_in_an_install(&self) -> bool {
        self.in_install_scope() || self.installing_app().is_some()
    }

    /// Whether code around the tests runs now: the company opens, or a step of the test runner.
    pub(crate) fn runs_around_the_tests(&self) -> bool {
        self.opening_company || self.runner_steps > 0
    }

    /// Whether the running code is code where BC was measured to raise over a virtual table: the test session, and the
    /// triggers of an install codeunit (standalone probes, both parts). A subscriber that runs in an install, the company-open
    /// code and a step of the test runner are not measured.
    fn virtual_table_error_measured_here(&self) -> bool {
        if self.runs_in_an_install() {
            let root = self.frames.first().zip(self.call_stack.first());
            return root.is_some_and(|(&object, frame)| {
                !frame.event && self.engine.program.objects[object].routines[frame.routine].is_trigger
            });
        }
        !self.runs_around_the_tests()
    }

    /// Whether a data item of the query `def` is a virtual table.
    pub(crate) fn over_virtual_table(&self, def: &ir::Query) -> bool {
        let objects = &self.engine.program.objects;
        let virtual_item = |i: &ir::QueryItem| objects[i.table].id.is_some_and(al_builtins::platform::computed_by_bc);
        def.items.iter().any(virtual_item)
    }

    /// The error of `Query.Open` of the query variable `qs`, when a data item of its definition `def` is a virtual table.
    /// Code around the tests that is not measured keeps its rows; over Field no query ever opened there, so it raises.
    pub(crate) fn refuse_open_over_virtual_table(&self, def: &ir::Query, qs: &Qs) -> Result<(), Signal> {
        let (object, top) = (qs.borrow().object as usize, qs.borrow().top);
        let objects = &self.engine.program.objects;
        let over_field = def.items.iter().any(|i| objects[i.table].id == Some(FIELD_TABLE));
        if !over_field && !self.virtual_table_error_measured_here() {
            return Ok(());
        }
        if !self.over_virtual_table(def) {
            return Ok(());
        }
        // The pinned shape: one Field data item, plain columns, no row cap, no trigger, in the test session.
        let pinned = !self.runs_in_an_install()
            && !self.runs_around_the_tests()
            && matches!(def.items.as_slice(), [item] if objects[item.table].id == Some(FIELD_TABLE))
            && def.columns.iter().all(|c| c.method.is_none())
            && def.top == 0
            && top.is_none()
            && !objects[object].routines.iter().any(|r| r.is_trigger)
            && objects[object]
                .properties
                .iter()
                .all(|(n, v)| n.eq_ignore_ascii_case("QueryType") && v.trim().eq_ignore_ascii_case("Normal"));
        if !pinned {
            assume(Assumption::QueryOverVirtualTable);
        }
        Err(crate::transactions::al_error_code(
            "A query cannot be based on a virtual table. Please contact your system administrator.",
            "DB:Ok",
        ))
    }

    /// The query variable a static save of query object `object` reads: a new one, with no filters.
    pub(crate) fn static_save_variable(object: usize) -> Qs {
        Rc::new(RefCell::new(QueryState::new(object as u32)))
    }

    /// The end of a permission check of a save that denies it and is not a measured one: a variable raises the error, a
    /// static save is refused.
    fn query_save_denied(run: QueryReader, checked: Result<(), Signal>) -> Result<(), Signal> {
        match checked {
            Err(Signal::Error(_)) if run.static_save => unsupported(
                "a static Query.SaveAsCsv or Query.SaveAsXml of a query the permission set denies (its error is not pinned)",
            ),
            other => other,
        }
    }

    /// The Execute check of a save of a query with OnBeforeOpen, before the trigger. Without Execute BC's answer depends on
    /// whether the query was used earlier in the session (issue #11841), so no trigger runs and the save ends as above.
    fn query_save_execute(&mut self, run: QueryReader) -> Result<(), Signal> {
        let trigger = self.engine.program.objects[run.object]
            .routines
            .iter()
            .any(|r| r.is_trigger);
        if !trigger || !self.permission_checks() {
            return Ok(());
        }
        let checked = self.permission_gate_execute(run.object);
        Self::query_save_denied(run, checked)
    }

    /// The read check of a save, after the trigger and the virtual-table error: a denied SaveAsCsv, of a variable or static,
    /// ends as a save whose trigger raised (measured for an own table and a trigger that changes nothing). A denied SaveAsXml
    /// or SaveAsJson, and a query without Execute, keep the runner's answer: a variable raises, a static save is refused.
    fn query_save_gate(&mut self, run: QueryReader, def: &ir::Query, csv: bool) -> Result<Option<Signal>, Signal> {
        match self.query_read_gate(run, def) {
            Err(Signal::Error(denied)) if csv && denied.code == "DB:ClientReadDenied" => {
                assume(Assumption::QuerySaveRunsBeforeOpen);
                Ok(Some(Signal::Error(denied)))
            }
            checked => Self::query_save_denied(run, checked).map(|()| None),
        }
    }

    /// Runs the trigger OnBeforeOpen on `qs` and reads the rows its filters leave; `csv`: the save is a SaveAsCsv.
    pub(crate) fn query_save_read(
        &mut self,
        run: QueryReader,
        def: &ir::Query,
        qs: &Qs,
        csv: bool,
    ) -> Result<SaveRead, Signal> {
        let object = qs.borrow().object as usize;
        self.query_save_execute(run)?;
        // An error of the trigger ends the save as the virtual-table error does: the start of the file, then No or the error.
        let trigger = match self.query_before_open(object, qs) {
            Err(other) if !matches!(other, Signal::Error(_)) => return Err(other),
            done => done,
        };
        if !matches!(trigger, Ok(false)) {
            assume(Assumption::QuerySaveRunsBeforeOpen);
        }
        let top = qs.borrow().top.unwrap_or(def.top);
        let raised = trigger.and_then(|_| {
            self.refuse_open_over_virtual_table(def, qs)
                .inspect_err(|_| assume(Assumption::QueryOverVirtualTable))
        });
        let failed = match raised {
            Ok(()) => self.query_save_gate(run, def, csv)?,
            Err(e) => Some(e),
        };
        if let Some(e) = failed {
            return Ok(SaveRead {
                rows: Vec::new(),
                top,
                failed: Some(e),
            });
        }
        let settings = RowSettings::of(def, &qs.borrow());
        let (QueryRows { rows, differs_from }, _) = self.query_rows_allowed(def, &settings)?;
        if differs_from.is_some() {
            assume_outer_join_rule();
        }
        // Only an open query has rows to lose; a static save reads a variable of its own.
        if let Some(open) = qs.borrow_mut().run.as_mut() {
            open.ended_by_save = true;
            open.current = None;
            open.rows.clear();
            open.next = 0;
        }
        Ok(SaveRead {
            rows,
            top,
            failed: None,
        })
    }

    /// The answer of a save after its file is written: Yes; or, for a save BC raises on, No when the result is used and
    /// the error when it is not.
    pub(crate) fn query_save_answer(&mut self, failed: Option<Signal>) -> Result<Value, Signal> {
        match failed {
            None => Ok(Value::Boolean(true)),
            Some(Signal::Error(e)) if self.ret_used => {
                self.set_last_error_of_builtin(*e);
                Ok(Value::Boolean(false))
            }
            Some(e) => Err(e),
        }
    }
}
