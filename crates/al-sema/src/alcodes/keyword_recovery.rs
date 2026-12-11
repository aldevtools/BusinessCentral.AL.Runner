//! The diagnostics alc gives after its first one, for a word it does not read as a name in a file shape the
//! must-not-compile corpus measures (al-runner issue 8539 and the issues of the keyword-name modules next to this one:
//! `keyword_variable_names`, `keyword_section_names`, `keyword_member_names`, `keyword_option_members`).
//!
//! Those modules give alc's first diagnostic at the name. Behind it alc's parser recovers, and what it reports there (the
//! AL0104, AL0105, AL0107, AL0111, AL0124, AL0162, AL0198 and AL0224 that follow) depends on the word and on the tokens
//! around it; the pinned cases (corpus `tests/must-not-compile/cases/3222` to `3742`, measured on the AL compilers of BC 27,
//! 28 and 29, the same codes on each) hold one file per shape and word.
//!
//! One table, `keyword_recovery.tsv`, keyed by shape and word. A shape is the file's tokens with the word masked, names
//! kept and digits dropped (object numbers and field numbers aside, as `keyword_name_files` reads its two shapes): the
//! recovery list is served only for a file whose tokens are exactly a measured shape, and only for a measured word. Any
//! other file keeps the first diagnostic alone (alc's recovery for it is not known). Each row names its cases; the
//! words of a row share one list. The table is written by the ignored test `write_keyword_recovery_table` of
//! `al-test-cli` (`mnc_recovery_table.rs`), which reads the corpus; the must-not-compile run checks it against the
//! corpus. Positions are not pinned: the diagnostics of the list stand one byte apart behind the first.

use super::push;
use crate::workspace::{Diagnostic, Workspace};
use al_syntax::{SyntaxKind, SyntaxNode, SyntaxToken};
use std::sync::OnceLock;

/// The codes of the keyword-name modules' first diagnostic (a row is looked up for a diagnostic of one of them only).
const FIRST_CODES: &[&str] = &["AL0104", "AL0107", "AL0519"];

const TABLE: &str = include_str!("keyword_recovery.tsv");

/// One row of the table: the words of a shape and the diagnostics behind the first one.
struct Row {
    shape: &'static str,
    words: Vec<&'static str>,
    list: Vec<(&'static str, &'static str)>,
}

fn rows() -> &'static [Row] {
    static ROWS: OnceLock<Vec<Row>> = OnceLock::new();
    ROWS.get_or_init(|| {
        TABLE
            .lines()
            .filter(|l| !l.starts_with('#') && !l.trim().is_empty())
            .filter_map(|l| {
                let mut cols = l.split('\t');
                let shape = cols.next()?;
                let words = cols.next()?.split(',').collect();
                let list = cols.next()?.split(" ¦ ").filter_map(|d| d.split_once(": ")).collect();
                Some(Row { shape, words, list })
            })
            .collect()
    })
}

/// The word token a first diagnostic at `offset` stands at: the unquoted name that starts there, or (for a diagnostic
/// right after the word) the one that ends there.
fn word_token(root: &SyntaxNode, offset: usize) -> Option<SyntaxToken> {
    let at = rowan::TextSize::try_from(offset).ok()?;
    let ident = |t: &SyntaxToken| t.kind() == SyntaxKind::Ident;
    let tokens: Vec<SyntaxToken> = match root.token_at_offset(at) {
        rowan::TokenAtOffset::None => return None,
        rowan::TokenAtOffset::Single(t) => vec![t],
        rowan::TokenAtOffset::Between(a, b) => vec![b, a],
    };
    tokens.into_iter().find(ident)
}

/// The shape of the file of `d` with the word at `d` masked, and the word in lower case. `None` when `d` stands at no
/// unquoted name.
pub fn shape_of(ws: &Workspace, d: &Diagnostic) -> Option<(String, String)> {
    let file = ws.files.iter().position(|f| f.path == d.file && f.app == d.app)?;
    let root = SyntaxNode::new_root(ws.green(file));
    let word = word_token(&root, d.offset)?;
    let mut hash: u64 = 0xcbf2_9ce4_8422_2325;
    let mut feed = |s: &str| {
        for b in s.bytes().chain(std::iter::once(1)) {
            hash = (hash ^ u64::from(b)).wrapping_mul(0x0100_0000_01b3);
        }
    };
    for t in root
        .descendants_with_tokens()
        .filter_map(|e| e.into_token())
        .filter(|t| !t.kind().is_trivia())
    {
        if t.text_range() == word.text_range() {
            feed("\u{a7}");
        } else {
            feed(&t.text().to_ascii_lowercase().replace(|c: char| c.is_ascii_digit(), ""));
        }
    }
    Some((format!("{hash:016x}"), word.text().to_ascii_lowercase()))
}

/// Adds the recovery diagnostics of the measured shapes behind the first diagnostics already in `out`.
pub(super) fn append(ws: &Workspace, out: &mut Vec<Diagnostic>) {
    let mut more = Vec::new();
    for d in out.iter().filter(|d| FIRST_CODES.contains(&d.code)) {
        let Some((shape, word)) = shape_of(ws, d) else {
            continue;
        };
        let Some(row) = rows()
            .iter()
            .find(|r| r.shape == shape && r.words.contains(&word.as_str()))
        else {
            continue;
        };
        let Some(file) = ws.files.iter().position(|f| f.path == d.file && f.app == d.app) else {
            continue;
        };
        let end = ws.text(file).len();
        for (i, (code, text)) in row.list.iter().enumerate() {
            push(
                &mut more,
                ws,
                file,
                (d.offset + 1 + i).min(end),
                code,
                (*text).to_string(),
            );
        }
    }
    out.append(&mut more);
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Every row of the table has a 16-digit shape, words and a list of `code: text` pairs, and no shape and word twice.
    #[test]
    fn table_rows_are_well_formed() {
        assert!(!rows().is_empty());
        let mut seen = std::collections::HashSet::new();
        for r in rows() {
            assert_eq!(r.shape.len(), 16, "{}", r.shape);
            assert!(!r.list.is_empty() && r.list.iter().all(|(c, _)| c.starts_with("AL")));
            for w in &r.words {
                assert!(seen.insert((r.shape, *w)), "{} twice", w);
            }
        }
    }
}
