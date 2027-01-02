//! The states in which codeunit 75102 of the pinned corpus reads `GetFilter` and `GetFilters` of a query with a static
//! ColumnFilter: after each of these calls on a new query variable, in this order, and after no other
//! (al-runner issue 11363). Entry point: `read_after`.

use al_builtins::query_column_filter::ColumnFilterCall;
use al_builtins::value::QueryState;
use al_ir as ir;

use ColumnFilterCall::{SetFilter, SetFilterBlank, SetRangeBlank, SetRangeValue};
use Target::{Element, Filtered, First};

/// The column a call is on, by its part in the query.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Target {
    /// The query's first column, without a ColumnFilter.
    First,
    /// The column with the ColumnFilter.
    Filtered,
    /// The `filter()` element with a ColumnFilter.
    Element,
}

type Calls = &'static [(Target, ColumnFilterCall)];

/// `const` on a Code column: corpus:"LT QCF ColumnFilter GetFilter"/ColumnFilterConst_GetFilter_Lifecycle,
/// corpus:"LT QCF ColumnFilter GetFilter"/ColumnFilterConst_RuntimeFilters, corpus:"LT QCF ColumnFilter GetFilter"/ColumnFilterConst_RuntimeFilterRemoved.
pub(crate) const CODE: &[Calls] = &[
    &[],
    &[(First, SetRangeValue)],
    &[(First, SetRangeValue), (Filtered, SetRangeValue)],
    &[(First, SetRangeValue), (Filtered, SetRangeValue), (Filtered, SetFilter)],
    &[(First, SetRangeValue), (Filtered, SetFilter), (Filtered, SetRangeBlank)],
    &[
        (First, SetRangeValue),
        (Filtered, SetFilter),
        (Filtered, SetRangeBlank),
        (Filtered, SetFilterBlank),
    ],
    &[
        (First, SetRangeValue),
        (Filtered, SetFilter),
        (Filtered, SetRangeBlank),
        (Filtered, SetFilterBlank),
        (First, SetRangeBlank),
    ],
];

/// `filter` on an Integer column and `const` on an Integer `filter()` element:
/// corpus:"LT QCF ColumnFilter GetFilter"/ColumnFilterExpression_AndFilterElement.
pub(crate) const COLUMN_AND_ELEMENT: &[Calls] = &[
    &[],
    &[(Filtered, SetFilter)],
    &[(Filtered, SetFilter), (Element, SetRangeValue)],
    &[
        (Filtered, SetFilter),
        (Element, SetRangeValue),
        (Filtered, SetRangeBlank),
        (Element, SetRangeBlank),
    ],
];

/// `filter` on a Count column: corpus:"LT QCF ColumnFilter GetFilter"/CountColumnFilter_GetFilter.
pub(crate) const COUNT: &[Calls] = &[
    &[],
    &[(Filtered, SetFilter)],
    &[(Filtered, SetFilter), (Filtered, SetRangeBlank)],
];

/// The most calls a pinned state has. A query variable keeps one more, so a longer sequence equals none of them.
pub(crate) const LONGEST: usize = 5;

/// Whether the calls made on the query variable are exactly those of one of the `pinned` states.
pub(crate) fn read_after(pinned: &[Calls], def: &ir::Query, q: &QueryState) -> bool {
    let first = def.columns.iter().position(|c| !c.filter_element);
    let target = |col: usize| match &def.columns[col] {
        c if c.static_filter.is_some() && c.filter_element => Some(Element),
        c if c.static_filter.is_some() => Some(Filtered),
        _ if Some(col) == first => Some(First),
        _ => None,
    };
    pinned.iter().any(|calls| {
        let same = |((col, call), pin): (&(usize, ColumnFilterCall), &(Target, ColumnFilterCall))| {
            target(*col) == Some(pin.0) && *call == pin.1
        };
        calls.len() == q.filter_calls.len() && q.filter_calls.iter().zip(calls.iter()).all(same)
    })
}
