//! Query objects: `Open`, `Read`, `Close`, filters on columns, joins, grouping and aggregation.
//!
//! A query is executed as the SQL statement BC compiles it to: a nested-loop join over the
//! dataitems (every dataitem scanned through the store, ADR-003), the filters applied as WHERE
//! conditions, grouping by the non-aggregated columns when an aggregated column is present, the
//! filters on aggregated columns applied to the groups (HAVING), then the sort and the row cap.
//! Every behaviour is pinned by a corpus test cited at the code or is refused with
//! `Signal::Unsupported`; the open questions are in docs/probes-needed.md.
//!
//! Query objects: Open, Read, column values, SaveAs. Entry points: `query_op`, `query_column`. An `Open` on a query that is
//! open: `query_reopen`.

use std::borrow::Cow;

use crate::Session;
use crate::query_getter_pins;
use crate::query_group_key::{ScanKeys, group_columns};
use crate::query_opening::SaveRead;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::collation;
use al_builtins::describe::Describe;
use al_builtins::filter::{FieldFilter, FilterExpr, all_match_on};
use al_builtins::native::{AlError, Signal, text_of, unsupported};
use al_builtins::ops;
use al_builtins::query_column_filter::{ColumnFilterCall, ColumnFilterState};
use al_builtins::query_run::{QueryRow, QueryRun};
use al_builtins::stream_borrowed::{Route, unmarked_behind_bytes, write_routed};
use al_builtins::value::{QueryState, RtType, Value};
use al_data::TableDef;
use al_ir as ir;
use rust_decimal::Decimal;
use std::cell::RefCell;
use std::cmp::Ordering;
use std::collections::HashSet;
use std::rc::Rc;
use std::sync::Arc;

pub(crate) type Qs = Rc<RefCell<QueryState>>;
/// One row of each dataitem's table, in dataitem order.
type JoinedRow = Vec<Vec<Value>>;
/// (table object, version) of each table a query reads.
type Stamps = Vec<(u32, u64)>;

/// `ColumnNo`: the FNV-1a 32 hash of the column's name in UTF-16LE, read as a signed 32-bit
/// number, without its sign (corpus:"LT PnA Q Filters"/ColumnNo_Plain for
/// four columns and a filter element, corpus:"LT PnA Q Filters"/ColumnNo_Aggregated for seven aggregated columns). The one hash whose
/// absolute value does not fit (`i32::MIN`) is not pinned and is refused.
fn column_no(name: &str) -> Result<i32, Signal> {
    let mut h: u32 = 0x811c_9dc5;
    for b in name.encode_utf16().flat_map(u16::to_le_bytes) {
        h = (h ^ u32::from(b)).wrapping_mul(0x0100_0193);
    }
    match (h as i32).checked_abs() {
        Some(n) => Ok(n),
        None => unsupported(format!(
            "ColumnNo of column {name}: its hash is -2147483648 (not pinned)"
        )),
    }
}

fn arg_col(args: &[Value], i: usize) -> Result<usize, Signal> {
    match args.get(i) {
        Some(Value::Integer(p)) => Ok(*p as usize),
        other => unsupported(format!("column argument {}", other.describe())),
    }
}

/// The state `filters` holds for column `col`.
fn column_state(filters: &[(usize, ColumnFilterState)], col: usize) -> Option<&ColumnFilterState> {
    filters.iter().find(|(c, _)| *c == col).map(|(_, s)| s)
}

/// The kinds of query whose static ColumnFilters are measured (`Session::column_filter_shape`).
#[derive(Clone, Copy, PartialEq)]
enum ColumnFilterShape {
    /// Codeunit 75102: `const` on a Code column (corpus:query:"LT QCF Column Const").
    Code,
    /// Codeunit 75102: `filter` on an Integer column, then `const` on an Integer filter() element
    /// (corpus:query:"LT QCF Column Expr").
    ColumnAndElement,
    /// Codeunit 75102: `filter` on a Count column (corpus:query:"LT QCF Count Filter").
    Count,
    /// Assumption `query-column-filter-removal`: the queries only corpus PR 2645 measures.
    Assumed,
}

/// Marks a read of the rows of `run` when the filters they were read with rest on the assumption. The removal may have run
/// in an earlier test (a SingleInstance codeunit keeps the query).
fn mark_removal(run: Option<&QueryRun>) {
    if run.is_some_and(|r| r.removal_assumed) {
        assume_column_filter_removal();
    }
}

fn assume_column_filter_removal() {
    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::QueryColumnFilterRemoval);
}

/// The order of two Text or Code values of a query, by the database collation, without their trailing spaces
/// (assumption `query-text-trailing-blanks`).
fn query_text_order(a: &str, b: &str) -> Result<Ordering, Signal> {
    let compare = |a, b| {
        collation::compare(a, b).map_err(|_| {
            Signal::unsupported("sorting or grouping text with characters whose database collation order is not pinned")
        })
    };
    let (x, y) = (
        collation::without_trailing_blanks(a),
        collation::without_trailing_blanks(b),
    );
    if (x, y) == (a, b) {
        return compare(a, b);
    }
    let order = compare(x, y)?;
    if compare(a, b)? != order {
        assume(Assumption::QueryTextTrailingBlanks);
    }
    Ok(order)
}

/// Compares two sort keys: the first `dirs.len()` entries in the given directions, the rest
/// ascending. Two values that do not compare refuse (al-runner issue 7644: they counted as equal).
fn key_cmp(a: &[Value], b: &[Value], dirs: &[bool]) -> Result<Ordering, Signal> {
    for (i, (x, y)) in a.iter().zip(b).enumerate() {
        // Text sorts and groups by the database collation (case sensitive), not by code point
        // (corpus:"Probe Query Contracts"/Query_OrderByText_UsesTheDatabaseCollation_NotOrdinalOrder).
        let o = match (text_of(x), text_of(y)) {
            (Some(s), Some(t)) if matches!(x, Value::Text(_) | Value::Code(_)) => query_text_order(&s, &t)?,
            _ => match ops::compare(x, y) {
                Ok(o) => o,
                Err(e @ Signal::Unsupported(_)) => return Err(e),
                Err(_) => {
                    return unsupported(format!(
                        "sorting or grouping a query by {} and {} (not pinned)",
                        x.describe(),
                        y.describe()
                    ));
                }
            },
        };
        let o = if dirs.get(i).copied().unwrap_or(true) {
            o
        } else {
            o.reverse()
        };
        if o != Ordering::Equal {
            return Ok(o);
        }
    }
    Ok(Ordering::Equal)
}

/// Sorts `items` by the sort key `key` gives ([`key_cmp`]); the first comparison that refuses is the answer.
fn sort_by_key<T>(items: &mut [T], key: impl Fn(&T) -> &[Value], dirs: &[bool]) -> Result<(), Signal> {
    let mut refused = None;
    items.sort_by(|a, b| {
        key_cmp(key(a), key(b), dirs).unwrap_or_else(|e| {
            refused.get_or_insert(e);
            Ordering::Equal
        })
    });
    refused.map_or(Ok(()), Err)
}

fn negate(v: Value) -> Result<Value, Signal> {
    Ok(match v {
        Value::Decimal(d) => Value::Decimal(-d),
        Value::Integer(i) => Value::Integer(-i),
        Value::BigInteger(i) => Value::BigInteger(-i),
        other => return unsupported(format!("ReverseSign on {}", other.describe())),
    })
}

/// The filters of one execution, split by where they apply.
struct Plan {
    /// WHERE filters on stored fields, per dataitem.
    scan: Vec<Vec<FieldFilter>>,
    /// Flow filters (`filter()` elements over FlowFilter fields), per dataitem.
    flow: Vec<Vec<FieldFilter>>,
    /// Filters on non-aggregated FlowField columns, checked on the projected value.
    post: Vec<(usize, FilterExpr)>,
    /// Filters on aggregated columns, checked on the group.
    having: Vec<(usize, FilterExpr)>,
    /// Filters on stored fields of a left-outer-joined dataitem: (dataitem, field, filter). They
    /// apply after the join, to the values of the joined row, which for an unmatched parent are the
    /// defaults (corpus:"Probe Query Outer Desc SaveAs":
    /// a filter drops the unmatched parents unless it admits 0).
    outer: Vec<(usize, usize, FilterExpr)>,
    /// Filters on group columns that act on the value a group returns (`filters_group_value`).
    group_values: GroupValueFilters,
    /// The whole group keys `group_values.scan` lets through, where one dataitem holds the key.
    keys: Option<ScanKeys>,
    measured: MeasuredJoin,
}

/// The two rules of assumption `query-outer-join-column-filter` that a run of a query applies (`Session::measured_join`).
#[derive(Default)]
struct MeasuredJoin {
    /// The dataitems whose left outer join stays outer under a filter on them: a row without a match meets the filter with
    /// the type's default.
    kept_outer: Vec<usize>,
    /// A filter on the parent of a right or full outer join: a row without a parent never passes.
    orphans_never_pass: bool,
}

/// The column types whose default value assumption `query-outer-join-column-filter` measures against a filter. A Date is left
/// out (BC refuses a Date literal in a ColumnFilter at run time), as is every other type.
fn join_filter_type_measured(ty: &RtType) -> bool {
    matches!(
        ty,
        RtType::Code(_) | RtType::Text(_) | RtType::Integer | RtType::Boolean | RtType::Option(_) | RtType::Enum(_)
    )
}

/// The filters of `filters_group_value`, each checked the way a row filter at its place is: as a store's scan reads a
/// record (`scan`, which `Session::admit_passing_values` also turns into a condition of that scan), or as `Plan::outer`
/// reads a joined row (`outer`). Both index into `sources`.
#[derive(Default)]
struct GroupValueFilters {
    /// (query column, dataitem, field)
    sources: Vec<(usize, usize, usize)>,
    scan: Vec<FieldFilter>,
    outer: Vec<(usize, FilterExpr)>,
}

impl GroupValueFilters {
    /// Whether these values, one for each of `sources`, pass every filter.
    fn pass(&self, values: &[Value]) -> Result<bool, Signal> {
        Ok(all_match_on(&self.scan, values, true)? && columns_pass(&self.outer, values)?)
    }
}

/// The row of a dataitem with no match under a left outer join.
const NO_MATCH: Vec<Value> = Vec::new();

/// The query object a run reads, and whether a static `Query.SaveAsCsv` or `Query.SaveAsXml` runs it (`Session::query_rows`).
#[derive(Clone, Copy)]
pub(crate) struct QueryReader {
    pub(crate) object: usize,
    pub(crate) static_save: bool,
}

impl QueryReader {
    fn instance(object: usize) -> Self {
        QueryReader {
            object,
            static_save: false,
        }
    }

    fn static_save(object: usize) -> Self {
        QueryReader {
            object,
            static_save: true,
        }
    }
}

/// BC's error for a call OnBeforeOpen may not make on its own query.
fn illegal_in_before_open() -> Signal {
    Signal::Error(Box::new(AlError {
        message: "It is not possible to execute the current query from within the 'OnBeforeOpen' trigger.".into(),
        code: "QueryIllegalCallInTrigger".into(),
        ..Default::default()
    }))
}

impl Session {
    /// An instance of query `object` whose hidden `__query` slot holds `q`, so a procedure's
    /// unqualified `SetRange` and the like act on the query the caller holds
    /// (corpus:"QDB Table Filter Tests"/PrecompiledQuery_SetSourceFilter_NoThrow, corpus:"QDB Table Filter Tests"/PrecompiledQuery_AppliesEveryConditionOfItsTableFilter, corpus:"QDB Table Filter Tests"/PrecompiledQuery_NoQualifyingRow_ReadsOneRowSummingZero).
    pub(crate) fn query_instance(
        &mut self,
        object: usize,
        q: std::rc::Rc<std::cell::RefCell<al_builtins::value::QueryState>>,
    ) -> std::rc::Rc<std::cell::RefCell<al_builtins::value::Instance>> {
        if let Some(inst) = q.borrow().instance.clone() {
            return inst;
        }
        // Made once per query variable: its variables live as long as it does (`Clear` makes a new
        // state without an instance). The hidden slot points back at the state.
        let inst = self.instance(object);
        if let Some(slot) = self.engine.program.objects[object].rec_slot {
            inst.borrow_mut().globals[slot] = Value::Query(q.clone());
        }
        q.borrow_mut().instance = Some(inst.clone());
        inst
    }

    /// Runs the trigger OnBeforeOpen of query object `object`, when it has one, on the query variable `qs`; `true` when it
    /// ran.
    pub(crate) fn query_before_open(&mut self, object: usize, qs: &Qs) -> Result<bool, Signal> {
        let engine = self.engine.clone();
        let Some(ri) = engine.program.objects[object]
            .routines
            .iter()
            .position(|r| r.is_trigger && r.name.eq_ignore_ascii_case("OnBeforeOpen"))
        else {
            return Ok(false);
        };
        let inst = self.query_instance(object, qs.clone());
        qs.borrow_mut().in_before_open = true;
        let r = self.call(object, ri, inst, Vec::new());
        qs.borrow_mut().in_before_open = false;
        r.map(|_| true)
    }

