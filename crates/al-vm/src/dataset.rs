//! The dataset XML that `Report.SaveAs(.., ReportFormat::Xml, ..)` writes: a header, then one
//! `DataItem` element per row of every data item, nested the way the data items are.
//!
//! The shape is pinned by the probe in corpus:"Probe Report SaveAs Dataset" (written
//! against a real BC on Linux, en-US): the byte order mark and declaration, the order of the
//! header elements, the `DataItems` block to the character, and the escaping of text. What no
//! test pins is listed in docs/probes-needed.md ("Report.SaveAs dataset").
//!
//! Core code: no OS access (ADR-006). The writer builds a string; the caller writes the bytes.
//!
//! The dataset XML `Report.SaveAs(.., Xml, ..)` writes: header, `DataItem` rows, name and text
//! escaping. Entry points: `dataset_name`, `Header`, `Dataset`.

use al_builtins::native::{Signal, unsupported};
use al_builtins::value::Value;

/// The name of a data item or column as the dataset spells it. A name made of letters, digits
/// and underscores is written as it is (corpus:"Probe Report SaveAs Dataset": `P`,
/// `PNo`). The one other shape the corpus shows is the data item `"Change Log Setup (Table)"`,
/// which the dataset calls `Change_Log_Setup_Table` (corpus:"Test Report Nested Link Parent"/DescribeJoin);
/// a name with spaces and parentheses is written the way both readings of that one example agree
/// on, and any other name is refused.
pub(crate) fn dataset_name(name: &str) -> Result<String, Signal> {
    if !name.is_empty() && name.chars().all(|c| c.is_alphanumeric() || c == '_') {
        return Ok(name.to_string());
    }
    // Dots, slashes and spaces: a run of them is one underscore; a single trailing dot is dropped; a single leading dot is an
    // underscore (corpus:"LT Report Dataset Names"/SaveAsXml_DataItemNames_DotsAndSlashes `A. B`, `C/D`, `G..H`, `I./J`, `K  L`, `M.`, `.N`,
    // `O. . P`, `Q//R`). A name that also has a parenthesis is read by the example below.
    // A hyphen between two letters or digits is an underscore too (corpus:report:"W3 Names Items", corpus:"W3 Dataset Probe"/Names_DataItemsWithSpacesAndPunctuation `Child-Item.1` is
    // `Child_Item_1`; corpus:report:"LT SD Special Names", corpus:"LT SaveAs Data Items"/SaveAsXml_DataItemNames_SpecialCharacters `Sales-Line` is `Sales_Line1`); next to a dot,
    // slash, space or another hyphen, or at an end, it is not pinned.
    if !name.contains(['(', ')']) && name.contains(['.', '/', ' ', '-']) {
        let separator = |c: char| matches!(c, '.' | '/' | ' ');
        let lone_hyphens = name.char_indices().filter(|(_, c)| *c == '-').all(|(i, _)| {
            let around = |c: Option<char>| c.is_some_and(|c| c.is_alphanumeric() || c == '_');
            around(name[..i].chars().next_back()) && around(name[i + 1..].chars().next())
        });
        if !lone_hyphens {
            return unsupported(format!(
                "the dataset name of `{name}` (a hyphen is pinned only between two letters, digits or underscores)"
            ));
        }
        let body = name
            .strip_suffix('.')
            .filter(|b| !b.ends_with(separator))
            .unwrap_or(name);
        let mut out = String::new();
        let mut in_run = false;
        for c in body.chars() {
            if separator(c) {
                if !in_run {
                    out.push('_');
                }
                in_run = true;
            } else if c.is_alphanumeric() || c == '_' || c == '-' {
                out.push(if c == '-' { '_' } else { c });
                in_run = false;
            } else {
                return unsupported(format!(
                    "the dataset name of `{name}` (only letters, digits, underscores, hyphens, dots, slashes, spaces and parentheses are pinned)"
                ));
            }
        }
        // A run at the end that is not one trailing dot, or at the start that is not one dot or a space run inside, is not pinned.
        if out.ends_with('_') && !name.ends_with('_') || name.starts_with([' ', '/']) {
            return unsupported(format!(
                "the dataset name of `{name}` (a trailing run other than one dot, or a leading space or slash, is not pinned)"
            ));
        }
        return Ok(out);
    }
    let simple = name
        .chars()
        .all(|c| c.is_alphanumeric() || c == '_' || c == ' ' || c == '(' || c == ')');
    if !simple || name.contains("__") || name.contains("  ") {
        return unsupported(format!(
            "the dataset name of `{name}` (only letters, digits, underscores, spaces and parentheses are pinned)"
        ));
    }
    // Reading one: every character that is not a letter or digit becomes an underscore, runs of
    // underscores collapse, the ends are trimmed. Reading two: a space becomes an underscore and a
    // parenthesis disappears. They agree on `Change Log Setup (Table)`.
    let mut one = String::new();
    for c in name.chars() {
        let c = if c.is_alphanumeric() { c } else { '_' };
        if !(c == '_' && one.ends_with('_')) {
            one.push(c);
        }
    }
    let one = one.trim_matches('_').to_string();
    let two: String = name
        .chars()
        .filter(|c| *c != '(' && *c != ')')
        .map(|c| if c == ' ' { '_' } else { c })
        .collect();
    if one != two || one.is_empty() {
        return unsupported(format!(
            "the dataset name of `{name}` (the pinned example does not say how this one is spelled)"
        ));
    }
    Ok(one)
}

/// The name of a data item as the dataset spells it: [`dataset_name`], and a digit the name starts with is written as its
/// character code ([`leading_digit`]): `2nd item` is `_x0032_nd_item` (corpus:report:"W3 Names Items", corpus:"W3 Dataset Probe"/Names_DataItemsWithSpacesAndPunctuation). A column name
/// that starts with a digit is not pinned and not changed here.
pub(crate) fn data_item_name(name: &str) -> Result<String, Signal> {
    let spelled = dataset_name(name)?;
    match (spelled.chars().next(), name.chars().next()) {
        (Some(d), Some(first)) if d.is_ascii_digit() && first == d => {
            Ok(format!("{}{}", leading_digit(d, name)?, &spelled[1..]))
        }
        (Some(d), _) if d.is_ascii_digit() => unsupported(format!(
            "the dataset name of `{name}` (a digit that comes first only after other characters were dropped is not pinned)"
        )),
        _ => Ok(spelled),
    }
}

/// A digit that starts an XML element name of a report (a dataset data item, a Word XML part element or namespace),
/// written as its character code: `1` is `_x0031_` (corpus:"LT WXP Tests"/WordXmlPart_DigitUnderscore_Plain `_x0031_LT_WXP_Digit_Under__x`),
/// `2` is `_x0032_` (the same line, `_x0032_nd_Item`; corpus:"W3 Dataset Probe"/Names_DataItemsWithSpacesAndPunctuation `_x0032_nd_item`), `0`, `3` and `9` the
/// same (corpus:"LT DLD Tests"/DLD_SaveAsXml_NamesWithLeadingDigit, corpus:"LT DLD Tests"/DLD_WordXmlPart_Plain, corpus:"LT DLD Tests"/DLD_WordXmlPart_Extended `_x0030_x_item`, `_x0033_x_item`, `_x0039_x`, in the
/// dataset and in the plain and extended Word XML part). The digits 4 to 8 are not pinned and are refused.
pub(crate) fn leading_digit(d: char, name: &str) -> Result<String, Signal> {
    match d {
        '0'..='3' | '9' => Ok(format!("_x{:04X}_", u32::from(d))),
        _ => unsupported(format!(
            "the XML name of `{name}`, which starts with the digit {d} (only 0 to 3 and 9 are pinned)"
        )),
    }
}

/// Text as an XML element writes it: `&`, `<` and `>` become entities
/// (corpus:"Probe Report SaveAs Dataset": `one <&>` is `one &lt;&amp;&gt;`). In an
/// attribute value a quote does too. A control character is refused: how the writer treats it is
/// not pinned. Rendered content is refused (`al_builtins::rendered_text`).
pub(crate) fn escape(text: &str) -> Result<String, Signal> {
    escape_as(text, false)
}

fn escape_as(text: &str, attribute: bool) -> Result<String, Signal> {
    escape_xml(text, attribute, false, None)
}

/// What an element's text comes from, as far as the measured control characters differ.
#[derive(Clone, Copy, PartialEq, Eq)]
enum ElementText {
    /// A caption or a label.
    Caption,
    /// A column over a Code value.
    Code,
    /// A column over a Text value.
    Text,
}

/// Whether `c`, a control character main refuses, is written in `text` of an element of a plain Xml stream save: a TAB in
/// every element, U+0001 in a column over a Code or Text value, the other measured characters over a Text value only.
/// Text values and captions: corpus PR 3166, objects/report/general/W3ReportDataset.al `Column_ControlCharacters`,
/// `Captions_WithATab_StayRaw`. Code and Option field columns: corpus PR 3184, the same file `Column_Code_WithATab`,
/// `Column_Code_LineBreaksAndControlCharacter`, `Captions_OptionFieldColumn_WithATab`.
fn measured_control(c: char, source: ElementText) -> bool {
    match c {
        '\t' => true,
        '\u{1}' => source != ElementText::Caption,
        '\u{8}' | '\u{B}' | '\u{C}' | '\u{1F}' | '\u{7F}' | '\u{85}' => source == ElementText::Text,
        _ => false,
    }
}

/// [`escape_xml`] of an element's text. `plain_xml`: a plain Xml stream save, where [`measured_control`] characters are
/// written, and a CR, a LF and a CR LF of a column over a Code or Text value are written as CR LF too.
fn escape_element(
    text: &str,
    column_line_breaks: bool,
    plain_xml: bool,
    source: ElementText,
) -> Result<String, Signal> {
    let value = source != ElementText::Caption;
    let new_breaks = plain_xml && value && !column_line_breaks && text.contains(['\r', '\n']);
    let controls = plain_xml.then_some(source);
    let out = escape_xml(text, false, column_line_breaks || new_breaks, controls)?;
    let new_controls = plain_xml && text.chars().any(|c| measured_control(c, source));
    if new_breaks || new_controls {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportDatasetControlCharacters);
    }
    Ok(out)
}

