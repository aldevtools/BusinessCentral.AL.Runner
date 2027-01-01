//! The contradicted rows of `metrics/awaiting-pending.txt` (ADR-081 amendment 2, point 3): the landed assumptions whose
//! pin shows a wrong value that main already gives. Such a value does not block a bump. Its cases stay on the
//! not-passing lists, the assumption and its flagged passes stay, and an issue with the label `wrong-result` tracks it.
//!
//! One row per assumption, sorted: `<id> contradicted <issue>` (`-` until a person has opened the issue). The rows share
//! the file, its pin and its one atomic write with the serving list (`awaiting_pending.rs` owns the file; this module
//! owns the rows). A bump (`--update-awaiting-pending` at a new pin) adds a row; at the same pin a row is only deleted
//! or gets its issue number, so a change of the runtime cannot record a wrong value it introduces.
//!
//! The check fails on a contradicted assumption without a row or without an issue number (`problem`), and on a row whose
//! assumption is not contradicted any more (`check`). That the issue is open and has the label needs the network, so
//! `tools/contradicted_assumptions.py` checks it in CI. Pure functions. Entry points: `parse`, `problem`, `check`, `update`.

use std::collections::{BTreeMap, BTreeSet};

/// The second word of a row.
pub const WORD: &str = "contradicted";

/// The comment above the rows in the file.
pub const HEADER: &str = "# contradicted (ADR-081 amendment 2, point 3): landed assumptions whose pin shows a wrong value that main already gives.\n\
# id `contradicted` wrong-result-issue (`-` until it is open); a row goes when the wrong value is fixed.\n";

/// The rows: assumption id to its `wrong-result` issue.
pub type Rows = BTreeMap<String, Option<u32>>;

/// The issue word of the row of `id` read; an error names the row.
pub fn parse(id: &str, issue: &str) -> Result<Option<u32>, String> {
    match issue {
        "-" => Ok(None),
        n => n
            .parse()
            .map(Some)
            .map_err(|_| format!("`{id} {WORD} {issue}` is not `<id> {WORD} <issue number or ->`")),
    }
}

/// The rows with their comment, as they stand in the file (nothing for no row).
pub fn render(rows: &Rows) -> String {
    if rows.is_empty() {
        return String::new();
    }
    let mut s = HEADER.to_string();
    for (id, issue) in rows {
        let issue = issue.map_or("-".to_string(), |n| n.to_string());
        s.push_str(&format!("{id} {WORD} {issue}\n"));
    }
    s
}

/// Why contradicted assumption `id` still fails the check: it has no row in the file `path`, or its row no issue.
pub fn problem(path: &str, rows: &Rows, id: &str) -> Option<String> {
    match rows.get(id) {
        Some(Some(_)) => None,
        Some(None) => Some(format!(
            "assumption `{id}`: its row in {path} names no issue: open one with the label `wrong-result` and replace the `-` by its number"
        )),
        None => Some(format!(
            "assumption `{id}`: the pin contradicts it and {path} has no `{id} {WORD} <issue>` row: only a corpus bump adds one, \
             for a wrong value that main already gives (ADR-081 amendment 2); else fix the code"
        )),
    }
}

/// One message per row whose id is not contradicted `now`. An id in `kept` (an entry the run did not compare) is none.
pub fn check(path: &str, rows: &Rows, now: &BTreeSet<String>, kept: &BTreeSet<String>) -> Vec<String> {
    rows.keys()
        .filter(|id| !now.contains(*id) && !kept.contains(*id))
        .map(|id| {
            format!(
                "assumption `{id}` is listed in {path} as contradicted but is not any more: delete its row \
                 (`--update-awaiting-pending`)"
            )
        })
        .collect()
}

/// The rows to write: one per id of `now`, with the issue it has, and every row of an id in `kept` as it is. With
/// `new_pin` false no row may be added.
pub fn update(
    path: &str,
    rows: &Rows,
    new_pin: bool,
    now: &BTreeSet<String>,
    kept: &BTreeSet<String>,
) -> Result<Rows, String> {
    let added: Vec<&str> = now
        .iter()
        .filter(|id| !rows.contains_key(*id))
        .map(String::as_str)
        .collect();
    if !new_pin && !added.is_empty() {
        return Err(format!(
            "{path}: the corpus pin did not move, so no contradicted assumption may be added (ADR-081): {}",
            added.join(", ")
        ));
    }
    Ok(now
        .iter()
        .chain(rows.keys().filter(|id| kept.contains(*id)))
        .map(|id| (id.clone(), rows.get(id).copied().flatten()))
        .collect())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn ids(v: &[&str]) -> BTreeSet<String> {
        v.iter().map(|s| s.to_string()).collect()
    }

    fn rows(v: &[(&str, Option<u32>)]) -> Rows {
        v.iter().map(|(id, n)| (id.to_string(), *n)).collect()
    }

    /// Condition (c) of the check: a contradicted assumption needs a row with an issue number.
    #[test]
    fn a_contradicted_id_without_a_row_or_an_issue_is_a_problem() {
        let r = rows(&[("linked", Some(7)), ("open", None)]);
        assert_eq!(problem("F", &r, "linked"), None);
        assert!(problem("F", &r, "open").unwrap().contains("names no issue"));
        assert!(
            problem("F", &r, "absent")
                .unwrap()
                .contains("has no `absent contradicted")
        );
    }

    #[test]
    fn only_a_new_pin_adds_a_row_and_an_update_keeps_the_issue() {
        let old = rows(&[("a", Some(7)), ("gone", Some(8)), ("kept", Some(9))]);
        let kept = ids(&["kept"]);
        let err = update("F", &old, false, &ids(&["a", "b"]), &kept).unwrap_err();
        assert!(err.ends_with("(ADR-081): b"), "{err}");
        assert_eq!(
            update("F", &old, true, &ids(&["a", "b"]), &kept).unwrap(),
            rows(&[("a", Some(7)), ("b", None), ("kept", Some(9))])
        );
        assert_eq!(
            update("F", &old, false, &ids(&["a"]), &kept).unwrap(),
            rows(&[("a", Some(7)), ("kept", Some(9))])
        );
    }

    #[test]
    fn a_row_of_a_fixed_assumption_is_stale() {
        let old = rows(&[("a", Some(7)), ("gone", Some(8)), ("kept", Some(9))]);
        let found = check("F", &old, &ids(&["a"]), &ids(&["kept"]));
        assert_eq!(found.len(), 1, "{found:?}");
        assert!(found[0].contains("`gone`"), "{found:?}");
    }
}
