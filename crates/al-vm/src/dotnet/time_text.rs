//! The mark of a .NET time text in report code where the space before AM and PM is the session's on an assumption
//! (`Session::assumed_time_text`): no pinned test reads it there.

use crate::Session;
use al_builtins::assumptions::assume;
use al_builtins::value::{DotNetKind, Value};

/// How many time texts with the culture's own pattern the .NET format `f` (`t`, or `{0:t} {1}`) can write.
fn culture_patterns(f: &str) -> usize {
    let standard = |spec: &str| matches!(spec, "" | "t" | "T" | "f" | "F" | "g" | "G" | "U");
    if f.contains('{') {
        let items = f.split('{').skip(1).filter_map(|item| item.split('}').next());
        return items
            .filter(|item| standard(item.split_once(':').map_or("", |i| i.1)))
            .count();
    }
    usize::from(standard(f))
}

/// Whether a call on type `clr_type` with `values` and the answer `result` writes that space: a text or pattern with it from a
/// type that formats times or from a call that got a time, and a time that goes into a `StringBuilder`. A space that the caller's own
/// format has (`h:mm tt`) is none.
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
    let args = || {
        values.iter().filter_map(|v| match v {
            Value::Text(t) | Value::Code(t) => Some(t.as_str()),
            _ => None,
        })
    };
    let spaces = |t: &str| {
        [" AM", " PM", " tt"]
            .iter()
            .map(|s| t.matches(s).count())
            .sum::<usize>()
    };
    match result {
        Value::Text(t) => {
            spaces(t.as_str()) > args().map(spaces).sum()
                && (time_type(clr_type) || is(clr_type, "System.Globalization.DateTimeFormatInfo") || got_time())
        }
        _ => {
            is(clr_type, "System.Text.StringBuilder")
                && got_time()
                && (args().next().is_none() || args().any(|f| culture_patterns(f) > 0))
        }
    }
}

impl Session {
    /// Marks the test when the answer of a .NET call rests on the assumption.
    pub(super) fn assume_time_text(&self, clr_type: &str, values: &[Value], result: &Value) {
        if let Some(assumption) = self.assumed_time_text()
            && holds_time_text(clr_type, values, result)
        {
            assume(assumption);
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
        for (format, result, counts) in [
            ("t", "3:04 PM", true),
            ("h:mm tt", "3:04 PM", false),
            ("{0:t} {0:h tt}", "3:04 PM 3 PM", true),
        ] {
            let values = [text(format)];
            assert_eq!(
                holds_time_text("System.DateTime", &values, &text(result)),
                counts,
                "{format}"
            );
        }
        for (format, patterns) in [("{0:t} {0:h tt}", 1), ("{0}", 1), ("{0:yyyy}", 0), ("no time", 0)] {
            assert_eq!(culture_patterns(format), patterns, "{format}");
        }
    }
}