    pub(crate) fn query_op(
        &mut self,
        method: &str,
        recv: Option<&mut Value>,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        self.note_other_tx_call();
        if method == "SaveAsCsvStatic" {
            return self.query_save_csv_static(args);
        }
        if method == "SaveAsXmlStatic" {
            return self.query_save_xml_static_op(args);
        }
        let qs: Qs = match recv {
            Some(Value::Query(q)) => q.clone(),
            other => return unsupported(format!("Query.{method} on {}", other.describe())),
        };
        let engine = self.engine.clone();
        let object = qs.borrow().object as usize;
        let def = engine.program.objects[object].query.as_ref().expect("a query object");
        engine.tables.mark(object);
        for a in &def.assumes {
            al_builtins::assumptions::assume(*a);
        }
        if matches!(method, "Open" | "Read" | "SaveAsXml" | "SaveAsJson" | "SaveAsCsv") {
            self.refuse_query_read_while_deferred(def, method)?;
        }
        if qs.borrow().in_before_open {
            let row_limit_read = method == "TopNumberOfRows" && args.is_empty();
            let what = if row_limit_read { "TopNumberOfRows()" } else { method };
            Self::refuse_in_reopening_trigger(&qs.borrow(), what)?;
            match method {
                // CurrQuery.Open and CurrQuery.Close inside OnBeforeOpen raise; the trigger does not run again
                // (corpus:"LT CH Query Leads"/OnBeforeOpen_CallsOpen, corpus:"LT CH Query Leads"/OnBeforeOpen_CallsSaveAsXml, corpus:"LT CH Query Leads"/OnBeforeOpen_CallsClose, OnBeforeOpen_CallsOpen / _CallsClose).
                "Open" | "Close" => {
                    return Err(illegal_in_before_open());
                }
                // SaveAsXml there returns false after writing bytes the corpus only counts
                // (corpus:"LT CH Query Leads"/OnBeforeOpen_CallsSaveAsXml): their content is not pinned.
                "SaveAsXml" | "SaveAsJson" | "SaveAsCsv" => {
                    return unsupported(format!(
                        "CurrQuery.{method} inside OnBeforeOpen (the bytes it writes are not pinned)"
                    ));
                }
                // Read on a query opened for the first time returns false (corpus:"LT CH Query Leads"/OnBeforeOpen_CallsRead); on a query
                // that was open before, it is not pinned.
                "Read" if qs.borrow().run.is_some() || qs.borrow().changed_while_open => {
                    return unsupported(
                        "CurrQuery.Read inside OnBeforeOpen of a query that was already open (not pinned)",
                    );
                }
                _ => {}
            }
        }
        if matches!(method, "SaveAsXml" | "SaveAsJson" | "SaveAsCsv") {
            if let Some(run) = qs.borrow_mut().run.as_mut() {
                run.saved_as = true;
            }
        }
        match method {
            "Open" => {
                // Opening an open query is not an error (corpus:"Probe Query Contracts":
                // Query_StateMisuse_DoesNotThrow); once rows were read: `query_reopen`.
                let rows_left = self.query_open_started(def, &qs)?;
                // `Open` ends the mark that a change before `Close` left.
                if qs.borrow().run.is_none() {
                    qs.borrow_mut().changed_while_open = false;
                }
                // OnBeforeOpen runs inside Open, after the filters set so far, and a filter it sets
                // applies to this read (corpus:"Probe Query Open Variables"/OnBeforeOpen_SeesTheFilters_CanChangeThem_AndKeepsItsVariables).
                let trigger = self.query_before_open(object, &qs);
                self.reopening_trigger_ended(rows_left, &trigger)?;
                if let Err(Signal::Error(_)) = trigger {
                    // An Open that raised leaves the query not open and without the change mark: Read returns false, also
                    // for an open query that was not read and not changed (BC 28.5 probe,
                    // corpus-pr2777:"Query Read After Failed Open"/NoChange_Unread_FailOpen). A failed save does not end it.
                    let mut q = qs.borrow_mut();
                    if q.run.take().is_some() {
                        assume(Assumption::QueryChangeOutlivesClose);
                    }
                    q.changed_while_open = false;
                }
                trigger?;
                self.refuse_open_over_virtual_table(def, &qs)?;
                // Open does not run the query; the first Read does.
                let mut q = qs.borrow_mut();
                q.closed = false;
                q.run = Some(QueryRun::opened(self.query_opened_at()));
                q.changed_while_open = false;
                Ok(Value::Boolean(true))
            }
            "Read" => self.query_read(def, &qs),
            "Close" => {
                let mut q = qs.borrow_mut();
                q.run = None;
                q.closed = true;
                drop(q);
                Ok(Value::Null)
            }
            "SetRange" | "SetFilter" => {
                let col = arg_col(args, 0)?;
                // A filter set after Open and before the first Read is in force when the query runs.
                // After a Read that did not reach the end the filter is set, and the next Read raises until the query is
                // opened again (corpus:"LT F3 Query Range"/SetRange_AfterFirstRead, SetRange_AfterFirstRead;
                // corpus:"LT P131 Query SetRange"/P131_Query_SetFilterAfterRead_ThenReopen, SetFilter).
                // The same after the last Read returned false: the filter is set and the next Read raises
                // (corpus:"LT P131 Query SetRange"/P131_Query_SetRangeAfterLastRead_AndAfterClose, P131_Query_SetRangeAfterLastRead_AndAfterClose).
                if qs.borrow().run.as_ref().is_some_and(|r| r.started) {
                    qs.borrow_mut().metadata_changed();
                }
                let ty = def.columns[col].ty.clone();
                if method == "SetFilter" && unfiltered_blank_expression(&def.columns[col], &qs, col, args) {
                    assume(Assumption::QueryTextTrailingBlanks);
                    return Ok(Value::Null);
                }
                let expr = if method == "SetRange" {
                    match args.get(1) {
                        // `SetRange(Column)` removes the filter.
                        None => None,
                        Some(from) => {
                            let from = ops::convert(from.clone(), &ty)?;
                            let to = match args.get(2) {
                                Some(v) => ops::convert(v.clone(), &ty)?,
                                None => from.clone(),
                            };
                            Some(FilterExpr::Range(Some(from), Some(to)))
                        }
                    }
                } else if text_of(args.get(1).unwrap_or(&Value::Null)).is_some_and(|t| t.is_empty()) && args.len() <= 2
                {
                    // An empty SetFilter clears the filter
                    // (corpus:"Probe Query Contracts"/Query_GetFilters_TextForSingleAndCombinedFilters).
                    None
                } else {
                    let text = crate::filter_text_arg::filter_text(args.get(1));
                    // Only a record's SetFilter is pinned to keep such a placeholder as written (corpus:"W4 Filter Tests"/SetFilterPercent1_WildcardsAroundThePlaceholder_BQ).
                    if args.len() > 2 && al_builtins::filter::placeholder_next_to_wildcard(&text) {
                        return Err(Signal::Unsupported(
                            "Query SetFilter with a placeholder next to a wildcard (not pinned)".into(),
                        ));
                    }
                    let engine = self.engine.clone();
                    let language = al_builtins::format::FormatCtx::language(self);
                    let enums =
                        |id: u32| crate::views::enum_filter_members(&engine.program.objects[id as usize], language);
                    let date_ctx = self.query_date_context();
                    Some(
                        al_builtins::filter::with_date_context(date_ctx, || {
                            al_builtins::filter::parse_filter_both_at_signs_measured(&text, &args[2..], &ty, &enums)
                        })
                        .map_err(|e| Signal::unsupported(format!("SetFilter: {e}")))?,
                    )
                };
                let mut q = qs.borrow_mut();
                q.metadata_changed();
                let before = q.filters.iter().position(|(c, _)| *c == col);
                let before = before.map(|i| q.filters.remove(i).1);
                q.filter_replaced |= before.is_some();
                let call = match (method, &expr, args.len()) {
                    ("SetFilter", Some(_), 3..) => ColumnFilterCall::SetFilterPlaceholders,
                    ("SetFilter", Some(_), _) => ColumnFilterCall::SetFilter,
                    ("SetFilter", None, _) => ColumnFilterCall::SetFilterBlank,
                    (_, None, _) => ColumnFilterCall::SetRangeBlank,
                    (_, Some(_), 2) => ColumnFilterCall::SetRangeValue,
                    _ => ColumnFilterCall::SetRangeFromTo,
                };
                if q.filter_calls.len() <= query_getter_pins::LONGEST {
                    q.filter_calls.push((col, call));
                }
                let state = match expr {
                    Some(e) => Some(ColumnFilterState::Set(e, call)),
                    None => self.column_filter_after_removal(def, col, before, call),
                };
                q.filters.extend(state.map(|s| (col, s)));
                Ok(Value::Null)
            }
            "GetFilter" => self.query_get_filter(def, &qs.borrow(), arg_col(args, 0)?),
            "GetFilters" => {
                // `Caption: filter` pairs joined by `, `
                // (corpus:"Probe Query Contracts"/Query_GetFilters_TextForSingleAndCombinedFilters).
                let q = qs.borrow();
                let mut parts = Vec::new();
                for (c, e) in self.get_filters_list(def, &q)? {
                    let caption = self.column_caption(def, c)?;
                    parts.push(format!("{caption}: {}", self.filter_text(&e)?));
                }
                Ok(Value::Text(parts.join(", ").into()))
            }
            "ColumnName" => Ok(Value::Text(def.columns[arg_col(args, 0)?].name.clone().into())),
            "ColumnCaption" => self
                .column_caption(def, arg_col(args, 0)?)
                .map(|s| Value::Text(s.into())),
            // A hash of the column name, not its position (see `column_no`).
            "ColumnNo" => column_no(&def.columns[arg_col(args, 0)?].name).map(Value::Integer),
            "TopNumberOfRows" => match args.first() {
                None => Ok(Value::Integer(qs.borrow().top.unwrap_or(def.top))),
                // A filter on such a column runs after the join (`Plan::post`); the probe set no top
                // (queries/flowfields-filters/QueryOuterFlowBelowJoin.al:99-281).
                Some(_) if def.columns.iter().any(|c| c.flow_below_join) => unsupported(
                    "TopNumberOfRows on a query with a column over a FlowField of a dataitem below the top dataitem's child (not pinned)",
                ),
                Some(n) => {
                    let n = match n {
                        Value::Integer(n) => *n,
                        other => return unsupported(format!("TopNumberOfRows({})", other.describe())),
                    };
                    if n < 0 {
                        // corpus:"QTP Query Top Property"/MethodNegative_Errors.
                        return Err(Signal::Error(Box::new(AlError {
                            message: "Top number of rows cannot be negative".into(),
                            code: String::new(),
                            call_stack: String::new(),
                            ..Default::default()
                        })));
                    }
                    // On an open query the call raises nothing, the next Read raises the metadata-changed error, and Open
                    // again reads with the new top (corpus:"LT PnA Q OpenRead"/PX_TopNumberOfRows_AroundOpen,
                    // PX_TopNumberOfRows_AroundOpen: after Open, and after a Read that did not reach the end). After the
                    // last row the same (corpus:"LT PnA Q OpenRead" TH_TopAfterEmptyOpen_ThenReopen, TH_TopAfterFullRead_ThenReopen,
                    // TH_TopTwiceWhileOpen_LastValueCounts).
                    let mut q = qs.borrow_mut();
                    q.metadata_changed();
                    q.top = Some(n);
                    Ok(Value::Null)
                }
            },
            "SecurityFiltering" => {
                let members = al_builtins::sysenum::option_members("SecurityFilter").expect("known");
                match args.first() {
                    // corpus:"Test Query Object"/Query_SecurityFiltering_SetIgnored_GetIgnored.
                    Some(Value::Option(i, _)) => {
                        if members[*i as usize].eq_ignore_ascii_case("Validated") {
                            // corpus:"Probe Query Contracts"/Query_SecurityFiltering_DefaultAndValidated
                            return Err(Signal::Error(Box::new(AlError {
                                message: "SECURITYFILTERING cannot be set to \"Validated\" on a Query.".into(),
                                code: "Argument".into(),
                                call_stack: String::new(),
                                ..Default::default()
                            })));
                        }
                        qs.borrow_mut().security_filtering = Some(*i);
                        Ok(Value::Null)
                    }
                    // The default is Filtered (same test).
                    None => {
                        let i = match qs.borrow().security_filtering {
                            Some(i) => i,
                            None => members
                                .iter()
                                .position(|m| m.eq_ignore_ascii_case("Filtered"))
                                .expect("a member") as i32,
                        };
                        Ok(Value::Option(i, members.into()))
                    }
                    Some(other) => unsupported(format!("SecurityFiltering({})", other.describe())),
                }
            }
            "SaveAsXml" | "SaveAsJson" => self.query_save_as(def, &qs, method, args),
            "SaveAsCsv" => self.query_save_csv(QueryReader::instance(object), def, &qs, args),
            other => unsupported(format!("Query.{other}")),
        }
    }

    /// `SaveAsXml(OutStream)` and `SaveAsJson(OutStream)` run the query with the filters set now, whether it is open or not
    /// (corpus:"Probe Query Outer Desc SaveAs"/Query_SaveAsXml_And_SaveAsJson_Output); the bytes are
    /// `query_save_as.rs`.
    fn query_save_as(&mut self, def: &ir::Query, qs: &Qs, method: &str, args: &[Value]) -> Result<Value, Signal> {
        let object = qs.borrow().object as usize;
        self.query_save_as_with(QueryReader::instance(object), def, qs, method, args.first())
    }

    fn query_save_as_with(
        &mut self,
        run: QueryReader,
        def: &ir::Query,
        qs: &Qs,
        method: &str,
        stream: Option<&Value>,
    ) -> Result<Value, Signal> {
        let Some(Value::Library(_, h)) = stream else {
            return unsupported(format!("{method} with {}", stream.describe()));
        };
        al_builtins::stream_copy_cut::used_by_platform(&h.borrow());
        let blob = match &*h.borrow() {
            al_builtins::value::LibraryValue::OutStream(blob, ..) => blob.clone(),
            _ => return unsupported(format!("{method} to something that is not an OutStream")),
        };
        let cols: Vec<usize> = (0..def.columns.len())
            .filter(|&c| !def.columns[c].filter_element)
            .collect();
        let columns: Vec<(&str, &RtType)> = cols
            .iter()
            .map(|&c| (def.columns[c].name.as_str(), &def.columns[c].ty))
            .collect();
        let SaveRead { rows, top, failed } = self.query_save_read(run, def, qs, false)?;
        let rows: Vec<Vec<&Value>> = rows
            .iter()
            .take(if top > 0 { top as usize } else { usize::MAX })
            .map(|r: &QueryRow| cols.iter().map(|&c| &r.columns[c]).collect())
            .collect();
        let mut bytes = crate::query_save_as::render(method, &columns, &rows, method == "SaveAsJson")?;
        if failed.is_some() && method == "SaveAsJson" {
            // A JSON save that raises holds the opening bracket only, 1 byte.
            bytes.truncate(1);
        }
        let route = if method == "SaveAsJson" {
            Route::Unmeasured
        } else {
            Route::Stays
        };
        let bytes = match route {
            Route::Stays => unmarked_behind_bytes(&blob, &bytes),
            _ => &bytes,
        };
        write_routed(&blob, bytes, route);
        self.query_save_answer(failed)
    }

    /// The query object of a static `Query.SaveAsXml` or `Query.SaveAsCsv` with the id `id`: `Some` for a compiled query,
    /// `None` for an id no loaded app declares. A query of a dependency app that was not compiled, and an id that may belong
    /// to a dependency app the run skipped, are refused: BC finds that query, writes its file and answers Yes.
    fn query_static_object(&self, method: &str, id: i64) -> Result<Option<usize>, Signal> {
        let heads = self.engine.program.objects.heads();
        let want = u32::try_from(id).ok();
        if let Some(object) = heads
            .iter()
            .position(|o| o.is_kind(al_ir::ObjKind::Query) && o.id == want)
        {
            return Ok(Some(object));
        }
        if heads
            .iter()
            .any(|o| o.is_shell_of(al_ir::ObjKind::Query) && o.id == want)
        {
            return unsupported(format!(
                "Query.{method} of query {id}, which belongs to a dependency app and was not compiled (no code the workspace reaches uses it)"
            ));
        }
        if let Some(why) = self.missing_may_be_skipped("Query", id) {
            return unsupported(why);
        }
        Ok(None)
    }

