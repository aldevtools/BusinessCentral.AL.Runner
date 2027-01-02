//! `metrics/awaiting-pending.txt` (ADR-081 decisions 2 and 3): the one list file of the awaiting check, replaced by
//! one rename so that no partial state exists. The first line names the corpus pin both parts were written at
//! (`corpus <commit>`). Then, sorted:
//!
//! - the awaited assumptions whose pin landed while the runtime does not run some of their tests yet ("landed, serving
//!   pending"): one id per line (decision 2);
//! - the landed assumptions whose awaited tests all pass but whose removal the bump tool cannot apply: one row
//!   `<id> <area> <pin> <issue>` per entry and area (`awaiting_pending_removal.rs` owns the rows, decision 3);
//! - the landed assumptions whose pin shows a wrong value that main already gives: one row `<id> contradicted <issue>`
//!   per entry and one `<id> contradicted-case ...` row per wrong case (`awaiting_contradicted.rs` owns the rows, amendment 2, point 3). `#` lines are comments.
//!
//! It is a ratchet. `--awaiting-assumptions` fails when an entry is pending and not listed (only a bump adds one), when
//! a listed id is no longer pending (a stale line), or when the file is of another pin (a bump that did not update it).
//! `--update-awaiting-pending` rewrites it, and adds an id or a row only at a new pin: at the same pin it only deletes.
//!
//! Evidence, not flags (review of PR 10785, rounds 4 to 6): a run judges an entry only when it compared the entry's
//! awaited tests on every configured BC version (`Run::observed`). The id or rows of an entry the run did not compare
//! stay as they are, whatever the reason (`--explain`, `--fetch-deps`, a cache build, a subset of versions, a case no
//! oracle has). Pure functions; `main.rs` reads and writes the file. Entry points: `Pending::parse`, `check`, `update`.

use crate::awaiting_contradicted as contradicted;
use crate::awaiting_pending_removal::{self as removal, Line, Removals};
use std::collections::BTreeSet;

/// The file, relative to the repository root.
pub const PATH: &str = "metrics/awaiting-pending.txt";
/// The first word of the pin line.
const PIN: &str = "corpus ";

/// The list: the pin it was written at, the serving-pending ids, the pending-removal rows and the contradicted rows.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Pending {
    pub pin: String,
    pub ids: BTreeSet<String>,
    pub removals: Removals,
    pub contradicted: contradicted::Rows,
}

impl Pending {
    /// The file's text read; an error names the expected form. Each line but a comment is exactly one that `render`
    /// writes, and stands once: `tools/contradicted_assumptions.py` (`read_list`) reads the same lines, and CI compares
    /// them as text. So no white space is trimmed and no second spelling of a number is read. The order is free.
    pub fn parse(text: &str) -> Result<Pending, String> {
        let lines: Vec<&str> = text.strip_suffix('\n').unwrap_or(text).split('\n').collect();
        if let Some(l) = lines.iter().find(|l| !is_plain(l)) {
            return Err(format!(
                "{PATH}: line `{l}` is empty, or has white space at its start or end or a control character"
            ));
        }
        let pin = lines[0]
            .strip_prefix(PIN)
            .filter(|p| !p.contains(' '))
            .ok_or_else(|| format!("{PATH}: the first line is not `{PIN}<commit>`"))?;
        let lines: Vec<&str> = lines[1..].iter().copied().filter(|l| !l.starts_with('#')).collect();
        let file = Self::of_lines(pin, &lines)?;
        let written = file.render();
        let written: BTreeSet<&str> = written.lines().collect();
        let mut seen = BTreeSet::new();
        match lines.iter().find(|l| !written.contains(*l) || !seen.insert(**l)) {
            Some(l) => Err(format!(
                "{PATH}: `{l}` stands twice or is not in the form that the tool writes"
            )),
            None => Ok(file),
        }
    }

