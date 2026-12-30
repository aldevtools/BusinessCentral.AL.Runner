//! The format regions whose texts the corpus pins, and what `Format` and a dataset column write in each.
//!
//! Values: reports/runtime/YReportPropsTests.al:34-148 (de-DE, en-GB, fr-FR, ja-JP, zz-ZZ), misc/lt-probes-needed-8/
//! corpus:"LT PnH CurrRpt Tests"/Culture_FormatRegion_ChangesFormat (de-DE, fr-FR, da-DK) and corpus:"BD Region Tests" (all of them, with 5 March 2024
//! 09:05:07 as the one-digit day and hour). en-GB, da-DK, nl-NL, es-ES, sv-SE and nb-NO, first asserted under `#if BC29PLUS`, give
//! the same texts on BC 27 and 28 (corpus:"BD Region Tests"/Y89_Old_Property_Gb, corpus:"BD Region Tests"/Y89_Old_Property_Dk, corpus:"BD Region Tests"/Y89_Old_Property_Nl, corpus:"BD Region Tests"/Y89_Old_Property_Es, corpus:"BD Region Tests"/Y89_Old_Property_Se, corpus:"BD Region Tests"/Y89_Old_Property_No, corpus:"BD Region Tests"/Y89_Old_Setter_EnGB_D, corpus:"BD Region Tests"/Y89_Old_Setter_EnGB_R, corpus:"BD Region Tests"/Y89_Old_Setter_NlNL_D, corpus:"BD Region Tests"/Y89_Old_Setter_NlNL_R, corpus:"BD Region Tests"/Y89_Old_Setter_SvSE_D, corpus:"BD Region Tests"/Y89_Old_Setter_SvSE_R, corpus:"BD Region Tests"/Y89_Old_Setter_DaDK_D, corpus:"BD Region Tests"/Y89_Old_Setter_DaDK_R Y89_Old_Property_* and Y89_Old_Setter_*), so no text depends on the
//! version. de-AT is pinned after `CurrReport.Language := 3079` (corpus:"BD Region Tests"/Y89_Lang_DeAT_3079_D, corpus:"BD Region Tests"/Y89_Lang_DeAT_3079_R Y89_Lang_DeAT_3079_*).

use super::{FormatCtx, Value, civil_from_day, date_names};
use crate::describe::Describe;

/// Whether a report document with `CurrReport.Language := language` and then `CurrReport.FormatRegion := region` is measured
/// (assumption report-document-culture-pairs, corpus PR 3087). The one list of those pairs: the setter, `Format`, the format
/// strings ask here. fr-FR is left out: its group separator disagrees with an older corpus case.
pub fn document_pair(language: i32, region: &str) -> bool {
    matches!(
        (language, region),
        (1033 | 1043, "nl-BE") | (2060 | 2067, "nl-BE" | "fr-BE") | (1036, "fr-BE") | (2055, "de-CH") | (4108, "fr-CH")
    )
}

/// The region `name` of a [`document_pair`], whatever the language is.
pub fn document_region(name: &str) -> Option<Region> {
    Some(match name {
        "nl-BE" => Region::NlBE,
        "fr-BE" => Region::FrBE,
        "de-CH" => Region::DeCH,
        "fr-CH" => Region::FrCH,
        _ => return None,
    })
}

/// Why the format string `template` on the number `v` is not measured in a report document (`FormatCtx::region_of_document`), else
/// None. A Decimal, and an Integer that the codes group, take the region's separators while the language is the document's and
/// after [`region_kept`]; in another language they are not measured.
pub(crate) fn document_string_unmeasured(v: &Value, template: &str, ctx: &dyn FormatCtx) -> Option<String> {
    if !ctx.region_of_document() || ctx.document_language().is_some() || region_kept(ctx) {
        return None;
    }
    let grouped = match v {
        Value::Decimal(_) => true,
        Value::Integer(_) | Value::BigInteger(_) => {
            let canonical = crate::formatstr::canonical_template(template, false);
            canonical.as_deref().unwrap_or(template).contains("Thousand")
        }
        _ => false,
    };
    grouped.then(|| {
        format!(
            "format string `{template}` on {} in a report document under language {} (not measured)",
            v.describe(),
            ctx.language()
        )
    })
}

