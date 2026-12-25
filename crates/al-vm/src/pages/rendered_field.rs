//! A page field that shows rendered content (ADR-040 amendment 2026-11-12, P11): which controls show it in a way that is
//! measured. `TestField.Value()` of such a control over a page variable of an unbounded Text gives what `control_text_for` gives for
//! any text: the text itself, the empty text under `HideValue`, ten bullets under `ExtendedDatatype = Masked`. Every other reader of
//! the control's text refuses (AssertEquals, the As* methods: A6, a test never fails with the mark in its message), and so does
//! every other control: a format, an OptionCaption and any property or value the lists below do not name.
//!
//! On a request page the same was measured for Caption, Editable, MultiLine, HideValue, `ExtendedDatatype` Masked, Url and
//! RichContent with MultiLine (cells `Req_Body`); RichContent without MultiLine does not compile (AL0223).

use super::auto_format_writer_cell::ControlRead;
use super::*;

/// The properties a control may have, with any value: the probe (assumption `report-html-rendered-text`) and
/// corpus:"HT Rendered Text Tests"/FieldValue_HtmlBody read the body unchanged from a plain and from a MultiLine control with each of
/// them. `HideValue` empties the text (`control_text_for`). `Style`, `StyleExpr` and `Width` stay refused (ADR-040 P11 as
/// accepted 2026-12-24): a control with one more property than the accepted ones is the refused neighbor.
pub(super) const MEASURED: &[&str] = &[
    "abouttext",
    "abouttitle",
    "applicationarea",
    "assistedit",
    "caption",
    "captionclass",
    "columnspan",
    "description",
    "drilldown",
    "editable",
    "enabled",
    "hidevalue",
    "importance",
    "instructionaltext",
    "lookup",
    "multiline",
    "notblank",
    "quickentry",
    "rowspan",
    "showcaption",
    "showmandatory",
    "tooltip",
    "visible",
];

/// The values of `ExtendedDatatype` with the same evidence. `Masked` shows ten bullets (`control_text_for`).
const MEASURED_DATATYPES: &[&str] = &["none", "url", "email", "masked", "richcontent"];

impl Session {
    /// The rendered content `v` holds, if it is a Text that holds some.
    fn rendered(v: &Value) -> Option<&str> {
        match v {
            Value::Text(t) | Value::Code(t) if t.has_marker() && al_builtins::rendered_text::holds(t.audited_str()) => {
                Some(t.audited_str())
            }
            _ => None,
        }
    }

    /// Whether control `idx` is over a page variable of an unbounded Text and `v` is a Text: the only control the rendered content
    /// rule of a page field's shown text is measured for.
    pub(super) fn over_text_variable(&self, st: &St, idx: usize, v: &Value) -> bool {
        let engine = self.engine();
        matches!(v, Value::Text(_))
            && matches!(page_of(&engine, st).controls[idx].binding, ir::Binding::Var(_))
            && matches!(self.control_type(st, idx, v), Some(RtType::Text(None)))
    }

    /// Whether control `idx` shows `v` to `read` in a way that is known: always, unless `v` holds rendered content.
    pub(super) fn rendered_text_shows(&self, st: &St, idx: usize, v: &Value, read: ControlRead) -> Result<(), Signal> {
        let Some(t) = Self::rendered(v) else {
            return Ok(());
        };
        if read != ControlRead::Value {
            return Err(al_builtins::rendered_text::refusal(
                t,
                "the text a page control shows, read by anything but TestField.Value()",
            ));
        }
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        let measured = self.over_text_variable(st, idx, v)
            && ctl.props.iter().all(|(name, value)| match (name.as_str(), value) {
                ("extendeddatatype", ir::PropVal::Lit(datatype)) => {
                    MEASURED_DATATYPES.contains(&datatype.trim().to_ascii_lowercase().as_str())
                }
                (name, _) => MEASURED.contains(&name),
            });
        if !measured {
            return Err(al_builtins::rendered_text::refusal(
                t,
                "a page control other than a field over a Text variable with measured properties",
            ));
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportHtmlRenderedText);
        Ok(())
    }
}