fn escape_xml(
    text: &str,
    attribute: bool,
    column_line_breaks: bool,
    controls: Option<ElementText>,
) -> Result<String, Signal> {
    // Rendered content never goes into a dataset or a query file: its characters would be written as known bytes into a
    // buffer without a mark (ADR-040 amendment 2026-11-12, A3b: a use that is not in table A3 refuses).
    if al_builtins::rendered_text::holds(text) {
        return Err(al_builtins::rendered_text::refusal(
            text,
            "a text written to a report dataset or a query file",
        ));
    }
    let mut out = String::with_capacity(text.len());
    let mut chars = text.chars().peekable();
    while let Some(c) = chars.next() {
        match c {
            '&' => out.push_str("&amp;"),
            '<' => out.push_str("&lt;"),
            '>' => out.push_str("&gt;"),
            '"' if attribute => out.push_str("&quot;"),
            '\r' | '\n' if column_line_breaks => {
                if c == '\r' && chars.peek() == Some(&'\n') {
                    chars.next();
                }
                out.push_str("\r\n");
            }
            // TAB, U+007F and U+0085 stay as they are; the others are a hexadecimal character reference.
            c if controls.is_some_and(|source| measured_control(c, source)) => {
                if matches!(c, '\t' | '\u{7F}' | '\u{85}') {
                    out.push(c);
                } else {
                    out.push_str(&format!("&#x{:X};", u32::from(c)));
                }
            }
            c if c.is_control() => {
                return unsupported(format!(
                    "text with the control character U+{:04X} in a dataset (its escaping is not pinned)",
                    u32::from(c)
                ));
            }
            c => out.push(c),
        }
    }
    Ok(out)
}

/// What the header carries. The values of `Extension*`, `Tenant*`, `Environment*`, the company,
/// the user and the clock depend on the app, the company, the user and the time; the probe does
/// not compare them (only `ReportName`, `ReportId`, `CompanyName`, `AboutThis*` and
/// `ReportHelpLink` are read by tests).
pub(crate) struct Header {
    pub extension_id: String,
    pub extension_name: String,
    pub extension_publisher: String,
    pub extension_version: String,
    pub report_id: String,
    pub report_name: String,
    pub report_caption: String,
    pub about_title: String,
    pub about_text: String,
    pub help_link: String,
    pub company_name: String,
    /// `CompanyName` of the company block; `None`: `company_name`, as `ReportRequest` writes it.
    pub company_row_name: Option<String>,
    pub company_id: String,
    pub user_name: String,
    /// (year, month, day, hour, minute) of the clock.
    pub now: (i32, u32, u32, u32, u32),
    /// BC 29 adds `ReportCaption` and the company information block
    /// (`al_version::Gate::ReportSaveAsXmlHeaderHasCompanyBlock`).
    pub company_block: bool,
    /// The company address lines, at most eight; the elements after them are empty.
    pub company_lines: Vec<String>,
    /// The values of the other company elements (`COMPANY_ELEMENTS`) that are not empty, by element name.
    pub company_values: Vec<(&'static str, String)>,
}

/// The company elements after the address lines, in order, with the caption element each one has (en-US), and the
/// field of the Company Information record that holds the value. The captions and the values of the CRONUS company:
/// corpus:"LT PnB SaveAs Xml"/PW_Dump_Lines033To048, corpus:"LT PnB SaveAs Xml"/PW_Dump_Lines049To064 (`0666-666-6666` is its Phone No., `World Wide Bank` its Bank Name).
/// `CompanyLogo` (the Picture field, base64) has no caption.
pub(crate) const COMPANY_ELEMENTS: [(&str, Option<&str>); 13] = [
    ("CompanyPhone", Some("Phone No.")),
    ("CompanyFaxNo", Some("Fax No.")),
    ("CompanyEmail", Some("Email")),
    ("CompanyHomePage", Some("Home Page")),
    ("CompanyLogo", None),
    ("CompanyVATRegistrationNo", Some("VAT Registration No.")),
    ("CompanyRegistrationNo", Some("Registration No.")),
    ("CompanyBankName", Some("Bank Name")),
    ("CompanyBankAccountNo", Some("Bank Account No.")),
    ("CompanyBankBranchNo", Some("Bank Branch No.")),
    ("CompanyIBAN", Some("IBAN")),
    ("CompanyBankSWIFT", Some("SWIFT Code")),
    ("CompanyGiroNo", Some("Giro No.")),
];

/// The field of the Company Information record whose value an element of `COMPANY_ELEMENTS` writes.
pub(crate) const COMPANY_FIELDS: [(&str, &str); 13] = [
    ("CompanyPhone", "Phone No."),
    ("CompanyFaxNo", "Fax No."),
    ("CompanyEmail", "E-Mail"),
    ("CompanyHomePage", "Home Page"),
    ("CompanyLogo", "Picture"),
    ("CompanyVATRegistrationNo", "VAT Registration No."),
    ("CompanyRegistrationNo", "Registration No."),
    ("CompanyBankName", "Bank Name"),
    ("CompanyBankAccountNo", "Bank Account No."),
    ("CompanyBankBranchNo", "Bank Branch No."),
    ("CompanyIBAN", "IBAN"),
    ("CompanyBankSWIFT", "SWIFT Code"),
    ("CompanyGiroNo", "Giro No."),
];

/// The language and format region of the session. Only en-US is pinned.
pub(crate) const LANGUAGE: &str = "en-US";

fn element(out: &mut String, indent: usize, name: &str, value: &str) -> Result<(), Signal> {
    // An empty value is `<Name></Name>` on one line: the probe lists `ReportHelpLink`, `TenantEntraId`
    // and others among the elements with a value although a test run states none.
    out.push_str(&" ".repeat(indent));
    out.push_str(&format!("<{name}>{}</{name}>\r\n", escape(value)?));
    Ok(())
}

impl Header {
    /// The declaration, the root element and the information block, up to the data items.
    /// Elements: corpus:"Probe Report SaveAs Dataset"/SaveAs_Xml_WritesAByteOrderMarkDeclarationAndHeader;
    /// `BCReportInformation/ReportMetadata/...` for the report's own: corpus:"Test Report Dataset HelpLink".
    /// `ReportRequest` and, from BC 29, `CompanyMetadata` follow `ReportMetadata` under `BCReportInformation`.
    fn write(&self, out: &mut String, language: &str, region: &str) -> Result<(), Signal> {
        out.push_str("<?xml version=\"1.0\" standalone=\"yes\"?>\r\n");
        out.push_str(&format!(
            "<ReportDataSet name=\"{}\" id=\"{}\" language=\"{language}\" formatRegion=\"{region}\">\r\n",
            escape_as(&self.report_name, true)?,
            escape_as(&self.report_id, true)?
        ));
        out.push_str("  <BCReportInformation>\r\n");
        out.push_str("    <ReportMetadata>\r\n");
        element(out, 6, "ExtensionId", &self.extension_id)?;
        element(out, 6, "ExtensionName", &self.extension_name)?;
        element(out, 6, "ExtensionPublisher", &self.extension_publisher)?;
        element(out, 6, "ExtensionVersion", &self.extension_version)?;
        element(out, 6, "ReportId", &self.report_id)?;
        element(out, 6, "ReportName", &self.report_name)?;
        if self.company_block {
            element(out, 6, "ReportCaption", &self.report_caption)?;
        }
        element(out, 6, "AboutThisReportTitle", &self.about_title)?;
        element(out, 6, "AboutThisReportText", &self.about_text)?;
        element(out, 6, "ReportHelpLink", &self.help_link)?;
        out.push_str("    </ReportMetadata>\r\n");
        // The request information is one element, its children two spaces further in (reports/dataset/
        // corpus:"LT Hdr Lines"/Lines_Window2, `4|<ReportRequest>` and `6|<TenantEntraId>`). Tenant and environment: nothing in the
        // corpus says what a test run reports.
        out.push_str("    <ReportRequest>\r\n");
        element(out, 6, "TenantEntraId", "")?;
        element(out, 6, "EnvironmentName", "")?;
        element(out, 6, "EnvironmentType", "")?;
        element(out, 6, "CompanyName", &self.company_name)?;
        element(out, 6, "CompanyDisplayName", &self.company_name)?;
        element(out, 6, "CompanyId", &self.company_id)?;
        element(out, 6, "UserName", &self.user_name)?;
        let (y, mo, d, h, mi) = self.now;
        element(
            out,
            6,
            "DateAndTime",
            &format!("{y:04}-{mo:02}-{d:02}T{h:02}:{mi:02}:00"),
        )?;
        element(out, 6, "Language", language)?;
        element(out, 6, "FormatRegion", region)?;
        // The clock parts sit in `DateTimeValues`, two spaces further in, and `ReportRequest` closes after it
        // (corpus:"LT PnB SaveAs Xml"/PW_Dump_Lines017To032, corpus:"W3 Dataset Probe"/PW_DumpPlain_Lines19To36 on BC 29; on BC 27 and
        // 28 corpus:"W3 Dataset Probe"/Header_RawText_LineEndsAndIndentation counts 46 line ends, the two lines of this element more than a flat list).
        out.push_str("      <DateTimeValues>\r\n");
        element(out, 8, "Year", &y.to_string())?;
        element(out, 8, "MonthNumber", &mo.to_string())?;
        element(out, 8, "DayNumber", &d.to_string())?;
        element(out, 8, "Hour", &h.to_string())?;
        element(out, 8, "Minute", &mi.to_string())?;
        out.push_str("      </DateTimeValues>\r\n");
        out.push_str("    </ReportRequest>\r\n");
        if self.company_block {
            // BC 29: the company information is a sibling of `ReportRequest`, the address lines one element of their
            // own (text/PnBReportSaveAs.al:558-596, reports/W3ReportDataset.al:532-590). The captions
            // are the texts those probes read (en-US); the values are the fields of the Company Information record.
            out.push_str("    <CompanyMetadata>\r\n");
            let row_name = self.company_row_name.as_ref().unwrap_or(&self.company_name);
            element(out, 6, "CompanyName", row_name)?;
            element(out, 6, "CompanyDisplayName", &self.company_name)?;
            out.push_str("      <CompanyAddressLines>\r\n");
            for n in 1..=8 {
                element(
                    out,
                    8,
                    &format!("CompanyAddressLine{n}"),
                    self.company_lines.get(n - 1).map_or("", String::as_str),
                )?;
            }
            out.push_str("      </CompanyAddressLines>\r\n");
            for (name, caption) in COMPANY_ELEMENTS {
                let value = self
                    .company_values
                    .iter()
                    .find(|(n, _)| *n == name)
                    .map_or("", |(_, v)| v.as_str());
                element(out, 6, name, value)?;
                if let Some(caption) = caption {
                    element(out, 6, &format!("{name}Caption"), caption)?;
                }
            }
            out.push_str("    </CompanyMetadata>\r\n");
        }
        out.push_str("  </BCReportInformation>\r\n");
        Ok(())
    }
}

/// The attribute `decimalformatter` of a Decimal column. A plain Decimal field is pinned
/// (corpus:"Probe Report SaveAs Dataset": `#,##0.00`); a field or column that states
/// `DecimalPlaces` or `AutoFormatType` may change it, which no test pins
/// (docs/probes-needed.md).
pub(crate) const DECIMAL_FORMATTER: &str = "#,##0.00";

/// The `decimalformatter` of a Decimal column. `places` is the `DecimalPlaces` of the column, else
/// of the field, as written: `min : max`, or one number for both. The format is `#,##0`, then the
/// minimum number of zeros after the point and the further optional places as `#`
/// (corpus:"Probe SaveAs Column Details"/UndefinedTimesGuidsHoursAndDecimalPlaces and
/// corpus:"PW Report SaveAs Columns Probe"/DecimalPlaces_SingleNumberRangeAndZero): `2 : 4` gives
/// `#,##0.00##`, `0 : 0` gives `#,##0`, `1` gives `#,##0.0`, `0 : 5` gives `#,##0.#####`, `0 : 2`
/// gives `#,##0.##`, `1 : 1` gives `#,##0.0`, `3 : 3` gives `#,##0.000`
/// (corpus:"Probe Col SaveAs"/DatasetText). No property is the default.
pub(crate) fn decimal_formatter(places: Option<&str>) -> Result<String, Signal> {
    let Some(places) = places else {
        return Ok(DECIMAL_FORMATTER.to_string());
    };
    let bound = |t: &str| t.trim().parse::<usize>().ok();
    let (min, max) = match places.split_once(':') {
        Some((a, b)) => (bound(a), bound(b)),
        None => (bound(places), bound(places)),
    };
    match (min, max) {
        (Some(min), Some(max)) if min <= max => {
            let mut f = String::from("#,##0");
            if max > 0 {
                f.push('.');
                f.push_str(&"0".repeat(min));
                f.push_str(&"#".repeat(max - min));
            }
            Ok(f)
        }
        _ => unsupported(format!(
            "DecimalPlaces = {places} in a dataset (not a number or a range of two)"
        )),
    }
}

/// A Time as the dataset writes it: `h:mm:ss`, a plain space, `AM` or `PM`
/// (reports/layouts-saveas/TestReportSaveAsColumnTypesContracts.al:12-14, 12:34:56 PM). The hour is not padded
/// (the culture's pattern; no single-digit hour is measured). Milliseconds are cut off, not rounded: a stored field shows the
/// value the SQL column rounded (`sqltime`, 13:30:00.999 is stored as 13:30:01), a column bound to a variable its own value
/// (streams/P132ReportTimeMs.al:181 P132_Dataset_Time_Milliseconds, Y38_P132_Dataset_Time_NearNextSecond,
/// Y38_P132_Dataset_Time_OtherMilliseconds, and the global-variable column of the Y38 tests: 23:59:59.999 is 11:59:59 PM).
pub(crate) fn time_text(ms_of_day: i64) -> Result<String, Signal> {
    let (h, m, s) = (ms_of_day / 3_600_000, ms_of_day / 60_000 % 60, ms_of_day / 1000 % 60);
    let h12 = if h % 12 == 0 { 12 } else { h % 12 };
    Ok(format!("{h12}:{m:02}:{s:02} {}", if h < 12 { "AM" } else { "PM" }))
}

/// A Date as the dataset writes it: `m/d/yyyy` (the same file, `3/5/2024`).
pub(crate) fn date_text(day: i32) -> String {
    let (y, m, d) = al_builtins::format::civil_from_day(day);
    format!("{m}/{d}/{y}")
}

/// A defined DateTime (`t` as `Value::DateTime` holds it) as the dataset writes it: the [`date_text`] and the [`time_text`].
pub(crate) fn datetime_text(t: i64) -> Result<String, Signal> {
    let ms = t - 1;
    let day = ms.div_euclid(86_400_000) as i32 + 1;
    Ok(format!("{} {}", date_text(day), time_text(ms.rem_euclid(86_400_000))?))
}

/// The kind of value a column held, for the gate of the real Html (`crate::report_render::shape`): only the kinds it tells
/// apart.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum ValueKind {
    Decimal,
    Date,
    Other,
}