    /// `Query.SaveAsXml(Number, OutStream)`. Of a query: the file of the instance call with no filters, and Yes
    /// (corpus:"LT SM QryXml Content"/SaveAsXml_Static_Content). Of an id no query has: No, and
    /// nothing raises (corpus:"LT P105 XmlQry Tests"/P105_SaveAsXml_Stream_NameFilter, corpus:"LT P105 XmlQry Tests"/P105_SaveAsXml_Stream_UnknownId). With the answer dropped that raises MetadataNotFound
    /// (corpus:"LT CG Query Leads"/SaveAs_UnknownQueryId_Errors), served from the callers corpus PR 1716 measures (`Session::missing_object_of_run`)
    /// and refused from every other.
    fn query_save_xml_static_op(&mut self, args: &[Value]) -> Result<Value, Signal> {
        let Some(Value::Integer(id)) = args.first() else {
            return unsupported("Query.SaveAsXml with an id that is not an integer");
        };
        let Some(object) = self.query_static_object("SaveAsXml", i64::from(*id))? else {
            if !self.ret_used {
                let run = crate::missing_object::RunById::QuerySaveAsXml;
                return Err(self.missing_object_of_run(run, i64::from(*id), args.len()));
            }
            return Ok(Value::Boolean(false));
        };
        let engine = self.engine.clone();
        let def = engine.program.objects[object].query.as_ref().expect("a query object");
        engine.tables.mark(object);
        for a in &def.assumes {
            al_builtins::assumptions::assume(*a);
        }
        self.refuse_query_read_while_deferred(def, "SaveAsXml")?;
        let qs = Self::static_save_variable(object);
        self.query_save_as_with(QueryReader::static_save(object), def, &qs, "SaveAsXml", args.get(1))
    }

    /// `Query.SaveAsCsv(Number, OutStream)`: the query of that id with no filters. An id no query has writes nothing and
    /// raises nothing (corpus:"LT XpT Query Save"/SaveAsCsv_UnknownQueryId).
    fn query_save_csv_static(&mut self, args: &[Value]) -> Result<Value, Signal> {
        let id = match args.first() {
            Some(Value::Integer(n)) => *n,
            other => return unsupported(format!("Query.SaveAsCsv with {}", other.describe())),
        };
        let Some(object) = self.query_static_object("SaveAsCsv", i64::from(id))? else {
            return Ok(Value::Boolean(false));
        };
        let engine = self.engine.clone();
        let def = engine.program.objects[object].query.as_ref().expect("a query object");
        engine.tables.mark(object);
        for a in &def.assumes {
            al_builtins::assumptions::assume(*a);
        }
        self.refuse_query_read_while_deferred(def, "SaveAsCsv")?;
        let qs = Self::static_save_variable(object);
        self.query_save_csv(QueryReader::static_save(object), def, &qs, &args[1..])
    }

    /// A read of query `def` by `method` (Open, Read, SaveAsXml, SaveAsJson or SaveAsCsv, of an instance or static) while an
    /// Insert error into one of its tables is deferred: refused (`records/insert_buffer.rs`, al-runner issue 8288).
    fn refuse_query_read_while_deferred(&mut self, def: &ir::Query, method: &str) -> Result<(), Signal> {
        for item in &def.items {
            self.refuse_unmeasured_read_while_deferred(item.table, None, &format!("Query.{method}"))?;
        }
        Ok(())
    }

    /// The rows of a query as CSV: the column names, then a row per line, each line ended by a line feed. A text with a comma or a
    /// quote is quoted, a Boolean reads True or False, (corpus:"LT XpT Query Save").
    /// Other column types are not pinned.
    fn query_save_csv(&mut self, run: QueryReader, def: &ir::Query, qs: &Qs, args: &[Value]) -> Result<Value, Signal> {
        // Format 0 answers No and writes nothing; formats 1 and 2 with an empty FormatArgument write the default file, and
        // format 1 with a one-character FormatArgument separates the values with it
        // (reports/request-page/P105QryCsv.al:49-155, :250-268). Other formats and arguments, format 0
        // with the answer dropped, and a separator that a value contains, are not pinned.
        let sep = match (args.get(1), args.get(2)) {
            (None, _) => ",".to_string(),
            (Some(Value::Integer(0)), Some(Value::Text(t))) if t.is_empty() && self.ret_used => {
                return Ok(Value::Boolean(false));
            }
            // The answer dropped, of an open variable: the error; nothing is written, the trigger does not run and the open
            // query keeps its rows. Of a variable that is not open and of a static save it is not measured.
            (Some(Value::Integer(0)), Some(Value::Text(t)))
                if t.is_empty() && !run.static_save && qs.borrow().run.is_some() =>
            {
                assume(Assumption::QuerySaveEndsOpenRows);
                return Err(crate::transactions::al_error_code(
                    "The query output cannot be saved. The following error occurred: Missing or invalid argument: Positions",
                    "QuerySaveAs",
                ));
            }
            (Some(Value::Integer(1 | 2)), Some(Value::Text(t))) if t.is_empty() => ",".to_string(),
            (Some(Value::Integer(1)), Some(Value::Text(t))) if t.chars().count() == 1 && t.as_str() != "\"" => {
                t.to_string()
            }
            _ => return unsupported("Query.SaveAsCsv with this format or format argument (not pinned)"),
        };
        let Some(Value::Library(_, h)) = args.first() else {
            return unsupported(format!("Query.SaveAsCsv with {}", args.first().describe()));
        };
        al_builtins::stream_copy_cut::used_by_platform(&h.borrow());
        let blob = match &*h.borrow() {
            al_builtins::value::LibraryValue::OutStream(blob, ..) => blob.clone(),
            _ => return unsupported("Query.SaveAsCsv to something that is not an OutStream"),
        };
        let cols: Vec<usize> = (0..def.columns.len())
            .filter(|&c| !def.columns[c].filter_element)
            .collect();
        for &c in &cols {
            if !matches!(
                def.columns[c].ty,
                RtType::Integer
                    | RtType::BigInteger
                    | RtType::Decimal
                    | RtType::Boolean
                    | RtType::Text(_)
                    | RtType::Code(_)
            ) {
                return unsupported(format!(
                    "Query.SaveAsCsv of the column {} of type {} (not pinned)",
                    def.columns[c].name,
                    def.columns[c].ty.describe()
                ));
            }
        }
        let SaveRead { rows, top, failed } = self.query_save_read(run, def, qs, true)?;
        // The file of corpus:"W7 Query Lifecycle"/SaveAsCsv_NonIntegerColumns (a Date column and a text with an accent) is 83 bytes
        // where this writes 81; which of the two accounts for the difference is not pinned, so neither is written.
        if rows.iter().any(|r| {
            r.columns
                .iter()
                .any(|v| matches!(v, Value::Text(s) | Value::Code(s) if !s.is_ascii()))
        }) {
            return unsupported("Query.SaveAsCsv of a text beyond ASCII (not pinned)");
        }
        let clash = |s: &str| s.contains(sep.as_str()) || s.contains(',') || s.contains('"');
        if sep != ","
            && (cols.iter().any(|&c| clash(&def.columns[c].name))
                || rows.iter().any(|r| {
                    r.columns
                        .iter()
                        .any(|v| matches!(v, Value::Text(s) | Value::Code(s) if clash(s)))
                }))
        {
            return unsupported(
                "Query.SaveAsCsv with a separator, and a value or name that holds it, a comma or a quote (not pinned)",
            );
        }
        let mut out = String::new();
        let quote = |s: &str| {
            if s.contains(',') || s.contains('"') {
                format!("\"{}\"", s.replace('"', "\"\""))
            } else {
                s.to_string()
            }
        };
        out.push_str(
            &cols
                .iter()
                .map(|&c| quote(&def.columns[c].name))
                .collect::<Vec<_>>()
                .join(&sep),
        );
        out.push_str("\r\n");
        for r in rows.iter().take(if top > 0 { top as usize } else { usize::MAX }) {
            let cells: Vec<String> = cols
                .iter()
                .map(|&c| match &r.columns[c] {
                    Value::Integer(i) => i.to_string(),
                    Value::BigInteger(i) => i.to_string(),
                    Value::Decimal(d) => d.normalize().to_string(),
                    Value::Boolean(b) => (if *b { "True" } else { "False" }).to_string(),
                    Value::Text(s) | Value::Code(s) => quote(s),
                    _ => String::new(),
                })
                .collect();
            out.push_str(&cells.join(&sep));
            out.push_str("\r\n");
        }
        // A second SaveAsCsv into the stream a SaveAsCsv wrote, with nothing written between them: the file is the second one
        // (corpus:"LT P105 CsvQry Tests"/P105_SaveAsCsv_Stream_UnknownId, corpus:"LT P105 CsvQry Tests"/P105_SaveAsCsv_Stream_Twice, a longer second file). Whether a shorter one
        // leaves the end of the first, and a SaveAsCsv after other writes, are not pinned.
        al_builtins::stream_after_stop::before_other_writer(&blob);
        let (pos, len) = {
            let b = blob.borrow();
            (b.write_pos, b.bytes.len())
        };
        if pos > 0 {
            let after_csv =
                matches!(&self.report.csv_written, Some((b, l)) if std::sync::Arc::ptr_eq(b, &blob) && *l == len);
            if !after_csv || out.len() < len {
                return unsupported(
                    "Query.SaveAsCsv into a stream that holds bytes already (only a longer file after another SaveAsCsv is pinned)",
                );
            }
            blob.borrow_mut().write_pos = 0;
        }
        write_routed(&blob, out.as_bytes(), Route::Stays);
        let len = blob.borrow().bytes.len();
        self.report.csv_written = Some((blob.clone(), len));
        self.query_save_answer(failed)
    }

    /// The value of column `column` in the row `Read` returned last.
    pub(crate) fn query_column(&mut self, q: Value, column: usize) -> Result<Value, Signal> {
        // Reading a buffered column bypasses builtin dispatch and makes no store access.
        if let Some(hook) = &mut self.tx.open.locks.failed_insert_hook_get {
            *hook = crate::stale_own_modify::HookGet::Unmeasured;
        }
        let Value::Query(qs) = q else {
            return unsupported(format!("a query column of {}", q.describe()));
        };
        let engine = self.engine.clone();
        let def = engine.program.objects[qs.borrow().object as usize]
            .query
            .as_ref()
            .expect("a query object");
        let qs = qs.borrow();
        // In OnBeforeOpen only a save of a query with a current row has a column to read (assumption
        // `query-save-runs-before-open`); every Open, and a save without a row, raises.
        let has_row = qs.run.as_ref().is_some_and(|r| !r.reopening && r.current.is_some());
        if qs.in_before_open {
            assume(Assumption::QuerySaveRunsBeforeOpen);
            if !has_row {
                return Err(illegal_in_before_open());
            }
        }
        mark_removal(qs.run.as_ref());
        if def.columns[column].filter_element {
            // A filter() element read before Open, or after Open without a Read, raises as a column read without a
            // row does (corpus branch al-runtime-rs-staging-uh ab6c6eb2, PR 799: errors/lt-ms-refusals-131/
            // corpus:"LT P131 Query Outer" UH_Query_ReadFilter_BeforeOpen, UH_Query_ReadFilter_OpenNoRead; al-runner
            // issue 6173). After a Read BC returns another column's value or crashes (UH's probe, not pinned);
            // after Close or after the last row nothing is pinned.
            let before_any_row = match &qs.run {
                None => !qs.closed,
                Some(run) => !run.started && run.current.is_none(),
            };
            if !before_any_row {
                return unsupported(format!(
                    "reading the filter element {} of a query after Close or after a Read (BC returns another column's value or crashes; not pinned)",
                    def.columns[column].name
                ));
            }
            // Pinned by corpus:"LT P131 Query Outer" UH_Query_ReadFilter_BeforeOpen, UH_Query_ReadFilter_OpenNoRead (was assumption `query-filter-element-read-without-row`).
        }
        match qs.run.as_ref().and_then(|r| r.current.as_ref()) {
            Some(row) => Ok(row[column].clone()),
            None => {
                if qs.run.as_ref().is_some_and(|r| r.ended_by_save) {
                    assume(Assumption::QuerySaveEndsOpenRows);
                }
                if qs.run.as_ref().is_some_and(|r| r.row_ended_by_change) {
                    assume(Assumption::QueryChangeOutlivesClose);
                }
                // Before Open, after Open and before the first Read, and after the last row alike
                // (corpus:"Probe Query Contracts"/Query_ColumnRead_WithoutARow_ThrowsQueryNoDataSet).
                Err(Signal::Error(Box::new(AlError {
                    message: format!(
                        "You have not yet retrieved a data row for this query. The value for column '{}' can only be accessed after a row is retrieved with a call to the READ function.",
                        def.columns[column].name
                    ),
                    code: "QueryNoDataSet".into(),
                    call_stack: String::new(),
                    ..Default::default()
                })))
            }
        }
    }

    /// Whether a column has no ColumnFilter and reads a normal field as it is.
    fn plain_column(&self, def: &ir::Query, c: &ir::QueryColumn) -> bool {
        let normal = self.query_source_field(def, c).is_some_and(|f| f.stored);
        normal && c.static_filter.is_none() && c.method.is_none() && !c.filter_element && !c.reverse_sign
    }

    /// The table and field a column without a Caption sums, when it reads a FlowField of the measured kind: a sum, not
    /// negated, of a Decimal field with one condition on a field of the row.
    fn summed_field(&self, def: &ir::Query, c: &ir::QueryColumn) -> Option<(usize, usize)> {
        let k = self.query_source_field(def, c)?.calc.as_ref()?;
        let field = k.field?;
        let summed = self.engine.program.objects[k.table].table.as_ref()?.fields.get(field)?;
        let measured = c.caption.is_none()
            && k.method == ir::CalcMethod::Sum
            && !k.negate
            && summed.stored
            && summed.ty == RtType::Decimal
            && matches!(k.conds.as_slice(), [on] if matches!(on.value, ir::CalcValue::Field(_)));
        measured.then_some((k.table, field))
    }

    /// The table field a column reads.
    fn query_source_field(&self, def: &ir::Query, c: &ir::QueryColumn) -> Option<&ir::Field> {
        let table = self.engine.program.objects[def.items[c.item].table].table.as_ref()?;
        table.fields.get(c.field?)
    }

