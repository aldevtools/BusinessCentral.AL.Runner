//! `Format(Value, Length, FormatString)`: format strings with `<...>` codes.
//!
//! The format-string language is large. Only the codes a corpus test uses are understood, with the
//! widths they are used with: `<Standard Format,N>` (corpus:"Test Format Boolean Contracts"/Format_True_StandardFormat2_Returns1, corpus:"Test Format Boolean Contracts"/Format_False_StandardFormat2_Returns0),
//! `<Integer>`, `<Integer,N>`, `<Integer Thousand>`, `<Decimals,N>`, `<Sign>`, `<Sign,N>`,
//! `<Filler Character,C>` and `<Precision,A:B>` on numbers, and `<Year>`, `<Year4>`, `<Month>`,
//! `<Month,2>`, `<Month Text>`, `<Day>`, `<Day,2>`, `<Weekday Text>`, `<Closing>`, `<Hours24,2>`,
//! `<Hours12,2>`, `<Minutes,2>`, `<Seconds,2>` and `<AM/PM>` on dates and times
//! (corpus:"Probe Date Round Format"/Format_PictureCodes; corpus:page:"ALT Temporal Globals").
//! Any other code, or one of these on another type or in another width, is refused.
//!
//! Entry points: `format_with_string`.

mod comma_point;
mod second_dec;
mod separators;
mod std_comma;
mod text_codes;
use crate::describe::Describe;
use crate::format::{FormatCtx, civil_from_day, format_value};
use crate::value::Value;
use rust_decimal::{Decimal, RoundingStrategy};

const MONTHS: [&str; 12] = [
    "January",
    "February",
    "March",
    "April",
    "May",
    "June",
    "July",
    "August",
    "September",
    "October",
    "November",
    "December",
];
const MONTHS_DE: [&str; 12] = [
    "Januar",
    "Februar",
    "März",
    "April",
    "Mai",
    "Juni",
    "Juli",
    "August",
    "September",
    "Oktober",
    "November",
    "Dezember",
];
const WEEKDAYS: [&str; 7] = [
    "Monday",
    "Tuesday",
    "Wednesday",
    "Thursday",
    "Friday",
    "Saturday",
    "Sunday",
];

/// Marks an error string of [`format_with_string`] as the platform's "invalid field or attribute" error (the caller
/// raises it; corpus:"PA Text Date Format"/Format_FormatStrings_Number, Format_OptionFieldAndOptionVariable).
pub const INVALID_FORMAT_MARK: &str = "\u{1}invalid-format:";

/// What the codes that come after a number's digits need to know from the whole string.
struct Numeric {
    value: Decimal,
    /// The character `<Integer,N>` pads with (`<Filler Character,C>` anywhere in the string).
    filler: char,
    /// The decimals `<Decimals>` shows at least: the minimum places of a Decimal field (`format_with_field_places`), else 0.
    min_decimals: u32,
    /// `<Precision,A:B>`: at least A and at most B decimals.
    precision: Option<(u32, u32)>,
    /// The precision was written as `<Precision,N>`: at most N decimals, how many at least is not pinned.
    precision_single: bool,
    /// The precision code comes after a `<Standard Format,N>` code.
    precision_after_std: bool,
    /// A negative number `<Precision,0:3>` rounded to zero: `<Sign>` still shows `-` (corpus:"LT Y7 Format Prec 0:3 Comma"/Y7_Prec03_Sign_Integer_Decimals_Comma `-0.0004` is
    /// `-0`). Pinned for 0:3 and 2:5 (corpus:"LT FCF Format Comma String"/Vq_Precision25_SignPositions_Integer, `-0.000001` is `-0.00`).
    negative_zero: bool,
}

const CODE_NAMES: [&str; 22] = [
    "Standard Format",
    "Integer Thousand",
    "Integer",
    "Decimals",
    "Sign",
    "Filler Character",
    "Precision",
    "Year4",
    "Year",
    "Month Text",
    "Month",
    "Day",
    "Weekday Text",
    "Closing",
    "Hours24",
    "Hours12",
    "Minutes",
    "Seconds",
    "Thousands",
    "Second dec",
    "AM/PM",
    "Quarter",
];

/// `name` is a leading part of `Filler Character` shorter than it, in any case (corpus:"LT Y70 Probes"/FormatCode_FillerChar, corpus:"LT Y70 Probes"/FormatCode_FillerCharPrefixes).
fn is_short_filler(name: &str) -> bool {
    const FULL: &str = "Filler Character";
    !name.is_empty() && name.len() < FULL.len() && FULL[..name.len()].eq_ignore_ascii_case(name)
}

/// The codes of `template` spelled as this module knows them: a code name in any case, and blanks after the comma and before the
/// closing bracket of its argument (`<precision, 2:2><standard format,0>`, `<Precision,2:2 >`). A blank around the name itself makes
/// the code invalid (`< Sign >`, `<Sign ><Integer >`, `<Sign , 1>`), which is left for the code to reject
/// (corpus:"LT P144 Format Codes"/P144_Int_SignInteger, P144_Int_Precision, P144_Dec_*).
/// A leading part of `Filler Character` stands for it (`is_short_filler`); `None` when the template needs no change.
fn canonical_template(template: &str, decimal: bool) -> Option<String> {
    let mut out = String::with_capacity(template.len());
    let mut rest = template;
    let mut changed = false;
    while let Some(open) = rest.find('<') {
        out.push_str(&rest[..open]);
        let after = &rest[open + 1..];
        let Some(close) = after.find('>') else {
            out.push_str(&rest[open..]);
            return changed.then_some(out);
        };
        let code = &after[..close];
        let (name, arg) = match code.split_once(',') {
            Some((n, a)) => (n, Some(a)),
            None => (code, None),
        };
        // `<Decimal,3>` is read as `<Decimals,3>` (corpus:"LT Fmt Currency Prefix"/P157_NotAtStart `beforeSign`,
        // `integerDecimal`: `1234.5` shows `1,234.50` and `1234.50`). The bare `<Decimal>` is `<Decimals>` on a Decimal
        // (corpus:"LT R6901 Dec Field Format", `R6901_Decimal_*`: the plain field and the variable); on other
        // types it is not pinned and stays invalid.
        // `<Int,4>` is `<Integer,4>` (corpus:"LT Y70 Probes"/FormatCode_FillerCharPrefixes `int_int` is `0005`).
        let bare_decimal = decimal && name.eq_ignore_ascii_case("Decimal") && arg.is_none();
        let name = if name.eq_ignore_ascii_case("Decimal") && (arg.is_some() || bare_decimal) {
            "Decimals"
        } else if name.eq_ignore_ascii_case("Int") && arg.is_some() {
            "Integer"
        } else {
            name
        };
        // Any leading part of `Filler Character` names it (`Filler Char`, `Filler`, `Fil`, `F`, in any case); a longer name
        // (`Filler Charx`, `Filler Characters`) and a blank after the comma of a short spelling (`<Filler Char, 0>`) are invalid
        // (corpus:"LT Y70 Probes"/FormatCode_FillerChar, corpus:"LT Y70 Probes"/FormatCode_FillerCharPrefixes FormatCode_FillerChar, FormatCode_FillerCharPrefixes).
        let short_filler = is_short_filler(name) && !arg.is_some_and(|a| a.starts_with(' '));
        let known = CODE_NAMES
            .iter()
            .find(|c| c.eq_ignore_ascii_case(name) || (**c == "Filler Character" && short_filler));
        let canon = match known {
            Some(c) => {
                let arg = arg.map(|a| {
                    // A blank is a filler character of its own: `<Filler Character, >` pads with blanks (types/decimal-integer/
                    // corpus:"LT ScT Fmt Integer"/Integer_Strings).
                    if *c == "Filler Character" && a == " " {
                        a
                    } else if *c == "Filler Character" {
                        a.trim_start()
                    } else {
                        a.trim()
                    }
                });
                match arg {
                    Some(a) => format!("{c},{a}"),
                    None => (*c).to_string(),
                }
            }
            None => code.to_string(),
        };
        changed |= canon != code;
        out.push('<');
        out.push_str(&canon);
        out.push('>');
        rest = &after[close + 1..];
    }
    out.push_str(rest);
    changed.then_some(out)
}

/// `Err` names the part of the format string that is not understood.
pub fn format_with_string(v: &Value, length: i32, template: &str, ctx: &dyn FormatCtx) -> Result<String, String> {
    format_with_field_places(v, length, template, (0, false), ctx)
}

/// `format_with_string` of a Decimal field's value already rounded to the field's most places, where `<Decimals>` shows at
/// least the field's fewest places (DecimalPlaces 2:2 writes `.00` for 5, 0:5 nothing; types/lt-at-partner-gaps/
/// corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_1, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_2, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_3, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_4, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_DeDe, RO_FieldFormatStrings_DecimalPlacesFields_*). A `<Decimals,N>` keeps its own width.
/// `negative_zero`: the field's value was negative and rounded to zero, which `<Sign>` still shows as `-`
/// (corpus:"LT R6901 Dec Field Format", `R6901_SignIntegerDecimal_C` v8).
pub fn format_with_field_places(
    v: &Value,
    length: i32,
    template: &str,
    places: (u32, bool),
    ctx: &dyn FormatCtx,
) -> Result<String, String> {
    // A format string is a cell of its own: under a session culture only the cells a probe measured are served
    // (ADR-012 amendment 2026-12-08). de-DE measured an undefined Date with `<day,2><month,2><year4>` and lengths 0
    // and 8, and a Decimal with the expanded `<Precision,1:1><Sign><Integer,5><Filler Character,0><Decimals>`; every
    // other format string refuses.
    if let Some(culture) = ctx.session_culture() {
        // The culture owner decides which cultures a probe measured (ADR-012 amendment 2026-12-08): the de-DE cells are
        // served under de-DE only, and every other non-en-US culture refuses, naming the builtin and the culture.
        if !crate::culture::measured(crate::culture::CultureBuiltin::FormatString, culture) {
            return Err(crate::culture::reason(crate::culture::CultureBuiltin::FormatString, culture).to_string());
        }
        /// The measured date-code families (2026-12-09): explicit `<Day,n>`, `<Month,n>`, `<Year>`, `<Year4>` and `<Closing>`
        /// codes with separators only. They are culture-free; any other code or text returns false.
        fn de_date_codes_only(template: &str) -> bool {
            let mut rest = template;
            let mut codes = 0;
            let plain = |t: &str| t.chars().all(|c| matches!(c, ' ' | '.' | '-' | '/'));
            while let Some(i) = rest.find('<') {
                if !plain(&rest[..i]) {
                    return false;
                }
                let Some(j) = rest[i..].find('>') else { return false };
                let code = &rest[i + 1..i + j];
                let ok = code == "Year"
                    || code == "Year4"
                    || code == "Closing"
                    || code
                        .strip_prefix("Day,")
                        .or_else(|| code.strip_prefix("Month,"))
                        .is_some_and(|n| !n.is_empty() && n.bytes().all(|b| b.is_ascii_digit()));
                if !ok {
                    return false;
                }
                codes += 1;
                rest = &rest[i + j + 1..];
            }
            codes > 0 && plain(rest)
        }

        /// The measured de-DE Decimal format-string family: `[<Precision,a:b>]<Sign><Integer,n><Filler Character,0><Decimals>`
        /// (2026-12-09: `3.05167` gives `03,052`, `13.5671` gives `0013,5671`). Any other code or order returns `None`; a
        /// negative value is not measured.
        fn de_decimal_codes_cell(v: &Value, template: &str, length: i32, ctx: &dyn FormatCtx) -> Option<String> {
            let Value::Decimal(d) = v else { return None };
            if d.is_sign_negative() && !d.is_zero() {
                return None;
            }
            // `<@n,m@>` expands to the precision family (customer file: `<@4,0@>` -> `0014`, `<@5,1@>` -> `00013,6`).
            let raw_template = template;
            let expanded;
            let template = if let Some(inner) = template.strip_prefix("<@") {
                let inner = inner.strip_suffix("@>")?;
                let (n, m) = inner.split_once(',')?;
                let n: u32 = n.parse().ok()?;
                let m: u32 = m.parse().ok()?;
                expanded = format!("<Precision,{m}:{m}><Sign><Integer,{n}><Filler Character,0><Decimals>");
                expanded.as_str()
            } else {
                template
            };
            let rest = template;
            let (prec, rest) = match rest.strip_prefix("<Precision,") {
                Some(r) => {
                    let (p, rest) = r.split_once('>')?;
                    let (a, b) = p.split_once(':')?;
                    let a: u32 = a.parse().ok()?;
                    let b: u32 = b.parse().ok()?;
                    if a != b {
                        return None;
                    }
                    (Some(b), rest)
                }
                None => (None, rest),
            };
            // TestFormatPrecision (measured 2026-12-09): `<Precision,0:0><Standard Format,0>` writes the value
            // rounded to zero places in the standard-0 text (`1.9` gives `2`); any other pairing refuses.
            if rest == "<Standard Format,0>" {
                if prec != Some(0) || length != 0 {
                    return None;
                }
                let rounded = d.round_dp_with_strategy(0, RoundingStrategy::MidpointAwayFromZero);
                return format_value(&Value::Decimal(rounded), 0, 0, ctx).ok();
            }
            let rest = rest.strip_prefix("<Sign>").unwrap_or(rest);
            let (pad, bare, rest) = match rest.strip_prefix("<Integer,") {
                Some(r) => {
                    let (n, rest) = r.split_once('>')?;
                    let n: usize = n.parse().ok()?;
                    (Some(n), false, rest.strip_prefix("<Filler Character,0>")?)
                }
                None => match rest.strip_prefix("<Integer>") {
                    Some(r) => (None, true, r),
                    None => (None, false, rest),
                },
            };
            let decimals = rest == "<Decimals>";
            if (!decimals && !rest.is_empty()) || (bare && !decimals) {
                return None;
            }
            let (int, frac) = match (prec, decimals) {
                (Some(b), true) => {
                    let rounded = d.round_dp_with_strategy(b, RoundingStrategy::MidpointAwayFromZero);
                    let text = rounded.to_string();
                    let (int, frac) = text.split_once('.').unwrap_or((text.as_str(), ""));
                    (int.to_string(), format!("{frac:0>width$}", width = b as usize))
                }
                (Some(_), false) => (
                    d.round_dp_with_strategy(0, RoundingStrategy::MidpointAwayFromZero)
                        .trunc()
                        .to_string(),
                    String::new(),
                ),
                (None, true) => {
                    let text = d.to_string();
                    let (int, frac) = text.split_once('.').unwrap_or((text.as_str(), ""));
                    (int.to_string(), frac.to_string())
                }
                (None, false) => (d.trunc().to_string(), String::new()),
            };
            let int = match (pad, bare) {
                (Some(n), _) => format!("{int:0>width$}", width = n),
                (None, true) => int,
                (None, false) => String::new(),
            };
            let comma = if decimals && !frac.is_empty() { "," } else { "" };
            let text = format!("{int}{comma}{frac}");
            // The measured outer lengths are 0 for every cell and 7 for the shorthand `<@5,1@>` of `13.5671`,
            // which writes `00013,6` (measured 2026-12-09). Another template, value or length is not measured and
            // refuses.
            if length != 0 && !(raw_template == "<@5,1@>" && length == 7 && *d == Decimal::new(135671, 4)) {
                return None;
            }
            Some(text)
        }

        // An empty format string expands to `<Standard Format,0>` (customer file ExpandFormat).
        let template = if template.is_empty() {
            "<Standard Format,0>"
        } else {
            template
        };
        // `<Standard Format,0>` selects the measured standard-format-0 cell of every type whose standard 0 is
        // measured (Boolean, Decimal, Date, Time, DateTime); every other type and standard refuses.
        if let Some(text) = de_decimal_codes_cell(v, template, length, ctx) {
            crate::assumptions::assume(crate::assumptions::Assumption::SessionCultureDeFormatString);
            return Ok(text);
        }
        if template == "<Standard Format,0>" {
            crate::assumptions::assume(crate::assumptions::Assumption::SessionCultureDeFormatStandardZero);
            return crate::format::format_value(v, length, 0, ctx).map_err(|f| match f {
                crate::format::FormatFail::Unsupported(s) => s,
                crate::format::FormatFail::Error { message, .. } => message,
            });
        }
        let undefined_date =
            matches!(v, Value::Date(0, _)) && template == "<day,2><month,2><year4>" && matches!(length, 0 | 8);
        let decimal = matches!(v, Value::Decimal(_))
            && template == "<Precision,1:1><Sign><Integer,5><Filler Character,0><Decimals>"
            && length == 0;
        // The measured date-code families are served at length 0 only: no probe measured a padded or cut date-code
        // text.
        let date_codes = matches!(v, Value::Date(..)) && de_date_codes_only(template) && length == 0;
        // The measured clock template on a Time (2026-12-09, probe app 51100, test P33) falls through to the ordinary
        // code path; every other Time template and length refuses with it.
        let time_codes = matches!(v, Value::Time(_))
            && template == "<Hours24,2><Filler Character,0>:<Minutes,2>:<Seconds,2>"
            && length == 0;
        if !undefined_date && !decimal && !date_codes && !time_codes {
            return Err(crate::culture::reason(crate::culture::CultureBuiltin::FormatString, culture).to_string());
        }
        crate::assumptions::assume(crate::assumptions::Assumption::SessionCultureDeFormatString);
        if undefined_date {
            // The measured cell: the empty text with length 0, 8 spaces with length 8.
            return Ok(" ".repeat(length.max(0) as usize));
        }
        if decimal {
            // The measured cell `00013,6`: the Decimal rounded to one place, its integer part zero-padded to five,
            // the comma and the decimals. A negative value is not measured.
            let Value::Decimal(d) = v else { unreachable!() };
            if d.is_sign_negative() && !d.is_zero() {
                return Err(crate::culture::reason(crate::culture::CultureBuiltin::FormatString, culture).to_string());
            }
            let rounded = d.round_dp(1);
            let text = rounded.to_string();
            let (int, frac) = text.split_once('.').unwrap_or((text.as_str(), ""));
            return Ok(format!("{int:0>5},{frac}"));
        }
    }
    let out = format_with_places(v, length, template, places, ctx)?;
    // An Option or an Enum formatted with a `<Number>` code got its text from `option_number`: flagged only when the whole
    // string is served, so a refused string (another code, a length that is not pinned) carries no assumption.
    if matches!(v, Value::Option(..) | Value::Enum(..)) && template.contains("<Number") {
        crate::assumptions::assume(crate::assumptions::Assumption::OptionEnumNumberFormat);
    }
    Ok(out)
}

