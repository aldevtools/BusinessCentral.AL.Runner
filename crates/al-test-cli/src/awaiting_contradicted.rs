//! The contradicted rows of `metrics/awaiting-pending.txt` (ADR-081 amendment 2, point 3): the landed assumptions whose
//! pin shows a wrong value that main already gives. Such a value does not block a bump. Its cases stay on the
//! not-passing lists, the assumption and its flagged passes stay, and an issue with the label `wrong-result` tracks it.
//!
//! Per assumption, sorted, one row `<id> contradicted <issue>` (`-` until a person has opened the issue) and below it one
//! row `<id> contradicted-case <major> <suite or -> <codeunit> <test>` per wrong case. The rows share the file, its pin
//! and its one atomic write with the serving list (`awaiting_pending.rs` owns the file; this module owns the rows). A
//! bump (`--update-awaiting-pending` at a new pin) adds rows; at the same pin that command only deletes them. A case row
//! put in by hand at the same pin (copied from the check's output) is the one exception of the ratchet. A `pull_request`
//! run of CI proves, at every pin, that main ends each added case wrongly too: it runs main's binary, with main's own list
//! and .NET sidecar, on the tree of the pull request and looks for the same case rows in its output
//! (`tools/contradicted_assumptions.py --added`). So a change of the runtime cannot record a case it makes wrong, also
//! not one of an assumption that has a row for another case. The rows hold the case, not the value: another wrong value
//! for a case that main ends wrongly is not seen (that case is no pass on main either).
//!
//! A `push` run compares nothing, also not the one of the bump bot's branch `corpus-bump/**`. The rows are compared
//! before they reach main all the same: the bump lands through a merge train (`docs/agents/workflow.md`), and the
//! train's pull request runs the step. A person's push to the bot's branch (for a new issue number) runs it too.
//!
//! The check fails on a contradicted assumption without a row or without an issue number and on a wrong case without a
//! row (`problems`), and on a row whose assumption or case is not wrong any more (`check`). That the issue is open and
//! has the label needs the network, so `tools/contradicted_assumptions.py` checks it in CI. Pure functions. Entry points:
//! `parse`, `problems`, `check`, `update`.

use std::collections::{BTreeMap, BTreeSet};

/// The second word of an assumption's row.
pub const WORD: &str = "contradicted";
/// The second word of a case row.
pub const CASE_WORD: &str = "contradicted-case";
/// The suite word of a case of the main app.
const MAIN_SUITE: &str = "-";

/// The comment above the rows in the file.
pub const HEADER: &str = "# contradicted (ADR-081 amendment 2, point 3): landed assumptions whose pin shows a wrong value that main already gives.\n\
# id `contradicted` wrong-result-issue (`-` until it is open), then id `contradicted-case` major suite codeunit test per\n\
# wrong case; a row goes when the wrong value is fixed.\n";

/// One oracle case of a test app (`suite`, empty for the main app) on one BC major.
#[derive(Debug, Clone, PartialEq, Eq, PartialOrd, Ord)]
pub struct Case {
    pub major: u16,
    pub suite: String,
    pub codeunit: u32,
    pub test: String,
}

/// The rows of one assumption: its `wrong-result` issue and its wrong cases.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Row {
    pub issue: Option<u32>,
    pub cases: BTreeSet<Case>,
}

/// The rows by assumption id.
pub type Rows = BTreeMap<String, Row>;
/// What a run found: the contradicted ids with their wrong oracle cases. A must-not-compile case is none of them: it
/// fails the check by itself (`awaiting::Verdict::blocks`).
pub type Now = BTreeMap<String, BTreeSet<Case>>;

/// The row of wrong case `c` of assumption `id`, as it stands in the file and in the output of the check.
pub fn case_row(id: &str, c: &Case) -> String {
    let suite = if c.suite.is_empty() { MAIN_SUITE } else { &c.suite };
    format!("{id} {CASE_WORD} {} {suite} {} {}", c.major, c.codeunit, c.test)
}

