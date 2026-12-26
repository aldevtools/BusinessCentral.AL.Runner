//! Line breaks in the text a page field shows. `TestField.Value()` and `AssertEquals` of a control that is not MultiLine see each run
//! of adjacent CR (13) and LF (10) characters as one space; a MultiLine field shows the text unchanged. Every other control, value,
//! place and reader keeps the text as it is (not measured).
//!
//! Assumption `page-control-line-breaks`, on every run. corpus:"HT Rendered Text Tests"/FieldValue_LongTextWithBreaksAndMarkup pins only
//! that a field with one CR LF between two characters shows another text.

use super::auto_format_writer_cell::ControlRead;
use super::*;

const BREAKS: [char; 2] = ['\r', '\n'];

/// The properties a plain control may have (cells `Card_View`, `Card_Edit`); `multiline` only as `false`.
const PLAIN: &[&str] = &[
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
    "extendeddatatype",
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
    "style",
    "styleexpr",
    "tooltip",
    "visible",
    "width",
];

/// The values of `ExtendedDatatype` of a plain control (cell `Card_View`). `Masked` shows bullets, which hold no break.
const PLAIN_DATATYPES: &[&str] = &["none", "url", "email", "phoneno"];

/// `text` with each run of CR and LF as one space.
fn one_space(text: &str) -> String {
    let mut shown = String::with_capacity(text.len());
    let mut rest = text;
    while let Some(at) = rest.find(BREAKS) {
        shown.push_str(&rest[..at]);
        shown.push(' ');
        rest = rest[at..].trim_start_matches(BREAKS);
    }
    shown.push_str(rest);
    shown
}

/// Whether `value` is the literal `word`.
fn is_literal(value: &ir::PropVal, word: &str) -> bool {
    matches!(value, ir::PropVal::Lit(l) if l.trim().eq_ignore_ascii_case(word))
}

/// Whether the control expression `routine` is one call of a procedure without arguments.
fn calls_one_procedure(routine: &ir::Routine) -> bool {
    fn call(e: &ir::Expr) -> bool {
        match e {
            ir::Expr::Convert(_, inner) => call(inner),
            ir::Expr::Call {
                instance: None,
                args,
                try_call: false,
                ..
            } => args.is_empty(),
            _ => false,
        }
    }
    let mut body = routine.body.stmts().iter().filter(|s| !matches!(s, ir::Stmt::Pos(_)));
    matches!((body.next(), body.next()), (Some(ir::Stmt::Exit(Some(e))), None) if call(e))
}

/// The page types whose fields were read, in a group or a repeater (cells `Grp_*`, `Rep_*` and `Part_*`, the same on all); a request
/// page was too (`Req_Known`). `""` is a page without a PageType, a Card (cells `None_Plain_*` and `None_FromTable_*`).
const PLACES: &[&str] = &[
    "",
    "card",
    "cardpart",
    "confirmationdialog",
    "document",
    "list",
    "listpart",
    "listplus",
    "navigatepage",
    "standarddialog",
    "worksheet",
];

impl Session {
    /// The text `read` of control `idx` gets for `text`, the text of its value `v`.
    pub(super) fn line_breaks_shown(&self, st: &St, idx: usize, v: &Value, read: ControlRead, text: String) -> String {
        if !matches!(read, ControlRead::Value | ControlRead::AssertEquals) || !text.contains(BREAKS) {
            return text;
        }
        // A Code has no break at its ends: the assignment trims it (`ops::convert`; cell `CodeLength`).
        let code = match v {
            Value::Text(_) => false,
            Value::Code(_) => true,
            _ => return text,
        };
        let engine = self.engine();
        let place = self.is_request_page(st)
            || PLACES.contains(&engine.object_facts[st.borrow().object as usize].page_type_lower());
        let plain = page_of(&engine, st).controls[idx]
            .props
            .iter()
            .all(|(name, value)| match name.as_str() {
                "multiline" => is_literal(value, "false"),
                "extendeddatatype" => PLAIN_DATATYPES.iter().any(|d| is_literal(value, d)),
                name => PLAIN.contains(&name),
            });
        if !place || !plain || !self.line_break_source(st, idx, code) {
            return text;
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageControlLineBreaks);
        one_space(&text)
    }

    /// Whether what control `idx` is bound to is a measured source of a Text (`code` false) or a Code (`code` true): a page
    /// variable, a table field without another `ExtendedDatatype` than `Url`, and for a Text also an array element and a call
    /// of a procedure (cell `Src_View`). Another expression keeps the text (`SExpr`, `SCopy`).
    fn line_break_source(&self, st: &St, idx: usize, code: bool) -> bool {
        let wanted = |ty: &RtType| match ty {
            RtType::Text(_) => !code,
            RtType::Code(_) => code,
            _ => false,
        };
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        let own = ctl.owner.unwrap_or(st.borrow().object as usize);
        match ctl.binding {
            ir::Binding::Var(_) | ir::Binding::BaseVar(_) => {
                ctl.binding.var_slot(ctl.owner).is_some_and(|(slot, owner)| {
                    let object = owner.unwrap_or(st.borrow().object as usize);
                    wanted(&engine.program.objects[object].globals[slot].ty)
                })
            }
            ir::Binding::Field(_) => self.control_field(st, idx).is_some_and(|f| {
                wanted(&f.ty)
                    && f.properties.iter().all(|(k, value)| {
                        !k.eq_ignore_ascii_case("ExtendedDatatype") || value.trim().eq_ignore_ascii_case("url")
                    })
            }),
            ir::Binding::Expr(r) if !code => match ctl.array_element {
                Some((slot, _)) => {
                    matches!(&engine.program.objects[own].globals[slot].ty, RtType::Array(_, t) if wanted(t))
                }
                None => calls_one_procedure(&engine.program.objects[own].routines[r]),
            },
            _ => false,
        }
    }
}