impl ValueKind {
    pub(crate) fn of(v: &al_builtins::value::Value) -> ValueKind {
        match v {
            al_builtins::value::Value::Decimal(_) => ValueKind::Decimal,
            al_builtins::value::Value::Date(..) => ValueKind::Date,
            _ => ValueKind::Other,
        }
    }
}

/// The [`ValueKind`] of each column of the top-level data item, by column name, when every row it wrote held that kind.
pub(crate) type ColumnKinds = Vec<(String, Option<ValueKind>)>;

/// One column of a row: its name, an attribute written after the name, and its text.
#[derive(Clone, PartialEq, Eq)]
pub(crate) struct Column {
    pub name: String,
    pub attribute: Option<(&'static str, String)>,
    pub text: String,
    /// The XML Schema type of the column in a .NET DataSet (`TestRequestPage.SaveAsXml`), for the
    /// column types that probe pins: Integer, Text/Code, Decimal, Date, Boolean and Option.
    pub schema_type: Option<&'static str>,
    /// What the .NET DataSet writes for the value.
    pub data: DataFileText,
    pub kind: ValueKind,
}

/// The value of a column in a SaveAsXml data file (corpus:"LT AQ OP SaveAsXml Tests"/SaveAsXml_ColumnTypes_DataFile).
#[derive(Clone, Default, PartialEq, Eq)]
pub(crate) enum DataFileText {
    /// The text the dataset writes.
    #[default]
    Same,
    /// Another text (`true` for a Boolean, `2024-12-25T00:00:00+00:00` for a Date).
    Text(String),
    /// No element (a blank Date).
    Omit,
}

pub(crate) mod word_global;

/// The two SaveAs call shapes that admit line breaks in dataset columns.
#[derive(Clone, Default, PartialEq, Eq)]
pub(crate) enum SaveKind {
    #[default]
    Other,
    /// Numeric Xml stream save with empty parameters and no RecordRef
    /// (corpus:"RPT Breaks Link Tests"/SaveXml_LineBreaks_UsesCrLf,
    /// corpus:"RPT Parent Link Tests"/SaveXml_ExplicitParentLinks_SelectRelatedRows).
    /// The column side of the rule is in `escape_column_text`.
    PlainXml,
    /// The same save by `SaveAs` on a report variable: measured for control characters only
    /// (corpus PR 3166, W3ReportDataset.al `Column_ControlCharacters`, `Column_LineBreaks`).
    VariableXml,
    WordPdfRecordRef,
}

impl Dataset {
    /// The save is an Xml one to a stream without parameters and without a RecordRef.
    pub(crate) fn is_plain_xml(&self) -> bool {
        matches!(self.save_kind, SaveKind::PlainXml | SaveKind::VariableXml)
    }
}

impl SaveKind {
    /// Whether this save writes the measured control characters (`measured_control`, line breaks of a Text value).
    fn writes_controls(&self) -> bool {
        matches!(self, Self::PlainXml | Self::VariableXml)
    }

