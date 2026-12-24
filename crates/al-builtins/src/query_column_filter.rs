//! What `SetRange` and `SetFilter` leave on a query column, and the form of the call (al-runner issue 11363). Entry point:
//! `ColumnFilterState`.

use crate::filter::FilterExpr;

/// What the last `SetRange` or `SetFilter` on a query column left there. A column no call touched has no state: its static
/// ColumnFilter, if any, applies.
#[derive(Debug, Clone)]
pub enum ColumnFilterState {
    /// The run-time filter and the call that set it; it replaces the static ColumnFilter.
    Set(FilterExpr, ColumnFilterCall),
    /// A call without a filter took the static ColumnFilter away, and a run-time filter with it
    /// (corpus:"LT QCF ColumnFilter GetFilter"/ColumnFilterConst_RuntimeFilterRemoved). `assumed`: the removal rests on
    /// assumption `query-column-filter-removal`, so every reader of the state marks it, in a later test too.
    Removed { assumed: bool },
}

/// The form of a `SetRange` or `SetFilter` call on a query column.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ColumnFilterCall {
    /// `SetFilter(Column, Text)`.
    SetFilter,
    /// `SetFilter(Column, Text, Value, ...)`.
    SetFilterPlaceholders,
    /// `SetFilter(Column, '')`.
    SetFilterBlank,
    /// `SetRange(Column)`.
    SetRangeBlank,
    /// `SetRange(Column, Value)`.
    SetRangeValue,
    /// `SetRange(Column, From, To)`.
    SetRangeFromTo,
}
