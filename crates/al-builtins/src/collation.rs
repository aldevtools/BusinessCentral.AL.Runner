//! Text order for `<`, `>`, `<=` and `>=`: the culture order of the en-US service tier, not code
//! points (corpus:"Probe Format Eval Text"/Operators_TextComparison_IsCultureOrderAndCaseSensitiveEquality).
//!
//! Three levels, as in a UCA collation: letters compare by base letter first (`a` before `b`
//! whatever the case, punctuation before digits before letters, a space before a letter); an accent
//! comes next (`a` before `ä`); the case comes last (`a` before `A`).
//!
//! The operators (`compare`) know ASCII and the accented Latin-1 letters and refuse anything else, and two different accents
//! on one letter. The order of the database (`text_key_order`: keys, ranges and comparisons of a filter, `compare_query`) knows
//! every letter of the one table `ACCENTED`, `þ`, and `ß`, `Æ` and `Œ` as two letters; it puts any other character after them, by
//! code point. `same_spelling` is the database's equality; `fold_accents` reads a text with its accents ignored.
//! Entry points: `compare`, `text_key_order`, `code_filter_order`, `compare_query`, `same_spelling`.

use std::cmp::Ordering;

/// ASCII punctuation and symbols in the order of the root collation, lowest first.
const SYMBOLS: &str = " _-,;:!?.'\"()[]{}@*/\\&#%`^+<=>|~$";

/// ASCII punctuation and symbols in the order of the keys of a normal record (SQL Server), lowest first; the hyphen and the
/// apostrophe are not here, as they do not count at the first level ([`compare_key`]). Measured: record/keys-sorting/
/// KeyPunctuationOrder.al:194-236 (staging r6980), the same for a Code and a Text key and at the start, inside and at the end of a
/// value. A double quote before a comma agrees with corpus:"LT Y14 SM Tests"/Evaluate_RecordId_TextKey.
const KEY_SYMBOLS: &str = " !\"#$%&()*,./:;?@[\\]^_`{|}~+<=>";

/// The letters with an accent, in the order of the keys, and the base letter each sorts next to: `a A á Á à À`. The one table
/// of accented letters. `Å`, `É`, `Ñ`, `Ö` and `Ø` are pinned by corpus:"Filter Collation Nordic"/SortOrder_Database_TextAndCodeKey, the
/// rest is assumption `latin-accent-order`. `Þ` (BC: after `T`) and the dotless `ı` (BC: after `i`) are not here and follow every
/// letter: a temporary record puts them elsewhere than a stored one, and an order does not know which record it sorts.
const ACCENTED: &[(&str, char)] = &[
    ("áàâäãå", 'a'),
    ("ćčç", 'c'),
    ("đð", 'd'),
    ("éèêë", 'e'),
    ("íìîï", 'i'),
    ("ł", 'l'),
    ("ñ", 'n'),
    ("óòôöõø", 'o'),
    ("š", 's'),
    ("úùûü", 'u'),
    ("ýÿ", 'y'),
    ("ž", 'z'),
];

/// The letters of [`ACCENTED`] the AL operators and an `@` filter do not know.
const KEY_ONLY: &str = "ćčđðłøšž";

/// The capital and small letters whose place in a key corpus:"Filter Collation Nordic" pins.
const PINNED: &str = "ÅåÉéÑñÖöØøßÆæŒœ";

#[derive(Clone, Copy, Default)]
struct Weight {
    primary: u32,
    /// The accented letter itself, if it is one.
    accent: Option<char>,
    upper: bool,
}

/// Who asks for an order: which characters have a weight, and how the symbols sort.
#[derive(Clone, Copy, PartialEq, Debug)]
enum Rule {
    /// The AL operators: a character without a weight is refused, `ø` and `ß` too.
    Operator,
    /// Keys and filters: total, with the symbols of [`KEY_SYMBOLS`].
    Key,
    /// The key order without what assumption `latin-accent-order` adds: [`KEY_ONLY`] letters have no weight and accents sort by
    /// code point. Only asked whether an answer of [`Rule::Key`] rests on the assumption.
    Unassumed,
}