/// [`format_with_field_places`] without the assumption of `option_number`.
fn format_with_places(
    v: &Value,
    length: i32,
    template: &str,
    places: (u32, bool),
    ctx: &dyn FormatCtx,
) -> Result<String, String> {
    // A DateFormula runs only with the length its pins cover (owner: `format::date_formula_length`).
    if matches!(v, Value::DateFormula(_)) {
        crate::format::date_formula_length(length).map_err(fail)?;
    }
    // `<Text>` alone on a TextBuilder is its text, padded on the right to the length like a plain Format (corpus:"LT TxC TB Text Interop"/Format_TextBuilder_LengthAndFormatString
    // `text_string`, `length8_text_string`). Other codes on it are not pinned.
    if template == "<Text>" && matches!(v, Value::Library(crate::library_kind::LibraryKind::TextBuilder, _)) {
        return format_value(v, length, 0, ctx).map_err(fail);
    }
    if let Some(out) = option_number_in_length(v, length, template) {
        return Ok(out);
    }
    let out = format_codes(v, length, template, places, ctx)?;
    if length != 0 {
        // Whether the text may take the length (owner: `format::length`): a lone `<Standard Format,N>` by `Format(v, length, N)`,
        // any other string by the text it gives without a length.
        if let Some(gate) = crate::format::length::lone_standard_format(v, length, template, &out, ctx) {
            gate?;
        } else {
            let bare = format_codes(v, 0, template, places, ctx)?;
            crate::format::length::with_format_string(v, length, template, bare.chars().count(), ctx)?;
        }
    }
    Ok(out)
}

/// `format_with_field_places` of a value that is no DateFormula and no TextBuilder under `<Text>`.
fn format_codes(
    v: &Value,
    length: i32,
    template: &str,
    places: (u32, bool),
    ctx: &dyn FormatCtx,
) -> Result<String, String> {
    // The `<Comma,x>` cells of corpus PR 1842 that the strings below refuse (owner: `comma_point`).
    if let Some(r) = comma_point::serve(v, length, template, places, ctx) {
        return r;
    }
    format_pieces(v, length, template, places, &[], ctx)
}

/// [`format_codes`] without the `comma_point` cells. `precision_pairs`: the `<Precision,A:B>` pairs its one caller
/// (`comma_point`) takes on top of the pinned ones below; empty for every other caller.
fn format_pieces(
    v: &Value,
    length: i32,
    template: &str,
    (min_decimals, negative_zero): (u32, bool),
    precision_pairs: &[(u32, u32)],
    ctx: &dyn FormatCtx,
) -> Result<String, String> {
    // A Guid takes no format string without codes: the platform asks for the standard format number -1
    // (corpus:"LT ScT Guid"/Guid_FormatStrings `af79`).
    if matches!(v, Value::Guid(_)) && !template.contains('<') {
        return Err(format!(
            "{RAISE_MARK}InvalidStandardFormat{RAISE_MARK}Standard format number -1 does not exist for the type 'GUID'."
        ));
    }
    if template.contains("<1000Character,") && !template.contains("<Comma") {
        if let Some(r) = separators_template(v, length, template) {
            return r;
        }
    }
    if template.contains("<Comma") {
        if let Some(r) = std_comma::standard_comma(v, length, template, ctx) {
            return r;
        }
        return comma_template(v, length, template, ctx);
    }
    let canon = canonical_template(template, matches!(v, Value::Decimal(_)));
    let template = canon.as_deref().unwrap_or(template);
    let mut pieces: Vec<(bool, &str)> = Vec::new();
    let mut rest = template;
    while let Some(open) = rest.find('<') {
        pieces.push((false, &rest[..open]));
        let after = &rest[open + 1..];
        let Some(close) = after.find('>') else {
            // `<Precision,2:2` on a Decimal is the invalid-format error (format-evaluate/
            // corpus:"LT P86 Format Decimal"/Str_Mid_5 `s46`); on other types it is not pinned.
            if matches!(v, Value::Decimal(_) | Value::Integer(_) | Value::BigInteger(_)) {
                return Err(format!("{INVALID_FORMAT_MARK}{template}"));
            }
            return Err(format!("format string `{template}`: `<` without `>`"));
        };
        pieces.push((true, &after[..close]));
        rest = &after[close + 1..];
    }
    pieces.push((false, rest));
    // A Duration takes no date, time or number code: `<Integer Thousand>` and `<Hours24,2>:<Minutes,2>` are the invalid-format
    // error (corpus:"LT DurSum Typed"/Sum_FormatWithFormatString `af74`; corpus:"LT DtT Format"/Duration_Format `af279`).
    // Other codes on a Duration are not pinned.
    if matches!(v, Value::Duration(_))
        && pieces.iter().any(|(c, _)| *c)
        && pieces
            .iter()
            .all(|(c, t)| !c || matches!(*t, "Integer Thousand" | "Hours24,2" | "Minutes,2"))
    {
        return Err(format!("{INVALID_FORMAT_MARK}{template}"));
    }
    // A code the type does not take (corpus:"LT FM Date Time", corpus PR 1250; `code_invalid_on`).
    if pieces.iter().any(|(c, t)| *c && code_invalid_on(v, t)) {
        return Err(format!("{INVALID_FORMAT_MARK}{template}"));
    }
    // `<Integer,6><Filler Character,0>` on a Byte is the invalid-format error (corpus:"LT ScT Fmt Integer"/Byte_Format).
    if matches!(v, Value::Byte(_))
        && pieces.iter().any(|(c, _)| *c)
        && pieces
            .iter()
            .all(|(c, t)| !c || t.starts_with("Integer,") || *t == "Filler Character,0")
    {
        return Err(format!("{INVALID_FORMAT_MARK}{template}"));
    }
    // `<Text>` on a FieldClass value is the invalid-format error (format-evaluate/SoEvaluateSystemOptions.al:3793
    // FormatOfVariable_Default `default text error`). Other codes on it, and `<Text>` on other options, are not pinned.
    if matches!(v, Value::Option(_, m) if crate::sysenum::is_field_class(m)) && template == "<Text>" {
        return Err(format!("{INVALID_FORMAT_MARK}{template}"));
    }
    // A filler after the `<Text,N>` on a Text stays with `text_template` (corpus:"LT AX Filler Builder AutoFmt"/FillerChar_Text, corpus:"LT AX Filler Builder AutoFmt"/FillerChar_DirectFormatCalls).
    let filler_after_text = pieces
        .iter()
        .filter(|(c, _)| *c)
        .map(|(_, t)| *t)
        .skip_while(|t| !t.starts_with("Text"))
        .any(|t| t.starts_with("Filler Character,"));
    if !filler_after_text {
        if let Some(r) = text_codes::format(v, template, &pieces, ctx) {
            return r.map(|out| crate::format::pad(out, length));
        }
    }
    if let Value::Text(t) = v {
        if let Some(out) = text_template(t.as_str(), &pieces)? {
            return Ok(crate::format::pad(out, length));
        }
    }
    // The undefined Date and DateTime format as the empty text, literal text and separators too, for every code that is valid on
    // the type: the same string on a defined value tells which codes are valid (corpus:"LT P144 Date Text Width"
    // Format_UndefinedDate_IssueStrings, _SingleCodes, _TextAndStandardCodes, _FormatStrings_De, corpus PR 1247, al-runner issue
    // 7378; corpus:"LT FM Date Time"/Format_Date_0D_1, corpus:"LT FM Date Time"/Format_Date_0D_2, corpus:"LT FM Date Time"/Format_Date_20260309D_1, corpus:"LT FM Date Time"/Format_DateTime_0DT_1, corpus:"LT FM Date Time"/Format_DateTime_0DT_2, corpus:"LT FM Date Time"/Format_DateTime_0DT_3, corpus PR 1250: `<Day Text>`, `<Hours24>`,
    // `<Integer>` and `<Text>` on 0D, `<Closing>` and `<Text>` on 0DT are the invalid-format error; every standard format code
    // on 0DT is the empty text). Earlier pins: corpus:"LT DtT Format" QR_DateTime_Format_StampStrings_Undefined,
    // QR_Date_Format_StampStrings.
    // `<Hours24,2>:<Minutes,2>` on 0D is the invalid-format error, with and without a length (format-evaluate/format-length/
    // corpus:"FLN Fmt Strings"/UndefinedDateTime_Hours24Minutes_Length). The same string on a defined Date is not pinned.
    if matches!(v, Value::Date(0, false)) && template == crate::format::length::TIME_HOURS_MINUTES {
        return Err(format!("{INVALID_FORMAT_MARK}{template}"));
    }
    let defined = match v {
        Value::Date(0, false) => Some(Value::Date(crate::format::day_from_civil(2024, 3, 5), false)),
        Value::DateTime(0) => {
            let day = i64::from(crate::format::day_from_civil(2026, 3, 9));
            Some(Value::DateTime(
                (day - 1) * 86_400_000 + ((13 * 60 + 45) * 60 + 12) * 1000 + 123 + 1,
            ))
        }
        _ => None,
    };
    if let Some(defined) = defined {
        let pass = format_with_field_places(&defined, 0, template, (min_decimals, negative_zero), ctx);
        return match pass {
            Ok(_) => Ok(crate::format::pad(String::new(), length)),
            Err(e) if matches!(v, Value::DateTime(0)) && e.contains("InvalidStandardFormat") => {
                Ok(crate::format::pad(String::new(), length))
            }
            Err(e) if e.starts_with(INVALID_FORMAT_MARK) || e.starts_with(RAISE_MARK) => Err(e),
            // The defined value's text is not pinned here (a German weekday name), the code is valid on the type all the same
            // (corpus:"LT FM Date Time"/Format_Date_0D_de_1, corpus:"LT FM Date Time"/Format_Date_0D_de_2 `<Weekday Text>` on 0D under 1031; corpus:"LT FM Date Time"/Format_DateTime_0DT_1 `<Weekday>` on 0DT).
            Err(_) if pieces.iter().all(|(c, t)| !c || valid_on_undefined(v, t)) => {
                Ok(crate::format::pad(String::new(), length))
            }
            Err(e) => Err(format!(
                "{e} (on the undefined {})",
                if matches!(v, Value::Date(..)) {
                    "Date"
                } else {
                    "DateTime"
                }
            )),
        };
    }
    let numeric = numeric_of(v, &pieces, min_decimals, negative_zero, precision_pairs).map_err(|e| {
        if e == INVALID_FORMAT_MARK {
            format!("{INVALID_FORMAT_MARK}{template}")
        } else {
            e
        }
    })?;
    let mut out = String::new();
    let temporal = matches!(v, Value::Date(..) | Value::Time(_) | Value::DateTime(_));
    // `<Filler Character,0>` right after a code: on a Time it pads `<Hours24,2>` and `<Hours12,2>` with zeros instead of
    // blanks (corpus:"LT DtT Format"/QR_Time_Format_StampStrings `t1`, `t4`, `t5`, `z1`, `z4`, `z5`); after the other
    // codes of a date or time it changes nothing (QR_DateTime_Format_StampStrings_Morning `m1`, `m2`, `m11`). Before a code it
    // does not apply (corpus:"LT AJ Scalars"/Format_FillerCharacter_OnTime_3 `    900007`).
    let filler_after = |i: usize| {
        temporal
            && pieces.get(i + 1).is_some_and(|(c, t)| !c && t.is_empty())
            && pieces.get(i + 2).is_some_and(|(c, t)| *c && *t == "Filler Character,0")
    };
    for (i, &(is_code, text)) in pieces.iter().enumerate() {
        // At the start of the string the filler characters `#` and `*` change nothing on a date or time: `<Filler Character,#><Day,4>`
        // is `0005` on a Date, `<Filler Character,*><Hours12,4>` `   9` on a Time (corpus:"LT AJ Scalars"/Format_FillerCharacter_OnDateTime,
        // 292, 323). Other characters are not pinned.
        if is_code
            && temporal
            && matches!(text, "Filler Character,#" | "Filler Character,*")
            && i == 1
            && pieces[0].1.is_empty()
        {
            continue;
        }
        if is_code && temporal && text == "Filler Character,0" {
            let at_start = i == 1 && pieces[0].1.is_empty();
            let after_code = i >= 2 && pieces[i - 1].1.is_empty() && pieces[i - 2].0;
            if at_start || after_code {
                continue;
            }
            return Err(format!(
                "format string `{template}`: `<Filler Character,0>` after text on {} (not pinned)",
                v.describe()
            ));
        }
        if is_code && filler_after(i) {
            let part = code(v, text, numeric.as_ref(), ctx).map_err(|e| {
                if e == INVALID_FORMAT_MARK {
                    format!("{INVALID_FORMAT_MARK}{template}")
                } else {
                    format!("format string `{template}`: {e}")
                }
            })?;
            match (v, text) {
                (Value::Time(_), "Hours24,2" | "Hours12,2") => out.push_str(&part.replace(' ', "0")),
                // `<Day,4>` and `<Month,4>` of a Date or DateTime pad with zeros already (corpus:"LT AJ Scalars"/Format_FillerCharacter_OnDateTime, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnDate_1, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnDate_2).
                // `<Year4,N>` and `<Year,N>` too (corpus:"DT Format Date Code Width" Date_Format_IssueStrings, corpus branch
                // al-runtime-rs-staging-r6963: `<Filler Character,0><Year4,6>` is 002016, `<Filler Character,0><Year,4>` 0016).
                (Value::Date(..) | Value::DateTime(_), t)
                    if ["Day,", "Month,", "Year4,", "Year,"].iter().any(|p| t.starts_with(p)) =>
                {
                    out.push_str(&part)
                }
                // The other codes of a date or time pinned before a filler pad with zeros already.
                (_, "Hours24,2" | "Minutes,2" | "Seconds,2" | "Day,2" | "Month,2" | "Year4" | "Year,2") => {
                    out.push_str(&part)
                }
                (Value::Time(_) | Value::DateTime(_), t) if second_dec::without_width(t) => out.push_str(&part),
                _ => {
                    return Err(format!(
                        "format string `{template}`: `<Filler Character,0>` after `<{text}>` on {} (not pinned)",
                        v.describe()
                    ));
                }
            }
            continue;
        }
        if is_code {
            out.push_str(&code(v, text, numeric.as_ref(), ctx).map_err(|e| {
                if e == INVALID_FORMAT_MARK {
                    format!("{INVALID_FORMAT_MARK}{template}")
                } else if e.starts_with(RAISE_MARK) {
                    e
                } else {
                    format!("format string `{template}`: {e}")
                }
            })?);
        } else {
            out.push_str(text);
        }
    }
    // A result longer than the length is cut to it (corpus:"LT P86 Format Decimal"/Len_WithFormatString#'l4' `l4`; a Date: corpus:"LT DtT Format"/Format_Length_Truncation
    // `date len 5 custom`; a Time: corpus:"LT DtT Format"/TU_Time_Format_CodeNames). Which values take a length: `format::length`
    // (`cuts_to_length`, the gate's own type list). An Integer or BigInteger is cut the same, and an Integer in a negative length
    // is cut to its first |length| characters too (corpus PR 1505, FormatLengthIntegerString.al:34, :36, :39, :204; assumption
    // `format-length-integer-string`, marked by the gate); a Date, a Time and a DateTime in either sign: `cuts_to_length`. The cut
    // also reaches the lone `<Standard Format,0>` gate (`lone_standard_format`): an Integer or BigInteger longer than a positive
    // length now passes clean, pinned at corpus:"FLN Length Neighbors"/StandardFormatString_Length_3 (BigInteger) and corpus:"FLN Length Neighbors"/StandardFormatString_Length_4
    // (Integer).
    let cut = crate::format::length::cuts_to_length(v, length);
    if cut && out.chars().count() > length.unsigned_abs() as usize {
        return Ok(out.chars().take(length.unsigned_abs() as usize).collect());
    }
    Ok(crate::format::pad(out, length))
}

/// A template with `<1000Character,x>` or `<Comma,y>` on a number, read by [`separators::format`]; `None` when it is not of that family.
fn separators_template(v: &Value, length: i32, template: &str) -> Option<Result<String, String>> {
    // Only Length 0 is pinned for this family.
    if length != 0 {
        return None;
    }
    let (value, whole) = match v {
        Value::Decimal(d) => (*d, false),
        Value::Integer(i) => (Decimal::from(*i), true),
        Value::BigInteger(i) => (Decimal::from(*i), true),
        _ => return None,
    };
    Some(match separators::format(value, whole, template)? {
        Ok(out) => Ok(crate::format::pad(out, length)),
        Err(()) => Err(format!("{INVALID_FORMAT_MARK}{template}")),
    })
}

/// `out` with its decimal point written as `point`. The strings of the callers write no point before the decimal one (their
/// digits carry no grouping or group with commas, their text has no `.`), so the first point is the decimal one.
fn write_point(out: String, point: char) -> String {
    if point == '.' {
        out
    } else {
        out.replacen('.', &point.to_string(), 1)
    }
}

