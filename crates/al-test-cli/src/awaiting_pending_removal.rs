//! The pending-removal rows of `metrics/awaiting-pending.txt` (ADR-081 decision 3, amended by the owner on 2026-12-13):
//! the landed assumptions whose awaited tests all pass but whose removal the bump tool cannot apply
//! (`awaiting_remove::plan` is `Manual`). The removal changes no test result, so it never fails a bump; a person applies
//! the printed edits. The rows share the file, and so the pin and the one atomic write, with the serving list
//! (`awaiting_pending.rs` owns the file; this module owns the rows).
//!
//! One row per entry and area, sorted: `<id> <area> <pin> <issue>`. `pin` is the corpus pin of the bump that listed the
//! entry (kept at every later bump), `area` the corpus area folder of its awaited tests, `issue` the runner issue of
//! the area (`tools/corpus_bump_area_issues.py` writes the number once it has opened or found the issue; `-` before
//! that). A bump (`--awaiting-assumptions --update-awaiting-pending`) adds the rows of its pin and drops the rows of
//! entries whose awaited tests the run compared and that are no longer a manual removal; the rows of an entry the run
//! did not compare stay as they are (the evidence rule, `awaiting_pending::Run`). The check fails only on a row of an
//! entry that is not a manual removal any more: the pull request that removes an entry deletes its rows. The bump report
//! counts the entries (`tools/pending_removal.py`). At the pin the lists were last written at, an update never adds a
//! row. Pure functions. Entry points: `Line::parse`, `check`, `update`.

use std::collections::{BTreeMap, BTreeSet};

/// The comment above the rows in the file.
pub const HEADER: &str = "# pending removal (ADR-081): landed assumptions whose pinned tests all pass and whose removal the bump tool cannot apply.\n\
# id area corpus-pin runner-issue (`-` until the area issue is linked); a row goes when its entry is removed.\n";

/// One entry in one area.
#[derive(Debug, Clone, PartialEq, Eq, PartialOrd, Ord)]
pub struct Line {
    pub id: String,
    pub area: String,
    pub pin: String,
    pub issue: Option<u32>,
}

impl Line {
    /// The four words of a row, `[id, area, pin, issue]`, read; an error names the row.
    pub fn parse(words: [&str; 4]) -> Result<Line, String> {
        let [id, area, pin, issue] = words;
        let issue = match issue {
            "-" => None,
            n => Some(n.parse().map_err(|_| {
                format!(
                    "`{}` is not `<id> <area> <corpus pin> <issue number or ->`",
                    words.join(" ")
                )
            })?),
        };
        Ok(Line {
            id: id.into(),
            area: area.into(),
            pin: pin.into(),
            issue,
        })
    }

    fn render(&self) -> String {
        let issue = self.issue.map_or("-".to_string(), |n| n.to_string());
        format!("{} {} {} {issue}\n", self.id, self.area, self.pin)
    }
}

/// The rows of the file, sorted by id and area.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Removals {
    pub lines: Vec<Line>,
}

impl Removals {
    /// The rows with their comment, as they stand in the file (nothing for no row).
    pub fn render(&self) -> String {
        if self.lines.is_empty() {
            return String::new();
        }
        let mut s = HEADER.to_string();
        self.lines.iter().for_each(|l| s.push_str(&l.render()));
        s
    }

    fn ids(&self) -> BTreeSet<&str> {
        self.lines.iter().map(|l| l.id.as_str()).collect()
    }
}

/// The manual removals of a run: assumption id to its areas.
pub type Now = BTreeMap<String, BTreeSet<String>>;

/// The problems of `file` against the manual removals now (`now`), one message each: a row of an id that is not a
/// manual removal any more. An id in `kept` (an entry the run did not compare) is no problem, and an entry in `now`
/// that has no row is none either: the bump lists it. `path` names the file.
pub fn check(path: &str, file: &Removals, now: &Now, kept: &BTreeSet<String>) -> Vec<String> {
    file.ids()
        .into_iter()
        .filter(|id| !now.contains_key(*id) && !kept.contains(*id))
        .map(|id| {
            format!(
                "assumption `{id}` is listed in {path} as a pending removal but is not one any more: delete its rows \
                 by hand (until the next corpus bump)"
            )
        })
        .collect()
}

/// The rows to write at corpus pin `pin`: a row per entry and area of `now`, keeping the pin and issue of a row the
/// file already has, and every row of an id in `kept` as it is. `listed_at` is the corpus pin the file was last written
/// at: while `pin` is that pin, no row may be added, as with the serving list, so the growth of the list shows in the
/// history of the pin. `path` names the file.
pub fn update(
    path: &str,
    file: &Removals,
    listed_at: &str,
    pin: &str,
    now: &Now,
    kept: &BTreeSet<String>,
) -> Result<Removals, String> {
    let wanted = || {
        now.iter()
            .flat_map(|(id, areas)| areas.iter().map(move |area| (id, area)))
    };
    if listed_at == pin {
        let added: Vec<String> = wanted()
            .filter(|(id, area)| !file.lines.iter().any(|l| l.id == **id && l.area == **area))
            .map(|(id, area)| format!("{id} {area}"))
            .collect();
        if !added.is_empty() {
            return Err(format!(
                "{path}: the corpus pin did not move, so no entry may be added (ADR-081): {}",
                added.join(", ")
            ));
        }
    }
    let mut lines: Vec<Line> = wanted()
        .map(|(id, area)| {
            file.lines
                .iter()
                .find(|l| l.id == *id && l.area == *area)
                .cloned()
                .unwrap_or_else(|| Line {
                    id: id.clone(),
                    area: area.clone(),
                    pin: pin.into(),
                    issue: None,
                })
        })
        .collect();
    lines.extend(
        file.lines
            .iter()
            .filter(|l| kept.contains(&l.id) && !now.contains_key(&l.id))
            .cloned(),
    );
    lines.sort();
    Ok(Removals { lines })
}