/// The two letters a character is spelled as in the database's order: `Straße` ties with `Strasse`, `Ærø` with `AErø`, `Œ` with `OE`
/// (corpus:"Filter Collation Nordic"/SortOrder_Database_TextAndCodeKey, corpus:"Filter Collation Nordic"/Equality_Database_Expansions).
fn spelled(c: char) -> Option<(char, char)> {
    Some(match c {
        'ß' => ('s', 's'),
        'Æ' => ('A', 'E'),
        'æ' => ('a', 'e'),
        'Œ' => ('O', 'E'),
        'œ' => ('o', 'e'),
        _ => return None,
    })
}

/// The characters of `t`, each of [`spelled`] as its two letters.
fn spelling(t: &str) -> impl Iterator<Item = char> + Clone + '_ {
    t.chars().flat_map(|c| {
        let (first, second) = spelled(c).map_or((c, None), |(x, y)| (x, Some(y)));
        std::iter::once(first).chain(second)
    })
}

/// Whether the database calls two texts equal: the same characters, or the same once [`spelled`]. `ß` is `ss` and not `SS`, so a
/// Code, which holds `SS`, never has the tie of `ß` (corpus:"Filter Collation Nordic"/Equality_Database_Expansions). The same on a
/// Code and on a temporary record: corpus-pr3114:"Filter Collation Pairs"/CodePrimaryKeyPairs,
/// corpus-pr3114:"Filter Collation Pairs"/TemporaryTextPrimaryKeyPairs, corpus-pr3114:"Filter Collation Pairs"/TemporaryCodeSecondaryKeyPairs.
/// The caller does not know the record, so every tie of two spellings carries the mark of assumption `latin-accent-order`.
pub fn same_spelling(a: &str, b: &str) -> bool {
    if a == b {
        return true;
    }
    let tie = !(a.is_ascii() && b.is_ascii()) && spelling(a).eq(spelling(b));
    if tie {
        assume_letters();
    }
    tie
}

/// The order of two different accents on one letter; `None` when `rule` does not know it.
fn accent_order(p: char, q: char, rule: Rule) -> Option<Ordering> {
    let rank = |c: char| ACCENTED.iter().find_map(|(set, _)| set.chars().position(|x| x == c));
    match rule {
        Rule::Operator => None,
        Rule::Key => Some(rank(p).cmp(&rank(q))),
        Rule::Unassumed => Some(p.cmp(&q)),
    }
}

/// The first-level place of a small ASCII letter.
fn letter_place(c: char) -> u32 {
    2000 + (c as u32 - 'a' as u32)
}

fn weight(c: char, rule: Rule) -> Result<Weight, String> {
    let total = rule != Rule::Operator;
    let lower: char = c.to_lowercase().next().unwrap_or(c);
    let upper = c != lower;
    let known = match rule {
        Rule::Key => true,
        Rule::Operator => !KEY_ONLY.contains(lower),
        Rule::Unassumed => lower == 'ø' || !KEY_ONLY.contains(lower),
    };
    if let Some((_, base)) = ACCENTED.iter().find(|(set, _)| known && set.contains(lower)) {
        return Ok(Weight {
            primary: letter_place(*base),
            accent: Some(lower),
            upper,
        });
    }
    if lower.is_ascii_lowercase() {
        return Ok(Weight {
            primary: letter_place(lower),
            accent: None,
            upper,
        });
    }
    if c.is_ascii_digit() {
        return Ok(Weight {
            primary: 1000 + (c as u32 - '0' as u32),
            accent: None,
            upper: false,
        });
    }
    if total {
        if let Some(i) = KEY_SYMBOLS.find(c) {
            return Ok(Weight {
                primary: 100 + i as u32,
                accent: None,
                upper: false,
            });
        }
    }
    if let Some(i) = SYMBOLS.find(c).filter(|_| !total || matches!(c, '-' | '\'')) {
        return Ok(Weight {
            primary: 100 + 2 * i as u32,
            accent: None,
            upper: false,
        });
    }
    if total {
        // Only for the order of keys, which must be total: a character without a weight follows every weighted one, by code point.
        return Ok(Weight {
            primary: 100_000 + c as u32,
            accent: None,
            upper: false,
        });
    }
    Err(format!(
        "ordering of the character U+{:04X} (no collation weight)",
        c as u32
    ))
}

