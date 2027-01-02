//! `Open` on a query variable that is open and was read from. Entry point: `query_open_started`.
//!
//! - After a filter changed since the last `Open` it runs again with the new filters
//!   (corpus:"LT PnA Q OpenRead"/SetRangeAndOpenAfterRead, corpus:"LT PnA Q OpenRead"/CloseSetRangeReopen).
//! - After the last row it runs again (corpus:"LT Query Read To End"/SetRange_AfterLastRow_ThenOpenAndRead,
//!   corpus:"LT Query Read To End"/SetFilter_AfterLastRow_ThenOpenAndRead, corpus:"LT Query Read To End"/Open_Twice_AfterLastRow).
//!   A save that succeeded ended the rows, so an `Open` after it runs again too (assumption `query-save-ends-open-rows`).
//! - While rows are left it starts over: the query is as after a first `Open`, and every call after it takes the path it
//!   takes then. Measured right after that second `Open`: Read, a column read, a third Open, Close, SetFilter and Open
//!   (codeunit "QRY Reopen Rows Left Tests"), SetRange and Open
//!   (corpus:"LT Query Closed After Last Row"/Query_RowsLeft_OpenAgainAndSetRange). The pinned shapes (`rows_left_pinned`) run
//!   clean, those only the open probe measures (`rows_left_probed`) on assumption `query-reopen-rows-left`, any other refuses.
//!   Once the probe is pinned, `rows_left_pinned` goes, with `QueryState::plain_variable`, `QueryRun::opened_at` and `read_at`.

use crate::Session;
use crate::state::TxWriteKind;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, unsupported};
use al_builtins::query_column_filter::{ColumnFilterCall, ColumnFilterState};
use al_builtins::query_run::{QueryOpenedAt, QueryRun};
use al_builtins::value::{QueryState, RtType};
use al_ir as ir;
use std::cell::RefCell;

/// An `Open` that starts a query over while rows are left: the store's change counter, the ended transactions and
/// the errors AL code had caught when it began, which its OnBeforeOpen trigger must leave as they were.
#[derive(Clone, Copy)]
pub(crate) struct RowsLeft {
    changes: u64,
    ended: u64,
    caught_errors: u64,
}

impl Session {
    /// What `QueryRun::opened_at` keeps of an `Open` that runs now.
    pub(crate) fn query_opened_at(&self) -> QueryOpenedAt {
        QueryOpenedAt {
            log: self.tx.write_log_mark(),
            test_method: self.pages.test_methods_started,
            changes: self.store.change_counter(),
            caught_errors: self.caught_errors(),
        }
    }

    /// The part of `Open` before OnBeforeOpen, on a query that may be open. `Some` when it starts the query over while rows
    /// are left: the old run then stays until the trigger has ended, so `refuse_in_reopening_trigger` sees it.
    pub(crate) fn query_open_started(
        &self,
        def: &ir::Query,
        qs: &RefCell<QueryState>,
    ) -> Result<Option<RowsLeft>, Signal> {
        let over = match qs.borrow().run.as_ref().filter(|r| r.started) {
            None => return Ok(None),
            Some(run) => {
                if run.ended_by_save {
                    assume(Assumption::QuerySaveEndsOpenRows);
                }
                qs.borrow().changed_while_open || (run.current.is_none() && run.next >= run.rows.len())
            }
        };
        if over {
            qs.borrow_mut().run = None;
            return Ok(None);
        }
        if !self.rows_left_pinned(def, &qs.borrow()) {
            if !self.rows_left_probed(def, &qs.borrow()) {
                return unsupported("Open on a query that is already open and was read from (not pinned)");
            }
            assume(Assumption::QueryReopenRowsLeft);
        }
        if let Some(run) = qs.borrow_mut().run.as_mut() {
            run.reopening = true;
        }
        Ok(Some(RowsLeft {
            changes: self.store.change_counter(),
            ended: self.tx.ended,
            caught_errors: self.caught_errors(),
        }))
    }

    /// OnBeforeOpen runs again at the second `Open` (corpus:"QRY Reopen Rows Left Tests"/OnBeforeOpen_RowsLeft_Reopen); the
    /// one pinned changes a variable of the query, and the probe has ones that call SetRange, SetFilter or TopNumberOfRows with
    /// a value. One that calls another method of the query refuses here. A column read raises instead, and
    /// `reopening_trigger_ended` refuses after the trigger. A save runs the trigger on an open query too: that is
    /// `query_opening`.
    pub(crate) fn refuse_in_reopening_trigger(q: &QueryState, what: &str) -> Result<(), Signal> {
        if q.in_before_open && q.run.as_ref().is_some_and(|r| r.reopening) {
            if matches!(what, "SetRange" | "SetFilter" | "TopNumberOfRows") {
                assume(Assumption::QueryReopenRowsLeft);
                return Ok(());
            }
            return unsupported(format!(
                "{what} inside OnBeforeOpen of a query opened again while rows were left (not pinned)"
            ));
        }
        Ok(())
    }