/// A case row read (the test name may hold spaces): `None` when `line` is no case row. Only a line equal to what
/// `case_row` writes is read (no `+29`): CI compares the rows as text.
fn parse_case(line: &str) -> Option<Result<(&str, Case), String>> {
    let (id, rest) = line.split_once(' ')?;
    let rest = rest.strip_prefix(CASE_WORD)?.strip_prefix(' ')?;
    let mut words = rest.splitn(4, ' ');
    let mut case = || {
        Some(Case {
            major: words.next()?.parse().ok()?,
            suite: Some(words.next()?)
                .filter(|s| *s != MAIN_SUITE)
                .unwrap_or("")
                .to_string(),
            codeunit: words.next()?.parse().ok()?,
            test: words.next()?.to_string(),
        })
    };
    Some(
        case()
            .filter(|c| !c.test.is_empty() && !c.test.starts_with(' ') && case_row(id, c) == line)
            .map(|c| (id, c))
            .ok_or_else(|| format!("`{line}` is not `<id> {CASE_WORD} <major> <suite or -> <codeunit> <test>`")),
    )
}

/// The rows among `lines`, and the other lines; an error names the row.
pub fn parse<'a>(lines: impl Iterator<Item = &'a str>) -> Result<(Rows, Vec<&'a str>), String> {
    let (mut rows, mut cases, mut others) = (Rows::new(), Now::new(), Vec::new());
    for l in lines {
        if let Some(case) = parse_case(l) {
            let (id, case) = case?;
            if !cases.entry(id.to_string()).or_default().insert(case) {
                return Err(format!("two `{l}` rows"));
            }
        } else if let [id, WORD, issue] = l.split(' ').collect::<Vec<_>>()[..] {
            let issue = match issue {
                "-" => None,
                n => Some(
                    n.parse()
                        .map_err(|_| format!("`{l}` is not `<id> {WORD} <issue number or ->`"))?,
                ),
            };
            let row = Row {
                issue,
                cases: BTreeSet::new(),
            };
            if rows.insert(id.to_string(), row).is_some() {
                return Err(format!("two `{id} {WORD}` rows"));
            }
        } else {
            others.push(l);
        }
    }
    for (id, cases) in cases {
        rows.get_mut(&id)
            .ok_or_else(|| format!("`{id} {CASE_WORD}` rows without an `{id} {WORD} <issue>` row"))?
            .cases = cases;
    }
    Ok((rows, others))
}

/// The rows with their comment, as they stand in the file (nothing for no row).
pub fn render(rows: &Rows) -> String {
    if rows.is_empty() {
        return String::new();
    }
    let mut s = HEADER.to_string();
    for (id, row) in rows {
        let issue = row.issue.map_or("-".to_string(), |n| n.to_string());
        s.push_str(&format!("{id} {WORD} {issue}\n"));
        for c in &row.cases {
            s.push_str(&case_row(id, c));
            s.push('\n');
        }
    }
    s
}

/// What the rows list, as the result of a run.
pub fn listed(rows: &Rows) -> Now {
    rows.iter().map(|(id, r)| (id.clone(), r.cases.clone())).collect()
}

/// Why assumption `id`, contradicted by `cases`, still fails the check: it has no row in the file `path`, its row no
/// issue, or a case no row.
pub fn problems(path: &str, rows: &Rows, id: &str, cases: &BTreeSet<Case>) -> Vec<String> {
    let Some(row) = rows.get(id) else {
        return vec![format!(
            "assumption `{id}`: the pin contradicts it and {path} has no `{id} {WORD} <issue>` row: only a corpus bump adds one, \
             for a wrong value that main already gives (ADR-081 amendment 2); else fix the code"
        )];
    };
    let no_issue = row.issue.is_none().then(|| {
        format!(
            "assumption `{id}`: its row in {path} names no issue: open one with the label `wrong-result` and replace the `-` by its number"
        )
    });
    let no_row = cases.difference(&row.cases).map(|c| {
        format!(
            "assumption `{id}`: {path} has no row `{}`: only a corpus bump adds a wrong case, for a wrong value that main \
             already gives (ADR-081 amendment 2); else fix the code",
            case_row(id, c)
        )
    });
    no_issue.into_iter().chain(no_row).collect()
}