/// Whether a trigger changed only the language of a report document to one that keeps the region's separators: 1031, and 1030
/// (assumption report-document-culture-pairs, corpus PR 3087 and BC 28.5 standalone app).
pub(super) fn region_kept(ctx: &dyn FormatCtx) -> bool {
    ctx.region_of_document() && matches!(ctx.language(), 1031 | 1030)
}

/// The format regions whose texts the corpus pins (exact spelling; any other region is refused).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Region {
    DeDE,
    EnGB,
    FrFR,
    JaJP,
    DaDK,
    /// `en-US` as a report's `FormatRegion` property: the session's own texts, in a column as in `Format` (`1/31/2025 2:30:15 PM`,
    /// corpus:"BD Region Tests"/BdProperty_Us_DatasetAndFormat).
    EnUS,
    /// `zz-ZZ`, a region no culture has: en-US texts, but `MM/dd/yyyy` dates and a 24-hour clock in a dataset column
    /// (corpus:"LT Y Report Props Tests"/FormatRegion_UnknownRegion_XmlOrError).
    ZzZZ,
    NlNL,
    DeCH,
    ItIT,
    EsES,
    /// `es-ES_tradnl`: the texts of es-ES, measured on every version (corpus:"BD Region Tests"/BdSetterLanguage_1034_EsEsTradnl, corpus:"BD Region Tests"/BdSetter_EsEsTradnl).
    EsTradnl,
    SvSE,
    NbNO,
    /// `de-AT`, measured after `CurrReport.Language := 3079` (corpus:"BD Region Tests"/Y89_Lang_DeAT_3079_D, corpus:"BD Region Tests"/Y89_Lang_DeAT_3079_R).
    DeAT,
    /// `nl-BE`, `fr-BE` and `fr-CH`: only in a [`document_pair`] ([`Region::in_document`]).
    NlBE,
    FrBE,
    FrCH,
}

impl Region {
    /// The region a `FormatRegion` text names, `None` when it is not pinned.
    pub fn parse(name: &str) -> Option<Region> {
        Some(match name {
            "de-DE" => Region::DeDE,
            "en-GB" => Region::EnGB,
            "fr-FR" => Region::FrFR,
            "ja-JP" => Region::JaJP,
            "da-DK" => Region::DaDK,
            "zz-ZZ" => Region::ZzZZ,
            "en-US" => Region::EnUS,
            "nl-NL" => Region::NlNL,
            "de-CH" => Region::DeCH,
            "it-IT" => Region::ItIT,
            "es-ES" => Region::EsES,
            "es-ES_tradnl" => Region::EsTradnl,
            "sv-SE" => Region::SvSE,
            "nb-NO" => Region::NbNO,
            "de-AT" => Region::DeAT,
            _ => return None,
        })
    }

    /// The region `CurrReport.FormatRegion := name` names: the regions of [`Region::parse`], and `de-de`, which the platform takes as
    /// de-DE and reads back as typed (corpus:"BD Region Tests"/BdSetter_Lower BdSetter_Lower).
    pub fn parse_setter(name: &str) -> Option<Region> {
        match name {
            "de-de" => Some(Region::DeDE),
            _ => Region::parse(name),
        }
    }

    /// [`Region::parse_setter`], and the regions of a [`document_pair`] with the language a report trigger set.
    pub fn in_document(language: Option<i32>, name: &str) -> Option<Region> {
        if let Some(r) = Region::parse_setter(name) {
            return Some(r);
        }
        document_region(name).filter(|_| language.is_some_and(|l| document_pair(l, name)))
    }

