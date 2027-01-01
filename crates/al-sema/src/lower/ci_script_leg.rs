//! What the corpus CI script reads in the source of a test codeunit to choose its leg, and the lowered program does not
//! keep. The script (bc-linux `scripts/classify-handler-codeunits.py` at 89312e88f044) reads the source line by line, and
//! runs the codeunit under runner 130450 on a session with a client, not on the TestRunnerHub, when a test procedure
//!
//! - has a `TestPermissions` attribute other than `Disabled` or `InheritFromTestCodeunit` (:346-:351), or
//! - names one of Microsoft's test runner codeunits, comments included (`TEST_RUNNER_NAME_RE` :145, :338).
//!
//! An attribute counts only when it is alone on its line (`ATTR_LINE` :122). So a `[Test]` that shares its line is no
//! test procedure to the script, and neither rule reads it. al-testrun `runtime/hub_leg.rs` `takes_hub` owns the choice.
//!
//! Pin: corpus:"RecRef Get Caller Classic" (the file header of RecRefGetCallerReads.Codeunit.al: the comment naming the
//! codeunit routes it to the classic runner on the 28 series and later).

use super::*;

use al_syntax::SyntaxKind;
use al_syntax::ast::Object;

/// The synthetic property of a test codeunit one of the script's two source rules moves (none otherwise).
pub(crate) fn properties(obj: &Object, props: &[(String, String)]) -> Option<(String, String)> {
    let is_test = props
        .iter()
        .any(|(k, v)| k.eq_ignore_ascii_case("Subtype") && v.trim().eq_ignore_ascii_case("Test"));
    (is_test && moves(&compiled_text(obj))).then(|| (ir::CI_SCRIPT_CLASSIC_RUNNER.to_string(), "Yes".to_string()))
}

/// The object's source lines without the directives and the branches the preprocessor disabled.
fn compiled_text(obj: &Object) -> String {
    obj.0
        .descendants_with_tokens()
        .filter_map(|e| e.into_token())
        .map(|t| match t.kind() {
            SyntaxKind::Directive => String::new(),
            SyntaxKind::DisabledText => "\n".repeat(t.text().matches('\n').count()),
            _ => t.text().to_string(),
        })
        .collect()
}

/// The script's scan of one codeunit: a test procedure runs from its `procedure` line to the first `end;` line that is
/// not indented further.
fn moves(text: &str) -> bool {
    let mut attributes: Vec<(String, &str)> = Vec::new();
    let mut lines = text.lines();
    while let Some(line) = lines.next() {
        if let Some((name, value)) = attribute_line(line) {
            attributes.push((name, value));
        } else if is_procedure_line(line) {
            let test = attributes.iter().any(|(name, _)| name == "test");
            let permissions = attributes
                .iter()
                .find(|(name, value)| name == "testpermissions" && !value.is_empty());
            let own = permissions.is_some_and(|(_, value)| {
                !["Disabled", "InheritFromTestCodeunit"]
                    .iter()
                    .any(|kept| value.eq_ignore_ascii_case(kept))
            });
            attributes.clear();
            if !test {
                continue;
            }
            let end = |l: &&str| l.trim().eq_ignore_ascii_case("end;") && indent(l) <= indent(line);
            // The `procedure` line itself is not part of the body.
            // `fold`, not `any`: every body line is consumed, also after a hit.
            let body = lines.by_ref().take_while(|l| !end(l));
            let named = body.fold(false, |named, l| named | names_runner(l));
            if own || named {
                return true;
            }
        } else if !line.trim().is_empty() && !line.trim_start().starts_with("//") {
            attributes.clear();
        }
    }
    false
}

fn indent(line: &str) -> usize {
    line.chars().take_while(|c| c.is_whitespace()).count()
}

/// A line that is one attribute and nothing else: its name in lower case and its argument as written.
fn attribute_line(line: &str) -> Option<(String, &str)> {
    let inner = line.trim().strip_prefix('[')?.strip_suffix(']')?.trim();
    let end = inner.find(|c: char| !c.is_ascii_alphabetic()).unwrap_or(inner.len());
    let (name, rest) = (&inner[..end], inner[end..].trim_start());
    let argument = if rest.is_empty() {
        ""
    } else {
        rest.strip_prefix('(')?.strip_suffix(')')?
    };
    (!name.is_empty() && !argument.contains(')')).then(|| (name.to_ascii_lowercase(), argument.trim()))
}

/// `[local|internal|protected] procedure Name(` at the start of the line.
fn is_procedure_line(line: &str) -> bool {
    let mut words = line.split_whitespace();
    let mut word = words.next();
    if word.is_some_and(|w| {
        ["local", "internal", "protected"]
            .iter()
            .any(|m| w.eq_ignore_ascii_case(m))
    }) {
        word = words.next();
    }
    word.is_some_and(|w| w.eq_ignore_ascii_case("procedure")) && line.contains('(')
}

/// `\bTest\s+Runner\s+-\s+(Mgt\.|Isol\.)` on one line, in any case.
fn names_runner(line: &str) -> bool {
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
}

#[cfg(test)]
mod tests {
    use super::{moves, names_runner};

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
            "// Test Runner - Management",
        ] {
            assert!(!names_runner(text), "{text}");
        }
    }

    #[test]
    fn an_attribute_counts_only_alone_on_its_line() {
        let test = |head: &str, body: &str| format!("    {head}\n    procedure P()\n    begin\n{body}\n    end;\n");
        let own = "[TestPermissions(TestPermissions::Restrictive)]";
        for text in [
            test(&format!("[Test]\n    {own}"), ""),
            test(&format!("{own}\n\n    // why\n    [ Test ]"), ""),
            test("[Test]", "        // Test Runner - Mgt."),
        ] {
            assert!(moves(&text), "{text}");
        }
        for text in [
            test(&format!("[Test] {own}"), "        // Test Runner - Mgt."),
            test(&format!("[Test]\n    {own} // why"), ""),
            test(&format!("{own}\n    var\n    [Test]"), ""),
            test("[Test]\n    [TestPermissions(Disabled)]", ""),
            test("[Test]\n    [TestPermissions(InheritFromTestCodeunit)]", ""),
            test(own, "        // Test Runner - Mgt."),
            test("[Test]", "        // Test Runner\n        - Mgt."),
        ] {
            assert!(!moves(&text), "{text}");
        }
    }
}