    /// OnBeforeOpen has ended with `result`: at a second `Open` while rows are left, one that raised or caught an error, wrote,
    /// or ended the transaction refuses.
    pub(crate) fn reopening_trigger_ended<T>(
        &self,
        rows_left: Option<RowsLeft>,
        result: &Result<T, Signal>,
    ) -> Result<(), Signal> {
        let (Some(began), Ok(_) | Err(Signal::Error(_))) = (rows_left, result) else {
            return Ok(());
        };
        let changed = began.changes != self.store.change_counter()
            || began.ended != self.tx.ended
            || began.caught_errors != self.caught_errors();
        if changed || result.is_err() {
            return unsupported(
                "OnBeforeOpen of a query opened again while rows were left raised or caught an error, wrote or ended the transaction (not pinned)",
            );
        }
        Ok(())
    }

    /// Whether the open probe (assumption `query-reopen-rows-left`) measures every fact of a second `Open` while rows are left.
    /// It found no write, transaction end, filter, row limit, variable or caller that changes the result, so only the facts
    /// without a cell refuse: a caller of another object kind, a query property or column type it does not have, and a platform
    /// table other than Record Link or a table with a TableType.
    fn rows_left_probed(&self, def: &ir::Query, q: &QueryState) -> bool {
        use ir::ObjKind::{Codeunit, Page, Report, Table, XmlPort};
        const RECORD_LINK: u32 = 2_000_000_068;
        let objects = &self.engine.program.objects;
        let named = |n: &str, names: &[&str]| names.iter().any(|x| n.eq_ignore_ascii_case(x));
        let caller = (self.frames.last())
            .is_some_and(|&o| matches!(objects[o].kind, Codeunit | Page | Report | Table | XmlPort));
        let query = objects[q.object as usize].properties.iter().all(|(n, v)| {
            if n.eq_ignore_ascii_case("QueryType") {
                return named(v.trim(), &["Normal", "API"]);
            }
            const ROWS: [&str; 4] = ["TopNumberOfRows", "OrderBy", "DataAccessIntent", "ReadState"];
            const API: [&str; 5] = ["APIPublisher", "APIGroup", "APIVersion", "EntityName", "EntitySetName"];
            const TEXTS: [&str; 5] = ["Caption", "Description", "UsageCategory", "AboutTitle", "AboutText"];
            const RIGHTS: [&str; 4] = ["Access", "Permissions", "InherentPermissions", "InherentEntitlements"];
            [&ROWS[..], &API, &TEXTS, &RIGHTS].iter().any(|names| named(n, names))
        });
        let items = def.items.iter().all(|i| {
            let table = objects[i.table]
                .id
                .is_some_and(|id| id < 2_000_000_000 || id == RECORD_LINK)
                && matches!(
                    self.engine.object_facts[i.table].table_type,
                    None | Some(ir::TableType::Normal)
                );
            let known = |p: &String| match i.parent {
                Some(_) => named(p, &["DataItemLink", "SqlJoinType", "DataItemTableFilter"]),
                None => named(p, &["DataItemTableFilter"]),
            };
            table && i.properties.iter().all(known)
        });
        let columns = def.columns.iter().all(|c| {
            use RtType as T;
            let ty = matches!(
                c.ty,
                T::Integer | T::BigInteger | T::Decimal | T::Boolean | T::Code(_) | T::Text(_)
            ) || matches!(
                c.ty,
                T::Date | T::Time | T::DateTime | T::Duration | T::DateFormula | T::Guid
            ) || matches!(c.ty, T::Option(_) | T::Enum(_));
            ty && c
                .properties
                .iter()
                .all(|p| named(p, &["Method", "ColumnFilter", "Caption", "ReverseSign", "Description"]))
        });
        caller && query && items && columns
    }