    /// The filters in the order `GetFilters` prints them.
    ///
    /// Filters on columns only come in column order, whatever the order they were set in
    /// (corpus:"W7 Query Filters": GetFilters_*, all 13 orders over seven columns, BC 27.5 and 29.0).
    ///
    /// With a filter element among them the order depends on the order of setting. Each filter is
    /// placed when it is set: a column goes before the first column already filtered that comes
    /// after it in column order (filter elements do not count), else last; a filter element goes
    /// before the first column already filtered that is not the first column of the query (other
    /// filter elements do not count), else last. This rule matches every case of
    /// corpus:"LT PnA Q Filters"/FilterElement_And_OtherColumns, corpus:"LT PnA Q Filters"/PW_GetFilters_Order_Plain (one filter element after the columns),
    /// corpus:"LT PnA Q Filters"/PW_GetFilters_Order_Mixed (two filter elements, columns whose column order differs from their field order),
    /// corpus:"Probe Query Contracts"/Query_GetFilters_ThreeFilters_OrderIsNotColumnOrder (one filter element between the columns) and
    /// corpus:"LT P133 Query Outer Filters"/PX_Query_GetFilters_TwoDataItems_FilterElements_1, corpus:"LT P133 Query Outer Filters"/PX_Query_GetFilters_TwoDataItems_FilterElements_2 (two filter elements on two dataitems, every order
    /// of four filters). Outside those shapes it is not pinned and is refused: more than two filter
    /// elements, filters on more than two dataitems or on aggregated columns, a field filtered
    /// twice, or a filter set again or removed (`filter_replaced`).
    fn filters_in_text_order(
        &self,
        def: &ir::Query,
        filters: &[(usize, FilterExpr)],
        filter_replaced: bool,
    ) -> Result<Vec<(usize, FilterExpr)>, Signal> {
        if !filters.iter().any(|(c, _)| def.columns[*c].filter_element) {
            let mut out = filters.to_vec();
            out.sort_by_key(|(c, _)| *c);
            return Ok(out);
        }
        let refuse = |why: &str| unsupported(format!("GetFilters with a filter element: {why} (not pinned)"));
        if filter_replaced {
            return refuse("a filter was set again or removed");
        }
        if filters.iter().filter(|(c, _)| def.columns[*c].filter_element).count() > 2 {
            return refuse("more than two filter elements");
        }
        let mut items: Vec<usize> = Vec::new();
        let mut fields: Vec<(usize, usize)> = Vec::with_capacity(filters.len());
        for (c, _) in filters {
            let col = &def.columns[*c];
            let Some(field) = col.field.filter(|_| col.method.is_none()) else {
                return refuse("a filter on an aggregated column");
            };
            if !items.contains(&col.item) {
                items.push(col.item);
            }
            if fields.contains(&(col.item, field)) {
                return refuse("one field filtered twice");
            }
            fields.push((col.item, field));
        }
        if items.len() > 2 {
            return refuse("filters on more than two dataitems");
        }
        Ok(Self::placed_in_text_order(def, filters))
    }

    /// `filters`, in the order they were set, placed one by one as `filters_in_text_order` describes.
    fn placed_in_text_order(def: &ir::Query, filters: &[(usize, FilterExpr)]) -> Vec<(usize, FilterExpr)> {
        let first_column = def.columns.iter().position(|c| !c.filter_element);
        // Positions in `filters` (set order), placed one by one.
        let mut placed: Vec<usize> = Vec::with_capacity(filters.len());
        for (i, (c, _)) in filters.iter().enumerate() {
            let at = placed.iter().position(|&j| {
                let other = filters[j].0;
                if def.columns[other].filter_element {
                    return false;
                }
                if def.columns[*c].filter_element {
                    Some(other) != first_column
                } else {
                    other > *c
                }
            });
            placed.insert(at.unwrap_or(placed.len()), i);
        }
        placed.into_iter().map(|i| filters[i].clone()).collect()
    }

    fn query_read(&mut self, def: &ir::Query, qs: &Qs) -> Result<Value, Signal> {
        // Read on a query that is not open returns false
        // (corpus:"Probe Query Contracts"/Query_StateMisuse_DoesNotThrow).
        // With the result unused the statement raises (corpus:"LT XpT Query Basic"/Read_BeforeOpen, Read_AfterClose).
        let changed = qs.borrow().changed_while_open;
        if qs.borrow().run.is_none() && !changed {
            if self.ret_used {
                return Ok(Value::Boolean(false));
            }
            return Err(Signal::Error(Box::new(AlError {
                message: "You have not yet retrieved a dataset for this query. The READ function can only be called after the dataset is retrieved with a call to the OPEN function.".into(),
                code: "QueryNoDataSet".into(),
                call_stack: String::new(),
                ..Default::default()
            })));
        }
        // After a save: false, or the metadata-changed error when the save's trigger set a filter.
        let ended = qs.borrow().run.as_ref().is_some_and(|r| r.ended_by_save);
        if ended {
            assume(Assumption::QuerySaveEndsOpenRows);
        }
        if changed {
            match &mut qs.borrow_mut().run {
                Some(run) => run.row_ended_by_change |= run.current.take().is_some(),
                None => assume(Assumption::QueryChangeOutlivesClose),
            }
            return Err(Signal::Error(Box::new(AlError {
                message: "The READ function is called on a query after query metadata has been changed by one of the following: SETFILTER, SETRANGE, SECURITYFILTERING, or TOPNUMBEROFROWS. After metadata changes, you must reopen the query by calling the OPEN function before calling the READ function.".into(),
                code: "Query".into(),
                call_stack: String::new(),
                ..Default::default()
            })));
        }
        if ended {
            return Ok(Value::Boolean(false));
        }
        mark_removal(qs.borrow().run.as_ref());
        if !qs.borrow().run.as_ref().expect("open").started {
            let filters = qs.borrow().filters.clone();
            let (rows, stamps) = self.query_rows(QueryReader::instance(qs.borrow().object as usize), def, &filters)?;
            let mut q = qs.borrow_mut();
            let run = q.run.as_mut().expect("open");
            run.rows = rows;
            run.stamps = stamps;
            run.started = true;
            run.removal_assumed = self.filters_assumed(def, &filters);
        }
        // A write to a table the query reads, made between two Reads, invalidates the result set;
        // Read then reads again and resumes after the last row it returned, in the query's order
        // (corpus:"QRW Query Read After Write"/OrderedQuery_ModifyEachRowInLoop_ResumesAfterLastRow, corpus:"QRW Query Read After Write"/OrderedQuery_InsertInLoop_ReturnsOnlyRowsAfterThePosition, corpus:"QRW Query Read After Write"/OrderedQuery_DeleteInLoop_SkipsTheDeletedRow, corpus:"QRW Query Read After Write"/OrderedQuery_ModifyInLoop_NextRowCarriesItsOwnValues).
        let now = self.query_stamps(def);
        if qs.borrow().run.as_ref().expect("open").stamps != now {
            if def.columns.iter().any(|c| c.method.is_some()) && !self.aggregated_reread_pinned(def, qs) {
                return unsupported("a write to a table an open aggregated query reads (the re-read is not pinned)");
            }
            let filters = qs.borrow().filters.clone();
            let (mut rows, stamps) =
                self.query_rows(QueryReader::instance(qs.borrow().object as usize), def, &filters)?;
            let dirs: Vec<bool> = def.order_by.iter().map(|(_, asc)| *asc).collect();
            let mut q = qs.borrow_mut();
            let run = q.run.as_mut().expect("open");
            if let Some(last) = &run.last_key {
                let mut after = Vec::with_capacity(rows.len());
                for r in rows {
                    if key_cmp(&r.key, last, &dirs)? == Ordering::Greater {
                        after.push(r);
                    }
                }
                rows = after;
            }
            run.rows = rows;
            run.next = 0;
            run.stamps = stamps;
        }
        let mut q = qs.borrow_mut();
        let top = q.top.unwrap_or(def.top);
        let run = q.run.as_mut().expect("open");
        // The cap counts the rows returned since Open, so a re-read returns only the rows still owed
        // (corpus queries/TestQueryOrderAfterWrite.al:127-149, TestQueryTopProperty.al:94-108).
        if (top > 0 && run.returned >= top as usize) || run.next >= run.rows.len() {
            run.current = None;
            return Ok(Value::Boolean(false));
        }
        let row = run.rows[run.next].clone();
        run.next += 1;
        run.returned += 1;
        run.read_at = self.store.change_counter();
        run.current = Some(row.columns);
        run.last_key = Some(row.key);
        Ok(Value::Boolean(true))
    }

    /// The aggregated queries whose Read after a write is pinned: Read reads the groups again with the table as it is now and
    /// goes on after the last group it returned, in the query's order, as a plain query does. Pinned facts, each required:
    /// - one dataitem with no DataItemTableFilter (queries/read-lifecycle/QueryAggregatedWriteInLoop.al:41-84,
    ///   corpus:query:"LT P160 QLiveAgg");
    /// - every column a column of a normal field of type Code or Integer (a group column), or a Count column, or a Sum over a
    ///   normal Integer or Decimal field; no filter element, ColumnFilter or ReverseSign (the same lines);
    /// - no TopNumberOfRows and no SecurityFiltering call;
    /// - the Read before returned a row (every write of the probes sits after a Read that returned one; a Read at the end after
    ///   DeleteAll did not see a write, corpus:"LT P160 Query Live Write"/Aggregated_DeleteAllBetweenReads);
    /// - the group columns, the run-time filters and the OrderBy form one of the measured cells (`aggregated_reread_cell`).
    ///
    /// The re-read reads the table as it is, so the kind of write is not a fact of the gate; the probes wrote with Insert, Modify,
    /// Delete, ModifyAll and DeleteAll (QueryAggregatedWriteInLoop.al:166-236 and :373-416, QueryLiveWrite.al:90-163). Expected
    /// rows: QueryAggregatedWriteInLoop.al:254-433, QueryLiveWrite.al:108-159.
    fn aggregated_reread_pinned(&self, def: &ir::Query, qs: &Qs) -> bool {
        use ir::QueryMethod as M;
        let [item] = def.items.as_slice() else {
            return false;
        };
        let Some(table) = self.engine.tables[item.table].as_ref() else {
            return false;
        };
        let normal = |pos: usize| table.fields.get(pos).is_some_and(|f| f.stored);
        let group = |c: &ir::QueryColumn| {
            c.method.is_none() && c.field.is_some_and(normal) && matches!(c.ty, RtType::Code(_) | RtType::Integer)
        };
        let column = |c: &ir::QueryColumn| {
            !c.filter_element
                && !c.reverse_sign
                && c.static_filter.is_none()
                && (group(c)
                    || (c.method == Some(M::Count) && c.field.is_none())
                    || (c.method == Some(M::Sum)
                        && c.field.is_some_and(normal)
                        && matches!(c.ty, RtType::Integer | RtType::Decimal)))
        };
        let groups: Vec<usize> = (0..def.columns.len()).filter(|&i| group(&def.columns[i])).collect();
        let s = qs.borrow();
        item.parent.is_none()
            && item.table_filter.is_empty()
            && def.columns.iter().all(column)
            && def.top == 0
            && s.top.is_none()
            && s.security_filtering.is_none()
            && s.run.as_ref().is_some_and(|r| r.current.is_some())
            && aggregated_reread_cell(def, table, &groups, &s.filters)
    }

    /// The version of every table the query reads.
    pub(crate) fn query_stamps(&self, def: &ir::Query) -> Stamps {
        let mut out = Stamps::new();
        for item in &def.items {
            let t = self.engine.tables[item.table].as_ref().expect("table");
            if !out.iter().any(|(o, _)| *o == t.object) {
                out.push((t.object, self.store.table_stamp(&self.cx, t)));
            }
        }
        out
    }

    /// Runs the query: its rows in order, and the table versions they were read at. `run.object`: the query object, whose
    /// Execute permission and table reads are checked (the check of Query.Open, corpus:"LT Y24 Perm Execute"/Y24_P20_ExecuteTableDataOnly). What a static
    /// SaveAs of a query the set denies raises is not pinned: refused (docs/probes-needed.md, "Static Query.SaveAs under a
    /// set that denies the query").
    pub(crate) fn query_rows(
        &mut self,
        run: QueryReader,
        def: &ir::Query,
        runtime: &[(usize, ColumnFilterState)],
    ) -> Result<(Vec<QueryRow>, Stamps), Signal> {
        self.query_read_gate(run, def)?;
        self.query_rows_allowed(def, runtime)
    }

    /// The permission check of `query_rows`.
    pub(crate) fn query_read_gate(&mut self, run: QueryReader, def: &ir::Query) -> Result<(), Signal> {
        if !self.permission_checks() {
            return Ok(());
        }
        let tables: Vec<usize> = def.items.iter().map(|i| i.table).collect();
        self.permission_gate_object_read(run.object, &tables)
    }

    /// `query_rows` after its permission check.
    pub(crate) fn query_rows_allowed(
        &mut self,
        def: &ir::Query,
        runtime: &[(usize, ColumnFilterState)],
    ) -> Result<(Vec<QueryRow>, Stamps), Signal> {
        let stamps = self.query_stamps(def);
        for (table, _) in &stamps {
            self.note_table_read(*table);
        }
        // A page background task's worker does not see the rows the test session's insert queue holds (records/insert_buffer.rs).
        let hidden = self.hide_queued_from_query(def)?;
        let rows = self.query_rows_read(def, runtime);
        self.show_queued_to_test_session(hidden);
        Ok((rows?, stamps))
    }

    /// The rows of query `def` read from the store (`query_rows`).
    fn query_rows_read(
        &mut self,
        def: &ir::Query,
        runtime: &[(usize, ColumnFilterState)],
    ) -> Result<Vec<QueryRow>, Signal> {
        if self.filters_assumed(def, runtime) {
            assume_column_filter_removal();
        }
        let measured = self.measured_join(def, runtime);
        let outer = self.outer_join_restored(def, runtime);
        let mut def = Cow::Borrowed(outer.as_ref().unwrap_or(def));
        for &i in &measured.kept_outer {
            def.to_mut().items[i].left_outer = true;
        }
        let def = def.as_ref();
        let mut plan = self.query_plan(def, runtime)?;
        plan.measured = measured;
        self.admit_passing_values(def, &mut plan)?;
        let mut joined = self.joined_rows(def, &plan)?;
        if !plan.group_values.sources.is_empty() {
            joined = self.rows_of_passing_values(def, &plan.group_values, joined)?;
        }
        let aggregated = def.columns.iter().any(|c| c.method.is_some());
        let dirs: Vec<bool> = def.order_by.iter().map(|(_, asc)| *asc).collect();
        let mut rows = if aggregated {
            self.group_rows(def, &plan, joined)?
        } else {
            let mut rows = Vec::new();
            for j in joined {
                let columns = self.project(def, &plan, &j)?;
                if columns_pass(&plan.post, &columns)? {
                    // Order by the OrderBy columns, then the primary key of each dataitem.
                    let mut key: Vec<Value> = def.order_by.iter().map(|(c, _)| columns[*c].clone()).collect();
                    for (item, row) in def.items.iter().zip(&j) {
                        let row = self.filled(item.table, row);
                        let t = self.engine.tables[item.table].as_ref().expect("table");
                        key.extend(t.primary_key(&row));
                    }
                    rows.push(QueryRow { columns, key });
                }
            }
            rows
        };
        // Groups with no OrderBy come back sorted by their grouping columns in the order the query
        // declares them (corpus:"PW Query Probe"/Groups_NoOrderBy_GroupColumnsDoNotStartWithKey: grouping by Grp2 then Grp1 gives
        // `A 1`, `A 2`, `B 2`, `C 1`), which `group_rows` already does; grouping columns that start
        // with the root key give that key's order (corpus:"Probe Query Cross Join"/CrossJoin_SumOfTheInnerItem_IsTheSameForEveryOuterRow).
        sort_by_key(&mut rows, |r| &r.key, &dirs)?;
        // Rows that tie on every OrderBy column and still differ are ordered by the primary key
        // ascending (corpus:"QRO Query Order After Write"/ByAmount_NoWrite_ReadsInOrderByOrder, corpus:"QRO Query Order After Write"/ByAmount_ModifyInLoop_ResumesInOrderByOrder, ascending only); grouped rows
        // as below. Ties under a descending OrderBy still ascend by primary key
        // (corpus:"Probe Query Outer Desc SaveAs", corpus: .
        // Groups of an aggregated query that tie on every OrderBy column stay in the order of their grouping columns, which
        // `group_rows` produced and the stable sort kept (corpus:"LT AZ Query Tests"/SG_OrderByTies_GroupingSubThenCat, corpus:"LT AZ Query Tests"/SG_OrderByTies_GroupingCatThenSub, corpus:"LT AZ Query Tests"/SG_OrderByTies_DescendingKind, corpus:"LT AZ Query Tests"/SG_OrderByTies_DescendingSum, SG_OrderByTies_*).
        Ok(rows)
    }

