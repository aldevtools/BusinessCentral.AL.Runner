//! `metrics/awaiting-pending-removal.txt` (ADR-081 decision 3, amended by the owner on 2026-12-13): the landed
//! assumptions whose awaited tests all pass but whose removal the bump tool cannot apply (`awaiting_remove::plan` is
//! `Manual`). The removal changes no test result, so it never fails a bump; a person applies the printed edits.
//!
//! One line per entry and area, sorted: `<id> <area> <pin> <issue>`. `pin` is the corpus pin of the bump that listed the
//! entry (kept at every later bump), `area` the corpus area folder of its awaited tests, `issue` the runner issue of
//! the area (`tools/corpus_bump_area_issues.py` writes the number once it has opened or found the issue; `-` before
//! that). Lines starting with `#` are comments. A bump (`--awaiting-assumptions --update-awaiting-pending`) adds the
//! lines of its pin and drops the lines of entries that are no longer a manual removal (removed, or another verdict);
//! the check (`--awaiting-assumptions`) fails only on a line of an entry that is not a manual removal any more: the
//! pull request that removes an entry deletes its line. The bump report counts the entries
//! (`tools/pending_removal.py`). At the pin the lists were last written at, an update never adds a line. Pure functions; `main.rs` reads and writes the file.
//! Entry points: `Removals::parse`, `check`, `update`.

use std::collections::{BTreeMap, BTreeSet};

/// The file, relative to the repository root.
pub const PATH: &str = "metrics/awaiting-pending-removal.txt";
const HEADER: &str = "# ADR-081: landed assumptions whose pinned tests all pass and whose removal the bump tool cannot apply.\n\
# id area corpus-pin runner-issue (`-` until the area issue is linked); a line goes when its entry is removed.\n";

/// One entry in one area.
#[derive(Debug, Clone, PartialEq, Eq, PartialOrd, Ord)]
pub struct Line {
    pub id: String,
    pub area: String,
    pub pin: String,
    pub issue: Option<u32>,
}

/// The file's lines, sorted by id and area.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Removals {
    pub lines: Vec<Line>,
}

impl Removals {
    /// The file's text read; an error names the offending line.
    pub fn parse(text: &str) -> Result<Removals, String> {
        let mut lines = Vec::new();
        for l in text
            .lines()
            .map(str::trim)
            .filter(|l| !l.is_empty() && !l.starts_with('#'))
        {
            let bad = || format!("{PATH}: `{l}` is not `<id> <area> <corpus pin> <issue number or ->`");
            let [id, area, pin, issue] = l.split(' ').collect::<Vec<_>>()[..] else {
                return Err(bad());
            };
            let issue = match issue {
                "-" => None,
                n => Some(n.parse().map_err(|_| bad())?),
            };
            lines.push(Line {
                id: id.into(),
                area: area.into(),
                pin: pin.into(),
                issue,
            });
        }
        lines.sort();
        Ok(Removals { lines })
    }

    /// The file's text.
    pub fn render(&self) -> String {
        let mut s = HEADER.to_string();
        for l in &self.lines {
            let issue = l.issue.map_or("-".to_string(), |n| n.to_string());
            s.push_str(&format!("{} {} {} {issue}\n", l.id, l.area, l.pin));
        }
        s
    }

    fn ids(&self) -> BTreeSet<&str> {
        self.lines.iter().map(|l| l.id.as_str()).collect()
    }
}

/// The manual removals of a run: assumption id to its areas.
pub type Now = BTreeMap<String, BTreeSet<String>>;

/// The problems of `file` against the manual removals now (`now`), one message each: a listed id that is not a manual
/// removal any more. An entry in `now` that is not listed is no problem: the bump lists it.
pub fn check(file: &Removals, now: &Now) -> Vec<String> {
    file.ids()
        .into_iter()
        .filter(|id| !now.contains_key(*id))
        .map(|id| {
            format!(
                "assumption `{id}` is listed in {PATH} but is not a pending removal any more: delete its lines \
                 (`--update-awaiting-pending`)"
            )
        })
        .collect()
}