/// The format strings with a `<Comma,...>` element that the corpus pins (format-evaluate/
/// FormatCommaFormatString.al): any other string with a `<Comma` element, or a value of another type, is refused.
/// On a Decimal, `<Comma,.>` and `<Comma,,>` set the character that `<Decimals>` writes and write nothing themselves
/// (:37-55 Decimal, :59-84 negative, :88-113 zero); `<Comma>` without an argument is an invalid format. `,` is pinned
/// after `<Decimals>` only. On an Integer, a Text and a Date the element alone writes nothing and every
/// longer string is an invalid format (:117-200).
fn comma_template(v: &Value, length: i32, template: &str, ctx: &dyn FormatCtx) -> Result<String, String> {
    let invalid = || Err(format!("{INVALID_FORMAT_MARK}{template}"));
    let pinned_other = [
        "<Sign><Integer><Decimals><Comma,.>",
        "<Integer><Comma,.><Decimals>",
        "<Sign><Integer><Decimals><Comma,,>",
        "<Sign><Integer><Decimals><Comma>",
        "<Decimals><Comma,.>",
        // corpus:"LT FCM Tests" (an Integer value; the same strings on a Decimal read below).
        "<Integer><Comma,,><Decimals>",
        "<Integer Thousand><Comma,.><Decimals,3>",
    ];
    // The strings that read on a Decimal as the same string without the `<Comma,..>` element, the decimal point staying a point
    // (corpus:"LT FCM Tests"/Format_CommaBeforeDecimals_Decimal, corpus:"LT FCM Tests"/Format_CommaWithThousandAndWidth_Decimal).
    const COMMA_DROPPED: [(&str, &str); 7] = [
        ("<Integer><Comma,,><Decimals>", "<Integer><Decimals>"),
        ("<Integer Thousand><Comma,,><Decimals>", "<Integer Thousand><Decimals>"),
        (
            "<Integer Thousand><Comma,.><Decimals,3>",
            "<Integer Thousand><Decimals,3>",
        ),
        ("<Integer,10><Comma,.><Decimals,3>", "<Integer,10><Decimals,3>"),
        (
            "<Integer Thousand,12><Comma,.><Decimals,3>",
            "<Integer Thousand,12><Decimals,3>",
        ),
        (
            "<Sign><Integer Thousand><Comma,.><Decimals,2>",
            "<Sign><Integer Thousand><Decimals,2>",
        ),
        (
            "<Integer,8><Filler Character,0><Comma,.><Decimals,2>",
            "<Integer,8><Filler Character,0><Decimals,2>",
        ),
    ];
    match v {
        Value::Decimal(_) => {
            // The strings that end in one `<Comma,x>` element: one owner, one scanner (`comma_point::pinned_end`).
            if let Some((plain, point)) = comma_point::pinned_end(template, length) {
                let out = format_with_string(v, 0, &plain, ctx)?;
                return Ok(crate::format::pad(write_point(out, point), length));
            }
            let (plain, point) = match template {
                "<Integer><Comma,.><Decimals>" => ("<Integer><Decimals>", '.'),
                // Corpus master (corpus PR 886) corpus:"LT Y7 Format Prec 0:3 Comma"/Y7_Comma_First_Prec03: with `<Comma,.>` first,
                // which reads as the string without it.
                "<Comma,.><Precision,0:3><Sign><Integer><Decimals>" => {
                    ("<Precision,0:3><Sign><Integer><Decimals>", '.')
                }
                "<Comma,.>" => return Ok(crate::format::pad(String::new(), length)),
                "<Sign><Integer><Decimals><Comma>" => return invalid(),
                t if COMMA_DROPPED.iter().any(|(k, _)| *k == t) => {
                    let plain = COMMA_DROPPED
                        .iter()
                        .find(|(k, _)| *k == t)
                        .map(|(_, p)| *p)
                        .unwrap_or(t);
                    return Ok(crate::format::pad(format_with_string(v, 0, plain, ctx)?, length));
                }
                _ => {
                    if let Some(r) = separators_template(v, length, template) {
                        return r;
                    }
                    return Err(format!(
                        "format string `{template}`: the `<Comma` element is pinned for six strings only"
                    ));
                }
            };
            let out = format_with_string(v, 0, plain, ctx)?;
            Ok(crate::format::pad(write_point(out, point), length))
        }
        Value::Integer(_) if separators_template(v, length, template).is_some() => {
            separators_template(v, length, template).expect("checked")
        }
        Value::Integer(_) | Value::Text(_) | Value::Date(..) => {
            if template == "<Comma,.>" {
                Ok(crate::format::pad(String::new(), length))
            } else if pinned_other.contains(&template) {
                invalid()
            } else {
                Err(format!(
                    "format string `{template}`: the `<Comma` element is pinned for six strings only"
                ))
            }
        }
        // A BigInteger, a Duration and a DateTime (corpus:"LT FCM Tests"/Format_CommaOnOtherTypes, corpus:"LT FCM Tests"/Format_CommaWithoutDecimals_OtherTypes):
        // the element alone writes nothing; `<Integer Thousand>` before it reads on a BigInteger and is invalid on the others;
        // a `<Decimals>` after it is invalid on all three.
        Value::BigInteger(_) | Value::Duration(_) | Value::DateTime(_) => match template {
            "<Comma,.>" => Ok(crate::format::pad(String::new(), length)),
            "<Integer Thousand><Comma,.>" if matches!(v, Value::BigInteger(_)) => Ok(crate::format::pad(
                format_with_string(v, 0, "<Integer Thousand>", ctx)?,
                length,
            )),
            "<Integer Thousand><Comma,.>"
            | "<Integer Thousand><Comma,.><Decimals>"
            | "<Integer><Comma,,><Decimals>" => invalid(),
            _ if matches!(v, Value::DateTime(_)) => time_comma(v, length, template, ctx),
            _ if matches!(v, Value::BigInteger(_)) && separators_template(v, length, template).is_some() => {
                separators_template(v, length, template).expect("checked")
            }
            _ => Err(format!(
                "format string `{template}`: the `<Comma` element is pinned for six strings only"
            )),
        },
        Value::Time(_) => time_comma(v, length, template, ctx),
        _ => Err(format!(
            "format string `{template}`: the `<Comma` element is not pinned for {}",
            v.describe()
        )),
    }
}

/// `<Comma,x>` in a format string of a Time or a DateTime (corpus:"DT Format Second Dec Comma", corpus branch
/// al-runtime-rs-staging-r6963, Time_Format_SecondDecComma, _More, DateTime_Format_SecondDecComma): the element writes nothing.
/// Right after `<Second dec>` or `<Second dec.>` (without a width) it sets the character that code writes before the fraction
/// (`143059,123` for `<Comma,,>`); before it, after `<Seconds,2>`, or with `<Thousands>` it changes nothing. Pinned only with the
/// `<Second dec>` and its `<Comma,x>` at the end of the string; other places of that pair, and `<Comma>` without a character,
/// are refused.
fn time_comma(v: &Value, length: i32, template: &str, ctx: &dyn FormatCtx) -> Result<String, String> {
    let refuse = || {
        Err(format!(
            "format string `{template}`: this `<Comma` element is not pinned for {}",
            v.describe()
        ))
    };
    let mut stripped = String::new();
    let mut point: Option<(char, &str)> = None;
    let mut rest = template;
    while let Some(at) = rest.find("<Comma,") {
        let after = &rest[at + "<Comma,".len()..];
        let mut chars = after.chars();
        let (Some(c), Some('>')) = (chars.next(), chars.next()) else {
            return refuse();
        };
        let before = &rest[..at];
        stripped.push_str(before);
        rest = &after[c.len_utf8() + 1..];
        let dec = ["<Second dec>", "<Second dec.>"]
            .into_iter()
            .find(|d| before.ends_with(d));
        if let Some(d) = dec {
            if !rest.is_empty() || point.is_some() {
                return refuse();
            }
            point = Some((c, d));
        }
    }
    stripped.push_str(rest);
    if stripped.contains("<Comma") {
        return refuse();
    }
    let mut out = format_with_string(v, 0, &stripped, ctx)?;
    if let Some((c, d)) = point {
        let code = &d[1..d.len() - 1];
        if let Some(Ok(part)) = second_dec::part(v, code) {
            if let Some(head) = out.strip_suffix(part.as_str()) {
                out = format!("{head}{}", part.replacen('.', &c.to_string(), 1));
            }
        }
    }
    Ok(crate::format::pad(out, length))
}

fn numeric_of(
    v: &Value,
    pieces: &[(bool, &str)],
    min_decimals: u32,
    negative_zero: bool,
    precision_pairs: &[(u32, u32)],
) -> Result<Option<Numeric>, String> {
    let value = match v {
        Value::Integer(i) => Decimal::from(*i),
        Value::BigInteger(i) => Decimal::from(*i),
        Value::Decimal(d) => *d,
        _ => return Ok(None),
    };
    let mut n = Numeric {
        value,
        filler: ' ',
        min_decimals,
        precision: None,
        precision_single: false,
        precision_after_std: false,
        negative_zero,
    };
    let mut seen_integer = false;
    let mut seen_std = false;
    for (is_code, text) in pieces {
        if !is_code {
            continue;
        }
        seen_integer |= *text == "Integer" || text.starts_with("Integer,");
        seen_std |= text.starts_with("Standard Format,");
        // `Filler Character 0` (a blank instead of the comma) is no code (Format_FormatStrings_Number).
        if text.starts_with("Filler Character") && !text.starts_with("Filler Character,") {
            return Err(INVALID_FORMAT_MARK.to_string());
        }
        if let Some(c) = text.strip_prefix("Filler Character,") {
            let mut it = c.chars();
            let (Some(f), None) = (it.next(), it.next()) else {
                return Err(format!("code `<{text}>`"));
            };
            // A filler before the integer code pads with blanks (corpus:"LT P86 Format Decimal"/Str_Mid_3 `s24`, `<Filler Character,#><Integer,8>`);
            // after it, the character is used (`s23`, and the other corpus tests).
            if seen_integer {
                n.filler = f;
            }
        } else if let Some(p) = text.strip_prefix("Precision,") {
            n.precision_after_std = seen_std;
            // Letters are an invalid format; digits and colons are accepted and a form that is not `A:B` shows nothing
            // (corpus:"LT P86 Format Decimal"/Str_Mid_1 `<Precision,2>`, `<Precision,the file header of corpus:"LT P86 Format Decimal">`, Str_Mid_6 `<Precision,a:b>`).
            if !p.bytes().all(|b| b.is_ascii_digit() || b == b':') {
                return Err(INVALID_FORMAT_MARK.to_string());
            }
            n.precision = match p.split_once(':') {
                Some((a, b)) if !a.is_empty() && !b.is_empty() => {
                    let parsed = a
                        .parse::<u32>()
                        .ok()
                        .zip(b.parse::<u32>().ok())
                        .filter(|(a, b)| a <= b && (*b <= 18 || WIDE_PRECISIONS.contains(&(*a, *b))));
                    Some(parsed.ok_or_else(|| format!("code `<{text}>`"))?)
                }
                None => match p.parse::<u32>() {
                    Ok(digits) if digits <= 18 => {
                        n.precision_single = true;
                        Some((0, digits))
                    }
                    _ => None,
                },
                _ => None,
            };
        }
    }
    // `<Precision,A:B>` as the first code, without a standard format: the value is rounded half away from zero to B decimals and
    // `<Decimals>` shows at least A (corpus branches al-runtime-rs-staging-pub-tp and -tq, format-evaluate/
    // corpus:"LT FCF Format Comma String" TP_Format_PrecisionStrings, TQ_Format_PrecisionComma: `<Precision,2:2><Sign><Integer><Decimals>` of -1234.567 is `-1234.57`,
    // of 12 `12.00`; assumption format-precision-first-code). After another code it changes nothing (`signfirst`:
    // `<Sign><Precision,2:2><Integer><Decimals>` of -1234.567 is `-1234.567`).
    let first_code = pieces.iter().find(|(is_code, _)| *is_code).map(|(_, t)| *t);
    if let (Some((min, max)), false, false, Some(first)) = (n.precision, seen_std, n.precision_single, first_code)
        && first.starts_with("Precision,")
        && matches!(v, Value::Decimal(_))
        && pieces
            .iter()
            .any(|(is_code, t)| *is_code && (*t == "Integer" || *t == "Integer Thousand" || *t == "Decimals"))
    {
        // Above 18 decimals only `2:26` is pinned here (TP_Format_PrecisionStrings).
        if max > 18 && (min, max) != (2, 26) {
            return Err(format!(
                "code `<Precision,{min}:{max}>` first without a standard format (not pinned)"
            ));
        }
        let rounded = n
            .value
            .round_dp_with_strategy(max, RoundingStrategy::MidpointAwayFromZero);
        let decimals = pieces.iter().any(|(is_code, t)| *is_code && *t == "Decimals");
        // Marked only where the result shows it: the whole part or the sign changes, or `<Decimals>` shows other digits.
        let seen = rounded.trunc() != n.value.trunc()
            || rounded.is_sign_negative() != n.value.is_sign_negative()
            || (decimals && (rounded != n.value || min > n.value.fract().normalize().scale()));
        if seen {
            // Pinned for 0:0, 1:3 and 3:3 by TQ_Format_PrecisionComma, 2:2 by TP_Format_PrecisionStrings (corpus:"LT FCF Format Comma String"),
            // 0:3 by corpus master (corpus PR 886) corpus:"LT Y7 Format Prec 0:3 Comma" (`0.0005` is
            // `0.001`, `-0.0004` with `<Sign>` is `-0`).
            // 2:4 with `<Integer>` and `<Decimal>` and no `<Sign>`: corpus:"LT R6901 Dec Field Format"/R6901_PrecisionControl_A, corpus:"LT R6901 Dec Field Format"/R6901_PrecisionControl_B, corpus:"LT R6901 Dec Field Format"/R6901_PrecisionControl_C (R6901_PrecisionControl_A to _C:
            // 1.23456 is `1.2346`, 99999.99999 is `100000.00`, -3.5 is `3.50`, -0.00001 is `0.00`; every field and a Decimal variable alike).
            let precision_2_4 =
                (min, max) == (2, 4) && !pieces.iter().any(|(is_code, t)| *is_code && t.starts_with("Sign"));
            // 2:5 (with and without `<Sign>`) and, without `<Sign>`, 0:5, 1:5 and 4:6: corpus:"LT FCF Format Comma String"/VqShow, corpus:"LT FCF Format Comma String"/VqFmtOf, corpus:"LT FCF Format Comma String"/VqObserve, corpus:"LT FCF Format Comma String"/Vq_Precision25_IntegerDecimals, corpus:"LT FCF Format Comma String"/Vq_Precision05_IntegerDecimals, corpus:"LT FCF Format Comma String"/Vq_Precision15_IntegerDecimals, corpus:"LT FCF Format Comma String"/Vq_Precision46_IntegerDecimals, corpus:"LT FCF Format Comma String"/Vq_Precision25_SignPositions_Integer, corpus:"LT FCF Format Comma String"/Vq_Precision25_SignPositions_IntegerThousand, corpus:"LT FCF Format Comma String"/VqFieldFormats, corpus:"LT FCF Format Comma String"/TryFormatVar, corpus:"LT FCF Format Comma String"/TryFormatPlain, corpus:"LT FCF Format Comma String"/TryFormatDec5, corpus:"LT FCF Format Comma String"/TryFormatAmt, corpus:"LT FCF Format Comma String"/Vq_Precision25_VariableAndFields_A, corpus:"LT FCF Format Comma String"/Vq_Precision25_VariableAndFields_B, corpus:"LT FCF Format Comma String"/Vq_Precision46_VariableAndFields_A, corpus:"LT FCF Format Comma String"/Vq_Precision46_VariableAndFields_B
            // (Vq_Precision25_IntegerDecimals corpus:"LT FCF Format Comma String"/Vq_Precision25_IntegerDecimals, _Precision05 corpus:"LT FCF Format Comma String"/Vq_Precision05_IntegerDecimals, _Precision15 corpus:"LT FCF Format Comma String"/Vq_Precision15_IntegerDecimals, _Precision46 corpus:"LT FCF Format Comma String"/Vq_Precision46_IntegerDecimals, _SignPositions_Integer corpus:"LT FCF Format Comma String"/Vq_Precision25_SignPositions_Integer,
            // _SignPositions_IntegerThousand corpus:"LT FCF Format Comma String"/Vq_Precision25_SignPositions_IntegerThousand, the VariableAndFields tests corpus:"LT FCF Format Comma String"/Vq_Precision25_VariableAndFields_A on). Other pairs stay refused.
            let has_sign = pieces.iter().any(|(is_code, t)| *is_code && t.starts_with("Sign"));
            let vq_pinned = (min, max) == (2, 5) || (!has_sign && matches!((min, max), (0, 5) | (1, 5) | (4, 6)));
            if !precision_2_4
                && !vq_pinned
                && !precision_pairs.contains(&(min, max))
                && !matches!((min, max), (0, 0) | (0, 3) | (1, 3) | (2, 2) | (3, 3))
            {
                return Err(format!(
                    "code `<Precision,{min}:{max}>` first without a standard format (not pinned)"
                ));
            }
        }
        n.negative_zero = matches!((min, max), (0, 3) | (2, 5))
            && rounded.is_zero()
            && n.value.is_sign_negative()
            && !n.value.is_zero();
        n.value = rounded;
        n.min_decimals = n.min_decimals.max(min);
    }
    Ok(Some(n))
}

fn width(code: &str, name: &str) -> Result<Option<usize>, String> {
    match code.strip_prefix(name).and_then(|r| r.strip_prefix(',')) {
        None => Ok(None),
        // `<Integer,5,>` is an invalid format on a number (corpus:"LT P86 Format Decimal"/Str_Mid_6 `s51`).
        Some(w) => w.parse().map(Some).map_err(|_| INVALID_FORMAT_MARK.to_string()),
    }
}

fn group(int: &str) -> String {
    let mut out = String::new();
    for (i, c) in int.chars().enumerate() {
        if i > 0 && (int.len() - i) % 3 == 0 {
            out.push(',');
        }
        out.push(c);
    }
    out
}

fn numeric_code(n: &Numeric, code: &str, v: &Value, ctx: &dyn FormatCtx) -> Result<String, String> {
    let abs = n.value.abs();
    let int = abs.trunc().to_string();
    let refuse = || Err(format!("code `<{code}>` on {}", v.describe()));
    if code == "Sign" || code.starts_with("Sign,") {
        let w = width(code, "Sign")?;
        let neg = (n.value.is_sign_negative() && !n.value.is_zero()) || n.negative_zero;
        return match (neg, w) {
            (true, w) => Ok(format!("{:>1$}", "-", w.unwrap_or(1))),
            (false, Some(w)) => Ok(" ".repeat(w)),
            // A sign code without a width shows nothing for a number that is not negative.
            (false, None) => Ok(String::new()),
        };
    }
    if code == "Integer" || code.starts_with("Integer,") {
        let w = width(code, "Integer")?.unwrap_or(0);
        // A number that does not fit shows stars (corpus:"LT P86 Format Decimal"/Str_NegBig_3 `s22`).
        if w > 0 && int.len() > w {
            return Ok("*".repeat(w));
        }
        let pad: String = std::iter::repeat_n(n.filler, w.saturating_sub(int.len())).collect();
        return Ok(format!("{pad}{int}"));
    }
    if code == "Integer Thousand" || code.starts_with("Integer Thousand,") {
        let grouped = group(&int);
        return Ok(match width(code, "Integer Thousand")? {
            // A number that does not fit shows stars (`<Integer Thousand,3>` of 1234567 is `***`).
            Some(w) if grouped.len() > w => "*".repeat(w),
            Some(w) => format!("{grouped:>w$}"),
            None => grouped,
        });
    }
    // `<Decimals>` on an Integer is the invalid-format error (corpus:"LT ScT Fmt Integer"/Integer_Strings `af52`), and so is every
    // decimals code with a width on an Integer and every decimals code on a BigInteger (format-evaluate/format-matrix/
    // corpus:"LT FM Numeric"/Format_Integer_0_1, corpus:"LT FM Numeric"/Format_Integer_0_2, corpus:"LT FM Numeric"/Format_BigInteger_0_1, corpus:"LT FM Numeric"/Format_BigInteger_0_2, corpus PR 1249).
    if (code == "Decimals" || code.starts_with("Decimals,")) && matches!(v, Value::Integer(_) | Value::BigInteger(_)) {
        return Err(INVALID_FORMAT_MARK.to_string());
    }
    if code == "Decimals" || code == "Decimals,0" {
        // Without a width: the decimals the value has (`5.5` shows `.5`, a whole number nothing).
        let frac = abs.fract().normalize();
        let digits = frac.scale().max(n.min_decimals);
        if digits == 0 {
            return Ok(String::new());
        }
        let frac = format!("{:.*}", digits as usize, frac);
        return Ok(frac.strip_prefix('0').map(str::to_string).unwrap_or_default());
    }
    if let Some(w) = width(code, "Decimals")? {
        // `<Decimals,1>` of a value with decimals is one star (corpus:"LT ScT Fmt Decimal Str"/FormatString_Integer: 1234567.891 is
        // `1234567*`); of a whole number it is not pinned.
        if w == 1 && !abs.fract().is_zero() {
            return Ok("*".into());
        }
        if w < 2 {
            return refuse();
        }
        let digits = (w - 1) as u32;
        // More decimals than the width holds show stars (`<Decimals,3>` of 1234.567 is `***`); fewer are padded with zeros.
        if abs.fract().normalize().scale() > digits {
            return Ok("*".repeat(w));
        }
        let frac = format!("{:.*}", digits as usize, abs.fract());
        return Ok(frac.trim_start_matches('0').to_string());
    }
    if code.starts_with("Filler Character,") || code.starts_with("Precision,") {
        return Ok(String::new());
    }
    if let Some(std) = code.strip_prefix("Standard Format,") {
        let std: i32 = std.trim().parse().map_err(|_| format!("code `<{code}>`"))?;
        // A Precision does not change an Integer (corpus:"LT SyT Format Basic"/Format_Integer).
        if let (Some((min, max)), Value::Decimal(_)) = (n.precision, v) {
            return precision_standard(n, (min, max), std, code, v, ctx);
        }
        return format_value(v, 0, std, ctx).map_err(fail);
    }
    // A name that is no code at all (`<Decimal Separator>`, `<1000 Separator>`, `<Unknown>`, `<Standard Format>`) is an invalid
    // format (corpus:"LT P86 Format Decimal"/Str_Mid_2 to Str_Mid_5).
    let name = code.split_once(',').map_or(code, |(n, _)| n);
    // `<Day>` and `<Hours24>` on a number are the invalid-format error (corpus:"LT FM Numeric"/Format_Integer_0_2,
    // corpus PR 1249).
    if !CODE_NAMES.contains(&name) || code == "Standard Format" || matches!(code, "Day" | "Hours24") {
        return Err(INVALID_FORMAT_MARK.to_string());
    }
    refuse()
}

