//! The text of `ToString()` of a DotNet `System.DateTime` in report code outside a started run: a procedure of a report variable, the
//! request page's OnInit there, a [ReportHandler] that answers `RunRequestPage`, a subscriber to an event the call raises.
//!
//! No corpus test reads a .NET text in these places. They run with .NET's own time patterns, with U+202F before AM and PM
//! (`Session::dotnet_region`), as before the session's culture got BC's plain space, and this one form keeps the plain space it
//! had there (assumption `dotnet-datetime-tostring-plain-space`: corpus:"LT DotNet DtKind" measures it in a test codeunit).
//! The call goes to .NET; only that one character of its answer changes. Another culture or date format that AL code set,
//! another `GlobalLanguage` and every other member and form keep .NET's answer.

use super::Target;
use super::registry::MemberKind;
use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::format::FormatCtx;
use al_builtins::value::Value;
use al_host::LCID_EN_US;
use al_host::dotnet::DotNetValue;

const DATE_TIME: &str = "System.DateTime";
const NARROW_NO_BREAK_SPACE: char = '\u{202F}';

/// `result` of the call `member` on `target` with `values`, with BC's plain space before AM or PM when the call is
/// `ToString()` of a `System.DateTime` the variable holds and the text ends in U+202F and
/// `AM` or `PM`, in the state of the module header (`measured`, asked last). Any other call, text
/// or state: `result` unchanged.
fn datetime_default_text(
    target: &Target,
    kind: MemberKind,
    member: &str,
    values: &[Value],
    result: Value,
    measured: impl FnOnce() -> bool,
) -> Value {
    let (Target::Boxed(DotNetValue::DateTime(_), clr_type), MemberKind::Call, [], Value::Text(text)) =
        (target, kind, values, &result)
    else {
        return result;
    };
    if !(clr_type.eq_ignore_ascii_case(DATE_TIME) && member.eq_ignore_ascii_case("ToString")) {
        return result;
    }
    let s = text.as_str();
    let Some(clock) = s.strip_suffix("AM").or_else(|| s.strip_suffix("PM")) else {
        return result;
    };
    let Some(moment) = clock.strip_suffix(NARROW_NO_BREAK_SPACE) else {
        return result;
    };
    if !measured() {
        return result;
    }
    assume(Assumption::DotnetDatetimeTostringPlainSpace);
    Value::Text(format!("{moment} {}", &s[clock.len()..]).into())
}

impl Session {
    /// `datetime_default_text` of a .NET reply, asked about the state of this session.
    pub(super) fn datetime_reply_text(
        &mut self,
        target: &Target,
        kind: MemberKind,
        member: &str,
        values: &[Value],
        result: Value,
    ) -> Value {
        datetime_default_text(target, kind, member, values, result, || {
            self.datetime_text_state_measured()
        })
    }

    /// Report code outside a started run, with the session language en-US and the culture and date formats the runner set.
    fn datetime_text_state_measured(&mut self) -> bool {
        self.report_code_outside_run()
            && !self.report.request_handler.is_some_and(|h| h.run_request_page)
            && self.language() == LCID_EN_US
            && self.region().is_none()
            && self.dotnet.session.as_mut().is_some_and(|s| s.formatting_at_start())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn date_time() -> Target {
        Target::Boxed(DotNetValue::DateTime(638_093_808_000_000_000), DATE_TIME.to_string())
    }

    fn text(s: &str) -> Value {
        Value::Text(s.into())
    }

    fn shown(v: &Value) -> String {
        match v {
            Value::Text(t) => t.as_str().to_string(),
            other => panic!("not a text: {other:?}"),
        }
    }

    #[test]
    fn to_string_of_a_date_time_gets_a_plain_space_before_am_or_pm() {
        for (sidecar, bc) in [
            ("1/15/2023 12:00:00\u{202F}PM", "1/15/2023 12:00:00 PM"),
            ("1/15/2023 10:00:00\u{202F}AM", "1/15/2023 10:00:00 AM"),
        ] {
            let v = datetime_default_text(&date_time(), MemberKind::Call, "ToString", &[], text(sidecar), || true);
            assert_eq!(shown(&v), bc);
        }
    }

    #[test]
    fn another_formatting_state_keeps_the_text_of_dotnet() {
        let narrow = "1/15/2023 12:00:00\u{202F}PM";
        let v = datetime_default_text(&date_time(), MemberKind::Call, "ToString", &[], text(narrow), || false);
        assert_eq!(shown(&v), narrow);
    }

    #[test]
    fn every_other_call_keeps_the_text_of_dotnet() {
        let narrow = "12:00\u{202F}PM";
        let offset = Target::Boxed(DotNetValue::DateTime(0), "System.DateTimeOffset".to_string());
        let cases: [(&Target, MemberKind, &str, Vec<Value>); 4] = [
            (&date_time(), MemberKind::Get, "ToString", vec![]),
            (&date_time(), MemberKind::Call, "ToString", vec![text("t")]),
            (&date_time(), MemberKind::Call, "ToShortTimeString", vec![]),
            (&offset, MemberKind::Call, "ToString", vec![]),
        ];
        for (target, kind, member, values) in cases {
            let v = datetime_default_text(target, kind, member, &values, text(narrow), || true);
            assert_eq!(shown(&v), narrow, "{member} {kind:?}");
        }
    }
}