    /// Sorts every filter of the query to the place it applies.
    fn query_plan(&mut self, def: &ir::Query, runtime: &[(usize, ColumnFilterState)]) -> Result<Plan, Signal> {
        self.restamped_query(def)?;
        let engine = self.engine.clone();
        let mut plan = Plan {
            scan: vec![Vec::new(); def.items.len()],
            flow: vec![Vec::new(); def.items.len()],
            post: Vec::new(),
            having: Vec::new(),
            outer: Vec::new(),
            group_values: GroupValueFilters::default(),
            keys: None,
            measured: MeasuredJoin::default(),
        };
        for (i, item) in def.items.iter().enumerate() {
            let fields = &engine.program.objects[item.table].table.as_ref().expect("table").fields;
            for c in &item.table_filter {
                let ty = &fields[c.field].ty;
                let expr = match &c.value {
                    ir::CalcValue::Const(k) => FilterExpr::Eq(ops::convert(crate::constant(k), ty)?),
                    ir::CalcValue::Filter(text) => self.parse_query_filter(text, ty, true)?,
                    _ => return unsupported("a table filter condition of this form"),
                };
                plan.scan[i].push(FieldFilter {
                    equal_ends: None,
                    lang: al_builtins::filter::filter_language(),
                    field: c.field,
                    expr,
                    group: 0,
                });
            }
        }
        let aggregated = def.columns.iter().any(|c| c.method.is_some());
        let has_right = def.items.iter().any(|i| i.right_outer);
        // The table filter of a dataitem other than the right-joined one acts on the joined rows too: a Full join with a filter on
        // the parent drops the child rows no kept parent links to (corpus:"LT P71 Join ParFilter"/Parent_Full_GrpG1).
        if has_right {
            for i in 0..def.items.len() {
                if !def.items[i].right_outer {
                    for f in std::mem::take(&mut plan.scan[i]) {
                        plan.outer.push((i, f.field, f.expr));
                    }
                }
            }
        }
        for (ci, c) in def.columns.iter().enumerate() {
            // A runtime filter on a column replaces the column's static ColumnFilter (corpus
            // corpus:"QJ Query ColumnFilter Tests"/ColumnFilterOnSum_EveryGroupFails_ReturnsNoRows, corpus:"QJ Query ColumnFilter Tests"/ColumnFilterOnSum_RuntimeFilterOnSameColumn_ReplacesStaticFilter); a table filter combines with either
            // (corpus:"QDTF Table Filter Tests"/DataItemTableFilterStillExcludesARowARuntimeFilterSelects, corpus:"QDTF Table Filter Tests"/DataItemTableFilterAdmitsARowBothFiltersSelect, corpus:"QDTF Table Filter Tests"/DataItemTableFilterReturnsNoRowsWhenNothingMatches, corpus:"QDTF Table Filter Tests"/RuntimeFilterAgreeingWithTheTableFilterOnOneFieldAdmitsTheRows).
            let expr = self.column_filter_in_force(c, column_state(runtime, ci))?;
            let Some(expr) = expr else { continue };
            let item = &def.items[c.item];
            if c.reverse_sign {
                return unsupported(
                    "a filter on a ReverseSign column (whether it applies before the sign flips is not pinned)",
                );
            }
            if c.method.is_some() {
                plan.having.push((ci, expr));
                continue;
            }
            let field = c.field.expect("a column over a field");
            let schema = &engine.program.objects[item.table].table.as_ref().expect("table").fields[field];
            let joined_rows = (item.left_outer && item.parent.is_some()) || has_right;
            if aggregated && filters_group_value(c, schema, &expr) {
                let group = &mut plan.group_values;
                let at = group.sources.len();
                group.sources.push((ci, c.item, field));
                if joined_rows {
                    group.outer.push((at, expr));
                } else {
                    group.scan.push(FieldFilter {
                        equal_ends: None,
                        lang: al_builtins::filter::filter_language(),
                        field: at,
                        expr,
                        group: 0,
                    });
                }
                continue;
            }
            if c.filter_element && schema.flow_filter {
                // corpus:"QFF Query FlowField Tests"/FlowFilterFlowFieldColumn_FilterSet_NarrowsAggregate, corpus:"QFF Query FlowField Tests"/JoinFlowFilterFlowFieldColumn_FilterSet_NarrowsAggregate: it sets the flow filter of the
                // FlowFields of the dataitem; it never constrains the rows.
                plan.flow[c.item].push(FieldFilter {
                    equal_ends: None,
                    lang: al_builtins::filter::filter_language(),
                    field,
                    expr,
                    group: 0,
                });
            } else if schema.stored && joined_rows {
                // With a right or full outer join in the query a filter acts on the joined rows: a root row filtered before the join
                // would turn the child rows it linked into unlinked ones (corpus:"LT P71 Filter Joined RF").
                plan.outer.push((c.item, field, expr));
            } else if schema.stored {
                plan.scan[c.item].push(FieldFilter {
                    equal_ends: None,
                    lang: al_builtins::filter::filter_language(),
                    field,
                    expr,
                    group: 0,
                });
            } else {
                // A filter() element over a FlowField is calculated on the rows of its own data item, before the join and the
                // grouping (corpus:"LT CG Query Leads"/QZ_FilterElement_FlowField_ColumnFilter, corpus:"LT CG Query Leads"/QZ_FilterElement_FlowField_RunTimeFilter for one data item; queries/joins-links/
                // corpus:"LT Y62 Query FlowField Join" for the top data item of an inner or a left outer join, with and without a Method
                // column, writer Y62; corpus:"LT Y67 QF Tests"/FlowFieldFilter_Joined_RunTimeOnly, corpus:"LT Y67 QF Tests"/FlowFieldFilter_SingleItem_CountColumn, corpus:"LT Y67 QF Tests"/FlowFieldFilter_Root_LeftOuterSum for the data item an
                // inner join joins, static and at run time, writer Y67): `plan.post` filters the joined rows by it before
                // `group_rows` groups them. On a left-outer-joined child of the top data item the compile lets a Count, Lookup or
                // Exist FlowField through: a joined row without a match meets the filter with the field's default (`project`;
                // corpus branch al-runtime-rs-staging-r6988, corpus:"QOF Outer Flow Filters"
                // OuterFilterElem_Count_Rows, OuterFilterElem_LookupExist_Rows). Below a deeper outer join, and with a right or
                // full outer join, it is not pinned.
                let outer_child = item.left_outer && item.parent.is_some_and(|p| def.items[p].parent.is_none());
                let below_outer = std::iter::successors(Some(c.item), |&i| def.items[i].parent)
                    .any(|i| def.items[i].left_outer && def.items[i].parent.is_some());
                // One level deeper, in the shape the compile pinned (`ir::QueryColumn::flow_below_join`), a filter() element and a
                // filter on the column both filter the joined rows by the value calculated per row, the default for a row without
                // a match (corpus:"LT QOJ Outer Flow Below Join", al-runner issue 7401).
                if c.flow_below_join {
                    plan.post.push((ci, expr));
                    continue;
                }
                if c.filter_element && ((below_outer && !outer_child) || has_right) {
                    return unsupported(
                        "a filter() element over a FlowField of a joined data item, or in a query with a right or full outer join (not pinned)",
                    );
                }
                // corpus:"LT P130 Query Outer Flow" filters only the parent: a filter on a FlowField column of an outer-joined
                // dataitem, which a parent without a match would meet with 0, is not pinned.
                if !c.filter_element && item.left_outer && item.parent.is_some() {
                    return unsupported("a filter on a FlowField column of an outer-joined dataitem (not pinned)");
                }
                plan.post.push((ci, expr));
            }
        }
        Ok(plan)
    }

    /// The static ColumnFilter of a column, parsed.
    fn static_column_filter(&self, c: &ir::QueryColumn) -> Result<Option<FilterExpr>, Signal> {
        Ok(match &c.static_filter {
            Some(ir::CalcValue::Const(k)) => Some(FilterExpr::Eq(ops::convert(crate::constant(k), &c.ty)?)),
            Some(ir::CalcValue::Filter(text)) => Some(self.parse_query_filter(text, &c.ty, false)?),
            Some(_) => return unsupported("a column filter of this form"),
            None => None,
        })
    }

    /// The filter that applies to a column: the run-time filter, else the static ColumnFilter unless a removed run-time filter
    /// took it along. The one rule the rows and both getters use.
    fn column_filter_in_force(
        &self,
        c: &ir::QueryColumn,
        state: Option<&ColumnFilterState>,
    ) -> Result<Option<FilterExpr>, Signal> {
        match state {
            Some(ColumnFilterState::Set(e, _)) => Ok(Some(e.clone())),
            Some(ColumnFilterState::Removed { .. }) => Ok(None),
            None => self.static_column_filter(c),
        }
    }

    /// Whether what the rows and the getters read of `filters` rests on assumption `query-column-filter-removal`: a removal
    /// nothing pins, one of the two filters of a column and a filter() element removed while the other applies (codeunit 75102
    /// reads only after both are gone), or a restored outer join. The filters may have been set in an earlier test.
    fn filters_assumed(&self, def: &ir::Query, filters: &[(usize, ColumnFilterState)]) -> bool {
        let removed = |s: &ColumnFilterState| matches!(s, ColumnFilterState::Removed { .. });
        let removals = filters.iter().filter(|(_, s)| removed(s)).count();
        let declared = def.columns.iter().filter(|c| c.static_filter.is_some()).count();
        let unpinned = |s: &ColumnFilterState| matches!(s, ColumnFilterState::Removed { assumed: true });
        filters.iter().any(|(_, s)| unpinned(s))
            || (removals > 0 && removals < declared)
            || self.outer_join_restored(def, filters).is_some()
    }

    /// Which outer join rules this run applies. Every other dataitem keeps what `ir::QueryItem` says: inner where a static
    /// ColumnFilter is on it (`inner_by_column_filter`, unless `outer_join_restored` reopens it), and a right join's rows
    /// without a parent judged with the defaults. A query with a right or full outer join below the first level keeps both.
    fn measured_join(&self, def: &ir::Query, runtime: &[(usize, ColumnFilterState)]) -> MeasuredJoin {
        if def.items.iter().skip(2).any(|i| i.right_outer) {
            return MeasuredJoin::default();
        }
        let measured = |c: &ir::QueryColumn| {
            join_filter_type_measured(&c.ty) && self.query_source_field(def, c).is_some_and(|f| f.stored)
        };
        // Every filter on a column of the dataitem that is in force: each must be measured, and none removed.
        let stays_outer = |i: usize| {
            def.items[i].inner_by_column_filter
                && def.columns.iter().enumerate().all(|(ci, c)| {
                    let state = column_state(runtime, ci);
                    let filtered = c.static_filter.is_some() || state.is_some();
                    c.item != i
                        || c.method.is_some()
                        || !filtered
                        || (measured(c) && !matches!(state, Some(ColumnFilterState::Removed { .. })))
                })
        };
        let kept_outer = (0..def.items.len()).filter(|&i| stays_outer(i)).collect();
        // Measured on a Code field of the parent, for a DataItemTableFilter and for a ColumnFilter that no run-time call
        // replaced.
        let code = |ty: &RtType| matches!(ty, RtType::Code(_));
        let orphans_never_pass = matches!(def.items.as_slice(), [parent, child] if child.right_outer
            && (parent.table_filter.iter().any(|f| {
                let table = self.engine.program.objects[parent.table].table.as_ref();
                table.and_then(|t| t.fields.get(f.field)).is_some_and(|field| code(&field.ty))
            }) || def.columns.iter().enumerate().any(|(ci, c)| {
                c.item == 0
                    && c.method.is_none()
                    && c.static_filter.is_some()
                    && column_state(runtime, ci).is_none()
                    && code(&c.ty)
                    && measured(c)
            })));
        MeasuredJoin {
            kept_outer,
            orphans_never_pass,
        }
    }

    /// `def` with the left outer joins that a static ColumnFilter on their optional side made inner joins
    /// (`ir::QueryItem::inner_by_column_filter`) as written again, once a call replaced or removed each such filter; `None` when
    /// that changes nothing. A runtime filter then acts on the joined rows: a parent without a child meets it with the default
    /// value (assumption `query-column-filter-removal`,
    /// corpus-pr2645:"LT QCF ColumnFilter GetFilter"/Query_SetFilter_LeftJoin_ChildColumn_KeepsParentWithoutChildWhenFilterAcceptsZero).
    fn outer_join_restored(&self, def: &ir::Query, runtime: &[(usize, ColumnFilterState)]) -> Option<ir::Query> {
        self.column_filter_shape(def)?;
        let restored = |i: usize| {
            let mut columns = def.columns.iter().enumerate();
            def.items[i].inner_by_column_filter
                && columns.all(|(ci, c)| {
                    c.item != i
                        || c.static_filter.is_none()
                        || c.method.is_some()
                        || column_state(runtime, ci).is_some()
                })
        };
        let items: Vec<usize> = (0..def.items.len()).filter(|&i| restored(i)).collect();
        if items.is_empty() {
            return None;
        }
        let mut out = def.clone();
        for i in items {
            out.items[i].left_outer = true;
        }
        Some(out)
    }

    /// What `call`, a `SetRange(Column)` or a `SetFilter(Column, '')`, leaves on column `col`, whose state was `before`: in
    /// a measured query (`column_filter_shape`) either call takes the static ColumnFilter away, and it stays away.
    ///
    /// Pinned are `SetRange(Column)` after a SetFilter with a value (after `SetRange(Element, Value)` for the filter
    /// element), and on a Code column `SetFilter(Column, '')` after that removal
    /// (corpus:"LT QCF ColumnFilter GetFilter"/ColumnFilterConst_RuntimeFilterRemoved,
    /// corpus:"LT QCF ColumnFilter GetFilter"/ColumnFilterExpression_AndFilterElement, corpus:"LT QCF ColumnFilter GetFilter"/CountColumnFilter_GetFilter);
    /// the rest is assumption `query-column-filter-removal`. In a query nothing measures the ColumnFilter applies again
    /// (docs/probes-needed.md).
    fn column_filter_after_removal(
        &self,
        def: &ir::Query,
        col: usize,
        before: Option<ColumnFilterState>,
        call: ColumnFilterCall,
    ) -> Option<ColumnFilterState> {
        def.columns[col].static_filter.as_ref()?;
        let shape = self.column_filter_shape(def)?;
        let element = def.columns[col].filter_element;
        let set_range = call == ColumnFilterCall::SetRangeBlank;
        let pinned = match (before, shape) {
            (_, ColumnFilterShape::Assumed) => false,
            (Some(ColumnFilterState::Set(_, ColumnFilterCall::SetRangeValue)), _) => set_range && element,
            (Some(ColumnFilterState::Set(_, ColumnFilterCall::SetFilter)), _) => set_range && !element,
            (Some(ColumnFilterState::Removed { assumed: false }), ColumnFilterShape::Code) => !set_range,
            _ => false,
        };
        if !pinned {
            assume_column_filter_removal();
        }
        Some(ColumnFilterState::Removed { assumed: !pinned })
    }