/// The `<Precision,A:B>` forms above 18 decimals the corpus pins (corpus:"LT FCF Format Comma String":
/// TP_Format_PrecisionStrings `2:26`; TV_Format_Precision0To26_* and TV_Format_PrecisionAbove18_Forms on corpus master: `0:19`,
/// `0:26`, `0:28`, `26:26`). Alone, `0:26` writes nothing, as every Precision code does.
const WIDE_PRECISIONS: [(u32, u32); 5] = [(2, 26), (0, 19), (0, 26), (0, 28), (26, 26)];

/// `<Precision,A:B>` then `<Standard Format,N>` on a Decimal: the value rounded half away from zero to B decimals, written in
/// standard format N, with zeros added up to A decimals (corpus:"LT P175 Prec Std En", codeunit
/// 71576, the same under GlobalLanguage 1031 in corpus:"LT P175 Prec Std De", codeunit 71577): format 0 groups thousands, 1, 2 and 9 do
/// not, 3 and 4 are 0 and 1 with the sign behind the number (`1,234.50 `, `0.50-`), 5 to 8 raise the error of `Format(x, 0, N)`
/// (corpus:"LT P175 Prec Std De"/P175_PrecStd_Pos); and corpus:"LT AT Precision Std Format 2" (QS_P22S*, QS_P2S* for formats 0, 1, 2, 9 on 18
/// values). Other precisions under format 9: `0:0` gives `1235` and `-1`, `2:5` `1234.50`, `0:3` `1234.5`, `7:7` `0.0000001`
/// (corpus:"LT P175 Prec Std En"/P175_PrecStd9_OtherPrecisions). `<Precision,N>` acts as `N:N`: N = 2 under formats 0, 1, 2, 9 (corpus:"LT AT Precision Std Format 2"
/// QS_P2S0/1/2/9, `0` gives `0.00`) and N = 3 under format 9 (corpus:"LT P175 Prec Std En"/P175_PrecStd9_OtherPrecisions `1234.500`); another N or format with a
/// value of fewer decimals is refused. A precision after the standard format code changes nothing under format 9 (corpus:"LT P175 Prec Std En"/P175_PrecStd9_OtherPrecisions
/// `1234.5`); under another format that is refused. A negative value that rounds to zero is not pinned and is refused.
fn precision_standard(
    n: &Numeric,
    (min, max): (u32, u32),
    std: i32,
    code: &str,
    v: &Value,
    ctx: &dyn FormatCtx,
) -> Result<String, String> {
    if n.precision_after_std {
        if std == 9 {
            return format_value(v, 0, std, ctx).map_err(fail);
        }
        return Err(format!("code `<{code}>` before a `<Precision,..>` code (not pinned)"));
    }
    if !(0..=9).contains(&std) {
        return Err(format!("code `<{code}>` on {}", v.describe()));
    }
    if (5..=8).contains(&std) {
        return format_value(v, 0, std, ctx).map_err(fail);
    }
    // `<Precision,2:26>` (more than 18 decimals) is pinned by TP_Format_PrecisionStrings with standard formats 2 and 4
    // (`1234.50 `, `-1234.567`) and TQ_Format_PrecisionStd_* with standard formats 0, 2 and 9
    // (corpus:"LT FCF Format Comma String").
    // `0:26` with standard formats 0, 2 and 9, and `0:19`, `0:28` and `26:26` with format 2: TV_Format_Precision0To26_Values,
    // _OtherValues and TV_Format_PrecisionAbove18_Forms in the same file (corpus master, corpus PR 788): the value as format N
    // writes it, `1.5` with `26:26` padded to 26 decimals. Other formats with these precisions are not pinned.
    let wide_pinned = match (min, max) {
        // `2:26` is kept as it was before the TV pins (pinned with formats 0, 2, 4 and 9 above).
        (_, 0..=18) | (2, 26) => true,
        (0, 26) => matches!(std, 0 | 2 | 9),
        _ => std == 2,
    };
    if !wide_pinned {
        return Err(format!("code `<Precision,{min}:{max}>` with `<{code}>` (not pinned)"));
    }
    let rounded = n
        .value
        .round_dp_with_strategy(max, RoundingStrategy::MidpointAwayFromZero);
    if rounded.is_zero() && n.value.is_sign_negative() && !n.value.is_zero() {
        return Err(format!(
            "code `<{code}>` with a precision on a negative {} that rounds to zero (not pinned)",
            v.describe()
        ));
    }
    let mut text = format_value(&Value::Decimal(rounded), 0, std, ctx).map_err(fail)?;
    // Formats 3 and 4 end with the sign (a blank or a minus): the decimals are padded before it.
    let tail = if matches!(std, 3 | 4) { text.pop() } else { None };
    let have = text.split_once('.').map_or(0, |(_, f)| f.len() as u32);
    let min = if n.precision_single {
        let pinned = (max == 2 && matches!(std, 0 | 1 | 2 | 9)) || (max == 3 && std == 9);
        if !pinned && have < max {
            return Err(format!(
                "code `<Precision,{max}>` on a value with fewer decimals (not pinned)"
            ));
        }
        max
    } else {
        min
    };
    if have < min {
        if have == 0 {
            text.push('.');
        }
        text.push_str(&"0".repeat((min - have) as usize));
    }
    text.extend(tail);
    Ok(text)
}

/// Marks an error string as one to raise with its own code: `<mark><code>\u{2}<message>`.
pub const RAISE_MARK: char = '\u{2}';

fn fail(f: crate::format::FormatFail) -> String {
    match f {
        crate::format::FormatFail::Unsupported(s) => s,
        // `<Standard Format,6>` raises the error of `Format(x, 0, 6)` (corpus:"LT P86 Format Decimal"/Str_Mid_3 `s30`).
        crate::format::FormatFail::Error { message, code } => format!("{RAISE_MARK}{code}{RAISE_MARK}{message}"),
    }
}

/// The code names the matrix shows as valid, writing nothing, on the undefined Date and DateTime (corpus:"LT FM Date Time"/Format_Date_0D_1, corpus:"LT FM Date Time"/Format_Date_0D_2, corpus:"LT FM Date Time"/Format_Date_20260309D_1,
/// corpus:"LT FM Date Time"/Format_DateTime_0DT_1, corpus:"LT FM Date Time"/Format_DateTime_0DT_2, corpus:"LT FM Date Time"/Format_DateTime_0DT_3, corpus PR 1250).
fn valid_on_undefined(v: &Value, code: &str) -> bool {
    let name = code.split_once(',').map_or(code, |(n, _)| n);
    let date = matches!(
        name,
        "Day"
            | "Month"
            | "Month Text"
            | "Year"
            | "Year4"
            | "Weekday"
            | "Weekday Text"
            | "Week"
            | "Standard Format"
            | "Filler Character"
    );
    match v {
        Value::Date(..) => date || name == "Closing",
        Value::DateTime(_) => {
            date || matches!(
                name,
                "Hours24"
                    | "Hours12"
                    | "Minutes"
                    | "Seconds"
                    | "Thousands"
                    | "Second dec."
                    | "AM/PM"
                    | "Hour"
                    | "Minute"
                    | "Second"
            )
        }
        _ => false,
    }
}

/// The codes the matrix shows as the invalid-format error on a type (corpus:"LT FM Date Time", corpus PR 1250):
/// on a Date `<Hours24>`, `<Integer>`, `<Text>` and `<Day Text>` (also corpus:"LT P144 Date Text Width" `z_day_text`); on a Time `<Day>` and
/// `<Text>`; on a DateTime `<Text>`; on a Duration `<Days>`, `<Hours>`, `<Minutes>`, `<Seconds>`, `<Thousands>`, `<Day>`,
/// `<Hours24>`, `<Integer>`, `<Decimals>`, `<Sign>` and `<Text>`.
fn code_invalid_on(v: &Value, code: &str) -> bool {
    match v {
        Value::Date(..) => matches!(code, "Hours24" | "Integer" | "Text" | "Day Text"),
        Value::Time(_) => matches!(code, "Day" | "Text"),
        Value::DateTime(_) => code == "Text",
        Value::Duration(_) => matches!(
            code,
            "Days"
                | "Hours"
                | "Minutes"
                | "Seconds"
                | "Thousands"
                | "Day"
                | "Hours24"
                | "Integer"
                | "Decimals"
                | "Sign"
                | "Text"
        ),
        _ => false,
    }
}

