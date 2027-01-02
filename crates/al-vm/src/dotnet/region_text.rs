//! The mark of a .NET answer that rests on the culture of a report's region where no merged corpus test reads it
//! (`dotnet-report-region-culture`, corpus pull request 2908). `reports/dotnet_culture.rs` says which code has the culture of a region.
//!
//! corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion pins the culture's name, the short date and the times in the two triggers of
//! `Session::region_culture_pinned`. Everything else a region decides carries the mark: a long date, a name of a day or month, a
//! number, the list separator, any other setting of the culture, a text with a letter, a text read back, a changed format, and any
//! of it in another trigger. An answer that the session's culture gives too carries
//! none (the .NET host compares, `RegionCulture.cs`).

use super::registry::MemberKind;
use super::time_text::holds_time_text;
use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_host::dotnet::{DotNetException, RegionUse};

fn texts(values: &[Value]) -> impl Iterator<Item = &str> {
    values.iter().filter_map(|v| match v {
        Value::Text(t) | Value::Code(t) => Some(t.as_str()),
        _ => None,
    })
}

/// The answer to a call with `values`, which read the formats `read` of the region and would be another one in the session's culture,
/// rests on the assumption. `pinned`: in code where the corpus pins the short date and the times.
fn rests_on_region(read: RegionUse, values: &[Value], result: Option<&Value>, pinned: bool) -> bool {
    match result {
        Some(Value::Text(answer)) if pinned && !read.numbers => {
            read.dates
                && (answer.as_str().chars().any(|c| c.is_alphabetic() || !c.is_ascii())
                    || texts(values).any(|t| t.contains('/')))
        }
        _ => read.dates || read.numbers,
    }
}

impl Session {
    /// Marks the test when the answer `v` of a .NET call rests on an assumption about the culture of report code.
    pub(super) fn assume_culture_text(&mut self, clr_type: &str, member: &str, values: &[Value], v: &Value) {
        self.assume_time_text(clr_type, values, v);
        self.assume_region_text(clr_type, member, values, Some(v));
    }

    /// Marks the test when the answer of a .NET call rests on the assumption. `result`: `None` for an exception.
    pub(super) fn assume_region_text(
        &mut self,
        clr_type: &str,
        member: &str,
        values: &[Value],
        result: Option<&Value>,
    ) {
        let read = self
            .dotnet
            .session
            .as_mut()
            .map(|s| s.take_region_use())
            .unwrap_or_default();
        // A culture object that AL code kept from a region's trigger.
        let kept = read.dates || read.numbers;
        let Some(pinned) = self.region_culture_pinned() else {
            if kept {
                assume(Assumption::DotnetReportRegionCulture);
            }
            return;
        };
        let marks = match self.dotnet_region() {
            // .NET's own texts, as before.
            Some("en-US") => kept,
            Some(_) => {
                rests_on_region(read, values, result, pinned)
                    || (!pinned && member.eq_ignore_ascii_case("CurrentCulture"))
            }
            // The session's culture in a later trigger than the one that set the region.
            None => kept || !pinned && result.is_some_and(|r| holds_time_text(clr_type, values, r)),
        };
        if marks {
            assume(Assumption::DotnetReportRegionCulture);
        }
    }
}

/// The error of a write to the formats of a region, which are read-only. The text is measured for two properties
/// (corpus-pr2908:"DOT RcFormats Tests"/RcFormats_Date_OnPreReport, _Number_OnPreReport, _List_OnPreReport, _Date_OnAfterGetRecord); the code is the one of
/// the exception class (corpus:"DnExc Outcome"/DnExc_PlainCall_CodeunitRun_GetterCtor).
fn read_only_write(clr_type: &str, member: &str, e: &DotNetException) -> Option<Signal> {
    let formats = [
        "System.Globalization.DateTimeFormatInfo",
        "System.Globalization.NumberFormatInfo",
        "System.Globalization.TextInfo",
    ];
    (formats.contains(&clr_type)
        && !e.folded
        && e.clr_type == "System.InvalidOperationException"
        && e.message == "Instance is read-only.")
        .then(|| {
            let text = format!("A call to {clr_type}.{member} failed with this message: {}", e.message);
            al_builtins::native::raise::<()>(text, "DotNetInvoke:InvalidOperation").expect_err("raise raises")
        })
}

impl Session {
    /// [`Self::assume_region_text`] for the .NET exception `e`, with the error AL sees when it is the one of a write to a region's formats.
    pub(super) fn region_exception(
        &mut self,
        kind: MemberKind,
        clr_type: &str,
        member: &str,
        values: &[Value],
        e: &DotNetException,
    ) -> Result<(), Signal> {
        self.assume_region_text(clr_type, member, values, None);
        let in_region = self.region_culture_pinned().is_some() && !matches!(self.dotnet_region(), None | Some("en-US"));
        if in_region
            && kind == MemberKind::Set
            && let Some(error) = read_only_write(clr_type, member, e)
        {
            assume(Assumption::DotnetReportRegionCulture);
            return Err(error);
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_short_date_or_a_time_is_pinned_and_any_other_text_of_a_region_is_not() {
        let text = |s: &str| Value::Text(s.into());
        let dates = RegionUse {
            dates: true,
            numbers: false,
        };
        let numbers = RegionUse {
            dates: false,
            numbers: true,
        };
        for (read, arg, answer, pinned) in [
            (dates, None, "15.01.2023 15:04:05", false),
            (dates, Some("t"), "15:04", false),
            (dates, Some("D"), "Sonntag, 15. Januar 2023", true),
            (dates, Some("dd/MM/yyyy"), "15.01.2023", true),
            (dates, Some("ddd"), "So", true),
            (numbers, None, "1234,5", true),
        ] {
            let values: Vec<Value> = arg.into_iter().map(text).collect();
            let of = |pinned| rests_on_region(read, &values, Some(&text(answer)), pinned);
            assert_eq!((of(true), of(false)), (pinned, true), "{arg:?} {answer}");
        }
        let none = RegionUse::default();
        assert!(!rests_on_region(none, &[], Some(&text("1.2.3")), false));
        assert!(
            rests_on_region(dates, &[], Some(&Value::Null), true),
            "the formats themselves"
        );
        assert!(rests_on_region(dates, &[text("x.y")], None, true), "an exception");
    }
}