    /// The separators of the region `name` for the number elements of a format string. Without a [`document_pair`], fr-CH is
    /// measured there only, and only on a Decimal (corpus PR 3028, codeunit LT Decimal Field Fmt Region). `kept`: a trigger
    /// changed the language of a document to 1031, and the region stays (assumption report-document-culture-pairs).
    pub(super) fn string_separators(
        name: &str,
        decimal_type: bool,
        language: Option<i32>,
        kept: bool,
    ) -> Option<(char, char)> {
        match name {
            "fr-CH" if decimal_type => Some(('\u{A0}', ',')),
            _ if kept => document_region(name).map(Region::separators),
            _ => Region::in_document(language, name).map(Region::separators),
        }
    }

    /// The group separator and the decimal separator of an amount. fr-FR groups with U+00A0 on BC 27, 28 and 29
    /// (reports/PnH4CurrReport.al:247,311, corpus:"LT Y Report Props Tests"/FormatRegion_FrFR_XmlAndFormat; corpus bump 62, where
    /// the corpus CI's newer Linux image stopped giving U+202F on BC 27 and 28). de-CH groups with U+2019 (BdRegionTests.al:311),
    /// sv-SE, nb-NO and de-AT with U+00A0 (:371, :398, :1906).
    pub(super) fn separators(self) -> (char, char) {
        match self {
            Region::DeDE | Region::DaDK | Region::NlNL | Region::ItIT | Region::EsES | Region::EsTradnl => ('.', ','),
            Region::NlBE => ('.', ','),
            // fr-BE groups with U+202F, fr-CH with U+00A0 (corpus PR 3087, every version).
            Region::FrBE => ('\u{202F}', ','),
            Region::FrFR | Region::SvSE | Region::NbNO | Region::DeAT | Region::FrCH => ('\u{A0}', ','),
            Region::EnGB | Region::JaJP | Region::ZzZZ | Region::EnUS => (',', '.'),
            Region::DeCH => ('\u{2019}', '.'),
        }
    }

    /// Ja-JP and es-ES write the hour of a Time without a leading zero: ` 9:05:07` in `Format`, `9:05:07` in a column
    /// (corpus:"BD Region Tests"/BdProperty_Jp_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Es_DatasetAndFormat); every other region writes two digits.
    fn hour_unpadded(self) -> bool {
        matches!(self, Region::JaJP | Region::EsES | Region::EsTradnl)
    }

    /// A date as `Format` (two-digit year) or a dataset column (four-digit year) writes it, `None` when the shape is not pinned.
    /// Day and month are padded in `Format` in every region and in a column except nl-NL (`31-1-2025`, `5-3-2024`: corpus:"BD Region Tests"/BdProperty_Nl_DatasetAndFormat).
    pub(super) fn date(self, y: i32, m: u32, d: u32, column: bool) -> Option<String> {
        if !(1000..=9999).contains(&y) {
            return None;
        }
        let year = if column {
            format!("{y:04}")
        } else {
            format!("{:02}", y.rem_euclid(100))
        };
        let (dd, mm) = if column && self == Region::NlNL {
            (d.to_string(), m.to_string())
        } else if column && matches!(self, Region::NlBE | Region::FrBE) {
            // `5/03/2024` (corpus PR 3087).
            (d.to_string(), format!("{m:02}"))
        } else {
            (format!("{d:02}"), format!("{m:02}"))
        };
        Some(match self {
            Region::DeDE | Region::DeCH | Region::NbNO | Region::DeAT | Region::FrCH => format!("{dd}.{mm}.{year}"),
            Region::NlBE | Region::FrBE => format!("{dd}/{mm}/{year}"),
            Region::EnGB | Region::FrFR | Region::ItIT | Region::EsES | Region::EsTradnl => {
                format!("{dd}/{mm}/{year}")
            }
            Region::DaDK | Region::NlNL => format!("{dd}-{mm}-{year}"),
            Region::JaJP => format!("{year}/{mm}/{dd}"),
            Region::SvSE => format!("{year}-{mm}-{dd}"),
            // The column of zz-ZZ is `MM/dd/yyyy` on BC 27, 28 and 29 (corpus:"LT Y Report Props Tests"/FormatRegion_UnknownRegion_XmlOrError `01/31/2025`, corpus:"BD Region Tests"/BdProperty_Zz_DatasetAndFormat
            // `03/05/2024`; corpus bump 43); its `Format` is en-US's, which the caller writes.
            Region::ZzZZ if column => format!("{mm}/{dd}/{year}"),
            Region::ZzZZ | Region::EnUS => return None,
        })
    }