fn code(v: &Value, code: &str, numeric: Option<&Numeric>, ctx: &dyn FormatCtx) -> Result<String, String> {
    // `<C,GBP>`: the currency code Base Application's Amount Auto Format puts in front of a format string. Format accepts it
    // and writes nothing for it (corpus:"LT Fmt Currency Prefix"/P157_Gbp_AmountAutoFormatShape,
    // corpus:"LT Fmt Currency Prefix"/P157_Gbp_PrefixPlusOtherTags).
    // An empty code is accepted too (`<C,>`; corpus:"LT Fmt Currency Prefix"/P157_UnknownAndEmptyCurrency `empty`, `emptyOnly`).
    // `<C>` alone reads as no code at all too (`noComma`), while `<CGBP>` is an invalid format.
    if code.starts_with("C,") || code == "C" {
        return Ok(String::new());
    }
    if let Some(n) = numeric {
        return numeric_code(n, code, v, ctx);
    }
    if let Some(number) = option_number(v, code) {
        return number;
    }
    // `<Integer>` is no code of an Option (Format_OptionFieldAndOptionVariable, `integer_cast_default`).
    if matches!(v, Value::Option(..)) && code.starts_with("Integer") {
        return Err(INVALID_FORMAT_MARK.to_string());
    }
    if let Some(n) = code.strip_prefix("Standard Format,") {
        return match n.trim().parse::<i32>() {
            // The undefined Time is midnight here: `12:00:00 AM`, `000000T`, `00:00:00` (format-evaluate/format-matrix/
            // corpus:"LT FM Date Time"/Format_Time_0T_2, corpus PR 1250).
            Ok(n) if matches!(v, Value::Time(0)) => format_value(&Value::Time(1), 0, n, ctx).map_err(fail),
            // On a DateTime `<Standard Format,3>` is format 0 with the seconds (`03/09/26 01:45:12 PM`, corpus:"LT FM Date Time"/Format_DateTime_20260309D_134512_123T_2#'<Standard Format,3>',
            // corpus:"LT FM Date Time"/Format_DateTime_20260309D_000000T_2, corpus:"LT FM Date Time"/Format_DateTime_20261231D_235959_999T_2, corpus:"LT FM Date Time"/Format_DateTime_20260309D_120000T_2, corpus:"LT FM Date Time"/Format_DateTime_20260309D_0T_2, corpus:"LT FM Date Time"/Format_DateTime_20260309D_134512_123T_de_2).
            Ok(3) if matches!(v, Value::DateTime(t) if *t > 0) => {
                let Value::DateTime(t) = v else { unreachable!() };
                let plain = format_value(v, 0, 0, ctx).map_err(fail)?;
                match plain.rsplit_once(' ').filter(|(_, ampm)| matches!(*ampm, "AM" | "PM")) {
                    Some((head, ampm)) => Ok(format!("{head}:{:02} {ampm}", (t - 1).rem_euclid(60_000) / 1000)),
                    None => Err(format!(
                        "code `<{code}>` on {} in this language (not pinned)",
                        v.describe()
                    )),
                }
            }
            Ok(n) => format_value(v, 0, n, ctx).map_err(fail),
            Err(_) => Err(format!("code `<{code}>`")),
        };
    }
    // `<Text,5>` on an Enum shows its caption cut to 5 characters: `Two Words Caption` is `Two W` (types/enum-option/
    // corpus:"LT Enum To Text FieldRef"/FormatVsEnumAssignmentToText). A caption shorter than the width is not pinned.
    if let (Value::Enum(..), Some(w)) = (v, code.strip_prefix("Text,")) {
        if let Ok(w) = w.parse::<usize>() {
            let caption = format_value(v, 0, 0, ctx).map_err(fail)?;
            if caption.chars().count() > w {
                return Ok(caption.chars().take(w).collect());
            }
        }
    }
    // `<Text>` on a RecordId is an invalid format (corpus:"LT P79 RId Format Numbers"/CustomFormatStrings).
    if code == "Text" && matches!(v, Value::Library(crate::library_kind::LibraryKind::RecordId, _)) {
        return Err(INVALID_FORMAT_MARK.to_string());
    }
    if let Some(part) = time_code_alias(v, code)? {
        return Ok(part);
    }
    if let Some(part) = second_dec::part(v, code) {
        return part;
    }
    let (day_no, closing) = match v {
        Value::Date(n, c) if *n > 0 => (Some(*n), *c),
        Value::DateTime(t) if *t > 0 => (Some((t - 1).div_euclid(86_400_000) as i32 + 1), false),
        _ => (None, false),
    };
    // The undefined Time formats as midnight for the codes the corpus pins (corpus:"LT DtT Format":
    // QR_Time_Format_StampStrings `z1`-`z5`); `<Hours24,2>` pads it with a blank (`z2` ` 0-00-00`).
    if matches!(v, Value::Time(0)) {
        return match code {
            "Hours24,2" => Ok(" 0".into()),
            "Hours24" => Ok("0".into()),
            "Minutes,2" | "Seconds,2" => Ok("00".into()),
            "Hours12,2" => Ok("12".into()),
            "AM/PM" => Ok("AM".into()),
            // corpus:"LT FM Date Time"/Format_Time_0T_1: `<Hours12>` 12, `<Minutes>`, `<Seconds>`, `<Thousands>` 0, `<Thousands,3>` `  0`,
            // `<AM/PM,1>` A (corpus PR 1250).
            "Hours12" => Ok("12".into()),
            "Minutes" | "Seconds" | "Thousands" => Ok("0".into()),
            "Thousands,3" => Ok("  0".into()),
            "AM/PM,1" => Ok("A".into()),
            _ if invalid_time_code(code) => Err(INVALID_FORMAT_MARK.to_string()),
            _ => Err(format!("code `<{code}>` on {}", v.describe())),
        };
    }
    let clock = match v {
        Value::Time(t) if *t > 0 => Some(t - 1),
        Value::DateTime(t) if *t > 0 => Some((t - 1).rem_euclid(86_400_000)),
        _ => None,
    };
    // `<Closing>` on a DateTime is the invalid-format error (corpus:"LT FM Date Time"/Format_DateTime_20260309D_134512_123T_1, corpus:"LT FM Date Time"/Format_DateTime_20260309D_134512_123T_3, corpus PR 1250).
    if code == "Closing" && matches!(v, Value::DateTime(_)) {
        return Err(INVALID_FORMAT_MARK.to_string());
    }
    if code == "Closing" {
        return match day_no {
            // The mark of `format::closing_mark` (English `C`, corpus:"LT DtT Format"/Date_Format_Custom).
            Some(_) if closing => crate::format::closing_mark(None, ctx.language()).map(String::from),
            Some(_) => Ok(String::new()),
            None => Err(format!("code `<Closing>` on {}", v.describe())),
        };
    }
    // A closing date shows its day in the date codes ('5.3.2005'); only `<Closing>` shows the mark.
    let date = day_no.map(civil_from_day);
    let hour12 = |ms: i64| {
        if ms / 3_600_000 % 12 == 0 {
            12
        } else {
            ms / 3_600_000 % 12
        }
    };
    // `<Month Text,N>` and `<Weekday Text,N>`: the name cut to N characters and padded with spaces to N when it is shorter;
    // N = 0 is the whole name (corpus:"LT P144 Date Text Width": P144_MonthText_March,
    // P144_MonthText_December, P144_WeekdayText_Monday).
    if let Some((base, width)) = code.split_once(',') {
        if matches!(base, "Month Text" | "Weekday Text") {
            if let (Ok(w), Some(_)) = (width.trim().parse::<usize>(), date) {
                // The Dutch names cut or padded to a width are not pinned (only `<Month Text> <Weekday Text>`,
                // corpus:"LT RLN Tests"/RLN_SaveAsVariable_Language2067).
                if ctx.language() == 2067 {
                    return Err(format!("{base},{w} in the language 2067 (not pinned)"));
                }
                let name = date_name(v, base, date, day_no, Some(w), ctx)?;
                if w == 0 {
                    return Ok(name);
                }
                let cut: String = name.chars().take(w).collect();
                return Ok(format!("{cut:<w$}"));
            }
        }
    }
    // Widths on dates and times (corpus:"LT AJ Scalars"/ObserveFiller, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnDateTime, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnDate_1, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnDate_2, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnTime_1, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnTime_3, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnTime_2): `<Day,4>` and `<Month,4>` of a Date or DateTime pad
    // with zeros (`0005`, `0003`; `<Day,3>` of a Date `005`: corpus:"LT DtT Format"/Date_Format_Custom); the clock codes of a DateTime pad
    // with zeros (`<Hours24,5>` `00009`, `<Minutes,5>` `00007`, `<Hours12,4>` `0009`), those of a Time pad the hour with blanks and
    // the minutes with zeros (`    9`, `00007`, `   9`). `<Hours24,5>` and `<Hours12,4>` on a Date and `<Day,4>` on a Time are the
    // invalid-format error (`<Day,2>` on a Time too: the template `<Filler Character,0><Day,2><Month,4><Year4>` raises,
    // AjScalars.al:302,317). Only these code, width and type triples are pinned; the others fall through to the arms below
    // (width 2) or are refused there.
    if let Some(part) = date_number_width(v, code, date) {
        return Ok(part);
    }
    if let Some((base, w)) = code.split_once(',') {
        let w = w.trim().parse::<usize>().ok();
        match (v, base, w, date, clock) {
            (Value::Date(..), "Hours24", Some(5), ..)
            | (Value::Date(..), "Hours12", Some(4), ..)
            | (Value::Time(_), "Day", Some(2 | 4), ..) => {
                return Err(INVALID_FORMAT_MARK.to_string());
            }
            (Value::Date(..), "Day", Some(w @ (3 | 4)), Some((_, _, d)), _)
            | (Value::DateTime(_), "Day", Some(w @ 4), Some((_, _, d)), _) => {
                return Ok(format!("{d:0w$}"));
            }
            (Value::Date(..) | Value::DateTime(_), "Month", Some(w @ 4), Some((_, m, _)), _) => {
                return Ok(format!("{m:0w$}"));
            }
            (Value::DateTime(_), "Hours24", Some(w @ 5), _, Some(ms)) => return Ok(format!("{:0w$}", ms / 3_600_000)),
            (Value::DateTime(_), "Hours12", Some(w @ 4), _, Some(ms)) => return Ok(format!("{:0w$}", hour12(ms))),
            (Value::DateTime(_) | Value::Time(_), "Minutes", Some(w @ 5), _, Some(ms)) => {
                return Ok(format!("{:0w$}", ms / 60_000 % 60));
            }
            (Value::Time(_), "Hours24", Some(w @ 5), _, Some(ms)) => return Ok(format!("{:>w$}", ms / 3_600_000)),
            (Value::Time(_), "Hours12", Some(w @ 4), _, Some(ms)) => return Ok(format!("{:>w$}", hour12(ms))),
            _ => {}
        }
    }
    let part = match (code, date, clock) {
        ("Year4", Some((y, _, _)), _) => format!("{y:04}"),
        ("Year", Some((y, _, _)), _) => year_natural(y),
        ("Month", Some((_, m, _)), _) => format!("{m}"),
        ("Month,2", Some((_, m, _)), _) => format!("{m:02}"),
        ("Month Text", Some(_), _) => date_name(v, "Month Text", date, day_no, None, ctx)?,
        ("Day", Some((_, _, d)), _) => format!("{d}"),
        ("Day,2", Some((_, _, d)), _) => format!("{d:02}"),
        ("Weekday Text", Some(_), _) => date_name(v, "Weekday Text", date, day_no, None, ctx)?,
        // A Time with an hour of 1 to 9 is padded with a space: 09:00 is ` 9` (corpus:"LT PnB Format Round Power"/PictureCodes_Numbers#'hours24')
        // . A DateTime keeps the zero (types/date-time RoundTrip_AndFormatCodes,
        // codeunit 70120: `02:30:00`); midnight of a Time is not pinned and stays `00`.
        // Midnight is ` 0` too (corpus:"LT Variant Time Enum"/Format_Time_Hours24AndMinutes).
        ("Hours24,2", _, Some(ms)) if matches!(v, Value::Time(_)) => format!("{:>2}", ms / 3_600_000),
        ("Hours24,2", _, Some(ms)) => format!("{:02}", ms / 3_600_000),
        ("Hours24", _, Some(ms)) => format!("{}", ms / 3_600_000),
        // No padding on a Time (`0`, `5`, `9`: corpus:"LT Variant Time Enum"/Format_Time_Hours24AndMinutes) nor on a DateTime (`0`, `5`, `9`,
        // `10`: types/date-time/Format.al:938-955 Y36_DateTime_Format_Minutes_NoWidth, and the stamp of Microsoft's Quality
        // Management test library `260305972`: :978-1000 Y36_DateTime_Format_QltyStamp).
        ("Minutes", _, Some(ms)) => format!("{}", ms / 60_000 % 60),
        // The twelve-hour clock pads the hour with a space (:Format_PictureCodes).
        // On a DateTime it pads with a zero: 13:45 is `01` (corpus:"LT DtT Format"/DateTime_Format_Custom).
        ("Hours12,2", _, Some(ms)) if matches!(v, Value::DateTime(_)) => format!("{:02}", hour12(ms)),
        ("Hours12,2", _, Some(ms)) => format!("{:>2}", hour12(ms)),
        // `<Hours12>` is the hour without padding; midnight and noon are 12 (corpus:"LT DtT Format"/Time_Format_Custom).
        ("Hours12", _, Some(ms)) => format!("{}", hour12(ms)),
        ("Minutes,2", _, Some(ms)) => format!("{:02}", ms / 60_000 % 60),
        ("Seconds,2", _, Some(ms)) => format!("{:02}", ms / 1000 % 60),
        // corpus:"LT DtT Format"/Time_Format_Custom (134506.078T): `<Seconds>` 6, `<Thousands>` 78,
        // `<Thousands,3>` ` 78`, `<Second dec>` .078, `<Second dec,3>` ***. On a DateTime no padding either: `<Seconds>` 0, 5, 9
        // and `<Thousands>` 0, 5, 78 (corpus:"LT DtT Format"/Y36_DateTime_Format_Seconds_NoWidth, corpus:"LT DtT Format"/Y36_DateTime_Format_Thousands_NoWidth).
        ("Seconds", _, Some(ms)) => format!("{}", ms / 1000 % 60),
        ("Thousands", _, Some(ms)) => format!("{}", ms % 1000),
        // On a DateTime it pads with zeros: `078` (corpus:"LT DtT Format"/DateTime_Format_Custom).
        ("Thousands,3", _, Some(ms)) if matches!(v, Value::DateTime(_)) => format!("{:03}", ms % 1000),
        ("Thousands,3", _, Some(ms)) => format!("{:>3}", ms % 1000),
        // On a DateTime with no milliseconds it is empty (corpus:"LT DtT Format"/QR_DateTime_Format_StampStrings_Afternoon
        // `a15`, `a16`); on a Time that is not pinned.
        // The ISO 8601 week of a Date, without padding: 2024-03-05 is `10` (QR_Date_Format_StampStrings `d9`), 2021-01-04 `1`,
        // 2024-01-17 `3`, 2021-01-03 `53` and 2024-12-30 `1` (the ISO year is not shown: `<Week>.<Year4>` is `53.2021`, `1.2024`).
        // `<Week,2>` pads with a zero: `01` (corpus:"LT FmtWeek Iso"; types/date-time/
        // corpus:"LT DtT DateFuncs"/Date_Parts). The code on a DateTime and other widths are not pinned.
        ("Week" | "Week,2", Some(_), _) if matches!(v, Value::Date(..)) => {
            // Every day from 2020-12-28 to 2022-01-09 gives Date2DWY's week (corpus:"LT Y70 Probes"/FormatCode_WeekIsIso, corpus:"LT Y70 Probes"/EvaluateTime_DigitForms).
            let week = iso_week(day_no.unwrap_or(1));
            if code == "Week,2" {
                format!("{week:02}")
            } else {
                week.to_string()
            }
        }
        // `<Weekday>` is the ISO day number, Monday 1 to Sunday 7: 2024-01-17 is `3` (corpus:"LT DtT DateFuncs"/Date_Parts),
        // 2021-01-03 `7` (corpus:"LT FmtWeek Iso"/Week_CombinedWithYearAndDay_Result). On a DateTime it is not pinned.
        // On a DateTime the same (corpus:"LT FM Date Time"/Format_DateTime_20260309D_134512_123T_1 `1` for 2026-03-09, corpus:"LT FM Date Time"/Format_DateTime_20261231D_235959_999T_1 `4` for 2026-12-31, corpus PR 1250).
        ("Weekday", Some(_), _) if matches!(v, Value::Date(..) | Value::DateTime(_)) => {
            // Every weekday is Date2DWY's day (corpus:"LT Y70 Probes"/FormatCode_WeekIsIso, corpus:"LT Y70 Probes"/EvaluateTime_DigitForms).
            let weekday = (day_no.unwrap_or(1) - 1).rem_euclid(7) + 1;
            format!("{weekday}")
        }
        // `<Quarter>` is 1 to 4, a closing date shows the quarter of its day, `<quarter>` is read too
        // (corpus:"LT Quarter Duration"/FormatDate_Quarter_EachQuarter, corpus:"LT Quarter Duration"/FormatDate_Quarter_QuarterEdges, corpus:"LT Quarter Duration"/FormatDate_QuarterSlashYear4_EachQuarter, corpus:"LT Quarter Duration"/FormatDate_Quarter_WithOtherTokens). On a DateTime it is not pinned.
        ("Quarter", Some((_, m, _)), _) if matches!(v, Value::Date(..)) => format!("{}", (m - 1) / 3 + 1),
        ("AM/PM", _, Some(ms)) => (if ms / 3_600_000 < 12 { "AM" } else { "PM" }).to_string(),
        // `<AM/PM,1>` is the first letter (corpus:"LT FM Date Time"/Format_Time_123456T_1, corpus:"LT FM Date Time"/Format_Time_000000_001T_1, corpus PR 1250).
        ("AM/PM,1", _, Some(ms)) => (if ms / 3_600_000 < 12 { "A" } else { "P" }).to_string(),
        // A name that is no code at all is an invalid format, as for a number: only the pinned names (`invalid_time_code`).
        _ if matches!(v, Value::Time(_)) && invalid_time_code(code) => {
            return Err(INVALID_FORMAT_MARK.to_string());
        }
        // On a Date and a DateTime too: `<Day Text>` and `<Foo>` (corpus:"LT DtT Format"/Date_Format_Custom on a Date,
        // corpus:"LT DtT Format"/DateTime_Format_Custom on a DateTime). A name the documentation lists as a code but this module does not build stays refused.
        _ if matches!(v, Value::Date(..) | Value::DateTime(_)) && !is_documented_code(code) => {
            return Err(INVALID_FORMAT_MARK.to_string());
        }
        _ => return Err(format!("code `<{code}>` on {}", v.describe())),
    };
    Ok(part)
}

/// The code names on a Time that are the invalid-format error: `<Foo>` (corpus:"LT DtT Format"/Time_Format_Custom, error
/// InvalidFormatString), `<Hourz>`, `<Hours24x,2>` and `<Hours 24>` (writer TU's branch al-runtime-rs-staging-tu, corpus:"LT DtT Format"
/// TU_Time_Format_CodeNames). BC also accepts short names (`<Ho>`, `<Min>`), so another name that is no code is not pinned and is
/// refused.
/// `<Number>` and `<Number,N>` on an Option or an Enum: the ordinal, padded on the right with blanks to N and cut to N when it is
/// longer (corpus PR 1861, format-evaluate/OptionEnumTextConversion.al:330-528: an Option field, variable, Variant and FieldRef
/// value, an Enum variable, field and extension value; `<Number,2>` of 82822 is `82`). `None` for every other code and value.
fn option_number(v: &Value, code: &str) -> Option<Result<String, String>> {
    let (Value::Option(n, _) | Value::Enum(_, n)) = v else {
        return None;
    };
    let ordinal = n.to_string();
    let out = match code.strip_prefix("Number") {
        Some("") => ordinal,
        Some(w) => match w.strip_prefix(',').and_then(|w| w.trim().parse::<usize>().ok()) {
            Some(w) if w > 0 => format!("{:<w$}", ordinal.chars().take(w).collect::<String>()),
            _ => return None,
        },
        None => return None,
    };
    Some(Ok(out))
}

/// `Format(v, length, '<Number>')` of an Option or an Enum in a positive length: the ordinal padded on the right with blanks to
/// the length and cut to it when it is longer, like `<Number,N>` (corpus PR 1861, format-evaluate/OptionEnumTextConversion.al:
/// 345-357, :461-475, :523-526: lengths 5 and 1; `2` in 5 is `2    `, 82822 in 1 is `8`). `None` for another string, value or
/// length (a negative length keeps its refusal).
fn option_number_in_length(v: &Value, length: i32, template: &str) -> Option<String> {
    if template != "<Number>" || length <= 0 {
        return None;
    }
    option_number(v, &format!("Number,{length}"))?.ok()
}

fn invalid_time_code(code: &str) -> bool {
    let name = code.split_once(',').map_or(code, |(n, _)| n);
    !CODE_NAMES.contains(&name) && matches!(name, "Foo" | "Hourz" | "Hours24x" | "Hours 24")
}

/// The short and other names of the clock codes BC accepts on a Time (writer TU's branch al-runtime-rs-staging-tu,
/// corpus:"LT DtT Format" TU_Time_Format_CodeNames; former assumption `format-time-code-names` (pinned on corpus master since bump 1030)): `<Hours>`, `<Hour>`, `<Ho>` and `<H>`
/// are the 24-hour hour (9, 13), `<Minute>` and `<Min>` the minutes, `<Second>` and `<Sec>` the seconds, `<Thou>` the
/// milliseconds, all without padding, in any case. `<Hours,N>` pads with blanks to N (` 9`, `  9`, ` 13`), `*` when the hour is
/// longer (`<Hours,1>` of 13), N = 0 is no width; on a DateTime `<Hours,2>` pads with a zero (`09`). Other widths, the other names
/// on the undefined Time (only `<Hours,2>`, ` 0`) and on a DateTime are refused. `Ok(None)`: not such a name.
fn time_code_alias(v: &Value, code: &str) -> Result<Option<String>, String> {
    let (name, width) = match code.split_once(',') {
        Some((n, w)) => (n, Some(w.trim())),
        None => (code, None),
    };
    let lname = name.to_ascii_lowercase();
    if !matches!(
        lname.as_str(),
        "hours" | "hour" | "ho" | "h" | "minute" | "min" | "second" | "sec" | "thou"
    ) {
        return Ok(None);
    }
    let refuse = || Err(format!("code `<{code}>` on {} (not pinned)", v.describe()));
    let ms = match v {
        Value::DateTime(t) if *t > 0 => {
            let ms = (t - 1).rem_euclid(86_400_000);
            // `<Hours,2>`: corpus:"LT DtT Format" TU_Time_Format_CodeNames. `<Hour,2>` and `<Hour>` are the 24-hour hour, the
            // first with a zero to two digits; `<Minute,2>` and `<Second,2>` two digits (format-evaluate/format-matrix/
            // corpus:"LT FM Date Time"/Format_DateTime_20260309D_134512_123T_2, corpus:"LT FM Date Time"/Format_DateTime_20260309D_000000T_2, corpus PR 1250; al-runner issue 7393).
            return match (lname.as_str(), width) {
                ("hours" | "hour", Some("2")) => Ok(Some(format!("{:02}", ms / 3_600_000))),
                ("hour", None) => Ok(Some((ms / 3_600_000).to_string())),
                ("minute", Some("2")) => Ok(Some(format!("{:02}", ms / 60_000 % 60))),
                ("second", Some("2")) => Ok(Some(format!("{:02}", ms / 1000 % 60))),
                _ => refuse(),
            };
        }
        Value::Time(0) => {
            // `<Hours,2>`: TU_Time_Format_CodeNames; `<Hour,2>`, `<Hour>`, `<Minute,2>`, `<Second,2>`: corpus:"LT FM Date Time"/Format_Time_0T_2.
            return match (lname.as_str(), width) {
                ("hours" | "hour", Some("2")) => Ok(Some(" 0".into())),
                ("hour", None) => Ok(Some("0".into())),
                ("minute" | "second", Some("2")) => Ok(Some("00".into())),
                _ => refuse(),
            };
        }
        Value::Time(t) => t - 1,
        _ => return Ok(None),
    };
    let hour = ms / 3_600_000;
    let part = match (lname.as_str(), width) {
        ("hours", None | Some("0")) | ("hour" | "ho" | "h", None) => hour.to_string(),
        ("hours", Some(w @ ("1" | "2" | "3"))) => {
            let w: usize = w.parse().unwrap_or(2);
            let h = hour.to_string();
            if h.len() > w { "*".repeat(w) } else { format!("{h:>w$}") }
        }
        ("minute" | "min", None) => (ms / 60_000 % 60).to_string(),
        ("second" | "sec", None) => (ms / 1000 % 60).to_string(),
        ("thou", None) => (ms % 1000).to_string(),
        // `<Hour,2>` pads with a blank as `<Hours,2>` does; `<Minute,2>` and `<Second,2>` are two digits (corpus:"LT FM Date Time"/Format_Time_123456T_2,
        // corpus:"LT FM Date Time"/Format_Time_000000_001T_2, corpus:"LT FM Date Time"/Format_Time_000500T_2).
        ("hour", Some("2")) => format!("{hour:>2}"),
        ("minute", Some("2")) => format!("{:02}", ms / 60_000 % 60),
        ("second", Some("2")) => format!("{:02}", ms / 1000 % 60),
        _ => return refuse(),
    };
    // Pinned by corpus:"LT DtT Format" TU_Time_Format_CodeNames (was assumption `format-time-code-names`).
    Ok(Some(part))
}

/// A Text formatted with the pinned forms of `<Text>`: `<Text>` alone is the text (text/text-methods/
/// corpus:"LT TxB TextFormatEvaluate"/FormatTextCode, text/textbuilder-bigtext/TxCLabel.al:632,639); `<Text,N>` pads a shorter text with
/// blanks to N, and a `<Filler Character,C>` right after it pads with C instead (format-evaluate/
/// corpus:"LT AX Filler Builder AutoFmt"/FillerChar_Text, corpus:"LT AX Filler Builder AutoFmt"/FillerChar_DirectFormatCalls: `ab` with `<Text,5>` is `ab   `, with `<Filler Char,0>` `ab000`, with `*` `ab***`).
/// A text longer than N, and `<Text>` with literal text or other codes, are not pinned. `Ok(None)`: no `<Text>` code.
fn text_template(t: &str, pieces: &[(bool, &str)]) -> Result<Option<String>, String> {
    let codes: Vec<&str> = pieces.iter().filter(|(c, _)| *c).map(|(_, t)| *t).collect();
    if !codes.iter().any(|c| *c == "Text" || c.starts_with("Text,")) {
        return Ok(None);
    }
    let refuse = || {
        Err(format!(
            "format string: a `<Text>` code in this form on Text '{t}' (not pinned)"
        ))
    };
    if pieces.iter().any(|(c, text)| !c && !text.is_empty()) {
        return refuse();
    }
    let filler = match codes.as_slice() {
        ["Text"] => return Ok(Some(t.to_string())),
        [_] => ' ',
        [_, f] => match f.strip_prefix("Filler Character,") {
            Some(c) if c.chars().count() == 1 => c.chars().next().unwrap_or(' '),
            _ => return refuse(),
        },
        _ => return refuse(),
    };
    let Some(width) = codes[0].strip_prefix("Text,").and_then(|w| w.parse::<usize>().ok()) else {
        return refuse();
    };
    let len = t.chars().count();
    if len > width {
        return refuse();
    }
    let mut out = t.to_string();
    out.extend(std::iter::repeat_n(filler, width - len));
    Ok(Some(out))
}