/// The order of two texts; `Err` names a character that has no weight.
pub fn compare(a: &str, b: &str) -> Result<Ordering, String> {
    compare_with(a, b, Rule::Operator)
}

/// Whether the key order places this character: ASCII, an accented letter or a [`spelled`] one.
fn placed(c: char) -> bool {
    c.is_ascii() || spelled(c).is_some() || weight(c, Rule::Key).is_ok_and(|w| w.primary < 100_000)
}

/// Whether `t` holds a letter that has its place from assumption `latin-accent-order`.
fn holds_assumed(t: &str) -> bool {
    !t.is_ascii() && t.chars().any(|c| !c.is_ascii() && !PINNED.contains(c) && placed(c))
}

fn assume_letters() {
    crate::assumptions::assume(crate::assumptions::Assumption::LatinAccentOrder);
}

/// The order of the rows of a query, which the database orders: the key order, of punctuation (`AB` before `A-B`), of accents and
/// of two spellings, which tie (corpus-pr3114:"Filter Collation Pairs"/TextQueryPairs, corpus-pr3114:"Filter Collation Pairs"/TextMixedKeyAndQueryOrder;
/// assumption `latin-accent-order`, marked where [`compare`] gives another answer or none). A character without a weight is refused.
pub fn compare_query(a: &str, b: &str) -> Result<Ordering, String> {
    let main = compare(a, b);
    if a == b {
        return main;
    }
    for c in a.chars().chain(b.chars()).filter(|c| c.is_ascii() || !placed(*c)) {
        weight(c, Rule::Operator)?;
    }
    let order = text_key_order(a, b);
    if main != Ok(order) {
        assume_letters();
    }
    Ok(order)
}

/// The order of a Code value and the Code bound of a range or a comparison filter: the key order
/// (corpus:"Filter Collation Nordic"/SetRange_Database_Ranges, SetRange_Temporary_Ranges; the letters it does not hold are
/// assumption `latin-accent-order`, marked where the order differs from `unassumed`, the answer without it). `None` for a text
/// with a letter that has no place.
pub fn code_filter_order(a: &str, b: &str, unassumed: impl Fn() -> Option<Ordering>) -> Option<Ordering> {
    if a.is_ascii() && b.is_ascii() {
        return Some(text_key_order(a, b));
    }
    if !a.chars().chain(b.chars()).all(placed) {
        return None;
    }
    let order = text_key_order(a, b);
    if (holds_assumed(a) || holds_assumed(b)) && unassumed() != Some(order) {
        assume_letters();
    }
    Some(order)
}

/// [`compare`] as a total order, for sorting keys, with the symbols in the order of [`KEY_SYMBOLS`]: a character without a weight
/// follows the weighted ones (by code point), and two different accents on one letter are ordered by [`accent_order`]. Never an `Err`.
pub fn compare_total(a: &str, b: &str) -> Ordering {
    compare_with(a, b, Rule::Key).unwrap_or_else(|_| a.cmp(b))
}

