//! The old corpus citation form that `--convert-citations` replaces, and its one parser: `[path/]File.al`, optionally
//! with lines (`:12`, `:12-14`, `:12-:14`, `:273,312`, `:29, :59`, `:12 and :20`), and the bare `:line` continuations
//! that cite more lines of a nearby `File.al` in the same text (`... (Foo.al:12) ... it is not 1 (:168)`). A citation
//! by name (`File.al:Name`) may name more members of the file after it (`Name_1 and _2`, `Name_1..3`, `Name, :Other`;
//! [`More`]). In a Rust file only comments are read: a path in a string literal is code (`include_str!`, gate evidence)
//! or a registry text, and stays; so does a generated block of a markdown file (the registry tables of
//! `probes-needed.md`). `Key` is what a citation is looked up by in the runner history. This module stays when the
//! converter goes: the check that no old citation is left uses `find`. Entry points: `find`, `Key`.

use std::collections::BTreeSet;
use std::ops::Range;

/// How far a bare `:line` may be from the `File.al` it continues: up to this many lines below it, or on the same line
/// or up to [`BARE_BEFORE`] lines above it when no file citation comes before.
const BARE_AFTER: usize = 6;
const BARE_BEFORE: usize = 2;

/// One old citation.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct OldCite {
    /// The bytes it takes in the text.
    pub at: Range<usize>,
    /// The path as written (`record/X/TFoo.al`); empty for a bare continuation.
    pub path: String,
    /// The cited line ranges, inclusive; empty when only the file is named.
    pub lines: Vec<(u32, u32)>,
    /// The member named after the path (`File.al:Name`) instead of lines.
    pub member: Option<String>,
    /// The more members named after it, in order ([`OldCite::names`] reads them).
    pub more: Vec<More>,
    /// A bare continuation: the index (in `find`'s result) of the file citation it continues, `None` when no file
    /// citation is near enough.
    pub parent: Option<usize>,
    /// A bare continuation is one; a file citation is not.
    pub bare: bool,
    /// In prose: a comment of a Rust file, a comment line of a data file, anywhere in a Markdown file.
    pub in_comment: bool,
    /// Why what it cites is unclear, so that it is left for a hand fix.
    pub doubt: Option<&'static str>,
}

/// How a file holds prose.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Form {
    /// Rust source: its comments.
    Rust,
    /// Markdown: all of it outside its generated blocks.
    Prose,
    /// Any other file (a table a test reads, a policy list, an AL fixture): its comment lines.
    Data,
}

impl Form {
    pub fn of(path: &std::path::Path) -> Form {
        match path.extension().and_then(|e| e.to_str()) {
            Some("rs") => Form::Rust,
            Some("md") => Form::Prose,
            _ => Form::Data,
        }
    }
}

/// Every old citation of `text` in order, read as `form`.
pub fn find(text: &str, form: Form) -> Vec<OldCite> {
    let comments = match form {
        Form::Rust => Some(rust_comments(text)),
        Form::Data => Some(comment_lines(text)),
        Form::Prose => Some(outside_generated(text)),
    };
    let in_comment = |at: usize| comments.as_ref().is_none_or(|c| c.iter().any(|r| r.contains(&at)));
    let b = text.as_bytes();
    let mut out: Vec<OldCite> = Vec::new();
    let mut from = 0;
    while let Some(off) = text[from..].find(".al") {
        let dot = from + off;
        from = dot + 3;
        if b.get(dot + 3).is_some_and(|c| c.is_ascii_alphanumeric() || *c == b'_') {
            continue;
        }
        let mut start = dot;
        while start > 0 && path_byte(b[start - 1]) {
            start -= 1;
        }
        if start == dot || !matches!(b[dot - 1], b'0'..=b'9' | b'a'..=b'z' | b'A'..=b'Z' | b'_' | b'-') {
            continue;
        }
        let (lines, mut end) = line_list(text, dot + 3);
        let member = lines.is_empty().then(|| member_at(text, dot + 3)).flatten();
        let mut more = Vec::new();
        if let Some(m) = &member {
            end = dot + 4 + m.len();
            if b.get(end) != Some(&b'*') {
                (more, end) = more_names(text, end);
            }
        }
        // `File.al:12:5` (no list), `File.al:Pk*_Order` or `Name, _Dec_*` (a pattern of names), or a path or list that
        // names more lines.
        let odd = match (&member, lines.is_empty()) {
            (Some(_), _) => b.get(end) == Some(&b'*'),
            (None, true) => {
                unread_rest(text, dot + 3) || [" line ", " lines "].iter().any(|p| digit_after(text, dot + 3, p))
            }
            (None, false) => unread_rest(text, end),
        };
        out.push(OldCite {
            at: start..end,
            path: text[start..dot + 3].to_string(),
            lines,
            member,
            more,
            parent: None,
            bare: false,
            in_comment: in_comment(start),
            doubt: odd.then_some(UNREAD),
        });
        from = end;
    }
    let files = out.len();
    for at in bare_starts(text, &out) {
        if !in_comment(at) {
            continue;
        }
        let (lines, end) = line_list(text, at);
        if !lines.is_empty() {
            out.push(OldCite {
                at: at..end,
                path: String::new(),
                lines,
                member: None,
                more: Vec::new(),
                parent: None,
                bare: true,
                in_comment: true,
                doubt: unread_rest(text, end).then_some(UNREAD),
            });
        }
    }
    attach(text, &mut out, files);
    // Sort by place; a parent index moves with its file citation.
    let mut order: Vec<usize> = (0..out.len()).collect();
    order.sort_by_key(|&i| out[i].at.start);
    let mut new_at = vec![0; out.len()];
    for (to, &from) in order.iter().enumerate() {
        new_at[from] = to;
    }
    order
        .into_iter()
        .map(|i| {
            let mut c = out[i].clone();
            c.parent = c.parent.map(|p| new_at[p]);
            c
        })
        .collect()
}