/// Whether the name of `code` is one of the codes of the Format documentation (or this module), whatever the value type.
/// What `<Year>` shows without a width: two digits for the years 1950 to 2049, four for the others, on a Date and a DateTime
/// (corpus:"DT Format Date Code Width" Date_Format_YearWindow_*, corpus branch al-runtime-rs-staging-r6963: 1900, 1949,
/// 2050, 2065, 2100 four, 1950, 1965, 1997, 2000, 2001, 2032, 2049 two; also the years 5, 999 and 9999 as `0005`: Date_Format_YearWidth_*).
/// The years pinned before agree (corpus:"PA Text Date Format"/Format_FormatStrings_Date, types/date-time/
/// Format.al:1026-1060 Y36_DateTime_Format_Hours_Year_NoWidth).
fn year_natural(y: i32) -> String {
    if (1950..=2049).contains(&y) {
        format!("{:02}", y.rem_euclid(100))
    } else {
        format!("{y:04}")
    }
}

/// `<Day,N>`, `<Month,N>`, `<Year,N>` and `<Year4,N>` of a Date or DateTime (corpus:"DT Format Date Code Width", corpus
/// branch al-runtime-rs-staging-r6963, every test; widths 0 to 6, years 5, 999, 2016 and 9999): the number the code shows
/// without a width (`<Year4>` with four digits, `<Year>` as `year_natural`) padded with zeros on the left to N characters, or N
/// stars when it has more characters than N; width 0 is the number as is. `None` for any other code, or a width that is not a
/// number from 0 to 6.
fn date_number_width(v: &Value, code: &str, date: Option<(i32, u32, u32)>) -> Option<String> {
    let (base, w) = code.split_once(',')?;
    // Widths above 6 are not measured.
    let w = w.trim().parse::<usize>().ok().filter(|w| *w <= 6)?;
    let (y, m, d) = date?;
    if !matches!(v, Value::Date(..) | Value::DateTime(_)) {
        return None;
    }
    let number = match base {
        "Day" => d.to_string(),
        "Month" => m.to_string(),
        "Year4" => format!("{y:04}"),
        "Year" => year_natural(y),
        _ => return None,
    };
    Some(if w == 0 {
        number
    } else if number.len() > w {
        "*".repeat(w)
    } else {
        format!("{number:0>w$}")
    })
}

fn is_documented_code(code: &str) -> bool {
    let name = code.split_once(',').map_or(code, |(n, _)| n);
    CODE_NAMES.contains(&name)
        || matches!(
            name,
            "Week" | "Week Year" | "Week Year4" | "Weekday" | "Text" | "Comma" | "Day Of Year" | "Era" | "Second"
        )
}

/// The ISO 8601 week number of the day `day` (day 1 is 0001-01-01, a Monday).
fn iso_week(day: i32) -> i32 {
    let thursday = day + (4 - ((day - 1).rem_euclid(7) + 1));
    let (y, _, _) = civil_from_day(thursday);
    (thursday - crate::format::day_from_civil(y, 1, 1)) / 7 + 1
}

/// The month and weekday names pinned in corpus:"LT GL Month Weekday": March and August
/// under 1030, 1036, 1044 and 1053, Friday and Tuesday under those and 1031. `weekday` counts from Monday = 0.
fn reported_name(base: &str, month: u32, weekday: i32, language: i32) -> Option<&'static str> {
    Some(match (base, language, month, weekday) {
        ("Month Text", 1030, 3, _) => "marts",
        ("Month Text", 1036 | 1044 | 1053, 3, _) => "mars",
        ("Month Text", 1030 | 1044, 8, _) => "august",
        ("Month Text", 1036, 8, _) => "août",
        ("Month Text", 1053, 8, _) => "augusti",
        ("Weekday Text", 1030 | 1044 | 1053, _, 4) => "fredag",
        ("Weekday Text", 1036, _, 4) => "vendredi",
        ("Weekday Text", 1031, _, 4) => "Freitag",
        ("Weekday Text", 1030 | 1044, _, 1) => "tirsdag",
        ("Weekday Text", 1053, _, 1) => "tisdag",
        ("Weekday Text", 1036, _, 1) => "mardi",
        ("Weekday Text", 1031, _, 1) => "Dienstag",
        _ => return None,
    })
}

/// The name `<Month Text>` or `<Weekday Text>` (`width` `None`) or `<Month Text,N>` / `<Weekday Text,N>` (`Some(N)`, before the cut)
/// shows of `v`. The names of [`reported_name`] are pinned on a plain Date, with no width and
/// with the widths 3 (a month) and 2 (a weekday) (corpus:"LT GL Month Weekday"/Months, corpus:"LT GL Month Weekday"/Weekdays); another width of these names
/// refuses, and a DateTime or a closing date takes the pinned names of [`code_name`] only.
fn date_name(
    v: &Value,
    base: &str,
    date: Option<(i32, u32, u32)>,
    day_no: Option<i32>,
    width: Option<usize>,
    ctx: &dyn FormatCtx,
) -> Result<String, String> {
    let weekday = (day_no.unwrap_or(1) - 1).rem_euclid(7);
    let reported = match v {
        Value::Date(_, false) => date.and_then(|(_, m, _)| reported_name(base, m, weekday, ctx.language())),
        _ => None,
    };
    let Some(name) = reported else {
        return code_name(base, date, day_no, ctx.language(), ctx.dutch_report_language());
    };
    let measured_width = if base == "Month Text" { 3 } else { 2 };
    if let Some(w) = width.filter(|w| *w != measured_width) {
        return Err(format!(
            "{base},{w} in the language {} (the width is not measured)",
            ctx.language()
        ));
    }
    Ok(name.to_string())
}

/// The name `<Month Text>` or `<Weekday Text>` shows.
/// `dutch`: the language 2067 was set by `CurrReport.Language` in a running report (`FormatCtx::dutch_report_language`).
fn code_name(
    base: &str,
    date: Option<(i32, u32, u32)>,
    day_no: Option<i32>,
    language: i32,
    dutch: bool,
) -> Result<String, String> {
    // The month names follow `GlobalLanguage`: German is pinned (corpus:"LT PlT Session":
    // GlobalLanguage_SetAndRestore, `März`); Dutch only as a report's language (below); another language is not.
    if !(matches!(language, 1033 | 1031) || language == 2067 && dutch) {
        return Err(format!("{base} in the language {language} (not pinned)"));
    }
    let weekday = (day_no.unwrap_or(1) - 1).rem_euclid(7);
    Ok(match (base, date) {
        // Dutch (Belgium): December `december` and Wednesday `woensdag` are pinned (reports/runtime/
        // corpus:"LT RLN Tests"/RLN_SaveAsVariable_Language2067 `mw=december woensdag`); the other months and days are not.
        ("Month Text", Some((_, 12, _))) if language == 2067 => "december".to_string(),
        ("Weekday Text", Some(_)) if language == 2067 && weekday == 2 => "woensdag".to_string(),
        (_, Some((_, m, _))) if language == 2067 => {
            return Err(format!(
                "{base} in the language {language} for month {m}, weekday {} (not pinned)",
                weekday + 1
            ));
        }
        ("Month Text", Some((_, m, _))) if language == 1031 => MONTHS_DE[m as usize - 1].to_string(),
        // German weekday names: Monday `Montag` and Thursday `Donnerstag` are pinned (format-evaluate/
        // corpus:"LT P144 Date Text Width"/P144_TextCodes_German); the other days are not.
        (_, Some(_)) if language == 1031 => match weekday {
            0 => "Montag".to_string(),
            3 => "Donnerstag".to_string(),
            _ => {
                return Err(format!(
                    "{base} in the language {language} for weekday {} (not pinned)",
                    weekday + 1
                ));
            }
        },
        ("Month Text", Some((_, m, _))) => MONTHS[m as usize - 1].to_string(),
        (_, Some(_)) => WEEKDAYS[weekday as usize].to_string(),
        _ => String::new(),
    })
}

#[cfg(test)]
mod tests {
    use crate::format::day_from_civil;
    use crate::native::Signal;
    use crate::native::tests::{call, t};
    use crate::value::Value;

    fn fmt(v: Value, template: &str) -> Result<Value, Signal> {
        call("System.Format#2", vec![v, Value::Integer(0), t(template)])
    }

    /// `<Number>` on an Option rests on `option-enum-number-format` only when the whole string is served: `<Number> <Text>` on
    /// an Enum and a negative length refuse without it (neighbor app sshadows-t1-option-text, `NOT Refused`).
    #[test]
    fn option_number_refused_string_carries_no_assumption() {
        use crate::assumptions::{Assumption, take_hits};
        let members: std::sync::Arc<[String]> = vec![" ".to_string(), "Open".into(), "Closed".into()].into();
        let option = Value::Option(2, members);
        take_hits();
        assert!(
            call(
                "System.Format#2",
                vec![option.clone(), Value::Integer(-5), t("<Number>")]
            )
            .is_err()
        );
        assert!(!take_hits().contains(&Assumption::OptionEnumNumberFormat));
        assert!(fmt(option, "<Number>").is_ok());
        assert!(take_hits().contains(&Assumption::OptionEnumNumberFormat));
    }

    /// Corpus master (corpus PR 886) corpus:"LT Y7 Format Prec 0:3 Comma".
    #[test]
    fn precision_0_3_with_comma_dot() {
        use rust_decimal::Decimal;
        use std::str::FromStr;
        let cases: &[(&str, &[(&str, &str)])] = &[
            (
                "<Precision,0:3><Sign><Integer><Decimals><Comma,.>",
                &[
                    ("1234", "1234"),
                    ("1234.56789", "1234.568"),
                    ("0.0005", "0.001"),
                    ("0.0004", "0"),
                    ("-0.0004", "-0"),
                    ("-1234.5", "-1234.5"),
                ],
            ),
            (
                "<Precision,0:3><Sign><Integer Thousand><Decimals><Comma,.>",
                &[
                    ("1234.5", "1,234.5"),
                    ("-1234.5", "-1,234.5"),
                    ("1234567.125", "1,234,567.125"),
                    ("-0.0004", "-0"),
                ],
            ),
            (
                "<Precision,0:3><Integer><Decimals><Comma,.>",
                &[("-1234.5", "1234.5"), ("-0.0004", "0"), ("0.1", "0.1")],
            ),
            (
                "<Comma,.><Precision,0:3><Sign><Integer><Decimals>",
                &[("1234.56789", "1234.568"), ("-0.0004", "-0"), ("0", "0")],
            ),
        ];
        for (template, values) in cases {
            for (v, want) in values.iter() {
                match fmt(Value::Decimal(Decimal::from_str(v).unwrap()), template) {
                    Ok(Value::Text(got)) => assert_eq!(got.as_str(), *want, "{template} {v}"),
                    other => panic!("{template} {v}: {other:?}"),
                }
            }
        }
    }

    // corpus:"LT FCM Tests" Format_SignIntegerDecimalsWidth3Comma_Lang1033,
    // _Lang2055 and _Lang1031 (BC 27, 28, 29): Format(Value, 0, '<Sign><Integer><Decimals,3><Comma,.>').
    #[test]
    fn decimal_sign_integer_decimals_width_three_comma_dot() {
        struct Context(i32);
        impl crate::format::FormatCtx for Context {
            fn enum_name(&self, _: u32, _: i32) -> String {
                unreachable!()
            }
            fn language(&self) -> i32 {
                self.0
            }
        }
        let cases = [
            ("0", "0.00"),
            ("-0", "0.00"),
            ("1234", "1234.00"),
            ("-1234", "-1234.00"),
            ("0.5", "0.50"),
            ("-0.5", "-0.50"),
            ("1234.5", "1234.50"),
            ("-1234.5", "-1234.50"),
            ("0.005", "0***"),
            ("-0.005", "-0***"),
            ("1.234", "1***"),
            ("-1.234", "-1***"),
            ("1.235", "1***"),
            ("1.995", "1***"),
            ("99999", "99999.00"),
            ("-99999", "-99999.00"),
            ("1.2300", "1.23"),
            ("999999999999999.99", "999999999999999.99"),
        ];
        for language in [1033, 2055, 1031] {
            for (input, expected) in cases {
                assert_eq!(
                    super::format_with_string(
                        &Value::Decimal(input.parse().unwrap()),
                        0,
                        "<Sign><Integer><Decimals,3><Comma,.>",
                        &Context(language),
                    ),
                    Ok(expected.to_string()),
                    "language {language}, Decimal {input}",
                );
            }
        }
        assert_eq!(
            text(fmt(
                Value::Decimal("1234.5".parse().unwrap()),
                "<Sign><Integer><Decimals,3><Comma,.>"
            )),
            "1234.50"
        );
    }

    // Only Length 0 is pinned (corpus:"LT FCM Tests" Format_SignIntegerDecimalsWidth3Comma_*); a nonzero Length is refused.
    #[test]
    fn decimal_sign_integer_decimals_width_three_comma_dot_with_length_is_refused() {
        struct Context;
        impl crate::format::FormatCtx for Context {
            fn enum_name(&self, _: u32, _: i32) -> String {
                unreachable!()
            }
            fn language(&self) -> i32 {
                1033
            }
        }
        for length in [3, 10, -10] {
            let result = super::format_with_string(
                &Value::Decimal("1234.5".parse().unwrap()),
                length,
                "<Sign><Integer><Decimals,3><Comma,.>",
                &Context,
            );
            assert!(
                result.as_ref().is_err_and(|e| e.contains("<Comma")),
                "length {length}: {result:?}"
            );
        }
    }

    // Microsoft's Remittance Advice and Finance Charge Memo reports: Format(Amount, 0, AutoFormat.ResolveAutoFormat(.., 'GBP')) =
    // `<C,GBP><Precision,2:2><Standard Format,0>` (28 Tests-ERM tests raised the invalid-format error).
    #[test]
    fn the_currency_prefix_of_an_auto_format_string_writes_nothing() {
        let out = fmt(
            Value::Decimal(rust_decimal::Decimal::new(12345, 2)),
            "<C,GBP><Precision,2:2><Standard Format,0>",
        );
        assert!(
            matches!(out, Ok(Value::Text(ref s)) if s.as_str() == "123.45"),
            "{out:?}"
        );
    }
    fn text(r: Result<Value, Signal>) -> String {
        match r {
            Ok(Value::Text(s)) => s.to_string(),
            other => panic!("{other:?}"),
        }
    }

    /// Microsoft's code writes `<sign><integer>` and `<precision, 2:2><standard format,0>%`: codes in any case, blanks
    /// after the comma. Not pinned by a corpus test (assumption `format-code-spelling`, docs/probes-needed.md).
    #[test]
    fn codes_are_read_in_any_case_and_with_blanks_after_the_comma() {
        assert_eq!(text(fmt(Value::Integer(-5), "<sign><integer>")), "-5");
        assert_eq!(text(fmt(Value::Integer(5), "<SIGN><INTEGER>")), "5");
        assert_eq!(text(fmt(Value::Integer(10), "<integer, 4>")), "  10");
        assert_eq!(
            text(fmt(
                Value::Decimal("0.5".parse().unwrap()),
                "<precision, 2:2><standard format,0>%"
            )),
            text(fmt(
                Value::Decimal("0.5".parse().unwrap()),
                "<Precision,2:2><Standard Format,0>%"
            ))
        );
    }

    #[test]
    fn standard_format_code() {
        // corpus:"Test Format Boolean Contracts"/Format_True_StandardFormat2_Returns1, corpus:"Test Format Boolean Contracts"/Format_False_StandardFormat2_Returns0.
        assert_eq!(text(fmt(Value::Boolean(true), "<Standard Format,2>")), "1");
        assert_eq!(text(fmt(Value::Boolean(false), "<Standard Format,2>")), "0");
    }

    #[test]
    fn text_codes_with_a_width() {
        let day = day_from_civil(2024, 3, 5);
        assert_eq!(text(fmt(Value::Date(day, false), "<Month Text,3>")), "Mar");
        assert_eq!(text(fmt(Value::Date(day, false), "<Month Text,10>")), "March     ");
        assert_eq!(text(fmt(Value::Date(day, false), "<Weekday Text,3>")), "Tue");
    }

    #[test]
    fn integer_code() {
        // corpus:"Test Json Xml Deep Contracts"/JsonObject_EscapeChars_RoundTrip.
        assert_eq!(text(fmt(Value::Integer(10), "<Integer>")), "10");
    }

    #[test]
    fn date_and_time_codes() {
        // corpus:page:"ALT Temporal Globals".
        let day = day_from_civil(2024, 3, 7);
        assert_eq!(
            text(fmt(Value::Date(day, false), "<Year4>-<Month,2>-<Day,2>")),
            "2024-03-07"
        );
        let dt = Value::DateTime((i64::from(day) - 1) * 86_400_000 + (14 * 3600 + 30 * 60 + 5) * 1000 + 1);
        assert_eq!(
            text(fmt(dt, "<Year4>-<Month,2>-<Day,2> <Hours24,2>:<Minutes,2>:<Seconds,2>")),
            "2024-03-07 14:30:05"
        );
        let time = Value::Time((14 * 3600 + 30 * 60) * 1000 + 1);
        assert_eq!(text(fmt(time, "<Hours24,2>:<Minutes,2>:<Seconds,2>")), "14:30:00");
    }

    #[test]
    fn integer_thousand_with_a_width_shows_stars_when_the_number_does_not_fit() {
        // text/TestProbeTextDateFormatContracts.al:Format_StringCodes, `integer_thousand_width_3` and `_10`.
        assert_eq!(text(fmt(Value::Integer(1234567), "<Integer Thousand,3>")), "***");
        assert_eq!(
            text(fmt(Value::Integer(1234567), "<Integer Thousand,10>")),
            " 1,234,567"
        );
    }

    #[test]
    fn other_codes_and_values_are_refused() {
        let day = Value::Date(day_from_civil(2024, 3, 7), false);
        for (v, f) in [
            (day.clone(), "<Seconds,2>"),
            (day.clone(), "<Day,7>"),
            (day.clone(), "<Year4"),
            // Widths no corpus test pins (corpus:"LT AJ Scalars"/ObserveFiller, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnDateTime, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnDate_1, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnDate_2, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnTime_1, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnTime_3, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnTime_2 and corpus:"DT Format Date Code Width" pin 0 to 6 for the date numbers, 5 and 4
            // for the hours).
            (day.clone(), "<Hours24,2>"),
            (day.clone(), "<Hours12,5>"),
            (day.clone(), "<Month,7>"),
            (day.clone(), "<Filler Character,x><Day,4>"),
            (Value::DateTime(1), "<Year,7>"),
            (Value::DateTime(1), "<Hours24,4>"),
            (Value::DateTime(1), "<Minutes,4>"),
            (Value::Time(1), "<Hours24,3>"),
            (Value::Time(1), "<Hours12,5>"),
            (Value::Time(1), "<Day,3>"),
            (Value::Integer(1), "<Standard Format,x>"),
        ] {
            assert!(matches!(fmt(v, f), Err(Signal::Unsupported(_))), "{f}");
        }
    }