    /// The measured kind of a query with static ColumnFilters; `None` for every other query. A column but the Count reads a
    /// normal field, unless the kind says FlowField; a column without a ColumnFilter is a plain one. `Assumed` is
    /// - `filter` on an Integer column beside `const` on a filter() element over the same field,
    /// - `filter` on a Decimal column, alone or beside a DataItemTableFilter of one `const` on an Integer field,
    /// - `const` on an Integer and on a Code filter() element,
    /// - `const` on a Text column,
    /// - `filter` on the Sum of a Decimal field,
    /// - `filter` on a Decimal column without a Caption over a sum FlowField, or
    /// - `const` on a Code column of the top dataitem and `filter` on a Decimal column of its inner or left outer joined child.
    fn column_filter_shape(&self, def: &ir::Query) -> Option<ColumnFilterShape> {
        use ir::CalcValue::{Const, Filter};
        let normal = |c: &ir::QueryColumn| self.query_source_field(def, c).is_some_and(|f| f.stored);
        let (with, without): (Vec<_>, Vec<_>) = def.columns.iter().partition(|c| c.static_filter.is_some());
        if with.iter().any(|c| c.reverse_sign) || !without.iter().all(|c| self.plain_column(def, c)) {
            return None;
        }
        let columns: Vec<_> = with
            .iter()
            .map(|c| (c.method, c.filter_element, &c.ty, c.static_filter.as_ref(), normal(c)))
            .collect();
        if let [top, child] = def.items.as_slice() {
            let joined = top.table_filter.is_empty()
                && child.table_filter.is_empty()
                && !child.right_outer
                && child.link.len() == 1
                && matches!(
                    columns.as_slice(),
                    [
                        (None, false, RtType::Code(_), Some(Const(_)), true),
                        (None, false, RtType::Decimal, Some(Filter(_)), true)
                    ]
                )
                && (with[0].item, with[1].item) == (0, 1);
            return joined.then_some(ColumnFilterShape::Assumed);
        }
        let [item] = def.items.as_slice() else {
            return None;
        };
        let fields = &self.engine.program.objects[item.table].table.as_ref()?.fields;
        let integer = |f: usize| fields.get(f).is_some_and(|f| f.stored && f.ty == RtType::Integer);
        let table_filter = match item.table_filter.as_slice() {
            [] => false,
            [c] if matches!(c.value, Const(_)) && integer(c.field) => true,
            _ => return None,
        };
        let shape = match columns.as_slice() {
            [(None, false, RtType::Decimal, Some(Filter(_)), true)] => return Some(ColumnFilterShape::Assumed),
            [(None, false, RtType::Code(_), Some(Const(_)), true)] => ColumnFilterShape::Code,
            [
                (None, false, RtType::Integer, Some(Filter(_)), true),
                (None, true, RtType::Integer, Some(Const(_)), true),
            ] => {
                // corpus-pr2645:"LT QCF ColumnFilter GetFilter"/Query_SetRangeOrSetFilter_ColumnAndFilterElementOverSameField_ChangesOnlyItsOwnFilter
                match with[0].field == with[1].field {
                    true => ColumnFilterShape::Assumed,
                    false => ColumnFilterShape::ColumnAndElement,
                }
            }
            [(Some(ir::QueryMethod::Count), false, _, Some(Filter(_)), _)] => ColumnFilterShape::Count,
            // Two filter() elements (corpus-pr2645:query:"LT QCF Two Elements").
            [
                (None, true, RtType::Integer, Some(Const(_)), true),
                (None, true, RtType::Code(_), Some(Const(_)), true),
            ]
            | [(None, false, RtType::Text(_), Some(Const(_)), true)]
            | [(Some(ir::QueryMethod::Sum), false, RtType::Decimal, Some(Filter(_)), true)] => {
                ColumnFilterShape::Assumed
            }
            [(None, false, RtType::Decimal, Some(Filter(_)), false)] if self.summed_field(def, with[0]).is_some() => {
                ColumnFilterShape::Assumed
            }
            _ => return None,
        };
        (!table_filter).then_some(shape)
    }

    /// The gate of both filter getters for a column with a static ColumnFilter. A column or filter element that is not
    /// aggregated is refused unless the query is measured (`column_filter_shape`; al-runner issue 5199,
    /// docs/probes-needed.md). In the queries codeunit 75102 reads, the answer is clean only after the very calls that
    /// codeunit makes (`query_getter_pins`); any other state is assumption `query-column-filter-removal`.
    fn static_filter_getter(&self, def: &ir::Query, q: &QueryState, col: usize, getter: &str) -> Result<(), Signal> {
        let c = &def.columns[col];
        if c.static_filter.is_none() {
            return Ok(());
        }
        let clean = match (self.column_filter_shape(def), c.method) {
            (None, None) => return Self::plain_static_filter_refused(getter),
            // Another aggregated column answers as in every query (corpus:"LT Y78 Query Agg Outer"/Y78_Left_StaticColumnFilterOnAggregates).
            (None | Some(ColumnFilterShape::Assumed), Some(_)) => true,
            (Some(ColumnFilterShape::Assumed), None) => false,
            (Some(ColumnFilterShape::Code), _) => query_getter_pins::read_after(query_getter_pins::CODE, def, q),
            (Some(ColumnFilterShape::ColumnAndElement), _) => {
                query_getter_pins::read_after(query_getter_pins::COLUMN_AND_ELEMENT, def, q)
            }
            (Some(ColumnFilterShape::Count), _) => query_getter_pins::read_after(query_getter_pins::COUNT, def, q),
        };
        if !clean {
            assume_column_filter_removal();
        }
        Ok(())
    }

    fn plain_static_filter_refused<T>(getter: &str) -> Result<T, Signal> {
        unsupported(format!(
            "{getter} on a query column or filter element that is not aggregated and has a static ColumnFilter (not pinned)"
        ))
    }

    /// `GetFilter(Column)`: the text of the filter that applies, the static ColumnFilter included
    /// (corpus:"LT QCF ColumnFilter GetFilter"/ColumnFilterConst_GetFilter_Lifecycle; for an aggregated column also
    /// corpus:"LT Y78 Query Agg Outer"/Y78_Left_StaticColumnFilterOnAggregates).
    fn query_get_filter(&self, def: &ir::Query, q: &QueryState, col: usize) -> Result<Value, Signal> {
        let c = &def.columns[col];
        let state = column_state(&q.filters, col);
        self.static_filter_getter(def, q, col, "GetFilter")?;
        if c.static_filter.is_some() && self.filters_assumed(def, &q.filters) {
            assume_column_filter_removal();
        }
        // The corpus reads such a filter back only through GetFilters (queries/flowfields-filters/
        // corpus:"LT QOJ Outer Flow Below Join"/TryRows_QInnerOuterF), which names it by another field.
        if c.flow_below_join {
            return unsupported(format!(
                "GetFilter of query column {} over a FlowField of a dataitem below the top dataitem's child (not pinned)",
                c.name
            ));
        }
        let text = match self.column_filter_in_force(c, state)? {
            Some(e) => self.filter_text(&e)?,
            None => String::new(),
        };
        Ok(Value::Text(text.into()))
    }

    /// The filters `GetFilters` prints, in its order: the runtime filters and the static ColumnFilter of each column whose
    /// ColumnFilter still applies (corpus:"LT Y78 Query Agg Outer"/Y78_Left_StaticColumnFilterOnAggregates, `SumQ: >0`). A
    /// static filter on an aggregated column next to other filters is not pinned (the order of the pairs).
    fn get_filters_list(&self, def: &ir::Query, q: &QueryState) -> Result<Vec<(usize, FilterExpr)>, Signal> {
        let filters = q.filters.as_slice();
        if self.filters_assumed(def, filters) {
            assume_column_filter_removal();
        }
        // The runtime filters in the order they were set, then the static filters in column order.
        let mut out: Vec<(usize, FilterExpr)> = filters
            .iter()
            .filter_map(|(c, s)| match s {
                ColumnFilterState::Set(e, _) => Some((*c, e.clone())),
                ColumnFilterState::Removed { .. } => None,
            })
            .collect();
        let runtime = out.len();
        let mut plain_static = false;
        for (ci, c) in def.columns.iter().enumerate() {
            let state = column_state(filters, ci);
            self.static_filter_getter(def, q, ci, "GetFilters")?;
            plain_static |= c.method.is_none() && c.static_filter.is_some();
            if matches!(state, Some(ColumnFilterState::Set(..))) {
                continue;
            }
            if let Some(e) = self.column_filter_in_force(c, state)? {
                out.push((ci, e));
            }
        }
        if plain_static {
            let applying = out.len() - runtime;
            return Self::plain_static_in_text_order(def, out, applying);
        }
        if out.len() > runtime && out.len() > 1 {
            return unsupported(
                "GetFilters of a query with a static ColumnFilter on an aggregated column and other filters (not pinned)",
            );
        }
        self.filters_in_text_order(def, &out, q.filter_replaced)
    }

    /// The print order of the filters of a query with a static ColumnFilter on a column or filter element that is not
    /// aggregated: the static filters that still apply count as set first, in the order the query declares them, and a filter
    /// set again counts as set last; then each is placed as in every other query (`placed_in_text_order`). `filters` holds the
    /// runtime filters in the order they were set last, then the `applying` static ones. The query is one
    /// `column_filter_shape` names.
    ///
    /// Pinned are the states of corpus:"LT QCF ColumnFilter GetFilter"/ColumnFilterConst_RuntimeFilters and
    /// corpus:"LT QCF ColumnFilter GetFilter"/ColumnFilterExpression_AndFilterElement (marked by `static_filter_getter`). The rest is assumption
    /// `query-column-filter-removal`: corpus-pr2645:"LT QCF ColumnFilter GetFilter"/Query_GetFilters_ColumnDeclaredAfterColumnFilter_ListsInDeclarationOrder,
    /// corpus-pr2645:"LT QCF ColumnFilter GetFilter"/Query_GetFilters_LeftJoin_ListsParentColumnsThenChildColumns,
    /// corpus-pr2645:"LT QCF ColumnFilter GetFilter"/Query_GetFilters_FilterElementBesideFirstColumn_LastSetComesAfterTheOther,
    /// corpus-pr2645:"LT QCF ColumnFilter GetFilter"/Query_GetFilters_FilterElementOrFirstColumnSetAgain_MovesBehindTheOther,
    /// corpus-pr2645:"LT QCF ColumnFilter GetFilter"/Query_GetFilters_TwoFilterElementsBesideTwoColumns_ListsLaterColumnLast.
    fn plain_static_in_text_order(
        def: &ir::Query,
        mut filters: Vec<(usize, FilterExpr)>,
        applying: usize,
    ) -> Result<Vec<(usize, FilterExpr)>, Signal> {
        let order: Vec<usize> = filters.iter().map(|(c, _)| *c).collect();
        if !Self::print_order_measured(def, &order) {
            return unsupported(
                "GetFilters of a query with a static ColumnFilter and one field filtered twice, or a filter() element beside a ColumnFilter on the first column (not pinned)",
            );
        }
        filters.rotate_right(applying);
        Ok(Self::placed_in_text_order(def, &filters))
    }

    /// Whether the corpus or corpus PR 2645 measures where the filters on the columns `order` print. One field filtered
    /// twice is measured only where both columns have a ColumnFilter
    /// (corpus-pr2645:"LT QCF ColumnFilter GetFilter"/Query_SetRangeOrSetFilter_ColumnAndFilterElementOverSameField_ChangesOnlyItsOwnFilter),
    /// and in every measured query with a filter() element the first column has no ColumnFilter.
    fn print_order_measured(def: &ir::Query, order: &[usize]) -> bool {
        let columns: Vec<&ir::QueryColumn> = order.iter().map(|&c| &def.columns[c]).collect();
        let plain_twice = columns.iter().enumerate().any(|(i, a)| {
            columns[i + 1..].iter().any(|b| {
                (a.item, a.field) == (b.item, b.field) && (a.static_filter.is_none() || b.static_filter.is_none())
            })
        });
        let first = def.columns.iter().position(|c| !c.filter_element);
        let first_with_column_filter = order
            .iter()
            .any(|&c| Some(c) == first && def.columns[c].static_filter.is_some());
        !plain_twice && !(first_with_column_filter && columns.iter().any(|c| c.filter_element))
    }

    /// A DataItemTableFilter (`table_filter`) or a ColumnFilter text, parsed. `@` alone and `<>@` alone on a Code field are measured
    /// in a DataItemTableFilter only (BgTaskQueryCache.al:6403, BQ Tests 9c; AtSignAloneReads.al:871).
    fn parse_query_filter(&self, text: &str, ty: &RtType, table_filter: bool) -> Result<FilterExpr, Signal> {
        let text = crate::query_date_filter::static_text(text, ty)?;
        let parse = if table_filter {
            Self::parse_filter_text_both_at_signs_measured
        } else {
            Self::parse_filter_text
        };
        parse(self, &text, ty).map_err(|e| Signal::unsupported(format!("query filter: {e}")))
    }

    /// Nested-loop join: every row of dataitem `level` that passes its filters and links to the
    /// rows chosen above it, then the next dataitem.
    fn expand(
        &mut self,
        def: &ir::Query,
        plan: &Plan,
        level: usize,
        chosen: &mut Vec<Vec<Value>>,
        out: &mut Vec<JoinedRow>,
    ) -> Result<(), Signal> {
        self.expand_to(def, plan, level, def.items.len(), chosen, out)
    }

