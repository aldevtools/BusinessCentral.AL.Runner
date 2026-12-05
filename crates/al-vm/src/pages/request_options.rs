//! The `<Options>` of a report parameters text: its `Field` elements and the value each one gives the variable a request page
//! control shows (`apply_request_parameters`). Pinned by corpus:"LT RPB Bare Root", corpus:"LT Y68 SC Tests" (corpus
//! master 0d01b0cc, BC 27.5, 28.5, 29.0) and corpus:"LT RpT Request Page"/RunRequestPage_ThenExecute_AppliesValues; the rest is refused.

use super::*;
use al_builtins::describe::Describe;

/// The XML declaration a parameters string starts with: RunRequestPage writes it, and a string without it is not read as XML
/// by BC ([`no_declaration_error`]).
pub(crate) const PARAMETERS_DECLARATION: &str = "<?xml version=\"1.0\" standalone=\"yes\"?>";

/// The call that hands a report its parameters string. Each rule that differs between the calls is a method here.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum ParamsCall {
    /// `Report.SaveAs`.
    SaveAs,
    /// `Report.Execute`.
    Execute,
    /// `Report.RunRequestPage(Id, Parameters)`: the seed of the request page.
    RunRequestPage,
}

/// What a call does with a `Field` that names no variable a control of the request page shows.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum UnknownField {
    /// Skipped.
    Skip,
    /// Skipped unless the name is a control or a global of a report extension of the request page (not pinned: refused).
    SkipUnlessExtension,
    /// Skipped when the name is no control and no global of the report or of an extension of its request page, in any letter
    /// case; such a name is refused (not pinned).
    SkipIfNowhere,
    /// Refused.
    Refuse,
}

impl ParamsCall {
    /// The AL method, for a refusal text.
    pub(crate) fn method_name(self) -> &'static str {
        match self {
            ParamsCall::SaveAs => "Report.SaveAs",
            ParamsCall::Execute => "Report.Execute",
            ParamsCall::RunRequestPage => "Report.RunRequestPage",
        }
    }

    /// Whether a data item view under a root without name and id is read. SaveAs and Execute apply it
    /// (corpus:"LT RPB Bare Root"/RPB_BareRoot_DataItemsView RPB_BareRoot_DataItemsView `rows=1`); RunRequestPage: not
    /// pinned, refused.
    fn reads_view_under_root_without_name(self) -> bool {
        self != ParamsCall::RunRequestPage
    }

    /// What the call does with a Field that names no shown variable. Execute skips it (corpus:"LT WD Report Execute Params"/WD_ReportExecute_OptionsFields
    /// WD_ReportExecute_UnknownField; under a root without name and id corpus:"LT RPB Bare Root"/RPB_Execute_BareRoot_FieldSelfClosingUnknown `bare unknown`).
    /// SaveAs under a root without name and id skips an unknown name, a global no control shows, a name that differs from a
    /// shown variable only in letter case and the name of a control (corpus:"LT RPB Bare Root"/RPB_SaveAs_BareRoot_FieldSelfClosingUnknown, corpus:"LT RPB Bare Root"/RPB_SaveAs_BareRoot_NamesTheReportHasOtherwise `bare unknown`,
    /// `hidden global`, `letter case`, `control name`: the option keeps its value); a name of a report extension is not
    /// measured there. SaveAs under a named root (`named unknown`, corpus:"LT RPB Bare Root"/RPB_SaveAs_BareRoot_FieldSelfClosingUnknown) and RunRequestPage under a root without name and
    /// id (corpus:"LT RPB Bare Root"/RPB_RunRequestPage_BareRoot_FieldSelfClosingUnknown `bare unknown`: the returned text has no such Field) skip a name the report has nowhere. RunRequestPage
    /// under a named root: not pinned, refused.
    pub(crate) fn unknown_field(self, root_without_name: bool) -> UnknownField {
        match (self, root_without_name) {
            (ParamsCall::Execute, _) => UnknownField::Skip,
            (ParamsCall::SaveAs, true) => UnknownField::SkipUnlessExtension,
            (ParamsCall::SaveAs, false) | (ParamsCall::RunRequestPage, true) => UnknownField::SkipIfNowhere,
            (ParamsCall::RunRequestPage, false) => UnknownField::Refuse,
        }
    }

    /// Execute skips a data item name the report does not have (corpus PR 886: corpus:"LT Y7 Exec Params Twice Views"/Y7_Execute_DataItemView_Forms).
    pub(crate) fn skips_unknown_data_item(self) -> bool {
        self == ParamsCall::Execute
    }

    /// Execute applies a view also where the request page hides the filters (corpus:"LT Y22 Copy Report Tests"/Y22_CopyCompany_Report:
    /// report 357 "Copy Company" has `ShowFilter = false` and copies only the company its parameters' view names).
    pub(crate) fn applies_hidden_view(self) -> bool {
        self == ParamsCall::Execute
    }
}