    #[test]
    fn the_picture_codes_the_probe_pins() {
        // corpus:"Probe Date Round Format"/Format_PictureCodes.
        let day = Value::Date(day_from_civil(2024, 3, 5), false);
        assert_eq!(text(fmt(day.clone(), "<Day>/<Month>/<Year>")), "5/3/24");
        assert_eq!(text(fmt(day.clone(), "<Month Text> <Day> <Year4>")), "March 5 2024");
        assert_eq!(text(fmt(day.clone(), "<Weekday Text>")), "Tuesday");
        assert_eq!(text(fmt(day, "<Closing><Day,2>")), "05");
        let time = Value::Time(52_205_001);
        assert_eq!(text(fmt(time, "<Hours12,2>:<Minutes,2> <AM/PM>")), " 2:30 PM");
        let dec = |s: &str| Value::Decimal(s.parse().unwrap());
        assert_eq!(text(fmt(dec("1234.5"), "<Integer Thousand><Decimals,3>")), "1,234.50");
        assert_eq!(text(fmt(Value::Integer(5), "<Integer,4><Filler Character,0>")), "0005");
        // Microsoft's Data Exchange tests (GetNodeID) write the code as `Filler Char`.
        assert_eq!(text(fmt(Value::Integer(5), "<Integer,4><Filler Char,0>")), "0005");
        assert_eq!(
            text(fmt(dec("1234.567"), "<Precision,2:2><Standard Format,0>")),
            "1,234.57"
        );
        assert_eq!(text(fmt(Value::Integer(-5), "<Sign><Integer>")), "-5");
        assert_eq!(text(fmt(Value::Integer(5), "<Sign,1><Integer>")), " 5");
        // text/TestProbeTextDateFormatContracts.al:Format_StringCodes, `sign_pos_dec`.
        assert_eq!(
            text(fmt(Value::Decimal("5.5".parse().unwrap()), "<Sign><Integer><Decimals>")),
            "5.5"
        );
    }

    /// No probe measures an Integer shorter than a positive length under `<Integer,3>`: refused through the builtin (al-runner
    /// issue 8389, owner `format::length::with_format_string`). Under `<Integer>` it runs: corpus PR 1505, issue 8652.
    #[test]
    fn length_under_an_unmeasured_format_string_of_an_integer_refuses() {
        let r = call(
            "System.Format#2",
            vec![Value::Integer(10), Value::Integer(5), t("<Integer,3>")],
        );
        assert!(matches!(r, Err(Signal::Unsupported(_))), "{r:?}");
    }
    // Mutation-testing additions (docs/status.md debt).

    #[test]
    fn the_last_millisecond_of_a_day_stays_in_that_day() {
        let day = day_from_civil(2024, 3, 7);
        let last = (i64::from(day) - 1) * 86_400_000 + 86_399_999 + 1;
        assert_eq!(
            text(fmt(
                Value::DateTime(last),
                "<Year4>-<Month,2>-<Day,2> <Hours24,2>:<Minutes,2>:<Seconds,2>"
            )),
            "2024-03-07 23:59:59"
        );
        // The first millisecond of the day is 00:00:00.
        let first = (i64::from(day) - 1) * 86_400_000 + 1;
        assert_eq!(
            text(fmt(
                Value::DateTime(first),
                "<Day,2> <Hours24,2>:<Minutes,2>:<Seconds,2>"
            )),
            "07 00:00:00"
        );
        assert_eq!(
            text(fmt(Value::Time(86_399_999 + 1), "<Hours24,2>:<Minutes,2>:<Seconds,2>")),
            "23:59:59"
        );
        assert_eq!(
            text(fmt(Value::Time(1), "<Hours24,2>:<Minutes,2>:<Seconds,2>")),
            // corpus:"LT Variant Time Enum"/Format_Time_Hours24AndMinutes: midnight of a Time is ` 0`.
            " 0:00:00"
        );
    }

    #[test]
    fn an_undefined_datetime_or_date_formats_empty_and_an_undefined_time_as_midnight() {
        // corpus:"LT DtT Format"/QR_DateTime_Format_StampStrings_Undefined, QR_Date_Format_StampStrings `z*`,
        // QR_Time_Format_StampStrings `z*`.
        assert_eq!(
            text(fmt(Value::DateTime(0), "<Year4>-<Month,2>-<Day,2>T<Hours24,2>")),
            ""
        );
        assert_eq!(
            text(fmt(Value::Date(0, false), "<DAY>. <MONTH text> <YEAR4> <Week>")),
            ""
        );
        assert_eq!(
            text(fmt(Value::Time(0), "<Hours24,2>-<Minutes,2>-<Seconds,2>")),
            " 0-00-00"
        );
        assert_eq!(
            text(fmt(
                Value::Time(0),
                "<Hours12,2><Filler Character,0>:<Minutes,2> <AM/PM>"
            )),
            "12:00 AM"
        );
        // `<Thousands>` on 0DT writes nothing (types/date-time/Format.al:1293 `0DT thousands`, corpus
        // master 3eb812ed). Codes the corpus does not pin on an undefined value stay refused.
        assert_eq!(text(fmt(Value::DateTime(0), "<Thousands>")), "");
        // `<Thousands>` on 0T is `0` (corpus:"LT FM Date Time"/Format_Time_0T_1), `<Closing>` on 0D the empty text
        // (corpus:"LT P144 Date Text Width" Format_UndefinedDate_SingleCodes `z_closing`).
        assert_eq!(text(fmt(Value::Time(0), "<Thousands>")), "0");
        assert_eq!(text(fmt(Value::Date(0, false), "<Closing>")), "");
    }

    // corpus:"LT DtT Format"/QR_DateTime_Format_StampStrings_Morning, corpus:"LT DtT Format"/QR_DateTime_Format_StampStrings_Afternoon, QR_Time_Format_StampStrings,
    // QR_Date_Format_StampStrings.
    #[test]
    fn stamp_strings() {
        let day = day_from_civil(2024, 3, 5);
        let dt = Value::DateTime((i64::from(day) - 1) * 86_400_000 + ((9 * 60 + 7) * 60 + 2) * 1000 + 123 + 1);
        assert_eq!(
            text(fmt(
                dt.clone(),
                "<Year4><Month,2><Day,2><Hours24,2><Filler Character,0><Minutes,2><Seconds,2>"
            )),
            "20240305090702"
        );
        assert_eq!(text(fmt(dt.clone(), "<Seconds,2><Second dec>")), "02.123");
        let even = Value::DateTime((i64::from(day) - 1) * 86_400_000 + ((13 * 60 + 45) * 60 + 6) * 1000 + 1);
        assert_eq!(text(fmt(even.clone(), "<Second dec>")), "");
        assert_eq!(text(fmt(even, "<Thousands>")), "0");
        let time = Value::Time(((9 * 60 + 7) * 60 + 2) * 1000 + 123 + 1);
        assert_eq!(
            text(fmt(time.clone(), "<Hours24,2>-<Minutes,2>-<Seconds,2>")),
            " 9-07-02"
        );
        assert_eq!(
            text(fmt(time.clone(), "<Hours24,2><Filler Character,0><Minutes,2>")),
            "0907"
        );
        assert_eq!(
            text(fmt(time, "<Hours12,2><Filler Character,0>:<Minutes,2> <AM/PM>")),
            "09:07 AM"
        );
        assert_eq!(text(fmt(Value::Date(day, false), "<Week>")), "10");
        // A filler after a code nothing pins it with stays refused.
        assert!(matches!(
            fmt(dt, "<Hours12,2><Filler Character,0>"),
            Err(Signal::Unsupported(_))
        ));
    }
    // corpus:"LT FmtWeek Iso" and corpus:"LT DtT DateFuncs"/Date_Parts (`<Week>`, `<Weekday>`),
    // corpus:"LT Quarter Duration"/FormatDate_Quarter_EachQuarter, corpus:"LT Quarter Duration"/FormatDate_Quarter_QuarterEdges, corpus:"LT Quarter Duration"/FormatDate_QuarterSlashYear4_EachQuarter, corpus:"LT Quarter Duration"/FormatDate_Quarter_WithOtherTokens (`<Quarter>`).
    #[test]
    fn week_weekday_and_quarter_codes() {
        let d = |y, m, dd| Value::Date(day_from_civil(y, m, dd), false);
        assert_eq!(text(fmt(d(2021, 1, 4), "<Week>")), "1");
        assert_eq!(text(fmt(d(2021, 1, 4), "<Week,2>")), "01");
        assert_eq!(text(fmt(d(2020, 12, 31), "<Week,2>")), "53");
        assert_eq!(text(fmt(d(2021, 1, 3), "<Week>.<Year4>")), "53.2021");
        assert_eq!(text(fmt(d(2024, 12, 30), "<Week>.<Year4>")), "1.2024");
        assert_eq!(text(fmt(d(2026, 1, 1), "<Week> <Day> <Month>")), "1 1 1");
        assert_eq!(text(fmt(d(2021, 1, 3), "<Week>-<Weekday>")), "53-7");
        assert_eq!(text(fmt(d(2024, 1, 17), "<Weekday>")), "3");
        assert_eq!(text(fmt(d(2024, 1, 17), "<Week>")), "3");
        // corpus:"LT Y70 Probes"/FormatCode_WeekIsIso, corpus:"LT Y70 Probes"/EvaluateTime_DigitForms: every week and weekday follows the ISO rule, with no flag.
        use crate::assumptions::take_hits;
        take_hits();
        assert_eq!(text(fmt(d(2022, 2, 14), "<Week>")), "7");
        assert_eq!(text(fmt(d(2022, 2, 14), "<Weekday>")), "1");
        assert_eq!(text(fmt(d(2022, 3, 7), "<Week,2>")), "10");
        assert!(take_hits().is_empty());
        assert_eq!(text(fmt(d(2026, 5, 15), "<Quarter>/<Year>")), "2/26");
        assert_eq!(text(fmt(d(2026, 5, 15), "<quarter>")), "2");
        assert_eq!(text(fmt(d(2026, 5, 15), "<Quarter><Quarter>")), "22");
        assert_eq!(text(fmt(d(2026, 3, 31), "<Quarter>")), "1");
        assert_eq!(text(fmt(Value::Date(0, false), "<Quarter>")), "");
        assert_eq!(
            text(fmt(Value::Date(day_from_civil(2026, 12, 31), true), "<Quarter>")),
            "4"
        );
    }

    // corpus:"LT TxB TextFormatEvaluate"/FormatTextCode; text/textbuilder-bigtext/TxCLabel.al:632,639;
    // corpus:"LT AX Filler Builder AutoFmt"/FillerChar_Text, corpus:"LT AX Filler Builder AutoFmt"/FillerChar_DirectFormatCalls.
    #[test]
    fn text_code_on_a_text() {
        assert_eq!(text(fmt(t("a b"), "<Text>")), "a b");
        assert_eq!(text(fmt(t("ab"), "<Text,5>")), "ab   ");
        assert_eq!(text(fmt(t("ab"), "<Text,5><Filler Character,0>")), "ab000");
        assert_eq!(text(fmt(t("ab"), "<Text,5><Filler Character,*>")), "ab***");
        // A longer text is cut (corpus:"LT FM Text"/Format_Text_Hello_World_1 `Hello World` with `<Text,10>` is `Hello Worl`).
        assert_eq!(text(fmt(t("abcdefg"), "<Text,5>")), "abcde");
    }
    // corpus:"LT Y70 Probes"/FormatCode_FillerChar, corpus:"LT Y70 Probes"/FormatCode_FillerCharPrefixes: any leading part of `Filler Character` names it, in any case; a longer
    // name, or a blank after the comma of a short spelling, is invalid.
    #[test]
    fn short_spellings_of_filler_character() {
        let int = || Value::Integer(5);
        for ok in [
            "<Integer,4><Filler Char,0>",
            "<Integer,4><Filler char,0>",
            "<Integer,4><Filler,0>",
            "<Integer,4><Filler C,0>",
            "<Integer,4><Filler Cha,0>",
            "<Integer,4><Fil,0>",
            "<Integer,4><F,0>",
            "<Int,4><Filler Char,0>",
            "<integer,4><filler char,0>",
        ] {
            assert_eq!(text(fmt(int(), ok)), "0005", "{ok}");
        }
        assert_eq!(text(fmt(int(), "<Integer,4><Filler Char,#>")), "###5");
        assert_eq!(text(fmt(int(), "<Integer,6><Filler Char,z>")), "zzzzz5");
        assert_eq!(text(fmt(Value::Text("ab".into()), "<Text,6><Filler Char,.>")), "ab....");
        for bad in [
            "<Integer,4><Filler Charx,0>",
            "<Integer,4><Filler Characters,0>",
            "<Integer,4><Filler Char, 0>",
        ] {
            assert!(
                matches!(fmt(int(), bad), Err(Signal::Error(ref e)) if e.code == "InvalidFormatString"),
                "{bad}"
            );
        }
    }
    // types/date-time/Format.al:134-199 (`<Day,3>`, `<Day Text>`, `<Foo>`), :412-445 (`<Foo>` on a DateTime), :473,499 and
    // corpus:"LT DurSum Typed"/Sum_FormatWithFormatString (codes on a Duration).
    #[test]
    fn day_width_three_and_invalid_codes_on_dates_and_durations() {
        let d = Value::Date(day_from_civil(2024, 3, 5), false);
        assert_eq!(text(fmt(d.clone(), "<Day,3>")), "005");
        for bad in ["<Day Text>", "<Foo>"] {
            assert!(
                matches!(fmt(d.clone(), bad), Err(Signal::Error(ref e)) if e.code == "InvalidFormatString"),
                "{bad}"
            );
        }
        assert!(
            matches!(fmt(Value::DateTime(1), "<Foo>"), Err(Signal::Error(ref e)) if e.code == "InvalidFormatString")
        );
        for bad in ["<Integer Thousand>", "<Hours24,2>:<Minutes,2>"] {
            let r = fmt(Value::Duration(5_400_000), bad);
            assert!(
                matches!(r, Err(Signal::Error(ref e)) if e.code == "InvalidFormatString"),
                "{bad}"
            );
        }
    }
    // Writer TU's branch al-runtime-rs-staging-tu, corpus:"LT DtT Format" TU_Time_Format_CodeNames: code names on a Time.
    #[test]
    fn time_code_names_of_writer_tu() {
        let tm = |h: i64, m: i64, s: i64, ms: i64| Value::Time((h * 3600 + m * 60 + s) * 1000 + ms + 1);
        let f = |v: Value, len: i32, template: &str| call("System.Format#2", vec![v, Value::Integer(len), t(template)]);
        let a = tm(9, 5, 3, 7);
        let b = tm(13, 45, 6, 78);
        for (v, len, template, want) in [
            (a.clone(), 0, "<Hours>", "9"),
            (b.clone(), 0, "<Hours>", "13"),
            (a.clone(), 8, "<Hours>", "       9"),
            (a.clone(), 0, "<Hours,2>", " 9"),
            (b.clone(), 0, "<Hours,2>", "13"),
            (a.clone(), 0, "<Hours,1>", "9"),
            (b.clone(), 0, "<Hours,1>", "*"),
            (b.clone(), 0, "<Hours,3>", " 13"),
            (a.clone(), 0, "<Hours,0>", "9"),
            (a.clone(), 0, "<hours,2>", " 9"),
            (a.clone(), 0, "<HOURS,2>", " 9"),
            (a.clone(), 0, "<Hours,2>:<Minutes,2>:<Seconds,2>", " 9:05:03"),
            (a.clone(), 8, "<Hours,2>:<Minutes,2>:<Seconds,2>", " 9:05:03"),
            (b.clone(), 0, "<Hours,2>:<Minutes,2>:<Seconds,2>", "13:45:06"),
            (
                a.clone(),
                8,
                "<Hours24,2>:<Minutes,2>:<Seconds,2>.<Thousands,3>",
                " 9:05:03",
            ),
            (tm(9, 5, 3, 0), 5, "<Hours24,2>:<Minutes,2>:<Seconds,2>", " 9:05"),
            (Value::Time(0), 8, "<Hours,2>:<Minutes,2>:<Seconds,2>", " 0:00:00"),
            (tm(0, 0, 0, 0), 8, "<Hours,2>:<Minutes,2>:<Seconds,2>", " 0:00:00"),
            (b.clone(), 0, "<Hour>", "13"),
            (a.clone(), 0, "<Minute>", "5"),
            (b.clone(), 0, "<Second>", "6"),
            (a.clone(), 0, "<Ho>", "9"),
            (a.clone(), 0, "<H>", "9"),
            (a.clone(), 0, "<Min>", "5"),
            (a.clone(), 0, "<Sec>", "3"),
            (a.clone(), 0, "<Thou>", "7"),
            (a.clone(), 8, "<AM/PM>", "      AM"),
        ] {
            assert_eq!(text(f(v, len, template)), want, "{template} {len}");
        }
        let dt = Value::DateTime(1 + (9 * 3600 + 5 * 60 + 3) * 1000);
        assert_eq!(text(f(dt.clone(), 0, "<Hours,2>")), "09");
        assert_eq!(text(f(dt, 0, "<Hours,2>:<Minutes,2>:<Seconds,2>")), "09:05:03");
        for bad in ["<Hourz>", "<Hours24x,2>", "<Hours 24>"] {
            assert!(
                matches!(f(a.clone(), 0, bad), Err(Signal::Error(ref e)) if e.code == "InvalidFormatString"),
                "{bad}"
            );
        }
        // Not pinned: other widths of the short names, other unknown names, the short names on a DateTime.
        for refused in ["<Hours,4>", "<Min,2>", "<Hourzz>", "<Mi>"] {
            assert!(
                matches!(f(a.clone(), 0, refused), Err(Signal::Unsupported(_))),
                "{refused}"
            );
        }
    }
    // corpus:"LT AJ Scalars"/ObserveFiller, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnDateTime, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnDate_1, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnDate_2, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnTime_1, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnTime_3, corpus:"LT AJ Scalars"/Format_FillerCharacter_OnTime_2 (Format_FillerCharacter_On*): widths and fillers on a Date, a DateTime and a Time.
    #[test]
    fn widths_and_fillers_on_dates_datetimes_and_times() {
        let day = day_from_civil(2024, 3, 5);
        let clock = ((9 * 60 + 7) * 60 + 2) * 1000 + 123;
        let dt = Value::DateTime(i64::from(day - 1) * 86_400_000 + clock + 1);
        let d = Value::Date(day, false);
        let tm = Value::Time(clock + 1);
        let invalid =
            |r: Result<Value, Signal>| matches!(r, Err(Signal::Error(ref e)) if e.code == "InvalidFormatString");
        for v in [dt.clone(), d.clone()] {
            assert_eq!(text(fmt(v.clone(), "<Filler Character,0><Day,4>")), "0005");
            assert_eq!(text(fmt(v.clone(), "<Day,4><Filler Character,0>")), "0005");
            assert_eq!(
                text(fmt(v.clone(), "<Filler Character,0><Day,2><Month,4><Year4>")),
                "0500032024"
            );
            assert_eq!(text(fmt(v.clone(), "<Filler Character,#><Day,4>")), "0005");
            assert_eq!(text(fmt(v.clone(), "<Day,4><Filler Character,0><Month,4>")), "00050003");
        }
        assert_eq!(
            text(fmt(dt.clone(), "<Filler Character,0><Hours24,5><Minutes,5>")),
            "0000900007"
        );
        assert_eq!(text(fmt(dt.clone(), "<Filler Character,*><Hours12,4>")), "0009");
        assert!(invalid(fmt(d.clone(), "<Filler Character,0><Hours24,5><Minutes,5>")));
        assert!(invalid(fmt(d.clone(), "<Filler Character,*><Hours12,4>")));
        for f in [
            "<Filler Character,0><Day,4>",
            "<Day,4><Filler Character,0>",
            "<Filler Character,#><Day,4>",
        ] {
            assert!(invalid(fmt(tm.clone(), f)), "{f}");
        }
        assert!(invalid(fmt(tm.clone(), "<Day,4><Filler Character,0><Month,4>")));
        assert!(invalid(fmt(tm.clone(), "<Filler Character,0><Day,2><Month,4><Year4>")));
        assert_eq!(
            text(fmt(tm.clone(), "<Filler Character,0><Hours24,5><Minutes,5>")),
            "    900007"
        );
        assert_eq!(text(fmt(tm.clone(), "<Filler Character,*><Hours12,4>")), "   9");
    }
    // corpus:"LT Variant Time Enum"/Format_Time_Hours24AndMinutes; corpus:"LT ScT Fmt Integer"/Byte_Format.
    #[test]
    fn hours_and_minutes_of_a_time_and_codes_on_a_byte() {
        let at = |h: i64, m: i64| Value::Time((h * 60 + m) * 60_000 + 1);
        assert_eq!(text(fmt(at(0, 0), "<Hours24,2>")), " 0");
        assert_eq!(text(fmt(at(12, 0), "<Minutes>")), "0");
        assert_eq!(text(fmt(at(12, 5), "<Minutes>")), "5");
        assert_eq!(text(fmt(at(12, 10), "<Minutes>")), "10");
        let r = fmt(Value::Byte(152), "<Integer,6><Filler Character,0>");
        assert!(
            matches!(r, Err(Signal::Error(ref e)) if e.code == "InvalidFormatString"),
            "{r:?}"
        );
    }
    // types/date-time/Format.al:938-1060 (Y36_DateTime_Format_*): codes without a width on a DateTime are not padded.
    #[test]
    fn clock_codes_without_a_width_on_a_datetime() {
        let at = |y: i32, mo: u32, d: u32, h: i64, mi: i64, s: i64, ms: i64| {
            let day = day_from_civil(y, mo, d);
            Value::DateTime(i64::from(day - 1) * 86_400_000 + ((h * 60 + mi) * 60 + s) * 1000 + ms + 1)
        };
        assert_eq!(text(fmt(at(2026, 3, 5, 12, 0, 0, 0), "<Minutes>")), "0");
        assert_eq!(text(fmt(at(2026, 3, 5, 12, 9, 0, 0), "<Minutes>")), "9");
        assert_eq!(text(fmt(at(2026, 3, 5, 9, 7, 2, 123), "<Minutes>")), "7");
        assert_eq!(text(fmt(at(2026, 3, 5, 12, 0, 5, 500), "<Seconds>")), "5");
        assert_eq!(text(fmt(at(2026, 3, 5, 12, 0, 0, 5), "<Thousands>")), "5");
        let stamp = "<Year><Month,2><Day,2><Hours24><Minutes><Seconds>";
        assert_eq!(text(fmt(at(2026, 3, 5, 9, 7, 2, 0), stamp)), "260305972");
        assert_eq!(text(fmt(at(2026, 1, 1, 0, 0, 0, 0), stamp)), "260101000");
        assert_eq!(
            text(fmt(at(2026, 3, 5, 9, 7, 2, 0), &format!("A0SM-A{stamp}"))),
            "A0SM-A260305972"
        );
        assert_eq!(
            text(fmt(at(2026, 3, 5, 9, 7, 2, 78), &format!("Z{stamp}<Thousands>"))),
            "Z26030597278"
        );
        assert_eq!(text(fmt(at(2031, 3, 5, 12, 0, 0, 0), "<Year>")), "31");
        assert_eq!(text(fmt(at(1998, 3, 5, 12, 0, 0, 0), "<Year>")), "98");
        assert_eq!(text(fmt(at(2099, 3, 5, 12, 0, 0, 0), "<Year>")), "2099");
    }
    // corpus:"LT P144 Date Text Width"/P144_TextCodes_German: German weekday names.
    #[test]
    fn german_weekday_names_that_are_pinned() {
        use super::code_name;
        let mon = day_from_civil(2027, 3, 15);
        let tue = mon + 1;
        assert_eq!(
            code_name("Weekday Text", Some((2027, 3, 15)), Some(mon), 1031, false).unwrap(),
            "Montag"
        );
        assert_eq!(
            code_name("Weekday Text", Some((2027, 3, 18)), Some(mon + 3), 1031, false).unwrap(),
            "Donnerstag"
        );
        assert!(code_name("Weekday Text", Some((2027, 3, 16)), Some(tue), 1031, false).is_err());
    }
    // corpus:"LT GL Month Weekday": the German Tuesday and Friday of a plain Date; Wednesday stays refused.
    #[test]
    fn german_weekday_names_the_reporter_measured() {
        use super::reported_name;
        assert_eq!(reported_name("Weekday Text", 3, 1, 1031), Some("Dienstag"));
        assert_eq!(reported_name("Weekday Text", 3, 4, 1031), Some("Freitag"));
        assert_eq!(reported_name("Weekday Text", 3, 2, 1031), None);
    }
    // corpus:"LT RLN Tests"/RLN_SaveAsVariable_Language2067: Dutch December and Wednesday as a report's language; the other months
    // and days, and 2067 that is not a report's language, are refused.
    #[test]
    fn dutch_names_that_are_pinned() {
        use super::code_name;
        let wed = day_from_civil(2024, 12, 25);
        let dec = Some((2024, 12, 25));
        assert_eq!(code_name("Month Text", dec, Some(wed), 2067, true).unwrap(), "december");
        assert_eq!(
            code_name("Weekday Text", dec, Some(wed), 2067, true).unwrap(),
            "woensdag"
        );
        let tue = day_from_civil(2024, 12, 24);
        assert!(code_name("Weekday Text", Some((2024, 12, 24)), Some(tue), 2067, true).is_err());
        let mar = day_from_civil(2024, 3, 13);
        assert!(code_name("Month Text", Some((2024, 3, 13)), Some(mar), 2067, true).is_err());
        assert!(code_name("Month Text", dec, Some(wed), 2067, false).is_err());
        assert!(code_name("Weekday Text", dec, Some(wed), 2067, false).is_err());
    }
    #[test]
    fn decimals_of_width_one_on_a_value_with_decimals_is_a_star() {
        // corpus:"LT ScT Fmt Decimal Str"/FormatString_Integer.
        let d = Value::Decimal("1234567.891".parse().unwrap());
        assert_eq!(text(fmt(d, "<Integer><Decimals,1>")), "1234567*");
    }
    #[test]
    fn a_blank_filler_character_pads_with_blanks() {
        // corpus:"LT ScT Fmt Integer"/Integer_Strings.
        assert_eq!(
            text(fmt(Value::Integer(1234567), "<Integer,10><Filler Character, >")),
            "   1234567"
        );
        assert_eq!(
            text(fmt(Value::Integer(1234567), "<Integer,10><Filler Character,0>")),
            "0001234567"
        );
    }

