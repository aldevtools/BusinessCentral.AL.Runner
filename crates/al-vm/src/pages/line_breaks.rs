//! Line breaks in the text of a page field that is not MultiLine: `TestField.Value()` of a field over a page variable of an
//! unbounded Text shows each run of adjacent CR (13) and LF (10) characters as one space. A MultiLine field shows the text
//! unchanged. Every other control, value and reader keeps the text as it is (not measured).
//!
//! corpus:"HT Rendered Text Tests"/FieldValue_LongTextWithBreaksAndMarkup pins one CR LF between two characters; the other
//! runs are assumption `page-control-line-breaks`.

use super::auto_format_writer_cell::ControlRead;
use super::rendered_field::MEASURED;
use super::*;

const BREAKS: [char; 2] = ['\r', '\n'];

/// `text` with each run of CR and LF as one space, and whether every run is one CR LF between two other characters.
fn one_space(text: &str) -> (String, bool) {
    let mut shown = String::with_capacity(text.len());
    let mut pinned = true;
    let mut rest = text;
    while let Some(at) = rest.find(BREAKS) {
        let after = rest[at..].trim_start_matches(BREAKS);
        shown.push_str(&rest[..at]);
        pinned &= &rest[at..rest.len() - after.len()] == "\r\n" && !shown.is_empty() && !after.is_empty();
        shown.push(' ');
        rest = after;
    }
    shown.push_str(rest);
    (shown, pinned)
}

impl Session {
    /// The text `read` of control `idx` gets for `text`, the text of its value `v`.
    pub(super) fn line_breaks_shown(&self, st: &St, idx: usize, v: &Value, read: ControlRead, text: String) -> String {
        if read != ControlRead::Value || !text.contains(BREAKS) {
            return text;
        }
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        let measured = matches!(v, Value::Text(_))
            && matches!(ctl.binding, ir::Binding::Var(_))
            && matches!(self.control_type(st, idx, v), Some(RtType::Text(None)))
            && !self.is_request_page(st)
            // The properties that change nothing in the shown text, without the two that do or may here.
            && ctl.props.iter().all(|(name, _)| {
                MEASURED.contains(&name.as_str()) && !matches!(name.as_str(), "multiline" | "extendeddatatype")
            });
        if !measured {
            return text;
        }
        let (shown, pinned) = one_space(&text);
        if !pinned {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageControlLineBreaks);
        }
        shown
    }
}