/// What a citation is looked up by in the runner history (`citation_convert`): for a file citation its file name,
/// lines and member, which a rewrite of its folders keeps; for a bare continuation (`:12` alone is in too many lines)
/// its whole line with every cited path cut to its file name, trimmed.
#[derive(Debug, Clone, PartialEq, Eq, PartialOrd, Ord)]
pub enum Key {
    Cite(Cited),
    Line(String),
}

/// A file citation without its folders: the file name, the lines and the members.
#[derive(Debug, Clone, PartialEq, Eq, PartialOrd, Ord)]
pub struct Cited {
    name: String,
    lines: Vec<(u32, u32)>,
    member: Option<String>,
    more: Vec<More>,
}

/// What one line of text writes, in the form [`Key`] compares.
pub struct Written {
    cites: Vec<Cited>,
    line: String,
}

impl Key {
    /// The key of citation `k` of `cites`, found in `text`.
    pub fn of(text: &str, cites: &[OldCite], k: usize) -> Key {
        let c = &cites[k];
        if c.bare {
            let line = c.line_in(text);
            Key::Line(names_only(line, &find(line, Form::Prose)))
        } else {
            Key::Cite(Cited::of(c))
        }
    }

    /// Whether `w` writes this key: the same file name, lines and member in one of its citations (a whole citation, so
    /// `Foo.al:12` is not `Foo.al:123` or `XFoo.al:12`), or the same line.
    pub fn written_in(&self, w: &Written) -> bool {
        match self {
            Key::Cite(c) => w.cites.contains(c),
            Key::Line(l) => w.line == *l,
        }
    }
}

impl Cited {
    fn of(c: &OldCite) -> Cited {
        Cited {
            name: file_name(&c.path).to_string(),
            lines: c.lines.clone(),
            member: c.member.clone(),
            more: c.more.clone(),
        }
    }
}

impl Written {
    pub fn of(line: &str) -> Written {
        if !line.contains(".al") {
            return Written {
                cites: Vec::new(),
                line: line.trim().to_string(),
            };
        }
        let found = find(line, Form::Prose);
        Written {
            cites: found.iter().filter(|c| !c.bare).map(Cited::of).collect(),
            line: names_only(line, &found),
        }
    }
}

/// `line` with each cited path (of `cites`, its citations) cut to its file name, trimmed.
fn names_only(line: &str, cites: &[OldCite]) -> String {
    let mut out = String::with_capacity(line.len());
    let mut last = 0;
    for c in cites.iter().filter(|c| !c.bare) {
        out.push_str(&line[last..c.at.start]);
        out.push_str(file_name(&c.path));
        last = c.at.start + c.path.len();
    }
    out.push_str(&line[last..]);
    out.trim().to_string()
}

/// The file name of a cited path (`record/X/TFoo.al` gives `TFoo.al`).
fn file_name(path: &str) -> &str {
    path.rsplit('/').next().unwrap_or(path)
}

/// One more member named after a citation by name (review r3 of PR 9454, follow-up 3).
#[derive(Debug, Clone, PartialEq, Eq, PartialOrd, Ord)]
pub enum More {
    /// `, :Other`: a whole name.
    Name(String),
    /// ` and _2`, `, _Import`: a suffix that replaces the end of the cited name.
    Suffix(String),
    /// ` to _3`, `..3`: the last name of a run of numbered names that starts at the name before it; a suffix as
    /// [`More::Suffix`], or digits that replace the number the name before it ends in.
    UpTo(String),
}

impl OldCite {
    /// The members a citation by name names: its own name (a name `has` knows), then each of [`OldCite::more`] read
    /// against it. A suffix is read appended (`A_B_C, _D` gives `A_B_C_D`), at every `_` of the name (`A_D` or
    /// `A_B_D`) and at every lower-case-to-upper-case step without its `_` (`A_BcDe, _Fg` gives `A_BcFg`); it names a
    /// member only when exactly one reading is a name `has` knows. A run names each number from the name before it to
    /// its end; each must be a name `has` knows. An error says why the names cannot be told, so that the citation is left
    /// for a hand fix.
    pub fn names(&self, has: impl Fn(&str) -> bool) -> Result<Vec<String>, String> {
        let Some(first) = &self.member else {
            return Ok(Vec::new());
        };
        // The first name before the more names, so that a hand fix names the right cause (review r1 of #9554, LOW 2).
        if !has(first) {
            return Err(format!("no member is named `{first}`"));
        }
        let mut out = vec![first.clone()];
        let read = |s: &str| read_suffix(first, s, &has);
        for m in &self.more {
            match m {
                More::Name(n) => out.push(n.clone()),
                More::Suffix(s) => out.push(read(s)?),
                More::UpTo(s) => {
                    let prev = out.last().cloned().unwrap_or_default();
                    let (stem, from) = numbered(&prev).ok_or_else(|| format!("`{prev}` ends in no number"))?;
                    let last = if s.bytes().all(|c| c.is_ascii_digit()) {
                        format!("{stem}{s}")
                    } else {
                        read(s)?
                    };
                    let to = match numbered(&last) {
                        Some((st, to)) if st == stem && to > from => to,
                        _ => return Err(format!("`{prev}` to `{last}` is no run of numbers")),
                    };
                    for k in from + 1..=to {
                        let n = format!("{stem}{k}");
                        if !has(&n) {
                            return Err(format!("no member is named `{n}`"));
                        }
                        out.push(n);
                    }
                }
            }
        }
        Ok(out)
    }

