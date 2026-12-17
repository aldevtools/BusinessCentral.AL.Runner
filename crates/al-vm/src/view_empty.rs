//! An empty value in a WHERE condition of a view given to `SetView` (the Retention Policy filter views of the System
//! Application, gap G5-14). Pinned by corpus:"LT Y51 SetView Shapes"/SetView_EmptyFilterValue (SetView_EmptyFilterValue):
//! `1()` and `FILTER()` on a Text, Date or Integer field set a filter BC writes back as `==` and that keeps every row;
//! `CONST()` on a Text field selects the blank value. `CONST()` on an Integer is an Evaluate error, read by the parser
//! (corpus:"LT P86 SetView"/SetView_IntegerPlaces). Other field types keep the parser's refusal, except `FILTER()` on a Code field given to
//! Record.SetView (assumed, [`empty_filter_keeps_every_row`]).
//! `1(==)` and `FILTER(==)`, the text GetView writes for that filter, are the same filter when set again; `CONST(==)` on a
//! Text field is the literal text `==` (Y51SetViewShapes.al:269-345, SetView_DoubleEquals*).

use crate::Session;
use al_builtins::filter::FilterExpr;
use al_builtins::native::Signal;
use al_builtins::value::RtType;

/// An empty `1()` or `FILTER()` value on a field of type `ty` sets the filter BC writes back as `==`, which keeps every row:
/// on a Text, Date or Integer field (corpus:"LT Y51 SetView Shapes"/SetView_EmptyFilterValue), and `FILTER()` on a Code field in a view given to
/// Record.SetView (`record_set_view`; assumption `set-view-malformed-record`, corpus PR 1838 SetView_EmptyFilterValue).
pub(crate) fn empty_filter_keeps_every_row(kind: &str, ty: &RtType, record_set_view: bool) -> bool {
    match (kind, ty) {
        ("1" | "FILTER", RtType::Text(_) | RtType::Date | RtType::Integer) => true,
        ("FILTER", RtType::Code(_)) => record_set_view,
        _ => false,
    }
}

impl Session {
    /// The filter an empty `value` of a `kind(...)` condition sets on a field of type `ty`, or `None` when the value is not
    /// empty or the shape is not pinned (the caller parses it then).
    pub(crate) fn empty_view_value(
        &self,
        kind: &str,
        ty: &RtType,
        value: &str,
        runtime: bool,
    ) -> Result<Option<FilterExpr>, Signal> {
        let value = value.trim();
        if !runtime {
            return Ok(None);
        }
        // `1(=)` on a Text field raises (Y51SetViewShapes.al:284, :293 `text_single_eq`).
        if value == "=" && matches!((kind, ty), ("1" | "FILTER", RtType::Text(_))) {
            return Err(crate::transactions::al_error_code(
                "A value is expected after the '='.",
                "InvalidFilterExpression",
            ));
        }
        let literal = match value {
            "" => "''",
            "==" => "'=='",
            _ => return Ok(None),
        };
        Ok(match (kind, ty) {
            _ if empty_filter_keeps_every_row(kind, ty, false) => Some(FilterExpr::EmptyViewValue),
            ("CONST", RtType::Text(_)) => Some(
                self.parse_filter_text(literal, ty)
                    .map_err(|e| Signal::unsupported(format!("SetView: {e}")))?,
            ),
            _ => None,
        })
    }

    /// `SetFilter` of `==` or `=` alone on a Text field, without placeholders: `==` keeps no filter (true), `=` raises the
    /// filter error (corpus:"LT Y51 SetView Shapes"/SetView_DoubleEquals_RoundTrip `setfilter_eqeq`, `setfilter_eq`). Other texts:
    /// false.
    pub(crate) fn setfilter_equals_text(
        &self,
        t: &al_data::TableDef,
        pos: usize,
        text: &str,
        nargs: usize,
    ) -> Result<bool, Signal> {
        if nargs > 2 || !matches!(t.fields[pos].ty, RtType::Text(_)) {
            return Ok(false);
        }
        match text.trim() {
            "==" => Ok(true),
            "=" => Err(crate::transactions::al_error_code(
                &format!(
                    "The filter \"=\" is not valid for the {} field on the {} table. A value is expected after the '='.",
                    self.field_caption(t, pos),
                    self.caption(t)
                ),
                "Filter:CSide",
            )),
            _ => Ok(false),
        }
    }
}