/// One message per row whose id is not contradicted `now`, or whose case is not wrong `now`. An id in `kept` (an entry
/// the run did not compare) gives none.
pub fn check(path: &str, rows: &Rows, now: &Now, kept: &BTreeSet<String>) -> Vec<String> {
    let mut out = Vec::new();
    for (id, row) in rows.iter().filter(|(id, _)| !kept.contains(*id)) {
        match now.get(id) {
            None => out.push(format!(
                "assumption `{id}` is listed in {path} as contradicted but is not any more: delete its rows \
                 by hand (until the next corpus bump)"
            )),
            Some(cases) => out.extend(row.cases.difference(cases).map(|c| {
                format!(
                    "{path}: the case of `{}` is not wrong any more: delete the row by hand (until the next corpus bump)",
                    case_row(id, c)
                )
            })),
        }
    }
    out
}

/// How many case rows `now` has that `was` has not.
pub fn added_cases(was: &Rows, now: &Rows) -> usize {
    now.iter()
        .flat_map(|(id, row)| row.cases.iter().map(move |c| (id, c)))
        .filter(|(id, c)| !was.get(*id).is_some_and(|r| r.cases.contains(c)))
        .count()
}

/// The rows to write: per id of `now` the issue it has and its wrong cases, and every row of an id in `kept`. With
/// `new_pin` false no row may be added.
pub fn update(path: &str, rows: &Rows, new_pin: bool, now: &Now, kept: &BTreeSet<String>) -> Result<Rows, String> {
    let mut added = Vec::new();
    let mut out: Rows = rows
        .iter()
        .filter(|(id, _)| kept.contains(*id))
        .map(|(id, r)| (id.clone(), r.clone()))
        .collect();
    for (id, cases) in now {
        let old = rows.get(id);
        if old.is_none() {
            added.push(id.clone());
        }
        let new = cases.iter().filter(|c| old.is_none_or(|r| !r.cases.contains(c)));
        added.extend(new.map(|c| case_row(id, c)));
        let row = out.entry(id.clone()).or_default();
        row.issue = old.and_then(|r| r.issue);
        row.cases.extend(cases.iter().cloned());
    }
    if !new_pin && !added.is_empty() {
        return Err(format!(
            "{path}: the corpus pin did not move, so no contradicted assumption or case may be added (ADR-081): {}",
            added.join(", ")
        ));
    }
    Ok(out)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn ids(v: &[&str]) -> BTreeSet<String> {
        v.iter().map(|s| s.to_string()).collect()
    }

    fn case(major: u16, suite: &str, test: &str) -> Case {
        Case {
            major,
            suite: suite.to_string(),
            codeunit: 50100,
            test: test.to_string(),
        }
    }

    fn rows(v: &[(&str, Option<u32>, &[Case])]) -> Rows {
        let row = |issue, cases: &[Case]| Row {
            issue,
            cases: cases.iter().cloned().collect(),
        };
        v.iter().map(|(id, n, c)| (id.to_string(), row(*n, c))).collect()
    }

    fn now(v: &[(&str, &[Case])]) -> Now {
        v.iter()
            .map(|(id, c)| (id.to_string(), c.iter().cloned().collect()))
            .collect()
    }

    #[test]
    fn rows_are_read_as_they_are_written() {
        let r = rows(&[
            (
                "a",
                Some(7),
                &[case(28, "", "A test, with spaces"), case(29, "iso", "T")],
            ),
            ("b", None, &[]),
        ]);
        let text = render(&r);
        assert_eq!(
            text,
            format!(
                "{HEADER}a contradicted 7\na contradicted-case 28 - 50100 A test, with spaces\n\
                 a contradicted-case 29 iso 50100 T\nb contradicted -\n"
            )
        );
        let lines = || text.lines().filter(|l| !l.starts_with('#'));
        assert_eq!(parse(lines().chain(["serving"])).unwrap(), (r, vec!["serving"]));
        for bad in [
            "a contradicted-case 28 - 50100",
            "a contradicted-case x - 50100 T",
            "a contradicted-case 29 iso 50100 T",
            // Only the form `case_row` writes: `tools/contradicted_assumptions.py` reads no other.
            "a contradicted-case +29 - 50100 T",
            "a contradicted-case 29 - 050100 T",
            "a contradicted-case 29 - 50100 ",
            "c contradicted-case 29 - 50100 T",
            "a contradicted 8",
            "c contradicted x",
        ] {
            assert!(parse(lines().chain([bad])).is_err(), "{bad}");
        }
    }

    /// Condition (c) of the check: a contradicted assumption needs a row with an issue number, and a row per case.
    #[test]
    fn a_contradicted_id_without_a_row_an_issue_or_a_case_row_is_a_problem() {
        let (a, b) = (case(29, "", "A"), case(28, "", "B"));
        let r = rows(&[("linked", Some(7), std::slice::from_ref(&a)), ("open", None, &[])]);
        let wrong = |c: &[Case]| c.iter().cloned().collect::<BTreeSet<_>>();
        let of = |id, c: &[Case]| problems("F", &r, id, &wrong(c));
        assert_eq!(of("linked", std::slice::from_ref(&a)), Vec::<String>::new());
        assert!(of("open", &[])[0].contains("names no issue"));
        assert!(of("absent", &[])[0].contains("has no `absent contradicted"));
        let found = of("linked", &[a, b]);
        assert_eq!(found.len(), 1, "{found:?}");
        assert!(
            found[0].contains("has no row `linked contradicted-case 28 - 50100 B`"),
            "{found:?}"
        );
    }

    #[test]
    fn only_a_new_pin_adds_a_row_and_an_update_keeps_the_issue() {
        let (a, b, k) = (case(29, "", "A"), case(28, "", "B"), case(27, "", "K"));
        let old = rows(&[
            ("a", Some(7), &[a.clone(), k.clone()]),
            ("gone", Some(8), &[]),
            ("kept", Some(9), std::slice::from_ref(&k)),
        ]);
        let kept = ids(&["kept"]);
        let just_a = std::slice::from_ref(&a);
        let refused = |n: &Now| update("F", &old, false, n, &kept).unwrap_err();
        let err = refused(&now(&[("a", just_a), ("b", &[])]));
        assert!(err.ends_with("(ADR-081): b"), "{err}");
        // An id that has a row does not carry a new case in.
        let two = [a.clone(), b.clone()];
        let err = refused(&now(&[("a", &two)]));
        assert!(err.ends_with("(ADR-081): a contradicted-case 28 - 50100 B"), "{err}");
        let err = refused(&now(&[("kept", just_a)]));
        assert!(err.ends_with("kept contradicted-case 29 - 50100 A"), "{err}");
        assert_eq!(
            update(
                "F",
                &old,
                true,
                &now(&[("a", &two), ("b", just_a), ("kept", just_a)]),
                &kept
            )
            .unwrap(),
            rows(&[
                ("a", Some(7), &two),
                ("b", None, just_a),
                ("kept", Some(9), &[a.clone(), k.clone()])
            ])
        );
        assert_eq!(
            update("F", &old, false, &now(&[("a", just_a)]), &kept).unwrap(),
            rows(&[("a", Some(7), just_a), ("kept", Some(9), &[k])])
        );
    }

    #[test]
    fn a_row_of_a_fixed_assumption_or_case_is_stale() {
        let (a, b) = (case(29, "", "A"), case(28, "", "B"));
        let both = [a.clone(), b];
        let old = rows(&[("a", Some(7), &both), ("gone", Some(8), &[]), ("kept", Some(9), &both)]);
        let found = check(
            "F",
            &old,
            &now(&[("a", std::slice::from_ref(&a)), ("kept", std::slice::from_ref(&a))]),
            &ids(&["kept"]),
        );
        assert_eq!(found.len(), 2, "{found:?}");
        assert!(found[0].contains("`a contradicted-case 28 - 50100 B`"), "{found:?}");
        assert!(found[1].contains("`gone`"), "{found:?}");
    }
}
