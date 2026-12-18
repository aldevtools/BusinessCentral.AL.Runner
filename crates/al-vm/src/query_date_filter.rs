//! The static filter text of a query (DataItemTableFilter, ColumnFilter) on a Date field. A query has no session dates when its
//! static filters are read, so the texts are read here before the filter parser sees them.

use al_builtins::native::{AlError, Signal};
use al_builtins::value::RtType;
use std::borrow::Cow;

pub(crate) const NO_MATCH: &str = " does not match your device's date settings.\\\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format 'yyyy-mm-dd'.";

/// The text to parse for a static query filter on a field of type `ty`.
/// - `0D` is the empty date, not today: `filter(0D)`, `filter(= 0D)` match the rows without a date, `filter(<> 0D)` and
///   `filter(<>0D)` the others (corpus:"LT Y62 Date Filter Short"/Query_DataItemTableFilter_NotZeroDate,
///   _ZeroDateForms, Query_ColumnFilter_ZeroDate_AndRuntimeFilters, writer Y62). Other forms with `0D` in them are not pinned.
/// - A date literal (`20260101D`, `20180829D`) or eight digits that are no month, day and year (`29082018`) raise when the query reads
///   (corpus:"LT Y62 Date Filter Short"/Query_DataItemTableFilter_ZeroDateForms `filter(0D .. 20260101D)`, `filter(20260101D ..)`;
///   corpus:"LT CG Query Leads"/DataItemTableFilter_DateAsNumberAndAsDateLiteral).
pub(crate) fn static_text<'a>(text: &'a str, ty: &RtType) -> Result<Cow<'a, str>, Signal> {
    if !matches!(ty, RtType::Date) {
        return Ok(Cow::Borrowed(text));
    }
    for token in text.split(|c: char| !c.is_ascii_alphanumeric()) {
        let literal = token.len() > 1
            && token.ends_with(['D', 'd'])
            && token[..token.len() - 1].bytes().all(|b| b.is_ascii_digit())
            && !token.eq_ignore_ascii_case("0D");
        if literal || (token.len() == 8 && token.bytes().all(|b| b.is_ascii_digit()) && !mmddyyyy(token)) {
            return Err(Signal::Error(Box::new(AlError {
                message: format!("The format of the Date '{token}'{NO_MATCH}"),
                code: "InvalidFilterExpression:Evaluate".into(),
                call_stack: String::new(),
                ..Default::default()
            })));
        }
    }
    let bare: String = text.chars().filter(|c| !c.is_whitespace()).collect();
    if bare.eq_ignore_ascii_case("0D") || bare.eq_ignore_ascii_case("=0D") {
        return Ok(Cow::Borrowed("''"));
    }
    if bare.eq_ignore_ascii_case("<>0D") {
        return Ok(Cow::Borrowed("<>''"));
    }
    if text
        .split(|c: char| !c.is_ascii_alphanumeric())
        .any(|t| t.eq_ignore_ascii_case("0D"))
    {
        return Err(Signal::unsupported(format!(
            "query filter `{text}` with 0D in this form on a Date field (not pinned)"
        )));
    }
    Ok(Cow::Borrowed(text))
}

/// Whether eight digits are a month, a day and a year.
fn mmddyyyy(t: &str) -> bool {
    let (m, d, y): (u32, u32, i32) = (
        t[0..2].parse().unwrap_or(0),
        t[2..4].parse().unwrap_or(0),
        t[4..].parse().unwrap_or(0),
    );
    (1..=12).contains(&m)
        && (1..=31).contains(&d)
        && y >= 1
        && al_builtins::format::civil_from_day(al_builtins::format::day_from_civil(y, m, d)) == (y, m, d)
}

impl crate::Session {
    /// The session's dates for a run-time `Query.SetFilter`: a text there reads as in a record's SetFilter, `0D` today
    /// (corpus:"LT Y62 Date Filter Short"/Query_ColumnFilter_ZeroDate_AndRuntimeFilters `SetFilter text 0D` = the row of today).
    pub(crate) fn query_date_context(&self) -> al_builtins::filter::DateFilterContext {
        al_builtins::filter::DateFilterContext {
            today: self.today_day_number(),
            work_date: self.work_date_day().unwrap_or_else(|| self.today_day_number()),
            language: self.global_language(),
            // The session culture (ADR-012 amendment 2026-12-08): a DateTime filter text reads in the de-DE form.
            culture: self.session_culture,
            // A filter text, not a view text: a Decimal reads in the culture's form.
            view_text: false,
            fiscal_year: None,
        }
    }