/// The Options text of a parameters string whose root has no name and id, `None` for a string in another form. Only the forms
/// the corpus shows are read: the declaration, the bare root holding exactly one `<Options>` element
/// (corpus:"LT RPB Bare Root"/RPB_SaveAs_BareRoot_FieldSelfClosingUnknown SaveAs, corpus:"LT RPB Bare Root"/RPB_Execute_BareRoot_FieldSelfClosingUnknown Execute, corpus:"LT RPB Bare Root"/RPB_RunRequestPage_BareRoot_FieldSelfClosingUnknown RunRequestPage), followed under
/// SaveAs and Execute by one `<DataItems>` element (corpus:"LT RPB Bare Root"/RPB_BareRoot_DataItemsView). Other content is refused (not pinned).
pub(crate) fn bare_root_options(xml: &str, call: ParamsCall) -> Option<Result<&str, String>> {
    let body = xml
        .strip_prefix(PARAMETERS_DECLARATION)?
        .strip_prefix("<ReportParameters>")?
        .strip_suffix("</ReportParameters>")?;
    let (body, items) = match body.find("<DataItems") {
        Some(at) => (&body[..at], Some(&body[at..])),
        None => (body, None),
    };
    if let Some(items) = items {
        let one = items
            .strip_prefix("<DataItems>")
            .and_then(|i| i.strip_suffix("</DataItems>"))
            .is_some_and(|i| !i.contains("<DataItems"));
        if !call.reads_view_under_root_without_name() || !one {
            return Some(Err(format!(
                "a data item view in a parameters string whose root has no name and id, given to {} (not pinned)",
                call.method_name()
            )));
        }
    }
    let options = body
        .strip_prefix("<Options>")
        .and_then(|b| b.strip_suffix("</Options>"))
        .filter(|o| !o.contains("<Options"));
    Some(options.ok_or_else(|| {
        "a parameters string whose root has no name and id and does not hold exactly one Options element (not pinned)".into()
    }))
}

/// The declaration `XmlDocument.WriteTo(Text)` writes in front of a parameters document (al-runner issue 7908: 56 characters,
/// `encoding="utf-16"`, on BC as in this runtime).
const WRITTEN_DECLARATION: &str = "<?xml version=\"1.0\" encoding=\"utf-16\" standalone=\"yes\"?>";

/// A parameters string in a form corpus:"LT RPStr Strings" pins under `Report.SaveAs` (the
/// utf-16 one line, corpus:"LT RPStr Strings"/RunOneLine with corpus:"LT RPStr Strings"/RPS_SaveAs_DeclarationShapes; the `WriteTo` layout, corpus:"LT RPStr Strings"/RunIndented with corpus:"LT RPStr Strings"/RPS_SaveAs_DeclarationShapes), as the string in the pinned
/// form ([`PARAMETERS_DECLARATION`], no whitespace between the elements) that BC treats alike: under `Report.SaveAs` only, the
/// declaration `XmlDocument.WriteTo(Text)` writes, then a root without name and id holding one `<Options>` element of `Field`
/// elements and no `<DataItems>`, in exactly one of the two measured layouts: one line with nothing between the elements, or
/// the layout `WriteTo` writes ([`written_layout`]). `None` for every other string: it keeps the path it had.
pub(crate) fn written_bare_root(xml: &str, call: ParamsCall) -> Option<String> {
    if call != ParamsCall::SaveAs {
        return None;
    }
    let rest = xml.strip_prefix(WRITTEN_DECLARATION)?;
    let collapsed = collapse_written_breaks(rest);
    let fields = written_fields(&collapsed)?;
    let one_line = format!(
        "<ReportParameters><Options>{}</Options></ReportParameters>",
        fields.concat()
    );
    if rest != one_line && rest != written_layout(&fields) {
        return None;
    }
    let canonical = format!("{PARAMETERS_DECLARATION}{one_line}");
    matches!(bare_root_options(&canonical, call), Some(Ok(_))).then_some(canonical)
}

