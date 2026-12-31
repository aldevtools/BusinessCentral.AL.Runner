//! The corpus test codeunits that run in BC's order (ADR-066 amendment 12, owner decision of 2026-11-09).
//!
//! The corpus runs in AL Runner's default order: every test codeunit starts with fresh SingleInstance state and the
//! install baseline's NumberSequence values. Some corpus codeunits exist to pin what carries from one test codeunit to
//! the next on BC. They are listed in `metrics/strict-order-codeunits.txt`, one codeunit citation token per line
//! (`citation.rs`; a line may end in a `#` comment, a `#` line is a comment). Each pass first runs the listed test
//! codeunits, after the unlisted ones that leave rows (ADR-070 amendment 1), with `--strict-order`
//! (`RunOptions::strict_order`), and the listed cases take the outcome of that run.
//! They must pass there; no not-passing line is added for them.
//!
//! The list names codeunits, not files (corpus-detach step 4): `--check-citations` resolves every line at the pin and
//! `--rewrite-citations` follows a renamed codeunit at a bump. Entry points: `parse`, `load`, `codeunits` (the listed
//! test codeunits of an index). `main.rs` `StrictOrder::of` picks them per pass, `CorpusRuntime::run_then_strict`
//! runs them, and `CorpusRuntime::adopt_cases` gives their cases that run's outcomes.
//!
//! ADR-070 decision 5 (al-runner issue 8943): a listed codeunit whose every case passes in both orders fails the run
//! (`passing_in_both`), except a writer (`<writer> writes-for <reader>`) its listed reader still needs. The nightly run
//! in BC's order names the codeunit of a default-list case that passes there and whether the list has it
//! (`default_passing_note`).

use crate::citation::{self, Status};
use crate::corpus::CorpusIndex;
use crate::oracle::{CaseId, OracleCase};
use crate::report::Outcome;
use std::collections::BTreeSet;
use std::path::Path;

/// Where the list lives, relative to the repository root.
pub const LIST: &str = "metrics/strict-order-codeunits.txt";

/// What `metrics/strict-order-codeunits.txt` lists.
#[derive(Debug, Default, PartialEq)]
pub struct List {
    /// The listed codeunit names, in list order, each once.
    pub codeunits: Vec<String>,
    /// (writer, reader) per writer line `<writer> writes-for <reader>`: a codeunit listed because it writes the state
    /// that `<reader>` reads, so the strict run holds the writer (al-runner issue 8943).
    writes_for: Vec<(String, String)>,
}

/// The list `text` holds. Every line that is not blank or a comment is one pinned citation token of a codeunit, without
/// a member or a cell, or two of them joined by ` writes-for `, then nothing but an optional `#` comment; any other
/// line is an error. A writer line lists its writer; its reader needs a line of its own.
pub fn parse(text: &str) -> Result<List, String> {
    let mut list = List::default();
    for (n, line) in text.lines().enumerate().map(|(n, line)| (n + 1, line.trim())) {
        if line.is_empty() || line.starts_with('#') {
            continue;
        }
        let (writer, reader) = codeunits_of(line).ok_or_else(|| {
            format!(
                "{LIST}:{n}: `{line}` is not one codeunit citation (`{}:\"<codeunit name>\"`, or two joined by \
                 ` writes-for `)",
                citation::PREFIX
            )
        })?;
        if let Some(reader) = reader {
            list.writes_for.push((writer.clone(), reader));
        }
        if !list.codeunits.iter().any(|c| c.eq_ignore_ascii_case(&writer)) {
            list.codeunits.push(writer);
        }
    }
    Ok(list)
}

/// The codeunit `line` cites, and the reader when it is a writer line: a pinned codeunit token at its start, optionally
/// ` writes-for ` and a second one, then nothing but an optional `#` comment.
fn codeunits_of(line: &str) -> Option<(String, Option<String>)> {
    let found = citation::find(line);
    let ends_line = |end: usize| {
        let rest = line[end..].trim_start();
        rest.is_empty() || rest.starts_with('#')
    };
    match found.as_slice() {
        [f] if f.at.start == 0 && ends_line(f.at.end) => Some((codeunit(f)?, None)),
        [w, r] if w.at.start == 0 && line[w.at.end..r.at.start].trim() == "writes-for" && ends_line(r.at.end) => {
            Some((codeunit(w)?, Some(codeunit(r)?)))
        }
        _ => None,
    }
}

/// The codeunit `f` cites: a pinned token of a codeunit, without a member or a cell.
fn codeunit(f: &citation::Found) -> Option<String> {
    let c = f.citation.as_ref().ok()?;
    (c.status == Status::Pinned && c.kind == "codeunit" && c.member.is_none() && c.cell.is_none())
        .then(|| c.object.clone())
}

