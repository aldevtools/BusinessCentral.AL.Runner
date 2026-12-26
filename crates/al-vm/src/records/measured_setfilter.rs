//! The Record.SetFilter shape the GlobalLanguage filter cells measured, and the filter texts read only in that shape: the Danish,
//! Norwegian and Swedish Boolean words (`measured_boolean_filter`) and the closing-date letter of a Date filter; the `<>%1` placeholder cells
//! (`placeholder_wildcard_edge`).
//!
//! `MeasuredSetFilter`, the Record.SetFilter call shape the GlobalLanguage filter probe measured (AL
//! code, not temporary, filter group 0; no placeholder argument, except `<>%1` with one Text
//! argument), built once in the SetFilter arm of `records/op_inner.rs`; the entries that read a
//! filter text only in that shape take it as an argument. `measured_language_filter` runs before the
//! parser: the Boolean texts of 1030, 1044 and 1053 and the closing-date letter of a Date filter
//! (corpus:"LT GL Filter Language"). Entry points: `MeasuredSetFilter::of`,
//! `measured_language_filter`.

use super::*;

/// The caller and shape of every GlobalLanguage filter cell (corpus:"LT GL Filter Language"/TrySetFilter,
/// corpus:"LT GL Filter NonMember"/TrySetFilter): `Record.SetFilter` called in AL code with the field and the filter text
/// only (no placeholder argument), on a record that is not temporary, in filter group 0. The same caller with the text exactly
/// `<>%1` and one Text argument is the shape of the placeholder cells of corpus PR 1503 (open; record/filters/
/// PlaceholderWildcardSuffix.al TrySet, `placeholder_wildcard_edge`). A rule pinned in a shape takes it as an argument, so no
/// other caller or shape reaches it.
pub(crate) struct MeasuredSetFilter<'a> {
    /// The filter text as written.
    pub(crate) text: &'a str,
    /// The Text argument of the `<>%1` shape; `None` in the shape without a placeholder argument.
    placeholder: Option<&'a Value>,
}

impl<'a> MeasuredSetFilter<'a> {
    /// `from_al`: the call is Record.SetFilter in AL code; `args`: the call's placeholder arguments (after the filter text).
    pub(crate) fn of(from_al: bool, r: &RecordState, text: &'a str, args: &'a [Value]) -> Option<Self> {
        if !(from_al && !r.temporary && r.filter_group == 0) {
            return None;
        }
        match args {
            [] => Some(MeasuredSetFilter {
                text,
                placeholder: None,
            }),
            [arg @ Value::Text(_)] if text == "<>%1" => Some(MeasuredSetFilter {
                text,
                placeholder: Some(arg),
            }),
            _ => None,
        }
    }

    /// Whether this is the shape of the GlobalLanguage cells: no placeholder argument.
    pub(crate) fn without_argument(&self) -> bool {
        self.placeholder.is_none()
    }
}

impl Session {
    /// The filter of field `pos` that a GlobalLanguage entry or a placeholder cell reads in its measured shape, before the parser:
    /// `Ok(None)` keeps the parser's reading for every other field, language, caller and text.
    pub(crate) fn measured_language_filter(
        &self,
        shape: Option<&MeasuredSetFilter>,
        t: &TableDef,
        pos: usize,
    ) -> Result<Option<FilterExpr>, Signal> {
        let Some(shape) = shape else {
            return Ok(None);
        };
        if let Some(arg) = shape.placeholder {
            return self.placeholder_wildcard_edge(arg, t, pos);
        }
        if let Some(expr) = self.measured_boolean_filter(shape, t, pos)? {
            return Ok(Some(expr));
        }
        self.closing_letter_date_filter(shape, t, pos)
    }

    /// A Date filter whose whole text is a closing-date text of `format::closing_letter_text` (the letter and mm/dd/yy) under
    /// 1030, 1031, 1036, 1044 or 1053 (corpus:"LT GL Filter Language"/DateFilter_RegionForms_Danish1030, corpus:"LT GL Filter Language"/DateFilter_RegionForms_German1031, corpus:"LT GL Filter Language"/DateFilter_RegionForms_French1036, corpus:"LT GL Filter Language"/DateFilter_RegionForms_Norwegian1044, corpus:"LT GL Filter Language"/DateFilter_RegionForms_Swedish1053 for
    /// `C12/31/23`, corpus:"LT GL Filter Language"/DateFilter_ClosingLetters_Danish1030, corpus:"LT GL Filter Language"/DateFilter_ClosingLetters_German1031, corpus:"LT GL Filter Language"/DateFilter_ClosingLetters_French1036, corpus:"LT GL Filter Language"/DateFilter_ClosingLetters_Norwegian1044, corpus:"LT GL Filter Language"/DateFilter_ClosingLetters_Swedish1053 for `U12/31/23` and `S12/31/23`, upper-case letters
    /// measured): the letter of the language filters to the closing date, another language's letter raises the language's date
    /// error. A lower-case letter and a date part that does not read keep the parser's reading.
    fn closing_letter_date_filter(
        &self,
        shape: &MeasuredSetFilter,
        t: &TableDef,
        pos: usize,
    ) -> Result<Option<FilterExpr>, Signal> {
        if !matches!(t.fields[pos].ty, RtType::Date) {
            return Ok(None);
        }
        let Some((own, letter, rest)) = al_builtins::format::closing_letter_text(shape.text, self.global_language())
        else {
            return Ok(None);
        };
        let Some(Value::Date(d, false)) = al_builtins::evaluate::read_text(&RtType::Date, rest) else {
            return Ok(None);
        };
        if !letter.is_ascii_uppercase() || d <= 0 {
            return Ok(None);
        }
        if own {
            return Ok(Some(FilterExpr::Eq(Value::Date(d, true))));
        }
        Err(self.date_filter_error_in_language(t, pos, shape.text))
    }
}