    /// The text line of `text` that holds this citation.
    pub fn line_in<'t>(&self, text: &'t str) -> &'t str {
        let start = text[..self.at.start].rfind('\n').map_or(0, |i| i + 1);
        let end = text[self.at.start..]
            .find('\n')
            .map_or(text.len(), |i| self.at.start + i);
        &text[start..end]
    }
}

/// The one name `has` knows that suffix `s` (`_D`) makes of `name` ([`suffix_readings`]); an error when none or several
/// do.
pub fn read_suffix(name: &str, s: &str, has: impl Fn(&str) -> bool) -> Result<String, String> {
    let found: BTreeSet<String> = suffix_readings(name, s).into_iter().filter(|n| has(n)).collect();
    let mut it = found.iter();
    match (it.next(), it.next()) {
        (Some(n), None) => Ok(n.clone()),
        (None, _) => Err(format!("no member reads as `{name}` ending in `{s}`")),
        (Some(a), Some(b)) => Err(format!("`{s}` after `{name}` reads as `{a}` or `{b}`")),
    }
}

/// Each name that suffix `s` (`_D`) makes of `name`: `name` with `s` appended, `name` cut at one of its `_` with `s`
/// after it, or cut at one of its lower-case-to-upper-case steps with `s` after it without its `_`. Authors mean both
/// append and replace, in one corpus file (review r1 of #9554, MED 1).
fn suffix_readings(name: &str, s: &str) -> Vec<String> {
    let b = name.as_bytes();
    let bare = s.trim_start_matches('_');
    let mut out = vec![format!("{name}{s}")];
    for k in 1..b.len() {
        if b[k] == b'_' {
            out.push(format!("{}{s}", &name[..k]));
        } else if b[k].is_ascii_uppercase() && (b[k - 1].is_ascii_lowercase() || b[k - 1].is_ascii_digit()) {
            out.push(format!("{}{bare}", &name[..k]));
        }
    }
    out
}

/// A name that ends in a number without a leading zero (`Export_12`): the text before the number and the number.
fn numbered(name: &str) -> Option<(&str, u32)> {
    let stem = name.trim_end_matches(|c: char| c.is_ascii_digit());
    let digits = &name[stem.len()..];
    (!digits.is_empty() && (digits == "0" || !digits.starts_with('0')))
        .then(|| digits.parse().ok().map(|n| (stem, n)))
        .flatten()
}

/// The more members named after a citation by name that ends at `at`, and the byte after the last one: each a run of
/// ` `, `,`, `/` and `&` (or `..`), maybe `and`, `or` or `to` and blanks, then `:Name`, `_Suffix`, or after `..` or
/// `to` digits. It stops at anything else, such as a whole name without `:` (prose).
fn more_names(text: &str, at: usize) -> (Vec<More>, usize) {
    let b = text.as_bytes();
    let word_len = |from: usize| {
        b[from..]
            .iter()
            .take_while(|c| c.is_ascii_alphanumeric() || **c == b'_')
            .count()
    };
    let mut out = Vec::new();
    let mut i = at;
    loop {
        let (mut j, mut run) = if text[i..].starts_with("..") {
            (i + 2, true)
        } else {
            (i + b[i..].iter().take_while(|c| b" ,/&".contains(c)).count(), false)
        };
        if j > i
            && !run
            && let Some(w) = ["and ", "or ", "to "].iter().find(|w| text[j..].starts_with(**w))
        {
            run = *w == "to ";
            j += w.len();
            j += b[j..].iter().take_while(|c| **c == b' ').count();
        }
        if j == i {
            break;
        }
        let next = match b.get(j) {
            Some(b':') if !run => member_at(text, j).map(|n| {
                let end = j + 1 + n.len();
                (More::Name(n), end)
            }),
            Some(b'_') => {
                let n = word_len(j);
                let s = text[j..j + n].to_string();
                Some((if run { More::UpTo(s) } else { More::Suffix(s) }, j + n))
            }
            Some(c) if run && c.is_ascii_digit() => {
                let n = word_len(j);
                let s = &text[j..j + n];
                s.bytes()
                    .all(|c| c.is_ascii_digit())
                    .then(|| (More::UpTo(s.to_string()), j + n))
            }
            _ => None,
        };
        let Some((m, end)) = next else { break };
        out.push(m);
        i = end;
    }
    (out, i)
}

/// The 1-based line of byte `at`.
pub fn line_of(text: &str, at: usize) -> usize {
    text[..at].matches('\n').count() + 1
}