    pub(crate) fn of(
        report: &al_ir::Report,
        id: al_ir::BuiltinId,
        format: &str,
        target: &crate::reports::SaveTarget,
        parameters: &str,
        record_ref: bool,
    ) -> Self {
        use al_builtins::builtin_id::ids::{REPORT_SAVEAS_1, REPORT_SAVEAS_2};
        if !parameters.is_empty() || !matches!(target, crate::reports::SaveTarget::Stream(_)) {
            return Self::Other;
        }
        if id == REPORT_SAVEAS_1 && format == "Xml" && !record_ref {
            return Self::VariableXml;
        }
        if id != REPORT_SAVEAS_2 {
            return Self::Other;
        }
        match (format, record_ref) {
            ("Xml", false) => Self::PlainXml,
            ("Pdf", true)
                if report.default_layout_kind == "word"
                    && report.default_rendering_layout.is_none()
                    && matches!(report.layout_properties.as_slice(), [kind] if kind == "word")
                    && report.extension_layouts.is_empty() =>
            {
                Self::WordPdfRecordRef
            }
            _ => Self::Other,
        }
    }
}

/// Whether a row of a data item counts: with `PrintOnlyIfDetail` only when its nested items wrote one.
pub(crate) fn row_counts(only_if_detail: bool, detail_rows: bool) -> bool {
    !only_if_detail || detail_rows
}

/// A dataset being written: the DataItems block, and who is open.
#[derive(Clone, Default)]
pub(crate) struct Dataset {
    /// The save this dataset is written for, when `report_save::document_ready` may hand its document to a subscriber.
    pub(crate) document: Option<crate::report_save::document_ready::SaveDocument>,
    /// The plan of the save, when it renders: what the end of the render asks again (`Session::keep_render_plan`).
    pub(crate) plan: Option<Box<crate::report_save::Plan>>,
    body: String,
    save_kind: SaveKind,
    /// For every open `DataItem`: whether its own `DataItems` element is open.
    open: Vec<bool>,
    /// For every open `DataItem`: whether its data item declares nested items (an empty `DataItems` is written).
    declares: Vec<bool>,
    root: bool,
    /// The save is `ReportFormat::Pdf`.
    pub pdf: bool,
    /// The save is `ReportFormat::Xml`, in every `SaveAs` call form. Only such a dataset lets rows wait
    /// (`reports/late_columns.rs`): a request page save builds its own dataset and never sets this.
    pub xml: bool,
    /// The language a trigger set is served without a region (`reports/format_region.rs` `language_alone_served`), so
    /// `language_wants_region` does not refuse the dataset.
    pub language_alone: bool,
    /// The report's `FormatRegion` property: the `formatRegion` of the top data items and the culture of the columns
    /// (reports/runtime/YReportPropsTests.al:34-148). `None`: the session's en-US.
    pub region: Option<(String, al_builtins::format::Region)>,
    /// The culture name of the run's language when it is not the session's en-US (`de-DE` for 1031: report/
    /// corpus:"W3 ObjId Probe"/RB_SaveAs_AfterGlobalLanguage1031, corpus:"W3 ObjId Probe"/RB_SaveAs_ReportVariableLanguage1031), written in the header and on the top data items.
    pub language: Option<String>,
    /// The language of the captions and labels; `None`: as the session reads them (`reports/dataset_language.rs`, also the
    /// three below).
    pub text_language: Option<i32>,
    /// The variable or the report instance gave `language`: no assignment in a trigger changes it.
    pub language_fixed: bool,
    /// A caption or label that is not measured in `text_language` refuses the dataset; else it stays the session's.
    pub refuses_unmeasured_text: bool,
    /// The language of a SaveAs that main refused before it began (the variable's or the session's). What its cells do not
    /// measure refuses the run itself, also when a trigger failed; an assignment in a trigger does not clear it.
    pub measured_start: Option<i32>,
    /// A label collected in `text_language` differs from the session's text, or main refused it. It marks the run only when the
    /// dataset is written: a trigger may still set a language and have the labels collected again.
    pub texts_differ: bool,
    /// The OnPreReport triggers of a report variable's SaveAs are not done: an assignment there gives the texts its language.
    pub before_items: bool,
    /// An element written, whatever its kind.
    pub rows: usize,
    /// The data items of the save's own run are done, and only its OnPostReport follows (`Session::save_items_done`).
    pub items_done: bool,
    /// The `Labels` block: (column name + `Caption`, text), in the order the columns come.
    pub labels: Vec<(String, String)>,
    /// Why the Labels block cannot be written (its order is not pinned). Refused when the dataset is written, not when the run
    /// starts: a run that errors before it writes the dataset raises its own error.
    pub labels_unpinned: Option<String>,
    /// Why the dataset cannot be written in the language a trigger set (`reports/format_region.rs` `saveas_language_set`).
    pub culture_unpinned: Option<String>,
    /// Why the dataset cannot be written in a language that is pinned only with a region a trigger sets after it (cleared by
    /// that `CurrReport.FormatRegion :=`, `reports/format_region.rs`).
    pub language_wants_region: Option<String>,
    /// How often a column's AutoFormatExpression runs for each Decimal value (`reports::format_evaluations`; one reader,
    /// `reports/column_source_error.rs` `evaluate_column_format`).
    pub format_evaluations: u8,
    /// Every row, in the order written, for a .NET DataSet (`finish_data_set`).
    flat: Vec<FlatRow>,
    /// For every open `DataItem`: the state to go back to when `PrintOnlyIfDetail` drops its row, and how many rows its nested items wrote.
    marks: Vec<Mark>,
    /// The open rows whose `DataItem` element is not written yet (`reports/late_columns.rs`).
    pub(crate) late: Vec<crate::reports::late_columns::Waiting>,
}

impl Dataset {
    /// The dataset a request page save builds; `format_evaluations`: `reports::format_evaluations`.
    pub(crate) fn for_request_page(format_evaluations: u8) -> Self {
        Dataset {
            format_evaluations,
            ..Default::default()
        }
    }

    pub(crate) fn for_report_save(
        save_kind: SaveKind,
        format: &str,
        region: Option<(String, al_builtins::format::Region)>,
        language: i32,
    ) -> Self {
        Self {
            save_kind,
            pdf: format == "Pdf",
            xml: format == "Xml",
            region,
            language: (language == 1031).then(|| "de-DE".to_string()),
            ..Self::default()
        }
    }

    /// A caption formatted into a column (an Enum column): a TAB in it is written in a plain Xml stream save.
    pub(crate) fn escape_caption(dataset: Option<&Self>, text: &str) -> Result<String, Signal> {
        let plain_xml = dataset.is_some_and(|d| d.save_kind.writes_controls());
        escape_element(text, false, plain_xml, ElementText::Caption)
    }

    /// The plain numeric Xml stream save uses CRLF for a column over the report's own stored Text field
    /// (corpus:"RPT Breaks Link Tests"/SaveXml_LineBreaks_UsesCrLf).
    pub(crate) fn escape_column_text(
        dataset: Option<&Self>,
        text: &str,
        value: &Value,
        own_field: Option<&al_data::FieldDef>,
        own_source: Option<&[al_ir::Stmt]>,
    ) -> Result<String, Signal> {
        let own_text_field = own_field.is_some_and(|f| f.stored && matches!(f.ty, al_builtins::value::RtType::Text(_)));
        let xml_field_breaks = dataset.is_some_and(|d| d.save_kind == SaveKind::PlainXml)
            && own_text_field
            && matches!(value, Value::Text(_));
        // Corpus PR 2087, SavePdf_RecordRef_ComputedTextWithCrLf and
        // SavePdf_RecordRef_ComputedTextWithRepeatedCrLf measure the report's own Text global
        // with complete CRLF pairs between nonempty lines.
        let pdf_global_breaks = dataset.is_some_and(|d| d.save_kind == SaveKind::WordPdfRecordRef)
            && matches!(value, Value::Text(_))
            && text.contains("\r\n")
            && text
                .split("\r\n")
                .all(|line| !line.is_empty() && !line.contains(['\r', '\n']))
            && own_source
                .is_some_and(|r| matches!(r, [al_ir::Stmt::Exit(Some(al_ir::Expr::Load(al_ir::Place::Global(_))))]));
        let escaped = escape_element(
            text,
            xml_field_breaks || pdf_global_breaks,
            dataset.is_some_and(|d| d.save_kind.writes_controls()),
            match value {
                Value::Text(_) => ElementText::Text,
                Value::Code(_) => ElementText::Code,
                _ => ElementText::Caption,
            },
        )?;
        if pdf_global_breaks {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportWordPdfRecordRefCrlf);
        }
        Ok(escaped)
    }
}

/// A row of a data item for a .NET DataSet (`Dataset::finish_data_set`).
#[derive(Clone)]
struct FlatRow {
    /// 0 for a top-level data item, one more for each level of nesting.
    depth: usize,
    item: String,
    /// Whether nested items run under its rows (the base report's and those an extension adds).
    has_children: bool,
    cols: Vec<FlatCol>,
    kind: FlatKind,
}

/// What an entry of `Dataset::flat` stands for.
#[derive(Clone, Copy, PartialEq, Eq)]
enum FlatKind {
    /// A row the item wrote.
    Row,
    /// The item ran under the row above (its `OnPreDataItem` did not break) and read no row.
    NoRows,
    /// The item read rows and wrote none (Skip, Break in OnAfterGetRecord, PrintOnlyIfDetail).
    RowsLeftOut,
}

/// A data item as the report declares it, depth first in run order, with its columns and the .NET type of each where it is
/// known without a row (a table field of a pinned type): the schema of a SaveAsXml data file.
pub(crate) struct DeclaredItem {
    pub name: String,
    pub columns: Vec<(String, Option<&'static str>)>,
}

#[derive(Clone)]
struct FlatCol {
    name: String,
    /// The XML Schema type, for the column types that are pinned.
    ty: Option<&'static str>,
    text: String,
    /// A Decimal column's `decimalformatter`.
    formatter: Option<String>,
    data: DataFileText,
    kind: ValueKind,
}

/// The dataset as it was before a row began.
#[derive(Clone)]
struct Mark {
    body: usize,
    flat: usize,
    rows: usize,
    root: bool,
    /// Whether the parent row's `DataItems` element was open.
    parent_open: Option<bool>,
    /// Rows written by the nested items so far.
    kids: usize,
}

impl Dataset {
    /// `DataItem` elements sit at 4 spaces, and four more for each level of nesting. Its
    /// `Columns` and `DataItems` elements sit two deeper, a `Column` four deeper.
    fn pad(&mut self, spaces: usize) {
        self.body.push_str(&" ".repeat(spaces));
    }

    /// Opens a row of a data item: `<DataItem ..>` and its `Columns`.
    pub(crate) fn begin(
        &mut self,
        name: &str,
        identity: Option<(u32, &str)>,
        columns: &[Column],
        declares_children: bool,
        has_children: bool,
    ) {
        let depth = self.open.len();
        self.marks.push(Mark {
            body: self.body.len(),
            flat: self.flat.len(),
            rows: self.rows,
            root: self.root,
            parent_open: self.open.last().copied(),
            kids: 0,
        });
        if depth > 0 {
            if let Some(parent) = self.marks.len().checked_sub(2).and_then(|i| self.marks.get_mut(i)) {
                parent.kids += 1;
            }
        }
        self.flat.push(FlatRow {
            depth,
            item: name.to_string(),
            has_children,
            kind: FlatKind::Row,
            cols: columns
                .iter()
                .map(|c| FlatCol {
                    name: c.name.clone(),
                    ty: c.schema_type,
                    text: c.text.clone(),
                    formatter: c
                        .attribute
                        .as_ref()
                        .filter(|(k, _)| *k == "decimalformatter")
                        .map(|(_, v)| v.clone()),
                    data: c.data.clone(),
                    kind: c.kind,
                })
                .collect(),
        });
        if depth == 0 {
            if !self.root {
                self.root = true;
                self.body.push_str("  <DataItems>\r\n");
            }
        } else if !*self.open.last().expect("depth > 0") {
            *self.open.last_mut().expect("depth > 0") = true;
            self.pad(2 + 4 * depth);
            self.body.push_str("<DataItems>\r\n");
        }
        let at = 4 + 4 * depth;
        self.pad(at);
        self.body.push_str("<DataItem");
        if depth == 0 {
            let region = self.region.as_ref().map_or(LANGUAGE, |(r, _)| r.as_str());
            let language = self.language.as_deref().unwrap_or(LANGUAGE);
            self.body
                .push_str(&format!(" language=\"{language}\" formatRegion=\"{region}\""));
        }
        self.body.push_str(&format!(" name=\"{name}\""));
        // From BC 28 (`Gate::ReportSaveAsDataItemIdentity`): the data item's table id and a GUID.
        // A data item over the Integer table writes no systemId (corpus:"LT RLN Tests"/RLN_SaveAsVariable_Language2067,
        // corpus:"LT DLD Tests"/DLD_SaveAsXml_NamesWithLeadingDigit): `dataset_identity` gives it an empty one.
        if let Some((table, guid)) = identity {
            self.body.push_str(&format!(" tableId=\"{table}\""));
            if !guid.is_empty() {
                self.body.push_str(&format!(" systemId=\"{guid}\""));
            }
        }
        self.body.push_str(">\r\n");
        self.pad(at + 2);
        self.body.push_str("<Columns>\r\n");
        for c in columns {
            self.pad(at + 4);
            self.body.push_str(&format!("<Column name=\"{}\"", c.name));
            if let Some((k, v)) = &c.attribute {
                self.body.push_str(&format!(" {k}=\"{v}\""));
            }
            self.body.push_str(&format!(">{}</Column>\r\n", c.text));
        }
        self.pad(at + 2);
        self.body.push_str("</Columns>\r\n");
        self.open.push(false);
        self.declares.push(declares_children);
        self.rows += 1;
    }