    /// The ids and rows of `lines`, still without the check that each line has its one form.
    fn of_lines(pin: &str, lines: &[&str]) -> Result<Pending, String> {
        let mut ids = BTreeSet::new();
        let mut rows = Vec::new();
        let (contradicted, others) = contradicted::parse(lines.iter().copied()).map_err(|e| format!("{PATH}: {e}"))?;
        for l in others {
            match l.split(' ').collect::<Vec<_>>()[..] {
                [id] => {
                    ids.insert(id.to_string());
                }
                [a, b, c, d] if !b.is_empty() && !c.is_empty() && b != contradicted::WORD => {
                    rows.push(Line::parse([a, b, c, d]).map_err(|e| format!("{PATH}: {e}"))?)
                }
                _ => {
                    return Err(format!(
                        "{PATH}: `{l}` is no id, no `<id> <area> <corpus pin> <issue or ->` and no `<id> {} <issue or ->`",
                        contradicted::WORD
                    ));
                }
            }
        }
        rows.sort();
        Ok(Pending {
            pin: pin.to_string(),
            ids,
            removals: Removals { lines: rows },
            contradicted,
        })
    }

    /// The file's text.
    pub fn render(&self) -> String {
        let mut s = format!("{PIN}{}\n", self.pin);
        for id in &self.ids {
            s.push_str(id);
            s.push('\n');
        }
        s.push_str(&self.removals.render());
        s.push_str(&contradicted::render(&self.contradicted));
        s
    }
}

/// Whether `line` has text, no white space at its start or end and no control character (a tab, the CR of a Windows line
/// end).
fn is_plain(line: &str) -> bool {
    !line.is_empty() && line.trim() == line && !line.contains(char::is_control)
}

/// What a run found, to judge the file by (the evidence rule above).
#[derive(Debug, Clone, Default)]
pub struct Run {
    /// Every entry id of the registry.
    pub known: BTreeSet<String>,
    /// The ids whose awaited tests the run compared on every configured version.
    pub observed: BTreeSet<String>,
    /// The ids of landed entries with an awaited oracle case the run did not run (a dependency fetch, `--explain`, a
    /// cache build): the run cannot settle them, so it publishes no new pin.
    pub unsettled: BTreeSet<String>,
    /// The observed ids that are serving pending now.
    pub pending: BTreeSet<String>,
    /// The observed manual removals now.
    pub removals: removal::Now,
    /// The ids the pin contradicts now, with their wrong cases. A wrong value stands also when the run did not compare
    /// every awaited test.
    pub contradicted: contradicted::Now,
}

impl Run {
    /// A run that observed everything `file` lists, with what it lists as the result: the file against itself.
    pub fn of(file: &Pending) -> Run {
        let mut removals = removal::Now::new();
        for l in &file.removals.lines {
            removals.entry(l.id.clone()).or_default().insert(l.area.clone());
        }
        let contradicted = contradicted::listed(&file.contradicted);
        let known: BTreeSet<String> = file
            .ids
            .iter()
            .chain(removals.keys())
            .chain(contradicted.keys())
            .cloned()
            .collect();
        Run {
            contradicted,
            observed: known.clone(),
            known,
            unsettled: BTreeSet::new(),
            pending: file.ids.clone(),
            removals,
        }
    }

    /// The ids the run knows but did not compare: their id and rows stay.
    fn kept(&self) -> BTreeSet<String> {
        self.known.difference(&self.observed).cloned().collect()
    }
}

/// The problems of `file` against the corpus pin `pin` and what the run found, one message each.
pub fn check(file: &Pending, pin: &str, run: &Run) -> Vec<String> {
    if file.pin != pin {
        return vec![format!(
            "{PATH} is of corpus pin {}, the pin is {pin}: a corpus bump runs `al-test-cli --awaiting-assumptions \
             --update-awaiting-pending` (tools/corpus_bump.sh)",
            file.pin
        )];
    }
    let kept = run.kept();
    let added = run.pending.difference(&file.ids).map(|id| {
        format!(
            "assumption `{id}`: its pin landed and some of its awaited tests do not run, and {PATH} does not list it: \
             only a corpus bump adds an entry (ADR-081); serve its tests or remove the entry"
        )
    });
    let stale = file
        .ids
        .iter()
        .filter(|id| !run.pending.contains(*id) && !kept.contains(*id))
        .map(|id| {
            format!(
                "assumption `{id}` is listed in {PATH} but is not serving pending any more: delete its line \
             by hand (until the next corpus bump)"
            )
        });
    added
        .chain(stale)
        .chain(removal::check(PATH, &file.removals, &run.removals, &kept))
        .chain(contradicted::check(PATH, &file.contradicted, &run.contradicted, &kept))
        .collect()
}