/// The order of two keys of a normal record (record/keys-sorting/KeyPunctuationOrder.al:194-251, :277-310, staging r6980; al-runner issue
/// 6980): a hyphen and an apostrophe do not count first (`A-B` and `A'B` sort next to `AB`, `TTS.001` before `TTS-HD.001`);
/// of two texts that tie without them, the one without comes first and an apostrophe before a hyphen (`AB`, `A'B`, `A-B`; `A`,
/// `A'`, `A-`), and fewer hyphens before more (`-5` before `--5`, corpus:"LT AS Code Key Signs"/Order_Ascending). Two texts that still tie (the
/// same characters in other places, not pinned) are ordered by code point, so the order stays total.
///
/// A temporary record uses this order too: corpus:"LT R6 Key Punctuation" (codeunit 95572) expects every temporary value (ascending,
/// descending, ranges, compare and wildcard filters, corpus:"LT R6 Key Punctuation"/Order_Leading, corpus:"LT R6 Key Punctuation"/Order_Interior, corpus:"LT R6 Key Punctuation"/Order_Trailing, corpus:"LT R6 Key Punctuation"/Order_IssueValues, corpus:"LT R6 Key Punctuation"/ObserveIssueFilters, corpus:"LT R6 Key Punctuation"/IssueValues_CodeFilters) to equal the normal record's.
pub fn compare_key(a: &str, b: &str) -> Ordering {
    let ignorable = |c: char| matches!(c, '-' | '\'');
    if !a.contains(ignorable) && !b.contains(ignorable) {
        return compare_total(a, b);
    }
    let rest = |t: &str| t.chars().filter(|c| !ignorable(*c)).collect::<String>();
    let marks = |t: &str| {
        t.chars()
            .filter(|c| ignorable(*c))
            .map(|c| c == '-')
            .collect::<Vec<bool>>()
    };
    compare_total(&rest(a), &rest(b))
        .then_with(|| marks(a).cmp(&marks(b)))
        .then_with(|| spelling(a).cmp(spelling(b)))
}

/// Whether a text holds the letter `Æ` or `æ`: a min or max FlowField over it is not measured.
pub fn holds_ae(t: &str) -> bool {
    t.contains(['Æ', 'æ'])
}

/// `t` with each accented letter of [`ACCENTED`] (not of [`KEY_ONLY`]) replaced by its base letter, in its case: the text as a
/// filter that ignores accents reads it (al-runner issue 8196, title: BC ignores accents under `@`).
pub fn fold_accents(t: &str) -> String {
    t.chars()
        .map(|c| {
            let lower = c.to_lowercase().next().unwrap_or(c);
            let set_of = |(set, _): &&(&str, char)| set.contains(lower) && !KEY_ONLY.contains(lower);
            match ACCENTED.iter().find(set_of) {
                Some((_, base)) if c == lower => *base,
                Some((_, base)) => base.to_ascii_uppercase(),
                None => c,
            }
        })
        .collect()
}

/// The primary weight and the upper-case flag of an ASCII character, `None` for one without a weight.
type AsciiWeight = Option<(u32, bool)>;

/// The weights of the 128 ASCII characters (index 0: `total` off, 1: on), made by [`weight`]. An ASCII character has no accent,
/// so a weight is the primary value and the case flag. Looked up in place of the work `weight` does for every character (a
/// lower-casing, a scan of the accent sets and of the symbols).
static ASCII_WEIGHTS: std::sync::LazyLock<[[AsciiWeight; 128]; 2]> = std::sync::LazyLock::new(|| {
    let mut t = [[None; 128]; 2];
    for (rule, row) in [Rule::Operator, Rule::Key].into_iter().zip(&mut t) {
        for (c, slot) in row.iter_mut().enumerate() {
            *slot = weight(c as u8 as char, rule).ok().map(|w| (w.primary, w.upper));
        }
    }
    t
});

fn compare_with(a: &str, b: &str, rule: Rule) -> Result<Ordering, String> {
    if a == b {
        return Ok(Ordering::Equal);
    }
    if a.is_ascii() && b.is_ascii() {
        return compare_ascii(a, b, rule);
    }
    compare_general(a, b, rule)
}