#[cfg(test)]
mod tests {
    use super::*;

    const P: &str = "metrics/awaiting-pending.txt";

    fn now(v: &[(&str, &[&str])]) -> Now {
        v.iter()
            .map(|(id, areas)| (id.to_string(), areas.iter().map(|a| a.to_string()).collect()))
            .collect()
    }

    fn rows(text: &str) -> Removals {
        let mut lines: Vec<Line> = text
            .lines()
            .map(|l| Line::parse(l.split(' ').collect::<Vec<_>>().try_into().unwrap()).unwrap())
            .collect();
        lines.sort();
        Removals { lines }
    }

    fn none() -> BTreeSet<String> {
        BTreeSet::new()
    }

    fn up(old: &Removals, listed_at: &str, pin: &str, now: &Now) -> Result<Removals, String> {
        update(P, old, listed_at, pin, now, &none())
    }

    #[test]
    fn rows_read_back_what_they_write() {
        let f = up(
            &Removals::default(),
            "old",
            "abc",
            &now(&[("b", &["x"]), ("a", &["x", "y"])]),
        )
        .unwrap();
        assert_eq!(f.render(), format!("{HEADER}a x abc -\na y abc -\nb x abc -\n"));
        assert_eq!(
            rows("a x abc -\na y abc 7"),
            Removals {
                lines: vec![
                    Line {
                        id: "a".into(),
                        area: "x".into(),
                        pin: "abc".into(),
                        issue: None
                    },
                    Line {
                        id: "a".into(),
                        area: "y".into(),
                        pin: "abc".into(),
                        issue: Some(7)
                    },
                ]
            }
        );
        assert!(Line::parse(["a", "x", "abc", "many"]).is_err());
        assert_eq!(Removals::default().render(), "");
    }

    /// A row keeps its first pin and its issue link at every later bump; an entry that is gone loses its rows.
    #[test]
    fn an_update_keeps_pin_and_issue_and_drops_the_gone() {
        let old = rows("a x old 7\nb x old -");
        let new = up(&old, "old", "new", &now(&[("a", &["x", "y"]), ("c", &["x"])])).unwrap();
        assert_eq!(new.render(), format!("{HEADER}a x old 7\na y new -\nc x new -\n"));
    }

    /// The ratchet: at the pin the lists were written at, an update may delete a row and link an issue, never add one.
    #[test]
    fn at_the_same_pin_an_update_only_deletes() {
        let old = rows("a x old 7\nb x old -");
        let del = up(&old, "pin", "pin", &now(&[("a", &["x"])])).unwrap();
        assert_eq!(del.render(), format!("{HEADER}a x old 7\n"));
        assert_eq!(
            up(&old, "pin", "pin", &now(&[("a", &["x"]), ("b", &["x"])])),
            Ok(old.clone())
        );
        let e = up(&old, "pin", "pin", &now(&[("a", &["x", "y"]), ("c", &["x"])])).unwrap_err();
        assert!(e.contains("no entry may be added") && e.ends_with(": a y, c x"), "{e}");
        assert!(up(&old, "pin", "next", &now(&[("c", &["x"])])).is_ok());
    }

    /// The evidence rule: the rows of an id the run did not compare stay as they are, with their pin and issue link.
    #[test]
    fn rows_of_an_uncompared_id_stay() {
        let old = rows("a x old 7\nb x old -");
        let kept: BTreeSet<String> = ["a".to_string()].into();
        let new = update(P, &old, "pin", "pin", &now(&[]), &kept).unwrap();
        assert_eq!(new.render(), format!("{HEADER}a x old 7\n"));
        assert!(check(P, &old, &now(&[]), &kept).iter().all(|p| p.contains("`b`")));
    }

    /// Only a listed id that is no manual removal any more is a problem; a new one is the bump's to list.
    #[test]
    fn the_check_names_a_stale_id_only() {
        let f = rows("a x old 7\na y old 7\nb x old -");
        assert!(check(P, &f, &now(&[("a", &["x"]), ("b", &["x"]), ("new", &["z"])]), &none()).is_empty());
        let p = check(P, &f, &now(&[("a", &["x"])]), &none());
        assert_eq!(p.len(), 1, "{p:?}");
        assert!(
            p[0].starts_with("assumption `b` is listed") && p[0].contains("delete its rows"),
            "{p:?}"
        );
    }
}