    /// Whether a second `Open` while rows are left is one of the pinned shapes, each fact with the cell that has it.
    fn rows_left_pinned(&self, def: &ir::Query, q: &QueryState) -> bool {
        let Some(run) = &q.run else {
            return false;
        };
        // One row read or more (corpus:"QRY Reopen Rows Left Tests"/TwoRowsRead_OpenStatement_ThenReadAll has two), and one
        // left. After the last row, before the Read that returns false, nothing is measured.
        let rows = run.current.is_some() && run.next < run.rows.len() && !run.saved_as;
        // A local, a global or a `var` parameter (corpus:"W7 Query Lifecycle"/TryOpen) of a codeunit, also in its
        // TryFunction; not that of a page background task.
        let caller = (self.frames.last())
            .is_some_and(|&o| self.engine.program.objects[o].kind == ir::ObjKind::Codeunit)
            && self.pages.bg_worker.is_none();
        rows && caller
            && q.plain_variable
            && q.top.is_none()
            && q.security_filtering.is_none()
            && Self::reopen_filters_measured(def, q)
            && self.reopen_query_measured(def, q.object as usize)
            && self.reopen_store_measured(def, run)
    }

    /// No filter, or one SetFilter on a filter element
    /// (corpus:"QRY Reopen Rows Left Tests"/SumQuery_FilterBeforeOpen_ReopenAndRead).
    fn reopen_filters_measured(def: &ir::Query, q: &QueryState) -> bool {
        match &q.filters[..] {
            [] => true,
            [(col, ColumnFilterState::Set(_, ColumnFilterCall::SetFilter))] => def.columns[*col].filter_element,
            _ => false,
        }
    }

    /// The query object: no property but `QueryType = Normal` (corpus:query:"W7 Q Plain" sets none), one dataitem without a
    /// property over a table of the company that no app extends, and columns and filter elements over stored fields without
    /// a property, of the types of corpus:query:"LT XpT Q Items" and corpus:query:"W7 Q Plain"; or one such column and one
    /// `Method = Sum` over an Integer (corpus:query:"QRY Reopen Sum").
    fn reopen_query_measured(&self, def: &ir::Query, object: usize) -> bool {
        let objects = &self.engine.program.objects;
        let normal =
            |(n, v): &(String, String)| n.eq_ignore_ascii_case("QueryType") && v.trim().eq_ignore_ascii_case("Normal");
        let [item] = &def.items[..] else {
            return false;
        };
        let source = &objects[item.table];
        let Some(table) = source.table.as_ref() else {
            return false;
        };
        // The numbers from 2,000,000,000 are the platform's tables.
        let plain_table = table.per_company
            && table.extensions.is_empty()
            && source.id.is_some_and(|id| id < 2_000_000_000)
            && !source
                .properties
                .iter()
                .any(|(n, _)| n.eq_ignore_ascii_case("TableType"));
        let stored = |c: &ir::QueryColumn| c.field.is_some_and(|f| table.fields[f].stored);
        let plain = |c: &ir::QueryColumn| {
            let ty = matches!(
                c.ty,
                RtType::Integer | RtType::Code(_) | RtType::Text(_) | RtType::Decimal | RtType::Boolean
            );
            ty && stored(c) && c.method.is_none() && c.properties.is_empty()
        };
        let sum = |c: &ir::QueryColumn| {
            let only_method = c.properties.iter().all(|p| p.eq_ignore_ascii_case("Method"));
            let integer = c.field.is_some_and(|f| table.fields[f].ty == RtType::Integer);
            matches!(c.method, Some(ir::QueryMethod::Sum)) && stored(c) && integer && only_method && !c.filter_element
        };
        let sums = def.columns.iter().filter(|c| sum(c)).count();
        let columns = def.columns.iter().filter(|c| !c.filter_element).count();
        objects[object].properties.iter().all(normal)
            && def.order_by.is_empty()
            && def.top == 0
            && item.properties.is_empty()
            && plain_table
            && def.columns.iter().all(|c| plain(c) || sum(c))
            && (sums == 0 || (sums == 1 && columns == 2))
    }

    /// Since the first `Open`, which the same test method ran, no transaction ended, AL code caught no error, and nothing was
    /// written; or, after the last Read, one Record Insert into the table of a query without a Sum
    /// (corpus:"QRY Reopen Rows Left Tests"/RowsLeft_WriteThenOpen_ThenReadAll).
    fn reopen_store_measured(&self, def: &ir::Query, run: &QueryRun) -> bool {
        let opened = &run.opened_at;
        if opened.test_method != self.pages.test_methods_started
            || opened.caught_errors != self.caught_errors()
            || opened.changes != run.read_at
        {
            return false;
        }
        let Some(writes) = self.tx.writes_since(opened.log) else {
            return false;
        };
        let now = self.store.change_counter();
        if now == run.read_at {
            return true;
        }
        let table = self.engine.tables[def.items[0].table].as_ref().map(|t| t.object);
        def.columns.iter().all(|c| c.method.is_none())
            && writes.last().is_some_and(|w| {
                w.kind == TxWriteKind::Insert
                    && Some(w.table) == table
                    && w.company.is_none()
                    && (w.before, w.after) == (run.read_at, now)
            })
    }
}