/// [`compare_general`] for two ASCII texts, with no allocation: the same three levels (no accent exists in ASCII).
fn compare_ascii(a: &str, b: &str, rule: Rule) -> Result<Ordering, String> {
    let table = &ASCII_WEIGHTS[usize::from(rule == Rule::Key)];
    // The first character without a weight is refused, the ones of `a` before the ones of `b`.
    for c in a.bytes().chain(b.bytes()) {
        if table[usize::from(c)].is_none() {
            return Err(weight(c as char, rule)
                .err()
                .expect("a character without a weight is refused"));
        }
    }
    let w = |c: u8| table[usize::from(c)].unwrap_or_default();
    let primary = a.bytes().map(|c| w(c).0).cmp(b.bytes().map(|c| w(c).0));
    if primary != Ordering::Equal {
        return Ok(primary);
    }
    for (x, y) in a.bytes().zip(b.bytes()) {
        let (x, y) = (w(x).1, w(y).1);
        if x != y {
            return Ok(if x { Ordering::Greater } else { Ordering::Less });
        }
    }
    Ok(a.cmp(b))
}

/// The weights of a text whose characters all have one, with no allocation.
fn weights(t: &str, rule: Rule) -> impl Iterator<Item = Weight> + Clone + '_ {
    spelling(t).map(move |c| weight(c, rule).unwrap_or_default())
}

fn compare_general(a: &str, b: &str, rule: Rule) -> Result<Ordering, String> {
    let order = compare_levels(a, b, rule)?;
    // An answer the key order gave before assumption `latin-accent-order` does not rest on it; a tie of two spellings does
    // ([`same_spelling`]).
    let tie = order == Ordering::Equal;
    let assumed = || holds_assumed(a) || holds_assumed(b);
    if rule == Rule::Key && (tie || (assumed() && compare_levels(a, b, Rule::Unassumed) != Ok(order))) {
        assume_letters();
    }
    Ok(order)
}

fn compare_levels(a: &str, b: &str, rule: Rule) -> Result<Ordering, String> {
    if rule == Rule::Operator {
        for c in a.chars().chain(b.chars()) {
            weight(c, rule)?;
        }
    }
    let (wa, wb) = (weights(a, rule), weights(b, rule));
    let primary = wa.clone().map(|w| w.primary).cmp(wb.clone().map(|w| w.primary));
    if primary != Ordering::Equal {
        return Ok(primary);
    }
    // Same base letters in the same places: an accent decides, then the case.
    for (x, y) in wa.clone().zip(wb.clone()) {
        match (x.accent, y.accent) {
            (None, Some(_)) => return Ok(Ordering::Less),
            (Some(_), None) => return Ok(Ordering::Greater),
            (Some(p), Some(q)) if p != q => {
                return accent_order(p, q, rule)
                    .ok_or_else(|| format!("ordering of the accents {p} and {q} on one letter (not pinned)"));
            }
            _ => {}
        }
    }
    for (x, y) in wa.zip(wb) {
        if x.upper != y.upper {
            return Ok(if x.upper { Ordering::Greater } else { Ordering::Less });
        }
    }
    // Texts that are the same once spelled tie; the primary key then decides: `Straße` before `Strasse`, `ÆRØ` before
    // `AERØ` (corpus:"Filter Collation Nordic"/SortOrder_Database_TextAndCodeKey).
    Ok(spelling(a).cmp(spelling(b)))
}

/// A text as keys and queries compare it: without its trailing spaces (U+0020 only; tab and non-breaking space count).
pub fn without_trailing_blanks(t: &str) -> &str {
    t.trim_end_matches(' ')
}