    /// [`Self::expand`] down to the dataitems before `stop`.
    fn expand_to(
        &mut self,
        def: &ir::Query,
        plan: &Plan,
        level: usize,
        stop: usize,
        chosen: &mut Vec<Vec<Value>>,
        out: &mut Vec<JoinedRow>,
    ) -> Result<(), Signal> {
        if level == stop {
            out.push(chosen.clone());
            return Ok(());
        }
        let item = &def.items[level];
        let t: Arc<TableDef> = self.engine.tables[item.table].clone().expect("table");
        let mut filters = plan.scan[level].clone();
        // A parent (or the item the link reads) that had no match has nothing to link to.
        let parent_missing =
            item.parent.is_some_and(|p| chosen[p].is_empty()) || item.link_items.iter().any(|&a| chosen[a].is_empty());
        if let Some(parent) = item.parent.filter(|_| !parent_missing) {
            // The link reads the parent's row, or an item further out (corpus branch al-runtime-rs-staging,
            // the file header of corpus:"PX Query Probe"). corpus:"QDTF Multi Link Tests": every
            // equality of the link holds.
            // Parts of one DataItemLink may name different enclosing data items: each part joins to its item
            // (corpus:"LT P100 Mixed Link"/P100_Inner, P100_GrandOnly, P100_InnerColumnFilterOnA, P100_InnerColumnFilterOnC).
            for (k, (own, theirs)) in item.link.iter().enumerate() {
                let linked = item.link_items.get(k).copied().unwrap_or(parent);
                let v = ops::convert(chosen[linked][*theirs].clone(), &t.fields[*own].ty)?;
                filters.push(FieldFilter {
                    equal_ends: None,
                    lang: al_builtins::filter::filter_language(),
                    field: *own,
                    expr: FilterExpr::Eq(v),
                    group: 0,
                });
            }
        }
        let mut rows: Vec<Vec<Value>> = Vec::new();
        if !parent_missing {
            let cx = self.cx.clone();
            self.refuse_filter_over_rolled(&cx, &t, &filters)?;
            self.each_row(&cx, &t, &filters, |row| {
                if plan.keys.as_ref().is_some_and(|k| !k.admits(level, row)) {
                    return Ok(());
                }
                // A query over a Time a database column holds past the day: its value and order are not probed (`sqltime`).
                if row.iter().any(crate::sqltime::is_rolled) {
                    return unsupported("a query over a Time stored as 23:59:59.999 (not probed)");
                }
                rows.push(row.to_vec());
                Ok(())
            })?;
        }
        if rows.is_empty() && item.left_outer && item.parent.is_some() {
            // corpus:"QJ Query Join Tests"/LeftOuterJoin_KeepsUnmatchedParent_WithDefaultChildColumns: the unmatched parent is kept, the child's
            // columns hold their defaults (`NO_MATCH` stands for the row, see `row_of`).
            rows.push(NO_MATCH);
        }
        for row in rows {
            chosen.push(row);
            self.expand_to(def, plan, level + 1, stop, chosen, out)?;
            chosen.pop();
        }
        Ok(())
    }

    /// The rows a right or full outer join adds: the rows of the dataitem that no row of the joined dataitems above links to, with
    /// those at their defaults (corpus:"LT P71 Join None"/Join_Right_NoFilter, Join_Full_NoFilter; corpus:"LT P71 Shape Loc From Item":
    /// Shape_Full_ZoneN, with the dataitem below an inner join).
    fn expand_unlinked(&mut self, def: &ir::Query, plan: &Plan, out: &mut Vec<JoinedRow>) -> Result<(), Signal> {
        let rights: Vec<usize> = (0..def.items.len()).filter(|&i| def.items[i].right_outer).collect();
        let Some(&level) = rights.first() else {
            return Ok(());
        };
        if rights.len() != 1 || def.items[level].parent != Some(level - 1) || level + 1 != def.items.len() {
            return unsupported(
                "a right or full outer join that is not the innermost of a chain of dataitems (not pinned)",
            );
        }
        let item = &def.items[level];
        if !item.link_items.is_empty() {
            return unsupported("a right or full outer join whose link reads a dataitem further out (not pinned)");
        }
        let mut prefix: Vec<JoinedRow> = Vec::new();
        self.expand_to(def, plan, 0, level, &mut Vec::new(), &mut prefix)?;
        let ct: Arc<TableDef> = self.engine.tables[item.table].clone().expect("table");
        let cx = self.cx.clone();
        let mut children: Vec<Vec<Value>> = Vec::new();
        self.refuse_filter_over_rolled(&cx, &ct, &plan.scan[level])?;
        self.each_row(&cx, &ct, &plan.scan[level], |row| {
            // A query over a Time a database column holds past the day: its value and order are not probed (`sqltime`).
            if row.iter().any(crate::sqltime::is_rolled) {
                return unsupported("a query over a Time stored as 23:59:59.999 (not probed)");
            }
            children.push(row.to_vec());
            Ok(())
        })?;
        for c in children {
            let mut linked = false;
            for p in &prefix {
                let parent = &p[level - 1];
                if parent.is_empty() {
                    continue;
                }
                let mut all = true;
                for (own, theirs) in &item.link {
                    let v = ops::convert(parent[*theirs].clone(), &ct.fields[*own].ty)?;
                    all &= ops::compare(&v, &c[*own]).ok() == Some(Ordering::Equal);
                }
                if all {
                    linked = true;
                    break;
                }
            }
            if !linked {
                let mut row = vec![NO_MATCH; level];
                row.push(c);
                out.push(row);
            }
        }
        Ok(())
    }

    /// The column values of one joined row. Aggregated columns and filter elements are `Null` here.
    fn project(&mut self, def: &ir::Query, plan: &Plan, joined: &[Vec<Value>]) -> Result<Vec<Value>, Signal> {
        let engine = self.engine.clone();
        let mut out = Vec::with_capacity(def.columns.len());
        for (ci, c) in def.columns.iter().enumerate() {
            // A filter() element over a FlowField is calculated for its filter only (`plan.post`).
            if c.method.is_some() || (c.filter_element && !plan.post.iter().any(|(p, _)| *p == ci)) {
                out.push(Value::Null);
                continue;
            }
            let item = &def.items[c.item];
            let field = c.field.expect("a column over a field");
            // A column over a RecordId field returns the stored RecordId and groups and orders by it like the field
            // (corpus:"LT AZ Query Tests"/RecordIdColumn_GroupAndOrderBy).
            let row = &self.filled(item.table, &joined[c.item]);
            let schema = &engine.program.objects[item.table].table.as_ref().expect("table").fields[field];
            let mut v = if schema.stored {
                // A column a platform row leaves unknown cannot be a column of the result.
                if let Some(why) = row[field].unknown() {
                    return unsupported(why.to_string());
                }
                crate::platform::value_read::database_row_value_read(&engine, item.table, row, field);
                row[field].clone()
            } else if joined[c.item].is_empty() {
                // A FlowField of a left-outer-joined dataitem with no matching row is the field's default: 0 for a Sum and a
                // Count (queries/P130QueryOuterFlow.al:167,225), false, 0 and blank for an Exist, a Min, Max or Average and a
                // Lookup (corpus branch al-runtime-rs-staging-r6988, corpus:"QOF Outer Flow Kinds"
                // OuterFlowField_ExistMinMaxAverage_Rows, OuterFlowField_Lookup_Rows).
                let t = engine.tables[item.table].clone().expect("table");
                self.default_value(&t.fields[field].ty)
            } else {
                // A FlowField is calculated per joined row, with the flow filters of its dataitem
                // (corpus:"QFF Query FlowField Tests", corpus:"QJF Join FF GroupBy Tests").
                self.check_calc_field(item.table, field)?;
                let probe = self.probe(item.table, row, &plan.flow[c.item]);
                self.calc_value(&probe, field)?
            };
            if c.reverse_sign {
                // corpus:"QJ Query Reverse Sign Tests"/ReverseSignOnPlainColumn_NegatesTheValue, corpus:"QJ Query Reverse Sign Tests"/PlainColumnWithoutReverseSign_KeepsTheOriginalSign, corpus:"QJ Query Reverse Sign Tests"/ReverseSignOnSumColumn_SameSignRows_NegatesTheTotal.
                v = negate(v)?;
            }
            out.push(v);
        }
        Ok(out)
    }

    /// The row of a dataitem in a joined row: the defaults when the dataitem had no match.
    fn filled(&mut self, table: usize, row: &[Value]) -> Vec<Value> {
        if row.is_empty() {
            let t = self.engine.tables[table].clone().expect("table");
            t.fields.iter().map(|f| self.default_value(&f.ty)).collect()
        } else {
            row.to_vec()
        }
    }

    fn probe(
        &mut self,
        table: usize,
        row: &[Value],
        flow: &[FieldFilter],
    ) -> Rc<RefCell<al_builtins::value::RecordState>> {
        let Value::Record(rc) = self.default_value(&RtType::Record(table as u32, false)) else {
            unreachable!("a record default");
        };
        {
            let mut r = rc.borrow_mut();
            r.fields = row.to_vec().into();
            r.filters = flow.to_vec().into();
            r.temporary = false;
            r.temp_id = None;
        }
        rc
    }

    /// The values a column's aggregate reads, one per joined row that has the dataitem. A FlowField is calculated per row
    /// with the flow filters of its dataitem, as `project` does (Method over a FlowField: corpus
    /// corpus:"LT QFlowB AvgMinMax Test").
    fn aggregated_values(
        &mut self,
        def: &ir::Query,
        plan: &Plan,
        c: &ir::QueryColumn,
        rows: &[JoinedRow],
    ) -> Result<Vec<Value>, Signal> {
        let field = c.field.expect("a column over a field");
        let item = &def.items[c.item];
        let stored = self.engine.program.objects[item.table]
            .table
            .as_ref()
            .expect("table")
            .fields[field]
            .stored;
        let mut out = Vec::new();
        for j in rows.iter().filter(|j| !j[c.item].is_empty()) {
            if stored {
                out.push(j[c.item][field].clone());
            } else {
                let row = self.filled(item.table, &j[c.item]);
                self.check_calc_field(item.table, field)?;
                let probe = self.probe(item.table, &row, &plan.flow[c.item]);
                // A FlowField over no source row is NULL to an average, a minimum and a maximum (corpus:"LT QFlowB AvgMinMax Test").
                if matches!(
                    c.method,
                    Some(ir::QueryMethod::Average | ir::QueryMethod::Min | ir::QueryMethod::Max)
                ) && !self.calc_has_source_rows(&probe, field)?
                {
                    continue;
                }
                out.push(self.calc_value(&probe, field)?);
            }
        }
        Ok(out)
    }

    /// The joined rows: one row of each dataitem's table, after the filters that act on the joined rows.
    fn joined_rows(&mut self, def: &ir::Query, plan: &Plan) -> Result<Vec<JoinedRow>, Signal> {
        let mut joined: Vec<JoinedRow> = Vec::new();
        self.expand(def, plan, 0, &mut Vec::new(), &mut joined)?;
        self.expand_unlinked(def, plan, &mut joined)?;
        let measured = &plan.measured;
        if !plan.outer.is_empty() || !measured.kept_outer.is_empty() || measured.orphans_never_pass {
            let mut kept = Vec::new();
            for j in joined {
                let mut ok = true;
                for (item, field, expr) in &plan.outer {
                    let row = self.filled(def.items[*item].table, &j[*item]);
                    if let Some(why) = row[*field].unknown() {
                        return unsupported(why.to_string());
                    }
                    ok &= expr.matches(&row[*field])?;
                }
                if ok && self.measured_row(def, plan, &j)? {
                    kept.push(j);
                }
            }
            joined = kept;
        }
        Ok(joined)
    }

    /// Whether the joined row `j`, which passed the filters after the join, stays in the result (`MeasuredJoin`). Marks the
    /// assumption only where the answer differs from the one without it: a row without a match that is kept, or a row without
    /// a parent that is dropped.
    fn measured_row(&mut self, def: &ir::Query, plan: &Plan, j: &[Vec<Value>]) -> Result<bool, Signal> {
        let orphan = plan.measured.orphans_never_pass && j[0].is_empty();
        if !orphan && !plan.measured.kept_outer.iter().any(|&i| j[i].is_empty()) {
            return Ok(true);
        }
        // A row a filter on the groups drops is not in the result either way.
        let values: Vec<Value> = (plan.group_values.sources.iter())
            .map(|&(_, item, field)| self.filled(def.items[item].table, &j[item])[field].clone())
            .collect();
        if values.is_empty() || plan.group_values.pass(&values)? {
            assume(Assumption::QueryOuterJoinColumnFilter);
        }
        Ok(!orphan)
    }

    /// Turns the group filters of a dataitem's scan (`GroupValueFilters::scan`) into scan conditions. A first read, with
    /// them as row filters, finds the values that pass; the query's read then admits the rows that hold one of them, up
    /// to trailing spaces. So the store drops a row that no passing group can hold before any other check, and checks
    /// the other rows of a passing group. Where one dataitem holds the whole group key, its scan drops the rows of every
    /// other key too, before the check of a Time past the day (`ScanKeys`).
    fn admit_passing_values(&mut self, def: &ir::Query, plan: &mut Plan) -> Result<(), Signal> {
        if plan.group_values.scan.is_empty() {
            return Ok(());
        }
        let conditions: Vec<(usize, FieldFilter)> = plan
            .group_values
            .scan
            .iter()
            .map(|f| {
                let (_, item, field) = plan.group_values.sources[f.field];
                (item, FieldFilter { field, ..f.clone() })
            })
            .collect();
        let without = plan.scan.clone();
        for (item, filter) in &conditions {
            plan.scan[*item].push(filter.clone());
        }
        let passing = self.joined_rows(def, plan)?;
        plan.scan = without;
        // A filter after the join (`GroupValueFilters::outer`) lets keys through that this read does not know.
        if plan.group_values.outer.is_empty() {
            let item = conditions[0].0;
            let table = self.engine.program.objects[def.items[item].table].table.as_ref();
            let fields = &table.expect("table").fields;
            plan.keys = ScanKeys::of(def, item, |f| fields.get(f).map(|f| &f.ty), &passing);
        }
        for (item, filter) in conditions {
            let values: HashSet<String> = passing
                .iter()
                .filter(|j| !j[item].is_empty())
                .map(|j| trimmed_text(&self.filled(def.items[item].table, &j[item])[filter.field]))
                .collect();
            plan.scan[item].push(FieldFilter {
                expr: FilterExpr::TrimmedIn(Arc::new(values)),
                ..filter
            });
        }
        Ok(())
    }

    /// The rows a group that passes `filters` can be made of: the rows that pass, and the rows whose filtered values
    /// differ from a passing row's only in trailing spaces. No other row reaches grouping, sorting or a total.
    fn rows_of_passing_values(
        &mut self,
        def: &ir::Query,
        filters: &GroupValueFilters,
        joined: Vec<JoinedRow>,
    ) -> Result<Vec<JoinedRow>, Signal> {
        let mut seen = Vec::with_capacity(joined.len());
        let mut passing = HashSet::new();
        for j in joined {
            let mut values = Vec::with_capacity(filters.sources.len());
            for &(_, item, field) in &filters.sources {
                let row = self.filled(def.items[item].table, &j[item]);
                if let Some(why) = row[field].unknown() {
                    return unsupported(why.to_string());
                }
                values.push(row[field].clone());
            }
            let trimmed: Vec<String> = values.iter().map(trimmed_text).collect();
            if filters.pass(&values)? {
                passing.insert(trimmed.clone());
            }
            seen.push((trimmed, j));
        }
        Ok(seen
            .into_iter()
            .filter_map(|(trimmed, j)| passing.contains(&trimmed).then_some(j))
            .collect())
    }

