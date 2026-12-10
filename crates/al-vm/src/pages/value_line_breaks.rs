//! `TestField.Value()` of a control whose shown text holds a line break: a plain control returns every maximal run of CR and LF
//! characters as ONE space; a MultiLine control returns the text unchanged. The stored value, what OnValidate receives and every
//! other character stay. Measured on a Card and a List page, for a Text table field and a Text page variable of a control with
//! no MultiLine and no ExtendedDatatype, and for a MultiLine Text page variable with and without ExtendedDatatype = RichContent
//! (assumption `testpage-value-line-breaks`, corpus pull request 2116, TvValueLineBreaksTests.al). Any other source with a
//! line break in its shown text refuses; a text without one is returned as `control_text` gave it.

use super::*;

impl Session {
    /// The text `Value()` of control `idx` returns for `v` when its shown text is `text`.
    pub(super) fn value_line_breaks(&self, st: &St, idx: usize, v: &Value, text: String) -> Result<String, Signal> {
        if !text.contains(['\r', '\n']) {
            return Ok(text);
        }
        let engine = self.engine();
        let page_type = engine.object_facts[st.borrow().object as usize].page_type_lower();
        let ctl = &page_of(&engine, st).controls[idx];
        let lit = |name: &str, want: &str| matches!(ctl.prop(name), Some(ir::PropVal::Lit(l)) if l.eq_ignore_ascii_case(want));
        let measured_source = matches!(page_type, "card" | "list")
            && matches!(v, Value::Text(_))
            && matches!(self.control_type(st, idx, v), Some(RtType::Text(_)));
        let (no_multi, no_ext) = (
            ctl.prop("multiline").is_none(),
            ctl.prop("extendeddatatype").is_none() && self.control_extended_datatype(st, idx).is_none(),
        );
        if measured_source && no_multi && no_ext && matches!(ctl.binding, ir::Binding::Field(_) | ir::Binding::Var(_)) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TestpageValueLineBreaks);
            return Ok(collapse_line_breaks(&text));
        }
        if measured_source
            && matches!(ctl.binding, ir::Binding::Var(_))
            && lit("multiline", "true")
            && (no_ext
                || self
                    .control_extended_datatype(st, idx)
                    .is_some_and(|e| e.eq_ignore_ascii_case("RichContent")))
        {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TestpageValueLineBreaks);
            return Ok(text);
        }
        unsupported(
            "Value() of a control that shows a line break, other than a plain Text field or Text variable, or a MultiLine Text variable, on a Card or List page (not pinned)",
        )
    }
}

/// `text` with each maximal run of CR and LF characters replaced by one space.
fn collapse_line_breaks(text: &str) -> String {
    let mut out = String::with_capacity(text.len());
    let mut in_run = false;
    for c in text.chars() {
        if matches!(c, '\r' | '\n') {
            if !in_run {
                out.push(' ');
            }
            in_run = true;
        } else {
            in_run = false;
            out.push(c);
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::collapse_line_breaks as c;

    #[test]
    fn a_run_of_cr_and_lf_is_one_space() {
        assert_eq!(c("a\r\nb"), "a b");
        assert_eq!(c("a\n\r\n\rb\r"), "a b ");
        assert_eq!(c("\r\n"), " ");
        assert_eq!(
            c("a\tb\u{b}\u{c}\u{85}\u{2028} <b>&amp;"),
            "a\tb\u{b}\u{c}\u{85}\u{2028} <b>&amp;"
        );
    }
}