    /// [`Self::query_date_context`] for a record's filter `text`: a `Y` in it asks for the fiscal year of the work date, which
    /// is read from the Accounting Period rows (table 50, fields 1 Starting Date and 3 New Fiscal Year) the session holds.
    pub(crate) fn date_filter_context_for(&self, text: &str) -> al_builtins::filter::DateFilterContext {
        let mut ctx = self.query_date_context();
        if text.trim().eq_ignore_ascii_case("y") {
            ctx.fiscal_year = self
                .new_fiscal_year_starts()
                .and_then(|rows| al_builtins::filter::fiscal_year_of(&rows, ctx.work_date));
        }
        ctx
    }

    /// The starting dates of the Accounting Period rows with New Fiscal Year, when the table is the Base Application's.
    fn new_fiscal_year_starts(&self) -> Option<Vec<i32>> {
        let t = self.table_def(50)?;
        if !t.name.eq_ignore_ascii_case("Accounting Period") {
            return None;
        }
        let field = |id: u32| t.fields.iter().position(|f| f.id == id);
        let (start, new_year) = (field(1)?, field(3)?);
        let rows = self.all_rows(&self.cx.clone(), &t).ok()?;
        Some(
            rows.iter()
                .filter(|r| matches!(r[new_year], al_builtins::value::Value::Boolean(true)))
                .filter_map(|r| match r[start] {
                    al_builtins::value::Value::Date(d, false) if d > 0 => Some(d),
                    _ => None,
                })
                .collect(),
        )
    }
}

impl crate::Session {
    /// The filter a Text field read by `field(filter(F))` in a CalcFormula sets on a Date source field, for a text the earlier
    /// reading refused (`refusal`): only the forms corpus:"REC FfDate Tests"/FieldFilterOverNormalTextField_DateFilterText pins are read, as
    /// SetFilter reads a date filter in the session's language (one date, a range, an open range `D..`, written as `Format` writes a
    /// date, and two quotes), and a text of letters that is no date raises the Evaluate error (`abc`; pinned in English only).
    /// Any other text (digits only, a formula such as `t`, `..D`) keeps `refusal`.
    pub(crate) fn calc_text_date_filter(
        &self,
        text: &str,
        enums: &dyn Fn(u32) -> Result<Vec<(i32, String)>, String>,
        refusal: Signal,
    ) -> Result<al_builtins::filter::FilterExpr, Signal> {
        let ctx = self.date_filter_context_for(text);
        let letters = !text.is_empty() && text.chars().all(|c| c.is_ascii_alphabetic());
        match al_builtins::filter::with_date_context(ctx, || {
            al_builtins::filter::parse_filter_with(text, &[], &RtType::Date, enums)
        }) {
            Ok(e) if pinned_text_date_shape(text) => Ok(e),
            Err(e) if letters && e.starts_with(al_builtins::filter::INVALID_DATE) && self.global_language() == 1033 => {
                let bad = &e[al_builtins::filter::INVALID_DATE.len()..];
                Err(Signal::Error(Box::new(AlError {
                    message: format!("The format of the Date '{bad}'{NO_MATCH}"),
                    code: "InvalidFilterExpression:Evaluate".into(),
                    call_stack: String::new(),
                    ..Default::default()
                })))
            }
            _ => Err(refusal),
        }
    }
}

/// `''`, `D`, `D..D` or `D..`, each `D` digits joined by two `/` (`01/15/26`, as `Format` writes a date in English):
/// the Text field forms corpus:"REC FfDate Tests"/FieldFilterOverNormalTextField_DateFilterText pins.
fn pinned_text_date_shape(text: &str) -> bool {
    let date = |d: &str| {
        let parts: Vec<&str> = d.split('/').collect();
        parts.len() == 3
            && parts
                .iter()
                .all(|p| !p.is_empty() && p.chars().all(|c| c.is_ascii_digit()))
    };
    let t = text.trim();
    t == "''"
        || match t.split_once("..") {
            Some((a, b)) => date(a) && (b.is_empty() || date(b)),
            None => date(t),
        }
}
