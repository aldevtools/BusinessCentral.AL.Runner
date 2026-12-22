//! What the prose of a citing line says, for `--convert-citations`: the names it quotes (cell literals, names in
//! backticks) and the member names its words hold. A citation whose lines name one place while its line names another
//! is left for a hand fix: its line count was likely wrong when it was written (issue #9453). Entry points: `Prose`,
//! `quotes`, `names`.

use crate::citation_old::{self as old, OldCite};
use std::ops::Range;

/// The prose around one citation: its text line and the other citations of that line that cite the same file.
pub struct Prose<'a> {
    pub line: &'a str,
    /// The byte ranges of the citation's own words in `line`: the word right before a `(` that opens just before it
    /// (`Name_B (File.al:13)`), and the text after it up to the next citation of the line (`File.al:13 Name_B, :19
    /// Other_C`). A name earlier on the line belongs to a citation of the line before (`Name_A `x`, :13 Name_B`).
    pub own: [Range<usize>; 2],
    pub quotes: Vec<String>,
    /// The other citations of the line that cite the same file (a bare continuation cites its parent's).
    pub others: Vec<&'a OldCite>,
    /// For a bare continuation: its parent, when that cites by name (`File.al:Name, :12`).
    pub by_name_parent: Option<&'a OldCite>,
}

impl Prose<'_> {
    /// The member names `has` knows among the citation's own words ([`names`] of the line, so a suffix reads after a
    /// name earlier on the line).
    pub fn own_names(&self, has: impl Fn(&str) -> bool) -> Vec<String> {
        names(self.line, has)
            .into_iter()
            .filter(|(at, _)| self.own.iter().any(|r| r.contains(at)))
            .map(|(_, n)| n)
            .collect()
    }
}

/// The quoted names of a citing line: AL literals as written (`'cell'`; an apostrophe inside a word opens or closes
/// none) and the text in backticks without its double quotes (`` `"First Test"` `` gives `First Test`).
pub fn quotes(line: &str) -> Vec<String> {
    let b = line.as_bytes();
    let word = |i: Option<usize>| i.and_then(|i| b.get(i)).is_some_and(u8::is_ascii_alphanumeric);
    let marks: Vec<usize> = (0..b.len())
        .filter(|&i| b[i] == b'\'' && !(word(i.checked_sub(1)) && word(Some(i + 1))))
        .collect();
    let mut out: Vec<String> = Vec::new();
    let mut k = 0;
    while k + 1 < marks.len() {
        let (open, close) = (marks[k], marks[k + 1]);
        if word(open.checked_sub(1)) || word(Some(close + 1)) {
            k += 1;
            continue;
        }
        if close > open + 1 {
            out.push(line[open..=close].to_string());
        }
        k += 2;
    }
    // The text between a pair of backticks: every odd part, when a backtick closes it.
    let parts: Vec<&str> = line.split('`').collect();
    for q in (1..parts.len().saturating_sub(1))
        .step_by(2)
        .map(|k| parts[k].trim_matches('"'))
    {
        if !q.is_empty() {
            out.push(q.to_string());
        }
    }
    out
}

/// Whether the quoted names of a citing line hold cell literal `cell` (`'x'`), as an AL literal or in backticks.
pub fn quoted(quotes: &[String], cell: &str) -> bool {
    quotes
        .iter()
        .any(|q| q == cell || q.as_str() == cell.trim_matches('\''))
}

/// The byte range of the word right before a `(` that ends `before` (spaces allowed around it); empty when `before`
/// does not end so.
pub fn name_before_paren(before: &str) -> Range<usize> {
    let Some(b) = before.trim_end().strip_suffix('(') else {
        return 0..0;
    };
    let b = b.trim_end();
    let from = b
        .rfind(|c: char| !(c.is_ascii_alphanumeric() || c == '_'))
        .map_or(0, |i| i + 1);
    from..b.len()
}

/// The words of a citing line that are member names `has` knows, in order, each with its byte offset: each identifier as written that is shaped
/// like a name ([`name_shaped`]), and a word that starts with `_` (`_TwoRows`) read as a suffix of the last member name
/// before it (`citation_old::read_suffix`), when exactly one reading is a name `has` knows.
pub fn names(line: &str, has: impl Fn(&str) -> bool) -> Vec<(usize, String)> {
    let mut out: Vec<(usize, String)> = Vec::new();
    let mut last: Option<String> = None;
    for (at, w) in line
        .split(|c: char| !(c.is_ascii_alphanumeric() || c == '_'))
        .map(|w| (w.as_ptr() as usize - line.as_ptr() as usize, w))
        .filter(|(_, w)| w.starts_with(|c: char| c.is_ascii_alphabetic() || c == '_'))
    {
        let name = match (&last, w.starts_with('_')) {
            (Some(prev), true) => old::read_suffix(prev, w, &has).ok(),
            _ => (name_shaped(w) && has(w)).then(|| w.to_string()),
        };
        if let Some(n) = name {
            last = Some(n.clone());
            out.push((at, n));
        }
    }
    out
}

/// A word shaped like a member name, not like an English word: it holds a `_`, a digit or an upper-case letter after its
/// first (`Name_B`, `OnOpenPage`). A test named `First` is no evidence in "the first test" (`citation_convert` suite,
/// `a_reworded_bare_continuation_is_read_at_its_parents_pins_too`).
fn name_shaped(w: &str) -> bool {
    w.bytes()
        .skip(1)
        .any(|b| b == b'_' || b.is_ascii_digit() || b.is_ascii_uppercase())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_citing_line_quotes_cells_and_names() {
        assert_eq!(
            quotes("// T.al:9 checks 'one cell' in `\"First Test\"`, not `Helper"),
            ["'one cell'", "First Test"]
        );
        assert!(quotes("// T.al:9, nothing quoted").is_empty());
        // An apostrophe inside a word opens no literal.
        assert_eq!(
            quotes("// the test's cell 'one' and the row's 'two'."),
            ["'one'", "'two'"]
        );
    }

    #[test]
    fn the_words_of_a_citing_line_that_are_member_names() {
        let members = ["Run_Rows", "Run_TwoRows", "OnOpenPage", "Name_B"];
        let has = |n: &str| members.iter().any(|m| m.eq_ignore_ascii_case(n));
        let only = |line: &str| names(line, has).into_iter().map(|(_, n)| n).collect::<Vec<_>>();
        assert_eq!(
            names("// T.al:25 Run_Rows, :31 _TwoRows; name_b and 12 others", has),
            [
                (11, "Run_Rows".into()),
                (25, "Run_TwoRows".into()),
                (35, "name_b".into())
            ]
        );
        // A suffix with no member name before it, or that reads as no member, is no name.
        assert_eq!(only("// T.al:25 _TwoRows, and Run_Rows _Nope"), ["Run_Rows"]);
        assert_eq!(only("// :369 `OnOpenPage(item=)`"), ["OnOpenPage"]);
        // A member named like an English word is no name in prose.
        let has = |n: &str| ["First", "Second"].iter().any(|m| m.eq_ignore_ascii_case(n));
        assert!(names("// Second: the first test", has).is_empty());
    }
}