/// Why a run that left the entries `unsettled` may not publish the list at `pin`, `None` when it may. A new pin closes the
/// window in which a bump adds ids and rows: a run that left an entry it could judge unjudged must not close it, or the
/// complete retry could not add the entry's row (review of PR 10785, round 6). The one decision of the combined command:
/// `main.rs` asks it before any automatic edit, so a refused run changes no file (round 7).
pub fn refuses_new_pin(file: &Pending, pin: &str, unsettled: &BTreeSet<String>) -> Option<String> {
    (file.pin != pin && !unsettled.is_empty()).then(|| {
        format!(
            "{PATH}: the run did not compare every awaited test of {} on every version, so no new pin is published: \
             run `--awaiting-assumptions --update-awaiting-pending` whole",
            unsettled.iter().cloned().collect::<Vec<_>>().join(", ")
        )
    })
}

/// The list to write at pin `pin` from what the run found. At the pin of `file` it may only delete: an added id or
/// row is an error that names it. What the run did not compare stays.
pub fn update(file: &Pending, pin: &str, run: &Run) -> Result<Pending, String> {
    let kept = run.kept();
    if let Some(why) = refuses_new_pin(file, pin, &run.unsettled) {
        return Err(why);
    }
    if file.pin == pin {
        let added: Vec<&str> = run.pending.difference(&file.ids).map(String::as_str).collect();
        if !added.is_empty() {
            return Err(format!(
                "{PATH}: the corpus pin did not move, so no entry may be added (ADR-081): {}",
                added.join(", ")
            ));
        }
    }
    let removals = removal::update(PATH, &file.removals, &file.pin, pin, &run.removals, &kept)?;
    let contradicted = contradicted::update(PATH, &file.contradicted, file.pin != pin, &run.contradicted, &kept)?;
    let ids = run
        .pending
        .iter()
        .chain(file.ids.iter().filter(|id| kept.contains(*id)))
        .cloned()
        .collect();
    Ok(Pending {
        pin: pin.to_string(),
        ids,
        removals,
        contradicted,
    })
}