/// The doubt of a citation whose line list does not read to its end.
const UNREAD: &str = "the text after the path does not read as a line list";

/// The name after the `:` at `at` (`File.al:Name`): a letter or `_`, then letters, digits and `_`.
fn member_at(text: &str, at: usize) -> Option<String> {
    let rest = text[at..].strip_prefix(':')?;
    let n = rest
        .bytes()
        .take_while(|c| c.is_ascii_alphanumeric() || *c == b'_')
        .count();
    let name = &rest[..n];
    name.bytes()
        .next()
        .is_some_and(|c| c.is_ascii_alphabetic() || c == b'_')
        .then(|| name.to_string())
}

/// Whether the text at `end` (after a line list or a path) names more lines it does not read: a run of ` `, `,`, `;`,
/// `/`, `.`, `&`, `+` and `-`, then maybe `and`, `or` or `to` and such a run, then maybe `:`, then a digit (`,86-90`, `..157`,
/// `, and 1362`, ` or :20`; review r2 of PR 9454, H1). A false hit only makes one more hand fix.
fn unread_rest(text: &str, end: usize) -> bool {
    let b = text.as_bytes();
    let run = |at: usize| at + b[at..].iter().take_while(|c| b" ,;/.&+-".contains(c)).count();
    let mut i = run(end);
    if let Some(w) = ["and", "or", "to"].iter().find(|w| text[i..].starts_with(**w)) {
        let after = run(i + w.len());
        if i > end && after > i + w.len() {
            i = after;
        }
    }
    if b.get(i) == Some(&b':') {
        i += 1;
    }
    b.get(i).is_some_and(u8::is_ascii_digit)
}

/// Whether `text` holds `p` at `at`, then a digit.
fn digit_after(text: &str, at: usize, p: &str) -> bool {
    text[at..].starts_with(p) && text.as_bytes().get(at + p.len()).is_some_and(u8::is_ascii_digit)
}

/// The byte after a list separator at `at` that a digit follows (`,20` with no space, `, :20`, `,:20`, ` and :20`).
fn next_range(text: &str, at: usize) -> Option<usize> {
    [",", ", :", ",:", " and :"]
        .iter()
        .find_map(|p| digit_after(text, at, p).then_some(at + p.len()))
}

/// The byte ranges of a markdown file outside its generated blocks (a `<!-- name:begin (generated ...` line up to its
/// `<!-- name:end -->` line). A generated row is a registry text (`docs/probes-needed.md`), which stays like a string
/// literal: converted, it would differ from its source.
pub(crate) fn outside_generated(text: &str) -> Vec<Range<usize>> {
    let mut out = Vec::new();
    let (mut start, mut at) = (0, 0);
    let mut end_line: Option<String> = None;
    for line in text.split_inclusive('\n') {
        let body = line.trim();
        match &end_line {
            None => {
                if let Some((name, _)) = body
                    .strip_prefix("<!-- ")
                    .and_then(|r| r.split_once(":begin (generated"))
                {
                    out.push(start..at);
                    end_line = Some(format!("<!-- {name}:end -->"));
                }
            }
            Some(end) if body == end => {
                start = at + line.len();
                end_line = None;
            }
            Some(_) => {}
        }
        at += line.len();
    }
    if end_line.is_none() {
        out.push(start..at);
    }
    out
}

/// The byte ranges of the comment lines of a data file: lines that start with `#` or `//` after blanks.
fn comment_lines(text: &str) -> Vec<Range<usize>> {
    let mut out = Vec::new();
    let mut start = 0;
    for line in text.split_inclusive('\n') {
        let body = line.trim_start();
        if body.starts_with('#') || body.starts_with("//") {
            out.push(start..start + line.len());
        }
        start += line.len();
    }
    out
}

/// A byte of a path in the old form.
fn path_byte(c: u8) -> bool {
    c.is_ascii_alphanumeric() || matches!(c, b'_' | b'.' | b'/' | b'-')
}

/// The line list at `at` (`:12-14, :20` or `,20` after a first line): the ranges and the byte after the last one.
/// The list starts with its `:` (after a path, or a bare continuation's own).
fn line_list(text: &str, at: usize) -> (Vec<(u32, u32)>, usize) {
    let b = text.as_bytes();
    let mut lines = Vec::new();
    let mut i = at;
    if b.get(i) != Some(&b':') {
        return (lines, i);
    }
    let Some((r, n)) = range_at(text, i + 1) else {
        return (lines, i);
    };
    lines.push(r);
    i += 1 + n;
    while let Some(j) = next_range(text, i) {
        let Some((r, n)) = range_at(text, j) else { break };
        lines.push(r);
        i = j + n;
    }
    (lines, i)
}