/// `rest` without every CR LF and the spaces that follow it (the candidate one-line form; the caller compares the original
/// with the two measured layouts, so a break anywhere else makes the string fail that comparison).
fn collapse_written_breaks(rest: &str) -> String {
    let mut out = String::with_capacity(rest.len());
    let mut parts = rest.split("\r\n");
    if let Some(first) = parts.next() {
        out.push_str(first);
    }
    for p in parts {
        out.push_str(p.trim_start_matches(' '));
    }
    out
}

/// The `Field` elements of `<ReportParameters><Options>...</Options></ReportParameters>` with nothing between the elements:
/// each `<Field .../>` or `<Field ...>value</Field>` with a value that holds no `<`. `None` for anything else.
fn written_fields(one_line: &str) -> Option<Vec<&str>> {
    let mut inner = one_line
        .strip_prefix("<ReportParameters><Options>")?
        .strip_suffix("</Options></ReportParameters>")?;
    let mut fields = Vec::new();
    while !inner.is_empty() {
        if !inner.starts_with("<Field ") {
            return None;
        }
        let gt = inner.find('>')?;
        let len = if inner[..gt].ends_with('/') {
            gt + 1
        } else {
            let close = inner[gt..].find("</Field>")? + gt;
            if inner[gt + 1..close].contains('<') || close == gt + 1 {
                return None;
            }
            close + "</Field>".len()
        };
        fields.push(&inner[..len]);
        inner = &inner[len..];
    }
    Some(fields)
}

/// The layout `XmlDocument.WriteTo(Text)` gives the parameters document after its declaration: CR LF before every element,
/// two spaces per depth (corpus:"LT RPStr Strings" RPS_XmlDocument_WriteTo_Shape).
fn written_layout(fields: &[&str]) -> String {
    let fields: String = fields.iter().map(|f| format!("\r\n    {f}")).collect();
    format!("\r\n<ReportParameters>\r\n  <Options>{fields}\r\n  </Options>\r\n</ReportParameters>")
}

/// The error of a parameters string without the XML declaration: BC reads the text as a filter on the Parameter Name field of
/// the Object Options table and fails on the first character its filter syntax does not allow there. Pinned for two roots
/// (corpus:"LT RPB Bare Root"/RPB_SaveAs_NoDeclaration, corpus:"LT RPB Bare Root"/RPB_Execute_NoDeclaration,
/// corpus:"LT RPB Bare Root"/RPB_RunRequestPage_NoDeclaration; code `Filter:CSide`, `log` empty):
/// `<ReportParameters>` fails on `>` (SaveAs, Execute, RunRequestPage), `<ReportParameters name="` on `=` (SaveAs). The
/// parameters are read after OnInitReport (:226-236 `bare self-closing` blanks the option OnInitReport set), so under SaveAs and
/// Execute the error comes where they are applied; RunRequestPage raises it before the page opens (`run_request_page`). Any
/// other text without the declaration is refused: which character fails is not pinned.
pub(crate) fn no_declaration_error(xml: &str, call: ParamsCall) -> Result<Signal, String> {
    let what = if xml.starts_with("<ReportParameters>") {
        '>'
    } else if xml.starts_with("<ReportParameters name=\"") && call == ParamsCall::SaveAs {
        '='
    } else {
        return Err(format!(
            "a parameters string without the XML declaration in this form, given to {} (which character BC's filter error names is not pinned)",
            call.method_name()
        ));
    };
    Ok(Signal::Error(Box::new(AlError {
        message: format!(
            "The filter \"{xml}\" is not valid for the Parameter Name field on the Object Options table. An error occurred while interpreting the filter: Did not expect '{what}'.\\\\For more information, see https://go.microsoft.com/fwlink/?linkid=2158058."
        ),
        code: "Filter:CSide".into(),
        ..Default::default()
    })))
}

