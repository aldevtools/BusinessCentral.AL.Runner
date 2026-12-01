//! `metrics/awaiting-pending.txt` (ADR-081 decision 2): the awaited assumptions whose pin landed while the runtime does
//! not run some of their tests yet ("landed, serving pending"). The first line names the corpus pin the list was
//! written at (`corpus <commit>`), then one assumption id per line, sorted.
//!
//! It is a ratchet. `--awaiting-assumptions` fails when an entry is pending and not listed (only a bump adds one), when
//! a listed id is no longer pending (a stale line), or when the file is of another pin (a bump that did not update it).
//! `--update-awaiting-pending` rewrites it, and adds an id only at a new pin: at the same pin it only deletes.
//! Pure functions; `main.rs` reads and writes the file. Entry points: `Pending::parse`, `check`, `update`.

use std::collections::BTreeSet;

/// The file, relative to the repository root.
pub const PATH: &str = "metrics/awaiting-pending.txt";
/// The first word of the pin line.
const PIN: &str = "corpus ";

/// The list: the pin it was written at and the pending ids.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Pending {
    pub pin: String,
    pub ids: BTreeSet<String>,
}

impl Pending {
    /// The file's text read; an error names the expected form.
    pub fn parse(text: &str) -> Result<Pending, String> {
        let mut lines = text.lines().map(str::trim).filter(|l| !l.is_empty());
        let pin = lines
            .next()
            .and_then(|l| l.strip_prefix(PIN))
            .filter(|p| !p.is_empty() && !p.contains(' '))
            .ok_or_else(|| format!("{PATH}: the first line is not `{PIN}<commit>`"))?;
        let ids = lines.map(str::to_string).collect();
        Ok(Pending {
            pin: pin.to_string(),
            ids,
        })
    }

    /// The file's text.
    pub fn render(&self) -> String {
        let mut s = format!("{PIN}{}\n", self.pin);
        for id in &self.ids {
            s.push_str(id);
            s.push('\n');
        }
        s
    }
}

/// The problems of `file` against the corpus pin `pin` and the ids pending now (`now`), one message each.
pub fn check(file: &Pending, pin: &str, now: &BTreeSet<String>) -> Vec<String> {
    if file.pin != pin {
        return vec![format!(
            "{PATH} is of corpus pin {}, the pin is {pin}: a corpus bump runs `al-test-cli --awaiting-assumptions \
             --update-awaiting-pending` (tools/corpus_bump.sh)",
            file.pin
        )];
    }
    let added = now.difference(&file.ids).map(|id| {
        format!(
            "assumption `{id}`: its pin landed and some of its awaited tests do not run, and {PATH} does not list it: \
             only a corpus bump adds an entry (ADR-081); serve its tests or remove the entry"
        )
    });
    let stale = file.ids.difference(now).map(|id| {
        format!(
            "assumption `{id}` is listed in {PATH} but is not serving pending any more: delete its line \
             (`--update-awaiting-pending`)"
        )
    });
    added.chain(stale).collect()
}

/// The list to write at pin `pin` with the ids pending now. At the pin of `file` it may only delete ids: an added
/// one is an error that names it.
pub fn update(file: &Pending, pin: &str, now: &BTreeSet<String>) -> Result<Pending, String> {
    if file.pin == pin {
        let added: Vec<&str> = now.difference(&file.ids).map(String::as_str).collect();
        if !added.is_empty() {
            return Err(format!(
                "{PATH}: the corpus pin did not move, so no entry may be added (ADR-081): {}",
                added.join(", ")
            ));
        }
    }
    Ok(Pending {
        pin: pin.to_string(),
        ids: now.clone(),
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
        }
    }

    #[test]
    fn the_file_reads_back_what_it_writes() {
        let f = file("abc", &["b", "a"]);
        assert_eq!(f.render(), "corpus abc\na\nb\n");
        assert_eq!(Pending::parse(&f.render()), Ok(f));
        assert!(Pending::parse("a\nb\n").is_err());
        assert!(Pending::parse("").is_err());
        assert!(Pending::parse("corpus \n").is_err());
    }

    #[test]
    fn the_check_names_added_and_stale_ids() {
        let f = file("abc", &["a", "b"]);
        assert!(check(&f, "abc", &ids(&["a", "b"])).is_empty());
        let p = check(&f, "abc", &ids(&["a", "c"]));
        assert_eq!(p.len(), 2, "{p:?}");
        assert!(p[0].starts_with("assumption `c`: its pin landed") && p[0].contains("only a corpus bump adds"));
        assert!(p[1].starts_with("assumption `b` is listed") && p[1].contains("delete its line"));
    }

    #[test]
    fn a_file_of_another_pin_fails_the_check() {
        let p = check(&file("old", &[]), "new", &ids(&[]));
        assert_eq!(p.len(), 1);
        assert!(p[0].contains("is of corpus pin old, the pin is new"), "{p:?}");
    }

    /// The ratchet: at the same pin the update only deletes; at a new pin (a bump) it may add.
    #[test]
    fn only_a_new_pin_adds_an_id() {
        let f = file("abc", &["a", "b"]);
        assert_eq!(update(&f, "abc", &ids(&["a"])), Ok(file("abc", &["a"])));
        let e = update(&f, "abc", &ids(&["a", "c"])).unwrap_err();
        assert!(e.contains("no entry may be added") && e.ends_with(": c"), "{e}");
        assert_eq!(update(&f, "def", &ids(&["a", "c"])), Ok(file("def", &["a", "c"])));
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