/// The order of two text key values: trailing blanks do not count, the letters compare without regard to their case first
/// (collation order), and two texts that differ only in case are ordered by it (`a` before `A`), so they are two keys. A
/// character the collation has no weight for falls back to the code point order of the trimmed texts
/// (corpus:"LT RcA GetFind"/Get_Text_Key, Find_Text_Key_Case_Insensitive).
pub fn text_key_order(a: &str, b: &str) -> Ordering {
    // The common case first, without trimming or copying: byte-equal texts are equal, and two texts that first differ
    // at an upper-case letter or a digit are ordered by that byte (the collation agrees with the code points there), or,
    // when one is the start of the other, by what the longer one adds besides blanks.
    let (ab, bb) = (a.as_bytes(), b.as_bytes());
    let n = ab.iter().zip(bb).take_while(|(x, y)| x == y).count();
    if n == ab.len() && n == bb.len() {
        return Ordering::Equal;
    }
    let plain = |c: u8| c.is_ascii_uppercase() || c.is_ascii_digit();
    if n < ab.len() && n < bb.len() && plain(ab[n]) && plain(bb[n]) {
        return ab[n].cmp(&bb[n]);
    }
    if n == ab.len() || n == bb.len() {
        let tail = if n == ab.len() { &bb[n..] } else { &ab[n..] };
        if tail.iter().all(|c| *c == b' ') {
            return Ordering::Equal;
        }
        if tail.iter().all(|c| c.is_ascii_graphic() || *c == b' ') && tail.iter().any(|c| *c != b' ') {
            return if n == ab.len() {
                Ordering::Less
            } else {
                Ordering::Greater
            };
        }
    }
    let (a, b) = (without_trailing_blanks(a), without_trailing_blanks(b));
    if a == b {
        return Ordering::Equal;
    }
    // Letters and digits only: the case-folded byte order is the collation's, and the first difference in case decides a tie.
    let plain = |t: &str| t.bytes().all(|c| c.is_ascii_alphanumeric());
    if plain(a) && plain(b) {
        let folded = a
            .bytes()
            .map(|c| c.to_ascii_uppercase())
            .cmp(b.bytes().map(|c| c.to_ascii_uppercase()));
        if folded != Ordering::Equal {
            return folded;
        }
        for (x, y) in a.bytes().zip(b.bytes()) {
            if x != y {
                return if x.is_ascii_lowercase() {
                    Ordering::Less
                } else {
                    Ordering::Greater
                };
            }
        }
        return Ordering::Equal;
    }
    compare_key(a, b)
}

#[cfg(test)]
mod tests {
    use super::compare;
    use std::cmp::Ordering::{Greater, Less};

    #[test]
    fn the_pinned_order() {
        // corpus:"Probe Format Eval Text"/Operators_TextComparison_IsCultureOrderAndCaseSensitiveEquality.
        for (a, b) in [
            ("a", "A"),
            ("a", "B"),
            ("A", "b"),
            ("a", "Z"),
            ("_", "a"),
            ("1", "A"),
            ("a", "ä"),
            ("ä", "b"),
            ("a b", "ab"),
            ("", "a"),
        ] {
            assert_eq!(compare(a, b), Ok(Less), "{a} < {b}");
            assert_eq!(compare(b, a), Ok(Greater), "{b} > {a}");
        }
    }

    /// The table-driven order of ASCII texts is the general order, for every pair of texts over characters that cover each
    /// kind of weight (letters of both cases, digits, symbols, the quote, a control character, a space), both ways of
    /// `total`, and the refusals with their texts.
    #[test]
    fn the_ascii_order_is_the_general_order() {
        let alphabet: Vec<char> = "aAbB09 _-,\"@~\u{1}\u{7f}Zz!".chars().collect();
        let mut texts = vec![String::new()];
        for &c in &alphabet {
            texts.push(c.to_string());
            for &d in &alphabet {
                texts.push(format!("{c}{d}"));
                texts.push(format!("a{c}{d}"));
            }
        }
        for a in &texts {
            for b in &texts {
                for rule in [super::Rule::Operator, super::Rule::Key] {
                    if a == b {
                        continue;
                    }
                    assert_eq!(
                        super::compare_ascii(a, b, rule),
                        super::compare_general(a, b, rule),
                        "{a:?} {b:?} {rule:?}"
                    );
                }
            }
        }
    }