/// The list under `root`; empty when the file does not exist.
pub fn load(root: &Path) -> Result<List, String> {
    match std::fs::read_to_string(root.join(LIST)) {
        Ok(text) => parse(&text),
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => Ok(List::default()),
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

/// The outcome a run recorded for a case, `None` when it recorded none.
pub type Recorded<'a> = dyn Fn(&CaseId) -> Option<Outcome> + 'a;

/// ADR-070 decision 5, second rule (al-runner issue 8943): the listed codeunits whose every oracle case passes in the
/// default order (`default`, what the run recorded before the strict run's outcome replaced it) and in BC's order
/// (`strict`). A codeunit with a case either run did not record (not selected, or not adopted) is not decided. A writer
/// (`writes-for`) is left out while its reader is listed and not found itself: the strict run needs the writer.
pub fn passing_in_both(
    list: &List,
    index: &CorpusIndex,
    all: &[OracleCase],
    default: &Recorded<'_>,
    strict: &Recorded<'_>,
) -> Vec<String> {
    let same = |a: &String, b: &String| a.eq_ignore_ascii_case(b);
    let found: Vec<&String> = list
        .codeunits
        .iter()
        .filter(|name| {
            let ids = codeunits(std::slice::from_ref(*name), index, all.iter().map(|c| c.id.codeunit));
            let mut cases = all.iter().filter(|c| ids.contains(&c.id.codeunit)).peekable();
            cases.peek().is_some()
                && cases.all(|c| {
                    matches!(default(&c.id), Some(Outcome::Pass)) && matches!(strict(&c.id), Some(Outcome::Pass))
                })
        })
        .collect();
    let held = |name: &String| {
        list.writes_for.iter().any(|(writer, reader)| {
            same(writer, name)
                && list.codeunits.iter().any(|c| same(c, reader))
                && !found.iter().any(|f| same(f, reader))
        })
    };
    found
        .iter()
        .filter(|name| !held(name))
        .map(|name| name.to_string())
        .collect()
}

/// The error line of a codeunit [`passing_in_both`] found.
pub fn passing_in_both_line(codeunit: &str) -> String {
    format!(
        "{LIST}: every case of codeunit \"{codeunit}\" passes in the default order and in BC's order; delete its line \
         (ADR-070 decision 5)"
    )
}

/// ADR-070 decision 5, reverse direction (al-runner issue 8943): the note after a default-list case that passes in
/// BC's order, ` ("<codeunit name>")`, with `, not on metrics/strict-order-codeunits.txt` when the list lacks the
/// codeunit: a case that passes only in BC's order may belong on the list. Empty when `index` has no such codeunit.
pub fn default_passing_note(list: &List, index: &CorpusIndex, codeunit: u32) -> String {
    let Some(name) = index.codeunits.get(&codeunit).map(|cu| &cu.name) else {
        return String::new();
    };
    match codeunits(&list.codeunits, index, [codeunit]).is_empty() {
        true => format!(" (\"{name}\", not on {LIST})"),
        false => format!(" (\"{name}\")"),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::corpus::TestCodeunit;
    use std::path::PathBuf;

    /// A token as the list writes it (built here, so this file holds no token the citation check reads).
    fn token(name: &str) -> String {
        format!("{}:\"{name}\"", citation::PREFIX)
    }

    fn names(list: &[&str]) -> Vec<String> {
        list.iter().map(|s| s.to_string()).collect()
    }

    #[test]
    fn the_list_reads_one_codeunit_token_per_line() {
        let text = format!(
            "# order probes\n\n{}  # P7\n  {}:codeunit:\"LT Y56 D1 Deletes\"\n",
            token("CU P7 B Reader"),
            citation::PREFIX
        );
        assert_eq!(
            parse(&text).map(|l| l.codeunits),
            Ok(names(&["CU P7 B Reader", "LT Y56 D1 Deletes"]))
        );
    }

    /// A moved file must not drop a codeunit silently: a line is a codeunit token (or a writer line) or the list does
    /// not load.
    #[test]
    fn a_line_that_is_not_one_codeunit_token_does_not_load() {
        let p = citation::PREFIX;
        for line in [
            "al-language/codeunits/TestCuP7BReader.al".to_string(),
            format!("{p}:\"CU P7 B Reader\"/P7_Reads"),
            format!("{p}:\"CU P7 B Reader\"#'cell'"),
            format!("{p}:table:\"LT Y56 Row\""),
            format!("{p}-pr1700:\"CU P7 B Reader\""),
            format!("{} {}", token("A"), token("B")),
            format!("{} reads-for {}", token("A"), token("B")),
            format!("{} writes-for {} {}", token("A"), token("B"), token("C")),
            format!("{} writes-for {p}:table:\"T\"", token("A")),
            format!("{} writes-for", token("A")),
            format!("{} and more", token("A")),
            format!("see {}", token("A")),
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
                    app: 0,
                    id,
                    name: name.into(),
                    area: "codeunits".into(),
                    file: PathBuf::from("/c/tests/al-language/codeunits/TestCuP7BReader.al"),
                    tests: vec![],
                },
            );
        }
        let listed = names(&["cu p7 b reader"]);
        assert_eq!(codeunits(&listed, &ix, [1, 2, 3, 4]), BTreeSet::from([1]));
        // A name of no test codeunit (a helper codeunit, a typo the check would catch as unresolved) is reported.
        let listed = names(&["Other", "LT Y35 Probe Store"]);
        assert_eq!(
            not_test_codeunits(&listed, &[CorpusIndex::default(), ix]),
            ["LT Y35 Probe Store"]
        );
    }

    fn index_of(codeunits: &[(u32, &str)]) -> CorpusIndex {
        let mut ix = CorpusIndex::default();
        for (id, name) in codeunits {
            ix.codeunits.insert(
                *id,
                TestCodeunit {
                    app: 0,
                    id: *id,
                    name: name.to_string(),
                    area: "codeunits".into(),
                    file: PathBuf::from("/c/tests/a/All.al"),
                    tests: vec![],
                },
            );
        }
        ix
    }

    fn case(cu: u32, name: &str) -> OracleCase {
        OracleCase {
            id: CaseId {
                codeunit: cu,
                name: name.into(),
            },
            bc_failed: false,
            bc_skipped: false,
        }
    }

    fn list_of(lines: &[String]) -> List {
        parse(&lines.join("\n")).unwrap()
    }

    /// Al-runner issue 8943: a listed codeunit is reported only when every case passes in both orders.
    #[test]
    fn a_listed_codeunit_whose_every_case_passes_in_both_orders_is_reported() {
        let ix = index_of(&[
            (1, "Both"),
            (2, "Only Strict"),
            (3, "Partly"),
            (4, "Unrun"),
            (5, "No Cases"),
        ]);
        let all = [
            case(1, "P"),
            case(1, "Q"),
            case(2, "P"),
            case(3, "P"),
            case(3, "Q"),
            case(4, "P"),
        ];
        let list = list_of(&["Both", "Only Strict", "Partly", "Unrun", "No Cases"].map(token));
        // Default order: 2 fails, 3.Q fails, 4 was not run (not adopted); BC's order: all pass.
        let default = |c: &CaseId| match (c.codeunit, c.name.as_str()) {
            (2, _) | (3, "Q") => Some(Outcome::Fail("fresh state".into())),
            (4, _) => None,
            _ => Some(Outcome::Pass),
        };
        let strict = |_: &CaseId| Some(Outcome::Pass);
        assert_eq!(passing_in_both(&list, &ix, &all, &default, &strict), ["Both"]);
        // A case that fails in BC's order keeps its codeunit off the report too.
        let strict_q = |c: &CaseId| {
            Some(if c.name == "Q" {
                Outcome::Fail("x".into())
            } else {
                Outcome::Pass
            })
        };
        assert!(passing_in_both(&list, &ix, &all, &default, &strict_q).is_empty());
    }

    /// Al-runner issue 8943: a writer line (`<writer> writes-for <reader>`) keeps the writer listed while its reader is
    /// listed and not itself reported; a writer whose reader is off the list or passes in both orders is reported. A
    /// writer of two readers is held while either needs it.
    #[test]
    fn a_writer_is_reported_only_when_its_reader_does_not_hold_it() {
        let ix = index_of(&[(1, "Setter"), (2, "Reader"), (3, "Lone"), (4, "Reader Two")]);
        let all = [case(1, "W"), case(2, "R"), case(3, "W"), case(4, "R")];
        let w = |writer: &str, reader: &str| format!("{} writes-for {}", token(writer), token(reader));
        let list = list_of(&[
            w("Setter", "Reader"),
            w("Setter", "Reader Two"),
            token("Reader"),
            token("Reader Two"),
            w("Lone", "Unlisted"),
        ]);
        assert_eq!(list.codeunits, names(&["Setter", "Reader", "Reader Two", "Lone"]));
        let strict = |_: &CaseId| Some(Outcome::Pass);
        // Reader fails in the default order: it holds its writer; the writer of an unlisted reader is reported.
        let fails = |cu: u32| {
            move |c: &CaseId| {
                Some(if c.codeunit == cu {
                    Outcome::Fail("fresh".into())
                } else {
                    Outcome::Pass
                })
            }
        };
        assert_eq!(
            passing_in_both(&list, &ix, &all, &fails(2), &strict),
            ["Reader Two", "Lone"]
        );
        assert_eq!(
            passing_in_both(&list, &ix, &all, &fails(4), &strict),
            ["Reader", "Lone"]
        );
        // Both readers pass in both orders too: they and their writer are reported.
        let default_all = |_: &CaseId| Some(Outcome::Pass);
        assert_eq!(
            passing_in_both(&list, &ix, &all, &default_all, &strict),
            ["Setter", "Reader", "Reader Two", "Lone"]
        );
    }

    /// Al-runner issue 8943, reverse direction: a default-list case that passes in BC's order names its codeunit and
    /// whether the list has it.
    #[test]
    fn a_default_passing_case_names_its_codeunit_and_whether_it_is_listed() {
        let ix = index_of(&[(1, "Listed"), (2, "Unlisted")]);
        let list = list_of(&[token("Listed")]);
        assert_eq!(default_passing_note(&list, &ix, 1), " (\"Listed\")");
        assert_eq!(
            default_passing_note(&list, &ix, 2),
            " (\"Unlisted\", not on metrics/strict-order-codeunits.txt)"
        );
        assert_eq!(default_passing_note(&list, &ix, 3), "");
    }
}
