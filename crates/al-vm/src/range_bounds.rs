//! `GetRangeMin` and `GetRangeMax` of a record or a FieldRef: the bounds of the filter on the field, whatever filter group it
//! sits in, and the errors of a filter that has none. A list (`4|2|3`) is joined first (`al_builtins::filter_ranges`).
//!
//! Entry point: `Session::range_bound`. Pinned by corpus:"LT P68 Range MinMax", corpus:"LT RMM Range MinMax Types" and
//! corpus:"LT P168 GetRange Groups"; FieldRef: corpus:"LT RfT Field Filters"/GetRangeMinMax.

use crate::Session;
use crate::views::FilterForm;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::filter_ranges::{Joined, join, list_text, list_with_pattern};
use al_builtins::native::{AlError, Signal, unsupported};
use al_builtins::ops;
use al_builtins::value::{RecordState, RtType, Value};
use al_data::{CodeStorage, TableDef};
use std::cell::RefCell;
use std::rc::Rc;

fn error(message: String, code: &str) -> Signal {
    Signal::Error(Box::new(AlError {
        message,
        code: code.into(),
        ..Default::default()
    }))
}

/// The field a bound is asked of.
struct Asked<'a> {
    t: &'a TableDef,
    filter: &'a FieldFilter,
    upper: bool,
}

impl Session {
    /// The upper (`upper`) or lower bound of the filters on field `pos`.
    pub(crate) fn range_bound(
        &self,
        rec: &Rc<RefCell<RecordState>>,
        t: &TableDef,
        pos: usize,
        upper: bool,
    ) -> Result<Value, Signal> {
        let found: Vec<FieldFilter> = rec
            .borrow()
            .filters
            .iter()
            .filter(|f| f.field == pos)
            .cloned()
            .collect();
        match found.as_slice() {
            [] => Err(error(
                format!(
                    "Specify a filter for the {} field in the {} table.",
                    self.field_caption(t, pos),
                    self.caption(t)
                ),
                "DB:NoFilter",
            )),
            [filter] => self.bound_of_filter(&Asked { t, filter, upper }),
            several => self.bound_of_groups(t, several, upper),
        }
    }

    /// One filter (corpus:"LT P68 Range MinMax": RangeFilters_* and NonRangeFilters_Text_Date).
    fn bound_of_filter(&self, asked: &Asked) -> Result<Value, Signal> {
        let expr = &asked.filter.expr;
        match expr {
            FilterExpr::Ne(_) => Err(self.several_ranges(asked, &self.asked_text(asked, expr)?)),
            FilterExpr::Or(_) => self.bound_of_list(asked),
            one => self.bound_of_range(asked, one),
        }
    }

    /// A list of values and ranges: BC joins it, and one range left has bounds.
    fn bound_of_list(&self, asked: &Asked) -> Result<Value, Signal> {
        let expr = &asked.filter.expr;
        let field = &asked.t.fields[asked.filter.field];
        // A Code field the database stores as a number may read its list as numbers: not measured.
        let plain = field.code_storage == CodeStorage::Text;
        // A pattern in a list leaves it without a bound, as a wildcard alone does. The error writes the list as set.
        if plain && matches!(field.ty, RtType::Code(_) | RtType::Text(_)) && list_with_pattern(expr) {
            assume(Assumption::FilterListRangesJoined);
            return self.no_bound(asked, &self.asked_text(asked, &ranges_as_set(expr))?);
        }
        let joined = if plain { join(expr) } else { None };
        let ranges = match joined {
            Some(Joined::One(range)) => {
                assume(Assumption::FilterListRangesJoined);
                return self.bound_of_range(asked, &range);
            }
            Some(Joined::Several(ranges)) => ranges,
            None => vec![expr.clone()],
        };
        let texts: Result<Vec<_>, _> = ranges.iter().map(|r| self.asked_text(asked, r)).collect();
        let list = list_text(&texts?);
        // The list as set, where it is the joined one, is pinned (corpus:"LT P68 Range MinMax").
        if list != self.asked_text(asked, expr)? {
            assume(Assumption::FilterListRangesJoined);
        }
        Err(self.several_ranges(asked, &list))
    }