    fn sorted(want: &str) {
        let want: Vec<&str> = want.split('|').collect();
        let mut got = want.clone();
        got.reverse();
        got.sort_by(|a, b| super::text_key_order(a, b));
        assert_eq!(got, want);
    }

    /// The key order of accented letters, `Ø` and `ß` (al-runner issue 12244, the reporter's list on two BC versions).
    #[test]
    fn the_key_order_of_accented_letters() {
        sorted("1|10|9|A|Ä|A 1|A.1|A_1|A1|A-1|Á1|À1|Ä1|Å1|AA|AB|AC|E|E1|É1|F|N|Ñ1|O|Ö1|Ø1|P|ß|SS|Z|Z1");
        // `Ø` is an `O` and `ß` two `s` at the first level: corpus:"Filter Collation Nordic"/SortOrder_Database_TextAndCodeKey.
        sorted("OEUVRE|ØRE|OSLO|OZON|STRAßE|STRAX");
    }

    /// A query orders the same letters; the AL operators keep their refusals.
    #[test]
    fn a_query_orders_what_the_operators_refuse() {
        use super::compare_query;
        for (a, b) in [
            ("Á1", "À1"),
            ("Ö1", "Ø1"),
            ("P", "ß"),
            ("ß", "SS"),
            ("Ø1", "P"),
            ("â", "ã"),
        ] {
            assert_eq!(compare_query(a, b), Ok(Less), "{a} < {b}");
            assert_eq!(compare_query(b, a), Ok(Greater), "{b} > {a}");
            assert!(compare(a, b).is_err(), "{a} {b}");
        }
        assert_eq!(compare_query("AB", "A-B"), Ok(Less));
        assert_eq!(compare_query("Strasse", "Straße"), Ok(std::cmp::Ordering::Equal));
        assert!(compare_query("a", "Ж").is_err());
    }

    #[test]
    fn characters_without_a_weight_are_refused() {
        assert!(compare("a", "Ж").is_err());
    }

    /// The key order of a normal record, measured on SQL Server (record/keys-sorting/KeyPunctuationOrder.al:194-251, :277-310, staging
    /// r6980; al-runner issue 6980): sorting the values of each list gives the list.
    #[test]
    fn the_key_order_of_punctuation() {
        let lists = [
            // Order_Leading, Code (the Text key adds ` B` first).
            "!B¦\"B¦#B¦$B¦%B¦&B¦(B¦)B¦*B¦,B¦.B¦/B¦:B¦;B¦?B¦@B¦[B¦\\B¦]B¦^B¦_B¦`B¦{B¦|B¦}B¦~B¦+B¦<B¦=B¦>B¦0¦9¦A¦B¦'B¦-B¦BB¦C",
            " B¦!B¦\"B¦#B¦$B¦%B¦&B¦(B¦)B¦*B¦,B¦.B¦/B¦:B¦;B¦?B¦@B¦[B¦\\B¦]B¦^B¦_B¦`B¦{B¦|B¦}B¦~B¦+B¦<B¦=B¦>B¦0¦9¦A¦B¦'B¦-B¦BB¦C",
            // Order_Interior.
            "A¦A B¦A!B¦A\"B¦A#B¦A$B¦A%B¦A&B¦A(B¦A)B¦A*B¦A,B¦A.B¦A/B¦A:B¦A;B¦A?B¦A@B¦A[B¦A\\B¦A]B¦A^B¦A_B¦A`B¦A{B¦A|B¦A}B¦A~B¦A+B¦A<B¦A=B¦A>B¦A0B¦A9B¦AA¦AAB¦AB¦A'B¦A-B¦ABB¦AC¦B",
            // Order_Trailing.
            "A¦A'¦A-¦A!¦A\"¦A#¦A$¦A%¦A&¦A(¦A)¦A*¦A,¦A.¦A/¦A:¦A;¦A?¦A@¦A[¦A\\¦A]¦A^¦A_¦A`¦A{¦A|¦A}¦A~¦A+¦A<¦A=¦A>¦A0¦A9¦AA¦B",
            // Order_IssueValues.
            "A.B¦AB¦A-B¦TTS.001¦TTSA¦TTS-A¦TTS-HD.001",
            // corpus:"LT AS Code Key Signs"/Order_Ascending.
            "+5¦-+5¦+A¦0¦-0¦5¦-5¦--5¦A¦-A",
        ];
        for list in lists {
            let want: Vec<&str> = list.split('¦').collect();
            for order in [super::text_key_order, crate::ops::code_key_order] {
                let mut got = want.clone();
                got.reverse();
                got.sort_by(|a, b| order(a, b));
                assert_eq!(got, want);
            }
        }
    }