/// The list to write at corpus pin `pin`: a line per entry and area of `now`, keeping the pin and issue of a line the
/// file already has. `listed_at` is the corpus pin the lists were last written at (the pin line of
/// `awaiting_pending.rs`, which a bump moves too): while `pin` is that pin, no line may be added, as with the serving
/// list (`awaiting_pending::update`), so the growth of the list shows in the history of the pin.
pub fn update(file: &Removals, listed_at: &str, pin: &str, now: &Now) -> Result<Removals, String> {
    if listed_at == pin {
        let added: Vec<String> = now
            .iter()
            .flat_map(|(id, areas)| areas.iter().map(move |area| (id, area)))
            .filter(|(id, area)| !file.lines.iter().any(|l| l.id == **id && l.area == **area))
            .map(|(id, area)| format!("{id} {area}"))
            .collect();
        if !added.is_empty() {
            return Err(format!(
                "{PATH}: the corpus pin did not move, so no entry may be added (ADR-081): {}",
                added.join(", ")
            ));
        }
    }
    let mut lines: Vec<Line> = now
        .iter()
        .flat_map(|(id, areas)| areas.iter().map(move |area| (id, area)))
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
    lines.sort();
    Ok(Removals { lines })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn now(v: &[(&str, &[&str])]) -> Now {
        v.iter()
            .map(|(id, areas)| (id.to_string(), areas.iter().map(|a| a.to_string()).collect()))
            .collect()
    }

    #[test]
    fn the_file_reads_back_what_it_writes() {
        let f = update(
            &Removals::default(),
            "old",
            "abc",
            &now(&[("b", &["x"]), ("a", &["x", "y"])]),
        )
        .unwrap();
        assert_eq!(f.render(), format!("{HEADER}a x abc -\na y abc -\nb x abc -\n"));
        assert_eq!(Removals::parse(&f.render()), Ok(f));
        assert!(Removals::parse("a x abc\n").is_err());
        assert!(Removals::parse("a x abc many\n").is_err());
        assert_eq!(Removals::parse("# only a comment\n\n"), Ok(Removals::default()));
    }

    /// A line keeps its first pin and its issue link at every later bump; an entry that is gone loses its lines.
    #[test]
    fn an_update_keeps_pin_and_issue_and_drops_the_gone() {
        let old = Removals::parse("a x old 7\nb x old -\n").unwrap();
        let new = update(&old, "old", "new", &now(&[("a", &["x", "y"]), ("c", &["x"])])).unwrap();
        assert_eq!(new.render(), format!("{HEADER}a x old 7\na y new -\nc x new -\n"));
    }

    /// The ratchet: at the pin the lists were written at, an update may delete a line and link an issue, never add one.
    #[test]
    fn at_the_same_pin_an_update_only_deletes() {
        let old = Removals::parse("a x old 7\nb x old -\n").unwrap();
        let del = update(&old, "pin", "pin", &now(&[("a", &["x"])])).unwrap();
        assert_eq!(del.render(), format!("{HEADER}a x old 7\n"));
        assert_eq!(
            update(&old, "pin", "pin", &now(&[("a", &["x"]), ("b", &["x"])])),
            Ok(old.clone())
        );
        let e = update(&old, "pin", "pin", &now(&[("a", &["x", "y"]), ("c", &["x"])])).unwrap_err();
        assert!(e.contains("no entry may be added") && e.ends_with(": a y, c x"), "{e}");
        assert!(update(&old, "pin", "next", &now(&[("c", &["x"])])).is_ok());
    }

    /// Only a listed id that is no manual removal any more is a problem; a new one is the bump's to list.
    #[test]
    fn the_check_names_a_stale_id_only() {
        let f = Removals::parse("a x old 7\na y old 7\nb x old -\n").unwrap();
        assert!(check(&f, &now(&[("a", &["x"]), ("b", &["x"]), ("new", &["z"])])).is_empty());
        let p = check(&f, &now(&[("a", &["x"])]));
        assert_eq!(p.len(), 1, "{p:?}");
        assert!(
            p[0].starts_with("assumption `b` is listed") && p[0].contains("delete its lines"),
            "{p:?}"
        );
    }

    /// The committed file reads.
    #[test]
    fn the_committed_file_parses() {
        let path = std::path::Path::new(env!("CARGO_MANIFEST_DIR"))
            .join("../..")
            .join(PATH);
        Removals::parse(&std::fs::read_to_string(&path).unwrap()).unwrap();
    }
}
