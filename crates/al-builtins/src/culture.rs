//! The session culture (ADR-012 amendment 2026-12-08, al-runner issue 10456): the one owner of the culture and the list
//! of builtins whose result can depend on it.
//!
//! The default is en-US: `None` means en-US, every builtin keeps the path it had. Under another culture a builtin
//! asks [`measured`]; a cell no probe measured yields the typed refusal ([`refusal`]), so the test is not run instead
//! of falling back to en-US behavior (rule 3 of the amendment).
//!
//! The measured cells: a real de-DE Business Central session (2026-12-08) produced the values in
//! `evaluate/session_culture.rs` and `format.rs` `session_culture_format`; the corpus probe that pins them is still to be
//! written (`docs/probes-needed.md`, rows `session-culture-*`).

use crate::native::Signal;

/// A builtin whose result can depend on the session culture. One entry per builtin of the amendment's list; a
/// culture-dependent builtin missing here is a review finding ("culture-dependent builtin not on the list").
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum CultureBuiltin {
    /// `Evaluate` into a Decimal.
    EvaluateDecimal,
    /// `Evaluate` into an Integer.
    EvaluateInteger,
    /// `Evaluate` into a BigInteger.
    EvaluateBigInteger,
    /// `Evaluate` into a Date.
    EvaluateDate,
    /// `Evaluate` into a Time.
    EvaluateTime,
    /// `Evaluate` into a DateTime.
    EvaluateDateTime,
    /// `Evaluate` into an Option (variable, direct field or FieldRef).
    EvaluateOption,
    /// `Format` of a Decimal.
    FormatDecimal,
    /// `Format` of a Date.
    FormatDate,
    /// `Format` of a Time.
    FormatTime,
    /// `Format` of a DateTime.
    FormatDateTime,
    /// `Format` of a Boolean (its words follow the language).
    FormatBoolean,
    /// `Format` of a closing Date.
    FormatClosingDate,
    /// `Format` of a DateFormula (standard formats 0 and 1, the letters of the session language).
    FormatDateFormula,
    /// `Format` with a format string (the `<...>` codes), which no probe measured.
    FormatString,
    /// A filter text and a view text written or read by the record filter and view methods.
    FilterText,
    /// `Format` of any other value (Text, Code, Char, Integer, BigInteger, Guid, Enum, Option, Duration, RecordId, ...).
    FormatOther,
    /// `Evaluate` into any other type (Text, Code, Boolean, Guid, Enum, Option, Duration, Record, ...).
    EvaluateOther,
}

impl CultureBuiltin {
    /// The builtin as a refusal names it.
    pub fn name(self) -> &'static str {
        match self {
            CultureBuiltin::EvaluateDecimal => "Evaluate into a Decimal",
            CultureBuiltin::EvaluateInteger => "Evaluate into an Integer",
            CultureBuiltin::EvaluateBigInteger => "Evaluate into a BigInteger",
            CultureBuiltin::EvaluateDate => "Evaluate into a Date",
            CultureBuiltin::EvaluateTime => "Evaluate into a Time",
            CultureBuiltin::EvaluateDateTime => "Evaluate into a DateTime",
            CultureBuiltin::EvaluateOption => "Evaluate into an Option",
            CultureBuiltin::FormatDecimal => "Format of a Decimal",
            CultureBuiltin::FormatDate => "Format of a Date",
            CultureBuiltin::FormatTime => "Format of a Time",
            CultureBuiltin::FormatDateTime => "Format of a DateTime",
            CultureBuiltin::FormatBoolean => "Format of a Boolean",
            CultureBuiltin::FormatClosingDate => "Format of a closing Date",
            CultureBuiltin::FormatDateFormula => "Format of a DateFormula",
            CultureBuiltin::FormatString => "Format with a format string",
            CultureBuiltin::FilterText => "a filter text",
            CultureBuiltin::FormatOther => "Format of a value",
            CultureBuiltin::EvaluateOther => "Evaluate into a value",
        }
    }
}

/// The cells a probe has measured, by culture. en-US is the default and has no entry: without a culture every
/// builtin keeps its en-US path.
const MEASURED: &[(&str, &[CultureBuiltin])] = &[(
    "de-DE",
    &[
        CultureBuiltin::EvaluateDecimal,
        CultureBuiltin::EvaluateDate,
        CultureBuiltin::EvaluateTime,
        CultureBuiltin::EvaluateDateTime,
        CultureBuiltin::EvaluateOption,
        CultureBuiltin::FormatDecimal,
        CultureBuiltin::FormatDate,
        CultureBuiltin::FormatTime,
        CultureBuiltin::FormatDateTime,
        CultureBuiltin::FormatBoolean,
        CultureBuiltin::FormatClosingDate,
        CultureBuiltin::FormatDateFormula,
        CultureBuiltin::FormatString,
        CultureBuiltin::FilterText,
    ],
)];

/// Whether a probe measured `builtin` in `culture`.
pub fn measured(builtin: CultureBuiltin, culture: &str) -> bool {
    MEASURED
        .iter()
        .any(|(name, builtins)| *name == culture && builtins.contains(&builtin))
}

/// The session language a probe measured the Boolean filter words in: the de-DE session measured
/// GlobalLanguage 1031 only; a language AL changed to after session start is not measured.
pub fn boolean_filter_language_measured(culture: &str, language: i32) -> bool {
    culture == "de-DE" && language == 1031
}

/// The typed refusal of `builtin` in a culture no probe measured (ADR-012 amendment rule 3, ADR-071). The reason
/// names the builtin and the culture; the test is reported as not run.
pub fn refusal(builtin: CultureBuiltin, culture: &str) -> Signal {
    Signal::unsupported(reason(builtin, culture))
}

/// The locale a session culture reports, where a probe measured it: de-DE's LCID is 1031 (`SessionSettings.Init`
/// answered 1031/1031 in the real de-DE session, 2026-12-09). `None` for a culture whose locale no probe measured.
pub fn locale_id(culture: &str) -> Option<i32> {
    match culture {
        "de-DE" => Some(1031),
        _ => None,
    }
}

/// The reason of [`refusal`], for a path whose error type is not `Signal` (`FormatFail::Unsupported`).
pub fn reason(builtin: CultureBuiltin, culture: &str) -> crate::refusal::Refusal {
    reason_named(builtin.name(), culture)
}

/// The reason of a refusal whose builtin has no entry of its own: `name` says what was refused (`Format of a Text`,
/// `Evaluate into a Text`, `a filter text`).
pub fn reason_named(name: &str, culture: &str) -> crate::refusal::Refusal {
    crate::refuse!(
        crate::refusal::keys::SESSION_CULTURE_BUILTIN_UNMEASURED,
        "{} in session culture {} (not measured; al-runner issue 10456)",
        name,
        culture
    )
}

/// [`reason_named`] as `Signal`.
pub fn refusal_named(name: &str, culture: &str) -> Signal {
    Signal::unsupported(reason_named(name, culture))
}

/// [`refusal`] as a `Result`, for the code paths whose result type is not `Signal`.
pub fn refuse<T>(builtin: CultureBuiltin, culture: &str) -> Result<T, Signal> {
    Err(refusal(builtin, culture))
}