    /// Groups the joined rows by the non-aggregated columns and aggregates the rest. A group returns the values of
    /// its first joined row, the lowest primary key (assumption `query-text-trailing-blanks`).
    fn group_rows(&mut self, def: &ir::Query, plan: &Plan, joined: Vec<JoinedRow>) -> Result<Vec<QueryRow>, Signal> {
        use ir::QueryMethod as M;
        let group_cols = group_columns(def);
        // (group key, the projected rows and their source rows)
        let mut keyed: Vec<(Vec<Value>, JoinedRow)> = Vec::new();
        for j in joined {
            let columns = self.project(def, plan, &j)?;
            if !columns_pass(&plan.post, &columns)? {
                continue;
            }
            let key = group_cols.iter().map(|c| columns[*c].clone()).collect();
            keyed.push((key, j));
        }
        // Rows with the same group columns form one group (SQL's GROUP BY).
        sort_by_key(&mut keyed, |k| &k.0, &[])?;
        let mut groups: Vec<(Vec<Value>, Vec<JoinedRow>)> = Vec::new();
        for (key, j) in keyed {
            match groups.last_mut() {
                Some((k, rows)) if key_cmp(k, &key, &[])? == Ordering::Equal => rows.push(j),
                _ => groups.push((key, vec![j])),
            }
        }
        // corpus:"QJ Query Aggregation Tests": without a grouping column the whole table
        // is one group, even when it is empty.
        if groups.is_empty() && group_cols.is_empty() {
            groups.push((Vec::new(), Vec::new()));
        }
        let mut out = Vec::new();
        for (key, rows) in groups {
            let mut columns = vec![Value::Null; def.columns.len()];
            for (c, v) in group_cols.iter().zip(&key) {
                columns[*c] = v.clone();
            }
            // Before the totals: a dropped group's rows are never added up.
            let returned: Vec<Value> = plan.group_values.sources.iter().map(|s| columns[s.0].clone()).collect();
            if !plan.group_values.pass(&returned)? {
                continue;
            }
            for (ci, c) in def.columns.iter().enumerate() {
                let Some(method) = c.method else { continue };
                // A dataitem that had no match under a left outer join adds no row to its aggregates
                // (corpus:"Probe Query Outer Desc SaveAs": `2/sum0/cnt0`).
                let all: Vec<Value> = if method == M::Count {
                    Vec::new()
                } else {
                    self.aggregated_values(def, plan, c, &rows)?
                };
                let values = || all.clone();
                let mut v = match method {
                    M::Count => Value::Integer(rows.iter().filter(|j| !j[c.item].is_empty()).count() as i32),
                    M::Sum | M::Average => {
                        let vs = values();
                        let mut sum = Decimal::ZERO;
                        for x in &vs {
                            match x {
                                Value::Decimal(d) => sum += d,
                                Value::Integer(i) => sum += Decimal::from(*i),
                                Value::BigInteger(i) => sum += Decimal::from(*i),
                                Value::Duration(i) => sum += Decimal::from(*i),
                                other => return unsupported(format!("Sum over {}", other.describe())),
                            }
                        }
                        // BC averages in SQL over the column's own type, so the sum must fit it. Only the Sum
                        // overflow is pinned (corpus:"W7 Query Aggregates"/Aggregates_OverBigInteger, whose query also has a Sum column,
                        // corpus:query:"W7 Q Aggregates Big"): an Average whose sum does not fit is refused.
                        if method == M::Average && !sum_fits_column(&c.ty, sum) {
                            return unsupported("an Average whose sum overflows the column type (not pinned)");
                        }
                        // Over no rows both give 0 (corpus:"Probe Query Contracts":
                        // Query_ScalarAggregates_OverNoRows_ReturnOneRowOfZeros).
                        let total = if method == M::Sum || vs.is_empty() {
                            sum
                        } else {
                            let avg = sum / Decimal::from(vs.len() as i64);
                            match &c.ty {
                                // An Integer column averages to an Integer, truncated: 1.33 and 1.5
                                // both give 1 (Query_Average_IntegerColumnTruncates_...). So do a BigInteger column
                                // (queries/W7QueryAggregates.al:163 `1`, :172 -14 / 3 = `-4`; corpus:"LT CG Query Leads"/Aggregates_OverIntegerAndBigInteger_TypesAndValues) and
                                // a Duration column (W7QueryAggregates.al:239 5000 / 3 = 1.666 s).
                                RtType::Decimal => {
                                    // A Decimal column keeps 18 places less the digits before the point:
                                    // 1.33333333333333333 (17 places), and -0.333333333333333333 (18) for the
                                    // average of -2, 0 and 1 (corpus:"LT XpT Query Aggregates":
                                    // Group_NegativeAndZero). Whether BC rounds or cuts the last place is not pinned: refuse where they differ.
                                    let int_digits = if avg.trunc().is_zero() {
                                        0
                                    } else {
                                        avg.trunc().abs().to_string().len() as u32
                                    };
                                    let places = 18u32.saturating_sub(int_digits);
                                    let cut =
                                        avg.round_dp_with_strategy(places, rust_decimal::RoundingStrategy::ToZero);
                                    let rounded = avg.round_dp_with_strategy(
                                        places,
                                        rust_decimal::RoundingStrategy::MidpointAwayFromZero,
                                    );
                                    if cut != rounded {
                                        return unsupported(
                                            "an Average of a Decimal column that needs rounding at the last kept place (not pinned)",
                                        );
                                    }
                                    cut
                                }
                                _ => avg.trunc(),
                            }
                        };
                        match &c.ty {
                            RtType::Decimal => Value::Decimal(total),
                            RtType::Integer => {
                                match i32::try_from(total.trunc().mantissa() / 10i128.pow(total.trunc().scale())) {
                                    Ok(i) => Value::Integer(i),
                                    Err(_) => return unsupported("a Sum that overflows an Integer column"),
                                }
                            }
                            RtType::BigInteger => {
                                match i64::try_from(total.trunc().mantissa() / 10i128.pow(total.trunc().scale())) {
                                    Ok(i) => Value::BigInteger(i),
                                    // corpus:"W7 Query Aggregates"/Aggregates_OverBigInteger: the Sum of 9223372036854775807 and 1, pinned
                                    // from BC 29 only (the `#if BC29PLUS` guard at corpus:"W7 Query Aggregates"/Aggregates_OverBigInteger). The pin wraps Open and Read
                                    // in one TryFunction (corpus:"W7 Query Aggregates"/TryReadBig), so which of the two raises is not pinned.
                                    Err(_) if self.has(al_version::Gate::QueryAggregateOverBigInteger) => {
                                        return Err(crate::transactions::al_error_code(
                                            "An arithmetic overflow occurred while calculating a value, for example when a sum of an Integer field exceeds the maximum value the data type can hold. Use a larger data type, such as BigInteger or Decimal, for the field or the calculation.",
                                            "CalculationOverflow:Sql",
                                        ));
                                    }
                                    Err(_) => {
                                        return unsupported(
                                            "a Sum that overflows a BigInteger column on this BC major (its error is not pinned here)",
                                        );
                                    }
                                }
                            }
                            RtType::Duration => {
                                match i64::try_from(total.trunc().mantissa() / 10i128.pow(total.trunc().scale())) {
                                    Ok(i) => Value::Duration(i),
                                    Err(_) => return unsupported("a Sum that overflows a Duration column"),
                                }
                            }
                            other => return unsupported(format!("Sum or Average of a {} column", other.describe())),
                        }
                    }
                    M::Min | M::Max => {
                        let vs = values();
                        let mut best: Option<Value> = None;
                        for x in vs {
                            best = Some(match best {
                                None => x,
                                Some(b) => {
                                    let o = ops::compare(&x, &b)?;
                                    if (method == M::Min && o == Ordering::Less)
                                        || (method == M::Max && o == Ordering::Greater)
                                    {
                                        x
                                    } else {
                                        b
                                    }
                                }
                            });
                        }
                        match best {
                            Some(b) => b,
                            // Over no rows: 0 (the type's default).
                            None => self.default_value(&c.ty),
                        }
                    }
                };
                if c.reverse_sign {
                    // corpus:"QJ Query Reverse Sign Tests"/ReverseSignOnSumColumn_SameSignRows_NegatesTheTotal, corpus:"QJ Query Reverse Sign Tests"/ReverseSignOnSumColumn_MixedSignRows_NegatesTheTotal: the group total is negated.
                    v = negate(v)?;
                }
                columns[ci] = v;
            }
            // HAVING: the filters on aggregated columns see the group's result (corpus
            // queries/TestQueryAggregation.al:182-221, TestQueryColumnFilter.al:36-100).
            if !columns_pass(&plan.having, &columns)? {
                continue;
            }
            // Order by the OrderBy columns, then the remaining grouping columns.
            let mut sort: Vec<Value> = def.order_by.iter().map(|(c, _)| columns[*c].clone()).collect();
            sort.extend(key);
            out.push(QueryRow { columns, key: sort });
        }
        Ok(out)
    }
}

/// Whether a `*` or `?` pattern is part of a filter.
fn holds_wildcard(filter: &FilterExpr) -> bool {
    match filter {
        FilterExpr::Like(..) | FilterExpr::NotLike(..) => true,
        FilterExpr::Or(xs) | FilterExpr::And(xs) => xs.iter().any(holds_wildcard),
        FilterExpr::NumCode(inner) | FilterExpr::UnpinnedMatch(inner, _) | FilterExpr::UnpinnedText(inner) => {
            holds_wildcard(inner)
        }
        _ => false,
    }
}

/// Whether a SetFilter is an unquoted expression of spaces only on a Text column that no filter is on: it is no
/// filter (assumption `query-text-trailing-blanks`). With a filter to replace it stays refused: not measured.
fn unfiltered_blank_expression(c: &ir::QueryColumn, qs: &RefCell<QueryState>, col: usize, args: &[Value]) -> bool {
    matches!(c.ty, RtType::Text(_))
        && args.len() == 2
        && text_of(&args[1]).is_some_and(|t| !t.is_empty() && t.bytes().all(|b| b == b' '))
        && c.static_filter.is_none()
        && !qs.borrow().filters.iter().any(|(f, _)| *f == col)
}

/// The text of a value without its trailing blanks.
fn trimmed_text(v: &Value) -> String {
    collation::without_trailing_blanks(&text_of(v).unwrap_or_default()).to_string()
}

/// Whether an aggregated query applies this filter to the value the group returns, not row by row: a wildcard filter
/// (SetFilter or ColumnFilter) on a stored Text group column, the one kind that can answer differently for two values
/// of one group (assumption `query-text-trailing-blanks`). A filter() element and a DataItemTableFilter filter the
/// rows before grouping.
fn filters_group_value(c: &ir::QueryColumn, field: &ir::Field, filter: &FilterExpr) -> bool {
    !c.filter_element && field.stored && matches!(field.ty, RtType::Text(_)) && holds_wildcard(filter)
}

/// Whether every column filter `(column, filter)` matches its column; a filter whose matching is not pinned refuses.
fn columns_pass(filters: &[(usize, FilterExpr)], columns: &[Value]) -> Result<bool, Signal> {
    for (c, e) in filters {
        if !e.matches(&columns[*c])? {
            return Ok(false);
        }
    }
    Ok(true)
}

/// Whether a Sum or Average total fits the column's own type (Integer, BigInteger, Duration); other types: yes.
fn sum_fits_column(ty: &RtType, sum: Decimal) -> bool {
    let whole = sum.trunc();
    match ty {
        RtType::Integer => i32::try_from(whole).is_ok(),
        RtType::BigInteger | RtType::Duration => i64::try_from(whole).is_ok(),
        _ => true,
    }
}

/// The group columns (`groups`, positions in `def.columns`), run-time filters and OrderBy of an aggregated query whose re-read
/// after a write is measured:
/// - one group column, no run-time filter, no OrderBy (corpus:query:"LT QAW Sum By Kind", corpus:"LT QAW Aggregated Write Loop"/Aggregated_OrderByDescending_WritesInLoop, corpus:"LT QAW Aggregated Write Loop"/RunSums, corpus:"LT QAW Aggregated Write Loop"/AggregatedSum_NoOrderBy_NoFilter_WritesInLoop) or
///   OrderBy ascending on it (corpus:query:"LT P160 QLiveAgg");
/// - every group column but the last two filtered by a SetRange to one value, no OrderBy (corpus:query:"LT QAW Overlap",
///   corpus:"LT QAW Aggregated Write Loop"/Seed, corpus:"LT QAW Aggregated Write Loop"/OpenFiltered);
/// - every group column but the last filtered by a SetRange to one value, OrderBy descending on the last
///   (QueryAggregatedWriteInLoop.al:57-72, :318-328).
///
/// In the two filtered cells the filtered columns and the first free one hold every field of the table's primary key, so no
/// two groups tie on what the re-read resumes after (the probe's key is Header No., Line No., :34).
fn aggregated_reread_cell(
    def: &ir::Query,
    table: &al_data::TableDef,
    groups: &[usize],
    filters: &[(usize, ColumnFilterState)],
) -> bool {
    use al_builtins::filter::FilterExpr;
    let one_value = |f: &ColumnFilterState| {
        matches!(f, ColumnFilterState::Set(FilterExpr::Range(Some(a), Some(b)), _)
            if al_builtins::ops::compare_key_value(a, b).is_ok_and(|o| o == Ordering::Equal))
    };
    if !filters.iter().all(|(c, f)| groups.contains(c) && one_value(f)) {
        return false;
    }
    let free: Vec<usize> = groups
        .iter()
        .copied()
        .filter(|g| filters.iter().all(|(c, _)| c != g))
        .collect();
    let key_held = |first_free: usize| {
        table.keys.first().is_some_and(|pk| {
            pk.iter().all(|&pos| {
                let held = |ci: usize| def.columns[ci].field == Some(pos);
                held(first_free) || filters.iter().any(|(c, _)| held(*c))
            })
        })
    };
    let n = groups.len();
    match (free.as_slice(), def.order_by.as_slice()) {
        ([f], []) if n == 1 => groups[0] == *f,
        ([f], [(o, true)]) if n == 1 => groups[0] == *f && *o == *f,
        ([a, b], []) if n > 2 => groups[n - 2..] == [*a, *b] && key_held(*a),
        ([a], [(o, false)]) if n > 1 => groups[n - 1] == *a && *o == *a && key_held(*a),
        _ => false,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    // al-runner issue 7644: two sort values that do not compare counted as equal, and a text the collation has no weight for
    // was only reported through a flag one caller never read.
    #[test]
    fn sort_keys_that_do_not_compare_refuse() {
        let unknown = Value::Unknown("a column nothing pins".into());
        assert!(matches!(
            key_cmp(&[unknown], &[Value::Integer(1)], &[]),
            Err(Signal::Unsupported(_))
        ));
        assert_eq!(
            key_cmp(&[Value::Integer(2)], &[Value::Integer(1)], &[false]).unwrap(),
            Ordering::Less
        );
        let mut rows = vec![
            vec![Value::Integer(2)],
            vec![Value::Guid([0; 16])],
            vec![Value::Integer(1)],
        ];
        assert!(matches!(
            sort_by_key(&mut rows, |r| r, &[]),
            Err(Signal::Unsupported(_))
        ));
        let mut rows = vec![vec![Value::Integer(2)], vec![Value::Integer(1)]];
        sort_by_key(&mut rows, |r| r, &[]).unwrap();
        assert!(matches!(rows[0][0], Value::Integer(1)));
    }
}