/// The `Field` elements of an Options text, as (name, text). `<Field name="X" />` and `<Field name="X"></Field>` both give an
/// empty text (corpus:"LT Y68 SC Tests"/Q1_Execute_SelfClosing_TextLike, corpus:"LT Y68 SC Tests"/Q1_Execute_SelfClosing_OtherTypes, corpus:"LT Y68 SC Tests"/Q1_Execute_EmptyWithEndTag_AndMixed: RunRequestPage writes the first form for an empty value). Anything else
/// between or after the elements (another element, a Field in another form such as single quotes or a second attribute) is
/// refused, not dropped: no corpus test pins how BC reads it.
pub(crate) fn option_fields(options: &str) -> Result<Vec<(String, String)>, String> {
    const OPEN: &str = "<Field name=\"";
    const CLOSE: &str = "</Field>";
    let unread = |rest: &str| {
        let cut: String = rest.trim().chars().take(60).collect();
        format!("a part of the parameters Options this runtime cannot read: {cut} (not pinned)")
    };
    let mut out = Vec::new();
    let mut rest = options;
    while let Some(at) = rest.find(OPEN) {
        if !rest[..at].trim().is_empty() {
            return Err(unread(rest));
        }
        let after = &rest[at + OPEN.len()..];
        let Some(q) = after.find('"') else {
            return Err(unread(rest));
        };
        let name = super::request::xml_unescape(&after[..q]);
        let tail = &after[q + 1..];
        if let Some(more) = tail.strip_prefix(" />").or_else(|| tail.strip_prefix("/>")) {
            out.push((name, String::new()));
            rest = more;
            continue;
        }
        let Some(body) = tail.strip_prefix('>') else {
            return Err(unread(rest));
        };
        let Some(end) = body.find(CLOSE) else {
            return Err(unread(rest));
        };
        if body[..end].contains('<') {
            return Err(unread(rest));
        }
        out.push((name, super::request::xml_unescape(&body[..end])));
        rest = &body[end + CLOSE.len()..];
    }
    if !rest.trim().is_empty() {
        return Err(unread(rest));
    }
    Ok(out)
}

fn is_number(text: &str) -> bool {
    let digits = text.strip_prefix('-').unwrap_or(text);
    !digits.is_empty() && digits.bytes().all(|b| b.is_ascii_digit())
}