    /// `Format(Date, 0, 4)`: the month name in the report's language (en-US unless a trigger set one), the order of the region
    /// (corpus:"LT Y Report Props Tests"/FormatRegion_DeDE_XmlAndFormat, corpus:"LT Y Report Props Tests"/FormatRegion_EnGB_XmlAndFormat, corpus:"LT Y Report Props Tests"/FormatRegion_FrFR_XmlAndFormat, corpus:"LT Y Report Props Tests"/FormatRegion_JaJP_XmlAndFormat: `31. January 2025`, `31 January 2025`, `2025年1月31日`; corpus:"BD Region Tests"/BdProperty_De_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Gb_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Fr_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Jp_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Zz_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Dk_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Us_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Nl_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Ch_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_It_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Es_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Se_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_No_DatasetAndFormat with the 5th:
    /// `5. March 2024`, en-GB `05 March 2024`, `5 March 2024`, `5 de March de 2024`, `den 5 March 2024`).
    pub(super) fn long_date(self, y: i32, m: u32, d: u32, month: &str) -> Option<String> {
        Some(match self {
            Region::DeDE | Region::DaDK | Region::DeCH | Region::NbNO | Region::DeAT => format!("{d}. {month} {y}"),
            Region::EnGB => format!("{d:02} {month} {y}"),
            Region::FrFR | Region::NlNL | Region::ItIT | Region::NlBE | Region::FrBE | Region::FrCH => {
                format!("{d} {month} {y}")
            }
            Region::JaJP => format!("{y}\u{5E74}{m}\u{6708}{d}\u{65E5}"),
            Region::EsES | Region::EsTradnl => format!("{d} de {month} de {y}"),
            Region::SvSE => format!("den {d} {month} {y}"),
            Region::ZzZZ | Region::EnUS => return None,
        })
    }

    /// The 12-hour clock of a column in en-US (`2:30:15 PM`, `9:05:07 AM`: corpus:"BD Region Tests"/BdProperty_Us_DatasetAndFormat).
    fn clock_12(ms: i64) -> String {
        let (h, mi, s) = (ms / 3_600_000, ms / 60_000 % 60, ms / 1000 % 60);
        format!(
            "{}:{mi:02}:{s:02} {}",
            if h % 12 == 0 { 12 } else { h % 12 },
            if h < 12 { "AM" } else { "PM" }
        )
    }

    /// The 24-hour clock of `Format(Time)` (`column` false, an hour below 10 is `09` or, in ja-JP and es-ES, ` 9`) or of a dataset
    /// column (`9` in ja-JP and es-ES). `ms` is the time of day in milliseconds; a fraction is not measured.
    pub(super) fn clock(self, ms: i64, column: bool) -> Option<String> {
        if ms % 1000 != 0 {
            return None;
        }
        let (h, mi, s) = (ms / 3_600_000, ms / 60_000 % 60, ms / 1000 % 60);
        let hour = match (self.hour_unpadded(), column) {
            (false, _) => format!("{h:02}"),
            (true, false) => format!("{h:>2}"),
            (true, true) => h.to_string(),
        };
        Some(format!("{hour}:{mi:02}:{s:02}"))
    }

    /// `Format(DateTime)`: the short date, a space and the 24-hour time without seconds, two digits for the hour in every region
    /// (corpus:"BD Region Tests" `09:05`). zz-ZZ keeps en-US's text, which the caller writes.
    pub(super) fn date_time_text(self, ms_since_epoch_start: i64) -> Option<String> {
        let of_day = ms_since_epoch_start.rem_euclid(86_400_000);
        let (h, mi) = (of_day / 3_600_000, of_day / 60_000 % 60);
        let (y, m, d) = civil_from_day(ms_since_epoch_start.div_euclid(86_400_000) as i32 + 1);
        Some(format!("{} {h:02}:{mi:02}", self.date(y, m, d, false)?))
    }
}