    /// One range: `>` and `>=` have no upper bound, `<` and `<=` no lower bound, a wildcard and a filter every value passes
    /// neither. The bound of `>2` is 2 itself, and a reversed range (`4..2`) gives its bounds as written. An open range: the
    /// missing side raises the error, the other side answers (corpus:"LT RMM Range MinMax Types"/GetRange_Int_Record_Open,
    /// corpus:"LT RMM Range MinMax Types"/GetRange_Code_Record_Open, corpus:"LT RMM Range MinMax Types"/GetRange_Code_FieldRef_Open,
    /// corpus:"LT RMM Range MinMax Types"/GetRange_Date_Record_Open, corpus:"LT RMM Range MinMax Types"/GetRange_Date_FieldRef_Open,
    /// corpus:"LT RMM Range MinMax Types"/GetRange_Opt_Record_Open, corpus:"LT RMM Range MinMax Types"/GetRange_Opt_FieldRef_Open,
    /// corpus:"LT RMM Range MinMax Types"/GetRange_Enum_Record_Open, corpus:"LT RMM Range MinMax Types"/GetRange_Enum_FieldRef_Open).
    fn bound_of_range(&self, asked: &Asked, range: &FilterExpr) -> Result<Value, Signal> {
        use FilterExpr as F;
        match range {
            F::Eq(v) => Ok(v.clone()),
            // `3..3` alone. Measured on an Integer field.
            F::RangeSame(v @ Value::Integer(_)) => {
                assume(Assumption::FilterListRangesJoined);
                Ok(v.clone())
            }
            F::Gt(v) | F::Ge(v) if !asked.upper => Ok(v.clone()),
            F::Lt(v) | F::Le(v) if asked.upper => Ok(v.clone()),
            F::Range(Some(v), _) if !asked.upper => Ok(v.clone()),
            F::Range(_, Some(v)) if asked.upper => Ok(v.clone()),
            F::Gt(_) | F::Ge(_) | F::Lt(_) | F::Le(_) | F::Like(..) | F::Range(..) => {
                self.no_bound(asked, &self.asked_text(asked, range)?)
            }
            // Only a joined list gets here with it: a view's empty filter alone is not measured.
            F::EmptyViewValue if matches!(asked.filter.expr, F::Or(_)) => self.no_bound(asked, "=="),
            _ => not_one_range(asked.upper),
        }
    }

    /// The filters of several groups on the field intersect; an empty intersection raises the error of
    /// corpus:"LT P168 GetRange Groups". A filter that is not a closed or half-open range is not modelled there.
    fn bound_of_groups(&self, t: &TableDef, found: &[FieldFilter], upper: bool) -> Result<Value, Signal> {
        let mut low: Option<Value> = None;
        let mut high: Option<Value> = None;
        for f in found {
            let (a, b) = match &f.expr {
                FilterExpr::Eq(v) => (Some(v.clone()), Some(v.clone())),
                FilterExpr::Range(a, b) => (a.clone(), b.clone()),
                _ => return not_one_range(upper),
            };
            if let Some(a) = a {
                if low
                    .as_ref()
                    .is_none_or(|l| ops::compare(&a, l).is_ok_and(|o| o.is_gt()))
                {
                    low = Some(a);
                }
            }
            if let Some(b) = b {
                if high
                    .as_ref()
                    .is_none_or(|h| ops::compare(&b, h).is_ok_and(|o| o.is_lt()))
                {
                    high = Some(b);
                }
            }
        }
        if let (Some(l), Some(h)) = (&low, &high) {
            if ops::compare(l, h).is_ok_and(|o| o.is_gt()) {
                return Err(error(
                    format!(
                        "The filter expression \"<><>\" applied to the field {} in the {} table results in empty set.",
                        self.field_caption(t, found[0].field),
                        self.caption(t)
                    ),
                    "DB:NotIntervalFilter",
                ));
            }
        }
        match if upper { high } else { low } {
            Some(v) => Ok(v),
            None => not_one_range(upper),
        }
    }

    /// `e`, the filter asked of or a range of it, as the errors write it: they quote a caption as GetFilter does (corpus PR 2963
    /// FilterTextEnumErrors.al).
    fn asked_text(&self, asked: &Asked, e: &FilterExpr) -> Result<String, Signal> {
        self.enum_ml_filter_check(asked.t, asked.filter)?;
        let shown = self.with_option_captions(asked.t, asked.filter.field, e);
        self.filter_text_with(&shown, FilterForm::Read)
    }

    fn no_bound(&self, asked: &Asked, filter: &str) -> Result<Value, Signal> {
        let side = if asked.upper { "upper" } else { "lower" };
        let field = self.field_caption(asked.t, asked.filter.field);
        let table = self.caption(asked.t);
        Err(error(
            format!("The filter \"{filter}\" on the {field} field in the {table} table has no {side} bound."),
            "DB:Ok",
        ))
    }

    fn several_ranges(&self, asked: &Asked, filter: &str) -> Signal {
        let field = self.field_caption(asked.t, asked.filter.field);
        let table = self.caption(asked.t);
        error(
            format!(
                "The filter expression \"{filter}\" applied to the field {field} in the {table} table results in more than one range."
            ),
            "DB:NotIntervalFilter",
        )
    }
}

fn not_one_range(upper: bool) -> Result<Value, Signal> {
    let method = if upper { "GetRangeMax" } else { "GetRangeMin" };
    unsupported(format!("{method} of a filter that is not a single range"))
}

/// The list `e` with `A3..A3` as the filter text that writes both ends. A part of a list was typed that way, while `SetRange` with
/// one value shows as that value.
fn ranges_as_set(e: &FilterExpr) -> FilterExpr {
    let FilterExpr::Or(parts) = e else { return e.clone() };
    let as_set = |p: &FilterExpr| match p {
        FilterExpr::Range(Some(low), Some(high)) if ops::compare(low, high).is_ok_and(|o| o.is_eq()) => {
            FilterExpr::RangeSame(low.clone())
        }
        other => other.clone(),
    };
    FilterExpr::Or(parts.iter().map(as_set).collect())
}