/// `12`, `12-14` or `12-:14` at `at`, not followed by a letter, a digit or `:` and a digit: the range and its length
/// in bytes.
fn range_at(text: &str, at: usize) -> Option<((u32, u32), usize)> {
    let b = text.as_bytes();
    let digits = |from: usize| b[from.min(b.len())..].iter().take_while(|c| c.is_ascii_digit()).count();
    let n = digits(at);
    let first: u32 = text.get(at..at + n)?.parse().ok()?;
    let mut len = n;
    let mut last = first;
    if b.get(at + n) == Some(&b'-') {
        // `12-14`, and `12-:14`: the same range (226 rows in the dry run of corpus-detach step 3a).
        let from = at + n + 1 + usize::from(b.get(at + n + 1) == Some(&b':'));
        let m = digits(from);
        if m > 0 {
            last = text[from..from + m].parse().ok()?;
            len = from + m - at;
        }
    }
    let colon_digit = b.get(at + len) == Some(&b':') && b.get(at + len + 1).is_some_and(u8::is_ascii_digit);
    if b.get(at + len).is_some_and(|c| c.is_ascii_alphanumeric() || *c == b'_') || colon_digit || last < first {
        return None;
    }
    Some(((first, last), len))
}

/// Where a bare `:line` starts: a `:` and a digit after a space, tab, `(`, `[` or `,`, outside every file citation.
fn bare_starts(text: &str, files: &[OldCite]) -> Vec<usize> {
    let b = text.as_bytes();
    let mut out = Vec::new();
    let mut taken = files.iter().map(|c| c.at.clone()).peekable();
    let mut i = 1;
    while i + 1 < b.len() {
        while taken.peek().is_some_and(|r| r.end <= i) {
            taken.next();
        }
        if let Some(r) = taken.peek()
            && r.contains(&i)
        {
            i = r.end;
            continue;
        }
        if b[i] == b':' && b[i + 1].is_ascii_digit() && matches!(b[i - 1], b' ' | b'\t' | b'(' | b'[' | b',') {
            let (lines, end) = line_list(text, i);
            if !lines.is_empty() {
                out.push(i);
                i = end;
                continue;
            }
        }
        i += 1;
    }
    out
}

/// Gives each bare continuation (at `files..`) the nearest file citation: the last one up to [`BARE_AFTER`] lines
/// above it, else the first one on its line or up to [`BARE_BEFORE`] lines below it. Several files up to
/// [`BARE_AFTER`] lines above it: which one it continues is unclear (a doubt), unless it continues a list, on the line of
/// the citation before it or the next line (that citation its file or a bare line without a doubt).
fn attach(text: &str, cites: &mut [OldCite], files: usize) {
    let line = |at: usize| line_of(text, at);
    let file_lines: Vec<usize> = cites[..files].iter().map(|c| line(c.at.start)).collect();
    // The bare line before: its byte, its line and whether it has a doubt.
    let mut last: Option<(usize, usize, bool)> = None;
    for k in files..cites.len() {
        let (at, l) = (cites[k].at.start, line(cites[k].at.start));
        let near_above: Vec<usize> = (0..files)
            .filter(|&f| cites[f].at.start < at && file_lines[f] + BARE_AFTER >= l)
            .collect();
        let before = near_above.last().copied();
        let after = || (0..files).find(|&f| cites[f].at.start > at && file_lines[f] <= l + BARE_BEFORE);
        cites[k].parent = before.or_else(after);
        let above: BTreeSet<&str> = near_above.iter().map(|&f| file_name(&cites[f].path)).collect();
        let in_list = match (before, last) {
            (Some(f), Some((prev, bl, doubt))) if prev > cites[f].at.start => !doubt && bl + 1 >= l,
            (Some(f), _) => file_lines[f] + 1 >= l,
            (None, _) => false,
        };
        if above.len() > 1 && !in_list {
            cites[k]
                .doubt
                .get_or_insert("a bare line number below several cited files");
        }
        last = Some((at, l, cites[k].doubt.is_some()));
    }
}