    /// Where the rows of a data item about to run will start (`item_done`).
    /// Whether no data item has been opened yet, so that a region set now is the region of every item and column.
    pub(crate) fn nothing_written(&self) -> bool {
        self.body.is_empty() && self.open.is_empty() && !self.item_opened()
    }

    /// Whether a `DataItem` element was opened, written or still waiting (`reports/late_columns.rs`).
    pub(crate) fn item_opened(&self) -> bool {
        self.rows > 0 || !self.late.is_empty()
    }

    pub(crate) fn mark(&self) -> usize {
        self.flat.len()
    }

    /// A data item that started at `since` (`mark`) under the open row, its `OnPreDataItem` not broken, is done: when it wrote no
    /// row the data file needs to know whether it read none (`read_any` false) or left the rows it read out.
    pub(crate) fn item_done(&mut self, since: usize, read_any: bool) {
        let depth = self.open.len();
        if self.flat[since..]
            .iter()
            .any(|r| r.depth == depth && r.kind == FlatKind::Row)
        {
            return;
        }
        self.flat.push(FlatRow {
            depth,
            item: String::new(),
            has_children: false,
            cols: Vec::new(),
            kind: if read_any {
                FlatKind::RowsLeftOut
            } else {
                FlatKind::NoRows
            },
        });
    }

    /// Closes the row opened last; with `only_if_detail` (the item's `PrintOnlyIfDetail`) a row whose nested items wrote no row is
    /// taken back (corpus:"LT RpT Filters"/PrintOnlyIfDetail_Dataset, `1,3,`).
    pub(crate) fn end_row(&mut self, only_if_detail: bool) {
        let mark = self.marks.pop().expect("a row is open");
        if !row_counts(only_if_detail, mark.kids > 0) {
            self.body.truncate(mark.body);
            self.flat.truncate(mark.flat);
            self.rows = mark.rows;
            self.root = mark.root;
            self.open.pop();
            self.declares.pop();
            if let (Some(was), Some(last)) = (mark.parent_open, self.open.last_mut()) {
                *last = was;
            }
            if let Some(parent) = self.marks.last_mut() {
                parent.kids -= 1;
            }
            return;
        }
        let items_open = self.open.pop().expect("a row is open");
        let declares = self.declares.pop().unwrap_or(false);
        let at = 4 + 4 * self.open.len();
        if items_open {
            self.pad(at + 2);
            self.body.push_str("</DataItems>\r\n");
        } else if declares {
            self.pad(at + 2);
            self.body.push_str("<DataItems />\r\n");
        }
        self.pad(at);
        self.body.push_str("</DataItem>\r\n");
    }

    /// The bytes of the .NET DataSet `TestRequestPage.SaveAsXml` writes: the schema of the rows (one
    /// element per column with its .NET type) and a `Result` element per row, behind a byte order
    /// mark (corpus:"Probe RP SaveAsXml":
    /// SaveAs_ReportDataFile_IsADataSet, one data item with Integer and Text columns).
    ///
    /// The file is one flat table `Result` (corpus:"LT Y17 RP SaveAsXml Trees", BC 27, 28 and 29 alike):
    /// - The schema lists the columns of every declared data item, depth first in run order, also of an item that wrote no row
    ///   (corpus:"LT Y17 RP SaveAsXml Trees"/Y17_SaveAsXml_A3_Schema A3, corpus:"LT Y17 RP SaveAsXml Trees"/Y17_SaveAsXml_B2_Schema B2, corpus:"LT Y17 RP SaveAsXml Trees"/Y17_SaveAsXml_C1_Schema C1 `TTotal` after the nested items, corpus:"LT Y17 RP SaveAsXml Trees"/Y17_SaveAsXml_D1_Schema D1 no row at all, corpus:"LT Y17 RP SaveAsXml Trees"/Y17_SaveAsXml_D2_Schema D2, corpus:"LT Y17 RP SaveAsXml Trees"/Y17_SaveAsXml_B3_Schema B3).
    /// - A row of an item with no nested items gives one Result with the columns of the rows above it and its own (corpus:"LT Y17 RP SaveAsXml Trees"/Y17_SaveAsXml_A3_Rows A3).
    /// - Under a row, its nested items in run order: each row of a nested item gives its Results; a nested item that ran and read
    ///   no row gives one Result with the columns down to the row (corpus:"LT Y17 RP SaveAsXml Trees"/Y17_SaveAsXml_A3_Rows A3 C 1/20 and P 2; corpus:"LT Y17 RP SaveAsXml Trees"/Y17_SaveAsXml_B2_Rows B2 P 2 before its D row, P 3
    ///   after its C row); one that broke in OnPreDataItem gives none (corpus:"LT Y17 RP SaveAsXml Trees"/Y17_SaveAsXml_B3_Rows B3).
    /// - A Result with no column is not written (:626 B0, column-less items over an Integer loop).
    ///
    /// A Decimal column is `xs:decimal` with its value as it is and a `<Name>Format` column after it, the column's
    /// `decimalformatter` (corpus:"LT AQ OP SaveAsXml Tests"/SaveAsXml_ColumnTypes_DataFile, `AmountCFormat` `#,##0.00`; the other formatters: lt-y67-saveasxml-columns/
    /// corpus:"LT Y67 RC Tests"/Columns_DecimalFormatters, `column_formatter`). An empty Text is `<Name />` (corpus:"LT AQ OP SaveAsXml Tests"/SaveAsXml_ColumnTypes_DataFile `<NameC />`). Refused: a row whose
    /// every nested item broke, an item that read rows and wrote none, a column of an unpinned type, a column name used twice.
    pub(crate) fn finish_data_set(self, declared: &[DeclaredItem]) -> Result<Vec<u8>, Signal> {
        let flat = &self.flat;
        // The columns of the schema: the declared ones; a written row gives the type where the declaration does not.
        let mut schema: Vec<(&str, &'static str)> = Vec::new();
        for item in declared {
            let rows: Vec<&FlatRow> = flat
                .iter()
                .filter(|r| r.kind == FlatKind::Row && r.item == item.name)
                .collect();
            for r in &rows {
                if r.cols.iter().map(|c| &c.name).ne(item.columns.iter().map(|(n, _)| n)) {
                    return unsupported(format!(
                        "a SaveAsXml data file whose data item {} wrote other columns than it declares (not pinned)",
                        item.name
                    ));
                }
            }
            for (k, (name, declared_ty)) in item.columns.iter().enumerate() {
                let written = rows.first().map(|r| r.cols[k].ty);
                let ty: &'static str = match (written, *declared_ty) {
                    (Some(Some(t)), _) | (None, Some(t)) => t,
                    _ => {
                        return unsupported(format!(
                            "the SaveAsXml data file column {name}, a type with no pinned .NET type"
                        ));
                    }
                };
                if schema.iter().any(|(n, _)| n == name) {
                    return unsupported(format!(
                        "a SaveAsXml data file with the column {name} in two data items (not pinned)"
                    ));
                }
                schema.push((name, ty));
            }
        }
        if let Some(r) = flat
            .iter()
            .find(|r| r.kind == FlatKind::Row && !declared.iter().any(|d| d.name == r.item))
        {
            return unsupported(format!(
                "a SaveAsXml data file with a row of data item {} the report does not declare (not pinned)",
                r.item
            ));
        }
        let mut out = String::new();
        out.push_str("<?xml version=\"1.0\" standalone=\"yes\"?>\r\n<DataSet>\r\n");
        out.push_str("  <xs:schema id=\"NewDataSet\" xmlns=\"\" xmlns:xs=\"http://www.w3.org/2001/XMLSchema\" xmlns:msdata=\"urn:schemas-microsoft-com:xml-msdata\">\r\n");
        out.push_str("    <xs:element name=\"NewDataSet\" msdata:IsDataSet=\"true\" msdata:MainDataTable=\"Result\" msdata:Locale=\"en-US\">\r\n");
        out.push_str("      <xs:complexType>\r\n        <xs:choice minOccurs=\"0\" maxOccurs=\"unbounded\">\r\n");
        out.push_str("          <xs:element name=\"Result\" msdata:Locale=\"en-US\">\r\n            <xs:complexType>\r\n              <xs:sequence>\r\n");
        for (name, ty) in &schema {
            let attributes = crate::data_file_types::element_attributes(ty);
            out.push_str(&format!(
                "                <xs:element name=\"{name}\" {attributes} minOccurs=\"0\" />\r\n"
            ));
            if *ty == "xs:decimal" {
                out.push_str(&format!(
                    "                <xs:element name=\"{name}Format\" type=\"xs:string\" minOccurs=\"0\" />\r\n"
                ));
            }
        }
        out.push_str("              </xs:sequence>\r\n            </xs:complexType>\r\n          </xs:element>\r\n");
        out.push_str("        </xs:choice>\r\n      </xs:complexType>\r\n    </xs:element>\r\n  </xs:schema>\r\n");
        let mut results: Vec<Vec<&FlatCol>> = Vec::new();
        let mut i = 0;
        while i < flat.len() {
            // An item at the top that wrote no row adds nothing (corpus:"LT Y17 RP SaveAsXml Trees"/Y17_SaveAsXml_D1_Rows D1).
            if flat[i].kind == FlatKind::Row {
                Self::results_of(flat, i, &[], &mut results)?;
            }
            i = Self::subtree_end(flat, i);
        }
        for row in results.iter().filter(|r| !r.is_empty()) {
            out.push_str("  <Result>\r\n");
            for c in row {
                let text = match &c.data {
                    DataFileText::Omit => continue,
                    DataFileText::Text(t) => t,
                    DataFileText::Same => &c.text,
                };
                if text.is_empty() {
                    // An empty Text is an empty element; an empty value of another type is not pinned.
                    if c.ty != Some("xs:string") {
                        return unsupported(format!(
                            "an empty value of column {} in a SaveAsXml data file (not pinned)",
                            c.name
                        ));
                    }
                    out.push_str(&format!("    <{} />\r\n", c.name));
                } else {
                    out.push_str(&format!("    <{name}>{text}</{name}>\r\n", name = c.name));
                }
                if c.ty == Some("xs:decimal") {
                    let f = c.formatter.as_deref().unwrap_or_default();
                    out.push_str(&format!("    <{name}Format>{f}</{name}Format>\r\n", name = c.name));
                }
            }
            out.push_str("  </Result>\r\n");
        }
        out.push_str("</DataSet>\r\n");
        let mut bytes = vec![0xEF, 0xBB, 0xBF];
        bytes.extend_from_slice(out.as_bytes());
        Ok(bytes)
    }

