//! The corpus test codeunits that run in BC's order (ADR-066 amendment 12, owner decision of 2026-11-09).
//!
//! The corpus runs in AL Runner's default order: every test codeunit starts with fresh SingleInstance state and the
//! install baseline's NumberSequence values. Some corpus codeunits exist to pin what carries from one test codeunit to
//! the next on BC. They are listed in `metrics/strict-order-codeunits.txt`, one codeunit citation token per line
//! (`citation.rs`; a line may end in a `#` comment, a `#` line is a comment). Each pass runs the listed test codeunits
//! once more, alone, with `--strict-order` (`RunOptions::strict_order`), and their cases take the outcome of that run.
//! They must pass there; no not-passing line is added for them.
//!
//! The list names codeunits, not files (corpus-detach step 4): `--check-citations` resolves every line at the pin and
//! `--rewrite-citations` follows a renamed codeunit at a bump. Entry points: `parse`, `load`, `codeunits` (the listed
//! test codeunits of an index). `main.rs` `StrictOrder::of` picks them per pass and `StrictOrder::adopt` runs them
//! alone with `strict_order`, then `CorpusRuntime::adopt_cases` gives their cases that run's outcomes.

use crate::citation::{self, Status};
use crate::corpus::CorpusIndex;
use std::collections::BTreeSet;
use std::path::Path;

/// Where the list lives, relative to the repository root.
pub const LIST: &str = "metrics/strict-order-codeunits.txt";

/// The codeunit names `text` lists. Every line that is not blank or a comment is one pinned citation token of a
/// codeunit, without a member or a cell, then nothing but an optional `#` comment; any other line is an error.
pub fn parse(text: &str) -> Result<Vec<String>, String> {
    text.lines()
        .enumerate()
        .map(|(n, line)| (n + 1, line.trim()))
        .filter(|(_, line)| !line.is_empty() && !line.starts_with('#'))
        .map(|(n, line)| {
            codeunit_of(line).ok_or_else(|| {
                format!(
                    "{LIST}:{n}: `{line}` is not one codeunit citation (`{}:\"<codeunit name>\"`)",
                    citation::PREFIX
                )
            })
        })
        .collect()
}

/// The codeunit `line` cites: one pinned token at its start, of a codeunit, without a member or a cell, then nothing
/// but an optional `#` comment.
fn codeunit_of(line: &str) -> Option<String> {
    let [f] = citation::find(line).try_into().ok()?;
    let rest = line[f.at.end..].trim_start();
    let c = f
        .citation
        .ok()
        .filter(|_| f.at.start == 0 && (rest.is_empty() || rest.starts_with('#')))?;
    (c.status == Status::Pinned && c.kind == "codeunit" && c.member.is_none() && c.cell.is_none()).then_some(c.object)
}

/// The list under `root`; empty when the file does not exist.
pub fn load(root: &Path) -> Result<Vec<String>, String> {
    match std::fs::read_to_string(root.join(LIST)) {
        Ok(text) => parse(&text),
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => Ok(Vec::new()),
        Err(e) => Err(format!("{LIST}: {e}")),
    }
}

/// The test codeunits of `index` whose name is one of `names` (AL compares names without case), among `ids`.
pub fn codeunits(names: &[String], index: &CorpusIndex, ids: impl IntoIterator<Item = u32>) -> BTreeSet<u32> {
    ids.into_iter()
        .filter(|id| {
            index
                .codeunits
                .get(id)
                .is_some_and(|cu| names.iter().any(|n| n.eq_ignore_ascii_case(&cu.name)))
        })
        .collect()
}

/// The listed names that name no test codeunit of `indexes` (one per corpus app). The citation check proves only that
/// an object of the name exists; a listed codeunit must also be a test codeunit, or it never runs.
pub fn not_test_codeunits<'a>(names: &'a [String], indexes: &[CorpusIndex]) -> Vec<&'a str> {
    names
        .iter()
        .filter(|n| {
            !indexes
                .iter()
                .any(|ix| ix.codeunits.values().any(|cu| n.eq_ignore_ascii_case(&cu.name)))
        })
        .map(String::as_str)
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::corpus::TestCodeunit;
    use std::path::PathBuf;

    /// A token as the list writes it (built here, so this file holds no token the citation check reads).
    fn token(rest: &str) -> String {
        format!("{}{rest}", citation::PREFIX)
    }

    #[test]
    fn the_list_reads_one_codeunit_token_per_line() {
        let text = format!(
            "# order probes\n\n{}  # P7\n  {}\n",
            token(":\"CU P7 B Reader\""),
            token(":codeunit:\"LT Y56 D1 Deletes\"")
        );
        assert_eq!(
            parse(&text),
            Ok(vec!["CU P7 B Reader".to_string(), "LT Y56 D1 Deletes".to_string()])
        );
    }

    /// A moved file must not drop a codeunit silently: a line is a codeunit token or the list does not load.
    #[test]
    fn a_line_that_is_not_one_codeunit_token_does_not_load() {
        for line in [
            "al-language/codeunits/TestCuP7BReader.al".to_string(),
            token(":\"CU P7 B Reader\"/P7_Reads"),
            token(":\"CU P7 B Reader\"#'cell'"),
            token(":table:\"LT Y56 Row\""),
            token("-pr1700:\"CU P7 B Reader\""),
            format!("{} {}", token(":\"A\""), token(":\"B\"")),
            format!("{} and more", token(":\"A\"")),
            format!("see {}", token(":\"A\"")),
        ] {
            let e = parse(&format!("# c\n{line}\n")).expect_err(&line);
            assert!(e.starts_with(&format!("{LIST}:2: `{line}`")), "{e}");
        }
    }

    #[test]
    fn a_codeunit_is_picked_by_its_name() {
        let mut ix = CorpusIndex::default();
        for (id, name) in [(1, "CU P7 B Reader"), (2, "CU P7 B Reader X"), (3, "Other")] {
            ix.codeunits.insert(
                id,
                TestCodeunit {
                    id,
                    name: name.into(),
                    area: "codeunits".into(),
                    file: PathBuf::from("/c/tests/al-language/codeunits/TestCuP7BReader.al"),
                    tests: vec![],
                },
            );
        }
        let names = vec!["cu p7 b reader".to_string()];
        assert_eq!(codeunits(&names, &ix, [1, 2, 3, 4]), BTreeSet::from([1]));
        // A name of no test codeunit (a helper codeunit, a typo the check would catch as unresolved) is reported.
        let names = vec!["Other".to_string(), "LT Y35 Probe Store".to_string()];
        assert_eq!(
            not_test_codeunits(&names, &[CorpusIndex::default(), ix]),
            ["LT Y35 Probe Store"]
        );
    }
}