/// The month name `Format(Date, 0, 4)` writes in a region after `CurrReport.Language := language`, `None` when it is not pinned.
/// English, German and French for every month (corpus:"Probe Format Eval Text", corpus:"LT AX Language Formats":
/// 52-132: the names do not depend on the region). The others for March only, the month BdRegionTests.al formats (Y89_Lang_*
/// :1712-1912, BdSetterLanguage_* :1082, :1346-1480); another month in those languages is refused (January in de-AT may be
/// `Jänner`).
pub(super) fn long_month(language: i32, m: u32, document: bool) -> Option<&'static str> {
    let i = m.checked_sub(1)? as usize;
    Some(match (language, m) {
        (1033, _) => date_names::MONTHS.get(i)?,
        (1031, _) => date_names::MONTHS_DE.get(i)?,
        (1036, _) => date_names::MONTHS_FR.get(i)?,
        (2057, 3) => "March",
        (3079, 3) => "M\u{E4}rz",
        (1030, 3) => "marts",
        (1043, 3) => "maart",
        (1034, 3) => "marzo",
        (1044 | 1053, 3) => "mars",
        // The languages of a `document_pair`, under one only (corpus PR 3087).
        (2067, 3) if document => "maart",
        (2060 | 4108, 3) if document => "mars",
        (2055, 3) if document => "M\u{E4}rz",
        _ => return None,
    })
}

/// The text of a dataset column under the report's `FormatRegion` (reports/runtime/YReportPropsTests.al:34-148 and
/// corpus:"BD Region Tests"), `None` when the shape is not pinned: a Date, a DateTime with seconds and a Time
/// in the region's order, and a Decimal with the region's decimal separator and no grouping (`1234567,891`, `-1234,5`).
pub fn region_column(r: Region, v: &Value) -> Option<String> {
    if r == Region::EnUS {
        // `1/31/2025`, `3/5/2024 9:05:07 AM`, `2:30:15 PM` (corpus:"BD Region Tests"/BdProperty_Us_DatasetAndFormat, every version).
        return match v {
            Value::Date(day, false) if *day != 0 => {
                let (y, m, d) = civil_from_day(*day);
                Some(format!("{m}/{d}/{y:04}"))
            }
            Value::DateTime(t) if *t != 0 && (t - 1) % 1000 == 0 => {
                let ms = t - 1;
                let (y, m, d) = civil_from_day(ms.div_euclid(86_400_000) as i32 + 1);
                Some(format!(
                    "{m}/{d}/{y:04} {}",
                    Region::clock_12(ms.rem_euclid(86_400_000))
                ))
            }
            Value::Time(t) if *t != 0 && (t - 1) % 1000 == 0 => Some(Region::clock_12(t - 1)),
            Value::Decimal(d) => Some(d.to_string()),
            _ => None,
        };
    }
    match v {
        Value::Date(day, false) if *day != 0 => {
            let (y, m, d) = civil_from_day(*day);
            r.date(y, m, d, true)
        }
        Value::DateTime(t) if *t != 0 => {
            let ms = t - 1;
            let (y, m, d) = civil_from_day(ms.div_euclid(86_400_000) as i32 + 1);
            let of_day = ms.rem_euclid(86_400_000);
            let clock = r.clock(of_day, true)?;
            Some(format!("{} {clock}", r.date(y, m, d, true)?))
        }
        // A Time column: `14:30:15`, `09:05:07` (corpus:"BD Region Tests"/BdProperty_De_DatasetAndFormat), ja-JP and es-ES `9:05:07`.
        Value::Time(t) if *t != 0 => r.clock(t - 1, true),
        Value::Decimal(d) => {
            // The decimal separator does not depend on the version.
            let (_, decimal) = r.separators();
            Some(d.to_string().replace('.', &decimal.to_string()))
        }
        _ => None,
    }
}