    /// The index after the entry at `i` and everything nested under it.
    fn subtree_end(flat: &[FlatRow], i: usize) -> usize {
        let depth = flat[i].depth;
        let mut j = i + 1;
        while j < flat.len() && flat[j].depth > depth {
            j += 1;
        }
        j
    }

    /// The Results of row `i` of `flat` under the columns `above` (`finish_data_set`).
    fn results_of<'a>(
        flat: &'a [FlatRow],
        i: usize,
        above: &[&'a FlatCol],
        out: &mut Vec<Vec<&'a FlatCol>>,
    ) -> Result<(), Signal> {
        let mut cols = above.to_vec();
        cols.extend(flat[i].cols.iter());
        let end = Self::subtree_end(flat, i);
        if end == i + 1 {
            if flat[i].has_children {
                return unsupported(
                    "a SaveAsXml data file with a row whose every nested data item broke in OnPreDataItem (not pinned)",
                );
            }
            out.push(cols);
            return Ok(());
        }
        let mut j = i + 1;
        while j < end {
            match flat[j].kind {
                FlatKind::Row => Self::results_of(flat, j, &cols, out)?,
                FlatKind::NoRows => out.push(cols.clone()),
                // Whether the row above gets a Result of its own is not pinned. Under no column at all there is nothing to
                // write either way (a Result with no column is not written).
                FlatKind::RowsLeftOut if cols.is_empty() => {}
                FlatKind::RowsLeftOut => {
                    return unsupported(
                        "a SaveAsXml data file of a report whose nested data item read rows and wrote none (Skip, Break or PrintOnlyIfDetail; not pinned)",
                    );
                }
            }
            j = Self::subtree_end(flat, j);
        }
        Ok(())
    }

    /// [`Dataset::finish`], the number of data item records written, and the [`ColumnKinds`] of the rows of the top-level data
    /// items.
    pub(crate) fn finish_counted(self, header: &Header) -> Result<(Vec<u8>, usize, ColumnKinds), Signal> {
        let rows = self.rows;
        let kinds = self.top_column_kinds();
        Ok((self.finish(header)?, rows, kinds))
    }

    fn top_column_kinds(&self) -> ColumnKinds {
        let mut kinds: ColumnKinds = Vec::new();
        for row in self.flat.iter().filter(|r| r.depth == 0 && r.kind == FlatKind::Row) {
            for c in &row.cols {
                match kinds.iter_mut().find(|(n, _)| *n == c.name) {
                    Some((_, k)) if *k != Some(c.kind) => *k = None,
                    Some(_) => {}
                    None => kinds.push((c.name.clone(), Some(c.kind))),
                }
            }
        }
        kinds
    }

    /// The bytes of the whole dataset: the byte order mark, the header, the data items.
    pub(crate) fn finish(self, header: &Header) -> Result<Vec<u8>, Signal> {
        debug_assert!(self.open.is_empty());
        let mut wants_region = self.language_wants_region;
        if (self.language_alone && wants_region.take().is_some()) || self.texts_differ {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportLanguageEveryStart);
        }
        if let Some(why) = self.labels_unpinned.or(self.culture_unpinned).or(wants_region) {
            return Err(Signal::unsupported(why));
        }
        let mut out = String::new();
        // The header names the run's language and region as the data items do (corpus:"BD Region Tests"/BdSetter_DeDE,
        // corpus:"BD Region Tests"/BdSetterLanguage_1031_EnUS for a trigger's setter, corpus:"BD Region Tests"/BdProperty_De_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Gb_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Fr_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Jp_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Zz_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Dk_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Us_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Nl_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Ch_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_It_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Es_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Se_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_No_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_NotSet_DatasetAndFormat for the property).
        header.write(
            &mut out,
            self.language.as_deref().unwrap_or(LANGUAGE),
            self.region.as_ref().map_or(LANGUAGE, |(r, _)| r.as_str()),
        )?;
        // corpus:"Probe Col SaveAs"/Seed, corpus:"Probe Col SaveAs"/DatasetText: between the information block and
        // the data items.
        if !self.labels.is_empty() {
            out.push_str("  <Labels>\r\n");
            for (name, text) in &self.labels {
                out.push_str(&format!(
                    "    <Label name=\"{}\">{}</Label>\r\n",
                    escape_as(name, true)?,
                    escape_element(text, false, self.save_kind.writes_controls(), ElementText::Caption)?
                ));
            }
            out.push_str("  </Labels>\r\n");
        }
        out.push_str(&self.body);
        if self.root {
            out.push_str("  </DataItems>\r\n");
        } else if self.body.is_empty() {
            // A report with no row at all still writes the element, in the XmlWriter's short form `  <DataItems />`
            // (reports/PTSaveAsEmpty.al:no_rows; corpus:"PW Report SaveAs Columns Probe"/Labels_NoRowAtAll).
            out.push_str("  <DataItems />\r\n");
        }
        out.push_str("</ReportDataSet>");
        let mut bytes = vec![0xEF, 0xBB, 0xBF];
        bytes.extend_from_slice(out.as_bytes());
        Ok(bytes)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn col(name: &str, ty: &'static str, text: &str) -> Column {
        Column {
            name: name.into(),
            attribute: (ty == "xs:decimal").then(|| ("decimalformatter", "#,##0.00".to_string())),
            text: text.into(),
            schema_type: Some(ty),
            data: DataFileText::Same,
            kind: ValueKind::Other,
        }
    }

    fn data_file_rows(d: Dataset, items: &[DeclaredItem]) -> String {
        let bytes = d.finish_data_set(items).unwrap();
        let text = String::from_utf8(bytes[3..].to_vec()).unwrap().replace("\r\n", "|");
        text[text.find("</xs:schema>|").unwrap() + 13..].to_string()
    }

    // corpus:"LT AQ OP SaveAsXml Tests"/SaveAsXml_NestedDataItems_DataFile (and TO_SaveAsXml_Nested_Rows on
    // corpus branch al-runtime-rs-staging-pub-to): one Result per child row with the parent's columns first, a parent without
    // child rows only its own; a Decimal adds its Format column (corpus:"LT AQ OP SaveAsXml Tests"/SaveAsXml_ColumnTypes_DataFile), an empty Text is an empty element (corpus:"LT AQ OP SaveAsXml Tests"/SaveAsXml_ColumnTypes_DataFile).
    #[test]
    fn a_nested_data_item_gives_one_result_per_child_row() {
        let items = declared(&[
            ("Parent", &[("PId", "xs:int"), ("PName", "xs:string")]),
            ("Child", &[("CLine", "xs:int"), ("CQty", "xs:decimal")]),
        ]);
        let mut d = Dataset::default();
        d.begin(
            "Parent",
            None,
            &[col("PId", "xs:int", "1"), col("PName", "xs:string", "a")],
            true,
            true,
        );
        let since = d.mark();
        d.begin(
            "Child",
            None,
            &[col("CLine", "xs:int", "10"), col("CQty", "xs:decimal", "1.5")],
            false,
            false,
        );
        d.end_row(false);
        d.item_done(since, true);
        d.end_row(false);
        d.begin(
            "Parent",
            None,
            &[col("PId", "xs:int", "2"), col("PName", "xs:string", "")],
            true,
            true,
        );
        let since = d.mark();
        d.item_done(since, false);
        d.end_row(false);
        assert_eq!(
            data_file_rows(d, &items),
            "  <Result>|    <PId>1</PId>|    <PName>a</PName>|    <CLine>10</CLine>|    <CQty>1.5</CQty>|    <CQtyFormat>#,##0.00</CQtyFormat>|  </Result>|  <Result>|    <PId>2</PId>|    <PName />|  </Result>|</DataSet>|"
        );
    }

    // corpus:"LT AQ OP SaveAsXml Tests"/SaveAsXml_TwoTopLevelDataItems_DataFile: the rows of each item with only its own columns, one item after the other.
    #[test]
    fn data_items_side_by_side_give_their_rows_one_after_the_other() {
        let items = declared(&[("Parent", &[("PId", "xs:int")]), ("Child", &[("CLine", "xs:int")])]);
        let mut d = Dataset::default();
        d.begin("Parent", None, &[col("PId", "xs:int", "1")], false, false);
        d.end_row(false);
        d.begin("Child", None, &[col("CLine", "xs:int", "10")], false, false);
        d.end_row(false);
        assert_eq!(
            data_file_rows(d, &items),
            "  <Result>|    <PId>1</PId>|  </Result>|  <Result>|    <CLine>10</CLine>|  </Result>|</DataSet>|"
        );
    }