/// What a pull request adds to the file `was` of its base branch (`--list-changes`): an error for an id or row that
/// needs a new pin, else the number of contradicted case rows added at the same pin. Those are the one kind that may come
/// in there, for a wrong value that main gives already; this function has no run of main, so CI judges them
/// (`tools/contradicted_assumptions.py --added`, at every pin). A contradicted assumption without a case row is refused.
pub fn grown(was: &Pending, now: &Pending) -> Result<usize, String> {
    let mut run = Run::of(now);
    run.contradicted.retain(|_, cases| cases.is_empty());
    update(was, &now.pin, &run)?;
    Ok(match was.pin == now.pin {
        true => contradicted::added_cases(&was.contradicted, &now.contradicted),
        false => 0,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn ids(v: &[&str]) -> BTreeSet<String> {
        v.iter().map(|s| s.to_string()).collect()
    }

    fn file(pin: &str, v: &[&str]) -> Pending {
        Pending {
            pin: pin.into(),
            ids: ids(v),
            ..Pending::default()
        }
    }

    /// A run that compared every id it names (`pending`) and nothing else.
    fn run(pending: &[&str]) -> Run {
        Run {
            known: ids(pending),
            observed: ids(pending),
            pending: ids(pending),
            ..Run::default()
        }
    }

    /// The contradicted rows share the file; `--update-awaiting-pending` writes no row at the same pin and keeps an issue
    /// number filled in.
    #[test]
    fn contradicted_rows_share_the_file_and_are_added_only_at_a_new_pin() {
        let text = |issue: &str| format!("corpus abc\ns\n{}c contradicted {issue}\n", contradicted::HEADER);
        let f = Pending::parse(&text("-")).unwrap();
        assert_eq!(f.render(), text("-"));
        let linked = Pending::parse(&text("7")).unwrap();
        assert!(update(&f, "abc", &Run::of(&linked)).is_ok());
        let without = Pending::parse("corpus abc\ns\n").unwrap();
        assert!(update(&without, "abc", &Run::of(&linked)).is_err());
        assert!(update(&without, "def", &Run::of(&linked)).is_ok());
        // A case added to a listed assumption is refused the same way.
        let more = Pending::parse(&format!("{}c contradicted-case 29 - 1 T\n", text("7"))).unwrap();
        let err = update(&linked, "abc", &Run::of(&more)).unwrap_err();
        assert!(err.ends_with("c contradicted-case 29 - 1 T"), "{err}");
        assert!(update(&linked, "def", &Run::of(&more)).is_ok());
        assert_eq!(check(&linked, "abc", &Run::of(&linked)), Vec::<String>::new());
        for bad in ["c contradicted x", "c other 7", "c contradicted 7\nc contradicted 8"] {
            assert!(Pending::parse(&format!("corpus abc\n{bad}\n")).is_err(), "{bad}");
        }
    }

    /// At the same pin a pull request may add contradicted case rows only (CI judges them); each other kind is an error.
    #[test]
    fn only_contradicted_case_rows_may_be_added_at_the_same_pin() {
        let at = |pin: &str, rows: &str| Pending::parse(&format!("corpus {pin}\n{rows}")).unwrap();
        let case = "c contradicted 7\nc contradicted-case 29 - 1 T\n";
        let was = at("abc", "s\n");
        assert_eq!(grown(&was, &at("abc", &format!("s\n{case}"))), Ok(1));
        let two = format!("s\n{case}c contradicted-case 28 - 1 T\n");
        assert_eq!(grown(&at("abc", case), &at("abc", &two.replace("s\n", ""))), Ok(1));
        for other in ["new\n", "c contradicted 7\n", "c area abc 7\n"] {
            assert!(grown(&was, &at("abc", &format!("s\n{other}"))).is_err(), "{other}");
            assert!(
                grown(
                    &was,
                    &at(
                        "abc",
                        &format!("s\nd contradicted 7\nd contradicted-case 29 - 1 T\n{other}")
                    )
                )
                .is_err()
            );
            assert_eq!(grown(&was, &at("def", &format!("s\n{other}"))), Ok(0), "{other}");
        }
        assert_eq!(grown(&was, &at("def", &two)), Ok(0));
    }

    #[test]
    fn the_file_reads_back_what_it_writes() {
        let f = file("abc", &["b", "a"]);
        assert_eq!(f.render(), "corpus abc\na\nb\n");
        assert_eq!(Pending::parse(&f.render()), Ok(f));
        assert!(Pending::parse("a\nb\n").is_err());
        assert!(Pending::parse("").is_err());
        assert!(Pending::parse("corpus \n").is_err());
        assert!(Pending::parse("corpus abc\na b\n").is_err());
    }

    /// The serving ids and the removal rows share one file and read back in one piece.
    #[test]
    fn ids_and_rows_share_one_file() {
        let text = format!("corpus abc\ns\n{}a x old 7\nb y abc -\n", removal::HEADER);
        let f = Pending::parse(&text).unwrap();
        assert_eq!(f.ids, ids(&["s"]));
        assert_eq!(f.removals.lines.len(), 2);
        assert_eq!(f.render(), text);
        // The file of main (ids only) reads too.
        assert_eq!(Pending::parse("corpus abc\ns\n").unwrap().removals, Removals::default());
        assert!(Pending::parse("corpus abc\na x abc many\n").is_err());
    }

    #[test]
    fn the_check_names_added_and_stale_ids() {
        let f = file("abc", &["a", "b"]);
        assert!(check(&f, "abc", &run(&["a", "b"])).is_empty());
        let mut r = run(&["a", "c"]);
        r.known.insert("b".into());
        r.observed.insert("b".into());
        let p = check(&f, "abc", &r);
        assert_eq!(p.len(), 2, "{p:?}");
        assert!(p[0].starts_with("assumption `c`: its pin landed") && p[0].contains("only a corpus bump adds"));
        assert!(p[1].starts_with("assumption `b` is listed") && p[1].contains("delete its line"));
        assert!(p[1].contains("by hand") && !p[1].contains("--update"), "{p:?}");
    }

    /// The evidence rule: an id the run knows but did not compare is neither stale nor dropped.
    #[test]
    fn an_uncompared_id_and_its_rows_stay() {
        let mut f = file("abc", &["a", "b"]);
        f.removals = Pending::parse("corpus abc\nr x old 7\nq x old -\n").unwrap().removals;
        // `a` and `r` were not compared; `b` and `q` were, and are no longer listed-worthy.
        let r = Run {
            known: ids(&["a", "b", "r", "q"]),
            observed: ids(&["b", "q"]),
            ..Run::default()
        };
        assert_eq!(check(&f, "abc", &r).len(), 2, "{:?}", check(&f, "abc", &r));
        let new = update(&f, "abc", &r).unwrap();
        assert_eq!(new.ids, ids(&["a"]));
        assert_eq!(new.removals.lines.len(), 1);
        assert_eq!(new.removals.lines[0].issue, Some(7));
        // A run that compared nothing changes nothing, at a new pin too, and an id of no entry goes.
        let none = Run {
            known: ids(&["a", "b", "r", "q"]),
            ..Run::default()
        };
        assert_eq!(update(&f, "abc", &none), Ok(f.clone()));
        assert_eq!(update(&f, "new", &none).unwrap().ids, ids(&["a", "b"]));
        let gone = Run::default();
        assert_eq!(update(&f, "abc", &gone).unwrap().ids, ids(&[]));
    }

    #[test]
    fn a_file_of_another_pin_fails_the_check() {
        let p = check(&file("old", &[]), "new", &run(&[]));
        assert_eq!(p.len(), 1);
        assert!(p[0].contains("is of corpus pin old, the pin is new"), "{p:?}");
    }

    /// The ratchet: at the same pin the update only deletes; at a new pin (a bump) it may add.
    #[test]
    fn only_a_new_pin_adds_an_id() {
        let f = file("abc", &["a", "b"]);
        assert_eq!(update(&f, "abc", &run(&["a"])), Ok(file("abc", &["a"])));
        let e = update(&f, "abc", &run(&["a", "c"])).unwrap_err();
        assert!(e.contains("no entry may be added") && e.ends_with(": c"), "{e}");
        assert_eq!(update(&f, "def", &run(&["a", "c"])), Ok(file("def", &["a", "c"])));
    }

    /// An entry the run could not settle blocks a new pin, not the same pin (review of PR 10785, round 6, HIGH 1).
    #[test]
    fn an_unsettled_entry_blocks_a_new_pin_only() {
        let f = file("old", &["a"]);
        let r = Run {
            unsettled: ids(&["u"]),
            ..run(&["a"])
        };
        let e = update(&f, "new", &r).unwrap_err();
        assert!(e.contains("no new pin is published") && e.contains(" u "), "{e}");
        assert_eq!(update(&file("same", &["a"]), "same", &r), Ok(file("same", &["a"])));
    }

    /// The committed file reads.
    #[test]
    fn the_committed_file_parses() {
        let path = std::path::Path::new(env!("CARGO_MANIFEST_DIR"))
            .join("../..")
            .join(PATH);
        let text = std::fs::read_to_string(&path).unwrap();
        Pending::parse(&text).unwrap();
    }
}