    /// The widths of the date numbers on a Date (corpus:"DT Format Date Code Width", corpus branch
    /// al-runtime-rs-staging-r6963, Date_Format_*Width_* and Date_Format_ErrorText).
    #[test]
    fn date_number_widths() {
        let widths = |y, m, dd, code: &str| -> Vec<String> {
            let d = Value::Date(day_from_civil(y, m, dd), false);
            std::iter::once(format!("<{code}>"))
                .chain((0..=6).map(|w| format!("<{code},{w}>")))
                .map(|t| match fmt(d.clone(), &t) {
                    Ok(Value::Text(got)) => got.as_str().to_string(),
                    other => panic!("{t}: {other:?}"),
                })
                .collect()
        };
        let cases: &[(i32, u32, u32, &str, [&str; 8])] = &[
            (
                5,
                3,
                5,
                "Year4",
                ["0005", "0005", "*", "**", "***", "0005", "00005", "000005"],
            ),
            (
                999,
                11,
                25,
                "Year4",
                ["0999", "0999", "*", "**", "***", "0999", "00999", "000999"],
            ),
            (
                2016,
                12,
                14,
                "Year4",
                ["2016", "2016", "*", "**", "***", "2016", "02016", "002016"],
            ),
            (
                9999,
                12,
                31,
                "Year4",
                ["9999", "9999", "*", "**", "***", "9999", "09999", "009999"],
            ),
            (
                5,
                3,
                5,
                "Year",
                ["0005", "0005", "*", "**", "***", "0005", "00005", "000005"],
            ),
            (
                999,
                11,
                25,
                "Year",
                ["0999", "0999", "*", "**", "***", "0999", "00999", "000999"],
            ),
            (
                2016,
                12,
                14,
                "Year",
                ["16", "16", "*", "16", "016", "0016", "00016", "000016"],
            ),
            (
                9999,
                12,
                31,
                "Year",
                ["9999", "9999", "*", "**", "***", "9999", "09999", "009999"],
            ),
            (
                5,
                3,
                5,
                "Month",
                ["3", "3", "3", "03", "003", "0003", "00003", "000003"],
            ),
            (
                999,
                11,
                25,
                "Month",
                ["11", "11", "*", "11", "011", "0011", "00011", "000011"],
            ),
            (5, 3, 5, "Day", ["5", "5", "5", "05", "005", "0005", "00005", "000005"]),
            (
                9999,
                12,
                31,
                "Day",
                ["31", "31", "*", "31", "031", "0031", "00031", "000031"],
            ),
        ];
        for (y, m, d, code, want) in cases {
            assert_eq!(widths(*y, *m, *d, code), want.to_vec(), "{y}-{m}-{d} {code}");
        }
    }

    /// The same widths on a DateTime (corpus:"DT Format Date Code Width" DateTime_Format_*Width).
    #[test]
    fn date_time_number_widths() {
        let dt = Value::DateTime((i64::from(day_from_civil(2016, 12, 14)) - 1) * 86_400_000 + 12 * 3_600_000 + 1);
        for (t, want) in [
            ("<Year4,2>", "**"),
            ("<Year4,5>", "02016"),
            ("<Year,3>", "016"),
            ("<Month,1>", "*"),
            ("<Day,6>", "000014"),
        ] {
            match fmt(dt.clone(), t) {
                Ok(Value::Text(got)) => assert_eq!(got.as_str(), want, "{t}"),
                other => panic!("{t}: {other:?}"),
            }
        }
    }

    /// AL Runner issue 7019: the window of two-digit years of `<Year>` (corpus:"DT Format Date Code Width" Date_Format_YearWindow_*,
    /// _IssueString).
    #[test]
    fn year_two_digit_window() {
        for (y, want, two, four) in [
            (1900, "1900", "**", "1900"),
            (1949, "1949", "**", "1949"),
            (1950, "50", "50", "0050"),
            (1965, "65", "65", "0065"),
            (2000, "00", "00", "0000"),
            (2049, "49", "49", "0049"),
            (2050, "2050", "**", "2050"),
            (2100, "2100", "**", "2100"),
        ] {
            let d = Value::Date(day_from_civil(y, 1, 1), false);
            let dt = Value::DateTime((i64::from(day_from_civil(y, 7, 1)) - 1) * 86_400_000 + 12 * 3_600_000 + 1);
            for (v, t, w) in [
                (&d, "<Year>", want),
                (&d, "<Year,2>", two),
                (&d, "<Year,4>", four),
                (&dt, "<Year>", want),
                (&dt, "<Year,2>", two),
            ] {
                match fmt(v.clone(), t) {
                    Ok(Value::Text(got)) => assert_eq!(got.as_str(), w, "{y} {t}"),
                    other => panic!("{y} {t}: {other:?}"),
                }
            }
        }
        let d = Value::Date(day_from_civil(1965, 1, 1), false);
        match fmt(d, "<Month,2>/<Day,2>/<Year>") {
            Ok(Value::Text(got)) => assert_eq!(got.as_str(), "01/01/65"),
            other => panic!("{other:?}"),
        }
    }

    /// AL Runner issue 6966: `<Year4,4>` in a date format string (corpus:"DT Format Date Code Width" Date_Format_IssueStrings).
    #[test]
    fn year4_with_width_four() {
        let d = Value::Date(day_from_civil(2016, 12, 14), false);
        for (template, want) in [
            ("<Year4,4><Month,2><Day,2>", "20161214"),
            ("<Day,2>.<Month,2>.<Year4,4>", "14.12.2016"),
            ("<year4,4>", "2016"),
            ("<Filler Character,0><Year4,6>", "002016"),
            ("<Filler Character,0><Year,4>", "0016"),
        ] {
            match fmt(d.clone(), template) {
                Ok(Value::Text(got)) => assert_eq!(got.as_str(), want, "{template}"),
                other => panic!("{template}: {other:?}"),
            }
        }
    }

    /// corpus:"DT Format Second Dec Comma" (corpus branch al-runtime-rs-staging-r6963) Time_Format_SecondDecComma, _More and
    /// DateTime_Format_SecondDecComma.
    #[test]
    fn comma_with_second_dec_and_thousands() {
        let strings = [
            "<Seconds,2><Second dec.><Comma,,>",
            "<Comma,;><Seconds,2><Second dec.>",
            "<Seconds,2><Comma,.>",
            "<Seconds,2><Second dec><Comma,,>",
            "<Seconds,2>:<Thousands><Comma,,>",
        ];
        let time = |h: i64, m: i64, sec: i64, ms: i64| Value::Time((h * 3600 + m * 60 + sec) * 1000 + ms + 1);
        let day = i64::from(day_from_civil(2024, 3, 5)) - 1;
        let date_time = |h: i64, m: i64, sec: i64, ms: i64| {
            Value::DateTime(day * 86_400_000 + (h * 3600 + m * 60 + sec) * 1000 + ms + 1)
        };
        let cases: [(Value, [&str; 5]); 7] = [
            (time(14, 30, 59, 123), ["59,123", "59.123", "59", "59,123", "59:123"]),
            (time(0, 0, 0, 0), ["00", "00", "00", "00", "00:0"]),
            (time(9, 5, 0, 50), ["00,05", "00.05", "00", "00,05", "00:50"]),
            (time(23, 59, 59, 999), ["59,999", "59.999", "59", "59,999", "59:999"]),
            (
                date_time(14, 30, 59, 123),
                ["59,123", "59.123", "59", "59,123", "59:123"],
            ),
            (date_time(9, 5, 0, 50), ["00,05", "00.05", "00", "00,05", "00:50"]),
            (date_time(14, 30, 59, 0), ["59", "59", "59", "59", "59:0"]),
        ];
        for (v, want) in cases {
            for (t, w) in strings.iter().zip(want) {
                match fmt(v.clone(), t) {
                    Ok(Value::Text(got)) => assert_eq!(got.as_str(), w, "{t} {v:?}"),
                    other => panic!("{t} {v:?}: {other:?}"),
                }
            }
        }
        let app = "<Hours24,2><Filler Character,0><Minutes,2><Seconds,2><Second dec.><Comma,.>";
        for (v, want) in [
            (time(0, 0, 0, 0), "000000"),
            (time(9, 5, 0, 50), "090500.05"),
            (date_time(14, 30, 59, 0), "143059"),
        ] {
            match fmt(v.clone(), app) {
                Ok(Value::Text(got)) => assert_eq!(got.as_str(), want, "{v:?}"),
                other => panic!("{v:?}: {other:?}"),
            }
        }
        // Not measured: the pair in the middle of the string.
        assert!(matches!(
            fmt(time(1, 2, 3, 4), "<Second dec.><Comma,,>:<Seconds,2>"),
            Err(Signal::Unsupported(_))
        ));
    }

    /// AL Runner issue 7033: `<Comma,.>` after `<Second dec.>` in a format string of a Time.
    #[test]
    fn second_dec_with_comma_on_a_time() {
        let time = Value::Time((14 * 3600 + 30 * 60 + 59) * 1000 + 123 + 1);
        match fmt(
            time,
            "<Hours24,2><Filler Character,0><Minutes,2><Seconds,2><Second dec.><Comma,.>",
        ) {
            Ok(Value::Text(got)) => assert_eq!(got.as_str(), "143059.123"),
            other => panic!("{other:?}"),
        }
    }
    /// The length is part of a format-string cell (ADR-012 amendment 2026-12-08): the measured de-DE template serves at
    /// length 0 and at the length of the text it writes, and refuses every other length instead of ignoring it. A
    /// culture whose format-string cells no probe measured refuses through `crate::culture`.
    #[test]
    fn a_de_de_format_string_serves_only_the_lengths_of_its_cell() {
        struct Context(&'static str);
        impl crate::format::FormatCtx for Context {
            fn enum_name(&self, _: u32, _: i32) -> String {
                unreachable!()
            }
            fn language(&self) -> i32 {
                if self.0 == "de-DE" { 1031 } else { 1036 }
            }
            fn session_culture(&self) -> Option<&'static str> {
                Some(self.0)
            }
        }
        let de = Context("de-DE");
        let v = Value::Decimal("13.5671".parse().unwrap());
        for length in [0, 7] {
            assert_eq!(
                super::format_with_string(&v, length, "<@5,1@>", &de),
                Ok("00013,6".to_string()),
                "length {length}"
            );
        }
        for other in ["13.6", "13.56"] {
            let other = Value::Decimal(other.parse().unwrap());
            assert!(
                super::format_with_string(&other, 7, "<@5,1@>", &de).is_err(),
                "value {other:?} at length 7"
            );
        }
        assert_eq!(
            super::format_with_string(&v, 10, "<@5,1@>", &de),
            Err(
                "Format with a format string in session culture de-DE (not measured; al-runner issue 10456)"
                    .to_string()
            )
        );
        let fr = Context("fr-FR");
        assert!(
            super::format_with_string(&v, 0, "<@5,1@>", &fr)
                .unwrap_err()
                .contains("session culture fr-FR")
        );
    }
}
