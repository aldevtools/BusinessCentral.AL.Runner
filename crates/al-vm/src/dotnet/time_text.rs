//! The mark of a .NET time text in report code outside a started run: the space before AM and PM is the session's there on an
//! assumption (`dotnet-time-text-outside-report-run`, corpus pull request 3143), no pinned test reads it.

use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::{DotNetKind, Value};

/// Whether a call on type `clr_type` with `values` and the answer `result` writes that space: a text or pattern with it from a
/// type that formats times or from a call that got a time, and a time that goes into a `StringBuilder`.
pub(super) fn holds_time_text(clr_type: &str, values: &[Value], result: &Value) -> bool {
    let is = |t: &str, n: &str| t.eq_ignore_ascii_case(n);
    let time_type = |t: &str| is(t, "System.DateTime") || is(t, "System.DateTimeOffset");
    let got_time = || {
        values.iter().any(|v| match v {
            Value::DateTime(_) => true,
            Value::DotNet(o) => matches!(&o.kind, DotNetKind::Host { clr_type, .. } if time_type(clr_type)),
            _ => false,
        })
    };
    match result {
        Value::Text(t) => {
            [" AM", " PM", " tt"].iter().any(|s| t.as_str().contains(s))
                && (time_type(clr_type) || is(clr_type, "System.Globalization.DateTimeFormatInfo") || got_time())
        }
        _ => is(clr_type, "System.Text.StringBuilder") && got_time(),
    }
}

impl Session {
    /// Marks the test when the answer of a .NET call rests on the assumption.
    pub(super) fn assume_time_text(&self, clr_type: &str, values: &[Value], result: &Value) {
        if self.report_code_outside_run() && holds_time_text(clr_type, values, result) {
            assume(Assumption::DotnetTimeTextOutsideReportRun);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_a_text_with_the_space_of_a_time_counts() {
        let text = |s: &str| Value::Text(s.into());
        for (ty, result, counts) in [
            ("System.DateTime", "1/15/2023 3:04:05 PM", true),
            ("System.DateTimeOffset", "1/15/2023 9:04:05 AM +00:00", true),
            ("System.Globalization.DateTimeFormatInfo", "h:mm tt", true),
            ("System.DateTime", "15:04:05", false),
            ("System.DateTime", "3:04\u{202F}PM", false),
            ("System.Text.StringBuilder", "at 3 PM", false),
        ] {
            assert_eq!(holds_time_text(ty, &[], &text(result)), counts, "{ty} {result}");
        }
    }
}
