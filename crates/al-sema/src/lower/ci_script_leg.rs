//! What the corpus CI script reads in the source of a test codeunit to choose its leg, and the lowered program does not
//! keep: a `[Test]` procedure whose text, comments included, names one of Microsoft's test runner codeunits. The script
//! (bc-linux `scripts/classify-handler-codeunits.py`, rule (f)) runs such a codeunit under runner 130450 on a session
//! with a client, not on the TestRunnerHub. al-testrun `runtime/hub_leg.rs` `takes_hub` owns the choice. The script's
//! text rule is `TEST_RUNNER_NAME_RE` (:145, used at :338) at 89312e88f044, and reads `Mgt.` and `Isol.` alike.
//!
//! Pin: corpus:"RecRef Get Caller Classic" (the file header of RecRefGetCallerReads.Codeunit.al: the comment naming the
//! codeunit routes it to the classic runner on the 28 series and later).

use super::*;

use al_syntax::SyntaxKind;
use al_syntax::ast::Object;

/// The synthetic property of a test codeunit whose test code names a test runner codeunit (none otherwise).
pub(crate) fn properties(obj: &Object, props: &[(String, String)]) -> Option<(String, String)> {
    let is_test = props
        .iter()
        .any(|(k, v)| k.eq_ignore_ascii_case("Subtype") && v.trim().eq_ignore_ascii_case("Test"));
    let names = is_test
        && obj.routines().any(|r| {
            r.attributes().any(|a| a.name().eq_ignore_ascii_case("Test")) && names_runner(&code_and_comments(&r))
        });
    names.then(|| (ir::CI_SCRIPT_NAMES_TEST_RUNNER.to_string(), "Yes".to_string()))
}

/// The text from the `procedure` keyword to the last `end`, without the branches the preprocessor disabled.
fn code_and_comments(routine: &al_syntax::ast::Routine) -> String {
    let tokens: Vec<_> = routine
        .0
        .descendants_with_tokens()
        .filter_map(|e| e.into_token())
        .filter(|t| t.kind() != SyntaxKind::DisabledText)
        .collect();
    let from = tokens
        .iter()
        .position(|t| t.text().eq_ignore_ascii_case("procedure"))
        .unwrap_or(0);
    let to = tokens
        .iter()
        .rposition(|t| t.text().eq_ignore_ascii_case("end"))
        .map_or(tokens.len(), |i| i + 1);
    tokens[from..to.max(from)].iter().map(|t| t.text()).collect()
}

/// `\bTest\s+Runner\s+-\s+(Mgt\.|Isol\.)` on one line, in any case.
fn names_runner(text: &str) -> bool {
    text.lines().any(|line| {
        let line = line.to_ascii_lowercase();
        line.match_indices("test").any(|(at, word)| {
            let inside_word = line[..at]
                .chars()
                .next_back()
                .is_some_and(|c| c.is_alphanumeric() || c == '_');
            let spaced = |rest: &str, next: &str| {
                let after = rest.trim_start();
                (after.len() < rest.len())
                    .then(|| after.strip_prefix(next).map(str::to_string))
                    .flatten()
            };
            !inside_word
                && spaced(&line[at + word.len()..], "runner")
                    .and_then(|rest| spaced(&rest, "-"))
                    .is_some_and(|rest| spaced(&rest, "mgt.").is_some() || spaced(&rest, "isol.").is_some())
        })
    })
}

#[cfg(test)]
mod tests {
    use super::names_runner;

    #[test]
    fn a_line_that_names_a_test_runner_codeunit_counts() {
        for text in [
            "        // routed to the classic runner: Test Runner - Mgt.",
            "    X := 'from the object Test Runner - Mgt.';",
            "// TEST  RUNNER - Isol. Codeunit",
        ] {
            assert!(names_runner(text), "{text}");
        }
        for text in [
            "// the classic test runner",
            "// Test Runner -Mgt.",
            "// LatestTest Runner - Mgt.",
            "// Test Runner\n- Mgt.",
            "// Test Runner - Management",
        ] {
            assert!(!names_runner(text), "{text}");
        }
    }
}