    /// Each neighbor pair of `order` is strictly ascending, and so is the sorted list.
    fn assert_key_order(order: &str) {
        let want: Vec<&str> = order.split(' ').collect();
        let mut got = want.clone();
        got.reverse();
        got.sort_by(|a, b| super::text_key_order(a, b));
        assert_eq!(got, want);
        for w in want.windows(2) {
            assert_eq!(super::text_key_order(w[0], w[1]), Less, "{w:?}");
        }
    }

    /// The key order BC gives, as measured (assumption `latin-accent-order`), without `Þ` and `ı` (see [`ACCENTED`]).
    #[test]
    fn a_key_sorts_the_accented_letters_as_measured() {
        assert_key_order(
            "A Á À Â Ä Ã Å A1 Á1 À1 Â1 Ä1 Ã1 Å1 Æ Æ1 B B1 C Ć Č Ç C1 Ć1 Č1 Ç1 D Đ Ð D1 Đ1 Ð1 E É È Ê Ë E1 É1 È1 Ê1 Ë1 \
             F I Í Ì Î Ï I1 Í1 Ì1 Î1 Ï1 L Ł L1 Ł1 N Ñ N1 Ñ1 O Ó Ò Ô Ö Õ Ø O1 Ó1 Ò1 Ô1 Ö1 Õ1 Ø1 Œ Œ1 P S Š S1 Š1 ß ß1 T T1 \
             U Ú Ù Û Ü U1 Ú1 Ù1 Û1 Ü1 V Y Ý Ÿ Y1 Ý1 Ÿ1 Z Ž Z1 Ž1",
        );
        assert_key_order(
            "a A á Á à À â Â ä Ä ã Ã å Å a1 A1 á1 Á1 à1 À1 â1 Â1 ä1 Ä1 ã1 Ã1 å1 Å1 æ Æ æ1 Æ1 b B c C ć Ć č Č ç Ç c1 C1 \
             d D đ Đ ð Ð d1 e E é É è È ê Ê ë Ë e1 i I í Í ì Ì î Î ï Ï i1 l L ł Ł l1 n N ñ Ñ n1 o O ó Ó ò Ò ô Ô ö Ö õ Õ ø Ø \
             o1 œ Œ œ1 Œ1 p s S š Š s1 S1 š1 Š1 ß ß1 t u U ú Ú ù Ù û Û ü Ü u1 y Y ý Ý ÿ Ÿ y1 z Z ž Ž z1",
        );
    }

    /// corpus:"Filter Collation Nordic"/Equality_Database_Expansions: a letter ties with its spelling, `ß` not with `SS`.
    #[test]
    fn a_letter_ties_with_its_spelling() {
        for (a, b) in [("Straße", "Strasse"), ("Ærø", "AErø"), ("æ", "ae"), ("Œ", "OE")] {
            assert!(super::same_spelling(a, b));
            assert_eq!(super::text_key_order(a, b), std::cmp::Ordering::Equal);
        }
        assert!(!super::same_spelling("ß", "SS") && super::text_key_order("ß", "SS") != std::cmp::Ordering::Equal);
        assert_eq!(super::text_key_order("Ærø ", "Ærø"), std::cmp::Ordering::Equal);
    }
}