impl Session {
    /// The value the option `name` with the text `text` gives a variable that holds `current`.
    pub(crate) fn request_option_value(&self, name: &str, text: &str, current: &Value) -> Result<Value, Signal> {
        let refuse = || unsupported(format!("the parameter {name} = {text} (this form is not pinned)"));
        // An empty text sets the variable to its blank value, whatever the request page's OnInit or OnInitReport set: Text
        // and Code '', Date, Time and DateTime undefined, Integer, Decimal and BigInteger 0, Boolean No, an Option its first
        // member and an Enum the value 0 (corpus:"LT Y68 SC Tests"/Q1_Execute_SelfClosing_TextLike, corpus:"LT Y68 SC Tests"/Q1_Execute_SelfClosing_OtherTypes, corpus:"LT Y68 SC Tests"/Q1_Execute_EmptyWithEndTag_AndMixed, corpus:"LT Y68 SC Tests"/Q1_Execute_SelfClosing_OptionsAndRoot, corpus:"LT Y68 SC Tests"/DataXml).
        if text.is_empty() {
            return match current {
                Value::Text(_) => Ok(Value::Text("".into())),
                Value::Code(_) => Ok(Value::Code("".into())),
                Value::Date(..) => Ok(Value::Date(0, false)),
                Value::Time(_) => Ok(Value::Time(0)),
                Value::DateTime(_) => Ok(Value::DateTime(0)),
                Value::Integer(_) => Ok(Value::Integer(0)),
                Value::BigInteger(_) => Ok(Value::BigInteger(0)),
                Value::Decimal(_) => Ok(Value::default_for(&RtType::Decimal)),
                Value::Boolean(_) => Ok(Value::Boolean(false)),
                Value::Option(_, m) => Ok(Value::Option(0, m.clone())),
                // Only an enum that has the value 0 is pinned (its first value, `First`).
                Value::Enum(id, _)
                    if al_builtins::native::Ctx::enum_members(self, *id)
                        .is_some_and(|m| m.first().is_some_and(|(n, _)| *n == 0)) =>
                {
                    Ok(Value::Enum(*id, 0))
                }
                other => unsupported(format!(
                    "an empty parameter {name} for a control holding {}",
                    other.describe()
                )),
            };
        }
        // The forms RunRequestPage writes (corpus:"LT Y68 SC Tests"/Q1_Execute_Filled_AllTypes `filled all`, corpus:"LT Y68 SC Tests"/Q1_RunRequestPage_WithSelfClosing_AndRoundTrip, corpus:"LT Y68 SC Tests"/ParamsHandler `seeded returned`).
        match current {
            Value::Text(_) => Ok(Value::Text(text.into())),
            // A Code is uppercased (`xy` gives `XY`).
            Value::Code(_) => Ok(Value::Code(text.to_uppercase().as_str().into())),
            Value::Boolean(_) if text == "true" || text == "false" => Ok(Value::Boolean(text == "true")),
            // `yyyy-MM-dd` (also corpus:"LT RpT Request Page"/RunRequestPage_ThenExecute_AppliesValues RunRequestPage_ThenExecute_AppliesValues).
            Value::Date(..) => match al_builtins::iso::parse_date(text) {
                Some(d) if text.len() == 10 => Ok(Value::Date(d, false)),
                _ => refuse(),
            },
            // `HH:mm:ss`.
            Value::Time(_) => match al_builtins::iso::parse_time(text) {
                Some(t) if text.len() == 8 => Ok(Value::Time(t)),
                _ => refuse(),
            },
            // `yyyy-MM-ddTHH:mm:ssZ`.
            Value::DateTime(_) => match al_builtins::iso::parse_datetime(text) {
                Some(t) if text.len() == 20 && text.ends_with('Z') => Ok(Value::DateTime(t)),
                _ => refuse(),
            },
            Value::Integer(_) => match text.parse::<i32>() {
                Ok(n) if is_number(text) => Ok(Value::Integer(n)),
                // A text of letters fails the Execute with the text `NavType` and the code Argument (`filled bad int`).
                _ if text.bytes().all(|b| b.is_ascii_alphabetic()) => Err(Signal::Error(Box::new(AlError {
                    message: "NavType".into(),
                    code: "Argument".into(),
                    ..Default::default()
                }))),
                _ => refuse(),
            },
            Value::BigInteger(_) => match text.parse::<i64>() {
                Ok(n) if is_number(text) => Ok(Value::BigInteger(n)),
                _ => refuse(),
            },
            // `0.75`, `2.5`: digits with an optional `.` part.
            Value::Decimal(_) => {
                let (whole, frac) = text.split_once('.').unwrap_or((text, "0"));
                if !is_number(whole) || !frac.bytes().all(|b| b.is_ascii_digit()) || frac.is_empty() {
                    return refuse();
                }
                ops::convert(Value::Text(text.into()), &RtType::Decimal)
            }
            // An Option by its index; a member name fails the Execute with the Evaluate error from BC 28 and
            // `The type NavOption is unknown.` before (`filled by name`, guarded BC28PLUS).
            Value::Option(_, m) => match text.parse::<i32>() {
                Ok(n) if is_number(text) && n >= 0 && (n as usize) < m.len() => Ok(Value::Option(n, m.clone())),
                Ok(_) => refuse(),
                Err(_) if m.iter().any(|x| x == text) => {
                    let bc28 = self.engine.target.as_ref().map_or(29, |t| t.bc.major) >= 28;
                    let (message, code) = if bc28 {
                        (
                            format!("The value \"{text}\" can't be evaluated into type Option."),
                            "Evaluate:Format",
                        )
                    } else {
                        ("The type NavOption is unknown.".to_string(), "NotSupportedType")
                    };
                    Err(Signal::Error(Box::new(AlError {
                        message,
                        code: code.into(),
                        ..Default::default()
                    })))
                }
                Err(_) => refuse(),
            },
            // An Enum by its ordinal, one of its values.
            Value::Enum(id, _) => match text.parse::<i32>() {
                Ok(n)
                    if is_number(text)
                        && al_builtins::native::Ctx::enum_members(self, *id)
                            .is_some_and(|m| m.iter().any(|(o, _)| *o == n)) =>
                {
                    Ok(Value::Enum(*id, n))
                }
                _ => refuse(),
            },
            Value::Boolean(_) => refuse(),
            other => unsupported(format!(
                "a parameter for the control {name} holding {}",
                other.describe()
            )),
        }
    }
}