/// The byte ranges of the comments of Rust source `text` (`//`, `/* */`); strings, raw strings and char literals are
/// skipped so a `//` inside them is no comment.
fn rust_comments(text: &str) -> Vec<Range<usize>> {
    let b = text.as_bytes();
    let ident = |i: usize| i > 0 && (b[i - 1].is_ascii_alphanumeric() || b[i - 1] == b'_');
    let mut out = Vec::new();
    let mut i = 0;
    while i < b.len() {
        match b[i] {
            b'/' if b.get(i + 1) == Some(&b'/') => {
                let start = i;
                while i < b.len() && b[i] != b'\n' {
                    i += 1;
                }
                out.push(start..i);
            }
            b'/' if b.get(i + 1) == Some(&b'*') => {
                let (start, mut depth) = (i, 0);
                while i < b.len() {
                    if b[i] == b'/' && b.get(i + 1) == Some(&b'*') {
                        depth += 1;
                        i += 2;
                    } else if b[i] == b'*' && b.get(i + 1) == Some(&b'/') {
                        depth -= 1;
                        i += 2;
                        if depth == 0 {
                            break;
                        }
                    } else {
                        i += 1;
                    }
                }
                out.push(start..i);
            }
            b'r' if !ident(i) || (i > 0 && b[i - 1] == b'b' && !ident(i - 1)) => {
                let hashes = b[i + 1..].iter().take_while(|c| **c == b'#').count();
                if b.get(i + 1 + hashes) == Some(&b'"') {
                    let close = format!("\"{}", "#".repeat(hashes));
                    let body = i + 2 + hashes;
                    i = text[body..].find(&close).map_or(b.len(), |k| body + k + close.len());
                } else {
                    i += 1;
                }
            }
            b'"' => {
                i += 1;
                while i < b.len() && b[i] != b'"' {
                    i += if b[i] == b'\\' { 2 } else { 1 };
                }
                i += 1;
            }
            b'\'' => {
                // A char literal (`'x'`, `'\n'`, `'é'`) or a lifetime (`'a`).
                if b.get(i + 1) == Some(&b'\\') {
                    i += 2;
                    while i < b.len() && b[i] != b'\'' {
                        i += 1;
                    }
                    i += 1;
                } else if let Some(c) = text.get(i + 1..).and_then(|r| r.chars().next())
                    && b.get(i + 1 + c.len_utf8()) == Some(&b'\'')
                {
                    i += 2 + c.len_utf8();
                } else {
                    i += 1;
                }
            }
            _ => i += 1,
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    /// A citation's text, its line ranges, its parent and whether it is in a comment.
    type Shape = (String, Vec<(u32, u32)>, Option<usize>, bool);

    fn shapes(text: &str, form: Form) -> Vec<Shape> {
        find(text, form)
            .into_iter()
            .map(|c| (text[c.at.clone()].to_string(), c.lines, c.parent, c.in_comment))
            .collect()
    }

    #[test]
    fn the_line_lists_of_the_old_form_parse() {
        let t = "a (record/X/TFoo.al:12-14), B.al:273,312,351; C.al:29, :59; D.al:12 and :20, E.al, F.al:7.";
        let got = shapes(t, Form::Prose);
        let want = [
            ("record/X/TFoo.al:12-14", vec![(12, 14)]),
            ("B.al:273,312,351", vec![(273, 273), (312, 312), (351, 351)]),
            ("C.al:29, :59", vec![(29, 29), (59, 59)]),
            ("D.al:12 and :20", vec![(12, 12), (20, 20)]),
            ("E.al", vec![]),
            ("F.al:7", vec![(7, 7)]),
        ];
        assert_eq!(got.len(), want.len(), "{got:?}");
        for (g, (text, lines)) in got.iter().zip(want) {
            assert_eq!((g.0.as_str(), &g.1), (text, &lines));
        }
    }

    #[test]
    fn a_line_number_that_does_not_read_as_a_list_marks_the_citation() {
        // `:12:5` is no line list; the citation is not a whole file. `:279-302: text` is one (a colon and prose after it).
        // A list whose next part does not read (`,86-90:12`) is not the first part alone. `File.al:Name` names a member;
        // `File.al:Pk*_Order` a pattern of names.
        let t =
            "Q.al:279-302: No; R.al:12:5; S.al:3; T.al; U.al:50-56,86-90:1; V.al:Some_Test; W.al: x; X.al:Pk*_Order";
        let got = find(t, Form::Prose);
        let odd: Vec<(&str, bool)> = got.iter().map(|c| (c.path.as_str(), c.doubt.is_some())).collect();
        let want = [("Q.al", false), ("R.al", true), ("S.al", false), ("T.al", false)];
        assert_eq!(odd[..4], want);
        assert_eq!(
            odd[4..],
            [("U.al", true), ("V.al", false), ("W.al", false), ("X.al", true)]
        );
        assert_eq!(got[0].lines, [(279, 302)]);
        let named: Vec<(&str, Option<&str>)> = got.iter().map(|c| (&t[c.at.clone()], c.member.as_deref())).collect();
        assert_eq!(named[5], ("V.al:Some_Test", Some("Some_Test")));
        assert_eq!(named[6], ("W.al", None));
    }

    #[test]
    fn a_word_that_only_holds_al_is_no_citation() {
        assert!(find("the .al files, x.alpha, Foo.al_x, 12:30, a:5", Form::Prose).is_empty());
    }

    #[test]
    fn a_bare_continuation_takes_the_nearest_file_citation() {
        let t = "// pinned (A.al:12), not 1 (:168)\n// next\n// and :20-22\n// B.al:5\n";
        let got = shapes(t, Form::Rust);
        let texts: Vec<&str> = got.iter().map(|g| g.0.as_str()).collect();
        assert_eq!(texts, ["A.al:12", ":168", ":20-22", "B.al:5"]);
        // Both continuations belong to A.al (index 0).
        assert_eq!((got[1].2, got[2].2), (Some(0), Some(0)));
        // A continuation before its file citation, with none above: the file citation on the same line.
        let got = shapes("// (Run :267-296) and x/Edges.al.\n", Form::Rust);
        assert_eq!(got[0].0, ":267-296");
        assert_eq!(got[0].2, Some(1));
    }

    #[test]
    fn a_bare_line_below_several_cited_files_is_doubtful() {
        // `:268` and `:274` continue A.al or B.al (nothing cited on the line above them): a hand fix. A bare line on
        // the line of the citation before it, or on the next line, continues a list: `:9`, and `:204` and `:234`.
        let t = "// A.al:223-257 and\n// B.al:432 then\n// more\n// (:268, :274 calls)\n// C.al:1 (blank), :9 (value)\n\
                 // D.al:174\n// x, :204 y, :234 z\n";
        let got = find(t, Form::Rust);
        let doubt: Vec<(&str, bool)> = got.iter().map(|c| (&t[c.at.clone()], c.doubt.is_some())).collect();
        let want = [
            ("A.al:223-257", false),
            ("B.al:432", false),
            (":268, :274", true),
            ("C.al:1", false),
            (":9", false),
            ("D.al:174", false),
            (":204", false),
            (":234", false),
        ];
        assert_eq!(doubt, want);
    }

    #[test]
    fn a_data_file_is_read_in_its_comment_lines_only() {
        // A row of a data file is a key a test reads (`fm_eval_cells.tsv`); its `#` and `//` lines are prose.
        let t = "# A.al:3 is the source\nA.al:4\t1033\tb\n  // B.al:5\nx | pinned by C.al: y\n";
        let got: Vec<(String, bool)> = shapes(t, Form::Data).into_iter().map(|g| (g.0, g.3)).collect();
        let want = [("A.al:3", true), ("A.al:4", false), ("B.al:5", true), ("C.al", false)];
        assert_eq!(got.iter().map(|(s, b)| (s.as_str(), *b)).collect::<Vec<_>>(), want);
    }

    #[test]
    fn a_range_to_a_colon_line_reads_as_the_range() {
        // `File.al:N-:M` (226 rows in the dry run of corpus-detach step 3a) is the range N to M, as `File.al:N-M`.
        let got = find("A.al:12-:20, :30-:31 x (:5-:7)\n", Form::Prose);
        let lines: Vec<_> = got.iter().map(|c| (c.lines.clone(), c.doubt)).collect();
        assert_eq!(lines, [(vec![(12, 20), (30, 31)], None), (vec![(5, 7)], None)]);
        // Down, or a letter after it: no range, as for `N-M`.
        assert!(find("A.al:20-:12\n", Form::Prose)[0].lines.is_empty());
        assert!(find("A.al:12-:20a\n", Form::Prose)[0].lines.is_empty());
    }

    #[test]
    fn a_generated_block_of_a_markdown_file_is_not_read() {
        // `docs/probes-needed.md` holds tables generated from registry texts (`assumptions:begin`, `refusal-keys:begin`);
        // a converted row there would differ from its registry text, which stays.
        let t = "A.al:1\n<!-- x-y:begin (generated from z) -->\n| B.al:2 |\n<!-- x-y:end -->\nC.al:3 (:4)\n";
        let got: Vec<(String, bool)> = shapes(t, Form::Prose).into_iter().map(|g| (g.0, g.3)).collect();
        let want = [("A.al:1", true), ("B.al:2", false), ("C.al:3", true), (":4", true)];
        assert_eq!(got.iter().map(|(s, b)| (s.as_str(), *b)).collect::<Vec<_>>(), want);
    }

    #[test]
    fn a_rust_file_is_read_in_its_comments_only() {
        let t = "// A.al:1\nlet s = \"B.al:2 // C.al:3\";\nlet c = '\"'; /* D.al:4 */ include_str!(\"E.al\");\nfn f<'a>() {} // F.al:5\n";
        let got: Vec<(String, bool)> = shapes(t, Form::Rust).into_iter().map(|g| (g.0, g.3)).collect();
        let want = [
            ("A.al:1", true),
            ("B.al:2", false),
            ("C.al:3", false),
            ("D.al:4", true),
            ("E.al", false),
            ("F.al:5", true),
        ];
        assert_eq!(got.iter().map(|(s, b)| (s.as_str(), *b)).collect::<Vec<_>>(), want);
    }

    /// Review r1 of PR 9454, H2: a tail that names more lines than the list read is a hand fix, never a partial token.
    #[test]
    fn a_tail_that_names_more_lines_marks_the_citation() {
        let tails = [
            "A.al:12, 20.",
            "A.al:380-447, 566-605, 640-670.",
            "A.al:12 and 20",
            "A.al:10-16 and 36",
            "A.al:12 or 20",
            "A.al:12 or :20",
            "A.al:958/:1184",
            "A.al:958/1184",
            "A.al line 5",
            "A.al lines 2591-2600",
            // Review r2 of PR 9454, H1: any run of separators, then `and`, `or` or `to`, then `:`, then a digit.
            "A.al:146..157,",
            "A.al:852-1001, and 1362",
            "A.al:12 & 20",
            "A.al:12 to 20",
            "A.al:12 + :20",
            "A.al:12; 20",
            "A.al:12 - 20",
            "A.al, 20",
            "A.al :20",
        ];
        // The file citation has the doubt (` or :20` is also a bare continuation of it; a group with a hand fix stays whole).
        for t in tails {
            let got = find(t, Form::Prose);
            assert_eq!(got[0].doubt, Some(UNREAD), "{t}: {got:?}");
        }
        // A bare continuation with such a tail.
        let got = find("// A.al:3 then (:12, 20)\n", Form::Rust);
        assert_eq!(got[1].doubt, Some(UNREAD), "{got:?}");
        // Prose after a list or a path that names no line.
        for t in [
            "A.al:12, the test",
            "A.al:12 and the rest",
            "A.al:12/x",
            "A.al lines up",
            "A.al:12.",
            "A.al:12 to the end",
            "A.al:12 and, the rest",
            "A.al:12 order 2",
            "A.al:12 & x",
            "A.al, the test",
        ] {
            assert_eq!(find(t, Form::Prose)[0].doubt, None, "{t}");
        }
    }

    /// Review r1 of PR 9454, H1 and L4: the key a citation is looked up by in the history is its file name and line
    /// list (a path rewrite does not change it), matched whole: `Foo.al:12` is not `Foo.al:123` or `XFoo.al:12`.
    #[test]
    fn a_key_matches_the_same_file_name_and_lines_only() {
        let text = "// see types/Foo.al:12, ok";
        let k = Key::of(text, &find(text, Form::Rust), 0);
        let has = |line: &str| k.written_in(&Written::of(line));
        assert!(has("// old/path/Foo.al:12 here"));
        assert!(has("+Foo.al:12"));
        for line in [
            "// Foo.al:123",
            "// XFoo.al:12",
            "// Foo.al:12-14",
            "// Bar.al:12",
            "// Foo.al:Name",
        ] {
            assert!(!has(line), "{line}");
        }
        // A bare continuation: its whole line with the paths as file names, equal after trimming.
        let text = "    // app/Foo.al:12, not 1 (:168)";
        let cites = find(text, Form::Rust);
        let k = Key::of(text, &cites, 1);
        let has = |line: &str| k.written_in(&Written::of(line));
        assert!(has("// Foo.al:12, not 1 (:168)"));
        assert!(has("  // x/y/Foo.al:12, not 1 (:168)  "));
        for line in [
            "// Foo.al:12, not 1 (:1680)",
            "// Foo.al:12, not 1 (:168) more",
            "// :168",
        ] {
            assert!(!has(line), "{line}");
        }
    }

    /// Review r3 of PR 9454, follow-up 3: the more names after a citation by name are part of it.
    #[test]
    fn more_names_after_a_citation_by_name_are_read() {
        let s = |x: &str| More::Suffix(x.into());
        let up = |x: &str| More::UpTo(x.into());
        let cases: [(&str, &str, Vec<More>); 9] = [
            ("A.al:T_1 and _2 pin", "A.al:T_1 and _2", vec![s("_2")]),
            ("A.al:T_1..3, x", "A.al:T_1..3", vec![up("3")]),
            (
                "A.al:T_1 to _4 and _8, Other_1 and _2",
                "A.al:T_1 to _4 and _8",
                vec![up("_4"), s("_8")],
            ),
            ("A.al:T_A / _B / _C.", "A.al:T_A / _B / _C", vec![s("_B"), s("_C")]),
            ("A.al:T, :Other).", "A.al:T, :Other", vec![More::Name("Other".into())]),
            // Stops at a whole name without `:` (prose), a line list, an ellipsis and plain prose.
            ("A.al:T, Other", "A.al:T", vec![]),
            ("A.al:T, :284-305", "A.al:T", vec![]),
            ("A.al:T... x", "A.al:T", vec![]),
            ("A.al:T, 12345.0 and 2", "A.al:T", vec![]),
        ];
        for (text, cited, more) in cases {
            let got = &find(text, Form::Prose)[0];
            assert_eq!((&text[got.at.clone()], &got.more), (cited, &more), "{text}");
            assert_eq!(got.doubt, None, "{text}");
        }
        // A pattern of names is a doubt, as after the first name.
        assert_eq!(find("A.al:T_1, _Dec_*", Form::Prose)[0].doubt, Some(UNREAD));
        // The more names are part of the key.
        let text = "// A.al:T_1 and _2";
        let k = Key::of(text, &find(text, Form::Rust), 0);
        assert!(k.written_in(&Written::of("// x/A.al:T_1 and _2 here")));
        assert!(!k.written_in(&Written::of("// A.al:T_1 here")));
    }

    #[test]
    fn the_names_of_a_citation_by_name_are_read_against_the_file() {
        let names = |text: &str, known: &[&str]| find(text, Form::Prose)[0].names(|n| known.contains(&n));
        let known = [
            "T_1",
            "T_2",
            "T_3",
            "A_B_C",
            "A_B_D",
            "K_FailWithValue",
            "K_FailWithoutValue",
        ];
        assert_eq!(names("A.al:T_1 to _3", &known).unwrap(), ["T_1", "T_2", "T_3"]);
        assert_eq!(names("A.al:T_2..3", &known).unwrap(), ["T_2", "T_3"]);
        assert_eq!(names("A.al:A_B_C, _D", &known).unwrap(), ["A_B_C", "A_B_D"]);
        assert_eq!(
            names("A.al:K_FailWithValue, _WithoutValue", &known).unwrap(),
            ["K_FailWithValue", "K_FailWithoutValue"]
        );
        // The append reading (review r1 of #9554, MED 1): `_D` after `Q_X` may mean `Q_X_D`.
        assert_eq!(names("A.al:Q_X, _D", &["Q_X", "Q_X_D"]).unwrap(), ["Q_X", "Q_X_D"]);
        // The first name is checked before the more names (review r1 of #9554, LOW 2).
        assert_eq!(
            names("A.al:Z_1 and _2", &known).unwrap_err(),
            "no member is named `Z_1`"
        );
        // No reading, two readings, a run with a gap or that goes down, a run from a name without a number.
        for (text, known) in [
            ("A.al:T_1 and _9", &known[..]),
            ("A.al:A_B_C, _D", &["A_B_C", "A_D", "A_B_D"][..]),
            ("A.al:A_B_C, _D", &["A_B_C", "A_B_C_D", "A_D"][..]),
            ("A.al:T_1..4", &known[..]),
            ("A.al:T_3..1", &known[..]),
            ("A.al:A_B_C to _3", &known[..]),
        ] {
            assert!(names(text, known).is_err(), "{text}");
        }
    }
}