    fn declared(items: &[(&str, &[(&str, &'static str)])]) -> Vec<DeclaredItem> {
        items
            .iter()
            .map(|(name, cols)| DeclaredItem {
                name: name.to_string(),
                columns: cols.iter().map(|(c, t)| (c.to_string(), Some(*t))).collect(),
            })
            .collect()
    }

    fn data_file(d: Dataset, items: &[DeclaredItem]) -> Result<String, Signal> {
        let bytes = d.finish_data_set(items)?;
        Ok(String::from_utf8(bytes[3..].to_vec()).unwrap().replace("\r\n", "|"))
    }

    fn rows_of(text: &str) -> String {
        text[text.find("</xs:schema>|").unwrap() + 13..].replace("  ", "")
    }

    fn schema_columns(text: &str) -> String {
        text.split('|')
            .filter(|l| l.contains("minOccurs=\"0\" />"))
            .map(|l| l.trim().to_string() + "|")
            .collect()
    }

    // corpus:"LT Y17 RP SaveAsXml Trees"/Y17_SaveAsXml_A3_Rows: one Result per leaf with the columns of every
    // level above it; a middle row whose nested item ran with no row gives a Result with the columns down to it (C 1/20), a parent
    // whose child item has no row one with its own (P 2). corpus:"LT Y17 RP SaveAsXml Trees"/Y17_SaveAsXml_A3_Schema the schema lists the declared columns depth first.
    #[test]
    fn three_levels_give_one_result_per_leaf_and_one_per_item_without_rows() {
        let items = declared(&[
            ("P", &[("PId", "xs:int"), ("PName", "xs:string")]),
            ("C", &[("CLine", "xs:int"), ("CQty", "xs:decimal")]),
            ("G", &[("GSub", "xs:int"), ("GNote", "xs:string")]),
        ]);
        let mut d = Dataset::default();
        let p = |id: &str, name: &str| vec![col("PId", "xs:int", id), col("PName", "xs:string", name)];
        let c = |line: &str, qty: &str| vec![col("CLine", "xs:int", line), col("CQty", "xs:decimal", qty)];
        let g = |sub: &str, note: &str| vec![col("GSub", "xs:int", sub), col("GNote", "xs:string", note)];
        d.begin("P", None, &p("1", "a"), true, true);
        let cs = d.mark();
        d.begin("C", None, &c("10", "1.5"), true, true);
        let gs = d.mark();
        for (sub, note) in [("1", "x"), ("2", "y")] {
            d.begin("G", None, &g(sub, note), false, false);
            d.end_row(false);
        }
        d.item_done(gs, true);
        d.end_row(false);
        d.begin("C", None, &c("20", "2"), true, true);
        let gs = d.mark();
        d.item_done(gs, false);
        d.end_row(false);
        d.item_done(cs, true);
        d.end_row(false);
        d.begin("P", None, &p("2", ""), true, true);
        let cs = d.mark();
        d.item_done(cs, false);
        d.end_row(false);
        d.begin("P", None, &p("3", "c"), true, true);
        let cs = d.mark();
        d.begin("C", None, &c("10", "0"), true, true);
        let gs = d.mark();
        d.begin("G", None, &g("1", "z"), false, false);
        d.end_row(false);
        d.item_done(gs, true);
        d.end_row(false);
        d.item_done(cs, true);
        d.end_row(false);
        let text = data_file(d, &items).unwrap();
        assert_eq!(
            schema_columns(&text),
            "<xs:element name=\"PId\" type=\"xs:int\" minOccurs=\"0\" />|<xs:element name=\"PName\" type=\"xs:string\" minOccurs=\"0\" />|<xs:element name=\"CLine\" type=\"xs:int\" minOccurs=\"0\" />|<xs:element name=\"CQty\" type=\"xs:decimal\" minOccurs=\"0\" />|<xs:element name=\"CQtyFormat\" type=\"xs:string\" minOccurs=\"0\" />|<xs:element name=\"GSub\" type=\"xs:int\" minOccurs=\"0\" />|<xs:element name=\"GNote\" type=\"xs:string\" minOccurs=\"0\" />|"
        );
        assert_eq!(
            rows_of(&text),
            "<Result>|<PId>1</PId>|<PName>a</PName>|<CLine>10</CLine>|<CQty>1.5</CQty>|<CQtyFormat>#,##0.00</CQtyFormat>|<GSub>1</GSub>|<GNote>x</GNote>|</Result>|<Result>|<PId>1</PId>|<PName>a</PName>|<CLine>10</CLine>|<CQty>1.5</CQty>|<CQtyFormat>#,##0.00</CQtyFormat>|<GSub>2</GSub>|<GNote>y</GNote>|</Result>|<Result>|<PId>1</PId>|<PName>a</PName>|<CLine>20</CLine>|<CQty>2</CQty>|<CQtyFormat>#,##0.00</CQtyFormat>|</Result>|<Result>|<PId>2</PId>|<PName />|</Result>|<Result>|<PId>3</PId>|<PName>c</PName>|<CLine>10</CLine>|<CQty>0</CQty>|<CQtyFormat>#,##0.00</CQtyFormat>|<GSub>1</GSub>|<GNote>z</GNote>|</Result>|</DataSet>|"
        );
    }

    // corpus:"LT Y17 RP SaveAsXml Trees"/Y17_SaveAsXml_B2_Rows: children in declaration order per parent; a child item without rows gives a
    // Result with the parent's columns, also when the other child has rows (P 2, P 3). corpus:"LT Y17 RP SaveAsXml Trees"/Y17_SaveAsXml_B3_Rows B3_Rows: a child item that breaks in
    // OnPreDataItem gives none (P 3 has only its C row).
    #[test]
    fn a_child_item_without_rows_gives_the_parent_alone_and_a_broken_one_nothing() {
        let items = declared(&[
            ("P", &[("PId", "xs:int")]),
            ("C", &[("CLine", "xs:int")]),
            ("D", &[("DNo", "xs:int")]),
        ]);
        let run = |d_breaks: bool| {
            let mut d = Dataset::default();
            for (p, c_rows, d_rows) in [("1", 1, 1), ("2", 0, 1), ("3", 1, 0)] {
                d.begin("P", None, &[col("PId", "xs:int", p)], true, true);
                for (item, n, column, breaks) in [("C", c_rows, "CLine", false), ("D", d_rows, "DNo", d_breaks)] {
                    if breaks {
                        continue;
                    }
                    let since = d.mark();
                    for _ in 0..n {
                        d.begin(item, None, &[col(column, "xs:int", "7")], false, false);
                        d.end_row(false);
                    }
                    d.item_done(since, n > 0);
                }
                d.end_row(false);
            }
            d
        };
        assert_eq!(
            rows_of(&data_file(run(false), &items).unwrap()),
            "<Result>|<PId>1</PId>|<CLine>7</CLine>|</Result>|<Result>|<PId>1</PId>|<DNo>7</DNo>|</Result>|<Result>|<PId>2</PId>|</Result>|<Result>|<PId>2</PId>|<DNo>7</DNo>|</Result>|<Result>|<PId>3</PId>|<CLine>7</CLine>|</Result>|<Result>|<PId>3</PId>|</Result>|</DataSet>|"
        );
        // P 2 of the second run: C has no row, D breaks: one Result with the parent's columns.
        assert_eq!(
            rows_of(&data_file(run(true), &items).unwrap()),
            "<Result>|<PId>1</PId>|<CLine>7</CLine>|</Result>|<Result>|<PId>2</PId>|</Result>|<Result>|<PId>3</PId>|<CLine>7</CLine>|</Result>|</DataSet>|"
        );
    }

    // corpus:"LT Y17 RP SaveAsXml Trees"/Y17_SaveAsXml_B0_Rows B0_Rows: rows of items without columns give no Result; corpus:"LT Y17 RP SaveAsXml Trees"/Y17_SaveAsXml_D1_Rows D1_Rows: no row at all is the schema of
    // the declared columns and no Result.
    #[test]
    fn items_without_columns_give_no_result_and_no_row_gives_only_the_schema() {
        let items = declared(&[("Top", &[]), ("C", &[]), ("Loop", &[("LNum", "xs:int")])]);
        let mut d = Dataset::default();
        d.begin("Top", None, &[], true, true);
        let since = d.mark();
        for _ in 0..3 {
            d.begin("C", None, &[], false, false);
            d.end_row(false);
        }
        d.item_done(since, true);
        let since = d.mark();
        for n in ["1", "2"] {
            d.begin("Loop", None, &[col("LNum", "xs:int", n)], false, false);
            d.end_row(false);
        }
        d.item_done(since, true);
        d.end_row(false);
        let text = data_file(d, &items).unwrap();
        assert_eq!(
            schema_columns(&text),
            "<xs:element name=\"LNum\" type=\"xs:int\" minOccurs=\"0\" />|"
        );
        assert_eq!(
            rows_of(&text),
            "<Result>|<LNum>1</LNum>|</Result>|<Result>|<LNum>2</LNum>|</Result>|</DataSet>|"
        );
        let items = declared(&[("P", &[("PId", "xs:int"), ("PName", "xs:string")])]);
        let mut d = Dataset::default();
        let since = d.mark();
        d.item_done(since, false);
        let text = data_file(d, &items).unwrap();
        assert_eq!(rows_of(&text), "</DataSet>|");
        assert!(schema_columns(&text).contains("PName"));
    }

    // corpus:"LT AQ OP SaveAsXml Tests"/SaveAsXml_ColumnTypes_DataFile: a Date is `xs:dateTime` with
    // `msdata:DateTimeMode="Local"`, written `2024-12-25T00:00:00+00:00` and left out when blank; a Boolean `xs:boolean`, `true` or
    // `false`; an Option `xs:string`, the member.
    #[test]
    fn dates_booleans_and_options_have_their_data_file_types() {
        let items = declared(&[(
            "Row",
            &[("DayC", "xs:dateTime"), ("FlagC", "xs:boolean"), ("KindC", "xs:string")],
        )]);
        let row = |day: DataFileText, day_text: &str, flag: bool, kind: &str| {
            vec![
                Column {
                    data: day,
                    ..col("DayC", "xs:dateTime", day_text)
                },
                Column {
                    data: DataFileText::Text(flag.to_string()),
                    ..col("FlagC", "xs:boolean", if flag { "True" } else { "False" })
                },
                col("KindC", "xs:string", kind),
            ]
        };
        let mut d = Dataset::default();
        d.begin(
            "Row",
            None,
            &row(
                DataFileText::Text("2024-12-25T00:00:00+00:00".into()),
                "12/25/2024",
                true,
                "Gamma",
            ),
            false,
            false,
        );
        d.end_row(false);
        d.begin("Row", None, &row(DataFileText::Omit, "", false, "Alpha"), false, false);
        d.end_row(false);
        let text = data_file(d, &items).unwrap();
        assert_eq!(
            schema_columns(&text),
            "<xs:element name=\"DayC\" msdata:DateTimeMode=\"Local\" type=\"xs:dateTime\" minOccurs=\"0\" />|<xs:element name=\"FlagC\" type=\"xs:boolean\" minOccurs=\"0\" />|<xs:element name=\"KindC\" type=\"xs:string\" minOccurs=\"0\" />|"
        );
        assert_eq!(
            rows_of(&text),
            "<Result>|<DayC>2024-12-25T00:00:00+00:00</DayC>|<FlagC>true</FlagC>|<KindC>Gamma</KindC>|</Result>|<Result>|<FlagC>false</FlagC>|<KindC>Alpha</KindC>|</Result>|</DataSet>|"
        );
    }

    // corpus:"LT Y51 OP SaveAsXml Time"/SaveAsXml_TimeColumn_Field: a Guid names its .NET type in `msdata:DataType`.
    #[test]
    fn a_guid_column_names_its_dotnet_type() {
        let g = crate::data_file_types::of_value(
            &al_builtins::value::Value::Guid([0; 16]),
            Some(&al_version::Target::for_bc(
                al_version::BcVersion::parse("29.0").unwrap(),
            )),
        )
        .unwrap()
        .0;
        let items = declared(&[("Row", &[("GC", g)])]);
        let mut d = Dataset::default();
        d.begin(
            "Row",
            None,
            &[col("GC", g, "00000000-0000-0000-0000-000000000000")],
            false,
            false,
        );
        d.end_row(false);
        let text = data_file(d, &items).unwrap();
        assert_eq!(
            schema_columns(&text),
            "<xs:element name=\"GC\" msdata:DataType=\"System.Guid, System.Private.CoreLib, Version=10.0.0.0, Culture=neutral, PublicKeyToken=7cec85d7bea7798e\" type=\"xs:string\" minOccurs=\"0\" />|"
        );
    }

    // Not pinned: a row whose every nested item broke, a nested item that read rows and wrote none (Skip, Break in
    // OnAfterGetRecord), a declared column whose type is unknown. A top item that left out every row writes nothing.
    #[test]
    fn data_file_shapes_no_test_pins_are_refused() {
        let items = declared(&[("P", &[("PId", "xs:int")]), ("C", &[("CLine", "xs:int")])]);
        let mut d = Dataset::default();
        d.begin("P", None, &[col("PId", "xs:int", "1")], true, true);
        d.end_row(false);
        assert!(matches!(d.finish_data_set(&items), Err(Signal::Unsupported(_))));
        let mut d = Dataset::default();
        d.begin("P", None, &[col("PId", "xs:int", "1")], true, true);
        let since = d.mark();
        d.item_done(since, true);
        d.end_row(false);
        assert!(matches!(d.finish_data_set(&items), Err(Signal::Unsupported(_))));
        let mut d = Dataset::default();
        let since = d.mark();
        d.item_done(since, true);
        assert_eq!(rows_of(&data_file(d, &items).unwrap()), "</DataSet>|");
        let unknown = vec![DeclaredItem {
            name: "P".into(),
            columns: vec![("PId".into(), None)],
        }];
        let d = Dataset::default();
        assert!(matches!(d.finish_data_set(&unknown), Err(Signal::Unsupported(_))));
    }

    // corpus:"Probe Col SaveAs"/Seed, corpus:"Probe Col SaveAs"/DatasetText
    #[test]
    fn decimal_places_decide_the_formatter() {
        assert_eq!(decimal_formatter(None).unwrap(), "#,##0.00");
        assert_eq!(decimal_formatter(Some("1 : 1")).unwrap(), "#,##0.0");
        assert_eq!(decimal_formatter(Some("3:3")).unwrap(), "#,##0.000");
        // corpus:"Probe SaveAs Column Details" and corpus:"PW Report SaveAs Columns Probe"
        for (places, want) in [
            ("2 : 4", "#,##0.00##"),
            ("0 : 0", "#,##0"),
            ("1", "#,##0.0"),
            ("0 : 5", "#,##0.#####"),
            ("0 : 2", "#,##0.##"),
        ] {
            assert_eq!(decimal_formatter(Some(places)).unwrap(), want, "{places}");
        }
        assert!(decimal_formatter(Some("4 : 2")).is_err());
        assert!(decimal_formatter(Some("x")).is_err());
    }

    #[test]
    fn time_and_date_follow_the_en_us_pattern() {
        assert_eq!(time_text(45_296_000).unwrap(), "12:34:56 PM");
        assert_eq!(time_text(0).unwrap(), "12:00:00 AM");
        // Milliseconds are cut off (corpus:"LT P132 Report Tests" P132_Dataset_Time_Milliseconds, Y38_*).
        assert_eq!(time_text(1).unwrap(), "12:00:00 AM");
        assert_eq!(time_text(48_600_999).unwrap(), "1:30:00 PM");
        assert_eq!(time_text(86_399_999).unwrap(), "11:59:59 PM");
    }

    #[test]
    fn plain_names_are_kept() {
        assert_eq!(dataset_name("PNo").unwrap(), "PNo");
        assert_eq!(
            dataset_name("Change_Log_Setup__Table___Table_No__").unwrap(),
            "Change_Log_Setup__Table___Table_No__"
        );
    }

    // corpus:"Test Report Nested Link Parent"/DescribeJoin (`//DataItem[@name="Change_Log_Setup_Table"]`)
    #[test]
    fn a_name_with_spaces_and_parentheses_is_spelled_the_way_the_example_shows() {
        assert_eq!(
            dataset_name("Change Log Setup (Table)").unwrap(),
            "Change_Log_Setup_Table"
        );
        assert_eq!(
            dataset_name("Change Log Setup (Field)").unwrap(),
            "Change_Log_Setup_Field"
        );
    }

    // corpus:"LT Report Dataset Names"/SaveAsXml_DataItemNames_DotsAndSlashes.
    #[test]
    fn a_run_of_dots_slashes_and_spaces_is_one_underscore() {
        for (name, want) in [
            ("A. B", "A_B"),
            ("C/D", "C_D"),
            ("G..H", "G_H"),
            ("I./J", "I_J"),
            ("K  L", "K_L"),
            ("M.", "M"),
            (".N", "_N"),
            ("O. . P", "O_P"),
            ("Q//R", "Q_R"),
        ] {
            assert_eq!(dataset_name(name).unwrap(), want, "{name}");
        }
        // corpus:"W3 Dataset Probe"/Names_DataItemsWithSpacesAndPunctuation.
        assert_eq!(dataset_name("Child-Item.1").unwrap(), "Child_Item_1");
        assert_eq!(data_item_name("2nd item").unwrap(), "_x0032_nd_item");
        // A leading digit is pinned for 0 to 3 and 9 (corpus:"LT WXP Tests"/WordXmlPart_DigitUnderscore_Plain, corpus:"W3 Dataset Probe"/Names_DataItemsWithSpacesAndPunctuation,
        // corpus:"LT DLD Tests"/DLD_SaveAsXml_NamesWithLeadingDigit); 4 to 8 are not.
        assert_eq!(data_item_name("1st item").unwrap(), "_x0031_st_item");
        assert_eq!(data_item_name("0 item").unwrap(), "_x0030__item");
        assert_eq!(data_item_name("9th item").unwrap(), "_x0039_th_item");
        for name in ["4 item", "8th item"] {
            assert!(matches!(data_item_name(name), Err(Signal::Unsupported(_))), "{name}");
        }
        assert_eq!(data_item_name("My Item (x)").unwrap(), "My_Item_x");
        assert!(dataset_name("A-.B").is_err());
        assert!(dataset_name("-A B").is_err());
        assert!(dataset_name("M..").is_err());
        assert!(dataset_name("/M").is_err());
    }

    #[test]
    fn a_name_the_example_does_not_cover_is_refused() {
        assert!(dataset_name("A(B)").is_err());
        assert!(dataset_name("").is_err());
    }

    // corpus:"Probe Report SaveAs Dataset"/SaveAs_Xml_DataItemsBlock_ExactText (`one <&>`)
    #[test]
    fn text_is_escaped() {
        assert_eq!(escape("one <&>").unwrap(), "one &lt;&amp;&gt;");
        assert!(escape("a\u{1}b").is_err());
    }

    #[test]
    fn word_pdf_breaks_require_a_global_and_nonempty_lines() {
        use al_ir::{Expr, Place, Stmt};
        let ds = Dataset {
            save_kind: SaveKind::WordPdfRecordRef,
            ..Default::default()
        };
        let global = [Stmt::Exit(Some(Expr::Load(Place::Global(0))))];
        let local = [Stmt::Exit(Some(Expr::Load(Place::Local(0))))];
        let escape = |s: &str, body: &[Stmt]| {
            Dataset::escape_column_text(Some(&ds), s, &Value::Text(s.into()), None, Some(body))
        };
        assert_eq!(escape("a\r\nb<&", &global).unwrap(), "a\r\nb&lt;&amp;");
        for s in ["a\rb", "a\nb", "a\r\n", "\r\nb", "a\r\n\r\nb", "a\r\nb\nc"] {
            assert!(escape(s, &global).is_err(), "{s:?}");
        }
        assert!(escape("a\r\nb", &local).is_err());
    }

    #[test]
    fn save_as_column_line_breaks_are_written_as_crlf() {
        let ds = Dataset {
            save_kind: SaveKind::PlainXml,
            ..Default::default()
        };
        let field = |ty, stored| al_data::FieldDef {
            id: 1,
            name: "Payload".into(),
            ty,
            stored,
            code_storage: Default::default(),
        };
        let (text, flow, code) = (
            field(al_builtins::value::RtType::Text(Some(100)), true),
            field(al_builtins::value::RtType::Text(Some(100)), false),
            field(al_builtins::value::RtType::Code(Some(100)), true),
        );
        let value = Value::Text("".into());
        assert_eq!(
            Dataset::escape_column_text(Some(&ds), "a\rb\r\nc\nd<&", &value, Some(&text), None).unwrap(),
            "a\r\nb\r\nc\r\nd&lt;&amp;"
        );
        // A Text value writes the measured cells of corpus PR 3166 (W3ReportDataset.al `Column_ControlCharacters`,
        // `Column_LineBreaks`), whatever it is read from. A Code value writes TAB, U+0001 and line breaks only.
        for other in [None, Some(&text), Some(&flow)] {
            let written = |s| Dataset::escape_column_text(Some(&ds), s, &value, other, None).unwrap();
            assert_eq!(written("a\u{1}b"), "a&#x1;b");
            assert_eq!(written("a\rb"), "a\r\nb");
        }
        let code_value = Value::Code("".into());
        let code_written = |s| Dataset::escape_column_text(Some(&ds), s, &code_value, Some(&code), None);
        assert_eq!(code_written("a\tb").unwrap(), "a\tb");
        assert_eq!(code_written("a\u{1}b").unwrap(), "a&#x1;b");
        assert_eq!(code_written("a\rb").unwrap(), "a\r\nb");
        assert!(code_written("a\u{8}b").is_err());
        assert!(Dataset::escape_column_text(None, "a\rb", &value, Some(&text), None).is_err());
    }
}
